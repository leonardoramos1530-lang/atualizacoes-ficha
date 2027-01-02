shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
// Círculo mágico (tipo 0) e portal (tipo 1), desenhados só na conta.
#include "res://cena/piso.gdshaderinc"
uniform int tipo = 0; uniform int desenho = 0;      // desenho: 0 círculo, 1 sol, 2 guarda, 3 invocação
uniform vec3 cor : source_color = vec3(0.5, 0.3, 1.0); uniform float forca = 1.0;
float risco(float d, float l) { float w = fwidth(d); return 1.0 - smoothstep(l, l + w, abs(d)); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 q = p - a, k = b - a; return length(q - k * clamp(dot(q, k) / dot(k, k), 0.0, 1.0)); }
float estrela(vec2 p, float r, float n, float pulo) { float m = 9.0; for (float i = 0.0; i < n; i++) { float a = 6.28318 * i / n, b = 6.28318 * (i + pulo) / n; m = min(m, seg(p, vec2(sin(a), cos(a)) * r, vec2(sin(b), cos(b)) * r)); } return m; }
float runa(vec2 u, float s) { float m = 9.0; vec2 p[5]; for (int i = 0; i < 5; i++) { float h = h1(vec2(s, float(i) * 3.1)); float k = h1(vec2(float(i) * 7.3, s)); p[i] = vec2(floor(h * 3.0) * 0.5 - 0.5, floor(k * 3.0) * 0.5 - 0.5) * vec2(0.55, 0.8); } for (int i = 0; i < 4; i++) m = min(m, seg(u, p[i], p[i + 1] + vec2(0.001))); return m; }
void fragment() {
	vec2 v = UV * 2.0 - 1.0; float r = length(v); if (r > 1.0) discard; float a = atan(v.x, v.y); float l = 0.0, t = TIME;
	if (tipo == 0) {
		float g = t * 0.12; mat2 m = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))); vec2 p = m * v, q = v * m; l = risco(r - 0.95, 0.010) + risco(r - 0.90, 0.004) + risco(r - 0.68, 0.006) + risco(r - 0.28, 0.006); float e; float e2;
		if (desenho == 1) { e = estrela(p, 0.68, 12.0, 5.0); e2 = abs(r - 0.40) + 0.02 * step(0.5, fract(a / 6.28318 * 24.0)); l += smoothstep(0.50, 0.42, abs(fract(a / 6.28318 * 24.0 + g * 2.0) - 0.5) * 2.0 + (r - 0.14) * 2.4) * step(0.10, r) * step(r, 0.27) * 0.8; }
		else if (desenho == 2) { e = min(estrela(p, 0.68, 4.0, 1.0), estrela(q, 0.68, 4.0, 1.0)); e2 = min(estrela(p, 0.44, 8.0, 1.0), min(seg(p, vec2(-0.28, 0.0), vec2(0.28, 0.0)), seg(p, vec2(0.0, -0.28), vec2(0.0, 0.28)))); }
		else if (desenho == 3) { e = min(estrela(p, 0.68, 3.0, 1.0), estrela(-p, 0.68, 3.0, 1.0)); e2 = 9.0; for (int i = 0; i < 6; i++) { float b = float(i) * 1.0472; e2 = min(e2, abs(length(p - vec2(sin(b), cos(b)) * 0.48) - 0.075)); } e2 = min(e2, estrela(q, 0.28, 5.0, 2.0)); }
		else { e = estrela(p, 0.68, 7.0, 3.0); e2 = estrela(q, 0.28, 3.0, 1.0); }
		l += 1.0 - smoothstep(0.006, 0.006 + fwidth(e), e); l += 1.0 - smoothstep(0.006, 0.006 + fwidth(e2), e2);
		float n = 22.0; float k = (a + g * 0.7) / 6.28318 * n; float id = mod(floor(k), n); vec2 u = vec2((fract(k) - 0.5) * 6.28318 * 0.79 / n / 0.16, (r - 0.79) / 0.16); float z = runa(u, id + 3.0); l += (1.0 - smoothstep(0.05, 0.05 + fwidth(u.y) * 1.5, z)) * step(abs(u.x), 0.5) * step(abs(u.y), 0.6);
		float br = exp(-abs(r - 0.79) * 9.0) * 0.14 + (1.0 - r) * 0.10 * (0.6 + 0.4 * texture(ruido, v * 0.3 + t * 0.02).x); float pu = 0.82 + 0.18 * sin(t * 1.9); ALBEDO = sai(cor * (min(l, 1.0) * 1.5 * pu + br) + vec3(min(l, 1.0)) * 0.25 * pu) * forca; ALPHA = smoothstep(1.0, 0.985, r);
	} else {
		float s = a / 6.28318 + log(r + 0.05) * 0.55 - t * 0.10; float f = texture(ruido, vec2(s * 1.0, r * 0.35 - t * 0.05)).x * 0.6 + texture(ruido, vec2(s * 2.0 + 0.3, r * 0.7 - t * 0.09)).y * 0.4; float bo = exp(-abs(r - 0.86) * 16.0); float q = smoothstep(0.35, 0.75, f); ALBEDO = sai(cor * (q * 0.9 * smoothstep(0.98, 0.7, r) + bo * 1.8) + vec3(pow(q, 3.0) * 0.6 * (1.0 - r) + bo * bo * 0.7)) * forca; ALPHA = smoothstep(1.0, 0.90, r + (f - 0.5) * 0.12);
	}
}
