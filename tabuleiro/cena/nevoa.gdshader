shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Cobre a tela toda e pergunta, para cada ponto visível, se aquele lugar da mesa já foi revelado.
#include "res://cena/comum.gdshaderinc"
uniform sampler2D fundo : hint_depth_texture, filter_nearest;
uniform bool mundo = false;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
void fragment() {
	float d = textureLod(fundo, SCREEN_UV, 0.0).r; if (d <= 0.0000001) discard;      // o céu nunca some
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 v = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, d) * 2.0 - 1.0, 1.0);
#else
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
#endif
	vec3 p = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz; if (!mundo && p.y < -0.12) discard;
	float a = na_nevoa(p); if (a < 0.004) discard; vec3 c = cor_nevoa(p, TIME);
	if (nevoa_jeito.z > 0.5) { vec3 n = normalize(cross(dFdy(p), dFdx(p))); c *= 0.75 + 0.5 * clamp(dot(n, normalize(vec3(0.4, 0.8, 0.3))), 0.0, 1.0); }      // a forma do que está coberto
	ALBEDO = c; ALPHA = a;
}
