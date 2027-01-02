shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://cena/comum.gdshaderinc"
uniform float some = 0.0;            // nos mundos sem fim, a malha se apaga longe do centro
varying vec3 p;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { float a = linhas(p.xz, dFdx(p.xz), dFdy(p.xz)); if (some > 0.0) a *= 1.0 - smoothstep(some * 0.5, some, distance(p.xz, (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xz)); ALBEDO = cor_malha; ALPHA = a * opacidade; }
