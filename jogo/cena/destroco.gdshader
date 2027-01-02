shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
// Tábuas, folhas e pedras presas no giro do tornado. Cada pedaço faz o próprio caminho na conta: nenhum vira partícula.
uniform vec3 cor : source_color = vec3(0.3, 0.24, 0.18); uniform float alto = 6.0; uniform float boca = 2.0; uniform float pe = 0.5; uniform float semente = 0.0; uniform float some = 1.0;
varying flat float tom;
void vertex() {
	vec4 s = INSTANCE_CUSTOM; float h = fract(s.y + TIME * (0.03 + 0.07 * s.z)); float r = mix(pe, boca, pow(h, 1.7)) * (1.0 + 0.45 * s.w); float a = s.x * 6.28318 + TIME * (2.6 + 2.2 * s.z) * mix(1.5, 0.7, h); float t = TIME * 0.9 + semente;
	float g = TIME * (3.0 + 5.0 * s.w) + s.x * 30.0; vec3 v = VERTEX * (0.45 + 1.3 * s.z * s.z) * smoothstep(0.0, 0.06, h) * smoothstep(1.0, 0.85, h) * some; v = vec3(v.x * cos(g) - v.y * sin(g), v.x * sin(g) + v.y * cos(g), v.z); v = vec3(v.x * cos(g * 0.7) - v.z * sin(g * 0.7), v.y, v.x * sin(g * 0.7) + v.z * cos(g * 0.7));
	VERTEX = v + vec3(cos(a) * r + (sin(t + h * 2.6) * 0.085 + sin(t * 0.37 + h * 5.0) * 0.035) * h * alto, h * alto * 0.95, sin(a) * r + (cos(t * 0.8 + h * 2.2) * 0.085 + sin(t * 0.51 + h * 4.0) * 0.035) * h * alto); tom = 0.5 + s.w * 0.9;
}
void fragment() { ALBEDO = cor * tom; ROUGHNESS = 1.0; }
