shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
// Uma poça de qualquer coisa, com a beirada torta: água, lava, gelo, veneno, sangue, brasa no chão.
#include "res://cena/piso.gdshaderinc"
uniform int tipo = 0; uniform vec3 cor : source_color = vec3(0.1, 0.4, 0.5); uniform float tam = 3.0; uniform float semente = 0.0; uniform float forca = 1.0;
uniform bool pintada = false; uniform bool relevo = false; uniform sampler2D mancha : filter_linear, repeat_disable; uniform sampler2D mancha0 : filter_linear, repeat_disable; uniform float cresce = 1.0;      // a mancha pintada à mão, e como ela era antes: o líquido anda de uma para a outra
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; if (relevo) { vec3 d = CAMERA_POSITION_WORLD - w; VERTEX += (inverse(MODEL_MATRIX) * vec4(normalize(d) * min(0.22 + length(d) * 0.006, length(d) * 0.3), 0.0)).xyz; } }      // no morro, a folha chega um pouco para perto de quem olha e não some no chão
float onda(vec2 u) { return texture(ruido, u * 0.07 + TIME * 0.011).x + 0.6 * texture(ruido, u * 0.17 - TIME * 0.018).y; }
void fragment() {
	vec2 v = UV * 2.0 - 1.0; float an = atan(v.y, v.x); vec2 c = vec2(cos(an), sin(an)); float b = texture(ruido, c * 0.11 + semente).x * 0.36 + texture(ruido, c * 0.34 + semente * 1.7).y * 0.16; float r = length(v) + b - 0.10;
	if (pintada) { float m = mix(texture(mancha0, UV).r, texture(mancha, UV).r, cresce); vec2 q = w.xz; r = 1.56 - m * 1.26 + (texture(ruido, q * 0.045 + semente).x - 0.5) * 0.34 + (texture(ruido, q * 0.16 + semente).y - 0.5) * 0.16; if (m < 0.02) r = 2.0; }
	float bd = 1.0 - smoothstep(0.90, 0.97, r); if (bd <= 0.003) discard;
	float fundo = smoothstep(0.95, 0.45, r); vec2 u = w.xz; float a = onda(u); ALPHA = bd; ROUGHNESS = 0.12; SPECULAR = 0.5;
	if (tipo == 1) {
		vec2 q = u * 0.10; vec2 k = texture(ruido, q + TIME * 0.006).rg; float f = texture(ruido, q * 1.7 + k * 0.22 - TIME * 0.008).b; float cr = smoothstep(0.24, 0.46, f - (1.0 - fundo) * -0.12); ALBEDO = vec3(0.03, 0.014, 0.01); EMISSION = sai(mix(vec3(0.95, 0.17, 0.008), vec3(0.06, 0.006, 0.002), cr) * 0.62 + vec3(0.55, 0.26, 0.03) * (1.0 - smoothstep(0.08, 0.26, f))) * forca; ROUGHNESS = 0.9;
	} else if (tipo == 2) {
		vec3 g = texture(piso_cor, vec3(u * 0.25, 14.0)).rgb; ALBEDO = mix(vec3(0.82, 0.90, 0.97), g * vec3(0.82, 0.94, 1.0), fundo); ALPHA = bd * 0.94; ROUGHNESS = 0.14;
	} else if (tipo == 3) {      // brasa: chão queimado com veias acesas
		float n = texture(ruido, u * 0.16).x; float l = abs(texture(ruido, u * 0.10 + 0.3).z - 0.5); float q = (1.0 - smoothstep(0.0, 0.035, l)) * fundo * (0.6 + 0.4 * sin(TIME * 1.6 + n * 20.0)); ALBEDO = vec3(0.025, 0.02, 0.018) * (0.6 + n); EMISSION = sai(vec3(1.0, 0.24, 0.02) * q * 1.4) * forca; ALPHA = bd * mix(0.55, 0.92, fundo); ROUGHNESS = 1.0;
	} else {
		vec2 g = vec2(onda(u + vec2(0.1, 0.0)) - a, onda(u + vec2(0.0, 0.1)) - a) * (tipo == 5 ? 2.0 : 7.0); vec3 nw = normalize(vec3(-g.x, 2.2, -g.y)); NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz); float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
		ALBEDO = mix(cor * 1.25, cor * 0.55, fundo * 0.8) + (tipo == 5 ? vec3(0.0) : vec3(0.10) * smoothstep(1.0, 1.3, a)); ALPHA = bd * mix(tipo == 0 ? 0.55 : 0.85, 0.96, fundo);
		if (tipo == 4) { float bo = smoothstep(0.70, 0.78, texture(ruido, u * 0.22 + vec2(0.0, TIME * 0.02)).w); EMISSION = sai(cor * (0.16 + 0.5 * bo + 0.25 * smoothstep(0.9, 1.25, a))) * forca; }
		else EMISSION = cor * fr * 0.5 + sai(vec3(0.5)) * smoothstep(1.16, 1.34, a) * 0.10;
	}
}
