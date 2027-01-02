class_name DadosMesa
extends Node3D
# Os dados rolando na mesa: um portal se abre, eles caem, rolam de verdade sobre as quinas, mostram o resultado e o portal os puxa de volta.
# O valor já vem sorteado. O caminho é calculado de trás para a frente, do dado parado até a boca do portal, e por isso termina sempre na face certa.
signal parou(r: Dictionary)
var p; var _l := []; const G := 62.0; const DT := 1.0 / 60.0
# r: resultado de Rolagem.sortear. cf: os estilos de quem rolou. Devolve quanto demora até parar.
func jogar(r: Dictionary, cf: Dictionary, nome := "", cor := Color("f0c060")) -> float:
	while _l.size() > 2: _tirar(_l[0])
	var ds := []      # [lados da forma, valor, conta?]
	for x in r.d:
		if x[0] == 100: ds.append([-100, int(x[1]) / 10 % 10, x[2]]); ds.append([-1, int(x[1]) % 10, x[2]])
		else: ds.append([x[0], x[1], x[2]])
	var n := ds.size(); var cam: Camera3D = p.cam.cam; var tam: float = clampf(float(Dados.cfg.dados.get("tam", 1.0)), 0.5, 2.5); var ro: float = clampf(p.cam.dist * 0.030, 0.30, 16.0) * tam * (1.0 if n < 7 else 0.8 if n < 14 else 0.62)
	var dir := cam.global_basis.x; dir.y = 0.0; var longe := -cam.global_basis.z; longe.y = 0.0; if longe.length() < 0.05: longe = cam.global_basis.y; longe.y = 0.0
	longe = longe.normalized(); dir = (dir.normalized() * 0.86 + longe * randf_range(-0.55, -0.15)).normalized(); var col := ceili(sqrt(float(n))); var larg := col * 2.9 * ro; var lugar := _vaga(larg * 0.6 + ro * 2.0); var base: float = lugar.y
	var g := Node3D.new(); add_child(g); g.position = Vector3(lugar.x, base, lugar.z); var longo := ro * 11.0 + larg * 0.5; var boca := -dir * longo + Vector3(0, ro * 7.5, 0); var e0 := Dado.do_lado(cf, ds[0][0]); var luzc := Color(e0.aura) if e0.aura != "" else Color(e0.aresta).lerp(Color("8a6aff"), 0.45)
	var x := {"g": g, "r": r, "t": 0.0, "nos": [], "boca": boca, "ro": ro, "fim": 0.0, "fica": clampf(float(Dados.cfg.dados.get("fica", 3.5)), 1.0, 60.0), "cor": luzc, "nome": nome, "corn": cor, "est": 0, "dir": dir}
	var po := _portal(luzc, ro * 5.2); g.add_child(po); po.position = boca; po.look_at_from_position(g.to_global(boca), g.to_global(Vector3(0, ro * 2.0, 0))); po.scale = Vector3.ONE * 0.01; x.portal = po
	if p.cena.mundo.ligado or p.doc.mesa.nevoa.on:      # no morro, os dados rolam em cima de um círculo de luz
		var ci := Efeito._chao("runas", (larg + ro * 7.0), 0.03, [["tipo", 0], ["cor", luzc], ["forca", 0.55]]); g.add_child(ci); x.disco = ci; ci.scale = Vector3(0.01, 1, 0.01)
	var ord := range(n); ord.shuffle()
	for i in n:
		var d: Array = ds[i]; var e := Dado.do_lado(cf, 100 if d[0] < 0 else d[0]); var f := Dado.forma_de(d[0] if d[0] > 0 else 10); var no := Dado.no(d[0], e, ro, d[1] if d[0] > 0 and d[1] > f else 0); no.visible = false; g.add_child(no)
		var cx := (i % col - (col - 1) / 2.0) * 2.9 * ro; var cz := (i / col - (ceili(float(n) / col) - 1) / 2.0) * 2.9 * ro; var alvo := dir.cross(Vector3.UP).normalized() * (cz + randf_range(-0.25, 0.25) * ro) + dir * (cx + randf_range(-0.3, 0.3) * ro); var fim := Dado.parado(d[0], d[1], longe.rotated(Vector3.UP, randf_range(-0.16, 0.16)))
		var c := _caminho(Dado.cantos(d[0]), fim, alvo / ro, boca / ro); var at: float = ord.find(i) * minf(0.10, 0.9 / n) + 0.28; x.nos.append({"no": no, "c": c, "at": at, "ro": ro, "b": 0, "conta": d[2], "d": d, "e": e}); x.fim = maxf(x.fim, at + (c.p.size() - 1) * DT)
	_l.append(x); p.mao.som("portal", 0.55); return x.fim
# Um lugar livre perto do meio da tela: sem peças e o mais plano possível.
func _vaga(r: float) -> Vector3:
	var t := get_viewport().get_visible_rect().size; var mel := Vector3(p.cam.alvo.x, 0, p.cam.alvo.z); var nota := INF
	for k in [Vector2(0.52, 0.56), Vector2(0.5, 0.66), Vector2(0.62, 0.55), Vector2(0.40, 0.55), Vector2(0.66, 0.68), Vector2(0.36, 0.68), Vector2(0.5, 0.42), Vector2(0.68, 0.42), Vector2(0.34, 0.42)]:
		var a = p.no_plano(t * k); if a == null or a.distance_to(p.cam.alvo) > p.cam.dist * 2.0: continue
		var m := Vector2(k.x - 0.52, k.y - 0.56).length() * 3.0; var hs := []; for i in 9: var q := Vector2.ZERO if i == 8 else Vector2.from_angle(i * TAU / 8.0) * r; hs.append(p.cena.solo(a.x + q.x, a.z + q.y))
		m += (hs.max() - hs.min()) / maxf(r, 0.1) * 3.0
		for id in p.doc.pecas: var o: Dictionary = p.doc.pecas[id]; if o.tipo != "mapa" and p.cena.nos.has(id) and p.cena.nos[id].visible and p.cena.nos[id].altura > 0.35 and Vector2(o.x - a.x, o.z - a.z).length() < r + p.cena.nos[id].lado * 0.5: m += 1.0
		for x in _l: if Vector2(x.g.position.x - a.x, x.g.position.z - a.z).length() < r * 1.6: m += 1.5
		if m < nota: nota = m; mel = Vector3(a.x, hs.max(), a.z)
	return mel
static func _alto(ca: Array, b: Basis) -> float:
	var m := INF; for c in ca: m = minf(m, (b * c).y)
	return -m
# Tudo na medida do dado (raio 1). Devolve {p: posições, q: giros, b: quadros em que bate}.
static func _caminho(ca: Array, fim: Basis, alvo: Vector3, boca: Vector3) -> Dictionary:
	var ch := Vector3(alvo.x - boca.x, 0, alvo.z - boca.z); var total := ch.length(); var dir := ch / maxf(total, 0.01); var eixo := Vector3.UP.cross(dir).normalized(); var ps := []; var qs := []; var bt := []
	var V := func(w: float) -> float: return _alto(ca, Basis(eixo, -w) * fim)
	var h0: float = V.call(0.0); var topo := h0; var a := 0.0; while a < 1.7: a += 0.04; topo = maxf(topo, V.call(a)); if V.call(a) < topo - 0.02: break
	var en := G * topo + randf_range(0.6, 2.4); a = 0.0; var s := 0.0; var h := h0; var desce := false; var giro := 0.0; ps.append(Vector3(alvo.x, h0, alvo.z)); qs.append(Quaternion(fim)); var rolado := total * randf_range(0.48, 0.60)
	for i in 150:      # de trás para a frente: cada quina que passou deu mais velocidade
		giro = sqrt(maxf(0.15, 2.0 * (en - G * h) / 1.4)); a += giro * DT; var h2: float = V.call(a); s += giro * DT * (h + h2) * 0.5
		if h2 > h and desce: en += (en - G * h) * 0.42; bt.append(ps.size())
		desce = h2 < h; h = h2; if s > total: break
		ps.append(Vector3(alvo.x, h, alvo.z) - dir * s); qs.append(Quaternion(Basis(eixo, -a) * fim)); if s > rolado and giro > 5.0: break
	bt.append(ps.size() - 1); giro = minf(giro, 17.0); var ini := ps.size(); var x0 := s; var y0 := h; var dy := boca.y - y0; var v1 := sqrt(2.0 * G * 0.30); var t1 := 2.0 * v1 / G      # um pulinho, e antes dele a queda desde o portal
	var v2 := sqrt(2.0 * G * (dy + 0.6)); var t2 := (v2 - sqrt(maxf(0.0, v2 * v2 - 2.0 * G * dy))) / G if dy > 0.0 else 0.2; t2 = maxf(t2, 0.12); var resto := maxf(0.0, total - x0); var vh := resto / (t1 + t2); var eixo2 := Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized(); var n := ceili((t1 + t2) / DT); var bateu := false
	for i in range(1, n + 1):
		var t := minf(i * DT, t1 + t2); a += giro * DT; var b := Basis(eixo2, maxf(0.0, t - t1) * 5.0) * Basis(eixo, -a) * fim; var y := y0 + (v1 * t - G * t * t * 0.5 if t < t1 else v2 * (t - t1) - G * (t - t1) * (t - t1) * 0.5); if t >= t1 and not bateu: bateu = true; bt.append(ini + i - 1)
		ps.append(Vector3(alvo.x, maxf(y, _alto(ca, b)), alvo.z) - dir * (x0 + vh * t)); qs.append(Quaternion(b))
	ps.reverse(); qs.reverse(); var u := ps.size() - 1; return {"p": ps, "q": qs, "b": bt.map(func(k): return u - k)}
static func _portal(c: Color, t: float) -> Node3D:
	var g := Node3D.new(); for k in 2: var n := Efeito._chao("runas", t, 0.0, [["tipo", 1], ["cor", c], ["forca", 1.0]]); n.rotation.x = PI / 2; n.position.z = (0.02 if k == 0 else -0.02) * t; g.add_child(n)
	var f := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = t * 0.41; cm.bottom_radius = t * 0.41; cm.height = 0.01; f.mesh = cm; f.rotation.x = PI / 2; var m := StandardMaterial3D.new(); m.albedo_color = Color(0.01, 0.005, 0.03); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; f.material_override = m; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.add_child(f)
	if not Cenario.leve(): var l := OmniLight3D.new(); l.light_color = c; l.omni_range = t * 2.2; l.light_energy = 1.6; l.position.z = -t * 0.3; g.add_child(l)
	return g
func _tirar(x: Dictionary) -> void: _l.erase(x); if is_instance_valid(x.g): x.g.queue_free()
func limpar() -> void: for x in _l.duplicate(): _tirar(x)
func rolando() -> bool: return not _l.is_empty()
func _process(dt: float) -> void:
	for x in _l.duplicate(): _passo(x, minf(dt, 0.05))
func _passo(x: Dictionary, dt: float) -> void:
	x.t += dt; var t: float = x.t; var po: Node3D = x.portal; var abre := smoothstep(0.0, 0.26, t); var sai: float = x.nos[-1].at; for n in x.nos: sai = maxf(sai, n.at)
	if x.est == 0:
		po.scale = Vector3.ONE * maxf(0.01, abre * (1.0 - smoothstep(sai + 0.25, sai + 0.55, t))); if x.has("disco"): var k := maxf(0.01, smoothstep(0.1, 0.5, t)); x.disco.scale = Vector3(k, 1, k)
		for n in x.nos:
			var f: float = (t - n.at) / DT; var no: MeshInstance3D = n.no; if f < 0.0: continue
			var ps: Array = n.c.p; var u := ps.size() - 1; var i := mini(int(f), u); var j := mini(i + 1, u); var w := clampf(f - i, 0.0, 1.0); no.visible = true; var q: Quaternion = (n.c.q[i] as Quaternion).slerp(n.c.q[j], w); no.transform = Transform3D(Basis(q).scaled(Vector3.ONE * n.ro * smoothstep(-2.0, 7.0, f)), (ps[i] as Vector3).lerp(ps[j], w) * n.ro)
			for b in n.c.b: if b > n.b and f >= b: n.b = b; if Dados.cfg.dados.get("som", true): p.mao.som("dado", clampf(0.35 + 0.5 * (1.0 - float(b) / maxf(1, u)), 0.3, 0.8))
		if t >= x.fim + 0.05: x.est = 1; x.t1 = t; _mostrar(x); parou.emit(x.r)
	elif x.est == 1:
		if x.has("letra"): x.letra.scale = Vector3.ONE * (1.0 + 0.35 * exp(-(t - x.t1) * 9.0) * cos((t - x.t1) * 18.0))
		if t - x.t1 > x.fica: x.est = 2; x.t2 = t; p.mao.som("portal", 0.35); x.alto = Vector3(0, x.ro * 6.0, 0); po.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2), x.alto); x.boca = x.alto
	else:
		var k: float = t - x.t2; po.scale = Vector3.ONE * maxf(0.01, smoothstep(0.0, 0.22, k) * (1.0 - smoothstep(0.95, 1.2, k))); if x.has("letra"): x.letra.modulate.a = 1.0 - smoothstep(0.0, 0.25, k); x.letra.outline_modulate.a = x.letra.modulate.a
		if x.has("sub"): x.sub.modulate.a = 1.0 - smoothstep(0.0, 0.25, k); x.sub.outline_modulate.a = x.sub.modulate.a
		if x.has("disco"): var d := maxf(0.01, 1.0 - smoothstep(0.7, 1.1, k)); x.disco.scale = Vector3(d, 1, d)
		for i in x.nos.size():      # sobem girando em espiral até sumirem na boca
			var n: Dictionary = x.nos[i]; var no: MeshInstance3D = n.no; if not n.has("de"): n.de = no.transform; n.de.basis = n.de.basis.orthonormalized()
			var e := clampf((k - 0.15 - 0.3 * i / x.nos.size()) / 0.55, 0.0, 1.0); var w := e * e; var o: Vector3 = (n.de.origin as Vector3).lerp(x.boca, w); var ho := Vector3(o.x, 0, o.z).rotated(Vector3.UP, w * 3.5); no.transform = Transform3D((Basis(Vector3.UP, w * 9.0) * (n.de.basis as Basis)).scaled(Vector3.ONE * n.ro * (1.0 - w * w * 0.98)), Vector3(ho.x, o.y, ho.z)); no.visible = e < 1.0
		if k > 1.25: _tirar(x)
# O total em cima dos dados; o que não conta (vantagem, os menores) fica apagado.
func _mostrar(x: Dictionary) -> void:
	for n in x.nos: if not n.conta: Dado.vestir(n.no, n.e, true)
	var nat := Rolagem.natural(x.r); var c: Color = {"maximo": Color("ffd75e"), "minimo": Color("ff5a4a")}.get(nat, Color.WHITE); var l := Label3D.new(); l.font = load("res://fontes/Outfit-Bold.ttf"); l.text = str(int(x.r.s)); l.font_size = 150; l.outline_size = 34; l.modulate = c; l.outline_modulate = Color(0, 0, 0, 0.85); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.pixel_size = x.ro * 0.0165; l.render_priority = 20; l.outline_render_priority = 19
	var mi := Vector3.ZERO; for n in x.nos: mi += n.no.position / x.nos.size()
	var fr: Vector3 = p.cam.cam.global_basis.y; var ma := 0.0
	for n in x.nos: ma = maxf(ma, (n.no.position - mi).dot(fr))
	l.position = mi + fr * (ma + x.ro * 3.9); x.g.add_child(l); x.letra = l; var s := Label3D.new(); s.font = load("res://fontes/Outfit-Regular.ttf"); s.text = (x.nome + "   " if x.nome != "" else "") + str(x.r.txt); s.font_size = 44; s.outline_size = 14; s.modulate = x.corn.lerp(Color.WHITE, 0.45); s.outline_modulate = Color(0, 0, 0, 0.8); s.billboard = BaseMaterial3D.BILLBOARD_ENABLED; s.no_depth_test = true; s.pixel_size = l.pixel_size; s.render_priority = 20; s.outline_render_priority = 19; s.offset = Vector2(0, -98); s.position = l.position; x.g.add_child(s); x.sub = s
	if nat != "" and not Dados.cfg.parado: var ef := Efeito._faisca(1.5 * sqrt(x.ro), 40, c, true); x.g.add_child(ef); ef.position = mi + Vector3(0, x.ro, 0)
