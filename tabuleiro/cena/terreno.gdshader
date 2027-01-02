shader_type spatial;
render_mode cull_back;
// Chão dos mundos sem fim: oito pisos com peso em cada ponto, rocha nas encostas e a malha de combate desenhada por cima.
#include "res://cena/piso.gdshaderinc"
uniform int camada[8]; uniform vec3 tons[8]; uniform vec3 tom_rocha = vec3(1.0);
uniform bool com_malha = true; uniform vec2 centro = vec2(0.0); uniform vec4 lava = vec4(0.0);      // lava: x ligada, y nível
uniform bool longe = false; uniform sampler2D perto : filter_nearest, repeat_enable; uniform float malha_raio = 64.0;
varying vec3 p; varying vec3 n; varying vec4 w1; varying vec4 w2;
void vertex() { VERTEX = VERTEX + vec3(0.0); p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = NORMAL; w1 = COLOR; w2 = CUSTOM0; }
void fragment() {
	if (cortado(p)) discard;
	if (longe && all(lessThan(abs(floor(p.xz / 48.0) - floor(centro / 48.0)), vec2(15.5))) && texelFetch(perto, ivec2(mod(floor(p.xz / 48.0), 32.0)), 0).r > 0.5) discard;
	vec2 u = p.xz; float px = length(fwidth(u)); vec3 nn = normalize(n); float dc = distance(u, centro);
	vec4 g = grafico.z > 0.5 ? texture(ruido, u * 0.0127) : vec4(0.5); float fi = grafico.z > 0.5 ? texture(ruido, u * 0.083).x - 0.5 : 0.0; float w[8] = {w1.x, w1.y, w1.z, w1.w, w2.x, w2.y, w2.z, w2.w}; int a = 0, b = 0; float wa = -1.0, wb = -1.0;
	for (int k = 0; k < 8; k++) { float q = w[k]; if (q > 0.02) q += fi * (k % 2 == 0 ? 0.75 : -0.75) + ((g.x + g.z) - 1.0) * (k % 2 == 0 ? 0.3 : -0.3); if (q > wa) { b = a; wb = wa; a = k; wa = q; } else if (q > wb) { b = k; wb = q; } }
	float esc = camada[a] == 7 ? 0.36 : camada[a] == 3 ? 0.17 : camada[a] == 5 ? 0.22 : 0.31; vec2 ua = u * esc; vec4 ca = texture(piso_cor, vec3(ua, float(camada[a])));
	if (grafico.w > 0.5) { vec4 c0 = texture(piso_cor, vec3(vec2(ua.y, -ua.x) * 0.37 + 0.31, float(camada[a]))); ca = mix(ca, c0, (0.20 + 0.45 * smoothstep(0.35, 0.65, g.w)) * (camada[a] == 7 || camada[a] == 5 ? 0.0 : 1.0)); }      // duas escalas: a repetição some
	vec3 c = ca.rgb * tingir(tons[a]); vec2 uv = ua; int cam = camada[a]; float mb = 0.0; vec2 ub = u * 0.29;
	if (wb > 0.04) { vec4 cb = texture(piso_cor, vec3(ub, float(camada[b]))); float d = (wb + cb.a * 0.35) - (wa + ca.a * 0.35); mb = smoothstep(-0.26, 0.26, d); c = mix(c, cb.rgb * tingir(tons[b]), mb); if (mb > 0.5) { uv = ub; cam = camada[b]; } }
	if (grafico.z > 0.5) { float m2 = texture(ruido, u * 0.0019 + 0.3).y; c *= (0.80 + 0.40 * g.y) * (0.84 + 0.32 * m2); c = mix(c, c * vec3(1.10, 1.02, 0.84), smoothstep(0.45, 0.8, g.z) * 0.5); }
	// rocha nas encostas
	float ing = 1.0 - nn.y; float r = smoothstep(0.20, 0.36, ing + (g.x - 0.5) * 0.14); vec3 nw = vec3(0.0, 1.0, 0.0); vec3 t1 = vec3(1.0, 0.0, 0.0), t2 = vec3(0.0, 0.0, 1.0);
	if (r > 0.01) { vec2 ur; if (abs(nn.x) > abs(nn.z)) { ur = vec2(p.z, -p.y); } else { ur = vec2(p.x, -p.y); } ur *= 0.115; vec3 cr = texture(piso_cor, vec3(ur, 8.0)).rgb; if (grafico.w > 0.5) { cr = mix(cr, texture(piso_cor, vec3(ur * 0.21 + 0.4, 8.0)).rgb, 0.5); cr *= 0.75 + 0.5 * g.z; } c = mix(c, cr * tingir(tom_rocha), r); if (r > 0.5) { uv = ur; cam = 8; } }
	float rug = 0.95;
	if (!longe && grafico.w > 0.5 && px < 0.25) {
		if (grafico.x > 0.5 || grafico.y > 0.5) { vec3 re = texture(piso_rel, vec3(uv, float(cam))).rgb; if (grafico.y > 0.5) rug = re.b; if (grafico.x > 0.5) { vec2 q = (re.rg * 2.0 - 1.0) * (1.0 - smoothstep(0.08, 0.25, px)); vec3 b1 = normalize(cross(abs(nn.y) > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0), nn)); vec3 b2 = cross(nn, b1); if (r > 0.5) nn = normalize(nn + (b1 * q.x + b2 * q.y) * 0.8); else nn = normalize(nn + vec3(q.x, 0.0, -q.y) * 0.9); NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz); } }
	}
	if (clima.w > 0.0) { c *= 1.0 - 0.35 * clima.w; rug = mix(rug, 0.25, clima.w * smoothstep(0.4, 0.7, g.y)); }
	if (lava.x > 0.5) { float f = 1.0 - smoothstep(0.0, 0.7, p.y - lava.y); EMISSION = vec3(1.0, 0.20, 0.02) * f * f * 0.5; }
	else if (lava.y > -50.0 && lava.z > 0.5) { float m = 1.0 - smoothstep(0.0, 0.45, p.y - lava.y); c *= 1.0 - 0.45 * m; rug = mix(rug, 0.3, m); }      // beirada molhada
	if (com_malha && dc < malha_raio) { float l = linhas(u, dFdx(u), dFdy(u)) * opacidade * 0.62 * smoothstep(0.35, 0.7, n.y) * (1.0 - smoothstep(malha_raio * 0.35, malha_raio, dc)); c = macio(c); c = mix(c, malha_em(c), forca_malha(c, l)); EMISSION *= 1.0 - l; }
	ALBEDO = com_malha && dc < malha_raio ? c : macio(c); ROUGHNESS = rug; SPECULAR = grafico.y > 0.5 ? 0.28 : 0.06;
}
