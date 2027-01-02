shader_type spatial;
render_mode cull_disabled;
stencil_mode write, compare_always, 1;      // a névoa dos jogadores não pinta o que está de pé fora dela
// Árvores, capim e troncos: uma folha só de pinturas, vento macio e luz redonda na copa, sem facetas.
#include "res://cena/piso.gdshaderinc"
uniform sampler2D folhas : source_color, filter_linear_mipmap, repeat_disable;
uniform float mato = 0.0; uniform vec3 tinta : source_color = vec3(1.0);
global uniform sampler2D pisado_mapa : filter_linear, repeat_disable;      // r: pisado, g: coberto
global uniform vec4 pisado_onde;      // canto x e z, 1/lado, ligado
vec2 pisado_em(vec2 w) { if (pisado_onde.w < 0.5) return vec2(0.0); vec2 u = (w - pisado_onde.xy) * pisado_onde.z; if (any(lessThan(u, vec2(0.0))) || any(greaterThan(u, vec2(1.0)))) return vec2(0.0); return textureLod(pisado_mapa, u, 0.0).rg; }
instance uniform float peca = 0.0;      // 1: é uma peça da mesa, e não some debaixo de si mesma
void vertex() {
	if (nevoa_jeito.x > 0.5 && sumiu(MODEL_MATRIX[3].xyz) || peca < 0.5 && cortado(MODEL_MATRIX[3].xyz + vec3(0.0, 0.2, 0.0))) VERTEX *= 0.0;
	if (pisado_onde.w > 0.5 && peca < 0.5) {
		vec3 o = MODEL_MATRIX[3].xyz; vec3 w0 = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec2 pz = pisado_em(mato > 0.5 ? mix(o.xz, w0.xz, 0.5) : o.xz);
		if (pz.y > 0.5) VERTEX *= 0.0;      // um piso em cima: o capim e o arbusto somem, e voltam quando ele sai
		else if (mato > 0.5 && pz.x > 0.01) { VERTEX.y *= 1.0 - 0.82 * pz.x; VERTEX.xz *= 1.0 + 0.35 * pz.x; }
	}
	if (clima.z > 0.0) { vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float h = mato > 0.5 ? VERTEX.y * 0.9 : max(0.0, VERTEX.y - 1.0) * 0.10; float t = TIME * 1.6; vec2 s = vec2(sin(t + w.x * 0.35 + w.z * 0.21), cos(t * 0.8 + w.z * 0.37)) + 0.45 * vec2(sin(t * 2.7 + w.x * 1.9 + VERTEX.y), cos(t * 2.3 + w.z * 1.7)); VERTEX.xz += s * h * 0.16 * clima.z; }
}
void fragment() {
	vec4 t = texture(folhas, UV); float a = t.a; if (a < 0.995) { vec2 q = fwidth(UV) * 1024.0; a *= 1.0 + 0.28 * max(0.0, log2(max(q.x, q.y))); if (a < 0.42) discard; }      // de longe a copa não some
	vec3 nn = FRONT_FACING ? NORMAL : -NORMAL; NORMAL = nn; ALBEDO = t.rgb * tingir(COLOR.rgb) * tingir(tinta); ROUGHNESS = 0.92; SPECULAR = 0.08;
	if (mato > 0.5) { ALBEDO *= 0.72 + 0.55 * (1.0 - fract(UV.y * 4.0)); }
	if (clima.x > 0.0) { vec3 wn = (INV_VIEW_MATRIX * vec4(nn, 0.0)).xyz; ALBEDO = mix(ALBEDO, vec3(0.86, 0.90, 0.96), smoothstep(0.62, 1.05, wn.y + (t.g - 0.3) * 0.5) * clima.x * (mato > 0.5 ? 0.3 : 0.85)); }
	ALBEDO = macio(ALBEDO);
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	if (grafico.w > 1.5 && a < 0.995) BACKLIGHT = ALBEDO * 0.35;
#endif
}
