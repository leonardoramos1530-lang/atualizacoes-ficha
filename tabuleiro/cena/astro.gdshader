shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled, shadows_disabled;
// Planetas e deuses mortos: sempre ao longe, com luz própria e a borda que some na cor do céu.
#include "res://cena/tom.gdshaderinc"
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable; uniform int tipo = 0; uniform vec3 cor1 : source_color = vec3(0.6); uniform vec3 cor2 : source_color = vec3(0.3); uniform vec3 ceu : source_color = vec3(0.1, 0.05, 0.3); uniform vec3 sol = vec3(0.6, 0.5, 0.4); uniform float some = 0.25; uniform float s = 0.0; uniform float escala = 0.5;
varying vec3 l; varying vec3 n; varying vec3 v;
void vertex() { VERTEX = VERTEX + vec3(0.0); l = VERTEX; n = normalize(mat3(MODEL_MATRIX) * NORMAL); v = normalize((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - INV_VIEW_MATRIX[3].xyz); }
void fragment() {
	vec3 q = normalize(n); if (tipo == 3 && dot(q, v) > 0.0) q = -q; float luz = smoothstep(-0.25, 0.85, dot(q, normalize(sol))); float bd = pow(1.0 - abs(dot(q, v)), 3.0); vec3 c; vec3 a = lin(cor1), b = lin(cor2), ce = lin(ceu);
	if (tipo == 3) { vec3 pe = abs(q); pe /= pe.x + pe.y + pe.z; vec3 w = l * escala; float g1 = texture(ruido, w.zy).x * pe.x + texture(ruido, w.xz).x * pe.y + texture(ruido, w.xy).x * pe.z; float g2 = texture(ruido, w.zy * 3.7).y * pe.x + texture(ruido, w.xz * 3.7).y * pe.y + texture(ruido, w.xy * 3.7).y * pe.z; float ra = 1.0 - smoothstep(0.0, 0.035, abs(g1 * 0.7 + g2 * 0.3 - 0.52)); c = a * (0.10 + 1.15 * luz) * (0.35 + 0.95 * g1 * 0.6 + 0.95 * g2 * 0.55) * (1.0 - 0.65 * ra) + lin(vec3(0.62, 0.40, 1.0)) * ra * smoothstep(0.55, 0.75, g1) * 0.9 + lin(vec3(0.55, 0.45, 1.0)) * bd * 0.35; }
	else { vec3 d = normalize(l); vec2 u = vec2(atan(d.x, d.z) * 0.3183, d.y * 0.5); float w = texture(ruido, u * 1.0 + s).x; float f; if (tipo == 1) f = texture(ruido, vec2(u.x * 0.12 + s, d.y * 0.75 + w * 0.10)).y; else f = smoothstep(0.38, 0.62, w * 0.65 + texture(ruido, u * 3.0 + s).y * 0.35); c = mix(a, b, f) * (0.05 + 1.05 * luz) + a * bd * 0.8 * luz; }
	c = mix(c, ce, some); ALBEDO = desfaz(min(c, vec3(0.97)));
}
