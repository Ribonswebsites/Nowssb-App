#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform sampler2D uTexture;

out vec4 fragColor;

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif
  vec4 color = texture(uTexture, uv);
  float peak = max(color.r, max(color.g, color.b));
  // The studio plate is neutral black. The crystal shadows stay blue, so a
  // dark pixel with a blue bias is kept even when its peak is low.
  float blueBias = color.b - max(color.r, color.g);
  float neutral = 1.0 - smoothstep(0.012, 0.045, blueBias);
  float darkness = 1.0 - smoothstep(0.018, 0.070, peak);
  float alpha = color.a * (1.0 - darkness * neutral);
  fragColor = vec4(color.rgb * alpha, alpha);
}
