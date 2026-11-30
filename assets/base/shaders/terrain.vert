// SPDX-License-Identifier: MIT
// Terrain chunks: Gouraud lighting, a material layer per vertex (colour alpha
// = layer / 255; 255 = untextured) and tiling coordinates in a_uv.
in vec3 a_pos;
in vec3 a_normal;
in vec4 a_color;
in vec2 a_uv;
uniform mat4 u_view_proj;
uniform mat4 u_model;
uniform mat4 u_normal;
uniform vec3 u_light_dir;
uniform vec3 u_light_color;
uniform vec3 u_ambient;
uniform vec3 u_eye;
uniform float u_snow;
uniform vec4 u_lights_pos[4];   // local lights: position (render space), radius (0: off)
uniform vec3 u_lights_color[4];
// Local lights, per vertex: each falls off to nothing at its radius.
vec3 local_light(vec3 p) {
  vec3 sum = vec3(0.0);
  for (int i = 0; i < 4; ++i) {
    float r = u_lights_pos[i].w;
    if (r > 0.0) {
      float k = max(0.0, 1.0 - length(p - u_lights_pos[i].xyz) / r);
      sum += u_lights_color[i] * k * k;
    }
  }
  return sum;
}
out vec3 v_light;
out vec3 v_color;
out vec2 v_uv;
flat out float v_layer;
out float v_dist;
out float v_snow;
void main() {
  vec3 n = normalize((u_normal * vec4(a_normal, 0.0)).xyz);
  vec4 world = u_model * vec4(a_pos, 1.0);
  v_light = u_ambient + u_light_color * max(dot(n, -u_light_dir), 0.0) + local_light(world.xyz);
  v_color = a_color.rgb;
  v_uv = a_uv;
  v_layer = floor(a_color.a * 255.0 + 0.5);
  v_dist = length(world.xyz - u_eye);
  // Snow settles on flat ground only.
  vec3 up = normalize((u_model * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
  v_snow = u_snow * clamp((dot(n, up) - 0.75) * 5.0, 0.0, 1.0);
  gl_Position = u_view_proj * world;
}
