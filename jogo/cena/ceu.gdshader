shader_type sky;
// O que está longe: a foto do cenário numa esfera ou o céu dos mundos, com sol, lua, estrelas, nuvens e aurora pela hora do dia.
// Nada aqui usa TIME: isso faria o céu dos reflexos ser refeito a cada quadro. Quem anda é vai (nuvens) e pisca (segundos), passados de fora.
#include "res://cena/tom.gdshaderinc"
uniform sampler2D foto : source_color, filter_linear_mipmap, repeat_enable; uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 forca = vec3(1.0); uniform float giro = 0.0; uniform float tem = 0.0; uniform int mundo = 0; uniform float leve = 0.0; uniform float infinito = 0.0;
uniform vec3 alto : source_color; uniform vec3 baixo : source_color; uniform float noite = 0.0; uniform vec2 recorte = vec2(0.28, 0.5);
uniform vec3 astro = vec3(0.0, 1.0, 0.0); uniform vec3 astro_cor : source_color = vec3(1.0); uniform float e_lua = 0.0; uniform float astro_tam = 1.0; uniform float fase = 0.0; uniform float astro_forca = 1.0;
uniform vec4 est = vec4(1.0, 1.0, 1.0, 0.5);      // quantas, brilho, tamanho, galáxia
uniform float nuvens = 0.4; uniform float aurora = 0.0; uniform float vai = 0.0; uniform float pisca = 0.0;
uniform float fechado = 0.0;                      // 0 aberto, 1 nuvem pesada de ponta a ponta
uniform vec4 clarao = vec4(0.0, 1.0, 0.0, 0.0);   // relâmpago: de que lado e quanto
float h3(vec3 v) { v = fract(v * vec3(0.1031, 0.1030, 0.0973)); v += dot(v, v.yzx + 33.33); return fract((v.x + v.y) * v.z); }
vec3 cor_estrela(float c) { return c < 0.55 ? mix(vec3(0.58, 0.72, 1.0), vec3(0.96, 0.97, 1.0), c / 0.55) : mix(vec3(1.0, 0.95, 0.84), vec3(1.0, 0.62, 0.34), (c - 0.55) / 0.45); }
// O céu dividido em quadradinhos pelas seis faces de um cubo: a estrela fica inteira dentro do dela, nunca cortada.
vec3 desface(vec2 u, float k) { u = tan(u * 0.78539816); vec3 v = k < 1.5 ? vec3(1.0, u) : k < 2.5 ? vec3(-1.0, u) : k < 3.5 ? vec3(u.x, 1.0, u.y) : k < 4.5 ? vec3(u.x, -1.0, u.y) : k < 5.5 ? vec3(u, 1.0) : vec3(u, -1.0); return normalize(v); }
vec3 face(vec3 d) { vec3 a = abs(d); vec3 r = a.x > a.y && a.x > a.z ? vec3(d.yz / a.x, d.x > 0.0 ? 1.0 : 2.0) : a.y > a.z ? vec3(d.xz / a.y, d.y > 0.0 ? 3.0 : 4.0) : vec3(d.xy / a.z, d.z > 0.0 ? 5.0 : 6.0); r.xy = atan(r.xy) * 1.2732395; return r; }
// Uma camada de estrelas: poucas grandes, muitas miúdas. e: quantas casas; q: quantas delas têm estrela; r: tamanho; b: brilho.
vec3 camada(vec3 d, vec3 f, float e, float q, float r, float b) {
	vec2 g = f.xy * e; vec2 i = floor(g); vec3 k = vec3(i + 300.0, f.z * 17.0 + e); float z = h3(k); if (z > q) return vec3(0.0);
	vec2 o = (vec2(h3(k + 3.1), h3(k + 5.7)) - 0.5) * 0.44; float s = z / max(q, 0.0001); float m = pow(1.0 - s, 9.0);      // m: só umas poucas são fortes
	vec2 bo = 0.5 - abs(g - i - 0.5); float l = length(d - desface((i + 0.5 + o) / e, f.z)) * e * 1.15 / (r * (0.75 + 1.1 * m)); float tr = 1.0 + 0.24 * sin(pisca * (1.3 + 2.9 * h3(k + 1.7)) + s * 90.0) * (1.0 - 0.6 * m);
	float nu = exp(-l * l * 2.4) + m * 0.14 / (1.0 + l * l * 1.3) * smoothstep(4.5, 1.5, l) * smoothstep(0.0, 0.16, min(bo.x, bo.y)); return cor_estrela(h3(k + 11.0)) * nu * b * (0.10 + 0.62 * pow(1.0 - s, 4.0) + 2.6 * m) * tr;
}
// A Via Láctea: uma faixa que atravessa o céu, com um bojo claro, o rasgo de poeira escura no meio e milhares de estrelinhas que não se separam.
vec3 galaxia(vec3 d) {
	vec3 n = vec3(0.577, 0.423, -0.699); float b = dot(d, n); if (abs(b) > 0.60) return vec3(0.0);
	vec3 u = normalize(cross(n, vec3(0.0, 1.0, 0.0))), v = cross(u, n); float l = atan(dot(d, v), dot(d, u)) * 0.15915; float nl = l - 0.15; float bojo = exp(-nl * nl * 70.0);      // l: 0 a 0,5 é a parte acima do horizonte
	vec4 a = textureLod(ruido, vec2(l * 3.0, b * 0.5 + 0.13), 0.0); vec4 f = textureLod(ruido, vec2(l * 9.0 + 0.3, b * 1.5) + (a.xy - 0.5) * 0.12, 0.0); vec4 h = textureLod(ruido, vec2(l * 23.0 + 0.6, b * 3.9) + (f.xy - 0.5) * 0.10, 0.0); float c = b + (a.x - 0.46) * 0.10;
	float larg = 0.095 + 0.095 * bojo; float nuv = 0.28 + 1.25 * smoothstep(0.25, 0.80, a.y * 0.40 + f.y * 0.35 + h.w * 0.25); float luz = exp(-c * c / (larg * larg)) * (0.40 + 0.95 * bojo) * nuv; float veu = exp(-c * c / 0.050) * (0.07 + 0.10 * bojo);
	float m = c + 0.012 + (f.x - 0.46) * 0.10 + (h.y - 0.5) * 0.05; float rasgo = exp(-m * m / (0.0012 + 0.0036 * bojo)) * (0.35 + 0.65 * smoothstep(0.36, 0.60, f.w * 0.6 + a.w * 0.4)); float ramo = smoothstep(0.50, 0.68, f.y * 0.42 + h.x * 0.30 + a.x * 0.30) * exp(-c * c / 0.014); float po = clamp(rasgo * 0.95 + ramo * 0.70, 0.0, 1.0); po = po * (0.72 + 0.28 * smoothstep(0.3, 0.7, h.w));
	float gr = 1.0; if (leve < 0.5) { vec3 w = face(d); vec2 g = w.xy * 330.0; float g1 = h3(vec3(floor(g) + 700.0, w.z)); vec2 q = fract(g) - 0.5; gr = 0.80 + 3.2 * pow(g1, 16.0) * exp(-dot(q, q) * 9.0) + 0.35 * (h.w - 0.5); }
	vec3 cor = mix(mix(vec3(0.40, 0.52, 0.90), vec3(0.78, 0.80, 0.92), smoothstep(0.3, 1.1, luz)), vec3(1.0, 0.80, 0.56), clamp(bojo * 0.95, 0.0, 1.0)); vec3 t = cor * (luz * gr + veu) * exp(-po * vec3(1.9, 2.3, 2.9));      // a poeira come mais o azul: sobra um castanho
	t += vec3(0.95, 0.20, 0.40) * smoothstep(0.60, 0.82, f.x * 0.5 + h.y * 0.5) * exp(-c * c / 0.007) * 0.20; return t * 0.30;
}
vec3 ceu_estrelado(vec3 d) {
	float hz = smoothstep(-0.02, 0.20, d.y); if (hz <= 0.0) return vec3(0.0); float q = est.x; vec3 t; vec3 f = face(d);
	if (leve > 0.5) t = camada(d, f, 34.0, q * 0.26, 0.10 * est.z, 1.1);
	else t = camada(d, f, 11.0, q * 0.24, 0.030 * est.z, 2.0) + camada(d, f, 34.0, q * 0.26, 0.066 * est.z, 0.95) + camada(d, f, 84.0, q * 0.28, 0.12 * est.z, 0.44) + camada(d, f, 170.0, q * 0.34, 0.20 * est.z, 0.20);
	t *= est.y; if (est.w > 0.01) t += galaxia(d) * est.w * 2.0;
	return t * hz;
}
// Cortinas de verdade: a mesma fita vista em várias alturas vira um pano em pé, verde embaixo e violeta em cima.
vec3 cortinas(vec3 o, float gr) {
	vec3 au = vec3(0.0); float np = leve > 0.5 ? 12.0 : 26.0; if (leve > 0.5) gr = 0.5; float sobe = leve > 0.5 ? 0.22 : 0.05; float fino = leve > 0.5 ? 170.0 : 900.0; float t = vai * 2.2; vec2 b = o.xz / (o.y + 0.07);
	for (float k = 0.0; k < np; k++) {
		float h = (k + gr) / np; vec2 q = b * (1.0 + 1.15 * h) + vec2(3.1, 1.3); vec4 d1 = textureLod(ruido, q * 0.030 + vec2(t, -t * 0.6), 2.0); vec2 w = q + (d1.xy - 0.5) * 7.0;
		float fi = abs(fract(w.y * 0.155 + w.x * 0.03 + textureLod(ruido, w * 0.021 + t * 0.7, 2.0).y * 0.9) - 0.5); float fita = exp(-fi * fi * fino) + 0.14 * exp(-fi * 11.0);
		float tira = leve > 0.5 ? 0.7 : 0.18 + 1.5 * pow(textureLod(ruido, vec2(w.x * 0.33 + t * 3.0, w.y * 0.020), 0.0).w, 1.7) + 0.5 * textureLod(ruido, vec2(w.x * 1.1 - t * 5.0, 0.3), 0.0).y; float onde = smoothstep(0.34, 0.60, textureLod(ruido, q * 0.019 + vec2(0.37, t * 0.5), 3.0).w + 0.10 * aurora);
		float v = smoothstep(0.0, sobe, h) * exp(-h * 3.4) * fita * tira * onde; au += mix(mix(vec3(0.16, 1.0, 0.42), vec3(0.08, 0.74, 0.62), smoothstep(0.08, 0.34, h)), vec3(0.60, 0.16, 0.90) * 1.5, smoothstep(0.22, 0.75, h)) * v; if (h < 0.08) au += vec3(0.85, 0.16, 0.42) * v * 0.30;
	}
	return au * (leve > 0.5 ? 5.0 : 8.5) / np * smoothstep(0.02, 0.16, o.y);
}
// As nuvens do céu: altura de verdade não há, mas a diferença para o lado do sol vira luz e sombra.
float massa(vec2 q, float fino) { float n = textureLod(ruido, q * 0.075 + vai, 0.0).x * 0.46 + textureLod(ruido, q * 0.19 - vai * 0.6, 0.0).y * 0.34; return n + (fino > 0.5 ? textureLod(ruido, q * 0.52 + vai * 1.5, 0.0).w * 0.15 + textureLod(ruido, q * 1.5 + vai * 2.3, 0.0).y * 0.06 : 0.105); }
void sky() {
	vec3 cima = lin(alto), pe = lin(baixo); vec3 d = EYEDIR; vec3 o = d; float c = cos(giro), s = sin(giro); d.xz = vec2(c * d.x - s * d.z, s * d.x + c * d.z); vec3 t; float ab = 1.0; if (infinito > 0.5 && o.y < 0.0) { o.y = -o.y * 0.9; cima = mix(cima, pe, 0.35); }
	if (mundo > 0) {
		t = mix(pe, cima, smoothstep(0.0, 0.50, o.y)); if (mundo == 2) { vec3 e = o * 1.1; vec2 u = vec2(atan(o.x, o.z) * 0.3183, o.y * 0.7); float n = texture(ruido, u + 0.1).x; float n2 = texture(ruido, u * 2.0 + n * 0.12).y; float hz = smoothstep(-0.02, 0.35, o.y); t += vec3(0.46, 0.18, 0.55) * hz * smoothstep(0.45, 0.9, n * 0.6 + n2 * 0.4) + vec3(0.08, 0.30, 0.46) * hz * smoothstep(0.5, 0.95, texture(ruido, u * 1.3 + 0.6).z); }
	}
	else if (tem > 0.5) { float u = atan(d.x, -d.z) / 6.2831853 + 0.5; t = lin(textureLod(foto, vec2(u, acos(clamp(d.y, -1.0, 1.0)) / 3.14159265), 0.0).rgb); ab = smoothstep(recorte.x, recorte.y, max(t.b, t.g)) * smoothstep(0.0, 0.15, d.y); if (noite > 0.0) t = mix(t, mix(vec3(0.05), t, 0.45), ab * noite); }
	else t = mix(pe, cima, smoothstep(-0.25, 0.6, d.y));
	t *= forca; bool ceu = mundo == 1 || mundo == 2 || (mundo == 0 && tem > 0.5 && noite > 0.0);
	if (ceu && ab > 0.0) {
		float fe = mundo == 2 ? 0.0 : fechado; float tapa = 0.0; float rel = 0.8; vec3 nv = vec3(0.0); float cob = max(nuvens, fe); float ceuv = 1.0 - smoothstep(0.35, 0.95, fe);      // ceuv: quanto ainda se vê de astro
		if (cob > 0.01 && o.y > 0.0 && mundo != 2) {
			vec2 q = o.xz / (o.y + 0.16); float n = massa(q, 1.0 - leve); float lim = mix(0.86, 0.30, nuvens); lim = mix(lim, -0.25, smoothstep(0.0, 1.0, fe)); float dia = 1.0 - noite;
			vec2 pa = o.xz - astro.xz * 1.0; pa = pa / max(length(pa), 0.05); float som = n - massa(q - pa * 0.42, 0.0); float esp = smoothstep(lim, lim + 0.42, n); float vol = clamp(0.5 + som * 3.2, 0.0, 1.0);      // vol: 1 = a cara virada para o sol
			tapa = smoothstep(lim, lim + 0.17, n) * smoothstep(0.0, 0.14, o.y); tapa = max(tapa, fe * fe * smoothstep(-0.02, 0.10, o.y)); float luz = pow(max(dot(o, astro), 0.0), 6.0);
			vec3 clara = mix(pe * 1.15, vec3(1.0), 0.80 * dia), escura = mix(cima, pe, 0.55) * mix(0.72, 0.80, dia) + vec3(0.04) * dia; nv = mix(escura, clara, clamp(vol * 0.80 + 0.30 - esp * 0.36, 0.0, 1.0)); nv += lin(astro_cor) * astro_forca * (luz * 0.22 + pow(max(dot(o, astro), 0.0), 60.0) * 0.5) * (1.0 - esp * 0.7) * mix(1.0, 0.55, noite);
			if (fe > 0.0) {      // céu fechado: barrigas de nuvem escuras, com frestas mais claras entre elas
				float m2 = textureLod(ruido, q * vec2(0.11, 0.16) + vec2(-vai * 1.7, vai), 0.0).y; float m3 = textureLod(ruido, q * 0.33 + vai * 2.1 + m2 * 0.10, 0.0).w; float bar = n * 0.55 + m2 * 0.35 + m3 * 0.20; float fr = smoothstep(0.66, 0.36, bar);
				vec3 bs = mix(vec3(dot(mix(pe, cima, 0.4), vec3(0.3, 0.55, 0.15))), mix(pe, cima, 0.4), 0.5); vec3 cz = bs * mix(1.0, 0.72, fe) * mix(0.52, 1.28, fr) * (0.90 + 0.5 * (som * 2.5)); cz = mix(pe * mix(1.0, 0.80, fe), cz, smoothstep(-0.02, 0.22, o.y)); nv = mix(nv, cz, smoothstep(0.0, 0.7, fe)); rel = 0.15 + 1.5 * fr;
			}
			// uma segunda camada, alta e fina, que as grossas tapam
			if (leve < 0.5 && fe < 0.9) { vec2 f = o.xz / (o.y + 0.30); float ci = smoothstep(0.50, 0.92, textureLod(ruido, f * vec2(0.11, 0.035) + vai * 0.4, 0.0).y * 0.62 + textureLod(ruido, f * vec2(0.47, 0.12) - vai * 0.3, 0.0).x * 0.42) * nuvens * 0.55 * smoothstep(0.02, 0.25, o.y); t = mix(t, clara * mix(1.0, 0.55, noite), ci * mix(1.0, 0.35, noite)); }
		}
		float n_ = mundo == 2 ? 1.0 : smoothstep(0.45, 1.0, noite) * ceuv; if (n_ > 0.02 && !AT_CUBEMAP_PASS) t += (ceu_estrelado(d) * (1.0 - 0.65 * e_lua * smoothstep(0.30, 0.0, acos(clamp(dot(o, astro), -1.0, 1.0))) * step(0.01, astro_tam))) * n_ * ab * (1.0 - tapa);
		if (mundo != 2 && astro_tam > 0.01 && ceuv > 0.0) {
			float a = dot(o, astro); vec3 ac = lin(astro_cor); float r = 0.030 * astro_tam; float an = acos(clamp(a, -1.0, 1.0));
			if (e_lua < 0.5) { t += ac * (exp(-an * 5.0) * 0.28 + exp(-an * 22.0) * 0.5) * ab * astro_forca * ceuv; if (!AT_CUBEMAP_PASS) t = mix(t, vec3(1.0, 0.95, 0.82), smoothstep(r, r * 0.86, an) * ab * (1.0 - tapa * 0.8) * ceuv); }
			else {
				r *= 1.15; float cheia = 0.25 + 0.75 * (0.5 + 0.5 * cos(fase * 6.2831853)); t += ac * (exp(-max(an - r, 0.0) * 9.0) * 0.09 + exp(-max(an - r, 0.0) * 60.0) * 0.20 + exp(-pow((an - r - 0.20) * 34.0, 2.0)) * 0.018) * ab * astro_forca * ceuv * cheia;
				if (an < r) {
					vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), astro)), y = cross(astro, x); vec2 v = vec2(dot(o, x), dot(o, y)) / r; float z = sqrt(max(0.0, 1.0 - dot(v, v))); vec2 w = v / (0.55 + 0.45 * z + 0.35);      // dobra na beirada: bola, não disco
					float li = smoothstep(-0.06, 0.16, dot(normalize(vec3(v, z)), vec3(sin(fase * 6.2831853), 0.0, cos(fase * 6.2831853)))); float ma = textureLod(ruido, w * 0.17 + vec2(0.18, 0.62), 1.0).x; float mar = smoothstep(0.42, 0.53, ma * 0.72 + textureLod(ruido, w * 0.45 + 0.3, 1.0).y * 0.28); float gr = textureLod(ruido, w * 0.9 + 0.7, 0.0).w - 0.5;
					vec2 cr = w * 4.2 + vec2(0.3, 2.7); vec2 ci = floor(cr); float bu = 0.0; for (int k = 0; k < 4; k++) { vec2 e = ci + vec2(float(k % 2), float(k / 2)) - 0.0; float hh = h3(vec3(e, 5.0)); vec2 q = cr - e - vec2(h3(vec3(e, 1.0)), h3(vec3(e, 2.0))); float l = length(q) / (0.07 + 0.20 * hh * hh); bu += smoothstep(1.0, 0.75, l) * -0.10 + exp(-pow((l - 1.0) * 5.0, 2.0)) * 0.12; }
					vec3 sol = mix(vec3(0.80, 0.81, 0.84), vec3(0.30, 0.33, 0.40), (1.0 - mar) * 0.9) * (1.0 + gr * 0.30 + bu) * (0.84 + 0.16 * z); t = mix(t, sol * (0.035 + li) * mix(vec3(1.0), ac / max(max(ac.r, ac.g), max(ac.b, 0.01)), 0.35), smoothstep(r, r * 0.965, an) * ab * (1.0 - tapa * 0.85) * ceuv);
				}
			}
		}
		if (aurora > 0.01 && o.y > 0.02 && ceuv > 0.0 && mundo != 2) { vec3 cz = cortinas(o, AT_CUBEMAP_PASS ? 0.5 : fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))))) * aurora * (1.0 - tapa) * max(noite, 0.2) * ab * ceuv; t += cz / (1.0 + cz * 1.1); }
		if (clarao.w > 0.0) { float a = max(dot(normalize(o + vec3(0.0, 0.001, 0.0)), clarao.xyz), 0.0); nv = nv * (1.0 + clarao.w * (0.8 + 5.0 * pow(a, 4.0))) + vec3(0.62, 0.70, 1.0) * clarao.w * (0.03 + 0.45 * pow(a, 7.0)) * (0.3 + 0.7 * tapa) * rel; t += vec3(0.5, 0.58, 0.8) * clarao.w * (0.04 + 0.22 * pow(a, 3.0)) * smoothstep(-0.05, 0.10, o.y); }
		t = mix(t, nv * forca, tapa * (0.94 + 0.06 * fe) * ab);
	}
	// nos reflexos e na luz do céu: menos azul, e a metade de baixo é chão, não céu. O disco do sol fica de fora e o branco tem teto:
	// desfaz() leva o quase branco a 16 vezes, e um ponto desses na foto pequena dos reflexos vira um quadrado claro na água
	if (AT_CUBEMAP_PASS) { t = min(t, vec3(0.84)); float g = dot(t, vec3(0.3, 0.59, 0.11)); t = mix(vec3(g), t, 0.42); if (infinito < 0.5) t *= mix(vec3(1.0), vec3(0.34, 0.31, 0.27), smoothstep(0.03, -0.20, EYEDIR.y)); }
	COLOR = desfaz(min(t, vec3(0.97)));
}
