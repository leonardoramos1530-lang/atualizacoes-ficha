shader_type spatial;
// Casas, muralhas e masmorras: cada face diz qual textura usa. Janelas acendem à noite e o piso de dentro traz a malha.
#include "res://cena/piso.gdshaderinc"
uniform bool com_malha = true; uniform vec2 centro = vec2(0.0); uniform float malha_raio = 64.0; uniform vec3 tom : source_color = vec3(1.0);
varying vec3 p; varying vec3 n; varying flat vec2 f;
const float ESC[16] = {0.31, 0.31, 0.31, 0.17, 0.25, 0.22, 0.31, 0.36, 0.16, 0.3333, 0.42, 0.34, 0.33, 0.34, 0.2, 0.31};
void vertex() { VERTEX = VERTEX + vec3(0.0); p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = NORMAL; f = UV2; }
void fragment() {
	if (cortado(p)) discard;
	if (nevoa_jeito.x > 0.5 && sumiu(p)) discard;
	int k = int(f.x + 0.5); int q = int(f.y + 0.5); vec3 c; float rug = 0.9; vec3 cor = tingir(COLOR.rgb);
	if (q == 2) { vec2 v = UV; float cruz = min(min(abs(fract(v.x * 2.0) - 0.5), 10.0), abs(fract(v.y * 2.0) - 0.5)); float cx = max(smoothstep(0.43, 0.47, abs(fract(v.x * 2.0 + 0.0) - 0.5)), smoothstep(0.43, 0.47, abs(fract(v.y * 2.0) - 0.5))); ALBEDO = mix(vec3(0.05, 0.07, 0.09), vec3(0.16, 0.11, 0.07), cx); ROUGHNESS = mix(0.12, 0.8, cx); SPECULAR = 0.5; EMISSION = cor * clima.y * COLOR.a * (1.0 - cx) * 1.5; }
	else if (q == 4) { ALBEDO = cor * 0.3; EMISSION = cor * (1.9 + 0.35 * sin(TIME * 9.0 + p.x * 7.0 + p.z * 5.0) + 0.2 * sin(TIME * 17.0 + p.y * 6.0)); ROUGHNESS = 1.0; }      // fogo e brasa
	else {
		if (q == 3) c = cor; else { c = texture(piso_cor, vec3(UV * ESC[k], float(k))).rgb * cor; }
		if (grafico.z > 0.5) c *= 0.84 + 0.32 * texture(ruido, (p.xz + p.y * 0.7) * 0.045).y;
		if (q != 3 && grafico.w > 0.5 && (grafico.x > 0.5 || grafico.y > 0.5)) { vec3 re = texture(piso_rel, vec3(UV * ESC[k], float(k))).rgb; if (grafico.y > 0.5) rug = re.b; if (grafico.x > 0.5) { vec2 d = re.rg * 2.0 - 1.0; vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX); vec2 ux = dFdx(UV), uy = dFdy(UV); float de = ux.x * uy.y - uy.x * ux.y; if (abs(de) > 1e-9) { vec3 t1 = normalize((dx * uy.y - dy * ux.y) / de), t2 = normalize((dy * ux.x - dx * uy.x) / de); NORMAL = normalize(NORMAL + (t1 * d.x - t2 * d.y) * 0.75); } } }
		if (clima.x > 0.0 && q != 1) { float ma = texture(ruido, p.xz * 0.021 + p.y * 0.013).x * 0.65 + texture(ruido, p.xz * 0.11).y * 0.35; float s = smoothstep(0.30, 0.62, n.y + (c.g - 0.3) * 0.9 + (ma - 0.52) * (k == 11 ? 2.6 : 1.0) - (k == 11 ? 0.16 : 0.0)) * clima.x * 0.94; c = mix(c, vec3(0.86, 0.90, 0.97), s); }
		if (q == 1 && com_malha) { vec2 u = p.xz; float l = linhas(u, dFdx(u), dFdy(u)) * opacidade * 0.8 * (1.0 - smoothstep(malha_raio * 0.35, malha_raio, distance(u, centro))); if (corte_mundo.z > 0.0 && p.y < corte_mundo.w && distance(p.xz, corte_mundo.xy) < corte_mundo.z) { c = mix(c, cor_malha, l); EMISSION = c * 0.22; } else c = mix(c, malha_em(c), forca_malha(c, l)); }
		ALBEDO = macio(c * tingir(tom)); ROUGHNESS = rug; SPECULAR = 0.22;
	}
}
