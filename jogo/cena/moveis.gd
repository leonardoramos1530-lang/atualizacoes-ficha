class_name Moveis
# Móveis e objetos levantados por código ("pronto:v_*"). A frente olha para +z, as costas encostam na parede, e a base fica em y = 0.

const T := Obra.TABUA; const M := Obra.MURO; const L := Obra.LAJE; const R := Obra.REBOCO; const P := Obra.ROCHA; const GE := 14
const MA := Color(0.62, 0.45, 0.30); const ME := Color(0.40, 0.28, 0.19); const CL := Color(0.85, 0.66, 0.44); const PE := Color(0.92, 0.90, 0.87); const FE := Color(0.13, 0.135, 0.15); const ACO := Color(0.55, 0.57, 0.62); const OU := Color(0.95, 0.66, 0.22); const PALHA := Color(0.74, 0.60, 0.30); const VERM := Color(0.30, 0.035, 0.035); const LINHO := Color(0.60, 0.55, 0.45)
# nome, tamanho em quadrados, grupo, serve de chão, luz
const FOGO := {"cor": "ff9038", "forca": 1.6, "alcance": 7, "treme": true}
const LISTA := {"lareira": ["Lareira de pedra", 2, "movel", 0, FOGO], "balcao": ["Balcão", 2, "movel", 0, {}], "banco": ["Banco comprido", 1, "movel", 0, {}], "tapete": ["Tapete", 2, "movel", 0, {}], "armario": ["Armário", 1, "movel", 0, {}], "prateleira": ["Prateleira com potes", 1, "movel", 0, {}], "livros": ["Estante de livros", 1, "movel", 0, {}], "mesa_redonda": ["Mesa redonda", 1, "movel", 0, {}], "mesa": ["Mesa simples", 1, "movel", 0, {}], "mesa_longa": ["Mesa comprida", 2, "movel", 0, {}], "cadeira": ["Cadeira simples", 1, "movel", 0, {}], "trono": ["Trono", 1, "movel", 0, {}],
	"cama": ["Cama de solteiro", 2, "movel", 0, {}], "cama_casal": ["Cama de casal", 2, "movel", 0, {}], "bau": ["Baú de ferro", 1, "movel", 0, {}], "biombo": ["Biombo", 1, "movel", 0, {}], "lustre": ["Lustre", 1, "movel", 0, {"cor": "ffb45a", "forca": 1.6, "alcance": 9, "treme": true, "y": 0.5}], "barraca": ["Barraca de acampar", 2, "movel", 0, {}], "forja": ["Forja", 2, "movel", 0, FOGO], "bigorna": ["Bigorna no cepo", 1, "movel", 0, {}], "carroca": ["Carroça coberta", 3, "movel", 0, {}], "poco": ["Poço com telhado", 2, "movel", 0, {}], "caldeirao": ["Caldeirão no fogo", 1, "movel", 0, {"cor": "8cff5a", "forca": 0.9, "alcance": 5, "treme": true}], "armas": ["Estante de armas", 1, "movel", 0, {}],
	"vitral": ["Vitral", 2, "movel", 0, {}], "fonte": ["Fonte de pedra", 3, "movel", 0, {}], "jaula": ["Jaula", 2, "movel", 0, {}], "tear": ["Tear", 1, "movel", 0, {}], "tonel": ["Tonel", 1, "movel", 0, {}], "barris": ["Barris", 1, "movel", 0, {}], "caixas": ["Caixas", 1, "movel", 0, {}], "feno": ["Feno", 1, "movel", 0, {}], "altar": ["Altar de pedra", 2, "movel", 0, {}], "banco_igreja": ["Banco de igreja", 2, "movel", 0, {}], "mo": ["Mó do moinho", 2, "movel", 0, {}], "sacos": ["Sacos de grão", 1, "movel", 0, {}], "cocho": ["Cocho", 1, "movel", 0, {}],
	"iceberg_p": ["Bloco de gelo à deriva", 4, "natureza", 1, {}], "iceberg": ["Iceberg", 12, "natureza", 1, {}], "iceberg_g": ["Iceberg gigante", 24, "natureza", 1, {}], "ilhota": ["Ilhota", 12, "natureza", 1, {}], "ilha_g": ["Ilha de praia", 26, "natureza", 1, {}], "coral": ["Coral", 2, "natureza", 1, {}], "algas": ["Algas", 2, "natureza", 0, {}], "conchas": ["Conchas e estrelas", 1, "natureza", 0, {}]}
# Medidas exatas de cada malha [x, y, z, largura, altura, fundura]. Saem de uma conta nas malhas: quem mudar uma malha muda aqui.
const MEDIDA := {"coral": [-1.3877, -0.041, -1.36, 2.4929, 1.605, 2.4306], "algas": [-0.7543, -0.03, -0.7146, 1.509, 2.1163, 1.3271], "conchas": [-0.4093, 0, -0.2835, 0.8375, 0.062, 0.6171], "lareira": [-1.06, 0, -0.5, 2.12, 3, 1], "balcao": [-1.12, 0, -0.35, 2.24, 1.35, 0.7], "banco": [-0.67, 0, -0.19, 1.34, 0.49, 0.38], "tapete": [-1.29, 0, -0.75, 2.58, 0.034, 1.5], "armario": [-0.62, 0, -0.31, 1.24, 2.04, 0.62], "prateleira": [-0.745, 0, -0.2, 1.49, 2, 0.4], "livros": [-0.745, 0, -0.2, 1.49, 2, 0.4], "mesa_redonda": [-0.6, 0, -0.6, 1.2, 1.02, 1.2], "mesa": [-0.75, 0, -0.46, 1.5, 1.01, 0.92], "mesa_longa": [-1.5, 0, -0.46, 3, 1.01, 0.92], "cadeira": [-0.24, 0, -0.25, 0.48, 1.02, 0.5], "trono": [-0.62, 0, -0.62, 1.24, 2.17, 1.24], "cama": [-0.52, 0, -1.05, 1.04, 1.05, 2.1], "cama_casal": [-0.93, 0, -1.06, 1.86, 2.15, 2.12], "bau": [-0.475, 0, -0.32, 0.95, 0.58, 0.64], "biombo": [-0.765, 0, -0.125, 1.529, 1.72, 0.25], "lustre": [-0.675, 0, -0.675, 1.35, 1.3, 1.35], "barraca": [-1.375, 0, -1.695, 2.749, 1.75, 3.389], "forja": [-0.96, 0, -0.63, 1.92, 3, 1.26], "bigorna": [-0.52, 0, -0.292, 1.04, 0.92, 0.585], "carroca": [-1.08, 0, -2.605, 2.16, 2.194, 5.211], "poco": [-1, 0, -0.825, 2, 2.62, 1.651], "caldeirao": [-0.541, 0, -0.48, 1.083, 1.557, 0.96], "armas": [-0.665, 0, -0.24, 1.33, 1.98, 0.48], "vitral": [-1.501, 0, -0.15, 3.002, 3, 0.3], "fonte": [-1.977, 0, -1.977, 3.954, 2.14, 3.954], "jaula": [-1.05, 0, -1.08, 2.1, 2, 2.16], "tear": [-0.66, 0, -0.5, 1.32, 1.75, 1], "tonel": [-0.425, 0, -0.58, 0.85, 0.934, 1.16], "barris": [-0.672, 0, -0.52, 1.343, 0.9, 1.04], "caixas": [-0.723, 0, -0.498, 1.445, 1.12, 0.997], "feno": [-0.674, 0, -0.526, 1.348, 0.847, 1.052], "altar": [-0.95, 0, -0.5, 1.9, 1.3, 1], "banco_igreja": [-1.21, 0, -0.28, 2.42, 1.02, 0.56], "mo": [-0.85, 0, -0.85, 1.7, 2.7, 1.7], "sacos": [-0.592, 0, -0.436, 1.183, 0.682, 0.873], "cocho": [-0.75, 0, -0.275, 1.5, 0.6, 0.55], "iceberg_p": [-2.9096, -1.6, -2.6523, 5.7621, 2.005, 5.5684], "iceberg": [-7.5161, -5, -10.4731, 15.3425, 11.6994, 20.3403], "iceberg_g": [-22.267, -9, -16.0425, 42.0078, 25.2118, 31.6937], "ilhota": [-11.2965, -2.5, -9.0613, 21.78, 4, 18.3784], "ilha_g": [-21.7602, -3.5, -23.9324, 44.6732, 6.1, 45.1218]}
static func e(id: String) -> bool: return id.begins_with("pronto:v_")
static func itens() -> Array:
	var l := []
	for k in LISTA:
		var x: Array = LISTA[k]; var i := Montar.item("pronto:v_" + k, x[0], x[2], MEDIDA.get(k, [-0.5, 0, -0.5, 1, 1, 1]), x[3] == 1, {"tipo": "movel", "w": 0.0, "h": 0.0})
		if not x[4].is_empty(): i.luz = x[4]
		if k.begins_with("iceberg") or k.begins_with("ilh"): i.boia = true      # o pé fica abaixo da linha d'água
		l.append(i)
	return l
static func _pes(o: Obra, w: float, d: float, h: float, e_: float, cor: Color) -> void: for s in [[-1, -1], [1, -1], [-1, 1], [1, 1]]: var x: float = s[0] * (w / 2 - e_); var z: float = s[1] * (d / 2 - e_); o.caixa(Vector3(x - e_, 0, z - e_), Vector3(x + e_, h, z + e_), T, cor, "fted")
static func _pote(o: Obra, p: Vector3, r: float, h: float, cor: Color, lad := 8) -> void: o.cilindro(p, r * 0.7, r, h * 0.55, R, cor, lad, false); o.cilindro(p + Vector3(0, h * 0.55, 0), r, r * 0.55, h * 0.35, R, cor, lad, false); o.cilindro(p + Vector3(0, h * 0.9, 0), r * 0.62, r * 0.62, h * 0.1, R, cor * 0.7, lad)
static func _acha(k: int) -> float: return fposmod(sin(k * 12.9898) * 43758.5453, 1.0)
static func malha(n: String, leve := false) -> ArrayMesh: return Montar._fim(obra_de(n, leve))
static func obra_de(n: String, leve := false) -> Obra:
	var o := Obra.new(); var lad := 8 if leve else 14
	match n:
		"lareira":
			o.caixa(Vector3(-1.0, 0, -0.45), Vector3(1.0, 0.16, 0.5), M, PE * 0.85); for s in [-1.0, 1.0]: o.caixa(Vector3(s * 0.72 - 0.22, 0.16, -0.45), Vector3(s * 0.72 + 0.22, 1.15, 0.3), M, PE); o.caixa(Vector3(s * 0.72 - 0.26, 1.0, -0.45), Vector3(s * 0.72 + 0.26, 1.15, 0.36), M, PE * 1.05, "fedb")
			o.caixa(Vector3(-0.5, 0.16, -0.45), Vector3(0.5, 1.15, -0.36), M, Color(0.16, 0.14, 0.13), "f"); o.quad(Vector3(-0.5, 1.15, -0.36), Vector3(0.5, 1.15, -0.36), Vector3(0.5, 1.15, 0.3), Vector3(-0.5, 1.15, 0.3), M, Color(0.12, 0.11, 0.10)); o.caixa(Vector3(-1.06, 1.15, -0.45), Vector3(1.06, 1.32, 0.42), T, MA, "fedcb")
			o.caixa(Vector3(-0.72, 1.32, -0.45), Vector3(0.72, 2.25, 0.12), M, PE * 0.96, "fed"); o.quad(Vector3(-0.72, 2.25, 0.12), Vector3(0.72, 2.25, 0.12), Vector3(0.5, 2.8, -0.1), Vector3(-0.5, 2.8, -0.1), M, PE * 0.96); for s in [-1.0, 1.0]: var q := [Vector3(s * 0.72, 2.25, -0.45), Vector3(s * 0.72, 2.25, 0.12), Vector3(s * 0.5, 2.8, -0.1), Vector3(s * 0.5, 2.8, -0.45)]; if s > 0: o.quad(q[1], q[0], q[3], q[2], M, PE * 0.96)
			else: o.quad(q[0], q[1], q[2], q[3], M, PE * 0.96)
			o.caixa(Vector3(-0.5, 2.8, -0.45), Vector3(0.5, 3.0, -0.1), M, PE, "fedc"); o.caixa(Vector3(-1.0, 0, -0.46), Vector3(1.0, 3.0, -0.45), M, PE * 0.8, "t"); Predio._brasa(o, Vector3(0, 0.16, -0.02), 1.25, leve); _pote(o, Vector3(-0.72, 1.32, 0.2), 0.09, 0.26, Color(0.25, 0.38, 0.55)); o.caixa(Vector3(0.55, 1.32, 0.1), Vector3(0.85, 1.38, 0.3), R, VERM * 1.6)
		"balcao":
			o.caixa(Vector3(-1.1, 0.04, -0.28), Vector3(1.1, 0.98, 0.24), T, MA, "fted"); o.caixa(Vector3(-1.12, 0.98, -0.35), Vector3(1.12, 1.07, 0.35), T, CL, "ftedcb"); o.caixa(Vector3(-1.1, 0, -0.24), Vector3(1.1, 0.1, 0.27), T, ME, "fted")
			for k in 5: var x := -1.05 + k * 0.5; o.caixa(Vector3(x, 0.1, 0.24), Vector3(x + 0.09, 0.98, 0.28), T, ME, "fed")
			if leve: return o
			for k in 3: o.cilindro(Vector3(-0.7 + k * 0.24, 1.07, 0.06 + 0.05 * (k % 2)), 0.06, 0.055, 0.14, T, CL * 0.9, 8)
			_pote(o, Vector3(0.66, 1.07, -0.05), 0.11, 0.28, Color(0.55, 0.32, 0.20)); o.caixa(Vector3(0.12, 1.07, -0.12), Vector3(0.46, 1.1, 0.12), T, ME); o.cilindro(Vector3(0.28, 1.1, 0), 0.1, 0.07, 0.07, R, Color(0.72, 0.50, 0.26), 8)
		"banco": o.caixa(Vector3(-0.67, 0.42, -0.19), Vector3(0.67, 0.49, 0.19), T, CL, "ftedcb"); for x in [-0.5, 0.5]: o.caixa(Vector3(x - 0.04, 0, -0.16), Vector3(x + 0.04, 0.42, 0.16), T, MA, "fted")
		"tapete":
			var qs := [[1.2, 0.75, VERM], [1.08, 0.63, Color(0.80, 0.55, 0.18)], [1.02, 0.57, Color(0.10, 0.14, 0.30)], [0.62, 0.34, Color(0.80, 0.55, 0.18)], [0.57, 0.29, VERM * 1.25]]; var y := 0.018
			for q in qs: var a: float = q[0]; var b: float = q[1]; o.quad(Vector3(-a, y, b), Vector3(a, y, b), Vector3(a, y, -b), Vector3(-a, y, -b), R, q[2], 3.0); y += 0.004
			o.caixa(Vector3(-1.2, 0, -0.75), Vector3(1.2, 0.018, 0.75), R, VERM * 0.7, "fted"); if leve: return o
			for k in 15: for s in [-1.0, 1.0]: var z := -0.7 + k * 0.1; o.quad(Vector3(s * 1.24 - 0.05, 0.012, z + 0.02), Vector3(s * 1.24 + 0.05, 0.012, z + 0.02), Vector3(s * 1.24 + 0.05, 0.012, z - 0.02), Vector3(s * 1.24 - 0.05, 0.012, z - 0.02), R, LINHO, 3.0)
		"armario":
			o.caixa(Vector3(-0.58, 0.08, -0.28), Vector3(0.58, 1.92, 0.24), T, MA); o.caixa(Vector3(-0.62, 1.92, -0.3), Vector3(0.62, 2.04, 0.30), T, ME, "ftedcb"); o.caixa(Vector3(-0.60, 0, -0.28), Vector3(0.60, 0.1, 0.27), T, ME)
			for s in [-1.0, 1.0]: o.caixa(Vector3(s * 0.285 - 0.265, 0.16, 0.24), Vector3(s * 0.285 + 0.265, 1.86, 0.275), T, CL * 0.9, "fedcb"); o.caixa(Vector3(s * 0.285 - 0.17, 0.3, 0.275), Vector3(s * 0.285 + 0.17, 0.95, 0.29), T, MA, "fedcb"); o.caixa(Vector3(s * 0.285 - 0.17, 1.08, 0.275), Vector3(s * 0.285 + 0.17, 1.72, 0.29), T, MA, "fedcb"); o.caixa(Vector3(s * 0.05 - 0.015, 0.95, 0.275), Vector3(s * 0.05 + 0.015, 1.08, 0.31), R, OU, "fedcb")
		"prateleira", "livros":
			var lv := n == "livros"; for s in [-1.0, 1.0]: o.caixa(Vector3(s * 0.71 - 0.035, 0, -0.2), Vector3(s * 0.71 + 0.035, 2.0, 0.2), T, MA)
			o.caixa(Vector3(-0.68, 0.05, -0.2), Vector3(0.68, 1.98, -0.16), T, ME, "ft")
			for i in 5: o.caixa(Vector3(-0.68, 0.08 + i * 0.47, -0.17), Vector3(0.68, 0.12 + i * 0.47, 0.19), T, CL, "ftcb")
			var ct := [Color(0.45, 0.10, 0.08), Color(0.10, 0.20, 0.42), Color(0.14, 0.32, 0.16), Color(0.50, 0.34, 0.12), Color(0.28, 0.12, 0.34), Color(0.62, 0.52, 0.36)]
			for i in 4:
				var y := 0.12 + i * 0.47; var x := -0.64; var j := 0
				if lv and leve: o.caixa(Vector3(-0.62, y, -0.1), Vector3(0.58, y + 0.3, 0.1), R, ct[i], "fedc"); continue
				while x < 0.58:
					var q := _acha(i * 31 + j)
					if lv: var g := 0.045 + q * 0.05; if _acha(i * 7 + j * 3) > 0.12: o.caixa(Vector3(x, y, -0.12), Vector3(x + g, y + 0.24 + q * 0.12, 0.1 + q * 0.04), R, ct[(i * 2 + j) % 6], "fedc")
					x += 0.05 + q * 0.05 if lv else 0.30 if leve else 0.21
					if not lv and x < 0.6: _pote(o, Vector3(x, y, 0.0), 0.06 + q * 0.03, 0.18 + q * 0.14, [Color(0.55, 0.32, 0.20), Color(0.24, 0.36, 0.48), Color(0.68, 0.60, 0.44), Color(0.30, 0.42, 0.26)][(i + j) % 4], 6 if leve else 8)
					j += 1
		"mesa_redonda":
			o.cilindro(Vector3(0, 0.72, 0), 0.60, 0.60, 0.07, T, CL, lad + 4); o.leque(range(12).map(func(g): return Vector2.from_angle(TAU * g / 12) * 0.6), 0.72, T, ME, 0.0, false); o.cilindro(Vector3(0, 0.1, 0), 0.10, 0.08, 0.62, T, MA, 8, false); for g in 2: var a := o.t; o.t = a * Transform3D(Basis(Vector3.UP, PI / 2 * g), Vector3.ZERO); o.caixa(Vector3(-0.42, 0, -0.06), Vector3(0.42, 0.11, 0.06), T, MA); o.t = a
			if not leve: o.cilindro(Vector3(0.05, 0.79, -0.05), 0.15, 0.17, 0.015, T, MA, 12); o.cilindro(Vector3(0.05, 0.80, -0.05), 0.09, 0.05, 0.06, R, Color(0.72, 0.50, 0.26), 8); o.cilindro(Vector3(-0.28, 0.79, 0.16), 0.045, 0.045, 0.11, T, MA, 8); _vela(o, Vector3(0.26, 0.79, 0.2))
		"mesa", "mesa_longa":
			var w := 1.5 if n == "mesa" else 3.0; for k in 4: o.caixa(Vector3(-w / 2, 0.71, -0.46 + k * 0.232), Vector3(w / 2, 0.78, -0.46 + k * 0.232 + 0.222), T, CL * (0.90 + 0.05 * k), "ftedcb")
			for x in [-w / 2 + 0.22, w / 2 - 0.22]: o.caixa(Vector3(x - 0.05, 0, -0.36), Vector3(x + 0.05, 0.71, -0.26), T, MA, "fted"); o.caixa(Vector3(x - 0.05, 0, 0.26), Vector3(x + 0.05, 0.71, 0.36), T, MA, "fted"); o.caixa(Vector3(x - 0.04, 0.58, -0.4), Vector3(x + 0.04, 0.71, 0.4), T, MA, "ftedb"); o.caixa(Vector3(x - 0.035, 0.16, -0.28), Vector3(x + 0.035, 0.26, 0.28), T, ME, "edcb")
			o.caixa(Vector3(-w / 2 + 0.2, 0.17, -0.04), Vector3(w / 2 - 0.2, 0.25, 0.04), T, ME, "ftcb"); if leve: return o
			for k in (1 if n == "mesa" else 3): var x := (k - (0 if n == "mesa" else 1)) * 0.95; o.cilindro(Vector3(x + 0.16, 0.78, 0.18), 0.14, 0.15, 0.015, R, Color(0.66, 0.62, 0.54), 12); o.cilindro(Vector3(x - 0.2, 0.78, -0.12), 0.05, 0.05, 0.12, T, MA, 8); _vela(o, Vector3(x - 0.02, 0.78, -0.2))
		"cadeira": _pes(o, 0.46, 0.46, 0.43, 0.03, MA); o.caixa(Vector3(-0.24, 0.43, -0.23), Vector3(0.24, 0.48, 0.25), T, CL, "ftedcb"); for s in [-1.0, 1.0]: o.caixa(Vector3(s * 0.2 - 0.03, 0.48, -0.23), Vector3(s * 0.2 + 0.03, 1.02, -0.18), T, MA); o.caixa(Vector3(-0.17, 0.62 + s * 0.02, -0.22), Vector3(0.17, 0.70, -0.19), T, CL, "ftcb")
		_: _oficio(o, n, leve, lad)
	return o
static func _oficio(o: Obra, n: String, leve: bool, lad: int) -> void:
	match n:
		"trono":
			o.caixa(Vector3(-0.62, 0, -0.5), Vector3(0.62, 0.14, 0.62), M, PE); o.caixa(Vector3(-0.42, 0.14, -0.42), Vector3(0.42, 0.55, 0.36), T, ME); o.caixa(Vector3(-0.38, 0.55, -0.32), Vector3(0.38, 0.64, 0.38), R, VERM * 1.3, "ftedc"); o.caixa(Vector3(-0.46, 0.55, -0.46), Vector3(0.46, 1.75, -0.32), T, ME); o.caixa(Vector3(-0.32, 0.72, -0.32), Vector3(0.32, 1.58, -0.28), R, VERM * 1.3, "fedcb")
			for s in [-1.0, 1.0]: o.caixa(Vector3(s * 0.46 - 0.06, 0.14, -0.4), Vector3(s * 0.46 + 0.06, 0.88, -0.28), T, ME); o.caixa(Vector3(s * 0.46 - 0.06, 0.14, 0.26), Vector3(s * 0.46 + 0.06, 0.82, 0.38), T, ME); o.caixa(Vector3(s * 0.46 - 0.08, 0.80, -0.4), Vector3(s * 0.46 + 0.08, 0.89, 0.42), T, MA, "ftedcb"); o.cilindro(Vector3(s * 0.46, 0.89, 0.34), 0.075, 0.06, 0.08, R, OU, 8); o.cilindro(Vector3(s * 0.42, 1.75, -0.39), 0.07, 0.0, 0.3, R, OU, 8)
			o.cilindro(Vector3(0, 1.75, -0.39), 0.13, 0.02, 0.42, R, OU, 8); o.cilindro_z(Vector3(0, 1.66, -0.33), 0.09, 0.05, R, OU, 10)
		"cama", "cama_casal":
			var w := 0.5 if n == "cama" else 0.88; _pes(o, w * 2, 2.0, 0.3, 0.05, MA); o.caixa(Vector3(-w, 0.24, -1.0), Vector3(w, 0.38, 1.0), T, MA, "ftedb"); o.caixa(Vector3(-w - 0.02, 0, -1.05), Vector3(w + 0.02, 1.05, -0.97), T, ME, "ftedc"); o.caixa(Vector3(-w - 0.02, 0, 0.97), Vector3(w + 0.02, 0.62, 1.04), T, ME, "ftedc"); o.caixa(Vector3(-w + 0.03, 0.34, -0.96), Vector3(w - 0.03, 0.50, 0.96), R, LINHO, "ftedc")
			o.caixa(Vector3(-w + 0.01, 0.38, -0.42), Vector3(w - 0.01, 0.54, 0.97), R, Color(0.14, 0.22, 0.40) if n == "cama" else VERM * 1.1, "tedc"); o.caixa(Vector3(-w + 0.01, 0.50, -0.56), Vector3(w - 0.01, 0.56, -0.40), R, LINHO * 1.06, "ftedc")
			for s in ([0.0] if n == "cama" else [-0.42, 0.42]): o.caixa(Vector3(s - 0.33, 0.50, -0.92), Vector3(s + 0.33, 0.62, -0.62), R, Color(0.94, 0.92, 0.86), "ftedc")
			if n == "cama_casal":      # dossel
				for s in [[-1, -1], [1, -1], [-1, 1], [1, 1]]: o.caixa(Vector3(s[0] * (w - 0.02) - 0.045, 0, s[1] * 1.0 - 0.045), Vector3(s[0] * (w - 0.02) + 0.045, 2.05, s[1] * 1.0 + 0.045), T, ME, "fted")
				o.caixa(Vector3(-w - 0.05, 2.05, -1.06), Vector3(w + 0.05, 2.15, 1.06), T, ME, "ftedcb"); if not leve: for s in [-1.0, 1.0]: for z in [-0.86, 0.86]: o.caixa(Vector3(s * (w - 0.02) - 0.03, 0.3, z - 0.12), Vector3(s * (w - 0.02) + 0.03, 2.05, z + 0.12), R, VERM * 1.3, "fted")
		"bau":
			o.caixa(Vector3(-0.46, 0, -0.28), Vector3(0.46, 0.38, 0.28), T, MA); for k in 5: var a := PI * k / 5; var b := PI * (k + 1) / 5; o.quad(Vector3(-0.46, 0.38 + sin(a) * 0.2, cos(a) * 0.28), Vector3(0.46, 0.38 + sin(a) * 0.2, cos(a) * 0.28), Vector3(0.46, 0.38 + sin(b) * 0.2, cos(b) * 0.28), Vector3(-0.46, 0.38 + sin(b) * 0.2, cos(b) * 0.28), T, CL); o.tri(Vector3(0.46, 0.38, 0), Vector3(0.46, 0.38 + sin(b) * 0.2, cos(b) * 0.28), Vector3(0.46, 0.38 + sin(a) * 0.2, cos(a) * 0.28), T, MA); o.tri(Vector3(-0.46, 0.38, 0), Vector3(-0.46, 0.38 + sin(a) * 0.2, cos(a) * 0.28), Vector3(-0.46, 0.38 + sin(b) * 0.2, cos(b) * 0.28), T, MA)
			o.caixa(Vector3(-0.475, 0.34, -0.295), Vector3(0.475, 0.41, 0.295), R, FE, "ftedcb"); for x in [-0.36, 0.36]: o.caixa(Vector3(x - 0.035, 0, -0.29), Vector3(x + 0.035, 0.36, 0.29), R, FE, "ftedb"); for k in 5: var a := PI * k / 5; var b := PI * (k + 1) / 5; o.quad(Vector3(x - 0.035, 0.385 + sin(a) * 0.205, cos(a) * 0.288), Vector3(x + 0.035, 0.385 + sin(a) * 0.205, cos(a) * 0.288), Vector3(x + 0.035, 0.385 + sin(b) * 0.205, cos(b) * 0.288), Vector3(x - 0.035, 0.385 + sin(b) * 0.205, cos(b) * 0.288), R, FE)
			o.caixa(Vector3(-0.06, 0.26, 0.28), Vector3(0.06, 0.44, 0.32), R, OU, "fedcb")
		"biombo":
			for k in 3: var g := o.t; o.t = Transform3D(Basis(Vector3.UP, 0.38 if k % 2 == 0 else -0.38), Vector3((k - 1) * 0.5, 0, 0)); _folha_biombo(o, k); o.t = g
		"lustre":      # pendurado: a base da peça é o ponto mais baixo
			o.cilindro(Vector3(0, 0.1, 0), 0.05, 0.05, 1.2, R, FE, 6); o.cilindro(Vector3(0, 0.0, 0), 0.02, 0.09, 0.14, R, FE, 8); for g in 8: var a := TAU * g / 8; var b := TAU * (g + 1) / 8; var q := Vector3(cos(a) * 0.62, 0.3, sin(a) * 0.62); var z := Vector3(cos(b) * 0.62, 0.3, sin(b) * 0.62); o.viga(q, z, 0.06, 0.07, T, ME); _vela(o, q + Vector3(0, 0.05, 0)); if g % 2 == 0: o.viga(q, Vector3(0, 1.0, 0), 0.025, 0.025, R, FE); o.viga(Vector3(0, 0.3, 0), q, 0.04, 0.04, R, FE)
		"barraca":
			for s in [1.0, -1.0]:
				o.t = Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3.ZERO); var c := LINHO if s > 0 else LINHO * 0.92; var a := Vector3(1.05, 0.0, 1.3); var b := Vector3(1.05, 0.0, -1.3); var c1 := Vector3(0, 1.62, -1.3); var d := Vector3(0, 1.62, 1.3); var m0 := Vector3(0.55, 0.72, 1.3); var m1 := Vector3(0.55, 0.72, -1.3)
				o.quad(a, b, m1, m0, R, c, 3.0); o.quad(m0, m1, c1, d, R, c, 3.0); o.quad(b, a, m0, m1, R, c * 0.55, 3.0); o.quad(m1, m0, d, c1, R, c * 0.55, 3.0)
				if s > 0: o.quad(Vector3(0.08, 0, 1.28), Vector3(1.03, 0, 1.28), Vector3(0.55, 0.72, 1.28), Vector3(0.04, 1.5, 1.28), R, c * 0.85, 3.0); o.quad(Vector3(1.03, 0, 1.27), Vector3(0.08, 0, 1.27), Vector3(0.04, 1.5, 1.27), Vector3(0.55, 0.72, 1.27), R, c * 0.5, 3.0)
				else: for f in [0.0, 1.0]: var za: float = 1.28 - f * 0.02; var pa := [Vector3(-1.03, 0, za), Vector3(1.03, 0, za), Vector3(0.55, 0.72, za), Vector3(-0.55, 0.72, za)]; if f == 0.0: o.quad(pa[0], pa[1], pa[2], pa[3], R, c * 0.85, 3.0); o.tri(pa[3], pa[2], Vector3(0, 1.6, za), R, c * 0.85)
				else: o.quad(pa[1], pa[0], pa[3], pa[2], R, c * 0.5, 3.0); o.tri(pa[2], pa[3], Vector3(0, 1.6, za), R, c * 0.5)
				o.viga(Vector3(0, 0, 1.33), Vector3(0, 1.75, 1.33), 0.06, 0.06, T, MA); for x in [-1.0, 1.0]: o.viga(Vector3(x * 1.05, 0.02, 1.3), Vector3(x * 1.3, 0.0, 1.62), 0.02, 0.02, R, LINHO); o.viga(Vector3(x * 1.3, 0.0, 1.62), Vector3(x * 1.34, 0.18, 1.66), 0.05, 0.05, T, ME)
			o.t = Transform3D.IDENTITY; o.viga(Vector3(0, 1.66, -1.45), Vector3(0, 1.66, 1.45), 0.06, 0.06, T, MA); o.caixa(Vector3(-0.85, 0, -1.1), Vector3(-0.15, 0.1, 0.9), R, Color(0.30, 0.36, 0.22), "ftedc"); o.caixa(Vector3(-0.8, 0.1, -1.05), Vector3(-0.2, 0.2, -0.75), R, LINHO, "ftedc")
		"forja":
			o.caixa(Vector3(-0.9, 0, -0.62), Vector3(0.9, 0.78, 0.45), M, PE * 0.92, "fted"); o.caixa(Vector3(-0.96, 0.78, -0.62), Vector3(0.96, 0.90, 0.52), M, PE, "ftedb"); for q in [[-0.96, -0.62, 0.96, -0.3], [-0.96, 0.28, 0.96, 0.52], [-0.96, -0.3, -0.45, 0.28], [0.62, -0.3, 0.96, 0.28]]: o.leque([Vector2(q[0], q[1]), Vector2(q[2], q[1]), Vector2(q[2], q[3]), Vector2(q[0], q[3])], 0.9, M, PE, 0.0, true)
			o.leque([Vector2(-0.45, -0.3), Vector2(0.62, -0.3), Vector2(0.62, 0.28), Vector2(-0.45, 0.28)], 0.80, R, Color(0.06, 0.03, 0.02), 0.0, true); for i in (4 if leve else 9): var q := Vector3(-0.3 + _acha(i) * 0.75, 0.80, -0.2 + _acha(i + 20) * 0.4); o.cilindro(q, 0.09, 0.05, 0.08, R, Color(0.08, 0.06, 0.06), 6); o.chama(q + Vector3(-0.06, 0.03, 0), q + Vector3(0.06, 0.03, 0.02), q + Vector3(0, 0.16 + _acha(i + 7) * 0.12, 0))
			o.caixa(Vector3(-0.7, 0.9, -0.62), Vector3(0.8, 1.55, -0.45), M, PE * 0.8, "fed"); var hx := 0.05; for k in 4: var g := o.t; o.t = Transform3D(Basis(Vector3.UP, PI / 2 * k), Vector3(hx, 0, -0.07)); var e0 := 0.9 if k % 2 == 0 else 0.56; var e1 := 0.56 if k % 2 == 0 else 0.9; o.quad(Vector3(-e0, 1.55, e1), Vector3(e0, 1.55, e1), Vector3(0.26, 2.25, 0.26), Vector3(-0.26, 2.25, 0.26), M, PE * 0.9); o.quad(Vector3(e0, 1.55, e1), Vector3(-e0, 1.55, e1), Vector3(-0.26, 2.25, 0.26), Vector3(0.26, 2.25, 0.26), M, PE * 0.3); o.t = g
			o.caixa(Vector3(hx - 0.27, 2.25, -0.34), Vector3(hx + 0.27, 3.0, 0.2), M, PE * 0.92); for s in [-1.0, 1.0]: o.caixa(Vector3(hx + s * 0.84 - 0.06, 0.9, 0.36), Vector3(hx + s * 0.84 + 0.06, 1.6, 0.48), T, ME, "fted")
			o.caixa(Vector3(-0.86, 0.94, -0.1), Vector3(-0.5, 1.2, 0.1), R, Color(0.36, 0.20, 0.12), "ftedc")
		"bigorna": o.cilindro(Vector3.ZERO, 0.30, 0.27, 0.5, T, MA, lad); o.cilindro(Vector3(0, 0.34, 0), 0.292, 0.288, 0.06, R, FE, lad, false); o.caixa(Vector3(-0.2, 0.5, -0.12), Vector3(0.2, 0.58, 0.12), R, FE); o.caixa(Vector3(-0.1, 0.58, -0.07), Vector3(0.1, 0.70, 0.07), R, FE); o.caixa(Vector3(-0.32, 0.70, -0.12), Vector3(0.22, 0.84, 0.12), R, ACO, "ftedcb"); var g := o.t; o.t = Transform3D(Basis(Vector3.BACK, -PI / 2), Vector3(0.22, 0.78, 0)); o.cilindro(Vector3.ZERO, 0.09, 0.01, 0.3, R, ACO, 8); o.t = g; o.viga(Vector3(-0.2, 0.87, 0.02), Vector3(0.14, 0.87, -0.05), 0.03, 0.03, T, CL); o.caixa(Vector3(-0.27, 0.84, -0.05), Vector3(-0.17, 0.92, 0.1), R, FE * 1.6)
		"armas":
			for s in [-1.0, 1.0]: o.caixa(Vector3(s * 0.62 - 0.045, 0, -0.06), Vector3(s * 0.62 + 0.045, 1.5, 0.04), T, MA); o.caixa(Vector3(s * 0.62 - 0.045, 0, -0.22), Vector3(s * 0.62 + 0.045, 0.1, 0.24), T, MA)
			for y in [0.42, 1.22]: o.caixa(Vector3(-0.62, y, -0.04), Vector3(0.62, y + 0.08, 0.03), T, CL, "ftcb")
			for k in 5:
				var x := -0.46 + k * 0.23
				match k % 3:
					0: o.caixa(Vector3(x - 0.028, 0.3, 0.045), Vector3(x + 0.028, 1.18, 0.06), R, ACO * 1.15, "ftedcb"); o.caixa(Vector3(x - 0.12, 1.18, 0.03), Vector3(x + 0.12, 1.225, 0.075), R, OU, "ftedcb"); o.caixa(Vector3(x - 0.02, 1.225, 0.035), Vector3(x + 0.02, 1.42, 0.07), T, ME); o.cilindro(Vector3(x, 1.42, 0.05), 0.03, 0.03, 0.05, R, OU, 6)
					1: o.cilindro(Vector3(x, 0.04, 0.06), 0.02, 0.02, 1.7, T, CL, 6, false); o.cilindro(Vector3(x, 1.72, 0.06), 0.05, 0.0, 0.26, R, ACO * 1.15, 4, false)
					_: o.cilindro(Vector3(x, 0.1, 0.06), 0.02, 0.02, 1.35, T, CL, 6); o.caixa(Vector3(x - 0.02, 1.16, 0.045), Vector3(x + 0.16, 1.40, 0.075), R, ACO, "ftedcb")
			o.cilindro_z(Vector3(0.0, 0.82, 0.08), 0.24, 0.04, R, Color(0.30, 0.10, 0.08), lad); o.cilindro_z(Vector3(0.0, 0.82, 0.12), 0.07, 0.04, R, ACO, 8)
		"caldeirao":
			o.cilindro(Vector3(0, 0.28, 0), 0.2, 0.40, 0.2, R, FE, lad, false); o.cilindro(Vector3(0, 0.48, 0), 0.40, 0.42, 0.2, R, FE, lad, false); o.cilindro(Vector3(0, 0.68, 0), 0.42, 0.34, 0.12, R, FE, lad, false); o.cilindro(Vector3(0, 0.80, 0), 0.34, 0.40, 0.05, R, FE * 1.5, lad, false); o.leque(range(lad).map(func(k): return Vector2.from_angle(TAU * k / lad) * 0.38), 0.79, R, Color(0.30, 0.95, 0.20), 4.0, true); o.leque(range(lad).map(func(k): return Vector2.from_angle(TAU * k / lad) * 0.2), 0.28, R, FE, 0.0, false)
			for k in 3: o.viga(Vector3(cos(k * 2.094) * 0.52, 0, sin(k * 2.094) * 0.52), Vector3(0, 1.55, 0), 0.045, 0.045, T, MA)
			o.viga(Vector3(0, 0.84, 0), Vector3(0, 1.5, 0), 0.02, 0.02, R, FE); Predio._brasa(o, Vector3.ZERO, 0.8, leve); if not leve: for k in 3: o.cilindro(Vector3(cos(k * 2.0 + 0.4) * 0.16, 0.79, sin(k * 2.0 + 0.4) * 0.16), 0.05, 0.02, 0.04, R, Color(0.5, 1.0, 0.35), 6)
		"vitral":
			o.t = Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.15)); o.parede(-1.5, 1.5, 0.0, 3.0, 0.3, [[-1.1, 1.1, 0.5, 2.8, "v"]], M, PE, PE, PE * 0.8, true, 1.0, 0.0, true, 0); o.t = Transform3D.IDENTITY
			for s in [-1.0, 1.0]: o.caixa(Vector3(s * 1.5 - 0.001, 0, -0.15), Vector3(s * 1.5 + 0.001, 3.0, 0.15), M, PE, "ed"); for x in [-0.37, 0.37]: o.caixa(Vector3(x - 0.03, 0.5, -0.03), Vector3(x + 0.03, 2.6, 0.03), M, PE * 0.9, "fted")
			for y in [1.1, 1.75]: o.caixa(Vector3(-1.1, y, -0.025), Vector3(1.1, y + 0.05, 0.025), M, PE * 0.9, "ftcb")
		"fonte":
			o.cilindro(Vector3.ZERO, 1.9, 1.84, 0.5, M, PE, 16, false); var b := [] ; for k in 16: var g := o.t; o.t = Transform3D(Basis(Vector3.UP, TAU * (k + 0.5) / 16), Vector3.ZERO); o.caixa(Vector3(-0.38, 0.42, 1.56), Vector3(0.38, 0.6, 1.94), M, PE * 1.04, "ftedcb"); o.caixa(Vector3(-0.35, 0.1, 1.56), Vector3(0.35, 0.42, 1.6), M, PE * 0.7, "t"); o.t = g; b.append(Vector2.from_angle(TAU * k / 16) * 1.66)
			o.leque(b, 0.4, R, Color(0.10, 0.34, 0.44), 3.0, true); o.cilindro(Vector3(0, 0.1, 0), 0.34, 0.2, 1.05, M, PE, 10, false); o.cilindro(Vector3(0, 1.12, 0), 0.22, 0.85, 0.26, M, PE, 16, false); o.cilindro(Vector3(0, 1.38, 0), 0.85, 0.85, 0.06, M, PE, 16, false); o.leque(range(16).map(func(k): return Vector2.from_angle(TAU * k / 16) * 0.83), 1.41, R, Color(0.14, 0.42, 0.52), 3.0, true); o.cilindro(Vector3(0, 1.38, 0), 0.13, 0.08, 0.5, M, PE, 10); o.cilindro(Vector3(0, 1.88, 0), 0.06, 0.16, 0.12, M, PE, 10); o.cilindro(Vector3(0, 2.0, 0), 0.16, 0.02, 0.14, M, PE, 10)
			if not leve: for k in 8: var a := TAU * k / 8; var q := Vector3(cos(a), 0, sin(a)); var ant := q * 0.82 + Vector3(0, 1.43, 0); for j in 3: var u := (j + 1) / 3.0; var z := q * (0.82 + 0.42 * u) + Vector3(0, 1.43 + 0.12 * u - 1.14 * u * u, 0); o.viga(ant, z, 0.05, 0.03, R, Color(0.55, 0.78, 0.86)); ant = z
		"jaula":
			for y in [0.0, 1.9]: o.caixa(Vector3(-1.05, y, -1.05), Vector3(1.05, y + 0.1, 1.05), T if y == 0.0 else R, MA if y == 0.0 else FE, "ftedcb")
			for k in 8: for s in [-1.0, 1.0]: o.cilindro(Vector3(-1.0 + k * 0.2857, 0.1, s * 1.0), 0.028, 0.028, 1.8, R, FE, 5, false); if k in range(1, 7): o.cilindro(Vector3(s * 1.0, 0.1, -1.0 + k * 0.2857), 0.028, 0.028, 1.8, R, FE, 5, false)
			for s in [-1.0, 1.0]: o.caixa(Vector3(-1.0, 1.0, s * 1.0 - 0.03), Vector3(1.0, 1.06, s * 1.0 + 0.03), R, FE, "ftcb"); o.caixa(Vector3(s * 1.0 - 0.03, 1.0, -1.0), Vector3(s * 1.0 + 0.03, 1.06, 1.0), R, FE, "edcb")
			o.caixa(Vector3(0.32, 0.9, 1.0), Vector3(0.52, 1.16, 1.08), R, OU * 0.7, "ftedcb")
		"tear":
			for s in [-1.0, 1.0]: o.caixa(Vector3(s * 0.6 - 0.05, 0, -0.5), Vector3(s * 0.6 + 0.05, 1.75, -0.4), T, MA); o.caixa(Vector3(s * 0.6 - 0.05, 0, 0.3), Vector3(s * 0.6 + 0.05, 0.95, 0.4), T, MA); o.caixa(Vector3(s * 0.6 - 0.04, 0.8, -0.45), Vector3(s * 0.6 + 0.04, 0.9, 0.38), T, MA, "ftedcb"); o.caixa(Vector3(s * 0.6 - 0.04, 0.1, -0.45), Vector3(s * 0.6 + 0.04, 0.18, 0.38), T, ME, "edcb")
			for q in [[1.68, -0.45], [0.95, -0.45], [0.9, 0.35], [0.3, 0.35]]: o.viga(Vector3(-0.66, q[0], q[1]), Vector3(0.66, q[0], q[1]), 0.07, 0.07, T, CL)
			o.quad(Vector3(-0.5, 0.93, 0.35), Vector3(0.5, 0.93, 0.35), Vector3(0.5, 0.97, -0.05), Vector3(-0.5, 0.97, -0.05), R, VERM * 1.5, 3.0); for k in (7 if leve else 14): var x := -0.48 + k * (0.16 if leve else 0.074); o.viga(Vector3(x, 0.97, -0.05), Vector3(x, 1.64, -0.43), 0.012, 0.012, R, LINHO, "fted")
			o.quad(Vector3(-0.5, 0.34, 0.39), Vector3(0.5, 0.34, 0.39), Vector3(0.5, 0.9, 0.39), Vector3(-0.5, 0.9, 0.39), R, VERM * 1.4, 3.0); o.caixa(Vector3(-0.55, 1.05, -0.12), Vector3(0.55, 1.15, -0.06), T, ME, "ftedcb")
		"tonel":      # deitado no berço, com torneira
			for z in [-0.26, 0.26]: o.caixa(Vector3(-0.42, 0, z - 0.06), Vector3(0.42, 0.16, z + 0.06), T, ME); o.t = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.52, -0.46)); o.cilindro(Vector3.ZERO, 0.34, 0.42, 0.46, T, MA, lad, true); o.cilindro(Vector3(0, 0.46, 0), 0.42, 0.34, 0.46, T, MA, lad, true, T); o.leque(range(lad).map(func(k): return Vector2.from_angle(TAU * k / lad) * 0.34), 0.0, T, CL, 0.0, false)
			for y in [0.10, 0.34, 0.54, 0.78]: o.cilindro(Vector3(0, y, 0), 0.375 if y < 0.2 else 0.415 if y < 0.5 else 0.425 if y < 0.6 else 0.382, 0.382 if y < 0.2 else 0.425 if y < 0.5 else 0.415 if y < 0.6 else 0.37, 0.05, R, FE, lad, false)
			o.t = Transform3D.IDENTITY; o.viga(Vector3(0, 0.34, 0.44), Vector3(0, 0.34, 0.58), 0.05, 0.05, T, CL); o.caixa(Vector3(-0.015, 0.34, 0.51), Vector3(0.015, 0.45, 0.54), T, ME)
		"barris": Modelos._barril(o, Vector3(-0.28, 0, -0.14)); o.t = Transform3D(Basis.from_scale(Vector3.ONE * 0.82), Vector3(0.36, 0, 0.14)); Modelos._barril(o, Vector3.ZERO); o.t = Transform3D.IDENTITY
		"caixas": Modelos._caixote(o, Vector3(-0.28, 0, -0.1), 0.66, 0.08); Modelos._caixote(o, Vector3(0.36, 0, 0.1), 0.5, -0.3); Modelos._caixote(o, Vector3(-0.22, 0.66, -0.12), 0.46, 0.4)
		"feno": for x in [[-0.33, 0.0, 0.0, 0.06], [0.33, 0.0, 0.04, -0.08], [0.0, 0.42, 0.0, 0.4]]: o.t = Transform3D(Basis(Vector3.UP, x[3]), Vector3(x[0], x[1], x[2])); o.caixa(Vector3(-0.31, 0, -0.44), Vector3(0.31, 0.42, 0.44), R, PALHA); for z in [-0.24, 0.24]: o.caixa(Vector3(-0.318, 0.0, z - 0.02), Vector3(0.318, 0.427, z + 0.02), R, ME, "ftedc")
		"altar":
			o.caixa(Vector3(-0.95, 0, -0.45), Vector3(0.95, 0.12, 0.5), M, PE * 0.9); for s in [-1.0, 1.0]: o.caixa(Vector3(s * 0.66 - 0.16, 0.12, -0.32), Vector3(s * 0.66 + 0.16, 0.92, 0.32), M, PE); o.caixa(Vector3(-0.5, 0.12, -0.24), Vector3(0.5, 0.92, 0.24), M, PE * 0.86, "ft"); o.caixa(Vector3(-0.95, 0.92, -0.42), Vector3(0.95, 1.05, 0.42), M, PE * 1.06, "ftedcb")
			o.quad(Vector3(-0.34, 1.056, 0.43), Vector3(0.34, 1.056, 0.43), Vector3(0.34, 1.056, -0.42), Vector3(-0.34, 1.056, -0.42), R, VERM * 1.4, 3.0); o.quad(Vector3(-0.34, 0.5, 0.434), Vector3(0.34, 0.5, 0.434), Vector3(0.34, 1.056, 0.43), Vector3(-0.34, 1.056, 0.43), R, VERM * 1.4, 3.0); o.quad(Vector3(-0.3, 0.54, 0.44), Vector3(0.3, 0.54, 0.44), Vector3(0.3, 0.60, 0.44), Vector3(-0.3, 0.60, 0.44), R, OU, 3.0)
			for s in [-1.0, 1.0]: _vela(o, Vector3(s * 0.68, 1.05, 0.05)); _vela(o, Vector3(s * 0.52, 1.05, -0.15))
			o.cilindro(Vector3(0, 1.06, 0), 0.09, 0.03, 0.05, R, OU, 10); o.cilindro(Vector3(0, 1.11, 0), 0.025, 0.025, 0.08, R, OU, 6, false); o.cilindro(Vector3(0, 1.19, 0), 0.03, 0.09, 0.11, R, OU, 10)
		"banco_igreja": o.caixa(Vector3(-1.2, 0.42, -0.2), Vector3(1.2, 0.48, 0.2), T, CL, "ftedcb"); o.caixa(Vector3(-1.2, 0.48, -0.27), Vector3(1.2, 0.98, -0.21), T, MA, "ftedcb"); for x in [-1.17, 0.0, 1.17]: o.caixa(Vector3(x - 0.04, 0, -0.28), Vector3(x + 0.04, 1.02 if x != 0.0 else 0.42, 0.22 if x == 0.0 else -0.18), T, ME, "ftedc"); if x != 0.0: o.caixa(Vector3(x - 0.04, 0, -0.18), Vector3(x + 0.04, 0.66, 0.24), T, ME, "fedc")
		"mo": o.cilindro(Vector3.ZERO, 0.85, 0.85, 0.42, T, MA, 16); o.cilindro(Vector3(0, 0.42, 0), 0.72, 0.72, 0.2, M, PE, 16); o.cilindro(Vector3(0, 0.64, 0), 0.70, 0.68, 0.22, M, PE * 1.06, 16); o.cilindro(Vector3(0, 0.86, 0), 0.10, 0.34, 0.5, T, CL, 8, false); o.leque(range(8).map(func(k): return Vector2.from_angle(TAU * k / 8) * 0.33), 1.33, R, PALHA, 0.0, true); o.viga(Vector3(0, 1.3, 0), Vector3(0, 2.7, 0), 0.12, 0.12, T, ME); for s in [-1.0, 1.0]: o.viga(Vector3(s * 0.62, 0.42, 0), Vector3(s * 0.62, 1.5, 0), 0.08, 0.08, T, ME); o.viga(Vector3(0, 1.46, 0), Vector3(s * 0.66, 1.46, 0), 0.08, 0.08, T, ME)
		"sacos": for q in [[-0.34, 0.0, 0.0, 1.0], [0.05, 0.0, -0.08, 1.1], [0.38, 0.0, 0.05, 0.9], [-0.1, 0.0, 0.26, 0.75]]: var s: float = q[3]; var b := Vector3(q[0], q[1], q[2]); var c := Color(0.72, 0.60, 0.42) * (0.85 + 0.2 * _acha(int(q[0] * 50.0) + 60)); o.cilindro(b, 0.17 * s, 0.235 * s, 0.22 * s, R, c, 8, false); o.cilindro(b + Vector3(0, 0.22 * s, 0), 0.235 * s, 0.16 * s, 0.26 * s, R, c, 8, false); o.cilindro(b + Vector3(0, 0.48 * s, 0), 0.16 * s, 0.05 * s, 0.07 * s, R, c, 8, false); o.cilindro(b + Vector3(0, 0.54 * s, 0), 0.05 * s, 0.11 * s, 0.08 * s, R, c * 0.9, 8)
		"cocho":
			for s in [-1.0, 1.0]: o.caixa(Vector3(s * 0.55 - 0.05, 0, -0.24), Vector3(s * 0.55 + 0.05, 0.3, 0.24), T, ME); o.caixa(Vector3(s * 0.72 - 0.03, 0.26, -0.27), Vector3(s * 0.72 + 0.03, 0.6, 0.27), T, MA); o.caixa(Vector3(-0.7, 0.28, s * 0.25 - 0.025), Vector3(0.7, 0.58, s * 0.25 + 0.025), T, CL)
			o.caixa(Vector3(-0.7, 0.24, -0.25), Vector3(0.7, 0.30, 0.25), T, MA, "ftedb"); o.caixa(Vector3(-0.69, 0.3, -0.225), Vector3(0.69, 0.46, 0.225), R, PALHA, "c")
		_: _la_fora(o, n, leve, lad)
static func _folha_biombo(o: Obra, k: int) -> void:
	o.caixa(Vector3(-0.22, 0.14, -0.012), Vector3(0.22, 1.6, 0.012), R, [Color(0.56, 0.42, 0.26), Color(0.46, 0.32, 0.20), Color(0.56, 0.42, 0.26)][k], "ft")
	for x in [-0.25, 0.25]: o.caixa(Vector3(x - 0.025, 0, -0.025), Vector3(x + 0.025, 1.72, 0.025), T, ME)
	for y in [0.1, 0.84, 1.6]: o.caixa(Vector3(-0.25, y, -0.02), Vector3(0.25, y + 0.05, 0.02), T, ME, "ftcb")
static func _la_fora(o: Obra, n: String, leve: bool, lad: int) -> void:
	match n:
		"carroca":
			o.caixa(Vector3(-0.85, 0.72, -1.35), Vector3(0.85, 0.80, 1.35), T, CL, "ftedcb"); for s in [-1.0, 1.0]: o.caixa(Vector3(s * 0.85 - 0.035, 0.80, -1.35), Vector3(s * 0.85 + 0.035, 1.25, 1.35), T, MA); o.caixa(Vector3(-0.82, 0.80, s * 1.32 - 0.03), Vector3(0.82, 1.1 if s > 0 else 1.25, s * 1.32 + 0.03), T, MA); _roda(o, Vector3(s * 0.98, 0.52, -0.8), 0.52, leve); _roda(o, Vector3(s * 0.98, 0.42, 0.85), 0.42, leve)
			for z in [-0.8, 0.85]: o.viga(Vector3(-0.95, 0.5 if z < 0 else 0.42, z), Vector3(0.95, 0.5 if z < 0 else 0.42, z), 0.09, 0.09, T, ME)
			for s in [-0.3, 0.3]: o.viga(Vector3(s, 0.55, 1.3), Vector3(s * 1.5, 0.5, 2.6), 0.07, 0.07, T, MA); o.caixa(Vector3(-0.72, 1.2, 0.95), Vector3(0.72, 1.27, 1.3), T, CL, "ftedcb")
			var ng := 5 if leve else 8      # lona em arco
			for k in ng:
				var a := PI * k / ng; var b := PI * (k + 1) / ng; var p := Vector3(cos(a) * 0.86, 1.22 + sin(a) * 0.95, 0); var q := Vector3(cos(b) * 0.86, 1.22 + sin(b) * 0.95, 0); var za := Vector3(0, 0, 0.8); var zb := Vector3(0, 0, -1.4); var c := LINHO * (0.94 + 0.08 * (k % 2)); o.quad(p + za, p + zb, q + zb, q + za, R, c, 3.0); o.quad(p + zb, p + za, q + za, q + zb, R, c * 0.5, 3.0)
				if not leve: for z in [0.8, -1.4, -0.3]: o.viga(p + Vector3(0, 0, z), q + Vector3(0, 0, z), 0.05, 0.05, T, MA)
		"poco":
			o.cilindro(Vector3.ZERO, 0.78, 0.74, 0.72, M, PE, lad + 2, false); for k in lad + 2: var g := o.t; var lg := 0.74 * tan(PI / (lad + 2)); o.t = Transform3D(Basis(Vector3.UP, TAU * k / (lad + 2)), Vector3.ZERO); o.caixa(Vector3(-lg - 0.03, 0.66, 0.5), Vector3(lg + 0.03, 0.8, 0.82), M, PE * 1.05, "ftedcb"); o.caixa(Vector3(-lg, 0.0, 0.5), Vector3(lg, 0.68, 0.54), M, PE * 0.5, "t"); o.t = g
			o.leque(range(12).map(func(k): return Vector2.from_angle(TAU * k / 12) * 0.56), 0.2, R, Color(0.03, 0.10, 0.14), 3.0, true); for s in [-1.0, 1.0]: o.caixa(Vector3(s * 0.72 - 0.06, 0.7, -0.06), Vector3(s * 0.72 + 0.06, 2.1, 0.06), T, MA)
			o.viga(Vector3(-0.72, 1.55, 0), Vector3(0.95, 1.55, 0), 0.13, 0.13, T, CL); o.viga(Vector3(0.95, 1.55, 0), Vector3(0.95, 1.3, 0.12), 0.05, 0.05, R, FE); o.viga(Vector3(0.1, 1.5, 0), Vector3(0.1, 1.05, 0), 0.03, 0.03, R, LINHO); o.cilindro(Vector3(0.1, 0.84, 0), 0.10, 0.14, 0.22, T, MA, 8)
			for s in [1.0, -1.0]: o.t = Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3.ZERO); o.placa([Vector3(-1.0, 1.95, 0.78), Vector3(1.0, 1.95, 0.78), Vector3(1.0, 2.55, 0), Vector3(-1.0, 2.55, 0)], Vector3(0, 0.07, 0), Obra.TELHA, Color(0.72, 0.20, 0.10), T, ME)
			o.t = Transform3D.IDENTITY; for s in [-1.0, 1.0]: for m in [-1.0, 1.0]: o.viga(Vector3(s * 0.72, 2.05, 0), Vector3(s * 0.72, 2.05, m * 0.62), 0.07, 0.07, T, MA)
		"iceberg_p": _gelo(o, 2.6, 0.9, 1.6, 3, leve)
		"iceberg": _gelo(o, 8.0, 7.0, 5.0, 11, leve)
		"iceberg_g": _gelo(o, 16.5, 17.0, 9.0, 27, leve)
		"coral": _coral(o, leve)
		"algas": _algas(o, leve)
		"conchas": _conchas(o)
		"ilhota": _ilha(o, 8.5, 1.5, 2.5, leve)
		"ilha_g": _ilha(o, 19.0, 2.6, 3.5, leve)
static func _roda(o: Obra, p: Vector3, r: float, leve: bool) -> void:
	var g := o.t; var n := 10 if leve else 14; o.t = g * Transform3D(Basis(Vector3.BACK, PI / 2), p)
	for k in n: var a := TAU * k / n; var b := TAU * (k + 1) / n; o.viga(Vector3(cos(a) * (r - 0.04), 0, sin(a) * (r - 0.04)), Vector3(cos(b) * (r - 0.04), 0, sin(b) * (r - 0.04)), 0.08, 0.08, T, ME)
	for k in 4: var a := PI * k / 4; var d := Vector3(cos(a), 0, sin(a)) * (r - 0.06); o.viga(-d, d, 0.045, 0.05, T, CL)
	o.cilindro(Vector3(0, -0.1, 0), 0.09, 0.09, 0.2, T, FE, 8); o.t = g
# Gelo: blocos quebrados com topo plano para andar, paredes facetadas e o pé largo debaixo d'água.
static func _ruido(s: int, f: float) -> FastNoiseLite: var z := FastNoiseLite.new(); z.seed = s; z.frequency = f; z.fractal_octaves = 3; return z
static func _gelo(o: Obra, r: float, alto: float, fundo: float, s: int, leve: bool) -> void:
	var n := 26 if leve else 44; var z := _ruido(s, 2.2 / r); var z2 := _ruido(s + 5, 6.0 / r); var plat := minf(1.5, alto * 0.45); var azul := Color(0.50, 0.78, 0.96); var bco := Color(0.97, 1.0, 1.04)
	var bor := func(a: float) -> float: return r * (1.0 + 0.16 * sin(a * 2.0 + s) + 0.07 * sin(a * 5.0 + s * 2.0) + 0.16 * z.get_noise_2d(cos(a) * r, sin(a) * r))
	var pic := [[Vector2(-r * 0.20, -r * 0.34), r * 0.62, alto], [Vector2(r * 0.34, -r * 0.30), r * 0.42, alto * 0.62], [Vector2(-r * 0.52, r * 0.02), r * 0.30, alto * 0.40], [Vector2(r * 0.08, -r * 0.60), r * 0.34, alto * 0.50]] if alto >= 2.0 else []
	var alt := func(x: float, y: float) -> float:      # os picos ficam atrás e deixam a frente livre para as peças
		var m := 0.0; var cr := 1.0 - absf(z2.get_noise_2d(x, y)) * 2.0; var to := z.get_noise_2d(x * 1.3, y * 1.3)
		for p in pic: var d: float = (Vector2(x, y) - p[0]).length() / p[1] + to * 0.38; if d < 1.0: m = maxf(m, (p[2] - plat) * pow(1.0 - maxf(d, 0.0), 1.15) * (0.74 + 0.26 * cr))
		return plat + (m if m > 0.12 else 0.0)
	var lado := []; var nb := 5 if leve else 9      # a parede de gelo, com a marca da água comida embaixo
	for a in nb + 1: var f := float(a) / nb; var y := lerpf(-fundo, plat, f); var perto := exp(-pow((y - 0.15) / 0.45, 2.0)); lado.append(range(n).map(func(i): var an: float = TAU * i / n; var k: float = (0.55 + 0.52 * sqrt(clampf((y + fundo) / fundo, 0.0, 1.0)) if y < 0.0 else 1.07 - 0.10 * y / plat) - 0.05 * perto + 0.055 * z2.get_noise_3d(cos(an) * r * 2.0, y * 1.5, sin(an) * r * 2.0) * (1.0 - f if f > 0.8 else 1.0); return Vector3(cos(an) * k * bor.call(an), y, sin(an) * k * bor.call(an))))
	o.aneis(lado, func(m: Vector3, _no): return [GE, azul.lerp(bco, clampf(0.30 + 0.45 * m.y / plat + 0.55 * z2.get_noise_2d(atan2(m.z, m.x) * r, m.y * 3.0), 0.0, 1.0)), 0.0])
	var cima := [lado[-1]]; var nc := 9 if leve else 20
	for a in range(1, nc + 1): var f := 1.0 - float(a) / nc; cima.append(range(n).map(func(i): var p: Vector3 = lado[-1][i] * maxf(f, 0.002); return Vector3(p.x, alt.call(p.x, p.z), p.z)))
	o.aneis(cima, func(m: Vector3, no: Vector3): return [3, Color(1, 1, 1), 1.0] if m.y < plat + 0.01 else [3, Color(0.96, 0.98, 1.0), 0.0] if no.y > 0.66 else [GE, azul.lerp(bco, clampf(no.y * 1.1 + 0.35 * z2.get_noise_2d(m.x * 2.0, m.z * 2.0), 0.0, 1.0)), 0.0])
# O fundo do mar: coral em galhos, em bola e em tubos, algas compridas e conchas.
static func _galho(o: Obra, a: Vector3, d: Vector3, r: float, n: int, k: int, cor: Color, lad: int) -> void:
	var b := a + d; var g := o.t; var up := d.normalized(); var x := up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.RIGHT).normalized(); o.t = g * Transform3D(Basis(x, up, x.cross(up)), a); o.cilindro(Vector3.ZERO, r, r * 0.74, d.length(), R, cor, lad, n == 0); o.t = g
	if n == 0: return
	for i in 2 + int(_acha(k) > 0.55): var an := TAU * (i / 3.0 + _acha(k * 3 + i) * 0.25) + k; var ab := 0.42 + 0.35 * _acha(k * 7 + i); var v := (up + (x * cos(an) + up.cross(x) * sin(an)) * ab).normalized(); _galho(o, b - up * r * 0.3, (v + Vector3(0, 0.15, 0)).normalized() * d.length() * (0.74 + 0.2 * _acha(k + i * 5)), r * 0.72, n - 1, k * 3 + i + 1, cor.lerp(Color(1.0, 0.86, 0.78), 0.16), lad)
static func _coral(o: Obra, leve: bool) -> void:
	var lad := 5 if leve else 8; var ni := 2 if leve else 3; var z := _ruido(4, 3.0)
	for q in [[Vector3(-0.35, 0, -0.25), 0.50, 0.10, 1, Color(0.90, 0.22, 0.20)], [Vector3(0.55, 0, -0.40), 0.40, 0.08, 5, Color(0.95, 0.50, 0.16)], [Vector3(0.10, 0, 0.62), 0.30, 0.06, 9, Color(0.80, 0.25, 0.60)]]: for j in 3: var a := TAU * j / 3.0 + float(q[3]); _galho(o, q[0], Vector3(cos(a) * 0.45, 1.0, sin(a) * 0.45).normalized() * float(q[1]), q[2], ni, int(q[3]) + j * 2, q[4], lad)
	for q in [[Vector3(0.62, 0, 0.42), 0.36, Color(0.86, 0.72, 0.30)], [Vector3(-0.72, 0, 0.45), 0.27, Color(0.40, 0.70, 0.62)]]:      # coral em bola, com sulcos
		var n := 12 if leve else 26; var g := []; for a in 8: var f := a / 7.0 * PI / 2; g.append(range(n).map(func(i): var an: float = TAU * i / n; var d := Vector3(cos(an) * cos(f), sin(f) * 0.85, sin(an) * cos(f)); return (q[0] as Vector3) + d * float(q[1]) * (1.0 + 0.10 * absf(z.get_noise_3dv(d * 1.6)) * 2.0)))
		o.aneis(g, func(m: Vector3, _n): return [R, (q[2] as Color) * (0.72 + 1.1 * absf(z.get_noise_3dv((m - (q[0] as Vector3)) * 5.0))), 0.0])
	for i in 5: var p := Vector3(-0.15 + 0.15 * cos(i * 1.9), 0, 0.1 + 0.14 * sin(i * 1.9)); var h := 0.32 + 0.4 * _acha(i + 40); o.cilindro(p, 0.055, 0.085, h, R, Color(0.62, 0.42, 0.86), lad + 2, false); o.cilindro_dentro(p + Vector3(0, h * 0.5, 0), 0.075, h * 0.5, R, Color(0.20, 0.10, 0.30), lad)
static func _algas(o: Obra, leve: bool) -> void:
	var n := 9 if leve else 20; var ny := 6 if leve else 12
	for k in n:
		var a := TAU * _acha(k); var d := sqrt(_acha(k + 31)) * 0.75; var p := Vector3(cos(a) * d, -0.03, sin(a) * d); var h := 0.9 + 1.5 * _acha(k + 62); var gi := TAU * _acha(k + 9); var fo := 0.05 + 0.05 * _acha(k + 17); var fa := Vector3(cos(gi), 0, sin(gi)); var ba := Vector3(-sin(gi), 0, cos(gi)); var g := []
		for i in 3: g.append(range(ny + 1).map(func(j): var f := float(j) / ny; return p + Vector3(0, h * f, 0) + ba * (sin(f * 6.0 + k) * 0.10 * f + 0.25 * f * f * (_acha(k + 5) - 0.3)) + fa * (i - 1) * fo * (1.0 - f * f * 0.92) * (1.0 + 0.3 * sin(f * 22.0 + k)) + ba * (0.02 if i == 1 else 0.0)))
		var c := Color(0.13, 0.42, 0.14).lerp(Color(0.42, 0.40, 0.10), _acha(k + 77)); o.pano(g, R, c, c * 0.72)
static func _conchas(o: Obra) -> void:
	for q in [[Vector3(-0.22, 0.012, -0.12), 0.20, Color(0.92, 0.40, 0.18), 0.3], [Vector3(0.28, 0.012, 0.20), 0.15, Color(0.80, 0.24, 0.34), 1.1]]:      # estrelas
		for i in 5: var a: float = TAU * i / 5 + q[3]; var d := Vector3(cos(a), 0, sin(a)); var l := Vector3(-d.z, 0, d.x) * 0.30 * float(q[1]); var c: Vector3 = q[0]; var t := c + Vector3(0, 0.05, 0); o.tri(t, c + d * float(q[1]), c - l + d * 0.1 * float(q[1]), R, q[2]); o.tri(t, c + l + d * 0.1 * float(q[1]), c + d * float(q[1]), R, (q[2] as Color) * 0.86)
	for q in [[Vector3(0.24, 0, -0.22), 0.13, Color(0.95, 0.80, 0.72), 0.5], [Vector3(-0.25, 0, 0.24), 0.10, Color(0.88, 0.70, 0.84), 2.4], [Vector3(0.02, 0, 0.05), 0.08, Color(0.97, 0.92, 0.80), 4.0]]:      # conchas em leque
		for i in 8: var a0: float = q[3] + PI * i / 8.0; var a1: float = q[3] + PI * (i + 1) / 8.0; var c: Vector3 = q[0]; var r: float = q[1]; var p0 := c + Vector3(cos(a0) * r, 0.0, sin(a0) * r); var p1 := c + Vector3(cos(a1) * r, 0.0, sin(a1) * r); var mm := (p0 + p1) / 2.0 * 0.985 + c * 0.015 + Vector3(0, r * 0.12, 0); var t := c + Vector3(0, r * 0.45, 0); o.tri(t, mm, p0, R, q[2]); o.tri(t, p1, mm, R, (q[2] as Color) * 0.82); o.tri(p0, mm, p1, R, (q[2] as Color) * 0.7)
# Ilha de areia e grama, que pousa na água. O miolo é plano e tem a malha.
static func _ilha(o: Obra, r: float, alto: float, fundo: float, leve: bool) -> void:
	var n := 36 if leve else 72; var z := _ruido(int(r * 10.0), 1.5 / r); var z2 := _ruido(int(r * 10.0) + 3, 5.0 / r)
	var bor := func(a: float) -> float: return r * (1.0 + 0.10 * sin(a * 2.0 + r) + 0.07 * sin(a * 3.0 - r) + 0.13 * z.get_noise_2d(cos(a) * r, sin(a) * r))
	var verde := func(a: float) -> float: return 0.77 + 0.05 * sin(a * 3.0 + r) + 0.035 * sin(a * 5.0 + 1.0) + 0.015 * sin(a * 9.0 + r)      # a beira da grama faz o próprio desenho
	var praia := []; for q in [[1.14, -fundo], [1.10, -fundo * 0.55], [1.05, -0.45], [1.0, -0.06], [0.95, 0.10], [0.88, 0.22], [-0.5, 0.0], [0.0, 0.0]]: praia.append(range(n).map(func(i): var a: float = TAU * i / n; var v: float = verde.call(a); var k: float = q[0] if q[0] > 0.5 else lerpf(0.88, v, 0.5) if q[0] < 0.0 else v; var y: float = q[1] if q[0] > 0.5 else 0.34 if q[0] < 0.0 else 0.48; return Vector3(cos(a) * k * bor.call(a), y + (0.05 * z2.get_noise_2d(cos(a) * r * 2.0 * k, sin(a) * r * 2.0 * k) if q[0] < 0.93 and y > 0.0 else 0.0), sin(a) * k * bor.call(a))))
	o.aneis(praia, func(m: Vector3, _no): return [4, Color(0.50, 0.54, 0.50) if m.y < -0.5 else Color(0.66, 0.62, 0.54) if m.y < 0.05 else Color(0.84, 0.81, 0.74) if m.y < 0.17 else Color(1, 1, 1), 0.0])
	var mato := [praia[-1]]; for q in [[0.03, 0.34], [0.07, 0.62], [0.12, 0.84], [0.17, 0.95], [0.22, 1.0], [0.5, 1.0], [0.8, 1.0], [0.998, 1.0]]: mato.append(range(n).map(func(i): var b: Vector3 = praia[-1][i]; var k: float = 1.0 - q[0]; return Vector3(b.x * k, lerpf(b.y, alto, q[1]) + (0.12 * alto * z2.get_noise_2d(b.x * k * 1.5, b.z * k * 1.5) * sin(q[1] * PI)), b.z * k)))
	o.aneis(mato, func(m: Vector3, _no): return [0, Color(0.95, 1.0, 0.9) * (1.0 + 0.16 * z.get_noise_2d(m.x * 2.0, m.z * 2.0)), 1.0 if m.y > alto - 0.005 else 0.0])
static func _vela(o: Obra, p: Vector3) -> void: o.cilindro(p, 0.055, 0.05, 0.02, R, OU * 0.6, 8); o.cilindro(p + Vector3(0, 0.02, 0), 0.022, 0.02, 0.13, R, Color(0.92, 0.87, 0.74), 6); o.chama(p + Vector3(-0.02, 0.15, 0), p + Vector3(0.02, 0.15, 0), p + Vector3(0, 0.23, 0)); o.chama(p + Vector3(0, 0.15, -0.02), p + Vector3(0, 0.15, 0.02), p + Vector3(0, 0.23, 0))
