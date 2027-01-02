class_name Portas
# As portas que abrem e fecham. Cada vão: {k: nome, tr: onde fica (x ao longo da parede, z para fora), a, b, p0, p1, gr: grossura, dupla, aberta: como nasce, fora: abre para fora, cerca: portão de cerca}.
# Estado: 0 fechada, 1 aberta, 2 trancada. Peça guarda em PECA.portas; casa do mundo, em mundo.portas[chave da casa].
const Q := 1.5
static func _v(k: String, tr: Transform3D, a: float, b: float, p0: float, p1: float, gr: float, dupla := false, aberta := false, mais := {}) -> Dictionary: return {"k": k, "tr": tr, "a": a, "b": b, "p0": p0, "p1": p1, "gr": gr, "dupla": dupla, "aberta": aberta}.merged(mais)
# Os vãos de uma casa com esta planta. corte 0 = inteira: só as de fora.
static func de_casa(p: Dictionary, corte: int) -> Array:
	var l := []; var vis: int = p.an if corte <= 0 else mini(corte, p.an)
	for k in vis:
		var ad: Dictionary = p.andares[k]; var i := 0
		for ld in Predio.lados(p, k):
			for j in ad.furos[i].size(): var f: Array = ad.furos[i][j]; if f[4] in ["p", "g"]: l.append(_v("%d_%d_%d" % [k, i, j], ld[0], f[0], f[1], f[2], f[3], Predio.GR, f[4] == "g", corte > 0))
			i += 1
		if corte <= 0: continue
		for j in ad.paredes.size():
			var q: Array = ad.paredes[j]; var d := Predio.vao_de(q); l.append(_v("d%d_%d" % [k, j], d[0], d[1] - 0.6, d[1] + 0.6, p.ys[k] + 0.012, minf(p.ys[k] + 2.2, p.ys[k + 1] - 0.5), 0.2, false, true))
	return l
# Os vãos de uma peça pronta (n sem o "pronto:").
static func da_peca(n: String, corte := 0) -> Array:
	var z := func(v: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(0, 0, v))
	match n:
		"c_folha": return [_v("0", z.call(0.15), -0.68, 0.68, 0.0, 2.1, 0.3)]
		"c_folha_aberta": return [_v("0", z.call(0.68), -0.62, 0.68, 0.0, 2.1, 0.02, false, true)]
		"c_portao_cerca": return [_v("0", z.call(0.0), -Q + 0.12, Q - 0.12, 0.3, 0.95, 0.0, false, true, {"cerca": true})]
		"c_torre": return [_v("0", z.call(2.27), -0.6, 0.6, 0.02, 2.1, 0.0, false, false, {"fora": true})]
		"c_torre_q": return [_v("0", z.call(2.38), -0.62, 0.62, 0.02, 2.15, 0.0, false, false, {"fora": true})]
		"o_portao": return [_v("0", z.call(0.6), -2.0, 2.0, 0.02, 3.98, 0.3, true, true)]
		"o_parede_porta": return [_v("0", z.call(0.25), -0.68, 0.68, 0.0, 2.25, 0.5)]
		"o_tabique_porta": return [_v("0", z.call(0.15), -0.68, 0.68, 0.0, 2.25, 0.3)]
		"porta": return [_v("0", z.call(0.1), -0.62, 0.62, 0.02, 1.52, 0.2)]
	var casa := n.trim_prefix("p_") if n.begins_with("p_") else n.trim_prefix("o_") if n in ["o_casa", "o_casa_aberta", "o_sobrado", "o_taverna", "o_templo"] else ""; if casa == "": return []
	var h := Predio.ficha(casa); if h.is_empty(): return []
	if corte > 0: h.corte = corte
	return de_casa(Predio.planta_de(h), int(h.get("corte", 0)))
# As folhas de um vão neste jeito: [onde está a dobradiça, de, até]. t vai de 0 (fechada) a 1 (aberta).
static func folhas(x: Dictionary, t: float) -> Array:
	var l := []; var n := 2 if x.dupla else 1; var lg: float = (x.b - x.a) / n; var ab := (1.9 if x.get("fora", false) else 1.1 if x.get("cerca", false) else 1.5) * t * (-1.0 if x.get("fora", false) else 1.0)
	for k in n: var esq := k == 0; l.append([Transform3D(Basis(Vector3.UP, ab if esq else -ab), Vector3(x.a if esq else x.b, 0, lerpf(-x.gr * 0.5, -x.gr, t) + (0.04 if x.get("fora", false) else 0.0))), 0.0 if esq else -lg, lg if esq else 0.0])
	return l
static var _m := {}
static func malha(x: Dictionary, l0: float, l1: float) -> ArrayMesh:
	var k := "%.2f|%.2f|%.2f|%.2f|%s" % [l0, l1, x.p0, x.p1, x.get("cerca", false)]; if _m.has(k): return _m[k]
	if _m.size() > 80: _m = {}
	var o := Obra.new()
	if x.get("cerca", false):
		for y in [0.35, 0.8]: o.caixa(Vector3(l0, y, -0.03), Vector3(l1 - 0.08, y + 0.13, 0.03), Obra.TABUA, Color(0.85, 0.66, 0.44), "ftedcb")
		o.viga(Vector3(l0 + 0.08, 0.4, 0.04), Vector3(l1 - 0.2, 0.88, 0.04), 0.03, 0.1, Obra.TABUA, Obra.MAD * 1.3)
		for u in [l0 + 0.03, l1 - 0.13]: o.caixa(Vector3(u, 0.28, -0.035), Vector3(u + 0.08, 0.98, 0.035), Obra.TABUA, Color(0.85, 0.66, 0.44), "ftedcb")
	else: o.tabuas(l0, l1, x.p0, x.p1, l0 > -0.001)
	_m[k] = Montar._fim(o); return _m[k]
static func no(x: Dictionary, t: float) -> Node3D:
	var n := Node3D.new(); n.name = "porta_" + x.k; n.transform = x.tr; n.set_meta("porta", x); n.set_meta("t", t); var i := 0
	for f in folhas(x, t): var m := MeshInstance3D.new(); m.name = "f%d" % i; m.mesh = malha(x, f[1], f[2]); m.transform = f[0]; n.add_child(m); i += 1
	if x.get("fora", false):      # a torre é maciça: atrás da porta, o escuro
		var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(x.b - x.a, x.p1 - x.p0); var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.02, 0.018, 0.016); mt.roughness = 1.0; qm.material = mt; q.mesh = qm; q.name = "escuro"; q.position = Vector3((x.a + x.b) / 2, (x.p0 + x.p1) / 2, -0.032); n.add_child(q)
	return n
static func _passo(t: float, n: Node3D) -> void:
	n.set_meta("t", t); var i := 0; for f in folhas(n.get_meta("porta"), t): var m := n.get_node_or_null("f%d" % i) as Node3D; i += 1; if m: m.transform = f[0]
# Gira até o estado. ja: sem animação.
static func girar(n: Node3D, aberta: bool, ja := false) -> void:
	var de: float = n.get_meta("t", 0.0); var ate := 1.0 if aberta else 0.0; if n.get_meta("vai", de) == ate: return
	n.set_meta("vai", ate); if ja or not n.is_inside_tree() or Dados.cfg.parado: _passo(ate, n); return
	if n.has_meta("tw"): var v = n.get_meta("tw"); if v is Tween and v.is_valid(): v.kill()
	var tw := n.create_tween(); n.set_meta("tw", tw); tw.tween_method(_passo.bind(n), de, ate, 0.55 if aberta else 0.45).set_trans(Tween.TRANS_CUBIC if aberta else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if aberta else Tween.EASE_IN)
# A que distância o raio bate na folha (INF = não bate). tr leva do vão ao mundo.
static func toca(tr: Transform3D, x: Dictionary, t: float, de: Vector3, dir: Vector3) -> float:
	var m := INF
	for f in folhas(x, t):
		var iv := (tr * (f[0] as Transform3D)).affine_inverse(); var o := iv * de; var v := iv.basis * dir; if absf(v.z) < 1e-5: continue
		var k := -o.z / v.z; var p := o + v * k; if k > 0.0 and p.x > f[1] - 0.05 and p.x < f[2] + 0.05 and p.y > x.p0 - 0.03 and p.y < x.p1 + 0.05: m = minf(m, k)
	return m
static func aberta(x: Dictionary, e: Dictionary) -> bool: return int(e[x.k]) == 1 if e.has(x.k) else x.aberta
static func trancada(x: Dictionary, e: Dictionary) -> bool: return e.has(x.k) and int(e[x.k]) == 2
# Grava o estado na mesa. casa: a chave dela no mundo; senão, a peça.
static func grava(me: Dictionary, ps: Dictionary, casa: bool, id: String, k: String, v: int) -> void:
	if not casa: if ps.has(id): ps[id].portas = (ps[id].get("portas", {}) as Dictionary).merged({k: v}, true)
	if casa: var po: Dictionary = me.mundo.get("portas", {}).duplicate(true); var e: Dictionary = po.get_or_add(id, {}); e[k] = v; me.mundo = me.mundo.merged({"portas": po}, true)
# A porta solta do acervo, com batente.
static func solta() -> ArrayMesh:
	var o := Obra.new(); var m := Color(0.50, 0.36, 0.23); for s in [-1.0, 1.0]: o.caixa(Vector3(s * 0.72 - 0.1, 0, -0.14), Vector3(s * 0.72 + 0.1, 1.62, 0.14), Obra.TABUA, m, "ftedc"); o.caixa(Vector3(s * 0.72 - 0.15, 0, -0.2), Vector3(s * 0.72 + 0.15, 0.14, 0.2), Obra.MURO, Color(0.8, 0.78, 0.75), "ftedc")
	o.caixa(Vector3(-0.92, 1.52, -0.16), Vector3(0.92, 1.68, 0.16), Obra.TABUA, m * 1.1, "ftedcb"); o.caixa(Vector3(-0.62, 0, -0.14), Vector3(0.62, 0.02, 0.14), Obra.TABUA, m * 0.9, "ftedc"); return Montar._fim(o)
