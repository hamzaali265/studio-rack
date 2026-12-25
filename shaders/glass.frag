#version 460 core
// Ribbed glass in front of a sun, from the hero of hamza-ali-portfolio.
#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uSize;
uniform vec2 uSun;     // Center, as a fraction of the size, y up.
uniform float uRadius; // In heights.
uniform float uDrift;  // Moves the haze.
uniform float uCool;   // 0 = orange sun, 1 = blue sun.
uniform float uRib;    // Rib width in pixels.

out vec4 fragColor;

float blob(vec2 p, vec2 c, float r) { return exp(-dot(p - c, p - c) / (r * r)); }

void main() {
  vec2 frag = FlutterFragCoord().xy;
  frag.y = uSize.y - frag.y;
  float a = uSize.x / uSize.y;
  float f = fract(frag.x / uRib);
  float k = f - .5;
  vec2 uv = frag / uSize;
  uv.x += (k * abs(k) * 4.) * .11 / max(a, .6) + k * uRib / uSize.x;
  vec2 p = vec2((uv.x - .5) * a, uv.y);
  float t = uDrift;

  vec3 c = mix(vec3(.79, .86, 1.), vec3(.94, .96, .99), smoothstep(0., 1., uv.y));
  c = mix(c, vec3(.50, .66, 1.),
      .75 * blob(p, vec2(-.5 * a + .12 * sin(t), .12 + .1 * cos(t * 1.3)), .42));
  c = mix(c, vec3(.76, .70, 1.),
      .8 * blob(p, vec2(.46 * a + .1 * cos(t * .9), .80 + .08 * sin(t)), .42));

  vec2 s = vec2((uSun.x - .5) * a, uSun.y);
  float d = length(p - s) / uRadius;
  c = mix(c, mix(vec3(1., .80, .66), vec3(.70, .80, 1.), uCool),
      .85 * exp(-d * d / 1.5));
  float up = smoothstep(s.y - uRadius, s.y + uRadius, p.y);
  vec3 warm = mix(vec3(1., .36, .20), vec3(1., .66, .30), up);
  vec3 cool = mix(vec3(.11, .29, 1.), vec3(.50, .68, 1.), up);
  c = mix(c, mix(warm, cool, uCool), 1. - smoothstep(.97, 1.03, d));

  c += (.5 - f) * .055 + (1. - smoothstep(0., .06, f)) * .07;
  c += (fract(sin(dot(frag, vec2(12.99, 78.23))) * 43758.5) - .5) * .012;
  fragColor = vec4(clamp(c, 0., 1.), 1.);
}
