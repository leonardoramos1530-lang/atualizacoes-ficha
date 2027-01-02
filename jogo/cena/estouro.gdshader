shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_premul_alpha;
// Bola de fogo (ou gelo, ou trevas): tufos macios de frente para a câmera, que abrem, esfriam e viram fumaça. vida: de 1 a 0.
#include "res://cena/comum.gdshaderinc"
#include "res://cena/tom.gdshaderinc"
uniform vec3 quente : source_color = vec3(1.0, 0.8, 0.3); uniform vec3 frio : source_color = vec3(0.9, 0.18, 0.02); uniform vec3 fumo : source_color = vec3(0.05, 0.045, 0.04); uniform float vida = 1.0; uniform float tam = 1.0;
uniform sampler2D fundo : hint_depth_texture, filter_nearest;
varying flat vec4 sorte; varying flat float idade; varying flat float larg;
void vertex() {
	sorte = INSTANCE_CUSTOM; idade = clamp((1.0 - vida - sorte.y * 0.10) / (0.80 + sorte.z * 0.10), 0.0, 1.0); float e = 1.0 - pow(1.0 - idade, 7.0);
	vec3 d = MODEL_MATRIX[3].xyz - NODE_POSITION_WORLD; vec3 c = NODE_POSITION_WORLD + d * tam * (0.12 + 0.95 * e) + vec3(0.0, idade * idade * tam * (0.5 + sorte.w * 0.8), 0.0); larg = tam * mix(0.9, 1.5, sorte.z) * (0.25 + 0.85 * e + 0.35 * idade);
	float a = sorte.x * 6.283 + idade * (sorte.w - 0.5) * 1.2; vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy; VERTEX = (VIEW_MATRIX * vec4(c, 1.0)).xyz + vec3(q * larg, 0.0); MODELVIEW_MATRIX = mat4(1.0); MODELVIEW_NORMAL_MATRIX = mat3(1.0); NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	vec2 v = UV * 2.0 - 1.0; float r = length(v); if (r > 1.0 || idade <= 0.0 || idade >= 1.0) discard;
	vec2 s = sorte.xy * 37.0; float g = fbm(v * 1.5 + s); float n = fbm(v * 2.6 + s.yx + g * 1.3 - v * idade * 0.8); float corpo = (1.0 - r) * 1.55 - (1.0 - n) * 1.05 + 0.30;
	float a = smoothstep(0.0, 0.42, corpo - idade * idade * 0.75) * smoothstep(1.0, 0.72, idade); float q = clamp(n * 0.85 + (1.0 - r) * 0.55 - 0.18 - idade * 1.35 + 0.35, 0.0, 1.0);
	vec3 c = mix(fumo, frio, smoothstep(0.02, 0.34, q)); c = mix(c, quente, smoothstep(0.38, 0.80, q));
	float d = textureLod(fundo, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 w = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, d) * 2.0 - 1.0, 1.0);
#else
	vec4 w = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
#endif
	a *= clamp((VERTEX.z - w.z / w.w) / (larg * 0.18), 0.0, 1.0); ALBEDO = desfaz(c) * a; ALPHA = a * mix(0.72, 0.35, smoothstep(0.3, 0.9, q));
}
