shader_type spatial;
render_mode cull_disabled;
// Borda, pés e enfeites. tipo: 0 liso, 1 madeira, 2 pedra, 3 metal, 4 osso, 5 gelo, 6 casca, 7 escama, 8 luz
#include "res://cena/comum.gdshaderinc"
uniform int tipo = 1;
uniform vec3 cor : source_color = vec3(0.4);
uniform float esc = 1.0;             // largura da borda, em metros
uniform float luz = 1.0;
varying vec3 p; varying vec3 n0; varying vec3 oc;
void vertex() { VERTEX = VERTEX + vec3(0.0); p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz / esc; n0 = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); oc = COLOR.rgb; }
void fragment() {
	vec3 a = abs(n0); vec2 q = a.y > 0.7 ? p.xz : (a.x > a.z ? p.zy : p.xy); bool faixa = UV.x != 0.0 || UV.y != 0.0; if (faixa) q = UV;
	float px = length(fwidth(q)); float perto = 1.0 - smoothstep(0.03, 0.2, px); vec3 c = cor; float r = 0.6; float m = 0.0; float esp = 0.4; float bo = 0.0;
	if (tipo == 1) { vec2 w = faixa ? q : vec2(p.y, p.x + p.z); float v = fbm(vec2(w.x * 0.45, w.y * 7.0 + 2.0 * fbm(w * vec2(0.5, 1.5)))); c = cor * (0.55 + 0.85 * v); c *= 1.0 - 0.18 * perto * vn(vec2(w.x * 4.0, w.y * 60.0)); r = 0.58 + 0.25 * v; esp = 0.16; bo = v * 0.03; }
	else if (tipo == 2) { vec2 t = q * vec2(0.55, 1.6); t.x += mod(floor(t.y), 2.0) * 0.5; vec2 f = abs(fract(t) - 0.5) * 2.0; float j = smoothstep(0.93 - px, 0.99, max(f.x, f.y)); float v = fbm(q * 2.2 + h1(floor(t)) * 9.0); c = cor * (0.6 + 0.75 * v) * (1.0 - 0.55 * j); c *= 1.0 - 0.15 * perto * vn(q * 30.0); r = 0.92; esp = 0.2; bo = (v * 0.5 - j) * 0.05; }
	else if (tipo == 3) { float v = fbm(q * 3.0); c = cor * (0.7 + 0.5 * v); r = 0.26 + 0.25 * v; m = 0.72; esp = 0.6; }
	else if (tipo == 4) { float v = fbm(q * vec2(3.0, 5.0)); c = cor * (0.72 + 0.45 * v); c *= 1.0 - 0.35 * smoothstep(0.62, 0.72, fbm(q * 7.0)); r = 0.68; bo = v * 0.03; }
	else if (tipo == 5) { float v = fbm(q * 1.6); float t = 1.0 - smoothstep(0.0, 0.03 + px * 0.3, abs(fbm(q * 2.0 + 3.0) - 0.5)); c = mix(cor * (0.55 + 0.7 * v), vec3(1.0), t * 0.4); r = 0.1; esp = 0.7; EMISSION = cor * 0.10 * (1.0 - abs(dot(NORMAL, VIEW))); }
	else if (tipo == 6) { float v = fbm(q * vec2(1.2, 6.0)); c = cor * (0.45 + 1.0 * v); r = 0.95; esp = 0.1; bo = v * 0.09; }
	else if (tipo == 7) { vec2 t = q * 4.0; t.x += mod(floor(t.y), 2.0) * 0.5; vec2 f = fract(t) - vec2(0.5, 0.0); float d = length(f * vec2(1.0, 0.8)); c = cor * (0.5 + 0.7 * smoothstep(0.75, 0.1, d) + 0.25 * h1(floor(t))); r = 0.38; esp = 0.5; bo = -d * 0.05; }
	else if (tipo == 8) { c = vec3(0.02); EMISSION = cor * luz * (0.92 + 0.08 * sin(TIME * 2.1 + p.x + p.z)); }
	else { c = cor * (0.94 + 0.1 * fbm(q)); r = 0.6; esp = 0.25; }
	float ao = mix(0.35, 1.0, oc.r);
	if (bo != 0.0 && px < 0.35) { vec3 vx = dFdx(VERTEX), vy = dFdy(VERTEX); float hx = dFdx(bo * esc), hy = dFdy(bo * esc); vec3 r1 = cross(vy, NORMAL), r2 = cross(NORMAL, vx); float de = dot(vx, r1); NORMAL = normalize(abs(de) * NORMAL - sign(de) * (hx * r1 + hy * r2)); }
	ALBEDO = c * ao; ROUGHNESS = r; METALLIC = m; SPECULAR = esp;
}
