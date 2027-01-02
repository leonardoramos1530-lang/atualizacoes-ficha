shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// A fatia do morro: rocha escura com a malha por cima, e uma borda clara onde há sala ou o ar livre.
#include "res://cena/piso.gdshaderinc"
varying vec3 p; varying vec2 f;
void vertex() { VERTEX = VERTEX + vec3(0.0); p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; f = UV; }
void fragment() {
	if (f.x < 0.0 || f.y < 0.0) discard;
	vec3 c = mix(texture(piso_cor, vec3(p.xz * 0.21, 8.0)).rgb, texture(piso_cor, vec3(p.zx * vec2(0.047, -0.047) + 0.3, 8.0)).rgb, 0.6) * vec3(0.30, 0.28, 0.27) * (0.7 + 0.6 * texture(ruido, p.xz * 0.013).x); float w = fwidth(p.x + p.z) + 0.001; float b = min(f.y, f.x * 0.8); float l = linhas(p.xz, dFdx(p.xz), dFdy(p.xz)) * opacidade * 0.55;
	c = mix(c, cor_malha * 0.8, l); float e = (1.0 - smoothstep(0.10, 0.10 + w * 1.5, b)) * step(0.00001, fwidth(f.y) + fwidth(f.x) * step(f.x * 0.8, f.y)); ALBEDO = mix(c, vec3(0.95, 0.72, 0.32), e * 0.85); EMISSION = ALBEDO * 0.35; ROUGHNESS = 1.0; SPECULAR = 0.0;
}
