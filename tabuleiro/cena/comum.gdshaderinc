// Pedaços usados por vários desenhos: ruído, malha e névoa de guerra.
float h1(vec2 v) { v = fract(v * vec2(123.34, 456.21)); v += dot(v, v + 45.32); return fract(v.x * v.y); }
float vn(vec2 v) { vec2 i = floor(v), f = fract(v); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 v) { float s = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { s += a * vn(v); v = v * 2.03 + 17.0; a *= 0.5; } return s; }
uniform bool hexagonal = false;
uniform float lado = 1.5;
uniform vec2 origem = vec2(0.0);
uniform float giro = 0.0;
uniform vec3 cor_malha : source_color = vec3(1.0);
// No modo leve o chão quase branco (neve, areia) estourava: aqui ele guarda tom para a sombra e a malha aparecerem.
vec3 macio(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	c *= 1.0 - 0.17 * smoothstep(0.62, 0.92, dot(c, vec3(0.3, 0.6, 0.1)));
#endif
	return c;
}
// A linha clara escurece no chão claro (neve, areia) e a escura clareia no chão escuro: a malha nunca some.
float clareza(vec3 c) { float l = dot(c, vec3(0.3, 0.6, 0.1));
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return l;
#else
	return sqrt(max(l, 0.0));
#endif
}
vec3 malha_em(vec3 f) { float g = clareza(cor_malha); float d = clareza(f); return g > 0.45 ? mix(cor_malha, cor_malha * 0.14, smoothstep(g - 0.24, g - 0.16, d)) : mix(cor_malha, min(cor_malha * 2.0 + 0.45, vec3(1.0)), 1.0 - smoothstep(g + 0.10, g + 0.18, d)); }
uniform float opacidade = 0.5;
uniform float espessura = 1.5;
float hexa(vec2 v) {                 // distância até a linha mais próxima, em metros
	vec2 s = vec2(1.0, 1.7320508) * lado; vec2 a = mod(v + s * 0.5, s) - s * 0.5; vec2 b = mod(v, s) - s * 0.5;
	vec2 g = abs(dot(a, a) < dot(b, b) ? a : b); return lado * 0.5 - max(g.x, dot(g, vec2(0.5, 0.8660254)));
}
float linhas(vec2 q, vec2 qx, vec2 qy) {      // qx e qy: quanto q muda de um ponto da tela para o outro
	float cs = cos(-giro), sn = sin(-giro); mat2 r = mat2(vec2(cs, sn), vec2(-sn, cs)); vec2 v = r * q - origem; vec2 a = r * qx, b = r * qy; vec2 dv = vec2(length(vec2(a.x, b.x)), length(vec2(a.y, b.y)));
	if (hexagonal) { float px = max(dv.x, dv.y); float l = 1.0 - smoothstep(espessura * 0.5 * px, (espessura * 0.5 + 1.0) * px, hexa(v)); return l * min(1.0, lado / (px * 5.0)); }
	vec2 d = (0.5 - abs(fract(v / lado) - 0.5)) * lado / dv;       // em pontos da tela: linha fina e igual de perto e de longe
	vec2 l = 1.0 - smoothstep(vec2(espessura * 0.5), vec2(espessura * 0.5 + 1.0), d); l *= min(vec2(1.0), lado / (dv * 5.0)); return max(l.x, l.y);
}
global uniform vec4 corte_mundo;      // ver por dentro: meio x e z, raio (0 = desligado), altura
bool cortado(vec3 p) { return corte_mundo.z > 0.0 && p.y > corte_mundo.w && distance(p.xz, corte_mundo.xy) < corte_mundo.z; }
global uniform sampler2D nevoa_mapa : filter_linear, repeat_disable;      // r: já revelado
global uniform sampler2D nevoa_agora : filter_linear, repeat_disable;     // r: revelado agora
global uniform vec4 nevoa_onde;      // canto x e z, e 1/tamanho
global uniform vec4 nevoa_modo;      // x: 0 desligada, 0..1 opacidade; yzw: cor
global uniform vec4 nevoa_jeito;     // x: some com o que está coberto; y: cobre também fora do mapa; z: mostra a forma
global uniform sampler2D escuro_mapa : filter_linear, repeat_disable;     // r: quanto ali está sem luz
global uniform vec4 escuro_modo;     // x: opacidade da escuridão; yzw: cor
float na_treva(vec3 p) {
	if (escuro_modo.x <= 0.0) return 0.0;
	vec2 u = (p.xz - nevoa_onde.xy) * nevoa_onde.zw; if (any(lessThan(u, vec2(0.0))) || any(greaterThan(u, vec2(1.0)))) return 0.0;
	return texture(escuro_mapa, u).r * escuro_modo.x;
}
// Quanto aquele lugar está coberto, de 0 a 1. Fora do mapa nada é coberto, a não ser que o Mestre peça.
float coberto(vec2 w) {
	vec2 u = (w - nevoa_onde.xy) * nevoa_onde.zw; if (any(lessThan(u, vec2(0.0))) || any(greaterThan(u, vec2(1.0)))) return nevoa_jeito.y;
	return 1.0 - smoothstep(0.3, 0.7, max(textureLod(nevoa_mapa, u, 0.0).r, textureLod(nevoa_agora, u, 0.0).r));
}
float na_nevoa(vec3 p) { if (nevoa_modo.x <= 0.0) return 0.0; return max(coberto(p.xz) * nevoa_modo.x, na_treva(p)); }
// Para os jogadores, árvore, pedra e casa cobertas nem aparecem.
bool sumiu(vec3 p) { return nevoa_jeito.x > 0.5 && coberto(p.xz) > 0.97; }
vec3 cor_nevoa(vec3 p, float t) {
	float n = coberto(p.xz); if (escuro_modo.x > 0.0 && na_treva(p) > n * nevoa_modo.x) return escuro_modo.yzw;
	vec2 v = p.xz * 0.11; vec2 d = vec2(vn(v + vec2(t * 0.035, 0.0)), vn(v * 1.3 - vec2(0.0, t * 0.03))) - 0.5; float f = fbm(v * 1.6 + d * 1.5 + vec2(t * 0.012, -t * 0.01)); f = smoothstep(0.22, 0.78, f);
	vec3 c = nevoa_modo.yzw; vec3 alto = mix(c, vec3(dot(c, vec3(0.3, 0.6, 0.1))) * 1.15 + 0.035, 0.35) * 1.75 + 0.006; float beira = smoothstep(0.0, 0.5, n) * (1.0 - smoothstep(0.5, 1.0, n)); return mix(c * 0.62, alto, f * f) + alto * beira * 0.5;
}
// Quanto da linha aparece: em luz física a linha escura sobre o claro precisa de mais tinta para se ver igual.
float forca_malha(vec3 f, float l) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return l;
#else
	float g = clareza(cor_malha); return g > 0.45 ? min(0.9, l * (1.0 + 1.1 * smoothstep(g - 0.24, g - 0.16, clareza(f)))) : l;
#endif
}
