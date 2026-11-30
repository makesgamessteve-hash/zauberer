// SPDX-License-Identifier: MIT
// Per-vertex (Gouraud) lighting: one directional light plus ambient.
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
out vec4 v_color;
out vec2 v_uv;
out float v_dist;
void main() {
  vec3 n = normalize((u_normal * vec4(a_normal, 0.0)).xyz);
  float diffuse = max(dot(n, -u_light_dir), 0.0);
  vec4 world = u_model * vec4(a_pos, 1.0);
  v_color = vec4(a_color.rgb * (u_ambient + u_light_color * diffuse + local_light(world.xyz)), a_color.a);
  v_uv = a_uv;
  v_dist = length(world.xyz - u_eye);
  gl_Position = u_view_proj * world;
}
