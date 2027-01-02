shader_type spatial;
render_mode cull_back;
// Braço que balança e se enrola na ponta. UV.y: 0 na raiz, 1 na ponta; UV.x dá a volta.
#include "res://cena/piso.gdshaderinc"
uniform vec3 cor : source_color = vec3(0.24, 0.12, 0.30); uniform float tam = 1.0; uniform float sobe = 1.0;
void vertex() {
	float h = UV.y; float s = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.98, 78.23))) * 437.58) * 40.0; float t = TIME * 1.15 + s; float c = h * h;
	VERTEX.x += (sin(t + h * 3.4) * 0.30 + sin(t * 1.7 + h * 6.0) * 0.10) * c * tam; VERTEX.z += (cos(t * 0.83 + h * 3.0) * 0.28 + 0.34) * c * tam; VERTEX.y -= 0.22 * pow(h, 3.0) * tam * (1.0 + 0.3 * sin(t * 0.7)); VERTEX.y -= (1.0 - sobe) * tam * 1.3;
}
void fragment() {
	float n = texture(ruido, vec2(UV.x * 2.0, UV.y * 1.6)).x; float v = UV.y * 15.0; vec2 q = vec2((abs(UV.x - 0.5) - 0.075) * 9.0, fract(v) - 0.5); float d = length(q) * 2.0; float ve = smoothstep(1.0, 0.85, d); float mi = smoothstep(0.55, 0.40, d);      // ventosas em duas fileiras
	ALBEDO = mix(cor * (0.55 + 0.9 * n), mix(cor, vec3(0.80, 0.62, 0.62), 0.55) * (1.0 - 0.65 * mi), ve); EMISSION = cor * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * 0.35; ROUGHNESS = 0.32; SPECULAR = 0.5;
}
