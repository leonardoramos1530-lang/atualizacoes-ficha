class_name Barco
# Barcos levantados por código ("pronto:b_*"). A proa olha para +z e a linha d'água é y = 0: o que fica abaixo some na água. O casco é medido em seções, da popa (s = 0) à proa (s = 1).
# corte: 0 = inteiro; n = só os n primeiros pisos, sem mastros, para ver por dentro.

const T := Obra.TABUA; const R := Obra.REBOCO; const M := Obra.MURO
const CASCO := Color(0.56, 0.38, 0.25); const ESC := Color(0.26, 0.17, 0.11); const DECK := Color(0.96, 0.84, 0.68); const VELA := Color(0.72, 0.66, 0.54); const OU := Color(0.85, 0.62, 0.20); const FE := Color(0.13, 0.135, 0.15)
# nome, comprimento, meia largura, alturas dos pisos, calado, mastros, altura da popa (0 = não tem castelo)
const LISTA := {"jangada": ["Jangada", 4.5, 1.5, [0.3], 0.1], "bote": ["Bote a remo", 4.8, 0.85, [0.12], 0.3], "veleiro": ["Veleiro pequeno", 10.5, 1.75, [0.9], 0.6], "navio1": ["Navio de um convés", 19.5, 3.1, [0.2, 2.6], 0.9], "navio2": ["Navio de dois conveses", 27.0, 4.2, [0.3, 3.3, 6.0], 1.2], "navio3": ["Navio de três conveses", 37.5, 5.4, [0.3, 3.3, 6.3, 9.0], 1.5]}
static func e(id: String) -> bool: return id.begins_with("pronto:b_")
static func itens() -> Array:
	var l := []
	for k in LISTA:
		var x: Array = LISTA[k]; var alto := _mastro(k); var comp: float = x[1]; var larg: float = x[2] * 2.0; var i := Montar.item("pronto:b_" + k, x[0], "barco", [-larg / 2, 0.0, -comp / 2, larg, alto, comp], true, {"tipo": "barco", "w": larg / 1.5, "l": comp / 1.5, "h": x[3][-1]}); i.andares = x[3]; i.boia = true; l.append(i)
	return l
static func _mastro(k: String) -> float: return {"jangada": 3.4, "bote": 0.9, "veleiro": 8.6, "navio1": 16.0, "navio2": 22.0, "navio3": 29.0}.get(k, 2.0)

# ---- A forma do casco
class Casco:
	var c := 10.0; var b := 2.0; var bordo := 1.5; var cal := 0.6      # comprimento, meia largura, altura da amurada no meio, calado
	func meia(s: float) -> float: return b * (lerpf(0.66, 1.0, sin(s / 0.5 * PI / 2)) if s < 0.5 else pow(maxf(0.0, cos((s - 0.5) / 0.5 * PI / 2)), 0.62) * 0.985 + 0.015)
	func topo(s: float) -> float: var u := (s - 0.42) / 0.58; return bordo * (1.0 + (0.20 if u > 0 else 0.16) * u * u)
	func quilha(s: float) -> float: var u := absf(s - 0.45) / 0.55; return -cal + (cal + bordo * 0.35) * pow(u, 5.0) if s > 0.45 else -cal + cal * 0.5 * pow(u, 3.0)
	func z(s: float, y := 0.0) -> float: return (s - 0.5) * c * 0.94 + (maxf(0.0, s - 0.8) / 0.2) * clampf(y / maxf(bordo, 0.1), -0.5, 1.4) * c * 0.03      # a roda de proa se inclina para a frente
	func x_em(s: float, y: float) -> float:
		var k := quilha(s); var t := topo(s); if y <= k: return 0.0
		var u := clampf((y - k) / (t - k), 0.0, 1.0); return meia(s) * (1.0 - pow(1.0 - pow(u, 0.72), 2.3)) * (1.0 - 0.06 * u * u)
# As tábuas do casco, por fora e por dentro, até a altura ate.
static func _tabuas(o: Obra, k: Casco, ns: int, ng: int, ate: float, faixas: Array) -> void:
	for lado in [1.0, -1.0]:
		for dentro in [false, true]:
			var esp := 0.11 if dentro else 0.0; var grade := []
			for i in ns + 1:
				var s := float(i) / ns; var lin := []; var q := k.quilha(s); var t := minf(k.topo(s), ate)
				for j in ng + 1: var y := lerpf(q, t, pow(float(j) / ng, 1.25)); lin.append(Vector3(lado * maxf(0.0, k.x_em(s, y) - esp), y + (esp * 0.6 if j == 0 else 0.0), k.z(s, y) - (esp if i == ns else -esp if i == 0 else 0.0)))
				grade.append(lin)
			for i in ns:
				for j in ng:
					var a: Vector3 = grade[i][j]; var b: Vector3 = grade[i + 1][j]; var c: Vector3 = grade[i + 1][j + 1]; var d: Vector3 = grade[i][j + 1]; var cor: Color = faixas[mini(j, faixas.size() - 1)]; if dentro: cor = CASCO * 0.78
					var ua := Vector2(a.z, -j * 0.5); var ub := Vector2(b.z - a.z, 0.5)
					if (lado > 0.0) != dentro: o.quad(b, a, d, c, T, cor, 0.0, ua, ub)
					else: o.quad(a, b, c, d, T, cor, 0.0, ua, ub)
		for i in ns:      # a borda de cima
			var s := float(i) / ns; var s2 := float(i + 1) / ns; var y := minf(k.topo(s), ate); var y2 := minf(k.topo(s2), ate); var a := Vector3(lado * k.x_em(s, y), y, k.z(s, y)); var b := Vector3(lado * k.x_em(s2, y2), y2, k.z(s2, y2)); o.viga(a - Vector3(lado * 0.05, 0, 0), b - Vector3(lado * 0.05, 0, 0), 0.20, 0.12, T, ESC)
# O painel da popa e a quilha.
static func _popa(o: Obra, k: Casco, ng: int, ate: float, cor: Color) -> void:
	var t := minf(k.topo(0.0), ate); var q := k.quilha(0.0); var z := k.z(0.0)
	for j in ng: var y0 := lerpf(q, t, pow(float(j) / ng, 1.25)); var y1 := lerpf(q, t, pow(float(j + 1) / ng, 1.25)); var x0 := k.x_em(0.0, y0); var x1 := k.x_em(0.0, y1); o.quad(Vector3(x0, y0, z), Vector3(-x0, y0, z), Vector3(-x1, y1, z), Vector3(x1, y1, z), T, cor, 0.0, Vector2(0, -y1), Vector2(x0 * 2, y1 - y0)); o.quad(Vector3(-x0, y0, z + 0.11), Vector3(x0, y0, z + 0.11), Vector3(x1, y1, z + 0.11), Vector3(-x1, y1, z + 0.11), T, CASCO * 0.78)
	o.viga(Vector3(-k.x_em(0.0, t), t, z + 0.05), Vector3(k.x_em(0.0, t), t, z + 0.05), 0.2, 0.12, T, ESC)
static func _quilha(o: Obra, k: Casco, ns: int, leme: bool) -> void:
	for i in ns: var s := float(i) / ns; var s2 := float(i + 1) / ns; var y := k.quilha(s) - 0.05; var y2 := k.quilha(s2) - 0.05; o.viga(Vector3(0, y, k.z(s, y)), Vector3(0, y2, k.z(s2, y2)), 0.16, 0.22, T, ESC)
	var yq := k.quilha(1.0); var yt := k.topo(1.0); o.viga(Vector3(0, yq - 0.05, k.z(1.0, yq)), Vector3(0, yt + 0.15, k.z(1.0, yt) + 0.04), 0.18, 0.24, T, ESC)
	if leme: var z := k.z(0.0); var h := k.bordo * 0.7; o.caixa(Vector3(-0.07, -k.cal - 0.05, z - 0.55), Vector3(0.07, h * 0.5, z - 0.02), T, ESC, "ftedcb"); o.caixa(Vector3(-0.06, h * 0.5, z - 0.30), Vector3(0.06, h + 0.3, z - 0.02), T, ESC, "ftedc"); for y in [0.0, h * 0.4]: o.caixa(Vector3(-0.09, y, z - 0.5), Vector3(0.09, y + 0.07, z + 0.02), R, FE, "ftedcb")
# Um convés: o contorno do casco naquela altura, com a malha em cima e o forro embaixo.
static func _conves(o: Obra, k: Casco, y: float, ns: int, vao: Rect2, z0: float, z1: float, forro: bool, xm := 0.0) -> void:
	var e_ := []; var d := []
	for i in ns + 1: var s := float(i) / ns; var x := (k.x_em(s, y) if xm <= 0.0 else minf(k.x_em(s, minf(y, k.topo(s))), xm)) - 0.08; var z := k.z(s, y); if x > 0.05: e_.append(Vector2(-x, z)); d.append(Vector2(x, z))
	d.reverse(); var p := Obra.corta(Obra.corta(e_ + d, Vector2(0, -1), -z0), Vector2(0, 1), z1); p.reverse(); o.piso(p, y, vao, T, DECK, 1.0, true)
	if forro: o.piso(p, y - 0.16, vao, T, CASCO * 0.8, 0.0, false); if vao.size.x > 0.01: Predio._borda_vao(o, vao, y - 0.16, y)
static func _mastrear(o: Obra, z: float, y0: float, alto: float, r: float, velas: Array, gavea: bool, leve: bool) -> void:
	o.cilindro(Vector3(0, y0, z), r, r * 0.55, alto - y0, T, CASCO * 1.1, 8 if leve else 10)
	if gavea: var y := y0 + (alto - y0) * 0.72; o.cilindro(Vector3(0, y, z), 0.3, 0.62, 0.35, T, CASCO, 8, false); o.leque(range(8).map(func(k): return Vector2(0, z) + Vector2.from_angle(TAU * k / 8) * 0.6), y + 0.34, T, DECK, 0.0, true); o.cilindro(Vector3(0, y + 0.35, z), 0.62, 0.66, 0.5, T, CASCO, 8, false); o.cilindro_dentro(Vector3(0, y + 0.35, z), 0.6, 0.5, T, CASCO * 0.6, 8)
	for v in velas: var w: float = v[0]; var a: float = v[1]; var b: float = v[2]; o.viga(Vector3(-w - 0.4, b, z + r + 0.1), Vector3(w + 0.4, b, z + r + 0.1), 0.13, 0.13, T, ESC); _vela(o, w, a, b, z + r + 0.16, leve)
# Vela quadrada cheia de vento.
static func _vela(o: Obra, w: float, y0: float, y1: float, z: float, leve: bool) -> void:
	var nx := 4 if leve else 10; var ny := 3 if leve else 7; var g := []
	for i in nx + 1:
		var l := []; for j in ny + 1: var u := float(i) / nx; var v := float(j) / ny; var lg := w * lerpf(1.06, 0.94, v); l.append(Vector3(lerpf(-lg, lg, u), lerpf(y0, y1, v) + 0.22 * sin(u * PI) * (1.0 - v), z + w * 0.34 * sin(u * PI) * sin(clampf(v * 0.92 + 0.08, 0.0, 1.0) * PI)))
		g.append(l)
	o.pano(g, R, VELA, VELA * 0.86, 0.96)
static func _corda(o: Obra, a: Vector3, b: Vector3) -> void: o.viga(a, b, 0.035, 0.035, R, Color(0.30, 0.24, 0.16), "fted" if absf((b - a).normalized().y) > 0.9 else "edcb")
static func _ovens(o: Obra, k: Casco, z: float, y: float, alto: float) -> void:      # as escadas de corda dos dois lados do mastro
	for s in [-1.0, 1.0]:
		var sv := clampf(z / (k.c * 0.94) + 0.5, 0.0, 1.0); var x := k.x_em(sv, k.topo(sv)); var p := []; for d in [-0.7, 0.0, 0.7]: var a := Vector3(s * x, k.topo(sv), z - 0.5 + d); p.append(a); _corda(o, a, Vector3(s * 0.15, alto, z))
		for q in range(1, 9): var u := q * 0.105; _corda(o, (p[0] as Vector3).lerp(Vector3(s * 0.15, alto, z), u), (p[2] as Vector3).lerp(Vector3(s * 0.15, alto, z), u))
static func _timao(o: Obra, p: Vector3) -> void:
	o.caixa(p + Vector3(-0.09, 0, -0.16), p + Vector3(0.09, 0.95, 0.10), T, ESC); var g := o.t; o.t = g * Transform3D(Basis.IDENTITY, p + Vector3(0, 0.95, 0.18))
	for k in 8: var a := TAU * k / 8; var b := TAU * (k + 1) / 8; var v := Vector3(cos(a), sin(a), 0); o.viga(v * 0.36, Vector3(cos(b), sin(b), 0) * 0.36, 0.06, 0.06, T, CASCO * 1.2); o.viga(Vector3.ZERO, v * 0.52, 0.035, 0.035, T, CASCO * 1.2)
	o.t = g; o.cilindro_z(p + Vector3(0, 0.95, 0.10), 0.07, 0.14, R, OU, 8)
# Abertura com grade de madeira, ao lado de onde fica a escada.
static func _grade(o: Obra, v: Rect2, y: float) -> void:
	var a := v.position; var b := v.end; for q in [[a.x - 0.1, a.y - 0.1, b.x + 0.1, a.y], [a.x - 0.1, b.y, b.x + 0.1, b.y + 0.1], [a.x - 0.1, a.y, a.x, b.y], [b.x, a.y, b.x + 0.1, b.y]]: o.caixa(Vector3(q[0], y, q[1]), Vector3(q[2], y + 0.16, q[3]), T, ESC)

static func malha(n: String, corte := 0, leve := false) -> ArrayMesh:
	var o := Obra.new()
	match n:
		"jangada": _jangada(o, leve)
		"bote": _bote(o, leve)
		"veleiro": _veleiro(o, leve)
		"navio1", "navio2", "navio3": _navio(o, n, corte, leve)
		_: return null
	return Montar._fim(o)
static func _jangada(o: Obra, leve: bool) -> void:
	for k in 7: var x := -1.29 + k * 0.43; var c := 2.15 + 0.1 * sin(k * 2.3); var g := o.t; o.t = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(x, 0.06, -c)); o.cilindro(Vector3.ZERO, 0.22, 0.20, c * 2.0, T, CASCO * (0.9 + 0.06 * (k % 3)), 7 if leve else 9, true); o.leque(range(8).map(func(q): return Vector2.from_angle(TAU * q / 8) * 0.21), 0.0, T, DECK * 0.9, 0.0, false); o.t = g
	o.leque([Vector2(-1.42, -1.9), Vector2(1.42, -1.9), Vector2(1.42, 1.9), Vector2(-1.42, 1.9)], 0.30, T, DECK, 1.0, true); o.caixa(Vector3(-1.42, 0.24, -1.9), Vector3(1.42, 0.30, 1.9), T, CASCO, "fted")
	for z in [-1.7, 0.0, 1.7]: o.viga(Vector3(-1.5, 0.33, z), Vector3(1.5, 0.33, z), 0.13, 0.08, T, ESC)
	o.cilindro(Vector3(0, 0.3, 0.3), 0.08, 0.05, 3.1, T, CASCO, 8); _vela(o, 0.95, 1.0, 2.9, 0.42, leve); o.viga(Vector3(-1.1, 2.95, 0.4), Vector3(1.1, 2.95, 0.4), 0.07, 0.07, T, ESC); o.viga(Vector3(0.2, 0.9, -1.6), Vector3(0.5, 0.0, -2.6), 0.06, 0.06, T, CASCO); _corda(o, Vector3(0, 3.3, 0.3), Vector3(1.3, 0.3, -1.6)); _corda(o, Vector3(0, 3.3, 0.3), Vector3(-1.3, 0.3, -1.6))
	if not leve: o.t = Transform3D(Basis(Vector3.UP, 0.3), Vector3(-0.85, 0.3, -1.1)); Modelos._caixote(o, Vector3.ZERO, 0.5, 0.0); o.t = Transform3D(Basis.from_scale(Vector3.ONE * 0.6), Vector3(0.9, 0.3, -1.3)); Modelos._barril(o, Vector3.ZERO); o.t = Transform3D.IDENTITY
static func _bote(o: Obra, leve: bool) -> void:
	var k := Casco.new(); k.c = 4.8; k.b = 0.85; k.bordo = 0.62; k.cal = 0.28; var ns := 8 if leve else 14; _tabuas(o, k, ns, 4 if leve else 6, 99.0, [ESC, CASCO, CASCO * 1.08]); _popa(o, k, 4 if leve else 6, 99.0, CASCO); _quilha(o, k, ns, false); _conves(o, k, 0.12, ns, Rect2(), -9.0, 9.0, false)
	for z in [-1.35, -0.1, 1.1]: var s: float = z / (k.c * 0.94) + 0.5; var x := k.x_em(s, 0.42) - 0.06; o.caixa(Vector3(-x, 0.38, z - 0.14), Vector3(x, 0.44, z + 0.14), T, DECK, "ftcb")
	for s in [-1.0, 1.0]: o.viga(Vector3(s * 0.45, 0.66, -0.75), Vector3(s * 1.7, 0.5, -0.3), 0.05, 0.05, T, CASCO * 1.3); o.viga(Vector3(s * 1.7, 0.5, -0.3), Vector3(s * 2.25, 0.43, -0.1), 0.03, 0.17, T, CASCO * 1.3); o.caixa(Vector3(s * 0.86 - 0.05, 0.6, -0.68), Vector3(s * 0.86 + 0.05, 0.74, -0.58), R, FE)
static func _veleiro(o: Obra, leve: bool) -> void:
	var k := Casco.new(); k.c = 10.5; k.b = 1.75; k.bordo = 1.35; k.cal = 0.6; var ns := 9 if leve else 16; _tabuas(o, k, ns, 4 if leve else 7, 99.0, [ESC, ESC, CASCO, CASCO * 1.08, Color(0.62, 0.52, 0.36)]); _popa(o, k, 4 if leve else 7, 99.0, CASCO); _quilha(o, k, ns, true); _conves(o, k, 0.9, ns, Rect2(), -9.0, 9.0, false)
	o.cilindro(Vector3(0, 0.9, 1.1), 0.14, 0.07, 7.7, T, CASCO * 1.1, 8); o.viga(Vector3(0, 2.3, 0.95), Vector3(0, 2.1, -3.9), 0.13, 0.13, T, ESC)      # retranca
	var n := 4 if leve else 9; var a := Vector3(0, 2.4, 0.9); var b := Vector3(0, 2.25, -3.8); var d := Vector3(0, 8.2, 1.05)
	for f in [[a, b, d, 0.55], [Vector3(0, 1.5, 4.9), Vector3(0, 2.0, 1.5), Vector3(0, 7.2, 1.25), 0.4]]:      # vela grande e vela de proa, infladas para um lado
		var g := []
		for i in n + 1:
			var u := float(i) / n; var l := []; for j in n + 1: var v := float(j) / n; var p := (f[0] as Vector3).lerp(f[1], u).lerp(f[2], v); p.x += float(f[3]) * sin(u * PI) * sin(v * PI * 0.9 + 0.12) * (1.0 - v * 0.4); l.append(p)
			g.append(l)
		o.pano(g, R, VELA, VELA * 0.86, 0.97)
	for s in [-1.0, 1.0]: _corda(o, Vector3(0, 8.4, 1.1), Vector3(s * 1.62, 1.35, 0.6)); o.viga(Vector3(s * 0.0, 1.35, -4.6), Vector3(s * 0.02, 1.35, -3.4), 0.07, 0.07, T, ESC)
	_corda(o, Vector3(0, 8.4, 1.1), Vector3(0, k.topo(1.0) + 0.1, k.z(1.0, 1.3))); o.viga(Vector3(0, 1.5, 4.0), Vector3(0, 1.95, 6.0), 0.13, 0.13, T, CASCO); o.caixa(Vector3(-0.55, 0.9, 2.2), Vector3(0.55, 1.15, 3.2), T, CASCO * 1.1); o.caixa(Vector3(-0.62, 1.15, 2.13), Vector3(0.62, 1.21, 3.27), T, ESC, "ftedcb")
	for z in [-2.6, -1.3]: for s in [-1.0, 1.0]: var x := k.x_em(z / (k.c * 0.94) + 0.5, 1.2) - 0.1; o.caixa(Vector3(minf(s * x, s * (x - 0.42)), 0.9, z - 0.6), Vector3(maxf(s * x, s * (x - 0.42)), 1.25, z + 0.6), T, DECK, "ftedc")
static func _navio(o: Obra, n: String, corte: int, leve: bool) -> void:
	var f: Array = LISTA[n]; var ys: Array = f[3]; var k := Casco.new(); k.c = f[1]; k.b = f[2]; k.cal = f[4]; var tem_popa := n != "navio1"; var np := ys.size() - (1 if tem_popa else 0); var conv: float = ys[np - 1]; k.bordo = conv + 1.0; var c := k.c; var vis := ys.size() if corte <= 0 else mini(corte, ys.size()); var ate := 99.0 if vis >= np else float(ys[vis]) - 0.05; var inteiro := corte <= 0
	var ns := 10 if leve else 20; var ng := 5 if leve else 10; var fx := [ESC, ESC, ESC * 1.1, CASCO, CASCO, CASCO * 1.06, Color(0.50, 0.14, 0.10), CASCO, CASCO * 1.06, Color(0.72, 0.58, 0.34)]; if leve: fx = [ESC, CASCO, CASCO, Color(0.50, 0.14, 0.10), Color(0.72, 0.58, 0.34)]
	_tabuas(o, k, ns, ng, ate, fx); _popa(o, k, ng, ate, CASCO); _quilha(o, k, ns, true); var z0 := -c * 0.24; var esc := 1.4 if n == "navio1" else 1.5; var corre := 2.4 if n == "navio1" else 3.0      # z0: onde começa o castelo de popa
	for i in mini(vis, np):      # porão e conveses, com a escotilha da escada
		var vao := Rect2(); if i > 0: vao = Rect2(0.35 if i % 2 == 1 else -0.35 - esc, -corre * 0.5 + c * 0.03, esc, corre)
		_conves(o, k, ys[i], ns, vao, -99.0, 99.0, i > 0)
		if i + 1 < np: var v2 := Rect2(0.35 if i % 2 == 0 else -0.35 - esc, -corre * 0.5 + c * 0.03, esc, corre); Predio._escada(o, v2, ys[i], ys[i + 1])
		if i > 0: Predio._corrimao(o, vao, ys[i], i % 2 == 0)
		if i + 1 < vis or not inteiro: _carga(o, k, n, i, ys[i], leve)
	var zv := k.z(0.0)
	if tem_popa:
		var yp: float = ys[np]; var alta := vis > np; var ob := (yp + 1.0) if alta else (yp - 0.05 if vis == np and not inteiro else yp + 1.0)
		if vis >= np:      # os lados do castelo seguem o casco e fecham um pouco para cima
			var s0 := z0 / (c * 0.94) + 0.5; var nc := 4 if leve else 7
			for lado in [1.0, -1.0]:
				for i in nc:
					var s1 := s0 * i / nc; var s2 := s0 * (i + 1) / nc; var ta := k.topo(s1); var tb := k.topo(s2); var a := Vector3(lado * k.x_em(s1, ta), ta, k.z(s1)); var b := Vector3(lado * k.x_em(s2, tb), tb, k.z(s2)); var a2 := Vector3(a.x * 0.95, ob, a.z); var b2 := Vector3(b.x * 0.95, ob, b.z); var d := Vector3(lado * 0.1, 0, 0)
					if lado > 0: o.quad(b, a, a2, b2, T, Color(0.60, 0.44, 0.28)); o.quad(a - d, b - d, b2 - d, a2 - d, T, CASCO * 0.8)
					else: o.quad(a, b, b2, a2, T, Color(0.60, 0.44, 0.28)); o.quad(b - d, a - d, a2 - d, b2 - d, T, CASCO * 0.8)
					o.viga(a2 - d * 0.5, b2 - d * 0.5, 0.2, 0.12, T, OU if alta else ESC)
					if i % 2 == 1 and ob > yp - 0.1: o._janela_casco(a.lerp(b, 0.5).lerp(a2.lerp(b2, 0.5), 0.45) + d * 0.12, (b - a).normalized() * (1.0 if lado < 0 else -1.0), 0.34, 0.5)
			var t := k.topo(0.0); var xa := k.x_em(0.0, t); o.quad(Vector3(xa, t, zv), Vector3(-xa, t, zv), Vector3(-xa * 0.95, ob, zv), Vector3(xa * 0.95, ob, zv), T, Color(0.60, 0.44, 0.28)); o.quad(Vector3(-xa, t, zv + 0.11), Vector3(xa, t, zv + 0.11), Vector3(xa * 0.95, ob, zv + 0.11), Vector3(-xa * 0.95, ob, zv + 0.11), T, CASCO * 0.8); o.viga(Vector3(-xa * 0.97, ob, zv + 0.05), Vector3(xa * 0.97, ob, zv + 0.05), 0.24, 0.16, T, OU)
			var xj := 3 if n == "navio2" else 5      # a galeria de vidro da popa
			for i in xj: var x := (i - (xj - 1) / 2.0) * xa * 1.7 / xj; o._janela_casco(Vector3(x, conv + 1.75, zv - 0.02), Vector3(-1, 0, 0), 0.36, 0.65); if n == "navio3": o._janela_casco(Vector3(x, conv - 1.3, zv - 0.02), Vector3(-1, 0, 0), 0.36, 0.6)
			var xf := k.x_em(s0, conv) - 0.1; var gi := o.t; o.t = gi * Transform3D(Basis.IDENTITY, Vector3(0, 0, z0))      # a parede da cabine, com porta
			o.parede(-xf, xf, conv, yp - 0.05 if alta else ob, 0.14, [[-xf * 0.72, -xf * 0.72 + 0.7, conv + 0.95, conv + 1.75, "j"], [-0.62, 0.62, conv + 0.02, conv + 2.15, "p"], [xf * 0.72 - 0.7, xf * 0.72, conv + 0.95, conv + 1.75, "j"]], T, Color(0.66, 0.48, 0.30), CASCO * 0.9, ESC, not leve, 1.0, 0.0, true, 1 if alta else 2); o.t = gi
			if not inteiro and not alta: Moveis._oficio(_em(o, Vector3(-xa * 0.45, conv, zv + 1.5), 0.0), "cama", leve, 8); Moveis._oficio(_em(o, Vector3(xa * 0.5, conv, zv + 0.9), 0.0), "bau", leve, 8); _mesinha(_em(o, Vector3(0.2, conv, (zv + z0) * 0.5), 0.0)); o.t = Transform3D.IDENTITY
		if alta:
			var gp := []; for i in ns + 1: var s := (z0 / (c * 0.94) + 0.5) * i / ns; gp.append(Vector2(-k.x_em(s, k.topo(s)) * 0.955 + 0.1, k.z(s)))
			var gd := gp.map(func(v): return Vector2(-v.x, v.y)); gd.reverse(); var pl: Array = gp + gd; pl.reverse(); o.leque(pl, yp, T, DECK, 1.0, true); pl.reverse(); pl.reverse(); o.leque(pl, yp - 0.16, T, CASCO * 0.8, 0.0, false)
			var xl: float = (gp[-1] as Vector2).x; o.caixa(Vector3(xl, yp - 0.18, z0 - 0.02), Vector3(-xl, yp + 0.02, z0 + 0.16), T, OU * 0.8, "ftcb"); var nb := maxi(4, int(-xl * 2 / 0.7))      # balaustrada na beira, aberta nas escadas
			for i in nb + 1: var x := lerpf(xl + 0.1, -xl - 0.1, float(i) / nb); if absf(x) < -xl - 1.5: o.caixa(Vector3(x - 0.05, yp, z0 - 0.02), Vector3(x + 0.05, yp + 0.9, z0 + 0.08), T, CASCO * 1.1, "fted")
			o.caixa(Vector3(xl + 1.5, yp + 0.88, z0 - 0.06), Vector3(-xl - 1.5, yp + 0.98, z0 + 0.12), T, ESC, "ftedcb"); _timao(o, Vector3(0, yp, z0 - 1.6)); var de := yp - conv
			for s in [-1.0, 1.0]: Predio._escada(o, Rect2(-xl * s - (1.3 if s > 0 else 0.0) - s * 0.12, z0 + 0.14, 1.3, de), conv, yp)
			var xa := k.x_em(0.0, k.topo(0.0))
			for s in [-1.0, 1.0]: o.viga(Vector3(s * xa * 0.7, ob, zv + 0.05), Vector3(s * xa * 0.7, ob + 0.5, zv - 0.15), 0.07, 0.07, R, FE); o.cilindro(Vector3(s * xa * 0.7, ob + 0.45, zv - 0.15), 0.14, 0.17, 0.34, R, Color(1.0, 0.72, 0.3), 6); o.cilindro(Vector3(s * xa * 0.7, ob + 0.79, zv - 0.15), 0.2, 0.02, 0.2, R, FE, 6, false)
	elif vis >= np: _timao(o, Vector3(0, conv, -c * 0.34))
	if vis >= np:      # o que fica no convés aberto
		if not leve:
			var ct := Rect2(-0.9, c * 0.20, 1.8, 1.5); _grade(o, ct, conv); for i in 5: var x := ct.position.x + 0.18 + i * 0.36; o.caixa(Vector3(x - 0.04, conv + 0.05, ct.position.y), Vector3(x + 0.04, conv + 0.14, ct.end.y), T, CASCO, "edc")
			for i in 4: var z := ct.position.y + 0.2 + i * 0.37; o.caixa(Vector3(ct.position.x, conv + 0.05, z - 0.04), Vector3(ct.end.x, conv + 0.14, z + 0.04), T, CASCO, "ftc")
			o.leque([ct.position, Vector2(ct.end.x, ct.position.y), ct.end, Vector2(ct.position.x, ct.end.y)], conv + 0.02, R, Color(0.02, 0.02, 0.02), 3.0, true); var sb := 0.62; var xb := k.x_em(sb, conv) - 0.55; for s in [-1.0, 1.0]: Modelos._barril(o, Vector3(s * xb, conv, k.z(sb))); Modelos._barril(o, Vector3(s * xb, conv, k.z(sb) + 0.85)); o.cilindro_z(Vector3(s * (xb - 0.2), conv + 0.25, k.z(sb) - 1.1), 0.24, 0.12, R, Color(0.50, 0.40, 0.26), 10)
	if not inteiro: return
	var yb := k.topo(1.0); var zb := k.z(1.0, yb); o.viga(Vector3(0, yb - 0.5, zb - c * 0.06), Vector3(0, yb + c * 0.055, zb + c * 0.10), 0.26, 0.26, T, CASCO * 1.1)      # gurupés
	var al := _mastro(n); var ms := [[c * 0.10, al, k.b * 1.25]] if n == "navio1" else [[c * 0.27, al * 0.84, k.b * 1.05], [-c * 0.03, al, k.b * 1.25]] if n == "navio2" else [[c * 0.30, al * 0.86, k.b * 1.0], [c * 0.06, al, k.b * 1.2], [-c * 0.17, al * 0.8, k.b * 0.9]]
	if n == "navio1": ms.append([-c * 0.22, al * 0.72, k.b * 0.85])
	for m in ms:
		var z: float = m[0]; var a: float = m[1]; var w: float = m[2]; var h := a - conv; _mastrear(o, z, conv - 0.05, a, 0.17 + c * 0.006, [[w, conv + h * 0.20, conv + h * 0.52], [w * 0.74, conv + h * 0.56, conv + h * 0.86]], m == ms[0] or n != "navio1", leve)
		if not leve: _ovens(o, k, z, conv, conv + h * 0.72)
		o.quad(Vector3(0.0, a - 0.75, z - 0.05), Vector3(0.0, a - 0.55, z - 1.5), Vector3(0.0, a - 0.35, z - 1.5), Vector3(0.0, a - 0.05, z - 0.05), R, Color(0.50, 0.08, 0.06), 3.0); o.quad(Vector3(0.0, a - 0.55, z - 1.5), Vector3(0.0, a - 0.75, z - 0.05), Vector3(0.0, a - 0.05, z - 0.05), Vector3(0.0, a - 0.35, z - 1.5), R, Color(0.50, 0.08, 0.06), 3.0)
	_corda(o, Vector3(0, yb + c * 0.055, zb + c * 0.10), Vector3(0, (ms[0][1] as float) * 0.97, ms[0][0])); for i in ms.size() - 1: _corda(o, Vector3(0, (ms[i][1] as float) * 0.8, ms[i][0]), Vector3(0, (ms[i + 1][1] as float) * 0.95, ms[i + 1][0]))
	var fp := Vector3(0, yb + c * 0.052, zb + c * 0.095); var fm := Vector3(0, (ms[0][1] as float) * 0.72, (ms[0][0] as float) + 0.3); var fb := Vector3(0, yb + 1.2, (ms[0][0] as float) + c * 0.07); var g := []; var n2 := 4 if leve else 8      # bujarrona
	for i in n2 + 1:
		var uu := float(i) / n2; var l := []; for j in n2 + 1: var vv := float(j) / n2; l.append(fp.lerp(fb, uu).lerp(fm, vv) + Vector3(0.9 * sin(uu * PI) * sin(vv * PI * 0.85 + 0.25) * (1.0 - vv * 0.7), 0, 0))
		g.append(l)
	o.pano(g, R, VELA, VELA * 0.86, 0.97)
static func _em(o: Obra, p: Vector3, g: float) -> Obra: o.t = Transform3D(Basis(Vector3.UP, g), p); return o
static func _mesinha(o: Obra) -> void: o.caixa(Vector3(-0.6, 0.72, -0.4), Vector3(0.6, 0.79, 0.4), T, DECK * 0.85, "ftedcb"); for s in [[-1, -1], [1, -1], [-1, 1], [1, 1]]: o.caixa(Vector3(s[0] * 0.5 - 0.04, 0, s[1] * 0.3 - 0.04), Vector3(s[0] * 0.5 + 0.04, 0.72, s[1] * 0.3 + 0.04), T, CASCO, "fted")
# O que há em cada piso de dentro: carga no porão, beliches e canhoneiras acima.
static func _carga(o: Obra, k: Casco, n: String, i: int, y: float, leve: bool) -> void:
	if i == 0:
		var r := Plantas._rng([n, "carga"]); var nq := 6 if n == "navio1" else 12 if n == "navio2" else 18
		for q in nq:
			var s := lerpf(0.16, 0.84, (q / 2 + 0.5) / (nq / 2.0)); var x := k.x_em(s, y) - 0.75; var m := 1.0 if q % 2 == 0 else -1.0; if x < 0.5 or absf(k.z(s)) < 2.2 and x < 2.0: continue
			if r.randf() < 0.55: Modelos._barril(o, Vector3(m * x, y, k.z(s))); Modelos._barril(o, Vector3(m * (x - 0.1), y, k.z(s) + 0.8))
			else: Modelos._caixote(o, Vector3(m * x, y, k.z(s)), r.randf_range(0.7, 0.95), r.randf_range(-0.2, 0.2))
		Moveis._oficio(_em(o, Vector3(0, y, k.z(0.12)), 0.0), "bau", leve, 8); o.t = Transform3D.IDENTITY; return
	if i == LISTA[n][3].size() - (1 if n == "navio1" else 2): return      # convés aberto
	for q in (4 if leve else 8):      # beliches
		var s := lerpf(0.2, 0.8, (q / 2 + 0.5) / 4.0); var x := k.x_em(s, y) - 0.7; var m := 1.0 if q % 2 == 0 else -1.0; if absf(k.z(s)) < 3.2: continue
		Moveis._oficio(_em(o, Vector3(m * x, y, k.z(s)), 0.0), "cama", leve, 8)
	o.t = Transform3D.IDENTITY
