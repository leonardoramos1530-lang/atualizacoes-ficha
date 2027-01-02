shader_type spatial;
render_mode cull_back;
// O "chão" do Plano Astral: bruma funda e lisa, sem manchas claras.
#include "res://cena/piso.gdshaderinc"
uniform bool com_malha = true; uniform vec2 centro = vec2(0.0); uniform float malha_raio = 64.0; uniform vec3 c1 : source_color = vec3(0.1); uniform vec3 c2 : source_color = vec3(0.05);
varying vec3 p;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 u = p.xz; float dc = distance(u, centro);
		vec2 q = u * 0.006; vec2 s = texture(ruido, q + TIME * 0.0006).rg; float a = texture(ruido, q * 1.7 + s * 0.35 - TIME * 0.0004).b * 0.6 + s.x * 0.4; float f = smoothstep(0.15, 0.75, a);
		ALBEDO = vec3(0.0); EMISSION = mix(lin(c2) * 0.5, lin(c1) * 1.15, f) * (0.55 + 0.45 * exp(-dc * 0.006)); ROUGHNESS = 0.22; SPECULAR = 0.35;
		if (com_malha) { float l = linhas(u, dFdx(u), dFdy(u)) * opacidade * 0.75 * (1.0 - smoothstep(malha_raio * 0.3, malha_raio, dc)); EMISSION = mix(EMISSION, cor_malha * 0.55, l); }
		ALPHA = 0.92 * (1.0 - smoothstep(260.0, 620.0, dc));
}
