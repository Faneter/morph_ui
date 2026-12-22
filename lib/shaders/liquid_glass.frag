#version 320 es

#include <flutter/runtime_effect.glsl>

// Required by Flutter ImageFilter.shader:
//   - First uniform (float slots 0, 1) must be vec2 size.
//   - At least one sampler2D uniform must be present.
uniform vec2 u_size;
uniform sampler2D u_texture;

// Physical-pixel optical parameters (float slots 2..16).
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
uniform float u_saturation;
uniform float u_magnification;

out vec4 frag_color;

vec3 boostSaturation(vec3 col, float sat) {
  float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
  return clamp(mix(vec3(luma), col, sat), 0.0, 1.0);
}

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

  // 3D quarter-ellipse dome bevel + Snell's Law refraction.
  // Flat optical center stays calm & undistorted (optional central lens zoom
  // via u_magnification for the sibling-layer active droplet).
  float distFromEdge = max(-sd, 0.0);
  float bevelPx = max(u_bevel_px, 1.0);
  float u = clamp(distFromEdge / bevelPx, 0.0, 1.0);
  float inv = 1.0 - u;
  float mag = clamp(u_magnification, 0.0, 0.25);
  float isDroplet = smoothstep(0.0, 0.015, mag);

  float height = sqrt(max(1.0 - inv * inv, 0.0));
  float slope = clamp(inv / max(height, 0.24), 0.0, 2.2) * smoothstep(1.0, 0.0, u);
  vec3 N = normalize(vec3(normal * slope * mix(0.72, 0.90, isDroplet), 1.0));
  vec3 I = vec3(0.0, 0.0, -1.0);

  float dispNorm = clamp(u_dispersion_px / 0.7, 0.0, 2.5);
  float etaG = 1.0 / 1.46;
  float etaR = 1.0 / max(1.46 - 0.05 * dispNorm, 1.05);
  float etaB = 1.0 / (1.46 + 0.06 * dispNorm);
  float gain = u_refraction_px * 2.15;

  vec2 offG = refract(I, N, etaG).xy * gain;
  vec2 offR = refract(I, N, etaR).xy * gain;
  vec2 offB = refract(I, N, etaB).xy * gain;
  vec2 sampleBase = topDownCoord - p * mag;

  // Continuous single-pass frost: calm center ramping to crisper bevel edge.
  // When u_blur_px <= 0.05 (droplet mode), sampleSmooth17 takes the crisp 1-tap path.
  float effectiveBlur = u_blur_px * mix(1.0, 0.38, pow(inv, 1.4));
  vec4 frosted = sampleSmooth17(sampleBase + offG, effectiveBlur, safeSize);
  vec3 rawCenter = frosted.rgb;
  vec3 color = rawCenter;

  // Subtle 3-IOR chromatic dispersion strictly along the outer refractive bevel.
  float dispWeight = smoothstep(0.06, 0.90, inv);
  if (u_dispersion_px > 0.01 && dispWeight > 0.01) {
    float dispBlur = effectiveBlur * 0.55;
    float rCh = sampleSmooth17(sampleBase + offR, dispBlur, safeSize).r;
    float bCh = sampleSmooth17(sampleBase + offB, dispBlur, safeSize).b;
    color = mix(rawCenter, vec3(rCh, rawCenter.g, bCh), dispWeight * 0.92);
  }

  // Luma-preserving vibrancy boost so colorful backdrops remain crisp & lively.
  float chroma =
      max(max(color.r, color.g), color.b) - min(min(color.r, color.g), color.b);
  color = boostSaturation(color, max(u_saturation, 0.0));

  // Ring-free 3D Blinn-Phong + Schlick Fresnel + chroma-gated caustics.
  // Screen-blended and capped to prevent chalky clipping on flat light canvases.
  if (u_rim_intensity > 0.001) {
    vec2 lightDir2 = normalize(vec2(u_light_dir_x * 0.68, -0.78));
    vec3 light3 = normalize(vec3(u_light_dir_x * 0.70, -0.78, 0.62));
    vec3 view3 = vec3(0.0, 0.0, 1.0);
    vec3 H = normalize(light3 + view3);
    vec3 oppH = normalize(vec3(-light3.x, -light3.y, 0.55) + view3);
    float specKey = pow(max(dot(N, H), 0.0), 18.0);
    float specBounce = pow(max(dot(N, oppH), 0.0), 14.0) * 0.58;
    float fresnel = pow(1.0 - max(N.z, 0.0), 2.3);
    float causticBand =
        smoothstep(0.30, 0.88, inv) * (1.0 - smoothstep(0.88, 1.0, inv));
    float keyAlign = 0.32 + 0.68 * max(dot(normal, lightDir2), 0.0);
    float bounceAlign = 0.34 * max(dot(normal, -lightDir2), 0.0);

    float rimScale = clamp(u_rim_intensity / 0.42, 0.0, 2.0);
    float cBoost =
        mix(0.0, 0.28, smoothstep(0.03, 0.28, chroma)) * rimScale;
    vec3 causticCol = mix(vec3(1.0), boostSaturation(rawCenter, 1.45), 0.42);
    vec3 causticAdd =
        clamp(causticCol * causticBand * (keyAlign + bounceAlign) * cBoost, 0.0, 0.45);
    color = 1.0 - (1.0 - color) * (1.0 - causticAdd);

    float sheenFalloff = pow(inv, 1.55);
    float sheenAmt = ((specKey * 0.78 + specBounce * 0.56) * sheenFalloff +
        fresnel * sheenFalloff * mix(0.24, 0.44, u_is_dark)) *
        mix(0.62, 0.78, u_is_dark) *
        rimScale;
    vec3 specCol = clamp(vec3(sheenAmt), 0.0, mix(0.56, 0.74, u_is_dark));
    color = 1.0 - (1.0 - color) * (1.0 - specCol);
  }
  frag_color = vec4(clamp(color, 0.0, 1.0), frosted.a);
}
