#include <flutter/runtime_effect.glsl>

uniform vec2 u_size;
uniform sampler2D u_texture;
uniform float u_strength;

out vec4 fragColor;

void main() {
  vec2 uv = FlutterFragCoord().xy / u_size;
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif
  vec2 centered = uv - vec2(0.5);
  float radius = length(centered) * 2.0;
  // Magnify the backdrop and bend it harder toward the rim, the way a
  // thick glass lens distorts whatever sits behind it.
  float bend = u_strength * smoothstep(0.05, 1.0, radius);
  vec2 sampleUv = vec2(0.5) + centered * (1.0 - bend);
  sampleUv = clamp(sampleUv, vec2(0.001), vec2(0.999));
  vec4 color = texture(u_texture, sampleUv);

  // Thin bright rim, strongest along the upper edge.
  float rim = smoothstep(0.90, 0.985, radius) * (1.0 - smoothstep(0.985, 1.04, radius));
  float top = smoothstep(0.55, 0.0, uv.y);
  color.rgb = mix(color.rgb, vec3(1.0), rim * (0.55 + 0.40 * top));
  // Soft inner shade so the lens reads as glass rather than a flat disc.
  float shade = smoothstep(0.62, 1.0, radius) * 0.10;
  color.rgb *= (1.0 - shade);
  fragColor = vec4(color.rgb, 1.0);
}
