shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, specular_disabled;
// Tornado e tromba d'água (tipo 0), queda d'água (1), redemoinho no chão ou na água (2) e coluna de gêiser (4). A onda gigante está em onda.gdshader.
#include "res://cena/piso.gdshaderinc"
uniform int tipo = 0; uniform vec3 cor : source_color = vec3(0.7); uniform float denso = 0.8; uniform float semente = 0.0; uniform float alto = 6.0; uniform float casca = 0.0; uniform float vida = 1.0;
void vertex() {
	if (tipo == 0) { float h = 1.0 - UV.y; float t = TIME * 0.9 + semente; VERTEX.x += (sin(t + h * 2.6) * 0.085 + sin(t * 0.37 + h * 5.0) * 0.035) * h * alto; VERTEX.z += (cos(t * 0.8 + h * 2.2) * 0.085 + sin(t * 0.51 + h * 4.0) * 0.035) * h * alto; }
}
void fragment() {
	if ((tipo == 0 || tipo == 4) && !FRONT_FACING) discard;      // só a casca da frente: o avesso aparecia por cima em fatias
	if (tipo == 0) {      // três cascas, cada uma girando no seu passo; o miolo aparece mais que a beirada
		float h = 1.0 - UV.y; float g = TIME * (0.50 + casca * 0.22); float n = texture(ruido, vec2(UV.x - g * 0.8 + h * 0.9, h * 0.55 - TIME * 0.06 + casca * 0.3)).x * 0.46 + texture(ruido, vec2(UV.x * 3.0 - g * 1.9 + h * 2.2, h * 1.5 - TIME * 0.10)).y * 0.34 + texture(ruido, vec2(UV.x * 6.0 - g * 3.1 + h * 3.6, h * 3.1)).w * 0.20;
		float b = abs(dot(NORMAL, VIEW)); float a = smoothstep(0.28 + casca * 0.05, 0.58, n + 0.14 * (1.0 - h)) * smoothstep(0.02, 0.55, b) * smoothstep(1.0, 0.78, h) * smoothstep(0.0, 0.03, h);
		ALBEDO = cor * (0.30 + 1.25 * n) * mix(0.72, 1.0, h); EMISSION = cor * 0.05; ALPHA = a * denso * vida; ROUGHNESS = 1.0;
	} else if (tipo == 1) {
		float y = UV.y * alto; float lx = UV.x * 1.4 + semente; float n = texture(ruido, vec2(lx * 0.9, y * 0.045 - TIME * 0.17)).x * 0.5 + texture(ruido, vec2(lx * 2.6, y * 0.08 - TIME * 0.31)).y * 0.5; float fio = texture(ruido, vec2(lx * 1.7, y * 0.018 - TIME * 0.05)).x;
		float bd = smoothstep(0.02, 0.20, min(UV.x, 1.0 - UV.x) + (n - 0.5) * 0.26 + (fio - 0.5) * 0.22); float esp = smoothstep(0.44, 0.74, n * 0.7 + fio * 0.3 + smoothstep(0.66, 1.0, UV.y) * 0.34 + smoothstep(0.16, 0.0, UV.y) * 0.12);
		ALBEDO = mix(cor * (0.75 + 0.5 * fio), vec3(0.92, 0.96, 1.0), esp); EMISSION = ALBEDO * 0.10; ALPHA = bd * mix(0.50, 0.93, esp) * smoothstep(0.0, 0.10, UV.y + (n - 0.5) * 0.06) * smoothstep(1.0, 0.93, UV.y + (n - 0.5) * 0.10) * denso; ROUGHNESS = 0.3;
	} else if (tipo == 2) {      // braços de espuma que escorrem para um buraco escuro
		vec2 v = UV * 2.0 - 1.0; float r = length(v); if (r > 1.0) discard; float a = atan(v.y, v.x) / 6.28318; float l = log(r + 0.03); float s = a + l * 0.42 + TIME * 0.055;
		float n = texture(ruido, vec2(s * 3.0, l * 0.30 - TIME * 0.05)).x * 0.5 + texture(ruido, vec2(s * 7.0 + 0.3, l * 0.75 - TIME * 0.11)).y * 0.5; float br = 0.5 + 0.5 * sin((s * 4.0) * 6.28318 + n * 3.0); float es = smoothstep(0.50, 0.85, n * 0.75 + br * 0.35) * smoothstep(0.08, 0.30, r);
		float fundo = smoothstep(0.55, 0.04, r); vec3 c = mix(cor * (0.7 + 0.5 * n), cor * 0.05, fundo); ALBEDO = mix(c, vec3(0.86, 0.92, 0.95), es * 0.80); EMISSION = ALBEDO * 0.06; ALPHA = smoothstep(1.0, 0.72, r + (n - 0.5) * 0.25) * mix(0.72, 1.0, max(fundo, es)) * denso * vida; ROUGHNESS = 0.25;
	} else {
		float h = 1.0 - UV.y; float n = texture(ruido, vec2(UV.x * 2.0 + casca * 0.4, h * 0.50 - TIME * 0.62)).x * 0.5 + texture(ruido, vec2(UV.x * 5.0 - casca * 0.2, h * 1.1 - TIME * 1.15)).y * 0.5; float pu = 0.72 + 0.28 * sin(TIME * 1.3 + semente); float b = abs(dot(NORMAL, VIEW));
		ALBEDO = mix(cor, vec3(0.94, 0.97, 1.0), smoothstep(0.35, 0.62, n)); EMISSION = ALBEDO * 0.12; ALPHA = smoothstep(0.30, 0.60, n + 0.20 * (1.0 - h)) * smoothstep(0.0, 0.6, b) * smoothstep(pu, pu * 0.55, h) * denso * vida; ROUGHNESS = 0.4;
	}
}
