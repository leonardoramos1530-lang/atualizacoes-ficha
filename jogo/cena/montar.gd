class_name Montar
# Peças de construir ("pronto:c_*"): pisos, paredes, telhados e o resto, na medida da malha (1 quadrado = 1,5 m). Também diz onde cada peça gruda nas vizinhas.
# encaixe: tipo; w e l em quadrados (0 = fica em cima de uma linha da malha); h em metros, até onde a próxima peça se apoia.

const Q := 1.5; const H := 3.0; const G := 0.3; const EP := 0.15      # quadrado, altura da parede, grossura dela, grossura do piso
const T := Obra.TABUA; const M := Obra.MURO; const L := Obra.LAJE; const R := Obra.REBOCO; const TE := Obra.TELHA; const PD := Obra.PEDRAS
const MAT := {"p": ["de pedra", Obra.MURO, Color(0.94, 0.92, 0.88)], "e": ["de enxaimel", Obra.REBOCO, Color(0.86, 0.78, 0.62)], "t": ["de tábuas", Obra.TABUA, Color(0.72, 0.54, 0.37)]}
const PISOS := {"t": ["de tábuas", Obra.TABUA, Color(1, 1, 1)], "p": ["de pedra", Obra.PEDRAS, Color(0.95, 0.95, 0.95)], "l": ["de laje", Obra.LAJE, Color(1, 1, 1)]}
const INC := 0.8                 # quanto o telhado sobe por metro
static var _it := []
static func e(id: String) -> bool: return id.begins_with("pronto:c_") or id.begins_with("pronto:b_") or Moveis.e(id)
# A ficha de uma peça feita por código, na escala certa: na mesa ela sai com as medidas exatas de m = [x, y, z, largura, altura, fundura].
static func item(id: String, nome: String, cat: String, m: Array, piso: bool, encaixe: Dictionary) -> Dictionary:
	var larg := maxf(m[3], m[5]); var tam := maxi(1, ceili(larg / Q - 0.1)); var al := tam * Q; var i := {"id": id, "nome": nome, "cat": cat, "tipo": "modelo", "cor": false, "tamanho": tam, "escala": 1.0 / minf(al * 0.9 / larg, al * 1.25 / maxf(m[4], 0.01)), "caixa": [m[0], maxf(0.0, m[1]), m[2], m[3], m[4] + minf(0.0, m[1]), m[5]], "codigo": true, "encaixe": encaixe}
	if m[1] < 0.0: i.escala = 1.0 / minf(al * 0.9 / larg, al * 1.25 / (m[4] + m[1]))
	if piso: i.piso = true
	return i
static func _n(id: String, nome: String, w: float, l: float, alto: float, tipo: String, ew: float, el: float, eh: float, piso := false, mais := {}) -> void:
	var i := item("pronto:c_" + id, nome, "construir", [-w / 2, 0.0, -l / 2, w, alto, l], piso, {"tipo": tipo, "w": ew, "l": el, "h": eh}.merged(mais)); _it.append(i)
	if id.begins_with("parede_") or id.begins_with("torre") or id.begins_with("empena"): i.barra = true      # tapa a vista
	if tipo in ["parede", "canto", "empena", "pilar", "torre", "cerca", "muro"] or id.begins_with("torre") or id.begins_with("cerca") or id.begins_with("parede") or id.begins_with("porta") or id.begins_with("janela") or id.begins_with("arco") or id.begins_with("pilar") or id.begins_with("meia") or id.begins_with("canto"): i.saia = true; if id == "torre": i.red = true
	if tipo in ["piso", "alicerce", "escada"]: i.assenta = true      # o chão do mundo abaixa embaixo dela, e o mato some
static func itens() -> Array:
	if not _it.is_empty(): return _it
	for m in PISOS: for n in [1, 2, 4]: _n("piso_%s%d" % [m, n], "Piso %s %d por %d" % [PISOS[m][0], n, n], n * Q, n * Q, EP, "piso", n, n, EP, true)
	_n("alicerce2", "Alicerce 2 por 2", Q * 2, Q * 2, Q, "alicerce", 2, 2, Q, true); _n("alicerce4", "Alicerce 4 por 4", Q * 4, Q * 4, Q, "alicerce", 4, 4, Q, true)
	for m in MAT:
		var nm: String = MAT[m][0]; _n("parede_%s2" % m, "Parede " + nm, Q * 2, G, H, "parede", 2, 0, H); _n("parede_%s1" % m, "Parede curta " + nm, Q, G, H, "parede", 1, 0, H); _n("janela_%s" % m, "Janela " + nm, Q * 2, G, H, "parede", 2, 0, H); _n("porta_%s" % m, "Entrada " + nm, Q * 2, G, H, "parede", 2, 0, H, false, {"vao": true}); _n("porta1_%s" % m, "Entrada curta " + nm, Q, G, H, "parede", 1, 0, H, false, {"vao": true}); _n("janela1_%s" % m, "Janela curta " + nm, Q, G, H, "parede", 1, 0, H); _n("arco_%s" % m, "Arco " + nm, Q * 2, G, H, "parede", 2, 0, H); _n("meia_%s" % m, "Meia parede " + nm, Q * 2, G, 1.0, "parede", 2, 0, 1.0); _n("canto_%s" % m, "Canto " + nm, G * 1.2, G * 1.2, H, "pilar", 0, 0, H)
		_n("empena_%s4" % m, "Empena larga " + nm, Q * 4, G, Q * 2 * INC, "empena", 4, 0, Q * 2 * INC); _n("empena_%s2" % m, "Empena " + nm, Q * 2, G, Q * INC, "empena", 2, 0, Q * INC)
	_n("folha", "Porta", 1.36, 0.16, 2.1, "porta", 1, 0, 2.1); _n("folha_aberta", "Porta aberta", 1.36, 1.36, 2.1, "porta", 1, 0, 2.1); _n("pilar_p", "Pilar de pedra", 0.5, 0.5, H, "pilar", 0, 0, H); _n("pilar_t", "Pilar de madeira", 0.3, 0.3, H, "pilar", 0, 0, H)
	_n("escada", "Escada de madeira", Q, Q * 2, H, "escada", 1, 2, H, true); _n("escada_p", "Escada de pedra", Q * 2, Q * 2, H, "escada", 2, 2, H, true); _n("degraus", "Degraus baixos", Q * 2, Q, Q, "escada", 2, 1, Q, true)
	_n("telhado2", "Telhado 2 por 2", Q * 2, Q * 2, Q * 2 * INC, "teto", 2, 2, Q * 2 * INC); _n("telhado1", "Telhado 2 por 1", Q * 2, Q, Q * INC, "teto", 2, 1, Q * INC); _n("telhado_canto", "Canto de telhado", Q * 2, Q * 2, Q * 2 * INC, "teto", 2, 2, Q * 2 * INC); _n("cumeeira", "Cumeeira", Q * 2, 0.5, 0.35, "cumeeira", 2, 0, 0.3)
	_n("cerca", "Cerca de madeira", Q * 2, 0.16, 1.1, "cerca", 2, 0, 1.1); _n("cerca_p", "Mureta de pedra", Q * 2, 0.4, 1.0, "cerca", 2, 0, 1.0); _n("portao_cerca", "Portão da cerca", Q * 2, 0.16, 1.1, "cerca", 2, 0, 1.1); _n("ameia", "Ameia", Q * 2, 0.45, 1.25, "ameia", 2, 0, 1.25)
	_n("torre", "Torre redonda", 4.5, 4.5, 6.0, "torre", 3, 3, 6.0, true); _n("torre_q", "Torre quadrada", 4.5, 4.5, 6.0, "torre", 3, 3, 6.0, true); _n("ponte", "Ponte de tábuas", Q * 2, Q * 4, EP, "piso", 2, 4, EP, true); _n("ponte_p", "Ponte de pedra 2 por 4", Q * 2, Q * 4, 1.5, "alicerce", 2, 4, 1.5, true)
	for i in _it: if i.id in ["pronto:c_ponte", "pronto:c_ponte_p"]: i.erase("assenta")
	return _it

static func _fim(o: Obra) -> ArrayMesh:
	if o.vazia(): return null
	var me := o.malha(); me.surface_set_material(0, Recursos.mat("obra")); return me
# As malhas ficam guardadas; no modo leve saem com menos enfeites.
static var _ms := {}
static func malha(id: String, corte := 0) -> Mesh:
	var lv := int(Dados.cfg.get("nivel", 1)) == 0; var k := "%s|%d|%s" % [id, corte, lv]; if _ms.has(k): return _ms[k]
	var n := id.trim_prefix("pronto:"); var me: ArrayMesh = Moveis.malha(n.substr(2), lv) if n.begins_with("v_") else Barco.malha(n.substr(2), corte, lv) if n.begins_with("b_") else peca(n.substr(2), lv); _ms[k] = me; return me
static func _par(o: Obra, m: String, w: float, h: float, furos: Array, leve: bool, folha := 0) -> void:
	var c: Color = MAT[m][2]; var cam: int = MAT[m][1]; var tp := c * 0.8 if m == "p" else Obra.MAD; o.t = Transform3D(Basis.IDENTITY, Vector3(0, 0, G / 2)); o.parede(-w / 2, w / 2, 0.0, h, G, furos, cam, c, c, tp, true, 1.0, 0.0, true, folha); o.t = Transform3D.IDENTITY
	o.caixa(Vector3(-w / 2, 0, -G / 2), Vector3(w / 2, h, G / 2), cam, c, "ed"); if m != "e": return
	for z in [1.0, -1.0]:      # o madeirame aparece dos dois lados
		o.t = Transform3D(Basis(Vector3.UP, 0.0 if z > 0 else PI), Vector3.ZERO).translated_local(Vector3(0, 0, G / 2)); var mad := Obra.MAD
		for x in [-w / 2 + 0.07, w / 2 - 0.07]: o.caixa(Vector3(x - 0.07, 0, -0.02), Vector3(x + 0.07, h, 0.035), T, mad, "fed")
		o.caixa(Vector3(-w / 2, h - 0.16, -0.02), Vector3(w / 2, h, 0.045), T, mad, "fbed"); o.caixa(Vector3(-w / 2, 0, -0.02), Vector3(w / 2, 0.14, 0.045), T, mad, "fced") if furos.is_empty() or furos[0][2] > 0.1 else o.caixa(Vector3(-w / 2, 0, -0.02), Vector3(furos[0][0], 0.14, 0.045), T, mad, "fced")
		if furos.is_empty() and h > 2.0 and not leve: o.viga(Vector3(-w / 2 + 0.14, 0.14, 0.01), Vector3(w / 2 - 0.14, h - 0.16, 0.01), 0.05, 0.14, T, mad, "ftedcb")
	o.t = Transform3D.IDENTITY
static func quina(o: Obra, m: String, t: Transform3D, h: float, f: float) -> void:
	var c: Color = MAT[m][2] if m == "p" else Obra.MAD * (1.0 if m == "e" else 1.3); var r := (G / 2 + (0.014 if m == "p" else 0.05)) * f; o.t = t; o.caixa(Vector3(-r, 0, -r), Vector3(r, h + 0.004, r), MAT[m][1] if m == "p" else T, c, "ftedc")
static func _chao(o: Obra, w: float, l: float, y0: float, y1: float, cam: int, cor: Color, cam2: int, cor2: Color) -> void:
	o.leque([Vector2(-w / 2, -l / 2), Vector2(w / 2, -l / 2), Vector2(w / 2, l / 2), Vector2(-w / 2, l / 2)], y1, cam, cor, 1.0, true); o.caixa(Vector3(-w / 2, y0, -l / 2), Vector3(w / 2, y1, l / 2), cam2, cor2, "ftedb")
static func peca(n: String, leve := false) -> ArrayMesh:
	var o := Obra.new(); var pe := Color(0.92, 0.90, 0.87); var mad := Color(0.62, 0.45, 0.30)
	if n.begins_with("piso_"): var t := int(n.right(1)) * Q; var x: Array = PISOS[n[5]]; _chao(o, t, t, 0.0, EP, x[1], x[2], T if n[5] == "t" else M, mad if n[5] == "t" else pe * 0.85); return _fim(o)
	var p := n.rsplit("_", true, 1); var m: String = p[1].left(1) if p.size() > 1 else ""
	if MAT.has(m):
		match p[0]:
			"parede": _par(o, m, Q * (1 if p[1].ends_with("1") else 2), H, [], leve); return _fim(o)
			"janela": _par(o, m, Q * 2, H, [[-0.5, 0.5, 0.95, 2.05, "j"]], leve); return _fim(o)
			"porta1": _par(o, m, Q, H, [[-0.62, 0.62, 0.0, 2.1, "p"]], leve); return _fim(o)
			"janela1": _par(o, m, Q, H, [[-0.45, 0.45, 0.95, 2.05, "j"]], leve); return _fim(o)
			"porta": _par(o, m, Q * 2, H, [[-0.68, 0.68, 0.0, 2.1, "p"]], leve); return _fim(o)
			"arco": _par(o, m, Q * 2, H, [[-1.05, 1.05, 0.0, 2.5, "a"]], leve); return _fim(o)
			"meia": _par(o, m, Q * 2, 1.0, [], leve); return _fim(o)
			"canto": var g := G * 0.6; o.caixa(Vector3(-g, 0, -g), Vector3(g, H, g), M if m == "p" else T, (MAT["p"][2] * 0.95) if m == "p" else Obra.MAD * 1.15, "ftedc"); return _fim(o)
			"empena":
				var w := Q * (4 if p[1].ends_with("4") else 2); var h := w / 2 * INC; var c: Color = MAT[m][2]; var cam: int = MAT[m][1]
				for s in [1.0, -1.0]: o.t = Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3.ZERO); o.tri(Vector3(-w / 2, 0, G / 2), Vector3(w / 2, 0, G / 2), Vector3(0, h, G / 2), cam, c); o.quad(Vector3(w / 2, 0, G / 2), Vector3(w / 2, 0, -G / 2), Vector3(0, h, -G / 2), Vector3(0, h, G / 2), cam, c); _enfeite_empena(o, m, w, h)
				return _fim(o)
	match n:
		"alicerce2", "alicerce4": var t := int(n.right(1)) * Q; _chao(o, t, t, 0.0, Q, L, Color(1, 1, 1), M, pe * 0.9); o.caixa(Vector3(-t / 2 - 0.05, 0, -t / 2 - 0.05), Vector3(t / 2 + 0.05, 0.3, t / 2 + 0.05), M, pe * 0.8, "ftedc")
		"folha", "folha_aberta": return null      # só a folha, que é uma peça que gira (Portas)
		"pilar_p": o.caixa(Vector3(-0.25, 0, -0.25), Vector3(0.25, 0.3, 0.25), M, pe * 0.9); o.cilindro(Vector3(0, 0.3, 0), 0.2, 0.17, H - 0.6, M, pe, 8 if leve else 12, false); o.caixa(Vector3(-0.25, H - 0.3, -0.25), Vector3(0.25, H, 0.25), M, pe * 0.95, "ftedcb")
		"pilar_t": o.caixa(Vector3(-0.11, 0, -0.11), Vector3(0.11, H, 0.11), T, mad, "ftedc"); o.caixa(Vector3(-0.15, 0, -0.15), Vector3(0.15, 0.2, 0.15), M, pe); for g in 4: var a := o.t; o.t = Transform3D(Basis(Vector3.UP, PI / 2 * g), Vector3.ZERO); o.viga(Vector3(0, H - 0.5, 0.1), Vector3(0, H - 0.08, 0.15), 0.08, 0.08, T, mad); o.t = a
		"escada": Predio._escada(o, Rect2(-Q / 2, -Q, Q, Q * 2), 0.0, H)
		"escada_p", "degraus":
			var h := H if n == "escada_p" else Q; var l := Q * (2 if n == "escada_p" else 1); var ns := roundi(h / 0.25)
			for k in ns: o.caixa(Vector3(-Q + 0.2, 0, l / 2 - (k + 1) * l / ns), Vector3(Q - 0.2, (k + 1) * h / ns, l / 2 - k * l / ns), M, pe * (0.92 + 0.05 * (k % 2)), "fct" if k == ns - 1 else "fc")
			for s in [1.0, -1.0]: o.t = Transform3D(Basis(Vector3.UP, 0.0), Vector3(s * (Q - 0.1), 0, 0)); _rampa(o, 0.2, l, h, pe * 0.88)
		"telhado2", "telhado1":
			var l := Q * (2 if n == "telhado2" else 1); var h := l * INC; var b := 0.12; o.placa([Vector3(-Q, -b * INC, l / 2 + b), Vector3(Q, -b * INC, l / 2 + b), Vector3(Q, h, -l / 2), Vector3(-Q, h, -l / 2)], Vector3(0, 0.16, 0), TE, Color(0.72, 0.20, 0.10), T, Obra.MAD)
		"telhado_canto": var h := Q * 2 * INC; var b := 0.12; var a := Vector3(-Q, -b * INC, Q + b); var c := Vector3(Q + b, -b * INC, Q + b); var d := Vector3(Q + b, -b * INC, -Q); var k := Vector3(-Q, h, -Q); var s := Vector3(0, 0.16, 0); o.placa([a, c, k], s, TE, Color(0.72, 0.20, 0.10), T, Obra.MAD); o.placa([c, d, k], s, TE, Color(0.72, 0.20, 0.10), T, Obra.MAD)
		"cumeeira": for s in [1.0, -1.0]: o.t = Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3.ZERO); o.placa([Vector3(-Q, 0.02, 0.26), Vector3(Q, 0.02, 0.26), Vector3(Q, 0.24, 0), Vector3(-Q, 0.24, 0)], Vector3(0, 0.10, 0), TE, Color(0.58, 0.16, 0.08), TE, Color(0.5, 0.14, 0.07))
		"cerca", "portao_cerca":
			for x in [-Q + 0.07, 0.0, Q - 0.07]: if n == "cerca" or x != 0.0: o.caixa(Vector3(x - 0.06, 0, -0.06), Vector3(x + 0.06, 1.1, 0.06), T, mad); o.cilindro(Vector3(x, 1.1, 0), 0.075, 0.01, 0.08, T, mad, 4, false)
			if n == "cerca": for y in [0.35, 0.8]: o.caixa(Vector3(-Q + 0.1, y, -0.03), Vector3(Q - 0.1, y + 0.13, 0.03), T, Color(0.85, 0.66, 0.44), "ftedcb")
		"cerca_p": o.caixa(Vector3(-Q, 0, -0.15), Vector3(Q, 0.86, 0.15), M, pe); o.caixa(Vector3(-Q, 0.86, -0.2), Vector3(Q, 1.0, 0.2), M, pe * 0.9, "ftedcb")
		"ameia": o.t = Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.225)); o.ameias(-Q, Q, 0.45, M, pe)
		"torre":
			var lad := 10 if leve else 14; o.cilindro(Vector3.ZERO, 2.25, 2.1, 0.5, M, pe * 0.9, lad, false); o.cilindro(Vector3(0, 0.5, 0), 2.1, 2.05, 5.2, M, pe, lad, false); o.cilindro(Vector3(0, 5.7, 0), 2.05, 2.25, 0.3, M, pe * 0.95, lad, false); o.leque(range(lad).map(func(k): return Vector2.from_angle(TAU * k / lad) * 2.25), 6.0, L, Color(1, 1, 1), 1.0, true)
			for k in 3: o.t = Transform3D(Basis(Vector3.UP, TAU * k / 3.0), Vector3.ZERO).translated_local(Vector3(0, 0, 2.12)); o.caixa(Vector3(-0.09, 2.6, -0.1), Vector3(0.09, 3.7, 0.012), R, Color(0.03, 0.03, 0.035), "f")
			o.t = Transform3D(Basis.IDENTITY, Vector3(0, 0, 2.2)); o.caixa(Vector3(-0.78, 0, -0.3), Vector3(0.78, 2.35, 0.03), M, pe * 1.05, "fedc")
		"torre_q":
			var t := 2.25; _chao(o, t * 2, t * 2, 0.5, 6.0, L, Color(1, 1, 1), M, pe); o.caixa(Vector3(-t - 0.06, 0, -t - 0.06), Vector3(t + 0.06, 0.5, t + 0.06), M, pe * 0.88, "ftedc"); o.caixa(Vector3(-t - 0.06, 5.6, -t - 0.06), Vector3(t + 0.06, 5.97, t + 0.06), M, pe * 0.94, "ftedb")
			for k in 4: o.t = Transform3D(Basis(Vector3.UP, PI / 2 * k), Vector3.ZERO).translated_local(Vector3(0, 0, t)); o._vidro(-0.3, 0.3, 3.3, 4.5, 0.012, Color(0.95, 0.72, 0.36, 1.0), false); if k == 0: o.caixa(Vector3(-0.82, 0, -0.1), Vector3(0.82, 2.4, 0.09), M, pe * 1.05, "fedc")
		"ponte":
			_chao(o, Q * 2, Q * 4, 0.0, EP, T, Color(0.92, 0.86, 0.78), T, mad); for s in [-1.0, 1.0]: for k in 5: var z := -Q * 2 + 0.1 + k * (Q * 4 - 0.2) / 4.0; o.caixa(Vector3(s * (Q - 0.08) - 0.06, -0.3, z - 0.06), Vector3(s * (Q - 0.08) + 0.06, 1.1, z + 0.06), T, mad, "ftedcb")
			for s in [-1.0, 1.0]: o.viga(Vector3(s * (Q - 0.08), 1.02, -Q * 2), Vector3(s * (Q - 0.08), 1.02, Q * 2), 0.1, 0.09, T, mad); o.viga(Vector3(s * (Q - 0.08), 0.6, -Q * 2), Vector3(s * (Q - 0.08), 0.6, Q * 2), 0.06, 0.07, T, mad); o.viga(Vector3(s * (Q - 0.4), -0.1, -Q * 2), Vector3(s * (Q - 0.4), -0.1, Q * 2), 0.2, 0.2, T, Obra.MAD)
		"ponte_p":
			_chao(o, Q * 2, Q * 4, 1.2, 1.5, PD, Color(0.95, 0.95, 0.95), M, pe * 0.9); var lg := Q * 2
			for s in [-1.0, 1.0]:
				o.caixa(Vector3(s * (Q - 0.12) - 0.12, 1.5, -lg), Vector3(s * (Q - 0.12) + 0.12, 2.2, lg), M, pe, "ftedcb"); o.caixa(Vector3(-Q, -0.6, s * (lg - 0.35) - 0.35), Vector3(Q, 1.2, s * (lg - 0.35) + 0.35), M, pe * 0.92, "fted"); var ant := Vector2(-(lg - 0.7), 0.0); var nn := 5 if leve else 9
				for k in range(1, nn + 1):
					var a := PI * k / nn; var q := Vector2(-cos(a) * (lg - 0.7), sin(a) * 1.1); var x: float = s * Q; var v := [Vector3(x, ant.y, ant.x), Vector3(x, q.y, q.x), Vector3(x, 1.2, q.x), Vector3(x, 1.2, ant.x)]
					if s < 0: o.quad(v[0], v[1], v[2], v[3], M, pe * 0.96); o.quad(Vector3(Q, ant.y, ant.x), Vector3(Q, q.y, q.x), Vector3(-Q, q.y, q.x), Vector3(-Q, ant.y, ant.x), M, pe * 0.6)
					else: o.quad(v[1], v[0], v[3], v[2], M, pe * 0.96)
					ant = q
		_: return null
	return _fim(o)
static func _enfeite_empena(o: Obra, m: String, w: float, h: float) -> void:
	if m == "p": return
	var c := Obra.MAD if m == "e" else Obra.MAD * 1.3; var z := G / 2 + 0.01; o.viga(Vector3(-w / 2 + 0.05, 0.05, z), Vector3(0, h - 0.06, z), 0.05, 0.13, T, c); o.viga(Vector3(w / 2 - 0.05, 0.05, z), Vector3(0, h - 0.06, z), 0.05, 0.13, T, c); o.caixa(Vector3(-0.06, 0.1, z - 0.02), Vector3(0.06, h - 0.1, z + 0.025), T, c, "fed"); o.caixa(Vector3(-w / 2 + 0.1, 0, z - 0.02), Vector3(w / 2 - 0.1, 0.12, z + 0.03), T, c, "fcb")
# Lado de uma escada de pedra: um triângulo grosso, alto no fundo.
static func _rampa(o: Obra, g: float, l: float, h: float, c: Color) -> void:
	var x := g / 2; var a := Vector3(x, 0, l / 2); var b := Vector3(x, 0, -l / 2); var d := Vector3(x, h, -l / 2); var w := Vector3(g, 0, 0); var s := Vector3(0, 0.25, 0)
	o.quad(a, b, d + s, a + s, M, c); o.quad(b - w, a - w, a - w + s, d - w + s, M, c); o.quad(a - w + s, a + s, d + s, d - w + s, M, c * 1.08); o.quad(a - w, a, a + s, a - w + s, M, c); o.quad(b, b - w, d - w + s, d + s, M, c)

# ---------------------------------------------------------------- O material de cada parte. A troca é feita uma vez na malha: não pesa nada a cada quadro.
const PANO := 16      # velas, lonas e toldos: só trocam de cor
const MATERIAIS := [[10, "Madeira", "ffffff"], [13, "Tijolo de pedra", "f0ebe0"], [9, "Laje", "ffffff"], [7, "Pedra irregular", "ffffff"], [8, "Rocha", "ffffff"], [5, "Basalto", "ffffff"], [12, "Reboco", "e8dcc0"], [11, "Telha", "b04a30"], [6, "Terra", "ffffff"], [4, "Areia", "ffffff"], [0, "Grama", "ffffff"], [1, "Palha", "ffffff"], [3, "Neve", "ffffff"], [14, "Gelo", "ffffff"]]
const PARTES := {10: "Madeira", 11: "Telhado", 12: "Reboco e ferragens", 13: "Pedra das paredes", 9: "Laje do piso", 7: "Calçamento", 8: "Rocha", 14: "Gelo", 0: "Grama", 1: "Palha", 2: "Folhas", 3: "Neve", 4: "Areia", 6: "Terra", 5: "Basalto", 15: "Relva azul", 16: "Pano"}
static var _pts := {}
# As partes que uma peça pronta tem, na ordem da lista acima ([] = não dá para trocar).
static func partes_de(id: String) -> Array:
	if _pts.has(id): return _pts[id]
	var r := []; var c := Prontos.cena(id) if Prontos.e(id) and not Especial.e(id) else null
	if c:
		var n := c.instantiate()
		for m in n.find_children("*", "MeshInstance3D", true, false):
			for s in (m.mesh.get_surface_count() if m.mesh is ArrayMesh else 0):
				if m.mesh.surface_get_material(s) != Recursos.mat("obra"): continue
				var visto := {}; for w in m.mesh.surface_get_arrays(s)[Mesh.ARRAY_TEX_UV2]: visto[w] = true
				for w in visto: var q := roundi(w.y); var k := PANO if q == 3 else roundi(w.x); if not q in [2, 4] and not k in r: r.append(k)
		n.free()
	r.sort_custom(func(a, b): return PARTES.keys().find(a) < PARTES.keys().find(b)); _pts[id] = r; return r
static func por_parte(p: Dictionary, k: int, mat = null, cor = null) -> void:
	var a := _parte(p.get("partes", {}), k); if mat != null: a[0] = int(mat)
	if cor != null: a[1] = str(cor)
	var d: Dictionary = p.get("partes", {}).duplicate(); d.erase(str(k)); if a[0] != k or a[1] != "": d[str(k)] = a
	p.partes = d
# [material, cor] de uma parte. O que vem de fora (arquivo, rede) pode estar torto: aí vale o original.
static func _parte(d: Dictionary, k: int) -> Array:
	var x = d.get(str(k)); if not x is Array or x.size() != 2 or not (x[0] is float or x[0] is int) or not x[1] is String: return [k, ""]
	return [clampi(int(x[0]), 0, 15) if k != PANO else PANO, x[1] if x[1] != "" and Color.html_is_valid(x[1]) else ""]
static var _trocas := {}
static func largar(sai: Dictionary) -> void: _trocas.clear(); for k: String in _ms.keys(): if sai.has(k.get_slice("|", 0)): _ms.erase(k)
static func trocada(me: Mesh, d: Dictionary, tinta := "") -> Mesh:
	if not me is ArrayMesh or d.is_empty() and tinta == "": return me
	var ch := "%d|%s|%s" % [me.get_instance_id(), d, tinta]; if _trocas.has(ch): return _trocas[ch][0]
	var novo := ArrayMesh.new(); var mudou := false; var ge := Color(tinta) if tinta != "" else Color.WHITE
	for s in me.get_surface_count():
		var ar := me.surface_get_arrays(s); var mt := me.surface_get_material(s)
		if mt == Recursos.mat("obra"):
			mudou = true; var w: PackedVector2Array = ar[Mesh.ARRAY_TEX_UV2]; var c: PackedColorArray = ar[Mesh.ARRAY_COLOR]; var tr := []
			for k in 17:
				var x := _parte(d, k); var b := Color(x[1]) if x[1] != "" else Color.WHITE
				if x[1] == "": for q in MATERIAIS: if q[0] == x[0]: b = Color(q[2])
				tr.append([x[0] != k or x[1] != "", x[0], b])
			for i in w.size():
				var q := roundi(w[i].y); if q == 2 or q == 4: continue      # janela acesa e fogo ficam como são
				var x: Array = tr[PANO if q == 3 else clampi(roundi(w[i].x), 0, 15)]; var o := c[i]
				if x[0]: var f := sqrt(clampf(maxf(o.r, maxf(o.g, o.b)), 0.0, 1.0)) if q != 3 else maxf(o.r, maxf(o.g, o.b)) * 1.35; o = Color(minf(x[2].r * f, 1.0), minf(x[2].g * f, 1.0), minf(x[2].b * f, 1.0), o.a); if q != 3: w[i].x = x[1]      # a viga escura continua mais escura que a tábua clara
				c[i] = Color(o.r * ge.r, o.g * ge.g, o.b * ge.b, o.a)
			ar[Mesh.ARRAY_TEX_UV2] = w; ar[Mesh.ARRAY_COLOR] = c
		novo.add_surface_from_arrays(me.surface_get_primitive_type(s), ar); novo.surface_set_material(s, mt)
	if _trocas.size() > 60: _trocas.clear()
	_trocas[ch] = [novo if mudou else me, me]; return _trocas[ch][0]

# ---------------------------------------------------------------- Onde gruda. Conta pura: não muda nada.
static func encaixe_de(p: Dictionary) -> Dictionary:
	if p.has("encaixe"): return p.encaixe
	var i := Prontos.info(p.get("item", "")); return i.get("encaixe", {}) if not i.is_empty() else {}
static func _fator(p: Dictionary) -> float: var i := Prontos.info(p.get("item", "")); return float(p.get("escala", 1.0)) * float(p.get("figura", 1.0)) * (float(p.get("tamanho", 1.0)) / float(i.tamanho) if i.has("tamanho") else 1.0)
const CHAOS := ["piso", "alicerce", "torre"]; const LINHAS := ["parede", "cerca", "ameia", "empena", "cumeeira", "porta"]
# As alturas em que uma peça do tipo a se junta a uma do tipo b: [sobe da base da outra, precisa estar: "dentro" | "fora" | "linha" | "junto"]
static func _jeitos(a: String, b: String, ha: float, hb: float) -> Array:
	if b == "escada": return [[hb - ha, "fora"]] if a == "piso" else []
	match a:
		"piso": return [[hb - ha, "fora"], [hb, "dentro"]] if b == "alicerce" else [[hb - ha, "fora"]] if b in ["piso", "torre"] else [[hb - ha + 0.01, "junto"]] if b in ["parede", "pilar"] else []
		"alicerce", "torre": return [[0.0, "fora"]] + ([[hb, "dentro"]] if b in CHAOS else []) if b in CHAOS else []
		"parede": return [[hb, "dentro"]] if b in CHAOS else [[0.0, "junto"], [hb, "linha"]] if b in ["parede", "pilar"] else [[0.0, "junto"]] if b == "cerca" else []
		"cerca", "ameia": return [[hb, "dentro"]] if b in CHAOS else [[hb, "linha"]] if b == "parede" else [[0.0, "junto"]] if b in ["cerca", "ameia", "pilar"] else []
		"empena": return [[hb, "linha"]] if b == "parede" else []
		"pilar": return [[hb, "dentro"]] if b in CHAOS else [[0.0, "junto"], [hb, "linha"]] if b in ["parede", "pilar"] else []
		"porta": return [[0.0, "vao"]] if b == "parede" else []
		"escada": return [[hb, "dentro"], [hb - ha, "fora"]] if b in CHAOS else []
		"teto": return [[hb, "junto"]] if b == "parede" else [[hb, "dentro"]] if b == "piso" else [[0.0, "teto"]] if b == "teto" else []
		"cumeeira": return [[hb, "alto"]] if b == "teto" else [[hb, "linha"]] if b == "empena" else []
		"movel": return [[hb, "livre"]] if b in CHAOS else []
	return []
# peca e outras: peças da mesa ({item, x, y, z, giro, escala, tamanho}); y de todas contado do mesmo lugar. ponto: onde o mouse está (com a altura do que ele toca).
# Devolve {pos, giro, ok}. ok = false: não há vizinha perto, fica no ponto.
static func grudar(peca: Dictionary, outras: Array, ponto: Vector3) -> Dictionary:
	var ea := encaixe_de(peca); var giro: float = peca.get("giro", 0.0); var melhor := {"pos": ponto, "giro": giro, "ok": false}; if ea.is_empty(): return melhor
	var fa := _fator(peca); var ha: float = ea.h * fa; var nota := 1.5 * maxf(1.0, fa); var ta: String = ea.tipo
	for o in outras:
		var eb := encaixe_de(o); if eb.is_empty() or o.get("id", "a") == peca.get("id", "b"): continue
		var fb := _fator(o); var hb: float = eb.h * fb; var js := _jeitos(ta, eb.tipo, ha, hb); if js.is_empty(): continue
		var go: float = o.get("giro", 0.0); var po := Vector3(o.x, o.y, o.z); var v := (ponto - po).rotated(Vector3.UP, -deg_to_rad(go)); var q := Q * fb; var tr := {}; var bw: float = eb.get("w", 0.0) * q / 2; var bl: float = eb.get("l", 0.0) * q / 2
		var quartos := int(roundf((giro - go) / 90.0)); var vira := posmod(quartos, 2) == 1; var aw: float = (ea.get("l", 0.0) if vira else ea.get("w", 0.0)) * Q * fa / 2; var al: float = (ea.get("w", 0.0) if vira else ea.get("l", 0.0)) * Q * fa / 2
		if absf(v.x) > bw + aw + q or absf(v.z) > bl + al + q: continue
		for j in js:
			var onde: String = j[1]; var y: float = j[0]; var g := go + quartos * 90.0; var c := Vector2(v.x, v.z); var pena := 0.0
			var mx := _linha(v.x, -bw, aw, q); var mz := _linha(v.z, -bl, al, q); var sx := absf(mx) - bw - aw; var sz := absf(mz) - bl - al; var ok := true      # sx e sz negativos: uma entra na outra
			if onde in ["fora", "teto"] and sx < -0.05 and sz < -0.05:      # em cima da vizinha: vai para o lado mais perto
				if absf(v.x) - bw - aw > absf(v.z) - bl - al: mx = (bw + aw) * (1.0 if v.x >= 0.0 else -1.0); sx = 0.0
				else: mz = (bl + al) * (1.0 if v.z >= 0.0 else -1.0); sz = 0.0
			match onde:
				"livre": g = giro; ok = absf(c.x) <= bw and absf(c.y) <= bl
				"vao":
					ok = eb.get("vao", false); c = Vector2.ZERO; tr = {}
					if not ok: tr = abrir_vao(o, v.x / fb); ok = not tr.is_empty(); if ok: c.x = tr.x * fb
					g = go + (180.0 if absf(angle_difference(deg_to_rad(giro), deg_to_rad(go))) > PI / 2 else 0.0)
				"alto": c = Vector2(mx, -bl); g = go
				"linha": c = Vector2(mx, 0.0); ok = (not vira or ta == "pilar") and absf(mx) <= bw + 0.05 and (ta == "pilar" or absf(mx) <= maxf(bw - aw, 0.0) + 0.05)
				"dentro":
					c = Vector2(mx, mz); var cabe := absf(mx) <= bw - aw + 0.05 and absf(mz) <= bl - al + 0.05; ok = cabe or absf(mx) <= bw + 0.05 and absf(mz) <= bl + 0.05 and aw <= bw + 0.01 and al <= bl + 0.01
					if ta in LINHAS and absf(absf(mx if vira else mz) - (bw if vira else bl)) > 0.05: pena = 0.22      # a parede prefere a beira do piso
				"fora": c = Vector2(mx, mz); ok = absf(maxf(sx, sz)) <= 0.05 and minf(sx, sz) < -0.05
				"junto":
					c = Vector2(mx, mz); ok = maxf(sx, sz) <= 0.05
					if ta == "parede" and eb.tipo == "parede" and not vira and absf(mz) < 0.05 and sx < -0.05: ok = false      # no lugar da outra parede
					if ta in ["piso", "teto"] and bl < 0.01 and absf(mz) < al - 0.05: pena = 0.3      # a parede corta a peça no meio
				"teto":      # ao lado, na mesma altura; para trás, sobe; para a frente, desce
					c = Vector2(mx, mz); var reto := posmod(quartos, 4) == 0; ok = absf(maxf(sx, sz)) <= 0.05 and minf(sx, sz) < -0.05
					if reto and absf(sz) <= 0.05: y = hb if mz < 0.0 else -ha
			if not ok: continue
			var n := c.distance_to(Vector2(v.x, v.z)) + 0.6 * absf(po.y + y - ponto.y) + pena
			if n < nota - 0.001: nota = n; melhor = {"pos": po + Vector3(c.x, y, c.y).rotated(Vector3.UP, deg_to_rad(go)), "giro": wrapf(g, -180.0, 180.0), "ok": true, "id": o.get("id", ""), "troca": tr}
	return melhor
# Uma porta encostada numa parede lisa abre o vão ali. x: onde, ao longo dela. Devolve {id, item: o que a parede vira, x: onde fica a porta, resto: o pedaço de parede que sobra ao lado}.
static func abrir_vao(o: Dictionary, x: float) -> Dictionary:
	var n: String = str(o.get("item", "")).trim_prefix("pronto:c_"); var q := n.rsplit("_", true, 1); if q.size() < 2 or not q[0] in ["parede", "janela", "janela1", "meia"] or q[0] == "meia": return {}
	var m := q[1].left(1); if n.ends_with("1") or q[0] == "janela1": return {"id": o.get("id", ""), "item": "pronto:c_porta1_" + m, "x": 0.0}
	if absf(x) < 0.5: return {"id": o.get("id", ""), "item": "pronto:c_porta_" + m, "x": 0.0}
	var s := signf(x) * Q * 0.5; return {"id": o.get("id", ""), "item": "pronto:c_porta1_" + m, "x": s, "resto": "pronto:c_parede_%s1" % m if q[0] == "parede" else "pronto:c_janela1_" + m}
const TIPOS_PAREDE := [["parede", "Lisa"], ["janela", "Com janela"], ["porta", "Com entrada"], ["arco", "Com arco"], ["meia", "Meia parede"]]
# Do que esta parede pode virar: [[item, nome]], sem sair do lugar.
static func trocas_de(item: String) -> Array:
	var n := item.trim_prefix("pronto:c_"); var q := n.rsplit("_", true, 1); if not item.begins_with("pronto:c_") or q.size() < 2 or not q[0].trim_suffix("1") in ["parede", "janela", "porta", "arco", "meia"]: return []
	var m := q[1].left(1); var curta := n.ends_with("1") or q[0].ends_with("1"); var l := [["pronto:c_parede_%s%d" % [m, 1 if curta else 2], "Lisa"]]
	for x in TIPOS_PAREDE.slice(1): var id := "pronto:c_%s%s_%s" % [x[0], "1" if curta else "", m]; if not Prontos.info(id).is_empty(): l.append([id, x[1]])
	return l
# O ponto da malha da vizinha mais perto de v: a ponta da peça (meia largura a) cai numa linha.
static func _linha(v: float, ini: float, a: float, q: float) -> float: return ini + a + roundf((v - ini - a) / q) * q
