class_name Tempo
# A hora do dia vira luz: cor e altura do sol ou da lua, cor do céu, quanto é noite. Só contas.

const PADRAO := {"jeito": "", "sol_cor": "", "sol": 1.0, "amb_cor": "", "amb": 1.0, "cena": 1.0, "giro": 38.0, "alto": 0.0, "hora": -1.0, "corre": 0.0, "lua": 1.0, "lua_tam": 1.0, "fase": 0.0, "sol_tam": 1.0, "estrelas": 1.0, "estrela_brilho": 1.0, "estrela_tam": 1.0, "galaxia": 0.5, "nuvens": 0.45, "aurora": 0.0, "ceu_alto": "", "ceu_baixo": "", "neblina": 1.0, "cadente": 0.3, "fechado": 0.0, "mar": 1.0, "raios": 0.0}
# cadente: estrelas cadentes, de nenhuma a uma chuva delas. fechado: nuvem pesada de ponta a ponta. mar: 0 calmo, 1 normal, 2 agitado, 3 tormenta. raios: trovões que caem sozinhos.
const MOMENTOS := [[6.3, "Amanhecer"], [9.0, "Manhã"], [13.0, "Meio-dia"], [17.3, "Tarde"], [18.4, "Pôr do sol"], [0.0, "Noite"]]
# hora, alto do céu, pé do céu (null = o do mundo), cor do sol ou da lua, força, cor do ambiente, força, tinta dos cenários pintados, quanto é noite
const H := [[0.0, "060a1e", "121d3a", "a8c0ff", 0.44, "5870a8", 0.46, "54689c", 1.0], [4.6, "070b20", "182342", "a8c0ff", 0.42, "5870a8", 0.46, "54689c", 1.0], [5.6, "1f2a5c", "84688a", "b0a8d8", 0.32, "8a8ab8", 1.10, "8878a4", 0.7], [6.4, "4a66a8", "eca480", "ffb074", 1.05, "9890b4", 0.74, "f0c0a4", 0.2], [7.6, null, "f4dcb8", "ffd8a4", 1.25, "a8b0c8", 0.48, "fff0dc", 0.0], [9.5, null, null, "ffeccb", 1.35, "a8b8d8", 0.42, "ffffff", 0.0],
	[15.5, null, null, "ffeccb", 1.35, "a8b8d8", 0.42, "ffffff", 0.0], [17.2, null, "f6d09c", "ffc888", 1.3, "aca6c0", 0.48, "ffe4c0", 0.0], [18.4, "46508c", "ea9460", "ff9858", 1.2, "9488ac", 0.80, "f4b490", 0.18], [19.3, "1c2554", "75597e", "b8a4d8", 0.34, "8886b8", 1.15, "8c78a4", 0.65], [20.4, "0a0e26", "1c2646", "a8c0ff", 0.40, "5870a8", 0.5, "586ca0", 1.0], [24.0, "060a1e", "121d3a", "a8c0ff", 0.44, "5870a8", 0.46, "54689c", 1.0]]
static func _c(x, mundo: String) -> Color: return Color(x if x != null else mundo)
# ceu: [cor do alto, cor do pé, tipo] do mundo; tipo 1 tem dia e noite, 3 só escurece um pouco, 2 e 4 não mudam.
static func de(h: float, ceu: Array) -> Dictionary:
	h = fposmod(h, 24.0); var k := 0; while k < H.size() - 2 and H[k + 1][0] <= h: k += 1
	var a: Array = H[k]; var b: Array = H[k + 1]; var u: float = smoothstep(0.0, 1.0, (h - a[0]) / (b[0] - a[0])); var r := {"alto": _c(a[1], ceu[0]).lerp(_c(b[1], ceu[0]), u), "baixo": _c(a[2], ceu[1]).lerp(_c(b[2], ceu[1]), u), "cor": Color(a[3]).lerp(Color(b[3]), u), "forca": lerpf(a[4], b[4], u), "amb": Color(a[5]).lerp(Color(b[5]), u), "amb_f": lerpf(a[6], b[6], u), "tinta": Color(a[7]).lerp(Color(b[7]), u), "noite": lerpf(a[8], b[8], u)}
	# o sol sobe das 6 às 18; a lua faz o mesmo caminho à noite
	var dia := h > 5.6 and h < 18.9; var t := (h - 6.0) / 12.0 if dia else (h - 18.9) / 10.7 if h > 12.0 else (h + 5.1) / 10.7; r.lua = not dia; r.sobe = rad_to_deg(asin(clampf(sin(clampf(t, 0.02, 0.98) * PI) * 0.86, 0.06, 1.0))); r.vira = lerpf(-80.0, 80.0, clampf(t, 0, 1))
	if ceu[2] == 3: var f := lerpf(1.0, 0.62, r.noite); r.alto = Color(ceu[0]) * f; r.baixo = Color(ceu[1]) * f; r.forca = lerpf(1.1, 0.5, r.noite); r.amb_f = 0.42; r.amb = Color("8c6a68") if Color(ceu[1]).h < 0.08 else Color("848494"); r.cor = Color("ffc8a4") if Color(ceu[1]).h < 0.08 else Color("c8ccd8")
	return r
# O céu fechado rouba a cor: devolve [alto, baixo] já cinza, do jeito que a neblina e o desenho do céu esperam.
static func fechar(alto: Color, baixo: Color, f: float) -> Array:
	if f <= 0.0: return [alto, baixo]
	var m := alto.lerp(baixo, 0.55); var c := Color(m.v, m.v, m.v).lerp(m, 0.35); return [alto.lerp(c.darkened(0.42), f), baixo.lerp(c.darkened(0.22), f * 0.92)]
# Quanto sobra do sol (ou da lua) e da luz das sombras com o céu fechado.
static func sobra(f: float) -> Vector2: return Vector2(lerpf(1.0, 0.16, smoothstep(0.0, 1.0, f)), lerpf(1.0, 0.72, f))
static func texto(h: float) -> String: var mi := int(roundf(fposmod(h, 24.0) * 60.0)) % 1440; return "%02d:%02d" % [mi / 60, mi % 60]
