shader_type spatial;
render_mode unshaded, CORTE, shadows_disabled, fog_disabled;
// Cenário com a luz já pintada. corpo 0: pintura; 1: cor por ponto (folhas); 2: chão que se desmancha no horizonte.
// O que fica entre você e a mesa se desfaz: viga, lustre, galho ou parede nunca tapam o jogo.
#include "res://cena/tom.gdshaderinc"
uniform sampler2D pintura : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 forca = vec3(1.0);
uniform vec3 jeito = vec3(1.0);      // sombras mais claras (menor que 1), cor, brilho
uniform float borda = 30.0;
uniform float perto = 1.0;             // o que está colado na câmera também se desfaz
uniform vec4 mesa = vec4(0.0, 0.0, 10.0, 8.0);      // meio e metade do tamanho, em metros
varying vec3 cor; varying vec2 onde; varying vec3 w; 
void vertex() {
	cor = pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)); onde = VERTEX.xz;
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float pontilhado(vec2 p) { return fract(52.9829189 * fract(dot(floor(p), vec2(0.06711056, 0.00583715)))); }
void fragment() {
#if CORPO != 2
	vec3 r = PROJECTION_MATRIX[3][3] > 0.5 ? -INV_VIEW_MATRIX[2].xyz : w - CAMERA_POSITION_WORLD;
	if (w.y > 0.02 * mesa.z && PROJECTION_MATRIX[3][3] < 0.5 && smoothstep(perto * 0.5, perto, length(r)) < pontilhado(FRAGCOORD.xy)) discard;
	if (w.y > 0.02 * mesa.z && r.y < -0.0001) {
		vec2 q = w.xz + r.xz / -r.y * w.y - mesa.xy; vec2 d = max(abs(q) - mesa.zw, vec2(0.0)) / max(mesa.z, mesa.w);
		if (1.0 - smoothstep(0.12, 0.42, length(d)) > pontilhado(FRAGCOORD.xy)) discard;
	}
#endif
	vec3 c = CORPO == 1 ? cor : lin(texture(pintura, UV).rgb); float brasa = CORPO != 0 ? 0.0 : 1.0 - smoothstep(0.05, 0.12, distance(c, vec3(0.91, 0.17, 0.068))); c = pow(max(c, vec3(0.0)), vec3(jeito.x)); c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, jeito.y) * jeito.z;
	ALBEDO = desfaz(min(c * forca, vec3(0.97)));
#if CORPO != 2
	if (brasa > 0.01) ALBEDO = mix(ALBEDO, desfaz(mix(vec3(0.55, 0.05, 0.003), vec3(0.94, 0.36, 0.03), 0.5 + 0.5 * sin(TIME * 0.9 + w.x * 0.31 + sin(w.z * 0.27 + TIME * 0.5) * 2.0)) * clamp(forca.r, 0.5, 1.0)), brasa);
#endif
#if CORPO == 2
	ALPHA = 1.0 - smoothstep(borda * 0.72, borda * 0.97, length(onde));
#endif
}
