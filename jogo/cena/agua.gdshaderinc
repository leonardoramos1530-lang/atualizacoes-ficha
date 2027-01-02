// O corpo da água, da lava, do gelo e do vazio do Plano do Ar. Três arquivos usam este aqui:
//   agua.gdshader         translúcida, para quem tem chão embaixo (PC fraco) e para o vazio do ar
//   agua_margem.gdshader  a mesma, com a beirada rasa e a espuma da praia (lê a profundidade)
//   agua_funda.gdshader   opaca: mar sem fim, lava e gelo. Não tem nada embaixo, então nada pode aparecer por baixo.
#include "res://cena/piso.gdshaderinc"
uniform int tipo = 1; uniform bool com_malha = true; uniform vec2 centro = vec2(0.0); uniform float malha_raio = 64.0; uniform vec3 funda : source_color = vec3(0.02, 0.19, 0.3); uniform vec3 rasa : source_color = vec3(0.06, 0.35, 0.44);
uniform sampler2D espelho : source_color, filter_linear_mipmap, repeat_disable; uniform float espelha = 0.0; uniform vec3 ceu_cor : source_color = vec3(0.6, 0.75, 0.9);
uniform float tempo = 0.0; uniform float alta = 0.0; uniform float agito = 1.0; uniform float fim = 180.0; uniform float por_baixo = 0.0;      // segundos, altura das ondas em metros, estado do mar (0 a 3), onde elas somem, câmera dentro d'água
#ifdef MARGEM
uniform sampler2D fundo_z : hint_depth_texture, filter_nearest, repeat_disable;
#endif
varying vec3 p; varying float hv;
// AS MESMAS CONTAS DE cena/agua.gd. Mudou aqui, muda lá. x e y: para onde e quão apertada; z: pressa (cabe certinho em 600 s); w: parte da altura.
float turno(vec2 u) { return 0.72 + 0.28 * sin(u.x * 0.0131 + u.y * 0.0087 + tempo * 0.062832); }      // as ondas vêm em turmas
float um_v(vec2 u, vec4 o) { float f = dot(u, o.xy) - tempo * o.z; return o.w * (sin(f) - 0.2 * cos(2.0 * f)); }      // crista fina, vale largo
vec2 um_l(vec2 u, vec4 o, float px) { float f = dot(u, o.xy) - tempo * o.z; return o.xy * o.w * (cos(f) + 0.4 * sin(2.0 * f)) * (1.0 - smoothstep(0.5, 1.6, px * length(o.xy))); }
float vaga(vec2 u) { return (um_v(u, vec4(0.09679, 0.03523, 0.858702, 0.30)) + um_v(u, vec4(0.14225, -0.07564, 1.068142, 0.24)) + um_v(u, vec4(0.14878, 0.19043, 1.308997, 0.18)) + um_v(u, vec4(0.16779, -0.32932, 1.612684, 0.13)) + um_v(u, vec4(0.54105, 0.07604, 1.968731, 0.09)) + um_v(u, vec4(-0.29438, -0.80880, 2.471386, 0.06))) * turno(u); }      // de -0,8 a 1,2
vec2 ladeira(vec2 u, float px) { return (um_l(u, vec4(0.09679, 0.03523, 0.858702, 0.30), px) + um_l(u, vec4(0.14225, -0.07564, 1.068142, 0.24), px) + um_l(u, vec4(0.14878, 0.19043, 1.308997, 0.18), px) + um_l(u, vec4(0.16779, -0.32932, 1.612684, 0.13), px) + um_l(u, vec4(0.54105, 0.07604, 1.968731, 0.09), px) + um_l(u, vec4(-0.29438, -0.80880, 2.471386, 0.06), px)) * turno(u); }
void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; hv = 0.0;
	if (tipo == 1 && alta > 0.0) { float q = 1.0 - smoothstep(fim * 0.6, fim, distance(p.xz, MODEL_MATRIX[3].xz)); if (q > 0.0) { hv = vaga(p.xz); VERTEX.y += hv * alta * q; p.y += hv * alta * q; } }
}
float onda(vec2 u) { return texture(ruido, u * 0.021 + TIME * 0.0042).x + 0.55 * texture(ruido, u * 0.055 - TIME * 0.0075).y + 0.28 * texture(ruido, u * 0.16 + TIME * vec2(0.014, -0.011)).w; }
uniform int n_secas = 0; uniform vec4 secas[16];      // salas escavadas abaixo do nível: meio (x, z) e metade do tamanho; ali não há água
void fragment() {
	for (int i = 0; i < n_secas; i++) { vec2 q = abs(p.xz - secas[i].xy); if (q.x < secas[i].z && q.y < secas[i].w) discard; }
	if (!FRONT_FACING && por_baixo < 0.5) discard;
	vec2 u = p.xz; float px = length(fwidth(u)); float dc = distance(u, centro); float alfa = 1.0;
	if (tipo == 4) { float l = com_malha ? linhas(u, dFdx(u), dFdy(u)) * opacidade * 0.55 * (1.0 - smoothstep(malha_raio * 0.3, malha_raio, dc)) : 0.0; ALBEDO = vec3(0.0); EMISSION = cor_malha * 0.6; alfa = l; }
	else if (tipo == 2) {
		vec2 q = u * 0.02; vec2 w = texture(ruido, q + TIME * 0.0016).rg; float f = texture(ruido, q * 1.9 + w * 0.24 - TIME * 0.0022).b; float g = texture(ruido, q * 5.0 + w * 0.1).y; float cr = smoothstep(0.20, 0.44, f + (g - 0.5) * 0.22);
		ALBEDO = vec3(0.035, 0.016, 0.012) * (0.6 + g); EMISSION = mix(vec3(0.95, 0.20, 0.015), vec3(0.06, 0.007, 0.002), cr) + vec3(0.7, 0.36, 0.05) * (1.0 - smoothstep(0.05, 0.19, f)); ROUGHNESS = 0.85;
	} else if (tipo == 3) {      // lago congelado: placas de gelo com água escura entre elas
		vec4 g = texture(ruido, u * 0.0042); vec4 g2 = texture(ruido, u * 0.019); vec3 c = texture(piso_cor, vec3(u * 0.11, 14.0)).rgb; if (grafico.w > 0.5) c = mix(c, texture(piso_cor, vec3(u.yx * 0.031, 14.0)).rgb, 0.5); float ab = smoothstep(0.62, 0.70, g.y + (g2.x - 0.5) * 0.28); c = mix(c * vec3(0.86, 0.95, 1.0), vec3(0.86, 0.91, 0.97), smoothstep(0.40, 0.66, g.x + (g2.w - 0.5) * 0.4) * 0.8);
		c = mix(c, funda * 0.8, ab); ALBEDO = c; ROUGHNESS = mix(0.34, 0.08, ab); SPECULAR = 0.5;
	} else {
		float a = onda(u); vec2 g = vec2(0.0); float bravo = max(agito - 1.0, 0.0); float mexe = 0.45 + 0.55 * agito;
		if (px < 1.6) { float e = max(0.12, px); g = vec2(onda(u + vec2(e, 0.0)) - a, onda(u + vec2(0.0, e)) - a) / e * mexe; }
		float h = hv; if (alta > 0.0) { g += ladeira(u, px) * alta * 2.6 * 1.15; if (bravo > 0.0) h = vaga(u); }
		vec3 nw = normalize(vec3(-g.x, 2.6, -g.y)); NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
		if (!FRONT_FACING) {      // de dentro d'água: bem em cima abre uma janela para o céu, o resto devolve o fundo
			float j = smoothstep(0.58, 0.80, clamp(-dot(NORMAL, VIEW), 0.0, 1.0)); ALBEDO = vec3(0.0); EMISSION = mix(mix(funda, rasa, 0.45) * (0.35 + 0.25 * a), ceu_cor * 0.85 + rasa * 0.15, j); ROUGHNESS = 1.0; SPECULAR = 0.0; NORMAL = -NORMAL;
		} else {
			float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0); vec3 c = mix(funda, rasa, smoothstep(0.55, 1.25, a)); c = mix(c, rasa * 1.25, smoothstep(0.15, 1.05, h) * 0.55 * clamp(bravo, 0.0, 1.0)); c = mix(c, vec3(dot(c, vec3(0.3, 0.5, 0.2))) * 0.85, 0.22 * bravo);      // mar bravo é mais cinza
			vec3 ce = ceu_cor; if (espelha > 0.0) { vec2 s = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + NORMAL.xy * vec2(0.03, 0.05); ce = min(textureLod(espelho, clamp(s, vec2(0.0), vec2(1.0)), 0.0).rgb, vec3(1.2)); }      // o teto: o sol e a nuvem branca chegam aqui valendo 16 e viravam um quadrado claro
			ALBEDO = c * (1.0 - fr); EMISSION = ce * mix(0.05, 0.80, fr) * (espelha > 0.0 ? 1.15 : 0.75) * (0.4 + 0.6 * smoothstep(0.6, 1.1, a)); float r2 = texture(ruido, u * 0.4).w; float ag = clamp(agito, 0.0, 2.0); ALBEDO += vec3(0.35) * smoothstep(0.25, 1.15, ag) * smoothstep(1.34 - 0.06 * ag, 1.60 - 0.05 * ag, a + (r2 - 0.5) * 0.5) * (1.0 - smoothstep(0.1, 0.9, px));
			alfa = mix(0.94, 0.99, fr);
			if (bravo > 0.0) {      // espuma: renda na crista, riscos no sentido do vento
				float re = texture(ruido, u * 0.085 + vec2(tempo * 0.0033, 0.0)).y * 0.55 + texture(ruido, u * 0.33 - tempo * 0.005).w * 0.45; float cr = smoothstep(0.62 - 0.14 * bravo, 1.12 - 0.12 * bravo, h + (re - 0.5) * 0.8); float renda = smoothstep(0.72 - 0.40 * cr, 0.86 - 0.20 * cr, re + 0.06); vec2 v = vec2(u.x * 0.940 + u.y * 0.342, u.y * 0.940 - u.x * 0.342); float ri = smoothstep(0.56, 0.80, texture(ruido, v * vec2(0.0083, 0.061) + re * 0.05).y * 0.62 + re * 0.38) * smoothstep(0.35, 0.65, texture(ruido, v * 0.0047).w) * 0.50 * (bravo - 0.5);
				float es = clamp(cr * (0.25 + 0.9 * renda) * min(bravo, 1.3) + max(ri, 0.0), 0.0, 0.92); ALBEDO = mix(ALBEDO, vec3(0.78, 0.84, 0.87), es); EMISSION *= 1.0 - es * 0.8; alfa = max(alfa, es);
			}
#ifdef MARGEM
			{      // quanto de água há embaixo deste ponto
				float dz = textureLod(fundo_z, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
				vec4 fz = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, dz) * 2.0 - 1.0, 1.0);
#else
				vec4 fz = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, dz, 1.0);
#endif
				float raso = max(p.y - (INV_VIEW_MATRIX * vec4(fz.xyz / fz.w, 1.0)).y, 0.0); ALBEDO = mix(rasa * 1.5 + vec3(0.02, 0.05, 0.04), ALBEDO, smoothstep(0.0, 3.2, raso)); alfa = mix(mix(0.22, alfa, smoothstep(0.0, 2.6, raso)), 1.0, fr * 0.7) * smoothstep(0.0, 0.06, raso);
				float vem = 0.5 + 0.5 * sin(raso * 7.0 + tempo * 1.256637 + r2 * 3.0); float es2 = smoothstep(0.75, 0.10, raso + (r2 - 0.5) * 0.5) * (0.35 + 0.65 * vem) * (0.45 + 0.55 * clamp(agito, 0.0, 1.0)) * smoothstep(0.36, 0.60, r2 * 0.5 + texture(ruido, u * 0.23 + tempo * 0.005).y * 0.5) * (1.0 - smoothstep(0.3, 1.5, px)); ALBEDO = mix(ALBEDO, vec3(0.86, 0.91, 0.93), es2 * 0.85); alfa = max(alfa, es2 * 0.85);
			}
#endif
			ROUGHNESS = mix(0.12, 0.34, smoothstep(0.02, 0.7, px)); SPECULAR = 0.5;      // de longe a ondinha é menor que o ponto da tela: fica mais fosca em vez de chuviscar
		}
	}
	if (com_malha && tipo != 4 && FRONT_FACING) { float l = linhas(u, dFdx(u), dFdy(u)) * opacidade * 0.7 * (1.0 - smoothstep(malha_raio * 0.35, malha_raio, dc)); ALBEDO = mix(ALBEDO, malha_em(ALBEDO), forca_malha(ALBEDO, l)); EMISSION *= 1.0 - l; alfa = max(alfa, l); }
#ifdef TRANSLUCIDA
	ALPHA = alfa;
#endif
}
