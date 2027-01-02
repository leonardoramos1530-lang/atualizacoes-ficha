class_name Modelos
# Prédios, paredes e objetos levantados por código com as pinturas do mundo. Cada um vira uma peça da mesa.

const T := Obra.TABUA; const M := Obra.MURO; const L := Obra.LAJE; const R := Obra.REBOCO; const P := Obra.ROCHA
const MA := Color(0.62, 0.45, 0.30); const ME := Color(0.40, 0.28, 0.19); const CL := Color(0.85, 0.66, 0.44); const PE := Color(0.92, 0.90, 0.87); const FE := Color(0.13, 0.135, 0.15); const OU := Color(0.95, 0.66, 0.22); const PA := Color(0.95, 0.80, 0.42)
# nome, tamanho em quadrados, grupo, serve de chão, tapa a vista
const LISTA := {"casa": ["Casa", 6, "obra", 0, 1], "casa_aberta": ["Casa sem telhado", 6, "obra", 1, 0], "sobrado": ["Sobrado", 8, "obra", 0, 1], "taverna": ["Taverna sem telhado", 10, "obra", 1, 0], "templo": ["Templo", 9, "obra", 0, 1], "torre": ["Torre", 5, "obra", 1, 1], "torre_ponta": ["Torre com telhado", 5, "obra", 0, 1], "muro_alto": ["Muralha", 6, "obra", 1, 1], "portao": ["Portão da muralha", 6, "obra", 0, 0],
	"parede": ["Parede de pedra", 2, "obra", 0, 1], "parede_porta": ["Parede com porta", 2, "obra", 0, 0], "parede_janela": ["Parede com janela", 2, "obra", 0, 0], "tabique": ["Parede de madeira", 2, "obra", 0, 1], "tabique_porta": ["Madeira com porta", 2, "obra", 0, 0], "piso_pedra": ["Piso de pedra", 4, "obra", 1, 0], "piso_tabua": ["Piso de madeira", 4, "obra", 1, 0], "plataforma": ["Plataforma", 4, "obra", 1, 0], "escadaria": ["Escadaria", 3, "obra", 1, 0], "ponte": ["Ponte de pedra", 7, "obra", 1, 0], "ponte_tabua": ["Ponte de madeira", 6, "obra", 1, 0], "cais": ["Cais", 6, "obra", 1, 0], "grade": ["Grade de ferro", 2, "obra", 0, 0], "fonte": ["Fonte", 3, "obra", 0, 0], "banca": ["Banca de feira", 2, "obra", 0, 0],
	"carroca": ["Carroça", 3, "cena", 1, 0], "mesa_longa": ["Mesa comprida", 3, "cena", 1, 0], "banco": ["Banco", 1, "cena", 1, 0], "balcao": ["Balcão", 3, "cena", 1, 0], "tapete": ["Tapete", 3, "cena", 1, 0], "lareira": ["Lareira", 2, "cena", 0, 0], "trono": ["Trono", 1, "cena", 0, 0], "jaula": ["Jaula", 2, "cena", 0, 0], "caixotes": ["Pilha de caixotes", 2, "cena", 1, 0], "barris": ["Pilha de barris", 2, "cena", 0, 0], "feno": ["Fardos de feno", 2, "cena", 1, 0], "lenha": ["Lenha", 1, "cena", 0, 0], "bigorna": ["Bigorna", 1, "cena", 0, 0], "forja": ["Forja", 2, "cena", 0, 0], "armas": ["Suporte de armas", 1, "cena", 0, 0], "caldeirao": ["Caldeirão", 1, "cena", 0, 0], "sarcofago": ["Sarcófago", 2, "cena", 1, 0], "placa": ["Placa", 1, "cena", 0, 0], "espantalho": ["Espantalho", 1, "cena", 0, 0], "espinhos": ["Armadilha de espinhos", 2, "cena", 0, 0], "buraco": ["Buraco", 2, "cena", 0, 0], "obelisco": ["Obelisco", 1, "cena", 0, 1]}
const LUZ := {"lareira": {"cor": "ff9a40", "forca": 1.6, "alcance": 7, "treme": true}, "forja": {"cor": "ff7a28", "forca": 1.6, "alcance": 6, "treme": true}, "caldeirao": {"cor": "8aff5a", "forca": 0.5, "alcance": 3}}
# Do mundo sem fim: nome, grupo, tapa a vista
const MUNDO := {"arvore1": ["Carvalho", "natureza", 1], "arvore2": ["Faia", "natureza", 1], "arvore3": ["Árvore larga", "natureza", 1], "pinheiro": ["Pinheiro alto", "natureza", 1], "pinheiro2": ["Abeto", "natureza", 1], "pinheiro_neve": ["Pinheiro com neve", "natureza", 1], "palmeira": ["Palmeira", "natureza", 0], "seca": ["Árvore seca", "natureza", 0], "moita": ["Moita", "natureza", 0], "moita_seca": ["Moita seca", "natureza", 0], "samambaia": ["Samambaia", "natureza", 0], "capim": ["Capim", "natureza", 0], "capim_seco": ["Capim seco", "natureza", 0], "junco": ["Junco", "natureza", 0], "flor": ["Flores", "natureza", 0], "cacto": ["Cacto", "natureza", 0], "cogumelo": ["Cogumelos", "natureza", 0], "cogumelo_gigante": ["Cogumelo gigante", "natureza", 0], "rocha1": ["Rocha", "natureza", 1], "rocha2": ["Rocha larga", "natureza", 1], "rocha3": ["Rocha alta", "natureza", 1], "penhasco": ["Penhasco", "natureza", 1], "basalto": ["Basalto", "natureza", 1], "estalagmite": ["Estalagmite", "natureza", 1], "gelo": ["Bloco de gelo", "natureza", 1], "cristal": ["Cristais", "natureza", 0], "ossos": ["Ossada", "natureza", 0], "menir": ["Menir", "natureza", 1], "arco": ["Arco de pedra", "natureza", 1], "ruina1": ["Ruína", "obra", 1], "ruina2": ["Coluna caída", "obra", 0], "ruina3": ["Parede em ruína", "obra", 1], "barco": ["Barco", "cena", 0], "ilha": ["Ilha flutuante", "natureza", 0], "deus_mao": ["Mão de pedra", "natureza", 0], "deus_cranio": ["Crânio colossal", "natureza", 0]}

static func _roda(o: Obra, p: Vector3, r: float) -> void:
	var g := o.t; o.t = g * Transform3D(Basis(Vector3.BACK, PI / 2), p); o.cilindro(Vector3(0, -0.05, 0), r, r, 0.1, T, ME, 20); o.cilindro(Vector3(0, -0.07, 0), r * 0.72, r * 0.72, 0.14, T, CL, 18); o.cilindro(Vector3(0, -0.12, 0), r * 0.2, r * 0.2, 0.24, T, FE, 12); o.t = g
static func _barril(o: Obra, p: Vector3, deita := false) -> void:
	var g := o.t; o.t = g * Transform3D(Basis(Vector3.RIGHT, PI / 2) if deita else Basis.IDENTITY, p); o.cilindro(Vector3.ZERO, 0.30, 0.38, 0.45, T, MA, 16); o.cilindro(Vector3(0, 0.45, 0), 0.38, 0.30, 0.45, T, MA, 16); o.cilindro(Vector3(0, 0.16, 0), 0.355, 0.375, 0.07, T, FE, 16, false); o.cilindro(Vector3(0, 0.67, 0), 0.375, 0.355, 0.07, T, FE, 16, false); o.t = g
static func _caixote(o: Obra, p: Vector3, l: float, g: float) -> void:
	var t0 := o.t; o.t = t0 * Transform3D(Basis(Vector3.UP, g), p); var e := l / 2; o.caixa(Vector3(-e, 0.02, -e), Vector3(e, l - 0.02, e), T, CL); var b := 0.09
	for y in [0.0, l - b]: o.caixa(Vector3(-e - 0.03, y, -e - 0.03), Vector3(e + 0.03, y + b, e + 0.03), T, MA, "ftedcb")
	for s in [[-1, -1], [1, -1], [-1, 1], [1, 1]]: o.caixa(Vector3(s[0] * e - 0.04, 0, s[1] * e - 0.04), Vector3(s[0] * e + 0.04, l, s[1] * e + 0.04), T, MA, "fted")
	o.t = t0
static func _parede(o: Obra, pedra: bool, jeito: String) -> void:
	var c := PE if pedra else Color(0.95, 0.88, 0.76); var fs := [] if jeito == "" else [[-0.68, 0.68, 0.0, 2.25, "p"]] if jeito == "p" else [[-0.5, 0.5, 0.95, 2.05, "j"]]; var g := 0.5 if pedra else 0.3; o.t = Transform3D(Basis.IDENTITY, Vector3(0, 0, g / 2)); o.parede(-1.5, 1.5, 0, 3.0, g, fs, M if pedra else R, c, c * 0.95, Color(0.7, 0.68, 0.65) if pedra else ME)
	o.t = Transform3D.IDENTITY; for s in [-1.0, 1.0]: o.caixa(Vector3(s * 1.5 - 0.02, 0, -g / 2), Vector3(s * 1.5 + 0.02, 3.0, g / 2), M if pedra else T, c if pedra else MA)
	if not pedra:
		for z in [g / 2, -g / 2 - 0.06]: for x in [-1.42, 1.42]: o.caixa(Vector3(x - 0.09, 0, z), Vector3(x + 0.09, 3.0, z + 0.06), T, MA)
		for z in [g / 2, -g / 2 - 0.06]: o.caixa(Vector3(-1.5, 2.82, z), Vector3(1.5, 3.0, z + 0.06), T, MA)
static func malha(n: String, corte := 0) -> Mesh:
	var o := Obra.new()
	match n:
		"casa", "casa_aberta", "sobrado", "taverna", "templo": return Predio.malha(n, corte)
		"torre", "torre_ponta": o.torre(Vector3.ZERO, 3.0, 9.0, PE, Color(0.9, 0.5, 0.36), n == "torre_ponta")
		"muro_alto": o.muro({"a": Vector2(-4.5, 0), "b": Vector2(4.5, 0), "h": 5.0, "e": 2.2}, 0.0)
		"portao": o.muro({"arco": Vector2.ZERO, "ang": PI / 2, "larg": 4.0, "h": 6.2}, 0.0); o.torre(Vector3(-4.4, -1.0, 0), 2.0, 8.0, PE, MA); o.torre(Vector3(4.4, -1.0, 0), 2.0, 8.0, PE, MA)
		"parede": _parede(o, true, "")
		"parede_porta": _parede(o, true, "p")
		"parede_janela": _parede(o, true, "j")
		"tabique": _parede(o, false, "")
		"tabique_porta": _parede(o, false, "p")
		"piso_pedra": o.quad(Vector3(-3, 0.12, 3), Vector3(3, 0.12, 3), Vector3(3, 0.12, -3), Vector3(-3, 0.12, -3), L, PE, 0.0, Vector2.ZERO, Vector2(6, 6)); o.caixa(Vector3(-3, 0, -3), Vector3(3, 0.12, 3), M, PE * 0.9, "fted")
		"piso_tabua": o.quad(Vector3(-3, 0.12, 3), Vector3(3, 0.12, 3), Vector3(3, 0.12, -3), Vector3(-3, 0.12, -3), T, CL, 0.0, Vector2.ZERO, Vector2(6, 6)); o.caixa(Vector3(-3, 0, -3), Vector3(3, 0.12, 3), T, MA, "fted")
		"plataforma": o.quad(Vector3(-3, 1.5, 3), Vector3(3, 1.5, 3), Vector3(3, 1.5, -3), Vector3(-3, 1.5, -3), L, PE, 0.0, Vector2.ZERO, Vector2(6, 6)); o.caixa(Vector3(-3, 0, -3), Vector3(3, 1.5, 3), M, PE, "fted"); o.caixa(Vector3(-3.1, 0, -3.1), Vector3(3.1, 0.3, 3.1), M, PE * 0.85, "ftedc"); o.caixa(Vector3(-3.1, 1.3, -3.1), Vector3(3.1, 1.5, 3.1), M, PE * 0.95, "ftedb")
		"escadaria":
			for k in 8: o.caixa(Vector3(-2.1, 0, 2.25 - (k + 1) * 0.56), Vector3(2.1, (k + 1) * 0.19, 2.25 - k * 0.56), M, PE * (0.9 + 0.02 * k))
			for s in [-1.0, 1.0]: o.caixa(Vector3(s * 2.25 - 0.18, 0, -2.25), Vector3(s * 2.25 + 0.18, 1.75, 2.25), M, PE * 0.85)
		"ponte":
			for k in 10: var a := -4.95 + k * 0.99; var y0 := 1.35 * cos(a / 5.0 * 1.2) - 0.25; var y1 := 1.35 * cos((a + 0.99) / 5.0 * 1.2) - 0.25; var ab := 1.0 - pow((a + 0.495) / 3.1, 2.0); var bx := maxf(0.0, sqrt(maxf(0.0, ab)) * 0.85) if absf(a + 0.495) < 3.1 else 0.0; var z := 1.7; o.quad(Vector3(a, y0, z), Vector3(a + 0.99, y1, z), Vector3(a + 0.99, y1, -z), Vector3(a, y0, -z), Obra.PEDRAS, PE); _lados(o, a, y0, y1, bx, z)
		"ponte_tabua", "cais":
			for k in 20: o.caixa(Vector3(-4.5 + k * 0.45, 0.50, -1.25), Vector3(-4.5 + k * 0.45 + 0.41, 0.60, 1.25), T, CL * (0.88 + 0.16 * fposmod(sin(k * 7.7) * 43.7, 1.0)))
			for s in [-1.0, 1.0]: o.caixa(Vector3(-4.5, 0.32, s * 1.0 - 0.09), Vector3(4.5, 0.5, s * 1.0 + 0.09), T, ME)
			for k in 4: for s in [-1.0, 1.0]: o.cilindro(Vector3(-4.3 + k * 2.87, -1.0 if n == "cais" else 0.0, s * 1.2), 0.12, 0.10, (1.9 if k in [0, 3] else 1.5) if n == "cais" else 1.6, T, MA, 8)
			if n == "ponte_tabua": for s in [-1.0, 1.0]: o.caixa(Vector3(-4.4, 1.35, s * 1.2 - 0.05), Vector3(4.4, 1.47, s * 1.2 + 0.05), T, MA)
		"grade":
			for k in 11: o.cilindro(Vector3(-1.4 + k * 0.28, 0, 0), 0.035, 0.035, 2.9, R, FE, 6)
			for y in [0.12, 1.5, 2.8]: o.caixa(Vector3(-1.5, y, -0.05), Vector3(1.5, y + 0.09, 0.05), R, FE)
		"fonte":
			o.cilindro(Vector3.ZERO, 2.1, 2.0, 0.55, M, PE, 24, false); o.cilindro(Vector3(0, 0.42, 0), 1.75, 1.75, 0.02, R, Color(0.10, 0.30, 0.38), 24); o.cilindro(Vector3(0, 0.55, 0), 2.1, 2.1, 0.02, M, PE, 24, false)
			for k in 24: var g := o.t; o.t = Transform3D(Basis(Vector3.UP, TAU * k / 24), Vector3.ZERO); o.caixa(Vector3(-0.28, 0.40, 1.72), Vector3(0.28, 0.66, 2.12), M, PE * 1.05); o.t = g
			o.cilindro(Vector3(0, 0.3, 0), 0.32, 0.22, 1.1, M, PE, 14); o.cilindro(Vector3(0, 1.35, 0), 0.25, 0.85, 0.28, M, PE, 20); o.cilindro(Vector3(0, 1.60, 0), 0.74, 0.74, 0.02, R, Color(0.14, 0.38, 0.46), 20); o.cilindro(Vector3(0, 1.6, 0), 0.14, 0.05, 0.6, M, PE, 12)
		"banca": o.banca(Transform3D.IDENTITY, Color(0.75, 0.20, 0.14))
		"carroca":
			o.caixa(Vector3(-0.95, 0.75, -1.5), Vector3(0.95, 0.85, 1.5), T, CL); for s in [-1.0, 1.0]: o.caixa(Vector3(s * 0.95 - 0.04, 0.85, -1.5), Vector3(s * 0.95 + 0.04, 1.35, 1.5), T, MA); o.caixa(Vector3(-0.95, 0.85, s * 1.46 - 0.04), Vector3(0.95, 1.35, s * 1.46 + 0.04), T, MA)
			for s in [-1.0, 1.0]: _roda(o, Vector3(s * 1.1, 0.55, -0.85), 0.55); _roda(o, Vector3(s * 1.1, 0.55, 0.85), 0.55); o.caixa(Vector3(s * 0.55 - 0.05, 0.66, 1.5), Vector3(s * 0.55 + 0.05, 0.76, 3.1), T, MA)
			_caixote(o, Vector3(-0.4, 0.85, -0.8), 0.7, 0.2); _barril(o, Vector3(0.45, 0.85, -0.6))
		"mesa_longa":
			for k in 4: o.caixa(Vector3(-2.0, 0.92, -0.6 + k * 0.3), Vector3(2.0, 1.02, -0.6 + k * 0.3 + 0.28), T, CL * (0.9 + 0.05 * k))
			for x in [-1.6, 1.6]: o.caixa(Vector3(x - 0.07, 0, -0.45), Vector3(x + 0.07, 0.92, 0.45), T, MA)
			o.caixa(Vector3(-1.6, 0.32, -0.05), Vector3(1.6, 0.44, 0.05), T, MA); for s in [-1.0, 1.0]: o.caixa(Vector3(-1.9, 0.46, s * 1.0 - 0.17), Vector3(1.9, 0.54, s * 1.0 + 0.17), T, CL); for x in [-1.5, 1.5]: o.caixa(Vector3(x - 0.06, 0, s * 1.0 - 0.14), Vector3(x + 0.06, 0.46, s * 1.0 + 0.14), T, MA)
		"banco": o.caixa(Vector3(-0.65, 0.44, -0.18), Vector3(0.65, 0.52, 0.18), T, CL); for x in [-0.5, 0.5]: o.caixa(Vector3(x - 0.05, 0, -0.15), Vector3(x + 0.05, 0.44, 0.15), T, MA)
		"balcao":
			o.caixa(Vector3(-2.0, 0, -0.35), Vector3(2.0, 1.05, 0.25), T, MA); o.caixa(Vector3(-2.1, 1.05, -0.45), Vector3(2.1, 1.17, 0.38), T, CL); for k in 6: o.caixa(Vector3(-1.95 + k * 0.78, 0.05, 0.25), Vector3(-1.95 + k * 0.78 + 0.09, 1.05, 0.30), T, ME)
			for k in 3: o.cilindro(Vector3(-1.2 + k * 0.35, 1.17, 0.05), 0.08, 0.07, 0.17, T, CL, 10)
		"tapete": o.quad(Vector3(-1.9, 0.03, 1.2), Vector3(1.9, 0.03, 1.2), Vector3(1.9, 0.03, -1.2), Vector3(-1.9, 0.03, -1.2), R, Color(0.42, 0.06, 0.06), 3.0); o.quad(Vector3(-1.7, 0.034, 1.0), Vector3(1.7, 0.034, 1.0), Vector3(1.7, 0.034, -1.0), Vector3(-1.7, 0.034, -1.0), R, Color(0.80, 0.55, 0.18), 3.0); o.quad(Vector3(-1.62, 0.038, 0.92), Vector3(1.62, 0.038, 0.92), Vector3(1.62, 0.038, -0.92), Vector3(-1.62, 0.038, -0.92), R, Color(0.30, 0.04, 0.05), 3.0); o.cilindro(Vector3(0, 0.03, 0), 0.6, 0.6, 0.012, R, Color(0.80, 0.55, 0.18), 24); o.cilindro(Vector3(0, 0.03, 0), 0.5, 0.5, 0.016, R, Color(0.42, 0.06, 0.06), 24)
		"lareira", "forja":
			o.caixa(Vector3(-1.2, 0, -0.5), Vector3(1.2, 0.35, 0.55), M, PE); for s in [-1.0, 1.0]: o.caixa(Vector3(s * 0.95 - 0.25, 0.35, -0.5), Vector3(s * 0.95 + 0.25, 1.5, 0.4), M, PE); o.caixa(Vector3(-0.7, 0.35, -0.5), Vector3(0.7, 1.5, -0.38), M, Color(0.2, 0.18, 0.17)); o.caixa(Vector3(-1.3, 1.5, -0.5), Vector3(1.3, 1.72, 0.55), T if n == "lareira" else M, MA if n == "lareira" else PE)
			o.caixa(Vector3(-0.8, 1.72, -0.5), Vector3(0.8, 3.0, 0.2), M, PE * 0.95); for k in 3: o.cilindro(Vector3(-0.4 + k * 0.38, 0.35, 0.0), 0.09, 0.08, 0.16, T, ME, 8)
			for k in 7: var g := o.t; o.t = Transform3D(Basis(Vector3.UP, k * 1.3), Vector3(-0.42 + k * 0.14, 0.38, -0.02 + 0.1 * sin(k * 2.0))); o.tri(Vector3(-0.15, 0, 0), Vector3(0.15, 0, 0), Vector3(0.02, 0.45 + 0.25 * sin(k * 1.9) * sin(k * 1.9), 0), T, Color(1.0, 0.42, 0.08, 1.0)); o.t = g
		"trono": o.caixa(Vector3(-0.55, 0, -0.5), Vector3(0.55, 0.18, 0.6), M, PE); o.caixa(Vector3(-0.42, 0.18, -0.4), Vector3(0.42, 0.62, 0.35), T, ME); o.caixa(Vector3(-0.38, 0.62, -0.34), Vector3(0.38, 0.70, 0.35), R, Color(0.45, 0.05, 0.06), "ftedc"); o.caixa(Vector3(-0.44, 0.62, -0.46), Vector3(0.44, 1.9, -0.34), T, ME); o.caixa(Vector3(-0.32, 0.75, -0.34), Vector3(0.32, 1.7, -0.30), R, Color(0.45, 0.05, 0.06)); _trono(o)
		"jaula":
			for y in [0.0, 1.9]: o.caixa(Vector3(-1.1, y, -1.1), Vector3(1.1, y + 0.12, 1.1), T if y == 0.0 else R, MA if y == 0.0 else FE)
			for k in 8: for s in [-1.0, 1.0]: o.cilindro(Vector3(-1.05 + k * 0.3, 0.1, s * 1.05), 0.03, 0.03, 1.85, R, FE, 6); o.cilindro(Vector3(s * 1.05, 0.1, -1.05 + k * 0.3), 0.03, 0.03, 1.85, R, FE, 6)
		"caixotes": _caixote(o, Vector3(-0.55, 0, -0.3), 1.0, 0.1); _caixote(o, Vector3(0.6, 0, 0.05), 0.85, -0.25); _caixote(o, Vector3(-0.3, 1.0, -0.2), 0.75, 0.5); _caixote(o, Vector3(-0.35, 0, 0.85), 0.6, 0.35)
		"barris": _barril(o, Vector3(-0.42, 0, -0.35)); _barril(o, Vector3(0.42, 0, -0.3)); _barril(o, Vector3(-0.05, 0, 0.42)); _barril(o, Vector3(0.0, 0.9, -0.2)); _barril(o, Vector3(0.95, 0.36, 0.35), true)
		"feno": for x in [[-0.55, 0.0, 0.0, 0.08], [0.55, 0.0, 0.1, -0.1], [0.0, 0.7, 0.0, 0.5]]: o.t = Transform3D(Basis(Vector3.UP, x[3]), Vector3(x[0], x[1], x[2])); o.caixa(Vector3(-0.5, 0, -0.75), Vector3(0.5, 0.7, 0.75), R, PA * Color(0.95, 0.85, 0.6)); for z in [-0.4, 0.4]: o.caixa(Vector3(-0.515, -0.005, z - 0.03), Vector3(0.515, 0.715, z + 0.03), R, ME, "ftedc")
		"lenha": for k in 9: var fi := 0 if k < 4 else 1 if k < 7 else 2; var cx = (k if fi == 0 else k - 4 if fi == 1 else k - 7) * 0.26 - [0.39, 0.26, 0.13][fi]; o.t = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(cx, 0.13 + fi * 0.225, -0.5)); o.cilindro(Vector3.ZERO, 0.125, 0.12, 1.0, T, MA * (0.85 + 0.05 * (k % 4)), 10)
		"bigorna": o.cilindro(Vector3.ZERO, 0.32, 0.28, 0.55, T, MA, 14); o.caixa(Vector3(-0.22, 0.55, -0.13), Vector3(0.22, 0.65, 0.13), R, FE); o.caixa(Vector3(-0.12, 0.65, -0.08), Vector3(0.12, 0.80, 0.08), R, FE); o.caixa(Vector3(-0.38, 0.80, -0.13), Vector3(0.28, 0.95, 0.13), R, FE * 1.5); o.t = Transform3D(Basis(Vector3.BACK, -PI / 2), Vector3(0.28, 0.88, 0)); o.cilindro(Vector3.ZERO, 0.10, 0.01, 0.34, R, FE * 1.5, 10)
		"armas":
			for s in [-1.0, 1.0]: o.caixa(Vector3(s * 0.62 - 0.05, 0, -0.06), Vector3(s * 0.62 + 0.05, 1.5, 0.06), T, MA); o.caixa(Vector3(s * 0.62 - 0.05, 0, -0.3), Vector3(s * 0.62 + 0.05, 0.1, 0.3), T, MA)
			for y in [0.45, 1.25]: o.caixa(Vector3(-0.65, y, -0.04), Vector3(0.65, y + 0.08, 0.04), T, CL)
			for k in 4: var x := -0.42 + k * 0.28; if k % 2 == 0: o.caixa(Vector3(x - 0.03, 0.25, 0.06), Vector3(x + 0.03, 1.25, 0.08), R, Color(0.6, 0.62, 0.66)); o.caixa(Vector3(x - 0.14, 1.25, 0.05), Vector3(x + 0.14, 1.30, 0.10), R, OU); o.caixa(Vector3(x - 0.025, 1.30, 0.05), Vector3(x + 0.025, 1.52, 0.10), T, ME)
			else: o.cilindro(Vector3(x, 0.05, 0.08), 0.022, 0.022, 1.75, T, MA, 6); o.cilindro(Vector3(x, 1.8, 0.08), 0.06, 0.0, 0.28, R, Color(0.6, 0.62, 0.66), 4)
		"caldeirao": o.cilindro(Vector3(0, 0.22, 0), 0.24, 0.48, 0.25, R, FE, 18); o.cilindro(Vector3(0, 0.47, 0), 0.48, 0.50, 0.22, R, FE, 18, false); o.cilindro(Vector3(0, 0.69, 0), 0.50, 0.42, 0.14, R, FE, 18, false); o.cilindro(Vector3(0, 0.83, 0), 0.42, 0.48, 0.05, R, FE, 18, false); o.cilindro(Vector3(0, 0.72, 0), 0.43, 0.43, 0.02, R, Color(0.25, 0.75, 0.18), 18); for k in 3: o.t = Transform3D(Basis(Vector3.UP, TAU * k / 3), Vector3.ZERO); o.cilindro(Vector3(0, 0, 0.28), 0.04, 0.05, 0.35, R, FE, 6)
		"sarcofago": o.caixa(Vector3(-0.65, 0, -1.3), Vector3(0.65, 0.18, 1.3), M, PE * 0.8); o.caixa(Vector3(-0.55, 0.18, -1.2), Vector3(0.55, 0.85, 1.2), M, PE * 0.9); o.caixa(Vector3(-0.62, 0.85, -1.27), Vector3(0.62, 1.0, 1.27), M, PE); o.caixa(Vector3(-0.32, 1.0, -0.95), Vector3(0.32, 1.10, 0.95), M, PE * 1.05); o.cilindro(Vector3(0, 1.05, -0.72), 0.17, 0.15, 0.13, M, PE * 1.08, 14)
		"placa": o.cilindro(Vector3.ZERO, 0.07, 0.06, 1.9, T, MA, 8); for x in [[1.5, 0.15, 1.0], [1.12, -0.35, -1.0]]: o.t = Transform3D(Basis(Vector3.UP, x[1]), Vector3(0, x[0], 0.07)); o.caixa(Vector3(-0.15 if x[2] > 0 else -0.6, 0, -0.02), Vector3(0.6 if x[2] > 0 else 0.15, 0.26, 0.03), T, CL); o.tri(Vector3(0.6 * x[2], 0, 0.03), Vector3(0.78 * x[2], 0.13, 0.03), Vector3(0.6 * x[2], 0.26, 0.03), T, CL) if x[2] > 0 else o.tri(Vector3(0.6 * x[2], 0.26, 0.03), Vector3(0.78 * x[2], 0.13, 0.03), Vector3(0.6 * x[2], 0, 0.03), T, CL)
		"espantalho": o.cilindro(Vector3.ZERO, 0.05, 0.05, 1.7, T, MA, 8); o.caixa(Vector3(-0.7, 1.22, -0.04), Vector3(0.7, 1.30, 0.04), T, MA); o.cilindro(Vector3(0, 0.75, 0), 0.26, 0.17, 0.6, R, Color(0.35, 0.22, 0.12), 12); for s in [-1.0, 1.0]: o.t = Transform3D(Basis(Vector3.BACK, s * PI / 2), Vector3(s * -0.15, 1.26, 0)); o.cilindro(Vector3.ZERO, 0.11, 0.09, 0.42, R, Color(0.35, 0.22, 0.12), 10); _cabeca(o)
		"espinhos":
			o.caixa(Vector3(-1.4, 0, -1.4), Vector3(1.4, 0.06, 1.4), M, PE * 0.6); for k in 25: o.cilindro(Vector3(-1.1 + (k % 5) * 0.55, 0.05, -1.1 + (k / 5) * 0.55), 0.07, 0.0, 0.7, R, Color(0.45, 0.46, 0.5), 8)
		"buraco":
			for k in 16: var a := TAU * k / 16; var b := TAU * (k + 1) / 16; var r := 1.2 + 0.14 * sin(k * 2.7); var r2 := 1.2 + 0.14 * sin(((k + 1) % 16) * 2.7); var v := Vector3(cos(a), 0, sin(a)); var w := Vector3(cos(b), 0, sin(b)); o.tri(Vector3(0, 0.03, 0), w * r2 + Vector3(0, 0.03, 0), v * r + Vector3(0, 0.03, 0), R, Color(0.004, 0.004, 0.006)); o.quad(v * r + Vector3(0, 0.035, 0), w * r2 + Vector3(0, 0.035, 0), w * (r2 + 0.18) + Vector3(0, 0.09, 0), v * (r + 0.18) + Vector3(0, 0.09, 0), P, PE * 0.8); o.quad(v * (r + 0.18) + Vector3(0, 0.09, 0), w * (r2 + 0.18) + Vector3(0, 0.09, 0), w * (r2 + 0.5), v * (r + 0.5), P, PE * 0.7)
		"obelisco": o.caixa(Vector3(-0.55, 0, -0.55), Vector3(0.55, 0.3, 0.55), M, PE * 0.8); o.caixa(Vector3(-0.42, 0.3, -0.42), Vector3(0.42, 0.5, 0.42), M, PE * 0.9); o.t = Transform3D(Basis(Vector3.UP, PI / 4), Vector3.ZERO); o.cilindro(Vector3(0, 0.5, 0), 0.48, 0.34, 3.2, P, Color(0.55, 0.55, 0.6), 4, false); o.cilindro(Vector3(0, 3.7, 0), 0.34, 0.0, 0.45, P, OU, 4, false)
		_: return null
	if o.vazia(): return null
	var me := o.malha(); me.surface_set_material(0, Recursos.mat("obra")); return me
static func _lados(o: Obra, a: float, y0: float, y1: float, bx: float, z: float) -> void:
	for s in [-1.0, 1.0]:
		var p := [Vector3(a, minf(bx, y0 - 0.15), s * z), Vector3(a + 0.99, minf(bx, y1 - 0.15), s * z), Vector3(a + 0.99, y1, s * z), Vector3(a, y0, s * z)]; if s < 0: p = [p[1], p[0], p[3], p[2]]
		o.quad(p[0], p[1], p[2], p[3], Obra.MURO, PE); o.caixa(Vector3(a, minf(y0, y1), s * z - 0.14), Vector3(a + 0.99, maxf(y0, y1) + 0.7, s * z + 0.14), Obra.MURO, PE * 0.95)
	o.quad(Vector3(a + 0.99, bx, z), Vector3(a, bx, z), Vector3(a, bx, -z), Vector3(a + 0.99, bx, -z), Obra.MURO, PE * 0.6)
static func _trono(o: Obra) -> void:
	for s in [-1.0, 1.0]: o.caixa(Vector3(s * 0.44 - 0.06, 0.62, -0.4), Vector3(s * 0.44 + 0.06, 0.95, 0.35), T, ME); o.cilindro(Vector3(s * 0.44, 0.95, 0.28), 0.09, 0.09, 0.08, R, OU, 12); o.cilindro(Vector3(s * 0.40, 1.9, -0.40), 0.07, 0.0, 0.32, R, OU, 10)
	o.cilindro(Vector3(0, 1.9, -0.40), 0.12, 0.0, 0.42, R, OU, 10)
static func _cabeca(o: Obra) -> void: o.t = Transform3D.IDENTITY; o.cilindro(Vector3(0, 1.42, 0), 0.10, 0.17, 0.14, R, PA * 0.9, 12); o.cilindro(Vector3(0, 1.56, 0), 0.17, 0.13, 0.16, R, PA * 0.9, 12); o.cilindro(Vector3(0, 1.70, 0), 0.32, 0.30, 0.03, R, ME, 16); o.cilindro(Vector3(0, 1.73, 0), 0.16, 0.05, 0.28, R, ME, 12)
