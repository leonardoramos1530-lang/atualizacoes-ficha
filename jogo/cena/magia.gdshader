shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_premul_alpha;
// Magias desenhadas na conta: 0 campo de força, 1 arco-íris, 2 teia, 3 olho arcano, 4 onda de choque, 5 coluna que sobe, 6 cortina de aurora, 7 rastro de coisa que voa, 8 sopro em cone, 9 bolha de ar.
#include "res://cena/piso.gdshaderinc"
uniform int tipo = 0; uniform vec3 cor : source_color = vec3(0.4, 0.7, 1.0); uniform vec3 cor2 : source_color = vec3(1.0); uniform float forca = 1.0; uniform float vida = 1.0; uniform float semente = 0.0; uniform float amp = 0.25;      // amp: quanto a cortina serpenteia, em metros
varying float alt;
void vertex() {
	alt = VERTEX.y;
	if (tipo == 3) { float ex = length(MODEL_MATRIX[0].xyz); vec3 o = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz; VERTEX = o + vec3(VERTEX.xy * ex, 0.0) + vec3(0.0, sin(TIME * 1.1 + semente) * 0.05 * ex, 0.0); MODELVIEW_MATRIX = mat4(1.0); MODELVIEW_NORMAL_MATRIX = mat3(1.0); NORMAL = vec3(0.0, 0.0, 1.0); }
	if (tipo == 6) { float h = 1.0 - UV.y; VERTEX.z += (sin(UV.x * 7.0 + TIME * 0.5 + semente) * 0.5 + sin(UV.x * 17.0 - TIME * 0.33) * 0.22) * amp * (0.8 + 0.4 * h); }
}
float tira(float d, float l) { float w = fwidth(d); return 1.0 - smoothstep(l, l + w * 1.5, abs(d)); }
float favo(vec2 v) { vec2 s = vec2(1.0, 1.7320508); vec2 a = mod(v + s * 0.5, s) - s * 0.5; vec2 b = mod(v, s) - s * 0.5; vec2 g = abs(dot(a, a) < dot(b, b) ? a : b); return 0.5 - max(g.x, dot(g, vec2(0.5, 0.8660254))); }
vec3 iris(float x) { return clamp(abs(fract(x + vec3(0.0, 0.6667, 0.3333)) * 6.0 - 3.0) - 1.0, vec3(0.0), vec3(1.0)); }
void fragment() {
	vec3 luz = vec3(0.0); float tapa = 0.0; vec2 v = UV * 2.0 - 1.0; float t = TIME;      // luz: o que soma; tapa: quanto esconde o fundo
	if (tipo == 0) {
		float b = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))); vec2 u = UV * vec2(26.0, 15.0); float f = favo(u); float li = smoothstep(0.07, 0.0, f); float cel = h1(floor(u) + 3.0); float on = 0.5 + 0.5 * sin(UV.y * 22.0 + t * 2.0); float pi_ = pow(0.5 + 0.5 * sin(t * (0.6 + cel) + cel * 30.0), 8.0);
		float bo = pow(b, 2.6); luz = cor * (bo * 0.85 + li * (0.10 + 0.22 * on + 0.35 * bo) + pi_ * 0.10 + 0.035) + vec3(pow(b, 7.0)) * 0.35; luz += cor * smoothstep(0.40, 0.50, UV.y) * 0.18; tapa = bo * 0.18; luz *= vida * 0.50; tapa *= vida;
	} else if (tipo == 1) {
		float r = length(vec2(v.x, 1.0 - UV.y)); float x = (r - 0.80) / 0.17; float a = smoothstep(0.0, 0.18, x) * smoothstep(1.0, 0.82, x) * smoothstep(0.0, 0.28, 1.0 - UV.y); vec3 ir = iris(0.80 - clamp(x * 1.25 - 0.12, 0.0, 1.0) * 0.80); luz = ir * ir * a * 0.24; tapa = a * 0.40; luz += vec3(0.010) * smoothstep(0.82, 0.60, r) * smoothstep(0.0, 0.5, 1.0 - UV.y);
	} else if (tipo == 2) {
		float r = length(v); if (r > 1.0) discard; float a = atan(v.y, v.x); float k = a / 6.28318 * 14.0 + 0.5; float id = mod(floor(k), 14.0); float tor = (h1(vec2(id, 7.0 + semente)) - 0.5) * 0.34; float fr = fract(k) - 0.5; float ate = 0.74 + 0.25 * h1(vec2(id, 3.0 + semente)); float raio = tira((fr - tor * 0.6) * r * 0.449, 0.0022) * step(r, ate);
		float barriga = abs(fr) * 2.0; float rr = r + (1.0 - barriga * barriga) * 0.045 * (0.5 + r); float n = rr * 11.0; float anel_ = tira((fract(n + 0.5) - 0.5) / 11.0, 0.0018) * step(0.05, r) * step(r, 0.86) * step(0.10, h1(vec2(floor(n + 0.5) + 0.5, id + 0.5))); float l = max(raio, anel_); float orv = pow(h1(floor(v * 60.0) + semente), 22.0) * l;
		float veu = (1.0 - r) * 0.10 * texture(ruido, v * 0.7).x; float br = 0.55 + 0.45 * texture(ruido, v * 0.5 + t * 0.03).y; tapa = clamp(l * 0.80 + veu, 0.0, 1.0); luz = mix(vec3(0.86, 0.90, 0.94), cor, 0.45) * (l * 0.75 * br + veu) + cor * (orv * 1.4 + l * 0.18 * (0.5 + 0.5 * sin(t * 1.5 - r * 7.0)));
	} else if (tipo == 3) {
		float pis = smoothstep(0.985, 1.0, sin(t * 0.9 + semente)); float ab = mix(0.52, 0.03, pis); vec2 q = v * vec2(1.06, 1.06); float bo = ab * (1.0 - q.x * q.x) - abs(q.y); float al = smoothstep(0.0, 0.02, bo); vec2 m = vec2(sin(t * 0.53 + semente) * 0.22 + sin(t * 1.7) * 0.03, sin(t * 0.41) * 0.06); vec2 w = q - m; float r = length(w); float an = atan(w.y, w.x);
		float ri = smoothstep(0.37, 0.34, r); float fib = 0.55 + 0.75 * texture(ruido, vec2(an / 6.28318 * 4.0, r * 0.5)).y; float pu = smoothstep(0.02, 0.0, abs(w.x) - 0.075 * sqrt(max(0.0, 1.0 - w.y * w.y * 13.0))) * step(abs(w.y), 0.277); vec3 c = mix(vec3(0.72, 0.70, 0.76) * (0.35 + 0.9 * smoothstep(0.0, 0.35, bo)), cor * fib * (0.6 + 1.5 * smoothstep(0.10, 0.34, r) * smoothstep(0.40, 0.33, r)), ri); c = mix(c, vec3(0.004), pu); c += vec3(0.9) * smoothstep(0.055, 0.03, length(w - vec2(-0.11, 0.12)));
		float ha = exp(-max(-bo, 0.0) * 9.0) * (1.0 - al); float rai = pow(0.5 + 0.5 * sin(an * 9.0 + t * 0.7), 3.0); luz = c * al + cor * ha * (0.42 + 0.30 * rai) * smoothstep(1.0, 0.72, length(v)) + cor * exp(-abs(bo) * 60.0) * 0.9; tapa = al * 0.96;
	} else if (tipo == 4) {
		float r = length(v); if (r > 1.0) discard; float ab = 1.0 - vida; float rr = 0.06 + 0.90 * (1.0 - pow(1.0 - ab, 2.6)); float n = texture(ruido, vec2(atan(v.y, v.x) / 6.28318 * 3.0, r * 0.4 - ab)).x; float d = r - rr; float an2 = exp(-abs(d) * 34.0) + exp(-max(-d, 0.0) * 7.0) * step(d, 0.0) * 0.34 * (0.4 + n); luz = (cor * an2 * 1.3 + cor2 * exp(-abs(d) * 90.0) * 0.8) * vida * smoothstep(1.0, 0.94, r) * (0.55 + 0.9 * n);
	} else if (tipo == 5) {
		float h = 1.0 - UV.y; float n = texture(ruido, vec2(UV.x * 2.0, h * 0.5 - t * 0.35)).x; float fio = pow(0.5 + 0.5 * sin((UV.x * 3.0 + h * 1.3 - t * 0.55) * 6.28318), 9.0) + pow(0.5 + 0.5 * sin((UV.x * 2.0 - h * 0.9 + t * 0.38) * 6.28318), 14.0) * 0.7; vec2 g = vec2(UV.x * 34.0, h * 20.0 - t * 2.3); vec2 gi = floor(g); float z = h1(mod(gi, vec2(34.0, 512.0)) + 2.0); vec2 gf = fract(g) - 0.5; float pt = step(0.86, z) * smoothstep(0.34, 0.0, length(gf)) ;
		float b = abs(dot(normalize(NORMAL), normalize(VIEW))); luz = (cor * (fio * 0.55 + 0.16 * n) + mix(cor, vec3(1.0), 0.5) * pt * 1.3) * smoothstep(1.0, 0.35, h) * smoothstep(0.0, 0.5, b) * vida; luz += cor * exp(-h * 9.0) * 0.35 * vida;
	} else if (tipo == 6) {
		float h = 1.0 - UV.y; float u = UV.x * 2.2 + semente; float ri = texture(ruido, vec2(u * 1.3 + t * 0.006, 0.2 + t * 0.004)).x; float li = 0.25 + 1.25 * pow(texture(ruido, vec2(u * 2.9 - t * 0.012, h * 0.03)).w, 1.5); float ate = 0.45 + 0.55 * ri; float a = smoothstep(0.0, 0.07, h) * exp(-h / ate * 2.8) * li * smoothstep(0.0, 0.12, min(UV.x, 1.0 - UV.x)) * smoothstep(1.0, 0.8, h); luz = mix(mix(cor, vec3(0.1, 0.75, 0.65), smoothstep(0.05, 0.35, h)), vec3(0.62, 0.22, 0.92), smoothstep(0.22, 0.75, h)) * a * 1.15 * vida;
	} else if (tipo == 7) {      // UV.x: 1 na cabeça, 0 na ponta do rastro
		float c = 1.0 - UV.x; float w = abs(v.y); float n = texture(ruido, vec2(c * 0.9 + t * 1.6 + semente, v.y * 0.25)).x; float larg = mix(1.0, 0.16, c) * (0.72 + 0.5 * (n - 0.5) * smoothstep(0.1, 0.6, c)); float a = pow(clamp(1.0 - w / max(larg, 0.01), 0.0, 1.0), 1.6) * pow(1.0 - c, 1.35) * smoothstep(0.0, 0.03, c); float mi = smoothstep(0.45, 1.0, a * 1.5); luz = (mix(cor, cor2, mi) * a * 1.35 + vec3(1.0) * mi * 0.35) * vida;
	} else if (tipo == 9) {      // lisa e quase invisível no meio; o brilho fica na beira
		if (alt < 0.004) discard; float b = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))); float n = texture(ruido, UV * vec2(2.0, 0.7) + vec2(t * 0.012, t * 0.02)).x; float bo = pow(b, 4.0); vec3 pel = mix(cor, iris(n * 1.6 + b * 0.7), 0.22);
		luz = pel * (bo * 0.34 + 0.012 + 0.03 * smoothstep(0.55, 0.8, n) * b); luz += vec3(0.55) * smoothstep(0.045, 0.0, length((UV - vec2(0.62, 0.20)) * vec2(1.0, 0.45))) * 0.5; tapa = bo * 0.16; luz *= vida;
	} else {      // sopro: UV.x dá a volta, UV.y vai da boca (0) ao fim (1)
		float d = UV.y; float fr = (1.0 - vida) * 1.9; float n = texture(ruido, vec2(UV.x * 2.0, d * 0.55 - t * 0.85)).x * 0.55 + texture(ruido, vec2(UV.x * 5.0 + 0.3, d * 1.3 - t * 1.6)).y * 0.45; float b = abs(dot(normalize(NORMAL), normalize(VIEW))); float a = smoothstep(0.34, 0.66, n + 0.16 * (1.0 - d)) * smoothstep(0.0, 0.45, b) * smoothstep(fr, fr - 0.35, d) * smoothstep(fr - 1.25, fr - 0.65, d) * smoothstep(1.0, 0.72, d) * smoothstep(0.0, 0.05, d); float q = clamp(n * 1.3 - d * 0.55 + 0.15, 0.0, 1.0); luz = mix(cor, cor2, smoothstep(0.35, 0.85, q)) * a * (0.9 + 0.5 * q); tapa = a * 0.45;
	}
	ALBEDO = sai(max(luz, vec3(0.0)) * forca); ALPHA = clamp(tapa * clamp(forca, 0.0, 1.0), 0.0, 1.0);
}
