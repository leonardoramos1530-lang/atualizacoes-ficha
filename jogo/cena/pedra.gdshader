shader_type spatial;
stencil_mode write, compare_always, 1;      // a névoa dos jogadores não pinta o que está de pé fora dela
// Pedras, ruínas e estátuas: a textura abraça a forma pelos três lados e anda junto com a peça.
#include "res://cena/piso.gdshaderinc"
uniform float camada = 8.0; uniform float escala = 0.28; uniform vec3 tinta : source_color = vec3(1.0); uniform float brilho = 0.0; uniform bool neva = true; uniform bool com_malha = false; uniform vec2 centro = vec2(0.0); uniform float malha_raio = 90.0;
varying vec3 pm; varying vec3 lp; varying vec3 ln; varying vec3 wn;
void vertex() { if (nevoa_jeito.x > 0.5 && sumiu(MODEL_MATRIX[3].xyz) || cortado(MODEL_MATRIX[3].xyz + vec3(0.0, 0.2, 0.0))) VERTEX *= 0.0; float e = length(MODEL_MATRIX[0].xyz); lp = VERTEX * e * escala; ln = NORMAL; pm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 a = pow(abs(normalize(ln)), vec3(5.0)); a /= a.x + a.y + a.z; vec3 c; float rug = 0.9; vec2 q = vec2(0.0); vec2 ux = vec2(lp.z, -lp.y), uy = lp.xz, uz = vec2(lp.x, -lp.y);
	if (grafico.w > 0.5) { c = texture(piso_cor, vec3(ux, camada)).rgb * a.x + texture(piso_cor, vec3(uy, camada)).rgb * a.y + texture(piso_cor, vec3(uz, camada)).rgb * a.z; }
	else c = texture(piso_cor, vec3(a.x > a.y && a.x > a.z ? ux : a.y > a.z ? uy : uz, camada)).rgb;
	if (grafico.w > 0.5 && (grafico.x > 0.5 || grafico.y > 0.5)) { vec2 u = a.x > a.y && a.x > a.z ? ux : a.y > a.z ? uy : uz; vec3 re = texture(piso_rel, vec3(u, camada)).rgb; if (grafico.y > 0.5) rug = re.b; if (grafico.x > 0.5) { q = re.rg * 2.0 - 1.0; vec3 v1 = normalize(cross(vec3(0.12, 0.98, 0.1), NORMAL)); vec3 v2 = cross(NORMAL, v1); NORMAL = normalize(NORMAL + (v1 * q.x + v2 * q.y) * 0.65); } }
	c *= tingir(COLOR.rgb) * tingir(tinta) * 1.12; if (neva && clima.x > 0.0) { float s = smoothstep(0.35, 0.75, normalize(wn).y + (c.g - 0.4) * 0.3) * clima.x; c = mix(c, vec3(0.86, 0.90, 0.97), s); }
	if (com_malha) { float l = linhas(pm.xz, dFdx(pm.xz), dFdy(pm.xz)) * opacidade * 0.7 * smoothstep(0.5, 0.8, normalize(wn).y) * (1.0 - smoothstep(malha_raio * 0.35, malha_raio, distance(pm.xz, centro))); c = mix(c, malha_em(c), forca_malha(c, l)); }
	ALBEDO = c; ROUGHNESS = rug; SPECULAR = 0.25; if (brilho > 0.0) EMISSION = c * brilho;
}
