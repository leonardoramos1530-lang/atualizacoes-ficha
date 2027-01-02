shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never, blend_premul_alpha;
// Uma chama: um plano virado para a câmera, com a forma feita na conta. Leve: não usa imagem nem partícula.
#include "res://cena/tom.gdshaderinc"
uniform float forca = 1.0;
uniform vec4 troca = vec4(1.0, 1.0, 1.0, 0.0);      // fogo de outra cor
uniform vec4 mesa = vec4(0.0, 0.0, 10.0, 8.0);
varying flat float meu; varying vec3 w;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float e = length(MODEL_MATRIX[1].xyz); bool orto = PROJECTION_MATRIX[3][3] > 0.5;
	vec3 z = orto ? INV_VIEW_MATRIX[2].xyz : normalize(CAMERA_POSITION_WORLD - o); vec3 x = cross(vec3(0.0, 1.0, 0.0), z); x = length(x) < 0.02 ? INV_VIEW_MATRIX[0].xyz : normalize(x);
	vec3 y = normalize(mix(vec3(0.0, 1.0, 0.0), cross(z, x), smoothstep(0.5, 0.95, z.y)));      // vista de cima: deita para não sumir
	w = o + (x * VERTEX.x + y * (VERTEX.y - 0.06)) * e + z * e * 0.10; meu = fract(sin(dot(o.xz, vec2(12.9898, 78.233))) * 43.7585) * 40.0;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(w, 1.0));
}
float a2(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 40.0); }
float r2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(a2(i), a2(i + vec2(1, 0)), f.x), mix(a2(i + vec2(0, 1)), a2(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y); float t = TIME + meu;
	float n = r2(vec2(p.x * 1.5 + meu, p.y * 2.2 - t * 1.9)); float m = r2(vec2(p.x * 3.6 - meu, p.y * 4.4 - t * 3.4));
	float y = p.y / (0.80 + 0.16 * r2(vec2(t * 2.1, meu))); float x = p.x + (n - 0.5) * 0.62 * y + sin(t * 2.6) * 0.07 * y * y;
	float larg = 0.50 * pow(clamp(y * 3.4, 0.0, 1.0), 0.55) * pow(clamp(1.0 - y, 0.0, 1.0), 0.72);
	float d = 1.0 - abs(x) / max(larg, 0.001); float q = clamp(d, 0.0, 1.0) * step(0.0, y) * step(y, 1.0);
	float a = smoothstep(0.0, 0.34, q - m * 0.34 * smoothstep(0.1, 0.9, y));
	float miolo = smoothstep(0.30, 0.95, q * (1.25 - y * 0.75) + m * 0.14);
	vec3 c = mix(mix(vec3(0.66, 0.06, 0.004), vec3(0.93, 0.30, 0.02), smoothstep(0.05, 0.45, q)), vec3(0.97, 0.72, 0.24), miolo);
	if (troca.a > 0.5) { float k = dot(c, vec3(0.4, 0.4, 0.2)); c = mix(troca.rgb * (0.25 + k * 1.4), vec3(1.0), smoothstep(0.55, 0.95, k) * 0.8); }
	float luz = exp(-dot((p - vec2(0.0, 0.34)) * vec2(2.3, 2.5), (p - vec2(0.0, 0.34)) * vec2(2.3, 2.5))) * 0.11 * (0.85 + 0.15 * n);
	luz *= smoothstep(1.0, 0.7, abs(p.x)) * smoothstep(1.0, 0.8, p.y) * smoothstep(0.0, 0.12, p.y);
	float ver = 1.0; vec3 r = PROJECTION_MATRIX[3][3] > 0.5 ? -INV_VIEW_MATRIX[2].xyz : w - CAMERA_POSITION_WORLD;
	if (r.y < -0.0001 && w.y > 0.02 * mesa.z) { vec2 k = w.xz + r.xz / -r.y * w.y - mesa.xy; vec2 b = max(abs(k) - mesa.zw, vec2(0.0)) / max(mesa.z, mesa.w); ver = smoothstep(0.12, 0.42, length(b)); }      // nunca tapa a mesa
	ALBEDO = (desfaz(c * clamp(forca, 0.5, 1.0)) * a + sai(mix(vec3(1.0, 0.36, 0.07), troca.rgb, troca.a) * luz * luz * 9.0) * step(0.0005, luz)) * ver; ALPHA = a * 0.94 * ver;
}
