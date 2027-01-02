class_name Fisica
extends Node3D
# A física das peças: cair, tombar na beirada, bater nas outras e o estilingue. Só existe enquanto algo se mexe; depois tudo volta a ser peça parada, com o lugar guardado na mesa num só desfazer.

const CAMADA := 1 << 5           # o tampo e o chão da conta, fora do alcance do mouse
const PESO := 1.7                # as peças são miniaturas: caem mais depressa que no mundo de verdade
var p
var vivos := []                  # {rb, ids, rel, antes, vy, quieto}
var _chao: StaticBody3D; var _t := 0.0; var _piso := -50.0; var _rotulo := "Cair"; var _tv := 0.0
func _ready() -> void: set_physics_process(false)
func jeito() -> int: return int(p.doc.mesa.get("fisica", 2))      # 0 sem, 1 cai e tomba na beirada, 2 tudo bate em tudo
func mexendo() -> bool: return not vivos.is_empty()

# ---- O tampo de verdade: do tamanho e da forma da mesa. Fora dele há o piso da sala.
func no_tampo(x: float, z: float) -> bool:
	var m: Dictionary = p.doc.mesa; var k := MesaCena.medidas(m); return MesaFeita.dentro(m.forma, k.W, k.D, Vector2(x - k.cx, z - k.cz))
func fundo() -> float: return p.cena.cenario.chao if p.cena.cenario.visible else -11.0
func _terreno(c: Vector3) -> void:
	if _chao: _chao.queue_free()
	_chao = StaticBody3D.new(); _chao.collision_layer = CAMADA; _chao.collision_mask = 0; var mt := PhysicsMaterial.new(); mt.friction = 0.75; mt.bounce = 0.12; _chao.physics_material_override = mt; add_child(_chao); var cena: MesaCena = p.cena
	if cena.mundo.ligado:
		var r := 24; var f := PackedVector3Array(); var h := PackedFloat32Array(); var o := Vector2(roundf(c.x), roundf(c.z)); var n := r * 2 + 1; _piso = INF
		for j in n: for i in n: var y := cena.solo(o.x + i - r, o.y + j - r); h.append(y); _piso = minf(_piso, y)
		for j in n - 1: for i in n - 1:
			var a := Vector3(o.x + i - r, h[j * n + i], o.y + j - r); var b := Vector3(a.x + 1, h[j * n + i + 1], a.z); var d := Vector3(a.x, h[(j + 1) * n + i], a.z + 1); var e := Vector3(a.x + 1, h[(j + 1) * n + i + 1], a.z + 1); f.append_array([a, b, d, b, e, d])
		var s := ConcavePolygonShape3D.new(); s.set_faces(f); s.backface_collision = true; _forma(s, Vector3.ZERO); return
	var m: Dictionary = p.doc.mesa; var k := MesaCena.medidas(m); _piso = fundo()
	if m.forma == "retangular": var b := BoxShape3D.new(); b.size = Vector3(k.W, 1.0, k.D); _forma(b, Vector3(k.cx, -0.5, k.cz))
	else:
		var pts := PackedVector3Array(); for v in MesaFeita.contorno(m.forma, k.W, k.D)[0]: pts.append(Vector3(v.x, 0, v.y)); pts.append(Vector3(v.x, -1, v.y))
		var s := ConvexPolygonShape3D.new(); s.points = pts; _forma(s, Vector3(k.cx, 0, k.cz))
	var w := BoxShape3D.new(); w.size = Vector3(900, 2, 900); _forma(w, Vector3(0, _piso - 1.0, 0))
func _forma(s: Shape3D, v: Vector3) -> void: var c := CollisionShape3D.new(); c.shape = s; c.position = v; _chao.add_child(c)

# ---- Uma peça (ou um grupo ligado, que conta como uma só) vira corpo solto.
func _solta(ids: Array, dorme := false) -> Dictionary:
	var no: PecaCena = p.cena.nos[ids[0]]; var rb := RigidBody3D.new(); var t0 := no.largar_corpo(); rb.transform = t0; rb.collision_layer = CAMADA << 1; rb.collision_mask = 1 | CAMADA | CAMADA << 1; var rel := {}; var antes := {}; var vol := 0.0; var caixa := AABB(); var em_pe := true
	for id in ids:
		var n: PecaCena = p.cena.nos[id]; var tn := t0 if id == ids[0] else n.largar_corpo(); rel[id] = t0.affine_inverse() * tn; var q: Dictionary = p.doc.pecas[id]; antes[id] = [q.x, q.y, q.z, q.giro, q.tomba.duplicate()]; n.forma.collision_layer = 0; em_pe = em_pe and q.tipo in ["token", "ficha"]
		for cs in n.forma.get_children():
			if not cs is CollisionShape3D or cs.shape == null: continue
			var s: Shape3D = cs.shape; var lt: Transform3D = rel[id] * cs.transform; var b: AABB = s.get_debug_mesh().get_aabb()
			if s is ConcavePolygonShape3D or q.tipo == "mapa": var bx := BoxShape3D.new(); bx.size = b.size.max(Vector3(0.05, 0.12, 0.05)); lt = lt * Transform3D(Basis(), b.get_center() + Vector3(0, (bx.size.y - b.size.y) * 0.5, 0)); s = bx
			s = s.duplicate(); s.margin = 0.01; var c := CollisionShape3D.new(); c.shape = s; c.transform = lt; rb.add_child(c); var g: AABB = lt * b; caixa = g if vol == 0.0 else caixa.merge(g); vol += maxf(0.01, g.size.x * g.size.y * g.size.z)
	rb.mass = clampf(vol * 1.5, 0.3, 60.0); var mt := PhysicsMaterial.new(); mt.friction = 0.6; mt.bounce = 0.18; rb.physics_material_override = mt; rb.gravity_scale = PESO; rb.angular_damp = 0.9; rb.linear_damp = 0.12; rb.continuous_cd = true
	rb.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM; rb.center_of_mass = Vector3(caixa.get_center().x, caixa.position.y + caixa.size.y * (0.14 if em_pe else 0.42), caixa.get_center().z)      # miniatura tem o peso na base
	add_child(rb); rb.sleeping = dorme; var v := {"rb": rb, "ids": ids, "rel": rel, "antes": antes, "vy": 0.0, "quieto": 0.0, "dorme": dorme, "t0": t0, "alto": caixa.size.length()}; vivos.append(v); return v
func _grupos(ids: Array) -> Array:
	var g := {}; for id in ids: if p.cena.nos.has(id) and p.doc.pecas.has(id): var k: String = p.doc.pecas[id].grupo; g.get_or_add(k if k != "" else id, []).append(id)
	return g.values()
func _vizinhas(c: Vector3, r: float, fora: Array) -> Array:
	var l := []
	for id in p.doc.pecas:
		var q: Dictionary = p.doc.pecas[id]; if id in fora or q.bloqueada or q.oculta or not p.cena.nos.has(id) or not p.pode(id) or p.cena.nos[id].serve_de_piso() and q.tipo != "mapa" or q.voa > 0.0: continue
		if Vector2(q.x - c.x, q.z - c.z).length() < r and p.cena.nos[id].visible: l.append(id)
	return l.slice(0, 90)
func _comecar(ids: Array, raio: float, rotulo: String) -> Array:
	acabar(); _rotulo = rotulo; _t = 0.0; var q: Dictionary = p.doc.pecas[ids[0]]; var c := Vector3(q.x, 0, q.z); _terreno(c); var r := []
	for g in _grupos(ids): r.append(_solta(g))
	if jeito() > 1: for g in _grupos(_vizinhas(c, raio, ids)): if not g.any(func(i): return i in ids or p.doc.pecas[i].bloqueada): _solta(g, true)
	set_physics_process(true); return r
# Soltou da mão: o que fica bem apoiado desce sozinho; o que não fica, cai de verdade.
func soltar(ids: Array) -> bool:
	if jeito() == 0 or p.cena.mundo.ligado or p.cena.mesinhas.em != "": return false
	var l := ids.filter(func(i): return p.cena.nos.has(i) and p.doc.pecas[i].voa <= 0.0)
	if l.is_empty() or not l.any(func(i): return not firme(i, ids)): return false
	_comecar(l, 9.0, "Cair"); return true
func lancar(ids: Array, v: Vector3) -> void:
	var l := ids.filter(func(i): return p.cena.nos.has(i)); if l.is_empty(): return
	for x in _comecar(l, 22.0, "Lançar"): x.rb.sleeping = false; x.rb.linear_velocity = v; x.rb.angular_velocity = Vector3(v.z, randf_range(-3.0, 3.0), -v.x) * 0.12
# O meio do peso está em cima de algo? Olha 25 pontos da base.
func firme(id: String, juntas := []) -> bool:
	var q: Dictionary = p.doc.pecas[id]; var n: PecaCena = p.cena.nos[id]; var t := Vector2.ONE * n.lado * 0.42; if q.tipo == "mapa": t = Malha.tabuleiro(q, Documento.aspecto(q)) * 0.49
	elif q.tipo in ["token", "ficha"]: t = Vector2.ONE * q.tamanho * 1.5 * q.escala * 0.4
	else: var cx := n.caixa_chao(); t = cx * 0.48
	var hs := []; var topo := -INF; var gi := deg_to_rad(q.giro); var fora := juntas.duplicate(); if not id in fora: fora.append(id)
	for j in 5: for i in 5:
		var v := Vector2((i - 2) * 0.5 * t.x, (j - 2) * 0.5 * t.y).rotated(-gi); var x: float = q.x + v.x; var z: float = q.z + v.y; var h := 0.0 if no_tampo(x, z) else fundo()
		for b in p.batidas(Vector3(x, q.y + 2.2, z), Vector3(x, h - 0.2, z), fora, 6):
			var o: PecaCena = p.cena.nos[b.id]; if o.serve_de_piso(): h = maxf(h, b.position.y); break
			if jeito() > 1 and q.tipo != "mapa" and absf(i - 2) < 2 and absf(j - 2) < 2 and not p.doc.pecas[b.id].bloqueada and p.doc.pecas[b.id].voa <= 0.0 and not _luta(q, p.doc.pecas[b.id]) and b.position.y - q.y > 0.1 and b.position.y - q.y < 2.0: return false      # caiu em cima de outra peça
		hs.append([v, h]); topo = maxf(topo, h)
	if absf(topo - q.y) > 0.3: return false
	var ok := hs.filter(func(x): return x[1] > topo - 0.15)
	for k in 12: var d := Vector2.from_angle(TAU * k / 12.0); if not ok.any(func(x): return (x[0] as Vector2).dot(d) > minf(t.x, t.y) * 0.06): return false
	return true
func _luta(a: Dictionary, b: Dictionary) -> bool: return not a.vinculo.is_empty() and not b.vinculo.is_empty()      # criaturas do combate dividem o quadrado sem se derrubar

func _physics_process(dt: float) -> void:
	_t += dt; var mexe := false; var largas := []
	for v in vivos:
		var rb: RigidBody3D = v.rb; var vel := rb.linear_velocity
		if v.vy < -2.0 and vel.y > v.vy * 0.4 and _t > 0.05: p.mao.som("solta", clampf(-v.vy / 9.0, 0.15, 1.0))
		v.vy = vel.y; if rb.position.y < _piso - 6.0: largas.append(v)
		if not rb.sleeping and (vel.length() > 0.06 or rb.angular_velocity.length() > 0.12): v.quieto = 0.0; v.dorme = false; mexe = true
		else: v.quieto += dt; mexe = mexe or v.quieto < 0.25
		if v.dorme: continue
		for id in v.ids: if p.cena.nos.has(id): p.cena.nos[id].transform = rb.transform * (v.rel[id] as Transform3D)
	for v in largas: v.rb.freeze = true; v.sumiu = true
	if p.rede.sou_mestre() and not p.rede.gente.is_empty(): _tv += dt; if _tv > 0.12: _tv = 0.0; for v in vivos: if not v.dorme: _escreve(v)      # quem está longe vê cair junto
	if not mexe or _t > 9.0 or not largas.is_empty() and largas.size() == vivos.filter(func(v): return not v.dorme).size(): acabar()
static func em_pe(b: Basis) -> bool: return b.y.normalized().y > 0.996
func _escreve(v: Dictionary) -> void:
	for id in v.ids:
		if not p.doc.pecas.has(id): continue
		var t: Transform3D = v.rb.transform * (v.rel[id] as Transform3D); var q: Dictionary = p.doc.pecas[id]; var b := t.basis.orthonormalized(); q.x = snappedf(t.origin.x, 0.001); q.z = snappedf(t.origin.z, 0.001); q.y = snappedf(t.origin.y - p.cena.solo(t.origin.x, t.origin.z), 0.001)
		if em_pe(b): q.tomba = []; q.giro = wrapf(rad_to_deg(atan2(b.x.z * -1.0, b.x.x)), -180.0, 180.0); q.y = 0.0 if absf(q.y) < 0.03 else q.y
		else: var k := b.get_rotation_quaternion(); q.tomba = [snappedf(k.x, 0.0001), snappedf(k.y, 0.0001), snappedf(k.z, 0.0001), snappedf(k.w, 0.0001)]
# Tudo parou (ou alguém quis fazer outra coisa): o lugar de cada uma vai para a mesa.
func acabar() -> void:
	if vivos.is_empty(): return
	var l := vivos; vivos = []; set_physics_process(false); var volta := false
	for v in l: for id in v.ids: if p.doc.pecas.has(id): var q: Dictionary = p.doc.pecas[id]; var a: Array = v.antes[id]; q.x = a[0]; q.y = a[1]; q.z = a[2]; q.giro = a[3]; q.tomba = a[4]
	p.doc.comecar(_rotulo, true)
	for v in l:
		if v.get("sumiu", false): volta = true
		elif not v.dorme: _escreve(v)
		for id in v.ids: if p.cena.nos.has(id): p.cena.nos[id].forma.collision_layer = 1
		v.rb.queue_free()
	p.doc.fechar(); if _chao: _chao.queue_free(); _chao = null
	p.cena.atualizar(); p.ui.sobre.queue_redraw(); if volta: p.ui.aviso("Caiu longe demais e voltou para o lugar.")
