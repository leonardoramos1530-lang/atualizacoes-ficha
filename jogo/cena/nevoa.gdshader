shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Cobre a tela toda e pergunta, para cada ponto visível, se aquele lugar da mesa já foi revelado.
#include "res://cena/comum.gdshaderinc"
uniform sampler2D fundo : hint_depth_texture, filter_nearest;
uniform bool mundo = false;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
void fragment() {
	float d = textureLod(fundo, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 v = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, d) * 2.0 - 1.0, 1.0);
#else
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
#endif
	vec3 p = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz; vec2 u = (p.xz - nevoa_onde.xy) * nevoa_onde.zw; bool fora = any(lessThan(u, vec2(0.0))) || any(greaterThan(u, vec2(1.0)));
	if (!mundo && (fora || p.y < -0.12)) discard;
	float a = na_nevoa(p); if (a < 0.004) discard; ALBEDO = cor_nevoa(p, TIME); ALPHA = a;
}
