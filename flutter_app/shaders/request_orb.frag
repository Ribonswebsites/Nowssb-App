#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform float uEnergy;
uniform float uTap;
uniform float uTyped;
uniform float uSurge;
uniform float uMeaning;
uniform float uStep;
uniform float uError;

out vec4 fragColor;

float hash(vec2 p) {
  return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  float a = hash(i);
  float b = hash(i + vec2(1.0, 0.0));
  float c = hash(i + vec2(0.0, 1.0));
  float d = hash(i + vec2(1.0, 1.0));
  vec2 u = f * f * (3.0 - 2.0 * f);
  return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
  float v = 0.0;
  float a = 0.5;
  for (int i = 0; i < 4; i++) {
    v += a * noise(p);
    p = p * 2.03 + vec2(1.7, 9.2);
    a *= 0.5;
  }
  return v;
}

float sdRoundBar(vec2 p, vec2 halfSize, float radius) {
  vec2 d = abs(p) - halfSize + vec2(radius);
  return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - radius;
}

vec3 iridescence(float t) {
  return 0.55 + 0.45 * cos(6.28318 * (t + vec3(0.00, 0.33, 0.67)));
}

void main() {
  vec2 frag = FlutterFragCoord().xy;
  float side = min(uSize.x, uSize.y);
  vec2 p = (frag - 0.5 * uSize) / (0.46 * side);
  float r = length(p);
  float aa = 1.6 / (0.46 * side);

  float speed = 1.0 + uEnergy * 0.9 + uTyped * 0.7 + uSurge * 1.2;
  float t = uTime * speed;

  vec3 warm = mix(vec3(1.00, 0.38, 0.52), vec3(0.42, 0.55, 1.00), uMeaning);
  warm = mix(warm, vec3(0.30, 0.86, 0.74), step(1.5, uStep));
  warm = mix(warm, vec3(1.00, 0.42, 0.55), uError);
  vec3 cool = mix(vec3(0.38, 0.68, 1.00), vec3(0.35, 0.86, 1.00), uMeaning);
  cool = mix(cool, vec3(0.55, 0.92, 0.62), step(1.5, uStep));

  // Outer bloom, soft and separate from the hard rim.
  float bloom = exp(-max(r - 0.92, 0.0) * 4.2) * (0.28 + uEnergy * 0.16 + uTap * 0.22);
  vec3 bloomCol = mix(warm, cool, 0.45) * bloom;
  float bloomA = bloom * 0.85;

  // Sphere mask with a clean anti-aliased edge.
  float sphere = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, r);
  if (sphere <= 0.001 && bloomA <= 0.01) {
    fragColor = vec4(0.0);
    return;
  }

  vec3 col = bloomCol;
  float alpha = bloomA;

  if (sphere > 0.001) {
    float z = sqrt(max(1.0 - r * r, 0.0));
    vec3 n = normalize(vec3(p, z));
    vec3 view = vec3(0.0, 0.0, 1.0);
    vec3 light = normalize(vec3(-0.45, -0.62, 0.72));
    float ndotl = max(dot(n, light), 0.0);
    float fres = pow(1.0 - max(dot(n, view), 0.0), 2.4);

    // Brushed metal bezel.
    float bezel = smoothstep(0.78, 0.80, r) * (1.0 - smoothstep(0.985, 1.0, r));
    float metal = 0.42 + 0.58 * ndotl;
    vec3 metalCol = mix(vec3(0.55, 0.56, 0.58), vec3(0.96, 0.95, 0.92), metal);
    metalCol += vec3(0.35) * pow(max(dot(reflect(-light, n), view), 0.0), 18.0);

    // Moving iridescent ring, inset so both edges stay sharp.
    float ring = smoothstep(0.70, 0.735, r) * (1.0 - smoothstep(0.80, 0.835, r));
    float ang = atan(p.y, p.x);
    float flow = ang / 6.28318 + t * 0.18 + 0.08 * sin(ang * 3.0 - t * 1.4);
    vec3 iri = iridescence(flow);
    float ringShade = 0.55 + 0.45 * ndotl;
    vec3 ringCol = iri * ringShade;
    ringCol += vec3(1.0) * pow(max(dot(reflect(-light, n), view), 0.0), 28.0) * 0.65;
    // Thin bright lip on the ring.
    float lip = smoothstep(0.012, 0.0, abs(r - 0.718)) + smoothstep(0.012, 0.0, abs(r - 0.818));
    ringCol += vec3(0.85) * lip * 0.35;

    // Glass interior with flowing liquid light.
    float glass = 1.0 - smoothstep(0.70, 0.735, r);
    vec2 q = p * 1.7;
    float n1 = fbm(q + vec2(t * 0.22, -t * 0.16));
    float n2 = fbm(q * 1.6 + vec2(-t * 0.18, t * 0.25) + n1);
    float liquid = smoothstep(0.28, 0.82, n2);
    vec3 glassCol = vec3(0.015, 0.02, 0.035);
    glassCol += warm * liquid * (0.55 + uEnergy * 0.35 + uTyped * 0.2);
    glassCol += cool * (1.0 - liquid) * 0.28;
    glassCol += vec3(1.0, 0.92, 0.78) * pow(n1, 3.0) * 0.35;

    // Caustic ribbon traveling across the glass.
    float ribbon = sin((p.x * 2.4 + p.y * 1.3) * 3.0 - t * 1.8);
    glassCol += mix(cool, warm, 0.5) * smoothstep(0.55, 1.0, ribbon) * 0.22;

    // Specular cap.
    vec2 specP = p - vec2(-0.22 + 0.04 * sin(t * 0.4), -0.30);
    float spec = exp(-dot(specP, specP) * 18.0);
    glassCol += vec3(1.0) * spec * 0.55;
    glassCol += vec3(0.7, 0.82, 1.0) * fres * 0.18;

    // III mark, drawn in the shader so it stays sharp.
    float mark = 1.0;
    for (int i = 0; i < 3; i++) {
      float x = (float(i) - 1.0) * 0.13;
      float d = sdRoundBar(p - vec2(x, 0.02), vec2(0.028, 0.15), 0.028);
      mark = min(mark, d);
    }
    float markA = 1.0 - smoothstep(-aa, aa, mark);
    glassCol = mix(glassCol, vec3(0.96, 0.97, 1.0), markA * 0.94);

    vec3 body = metalCol * bezel + ringCol * ring + glassCol * glass;
    // Soft inner shadow where glass meets the ring.
    body *= 1.0 - 0.28 * smoothstep(0.62, 0.72, r) * glass;

    col = mix(col, body, sphere);
    alpha = max(alpha, sphere);
  }

  // Tap ripple.
  if (uTap > 0.01) {
    float rippleR = 0.55 + (1.0 - uTap) * 0.7;
    float ripple = smoothstep(0.035, 0.0, abs(r - rippleR)) * uTap;
    col += vec3(1.0) * ripple;
    alpha = max(alpha, ripple * 0.8);
  }
  if (uSurge > 0.01) {
    float surgeR = 0.85 + (1.0 - uSurge) * 0.45;
    float surge = smoothstep(0.04, 0.0, abs(r - surgeR)) * uSurge;
    col += warm * surge;
    alpha = max(alpha, surge * 0.85);
  }

  alpha = clamp(alpha, 0.0, 1.0);
  fragColor = vec4(col * alpha, alpha);
}
