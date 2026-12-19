#version 320 es

#include <flutter/runtime_effect.glsl>

// Required by Flutter ImageFilter.shader:
//   - First uniform (float slots 0, 1) must be vec2 size.
//   - At least one sampler2D uniform must be present.
uniform vec2 u_size;
uniform sampler2D u_texture;

// Dimensionless optical parameters (float slots 2..8).
uniform float u_corner_ratio;
uniform float u_refraction;
uniform float u_dispersion;
uniform float u_rim_intensity;
uniform float u_light_dir_x;
uniform float u_is_dark;
uniform float u_superellipse_n;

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

  // Smooth bevel band along the interior perimeter of the glass capsule/orb.
  float edgeFactor = 1.0 - smoothstep(0.0, 0.24, max(-sd, 0.0));
  vec2 offset = -normal * (edgeFactor * edgeFactor) * u_refraction / aspect;

  // Subtle chromatic dispersion across R/G/B along the refraction vector.
  vec4 sampleG = texture(u_texture, toTextureUv(layoutUv + offset));
  float sampleR = texture(
    u_texture,
    toTextureUv(layoutUv + offset * (1.0 + u_dispersion))
  ).r;
  float sampleB = texture(
    u_texture,
    toTextureUv(layoutUv + offset * (1.0 - u_dispersion))
  ).b;
  vec3 color = vec3(sampleR, sampleG.g, sampleB);

  // Directional Fresnel specular rim highlight (mirrors cleanly under RTL).
  vec2 lightDir = normalize(vec2(u_light_dir_x, -1.0));
  float keySpec = max(dot(normal, lightDir), 0.0);
  float counterSpec = max(dot(normal, -lightDir), 0.0) * 0.35;
  float rim = pow(edgeFactor, 2.2) *
      (0.35 + 0.65 * (keySpec + counterSpec)) *
      u_rim_intensity *
      mix(1.0, 0.75, u_is_dark);

  color = clamp(color + vec3(rim), 0.0, 1.0);
  frag_color = vec4(color, sampleG.a);
}
