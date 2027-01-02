shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
// Planetas e deuses mortos: sempre ao longe, com luz própria e a borda que some na cor do céu.
#include "res://cena/tom.gdshaderinc"
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable; uniform int tipo = 0; uniform vec3 cor1 : source_color = vec3(0.6); uniform vec3 cor2 : source_color = vec3(0.3); uniform vec3 ceu : source_color = vec3(0.1, 0.05, 0.3); uniform vec3 sol = vec3(0.6, 0.5, 0.4); uniform float some = 0.25; uniform float s = 0.0;
varying vec3 l; varying vec3 n; varying vec3 v;
void vertex() { l = VERTEX; n = normalize(mat3(MODEL_MATRIX) * NORMAL); v = normalize((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - INV_VIEW_MATRIX[3].xyz); }
void fragment() {
	vec3 q = normalize(n); float luz = smoothstep(-0.25, 0.85, dot(q, normalize(sol))); float bd = pow(1.0 - abs(dot(q, v)), 3.0); vec3 c; vec3 a = lin(cor1), b = lin(cor2), ce = lin(ceu);
	{ float r = length(l.xz); float f = texture(ruido, vec2(r * 1.7 + s, 0.3)).x; ALPHA = smoothstep(1.25, 1.32, r) * (1.0 - smoothstep(2.0, 2.15, r)) * smoothstep(0.25, 0.6, f) * 0.75; c = mix(a, b, f) * 0.85; }
	c = mix(c, ce, some); ALBEDO = desfaz(min(c, vec3(0.97)));
}
