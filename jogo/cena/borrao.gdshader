shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// Borrão de movimento da câmera: compara onde cada ponto estava no quadro anterior.
uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear; uniform sampler2D fundo : hint_depth_texture, repeat_disable, filter_nearest; uniform mat4 antes; uniform float forca = 0.5;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
void fragment() {
	float d = texture(fundo, SCREEN_UV).r; vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0); vec4 w = INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0); vec4 a = antes * w; vec2 u = a.xy / a.w * 0.5 + 0.5; vec2 m = (SCREEN_UV - u) * forca; m *= min(1.0, 0.05 / max(length(m), 0.0001));
	vec3 c = vec3(0.0); for (int i = 0; i < 9; i++) c += texture(tela, clamp(SCREEN_UV - m * (float(i) / 8.0 - 0.5), vec2(0.001), vec2(0.999))).rgb; ALBEDO = c / 9.0;
}
