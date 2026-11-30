// SPDX-License-Identifier: MIT
// Instanced camera-facing billboards.
in vec2 a_corner;
in vec3 i_pos;
in vec4 i_size_pivot;
in vec4 i_uv;
uniform mat4 u_view_proj;
uniform vec3 u_right;
uniform vec3 u_up;
uniform vec3 u_eye;
uniform vec3 u_light_color;
uniform vec3 u_ambient;
uniform float u_emissive; // 1: full-bright (fire, motes), 0: lit like the scene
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

out vec2 v_uv;
out float v_dist;
out vec3 v_light;
void main() {
  vec2 offset = (a_corner - i_size_pivot.zw) * i_size_pivot.xy;
  vec3 p = i_pos + u_right * offset.x + u_up * offset.y;
  v_uv = vec2(mix(i_uv.x, i_uv.z, a_corner.x), mix(i_uv.w, i_uv.y, a_corner.y));
  v_dist = length(p - u_eye);
  vec3 lit = u_ambient + u_light_color * 0.7 + local_light(i_pos);
  v_light = mix(lit, vec3(1.0), u_emissive);
  gl_Position = u_view_proj * vec4(p, 1.0);
}
