shader_type spatial;
render_mode cull_back;
stencil_mode write, compare_always, 1;
// O corpo de um dado: resina, metal, pedra, lava, gelo. Os desenhos de cada estilo da Ficha, feitos na conta.
#include "res://cena/piso.gdshaderinc"
uniform vec3 corpo : source_color = vec3(0.8, 0.6, 0.2); uniform vec3 corpo2 : source_color = vec3(0.3, 0.2, 0.05); uniform vec3 aresta : source_color = vec3(1.0, 0.9, 0.6); uniform vec3 cor_p : source_color = vec3(1.0); uniform vec3 aura : source_color = vec3(0.0);
uniform float brilho = 0.5; uniform float metal = 0.0; uniform float solido = 1.0; uniform int padrao = 0; uniform float some = 0.0;
varying vec3 lp; varying vec2 fu;
void vertex() { VERTEX = VERTEX + vec3(0.0); lp = VERTEX; fu = UV; }
float nz(vec3 p) { return (texture(ruido, p.xy).x + texture(ruido, p.yz + 0.37).x + texture(ruido, p.zx + 0.71).x) / 3.0; }
float veio(vec3 p, float l) { float a = texture(ruido, p.xy + p.z * 0.31).y; return 1.0 - smoothstep(0.0, l, abs(a - 0.5)); }
vec3 cel(vec2 v) { vec2 i = floor(v), f = fract(v); float h = h1(i); vec2 c = vec2(0.3 + 0.4 * h1(i + 3.1), 0.3 + 0.4 * h1(i + 7.7)); return vec3(length(f - c), h, atan(f.y - c.y, f.x - c.x)); }
vec3 matiz(float h) { return clamp(abs(fract(h + vec3(0.0, 0.667, 0.333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }
void fragment() {
	float ar = COLOR.r; float fr = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0); float t = TIME; float r = length(fu); float an = atan(fu.y, fu.x);
	float prof = clamp(0.5 + 0.5 * dot(normalize(lp), normalize((inverse(MODEL_MATRIX) * vec4(0.3, 1.0, 0.2, 0.0)).xyz)), 0.0, 1.0);
	vec3 c = mix(corpo2, corpo, smoothstep(0.05, 0.85, prof)); vec3 em = vec3(0.0); float rug = mix(0.62, 0.10, brilho); float q = 0.0; bool aceso = aura.r + aura.g + aura.b > 0.01;
	if (solido < 0.95) { float den = nz(lp * 0.16 + NORMAL * 0.05); c = mix(mix(c, corpo2, 0.38), corpo * 1.10, pow(fr, 1.8) * 0.8) * (0.70 + 0.5 * den); em += corpo2 * (1.0 - solido) * 0.30 * (1.0 - fr); }      // resina: a luz atravessa
	if (padrao == 1) q = smoothstep(0.54, 0.60, nz(lp * 0.55)) * 0.75;      // manchas, amassado, furos
	else if (padrao == 2) { float w = length(lp.yz * vec2(1.0, 0.7) + nz(lp * 0.11) * 0.9); q = smoothstep(0.25, 1.0, sin(w * 34.0) * 0.5 + 0.5) * 0.55 + nz(vec3(lp.x * 0.1, lp.yz * 1.4)) * 0.25; }
	else if (padrao == 3) { float l = 1.0 - smoothstep(0.012, 0.03, abs(r - 0.80)); float u = floor((an + 3.1416) * 2.55); vec2 g = vec2(fract((an + 3.1416) * 2.55) - 0.5, (r - 0.90) * 7.0); float ru = step(abs(g.x + (h1(vec2(u, 2.0)) - 0.5) * 0.5), 0.09) * step(abs(g.y), 0.42) + step(abs(g.y - (h1(vec2(u, 5.0)) - 0.5) * 0.6), 0.10) * step(abs(g.x), 0.28); q = max(l, ru * step(0.82, r)); if (aceso) em += cor_p * q * (0.8 + 0.4 * sin(t * 2.0 + an)); }
	else if (padrao == 4) { c = mix(c, mix(vec3(0.16, 0.04, 0.34), vec3(0.02, 0.14, 0.34), nz(lp * 0.14 + 0.2)), smoothstep(0.42, 0.62, nz(lp * 0.20 + t * 0.003)) * 0.9); for (float i = 0.0; i < 2.0; i++) { vec3 s = cel(fu * (5.0 + i * 5.0) + lp.xy * 2.0 + i * 11.0); em += cor_p * (1.0 - smoothstep(0.0, 0.10 - i * 0.02, s.x)) * step(0.45, s.y) * (0.5 + 0.5 * sin(t * (1.0 + s.y * 3.0) + s.y * 40.0)) * 1.3; } }
	else if (padrao == 5) { float l = veio(lp * 0.21, 0.055); q = l; if (aceso) { em += cor_p * l * (1.0 + 0.5 * sin(t * 1.7 + lp.x * 3.0)); c *= 0.8; } }
	else if (padrao == 6) { vec2 v = fu * 3.2 + lp.xz * 1.4 - vec2(0.0, t * 0.12); vec3 s = cel(v); float o = 0.10 + 0.16 * s.y; q = (1.0 - smoothstep(0.02, 0.05, abs(s.x - o))) * 0.7 + (1.0 - smoothstep(0.0, 0.05, length(vec2(s.x - o * 0.5, 0.06)))) * 0.2; }
	else if (padrao == 7) { float g = smoothstep(0.45, 0.66, nz(lp * 0.9) + r * 0.16); q = g * 0.7; float k = h1(floor(fu * 26.0)); em += cor_p * step(0.985, k) * pow(max(0.0, sin(t * 2.0 + k * 90.0)), 8.0); }
	else if (padrao == 8) { q = max(veio(lp * 0.15 + nz(lp * 0.3) * 0.10, 0.035), veio(lp * 0.34 + 0.4, 0.018) * 0.6) * 0.85; if (aceso) em += cor_p * q * 0.55; }
	else if (padrao == 9) { c = mix(vec3(0.15), matiz(fract(COLOR.g * 1.618 + t * 0.06 + r * 0.06)), 0.86); }
	else if (padrao == 10) { float l = 1.0 - smoothstep(0.0, 0.03, abs(texture(ruido, fu * 0.13 + vec2(floor(t * 7.0) * 0.173, lp.z * 0.1)).y - 0.5)); q = l; em += cor_p * l * (0.5 + step(0.5, h1(vec2(floor(t * 9.0), COLOR.g)))) * 0.9; c *= 0.75 + 0.5 * nz(lp * 0.2 + t * 0.01); }
	else if (padrao == 11) q = smoothstep(0.42, 0.50, abs(fract((fu.x + fu.y) * 1.5) - 0.5) * 2.0 - 0.02) * 0.95;
	else if (padrao == 12) { float p = texture(ruido, fu * 1.3 + lp.xy).y * 0.6 + texture(ruido, fu * 2.7 + lp.yz).z * 0.4; c *= 0.62 + 0.75 * p; c += corpo * pow(fr, 1.5) * 0.6; rug = 1.0; }
	else if (padrao == 13) { vec3 s = cel(fu * 5.0 + lp.xy); q = 0.0; float k = (1.0 - smoothstep(0.10, 0.14, s.x * (1.0 + 0.7 * abs(sin(s.z + s.y * 9.0))))) * step(0.25, s.y); c = mix(c, cor_p.r + cor_p.g + cor_p.b > 2.9 ? mix(vec3(1.0), matiz(s.y * 7.0), 0.75) : cor_p, k); }
	else if (padrao == 14) { vec2 v = fu * 2.4; vec2 h = vec2(1.0, 1.732); vec2 a = mod(v, h) - h * 0.5, b = mod(v + h * 0.5, h) - h * 0.5; vec2 g = abs(dot(a, a) < dot(b, b) ? a : b); q = smoothstep(0.43, 0.48, max(g.x, dot(g, vec2(0.5, 0.866)))); if (aceso) em += cor_p * q * 0.5; }
	else if (padrao == 15) { q = smoothstep(0.55, 0.8, sin((r * 3.0 - an / 6.2832 - t * 0.08) * 6.2832) * 0.5 + 0.5) * 0.7; }
	else if (padrao == 16) { q = (1.0 - smoothstep(0.03, 0.07, abs(fract(r * 2.6 - t * 0.35) - 0.5))) * 0.8; if (aceso) em += cor_p * q * 0.4; }
	else if (padrao == 17) { float k = fu.x * 0.8 + fu.y * 2.2 + h1(vec2(COLOR.g, 3.0)) * 3.0; q = (1.0 - smoothstep(0.02, 0.05 + 0.03 * sin(fu.x * 4.0), abs(fract(k * 0.55) - 0.5))) * step(abs(fu.x), 0.8); }
	else if (padrao == 18) { float y = 0.25 + 0.22 * sin(fu.x * 5.0 + COLOR.g * 30.0) + 0.1 * sin(fu.x * 11.0); q = smoothstep(y - 0.03, y + 0.03, fu.y); }
	c = mix(c, cor_p, clamp(q, 0.0, 1.0) * (aceso ? 0.6 : 0.85)); c = mix(c, aresta, smoothstep(0.25, 0.8, ar) * (padrao == 12 ? 0.0 : 0.85)); em += aura * pow(fr, 2.5) * 0.7;
	ALBEDO = tingir(c) * (1.0 - some * 0.6); ROUGHNESS = rug; METALLIC = metal * 0.55; SPECULAR = 0.35 + 0.45 * brilho; EMISSION = tingir(em) * (1.0 - some) + tingir(c) * (metal * 0.16 + 0.05) + tingir(vec3(1.0)) * pow(fr, 3.5) * brilho * 0.20;
}
