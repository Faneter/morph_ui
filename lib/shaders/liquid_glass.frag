#version 320 es

#include <flutter/runtime_effect.glsl>

// Required by Flutter ImageFilter.shader:
//   - First uniform (float slots 0, 1) must be vec2 size.
//   - At least one sampler2D uniform must be present.
uniform vec2 u_size;
uniform sampler2D u_texture;

// Physical-pixel optical parameters (float slots 2..14).
uniform float u_corner_ratio;
uniform float u_refraction_px;
uniform float u_dispersion_px;
uniform float u_rim_intensity;
uniform float u_light_dir_x;
uniform float u_is_dark;
uniform float u_superellipse_n;
uniform float u_blur_px;
uniform float u_bevel_px;
uniform float u_rect_x;
uniform float u_rect_y;
uniform float u_rect_w;
uniform float u_rect_h;

out vec4 frag_color;

float superSdfPx(vec2 p, vec2 halfSize, float r, float n) {
  vec2 q = abs(p) - (halfSize - vec2(r));
  vec2 m = max(q, vec2(0.0));
  float cornerDist = pow(pow(m.x, n) + pow(m.y, n) + 1e-6, 1.0 / n);
  return cornerDist + min(max(q.x, q.y), 0.0) - r;
}

vec2 toTexUv(vec2 topDownPx, vec2 safeSize) {
  vec2 uv = clamp(topDownPx / safeSize, vec2(0.001), vec2(0.999));
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif
  return uv;
}

// Smooth 2-ring 17-tap Gaussian-weighted disc frost (avoids sparse ghosting).
vec4 sampleSmooth17(vec2 px, float radiusPx, vec2 safeSize) {
  if (radiusPx <= 0.05) {
    return texture(u_texture, toTexUv(px, safeSize));
  }
  vec4 acc = texture(u_texture, toTexUv(px, safeSize)) * 0.16;
  float r1 = radiusPx * 0.50;
  float r2 = radiusPx;

  // Inner ring (8 taps, sum = 0.44)
  acc += texture(u_texture, toTexUv(px + vec2(r1, 0.0), safeSize)) * 0.055;
  acc += texture(u_texture, toTexUv(px + vec2(-r1, 0.0), safeSize)) * 0.055;
  acc += texture(u_texture, toTexUv(px + vec2(0.0, r1), safeSize)) * 0.055;
  acc += texture(u_texture, toTexUv(px + vec2(0.0, -r1), safeSize)) * 0.055;
  float d1 = r1 * 0.70710678;
  acc += texture(u_texture, toTexUv(px + vec2(d1, d1), safeSize)) * 0.055;
  acc += texture(u_texture, toTexUv(px + vec2(-d1, d1), safeSize)) * 0.055;
  acc += texture(u_texture, toTexUv(px + vec2(d1, -d1), safeSize)) * 0.055;
  acc += texture(u_texture, toTexUv(px + vec2(-d1, -d1), safeSize)) * 0.055;

  // Outer ring rotated by 22.5 deg (8 taps, sum = 0.40)
  float cA = r2 * 0.92387953;
  float sA = r2 * 0.38268343;
  acc += texture(u_texture, toTexUv(px + vec2(cA, sA), safeSize)) * 0.05;
  acc += texture(u_texture, toTexUv(px + vec2(-cA, sA), safeSize)) * 0.05;
  acc += texture(u_texture, toTexUv(px + vec2(cA, -sA), safeSize)) * 0.05;
  acc += texture(u_texture, toTexUv(px + vec2(-cA, -sA), safeSize)) * 0.05;
  acc += texture(u_texture, toTexUv(px + vec2(sA, cA), safeSize)) * 0.05;
  acc += texture(u_texture, toTexUv(px + vec2(-sA, cA), safeSize)) * 0.05;
  acc += texture(u_texture, toTexUv(px + vec2(sA, -cA), safeSize)) * 0.05;
  acc += texture(u_texture, toTexUv(px + vec2(-sA, -cA), safeSize)) * 0.05;
  return acc;
}

void main() {
  vec2 safeSize = max(u_size, vec2(1.0));
  vec2 topDownCoord = FlutterFragCoord().xy;
#ifdef IMPELLER_TARGET_OPENGLES
  topDownCoord.y = safeSize.y - topDownCoord.y;
#endif

  // Auto-detect full-screen backdrop vs widget-cropped texture so the SDF and
  // bevel always stay locked to the exact floating pill/orb geometry.
  bool isFullScreenTex =
      (u_rect_w > 1.0 && safeSize.x > u_rect_w * 1.15) ||
      (u_rect_h > 1.0 && safeSize.y > u_rect_h * 1.15);
  vec2 widgetOrigin = isFullScreenTex ? vec2(u_rect_x, u_rect_y) : vec2(0.0);
  vec2 widgetSize = isFullScreenTex
      ? max(vec2(u_rect_w, u_rect_h), vec2(1.0))
      : safeSize;

  vec2 halfSize = widgetSize * 0.5;
  vec2 localPx = topDownCoord - widgetOrigin;
  vec2 p = localPx - halfSize;

  float minSide = max(min(widgetSize.x, widgetSize.y), 1.0);
  float rRatio = clamp(u_corner_ratio, 0.0, 0.5);
  float rPx = rRatio * minSide;
  // Full capsules (2r ~= h) and circles use semicircular ends (n = 2.0),
  // matching Flutter's ClipRSuperellipse / ClipOval with zero 45-deg mismatch.
  float n = rRatio >= 0.48 ? 2.0 : max(u_superellipse_n, 2.0);
  float sd = superSdfPx(p, halfSize, rPx, n);

  const float eps = 1.0;
  float gx = superSdfPx(p + vec2(eps, 0.0), halfSize, rPx, n) -
      superSdfPx(p - vec2(eps, 0.0), halfSize, rPx, n);
  float gy = superSdfPx(p + vec2(0.0, eps), halfSize, rPx, n) -
      superSdfPx(p - vec2(0.0, eps), halfSize, rPx, n);
  vec2 grad = vec2(gx, gy);
  vec2 normal = grad / max(length(grad), 1e-5);

  // Strictly confined convex bevel: center stays calm & distortion-free.
  float distFromEdge = max(-sd, 0.0);
  float bevelPx = max(u_bevel_px, 1.0);
  float t = 1.0 - clamp(distFromEdge / bevelPx, 0.0, 1.0);
  float bendProfile = t * t * t;
  vec2 refractOffsetPx = -normal * bendProfile * u_refraction_px;

  vec4 frosted = sampleSmooth17(topDownCoord + refractOffsetPx, u_blur_px, safeSize);
  vec3 color = frosted.rgb;

  // Subtle chromatic dispersion strictly along the outer refractive bevel.
  if (u_dispersion_px > 0.01 && t > 0.01) {
    vec2 dispDir = -normal * (t * t) * u_dispersion_px;
    float rCh = sampleSmooth17(
      topDownCoord + refractOffsetPx + dispDir,
      u_blur_px * 0.65,
      safeSize
    ).r;
    float bCh = sampleSmooth17(
      topDownCoord + refractOffsetPx - dispDir,
      u_blur_px * 0.65,
      safeSize
    ).b;
    color = vec3(rCh, color.g, bCh);
  }

  // Thin silky Fresnel bevel highlight blended with soft screen blend
  // (avoids thick chalky #FFFFFF clipping on light flat backgrounds).
  vec2 lightDir = normalize(vec2(u_light_dir_x * 0.62, -0.78));
  float keyLight = max(dot(normal, lightDir), 0.0);
  float bounceLight = max(dot(normal, -lightDir), 0.0) * 0.52;
  float outerLip = smoothstep(0.76, 1.0, t);
  float microBevel =
      smoothstep(0.35, 0.92, t) * (1.0 - smoothstep(0.92, 1.0, t)) * 0.14;
  float specAmt =
      (outerLip * (0.28 + 0.72 * (keyLight + bounceLight)) + microBevel) *
      u_rim_intensity *
      mix(0.78, 0.62, u_is_dark);
  vec3 specCol = clamp(vec3(specAmt), 0.0, 0.85);
  color = 1.0 - (1.0 - color) * (1.0 - specCol);
  frag_color = vec4(clamp(color, 0.0, 1.0), frosted.a);
}
