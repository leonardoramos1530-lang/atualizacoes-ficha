shader_type spatial;
render_mode cull_disabled, depth_draw_always, shadows_disabled;
// Onda gigante: uma parede de água que se curva. UV.y: 0 nas costas, perto de 0,6 a crista, 1 no pé da frente.
#include "res://cena/piso.gdshaderinc"
uniform vec3 cor : source_color = vec3(0.1, 0.4, 0.5); uniform float denso = 1.0; uniform float semente = 0.0; uniform float alto = 6.0; uniform float larg = 2.0; uniform float vida = 1.0;      // larg: quantas vezes mais larga que alta
void vertex() { float e = smoothstep(0.15, 0.55, UV.y); VERTEX.y += sin(VERTEX.x * 0.55 + TIME * 1.1) * alto * 0.05 * e; VERTEX.z += sin(VERTEX.x * 0.31 - TIME * 0.9 + semente) * alto * 0.07 * e; }
void fragment() {
	float x = UV.x * larg + semente; float n = texture(ruido, vec2(x * 0.9, UV.y * 0.7 - TIME * 0.09)).x * 0.5 + texture(ruido, vec2(x * 2.7, UV.y * 1.9 - TIME * 0.20)).y * 0.5; float fi = texture(ruido, vec2(x * 3.4, UV.y * 0.35 - TIME * 0.05)).w; float cr = smoothstep(0.34, 0.60, UV.y) * smoothstep(0.86, 0.64, UV.y); float pe = smoothstep(0.90, 1.0, UV.y);
	float es = clamp(smoothstep(0.62, 0.30, abs(UV.y - 0.62) * 3.2 + (n - 0.5) * 0.9) * 0.95 + pe * smoothstep(0.30, 0.55, n) + smoothstep(0.58, 0.74, fi) * 0.35 * smoothstep(0.55, 0.75, UV.y), 0.0, 1.0); vec3 c = mix(cor * 0.45, mix(cor, vec3(0.25, 0.75, 0.70), 0.35) * 1.25, cr);      // a luz atravessa a parte fina, perto da crista
	ALBEDO = mix(c * (0.75 + 0.5 * n), vec3(0.92, 0.96, 0.98), es); EMISSION = ALBEDO * mix(0.06, 0.16, cr); ALPHA = smoothstep(0.0, 0.14, min(UV.x, 1.0 - UV.x) + (n - 0.5) * 0.10) * mix(0.90, 0.98, es) * smoothstep(0.0, 0.10, UV.y) * denso * vida; ROUGHNESS = 0.18;
}
