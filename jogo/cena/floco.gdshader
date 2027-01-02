shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, specular_disabled, ambient_light_disabled;
// Um floco de nuvem: sempre de frente, borda desmanchada, e a luz dá volta nele como numa bola macia.
#include "res://cena/comum.gdshaderinc"
uniform vec3 cor : source_color = vec3(1.0);
uniform float denso = 0.8;
uniform float some = 1.0;
uniform float sobe = 0.0; uniform float rapido = 0.2; uniform vec2 leva = vec2(0.0); uniform float acende = 0.0;      // fumaça: até onde sobe e para onde o vento leva
varying flat float vis;
uniform sampler2D fundo : hint_depth_texture, filter_nearest;
varying flat vec4 sorte; varying flat float tam;
void vertex() {
	vis = 1.0; sorte = INSTANCE_CUSTOM; tam = length(MODEL_MATRIX[0].xyz); vec3 c = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; c += vec3(sin(TIME * 0.13 + sorte.x * 20.0), 0.35 * sin(TIME * 0.17 + sorte.y * 20.0), cos(TIME * 0.11 + sorte.z * 20.0)) * tam * 0.14;
	if (sobe > 0.0) { float f = fract(sorte.z * 7.31 + sorte.x + TIME * rapido); c.y += f * sobe; c.xz += leva * f * f; tam *= 0.45 + f * 1.25; vis = smoothstep(0.0, 0.10, f) * (1.0 - smoothstep(0.35, 1.0, f)); sorte.w = 1.0 - f; }
	float a = sorte.x * 6.283 + TIME * 0.02 * (sorte.y - 0.5); vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy; VERTEX = (VIEW_MATRIX * vec4(c, 1.0)).xyz + vec3(q * tam, 0.0); MODELVIEW_MATRIX = mat4(1.0); MODELVIEW_NORMAL_MATRIX = mat3(1.0); NORMAL = vec3(0.0, 0.0, 1.0);
	UV2 = q * 2.0;
}
void fragment() {
	vec2 v = UV * 2.0 - 1.0; float r = length(v); if (r > 1.0) discard; float n = fbm(v * 1.6 + sorte.xy * 40.0 + TIME * 0.03); float a = smoothstep(0.05, 0.75, (1.0 - r) * 1.25 - (1.0 - n) * 0.55 + 0.12);
	float d = textureLod(fundo, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 w = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, d) * 2.0 - 1.0, 1.0);
#else
	vec4 w = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
#endif
	a *= clamp((VERTEX.z - w.z / w.w) / (tam * 0.3), 0.0, 1.0);
	NORMAL = normalize(vec3(UV2, sqrt(max(0.05, 1.0 - dot(UV2, UV2))) * 0.8)); ALBEDO = cor * (0.82 + 0.3 * n); EMISSION = cor * mix(0.06, 0.16, sorte.w) + vec3(1.0, 0.32, 0.05) * acende * pow(sorte.w, 5.0) * step(0.001, sobe); ROUGHNESS = 1.0; ALPHA = a * denso * some * vis;
}
void light() { float l = clamp(dot(NORMAL, LIGHT) * 0.5 + 0.5, 0.0, 1.0); float t = pow(clamp(dot(-LIGHT, VIEW), 0.0, 1.0), 6.0) * 0.8; DIFFUSE_LIGHT += (l * l * 0.75 + 0.1 + t) * ATTENUATION * LIGHT_COLOR / PI; }
