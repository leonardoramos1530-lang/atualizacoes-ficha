shader_type spatial;
// Tampo da mesa. tipo: 0 liso, 1 madeira, 2 pedra, 3 feltro, 4 futurista, 5 mármore, 6 couro, 7 pergaminho, 8 gelo, 9 metal, 10 brasa, 11 grama, 12 areia, 13 água, 14 estrelas, 15 terra, 16 neve
#include "res://cena/comum.gdshaderinc"
uniform int tipo = 1;
uniform vec3 cor1 : source_color = vec3(0.5);
uniform vec3 cor2 : source_color = vec3(0.3);
uniform sampler2D imagem : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool tem_imagem = false;
uniform int modo = 0;                // 0 preenche, 1 inteira, 2 estica, 3 repete
uniform float aumento = 1.0;
uniform vec2 desvio = vec2(0.0);
uniform float vira = 0.0;
uniform float asp = 1.0;             // largura da imagem dividida pela altura
uniform vec2 medida = vec2(10.0);    // área de jogo
uniform bool solta = false;           // tabuleiro que anda: o desenho vai junto com ele
varying vec3 p;
void vertex() { VERTEX = VERTEX + vec3(0.0); p = solta ? VERTEX : (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 u = p.xz; float px = length(fwidth(u)); float perto = 1.0 - smoothstep(0.02, 0.12, px);
	vec3 c = cor1; float r = 0.8; float m = 0.0; float esp = 0.35; float bo = 0.0;
	if (tipo == 1) {
		float tab = floor(u.y / 2.4); float x = u.x + h1(vec2(tab, 3.0)) * 40.0; float fim = floor(x / 14.0);
		float s = h1(vec2(tab, fim)); float veio = fbm(vec2(x * 0.35 + s * 30.0, u.y * 5.0 + s * 9.0 + fbm(vec2(x * 0.25, u.y)) * 1.5));
		c = mix(cor2, cor1, 0.35 + 0.5 * veio + (s - 0.5) * 0.25); c *= 1.0 - 0.10 * perto * vn(vec2(x * 3.0, u.y * 60.0));
		float jy = abs(fract(u.y / 2.4) - 0.5) * 2.0, jx = abs(fract(x / 14.0) - 0.5) * 2.0;
		float junta = max(smoothstep(1.0 - 0.012 - px / 2.4, 1.0, jy), smoothstep(1.0 - 0.003 - px / 14.0, 1.0, jx)); c = mix(c, cor2 * 0.35, junta * 0.8); r = 0.55 + 0.2 * veio; bo = (veio - junta * 1.5) * 0.02;
	} else if (tipo == 2) {
		vec2 g = u / 3.0; g.x += mod(floor(g.y), 2.0) * 0.5; vec2 id = floor(g); vec2 f = abs(fract(g) - 0.5) * 2.0;
		float n = fbm(u * 0.9 + h1(id) * 20.0); c = mix(cor2, cor1, 0.25 + 0.7 * n + (h1(id) - 0.5) * 0.3); c *= 1.0 - 0.12 * perto * vn(u * 22.0);
		float junta = smoothstep(0.965 - px / 1.5, 0.995, max(f.x + (vn(u * 4.0) - 0.5) * 0.03, f.y + (vn(u * 4.0 + 9.0) - 0.5) * 0.03)); c = mix(c, cor2 * 0.4, junta); r = 0.9; bo = (n - junta * 2.0) * 0.03;
	} else if (tipo == 3) { c = mix(cor2, cor1, 0.55 + 0.35 * fbm(u * 1.3)); c *= 1.0 - 0.16 * perto * h1(floor(u * 90.0)); r = 1.0; esp = 0.1; }
	else if (tipo == 4) {
		vec2 g = abs(fract(u / 6.0) - 0.5) * 6.0; float d = min(3.0 - g.x, 3.0 - g.y); c = mix(cor2, cor1, 0.12 + 0.08 * fbm(u));
		float l = 1.0 - smoothstep(0.02, 0.05 + px, d); EMISSION = cor1 * (l * 0.9 + 0.12 * (1.0 - smoothstep(0.0, 0.5, d))); r = 0.3; m = 0.4;
	} else if (tipo == 5) { float w = fbm(u * 0.25 + 3.0 * vec2(fbm(u * 0.2), fbm(u * 0.2 + 9.0))); float v = 1.0 - smoothstep(0.0, 0.05 + px * 0.2, abs(w - 0.48)); float v2 = 1.0 - smoothstep(0.0, 0.02 + px * 0.2, abs(fbm(u * 0.7 + 4.0) - 0.5)); c = mix(cor1, cor2, clamp(v * 0.75 + v2 * 0.28 + fbm(u * 0.5) * 0.12, 0.0, 1.0)); r = 0.16; esp = 0.5; }
	else if (tipo == 6) { float n = fbm(u * 0.5); vec2 q = u * 5.0; vec2 i = floor(q); float d = 1.0; for (int a = -1; a < 2; a++) for (int b = -1; b < 2; b++) { vec2 o = vec2(float(a), float(b)); d = min(d, distance(fract(q), o + vec2(h1(i + o), h1(i + o + 7.0)))); } c = mix(cor2, cor1, 0.35 + 0.6 * n); c *= 1.0 - 0.22 * perto * smoothstep(0.35, 0.8, d); r = 0.5 + 0.15 * n; bo = -d * 0.012 * perto; }
	else if (tipo == 7) { float n = fbm(u * 0.35), q = fbm(u * 1.4 + 5.0); c = mix(cor2, cor1, smoothstep(0.15, 0.7, n * 0.6 + q * 0.4)); c *= 1.0 - 0.07 * perto * vn(u * vec2(60.0, 14.0)); r = 0.95; esp = 0.1; }
	else if (tipo == 8) { float n = fbm(u * 0.35); float t = 1.0 - smoothstep(0.0, 0.018 + px * 0.25, abs(fbm(u * 0.45 + vec2(fbm(u * 0.8))) - 0.5)); c = mix(cor2, cor1, 0.3 + 0.7 * n); c = mix(c, vec3(1.0), t * 0.55); r = 0.12 + 0.25 * fbm(u * 1.1); esp = 0.6; }
	else if (tipo == 9) { vec2 f = abs(fract(u / 4.5) - 0.5) * 4.5; float j = smoothstep(2.25 - 0.04 - px, 2.25, max(f.x, f.y)); float reb = 1.0 - smoothstep(0.09, 0.11 + px, distance(f, vec2(1.98))); c = mix(cor2, cor1, 0.5 + 0.3 * fbm(u * vec2(0.4, 9.0))); c = mix(c, cor2 * 0.3, j); c = mix(c, cor1 * 1.2, reb); r = 0.42; m = 0.7; bo = reb * 0.05 - j * 0.04; }
	else if (tipo == 10) { vec2 q = u * 0.45 + 0.4 * vec2(fbm(u * 0.5), fbm(u * 0.5 + 8.0)); vec2 i = floor(q); float a1 = 9.0, a2 = 9.0; for (int a = -1; a < 2; a++) for (int b = -1; b < 2; b++) { vec2 o = vec2(float(a), float(b)); float d = distance(fract(q), o + vec2(h1(i + o), h1(i + o + 7.0))); if (d < a1) { a2 = a1; a1 = d; } else a2 = min(a2, d); } float f = 1.0 - smoothstep(0.0, 0.10 + px * 0.3, a2 - a1); c = mix(cor2, cor2 * 2.2, fbm(u * 1.2)); EMISSION = cor1 * f * (0.9 + 0.5 * sin(TIME * 0.9 + vn(u * 0.6) * 9.0)); r = 0.85; bo = -f * 0.05; }
	else if (tipo == 11) { float n = fbm(u * 0.5), q = vn(u * 7.0); c = mix(cor2, cor1, 0.2 + 0.65 * n + 0.25 * perto * q); c *= 0.9 + 0.2 * perto * vn(u * vec2(38.0, 30.0)); r = 1.0; esp = 0.05; bo = n * 0.03; }
	else if (tipo == 12) { float o = sin(u.y * 2.6 + 4.0 * fbm(u * 0.35)) * 0.5 + 0.5; c = mix(cor2, cor1, 0.45 + 0.35 * fbm(u * 0.6) + 0.18 * o); c *= 0.94 + 0.1 * perto * h1(floor(u * 60.0)); r = 1.0; esp = 0.1; bo = o * 0.03; }
	else if (tipo == 13) { vec2 w = u * 0.5; float a = vn(w + TIME * 0.18) + vn(w * 1.9 - TIME * 0.22) * 0.5 + vn(w * 4.1 + vec2(TIME * 0.3, 0.0)) * 0.25; c = mix(cor2, cor1, smoothstep(0.5, 1.35, a)); c += vec3(0.5) * smoothstep(1.34, 1.5, a); r = 0.08; esp = 0.6; bo = a * 0.04; }
	else if (tipo == 14) { float n = fbm(u * 0.14 + 4.0), q = fbm(u * 0.3 + 11.0); c = vec3(0.0); EMISSION = mix(cor2 * 0.25, cor1 * 0.55, smoothstep(0.35, 0.8, n)) + cor1.brg * 0.16 * smoothstep(0.5, 0.8, q); for (int k = 0; k < 3; k++) { vec2 g = u * (1.1 + float(k)); vec2 i = floor(g); float s = h1(i + float(k) * 31.0); if (s > 0.8) EMISSION += vec3(0.9, 0.95, 1.0) * (1.0 - smoothstep(0.0, 0.05 + px, distance(fract(g), vec2(0.2) + 0.6 * vec2(h1(i + 3.0), h1(i + 5.0))))) * (0.5 + 0.5 * sin(TIME * (1.0 + s * 2.0) + s * 99.0)); } r = 0.3; }
	else if (tipo == 15) { float n = fbm(u * 0.7); float pe = smoothstep(0.62, 0.7, vn(u * 2.3)); c = mix(cor2, cor1, 0.2 + 0.8 * n); c = mix(c, cor1 * 1.25, pe * 0.35 * perto); r = 1.0; esp = 0.1; bo = (n + pe * 0.4) * 0.04; }
	else if (tipo == 16) { float n = fbm(u * 0.45); c = mix(cor2, cor1, smoothstep(0.1, 0.55, n)); c += 0.25 * perto * step(0.985, h1(floor(u * 40.0))); r = 0.85; esp = 0.3; bo = n * 0.08; }
	else { c = cor1; }
	if (tem_imagem) {
		vec2 q = u / medida - desvio; float cs = cos(vira), sn = sin(vira); float am = medida.x / medida.y; vec2 e = vec2(q.x * am, q.y); e = vec2(cs * e.x - sn * e.y, sn * e.x + cs * e.y); bool deitada = abs(sn) > 0.7; float area = deitada ? 1.0 / am : am; if (deitada) e *= 1.0 / am;
		vec2 t; if (modo == 2) t = vec2(e.x / area, e.y); else if (modo == 3) t = vec2(e.x / asp, e.y) * 4.0; else { float k = modo == 0 ? max(area / asp, 1.0) : min(area / asp, 1.0); if (modo == 1) k = max(1.0, area / asp); t = modo == 0 ? vec2(e.x / asp, e.y) / max(area / asp, 1.0) : vec2(e.x / asp, e.y) / min(1.0, area / asp); }
		t = t / aumento + 0.5; vec2 dx = dFdx(t), dy = dFdy(t); bool dentro = abs(u.x) <= medida.x * 0.5 && abs(u.y) <= medida.y * 0.5; if (dentro && (modo == 3 || (all(greaterThanEqual(t, vec2(0.0))) && all(lessThanEqual(t, vec2(1.0)))))) { vec4 im = textureGrad(imagem, t, dx, dy); c = mix(c, im.rgb, im.a); EMISSION *= 1.0 - im.a; r = mix(r, 0.85, im.a); m *= 1.0 - im.a; bo *= 1.0 - im.a; }
	}
	if (bo != 0.0 && px < 0.25) { vec3 vx = dFdx(VERTEX), vy = dFdy(VERTEX); float hx = dFdx(bo), hy = dFdy(bo); vec3 n0 = NORMAL; vec3 r1 = cross(vy, n0), r2 = cross(n0, vx); float de = dot(vx, r1); NORMAL = normalize(abs(de) * n0 - sign(de) * (hx * r1 + hy * r2)); }
	ALBEDO = c; ROUGHNESS = r; SPECULAR = esp; METALLIC = m;
}
