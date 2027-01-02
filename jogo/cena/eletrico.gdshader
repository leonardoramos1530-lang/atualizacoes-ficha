shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, fog_disabled;
// Raio: um risco torto que muda de forma várias vezes por segundo, com galhos. O plano gira em pé para ficar de frente.
#include "res://cena/tom.gdshaderinc"
uniform vec3 cor : source_color = vec3(0.6, 0.75, 1.0); uniform float vida = 1.0; uniform float passo = 11.0; uniform float fino = 1.0; uniform float asp = 0.4; uniform float pausa = 0.0;      // pausa: 0 sempre aceso; perto de 1, só de vez em quando
varying flat float meu;
void vertex() { vec3 o = MODEL_MATRIX[3].xyz; vec3 z = CAMERA_POSITION_WORLD - o; z.y = 0.0; z = normalize(z + vec3(0.0001, 0.0, 0.0)); vec3 x = vec3(z.z, 0.0, -z.x); float ex = length(MODEL_MATRIX[0].xyz), ey = length(MODEL_MATRIX[1].xyz); meu = fract(sin(dot(o.xz, vec2(12.98, 78.23))) * 437.58) * 50.0; POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(o + x * VERTEX.x * ex + MODEL_MATRIX[1].xyz / ey * VERTEX.y * ey, 1.0)); }
float a1(float x) { return fract(sin(x * 91.34) * 4375.85); }
float torto(float y, float s) { float r = 0.0, a = 1.0; for (float k = 3.0; k < 60.0; k *= 2.3) { float i = floor(y * k), f = fract(y * k); r += (mix(a1(i + s + k), a1(i + 1.0 + s + k), f) - 0.5) * a; a *= 0.5; } return r; }
void fragment() {
	if (pausa > 0.0 && a1(floor(TIME * 2.3 + meu) * 0.731 + meu) < pausa) discard;
	float y = 1.0 - UV.y; float x = (UV.x - 0.5) * 2.0; float s = floor(TIME * passo + meu) * 7.13 + meu; float pe = smoothstep(0.0, 0.18, y); float c = torto(y, s) * 0.55 * pe; float d = abs(x - c); float px = fwidth(x); float l = 0.018 * fino + px * 0.7; float i = exp(-d / l * 1.1) + 0.35 * exp(-d * 9.0);
	for (float g = 0.0; g < 4.0; g++) { float y0 = 0.25 + 0.7 * a1(s + g * 5.1); float q = y0 - y; if (q > 0.0 && q < 0.3) { float la = a1(s + g) > 0.5 ? 1.0 : -1.0; float b = torto(y0, s) * 0.55 + la * q * (1.1 + a1(g + s * 0.3)) + torto(y, s + g * 11.0) * 0.28 * smoothstep(0.0, 0.1, q); i += exp(-abs(x - b) / (l * 0.6)) * (1.0 - q / 0.3) * 0.7; } }
	i *= smoothstep(1.0, 0.75, abs(x)) * smoothstep(1.0, 0.94, y); float pis = 0.75 + 0.25 * a1(s); ALBEDO = sai((cor * i * 1.1 + vec3(max(i - 0.75, 0.0)) * 1.6) * vida * pis); ALPHA = clamp(i * vida, 0.0, 1.0);
}
