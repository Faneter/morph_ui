#version 320 es

#include <flutter/runtime_effect.glsl>

// Required by Flutter ImageFilter.shader:
//   - First uniform (float slots 0, 1) must be vec2 size.
//   - At least one sampler2D uniform must be present.
uniform vec2 u_size;
uniform sampler2D u_texture;

// Dimensionless optical parameters (float slots 2..9).
uniform float u_corner_ratio;
uniform float u_refraction;
uniform float u_dispersion;
uniform float u_rim_intensity;
uniform float u_light_dir_x;
uniform float u_is_dark;
uniform float u_superellipse_n;
uniform float u_blur_radius;

out vec4 frag_color;

float glassSdf(vec2 p, vec2 halfSize, float r, float n) {
  vec2 q = abs(p) - (halfSize - vec2(r));
  vec2 m = max(q, vec2(0.0));
  float cornerDist = pow(pow(m.x, n) + pow(m.y, n) + 1e-6, 1.0 / n);
  return cornerDist + min(max(q.x, q.y), 0.0) - r;
}

vec2 toTextureUv(vec2 uv) {
  vec2 clamped = clamp(uv, vec2(0.001), vec2(0.999));
#ifdef IMPELLER_TARGET_OPENGLES
  clamped.y = 1.0 - clamped.y;
#endif
  return clamped;
}

vec4 sampleSoft(vec2 uv, vec2 blurUv) {
  vec4 acc = texture(u_texture, toTextureUv(uv)) * 0.24;
  acc += texture(u_texture, toTextureUv(uv + vec2(blurUv.x, 0.0))) * 0.11;
  acc += texture(u_texture, toTextureUv(uv - vec2(blurUv.x, 0.0))) * 0.11;
  acc += texture(u_texture, toTextureUv(uv + vec2(0.0, blurUv.y))) * 0.11;
  acc += texture(u_texture, toTextureUv(uv - vec2(0.0, blurUv.y))) * 0.11;
  vec2 diag = blurUv * 0.7071;
  acc += texture(u_texture, toTextureUv(uv + diag)) * 0.08;
  acc += texture(u_texture, toTextureUv(uv - diag)) * 0.08;
  acc += texture(u_texture, toTextureUv(uv + vec2(diag.x, -diag.y))) * 0.08;
  acc += texture(u_texture, toTextureUv(uv + vec2(-diag.x, diag.y))) * 0.08;
  return acc;
}

void main() {
  vec2 safeSize = max(u_size, vec2(1.0));
  vec2 layoutUv = clamp(FlutterFragCoord().xy / safeSize, 0.0, 1.0);

  float minSide = max(min(safeSize.x, safeSize.y), 1.0);
  vec2 aspect = safeSize / minSide;
  vec2 halfSize = aspect * 0.5;
  vec2 p = (layoutUv - 0.5) * aspect;

  float r = clamp(u_corner_ratio, 0.0, 0.5);
  float n = max(u_superellipse_n, 2.0);
  float sd = glassSdf(p, halfSize, r, n);

  const float eps = 0.004;
  float gx = glassSdf(p + vec2(eps, 0.0), halfSize, r, n) -
      glassSdf(p - vec2(eps, 0.0), halfSize, r, n);
  float gy = glassSdf(p + vec2(0.0, eps), halfSize, r, n) -
      glassSdf(p - vec2(0.0, eps), halfSize, r, n);
  vec2 grad = vec2(gx, gy);
  vec2 normal = grad / max(length(grad), 1e-5);

  // Smooth bevel band covering the outer ~34% of the pill/orb half-height.
  float edgeFactor = 1.0 - smoothstep(0.0, 0.34, max(-sd, 0.0));
  float bend = pow(edgeFactor, 1.75);
  vec2 offset = -normal * bend * u_refraction / aspect;

  // Single-pass lightweight frost (no ImageFilter.compose blur expansion!).
  vec2 blurUv = max(u_blur_radius, 0.0) / aspect;
  vec2 refractedUv = layoutUv + offset;
  vec4 baseSample = sampleSoft(refractedUv, blurUv);

  // Crisp RGB chromatic dispersion concentrated on the refracting bevel.
  float sampleR = texture(
    u_texture,
    toTextureUv(layoutUv + offset * (1.0 + u_dispersion))
  ).r;
  float sampleB = texture(
    u_texture,
    toTextureUv(layoutUv + offset * (1.0 - u_dispersion))
  ).b;
  vec3 dispersed = vec3(sampleR, baseSample.g, sampleB);
  vec3 color = mix(baseSample.rgb, dispersed, clamp(edgeFactor * 1.15, 0.0, 1.0));

  // Glossy dual-edge Fresnel specular rim highlight (mirrors cleanly under RTL).
  vec2 lightDir = normalize(vec2(u_light_dir_x, -1.0));
  float keySpec = max(dot(normal, lightDir), 0.0);
  float counterSpec = max(dot(normal, -lightDir), 0.0) * 0.45;
  float rimShape = pow(edgeFactor, 2.8);
  float rim = rimShape *
      (0.28 + 0.72 * (keySpec + counterSpec)) *
      u_rim_intensity *
      mix(1.0, 0.80, u_is_dark);

  // Subtle inner edge contrast to sharpen the refractive lip.
  float lipDarken = pow(edgeFactor, 4.0) * mix(0.06, 0.12, u_is_dark) * (1.0 - keySpec);
  color = clamp(color + vec3(rim) - vec3(lipDarken), 0.0, 1.0);
  frag_color = vec4(color, baseSample.a);
}
