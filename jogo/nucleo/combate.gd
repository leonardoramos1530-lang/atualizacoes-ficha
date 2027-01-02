class_name Combate
extends Node3D
# O combate visto na mesa: liga cada peça a um personagem ou criatura do Guia, mostra a vez, o alcance e as áreas.
# As contas de regra (acerto, dano, salvaguarda, vida) são todas do Guia. Aqui só há espaço: distância, alcance e quem está dentro.

const VERDE := Color(0.35, 0.9, 0.5); const VERMELHO := Color(1.0, 0.3, 0.25); const LARANJA := Color(1.0, 0.55, 0.15); const DOURADO := Color(1.0, 0.82, 0.35)
var p                            # principal
var liga: Ligacao
var por_uid := {}                # uid -> dados do combatente
var mv := 0                      # vantagem escolhida para o próximo ataque
var area := {}                   # {forma, tam, larg, de, a, fixa, dentro, modo}
var _insiste := ""; var _insiste_t := 0
var _pint := MeshInstance3D.new(); var _pint_ch := ""
var _vez := ""; var _sel := "-"; var _jan := ""

func iniciar() -> void:
	liga.mudou.connect(_mudou); liga.posto.connect(_posto)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.render_priority = 10
	_pint.material_override = m; _pint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _pint.position.y = 0.035; add_child(_pint)

# ---------------------------------------------------------------- Quem é quem
func comb() -> Dictionary: return p.rede.comb if p.rede.sou_jogador() else liga.parte("comb")
func rodada() -> int: return int(comb().get("r", 0))
func vez() -> String: return str(comb().get("v", ""))
func jan() -> Dictionary: return {} if p.rede.sou_jogador() else liga.parte("jan")
func lista() -> Array: return comb().get("l", [])
func uid_de(id: String) -> String:
	if not p.doc.pecas.has(id): return ""
	var v: Dictionary = p.doc.pecas[id].vinculo
	if v.is_empty(): return ""
	if v.k == "pj":
		for u in por_uid: if por_uid[u].fic == v.id: return u
		return ""
	return v.get("u", "") if por_uid.has(v.get("u", "")) else ""
func de(id: String) -> Dictionary: return por_uid.get(uid_de(id), {})
func peca_de(u: String) -> String:
	if u == "" or not por_uid.has(u): return ""
	for id in p.doc.pecas: if uid_de(id) == u: return id
	return ""
func pj(arq: String) -> Dictionary:
	for x in liga.parte("camp").get("pj", []): if x.a == arq: return x
	return {}
func criatura(nome: String) -> Array:
	for x in liga.parte("camp").get("best", []): if x[0] == nome: return x
	return []

func _mudou(k: String) -> void:
	if k in ["comb", "fora"]:
		por_uid.clear()
		for x in lista(): por_uid[x.u] = x
		if vez() != _vez: _vez = vez(); _nova_vez()
	if k == "jan" or k == "fora": _nova_janela()
	if k == "dentro": _sel = "-"
	escolheu(); p.ui.comb.mudou(k); pintar()

func _nova_vez() -> void:
	if not area.is_empty() and area.modo == "livre": parar_area()
	var id := peca_de(_vez)
	if p.gesto != "": return
	if id == "":      # a vez é do covil, ou de quem ainda não tem peça: mostra a página dele
		if por_uid.has(_vez): p.escolher([]); p.ui.comb.ver(_vez)
		return
	p.escolher([id]); var q: Dictionary = p.doc.pecas[id]; var v := Vector3(q.x, q.y, q.z); var s: Vector2 = p.get_viewport().get_visible_rect().size
	var c: Camera3D = p.cam.cam
	if c.is_position_behind(v) or not Rect2(330, 200, s.x - 690, s.y - 420).has_point(c.unproject_position(v)): p.cam.seguir = ""; p.cam.alvo = Vector3(q.x, 0, q.z)

# Leva a câmera até a peça sem mudar a distância.
func olhar(id: String) -> void: p.cam.seguir = ""; p.cam.alvo = Vector3(p.doc.pecas[id].x, 0, p.doc.pecas[id].z)

# Conta para o Guia qual criatura está escolhida: ele devolve as ações dela.
func escolheu() -> void:
	if not p.sel.is_empty(): p.ui.comb._quem = ""
	var u: String = uid_de(p.sel[0]) if p.sel.size() == 1 else (p.ui.comb._quem if p.sel.is_empty() else "")
	if u != _sel and liga.on: _sel = u; liga.mandar({"c": "sel", "u": u})

func _nova_janela() -> void:
	var j := jan(); var k := str(j.get("k", "")) + str(j.get("tit", "")) + str(j.get("de", ""))
	if k == _jan: return
	_jan = k; mv = 0; _insiste = ""
	if not area.is_empty() and area.modo == "salva": parar_area()
	if j.get("k", "") == "salva" and j.res.is_empty():
		var a := ler_area(j.tx)
		if not a.is_empty() and p.doc.pecas.size() > 0: comecar_area(a.forma, a.tam, "salva", peca_de(j.de))

# ---------------------------------------------------------------- Pôr na mesa e no combate
static func _foto(caminho: String) -> String:
	if caminho == "" or not FileAccess.file_exists(caminho): return ""
	var n := caminho.get_file()
	if not FileAccess.file_exists(Dados.raiz + "/fotos/" + n): DirAccess.copy_absolute(caminho, Dados.raiz + "/fotos/" + n)
	return n

# A foto que o Guia mandou (caminho no disco), pronta para a interface.
static func foto_de(caminho: String) -> Texture2D: var n := _foto(caminho); return PecaCena.foto(n) if n != "" else null
func chave_modelo(v: Dictionary) -> String: return str(v.get("k", "")) + ":" + str(v.get("id", ""))
func nova_ligada(v: Dictionary, nome: String, tam: float, foto := "") -> Dictionary:
	var it: String = Dados.cfg.modelos.get(chave_modelo(v), ""); var i := PecaCena.info(it) if it != "" else {}
	var q := {"nome": nome, "tamanho": tam, "vinculo": v, "mostra_nome": true}
	if not i.is_empty(): q.tipo = i.tipo; q.item = it; q.virar = int(i.get("virar", 0)); q.cor = i.get("base", "2c2c33")
	else: q.tipo = "ficha"; q.item = ""; q.foto = _foto(foto); q.cor = "3f74b5" if v.k == "pj" else "8c2f28"
	return q

# Lugar livre mais perto de um ponto, para ninguém nascer em cima de ninguém.
func livre(perto: Vector3, tam: float) -> Vector3:
	var m: Malha = p.doc.malha(); var usadas := {}
	for id in p.doc.pecas:
		var q: Dictionary = p.doc.pecas[id]
		if q.tipo != "mapa": for c in m.ocupa(Vector3(q.x, 0, q.z), q.tamanho): usadas[c] = true
	var w: float = p.doc.mesa.largura * 0.75; var h: float = p.doc.mesa.comprimento * 0.75; var l: float = m.c.lado
	for r in 40:
		for a in range(-r, r + 1):
			for b in range(-r, r + 1):
				if maxi(absi(a), absi(b)) != r: continue
				var v := m.encaixar(perto + Vector3(a, 0, b) * l, tam); var meio := tam * l / 2.0 - 0.1
				if absf(v.x) + meio > w or absf(v.z) + meio > h: continue
				if not m.ocupa(v, tam).any(func(c): return usadas.has(c)): return v
	return m.encaixar(perto, tam)

func por_pj(arq: String) -> void:
	var x := pj(arq)
	if x.is_empty(): return
	for id in p.doc.pecas:
		if p.doc.pecas[id].vinculo.get("k", "") == "pj" and p.doc.pecas[id].vinculo.id == arq: p.escolher([id]); olhar(id); return
	p._acrescentar(nova_ligada({"k": "pj", "id": arq}, x.n, 1.0, x.ft), livre(p.cam.alvo, 1.0))
func por_criatura(nome: String) -> void:
	var c := criatura(nome)
	if not c.is_empty(): p._acrescentar(nova_ligada({"k": "mon", "id": nome, "u": ""}, nome, c[1]), livre(p.cam.alvo, c[1]))

# Quem já está no combate do Guia e ainda não tem peça.
func sem_peca() -> Array: return lista().filter(func(x): return x.tp != "covil" and peca_de(x.u) == "")
func trazer() -> void:
	var l := sem_peca(); var ids := []
	if l.is_empty(): return
	p.doc.comecar("Trazer o combate"); var w: float = p.doc.mesa.largura * 0.75
	for x in l:
		var amigo: bool = x.tp == "pj"; var v := {"k": "pj", "id": x.fic} if amigo else {"k": "mon", "id": x.mon if x.mon != "" else x.n, "u": x.u}
		var q := nova_ligada(v, x.n, x.tam, pj(x.fic).get("ft", "") if amigo else x.ft); var onde := livre(Vector3(-w * 0.4 if amigo else w * 0.4, 0, 0), x.tam)
		q.x = onde.x; q.z = onde.z; ids.append(p.doc.nova_peca(q).id)
	p.doc.fechar(); p.escolher(ids)

func entrar(ids: Array) -> void:
	for id in ids:
		var v: Dictionary = p.doc.pecas[id].vinculo
		if v.is_empty() or uid_de(id) != "": continue
		if v.k == "pj": liga.mandar({"c": "por_pj", "a": v.id})
		else: liga.mandar({"c": "por", "n": v.id, "peca": id})
func _posto(m: Dictionary) -> void:
	if not p.doc.pecas.has(m.peca): return
	# não entra no desfazer da mesa: o combate tem o desfazer dele, no Guia
	var q: Dictionary = p.doc.pecas[m.peca]; q.vinculo = {"k": "mon", "id": q.vinculo.id, "u": m.u}; q.nome = m.n; p.doc.sujo = true; _sel = "-"; p._mudou(); escolheu()

func ligar(ids: Array, v: Dictionary, nome: String, tam: float) -> void:
	p.editar("Ligar à ficha", func():
		for id in ids:
			var q: Dictionary = p.doc.pecas[id]; q.vinculo = v.duplicate(); q.nome = nome; q.tamanho = tam; q.mostra_nome = true
			var e: Vector3 = p.doc.malha_em(Vector3(q.x, q.y, q.z)).encaixar(Vector3(q.x, q.y, q.z), tam); q.x = e.x; q.z = e.z
			if q.tipo in ["modelo", "token"]: Dados.cfg.modelos[chave_modelo(v)] = q.item)
	Dados.salvar_cfg(); _sel = "-"; escolheu(); p.ui.comb.mudou("mesa")
func desligar(ids: Array) -> void: p.editar("Desligar da ficha", func(): for id in ids: p.doc.pecas[id].vinculo = {}); escolheu(); p.ui.comb.mudou("mesa")
func trocar_modelo(ids: Array, item: Dictionary) -> void:
	p.editar("Trocar o modelo", func():
		for id in ids: var q: Dictionary = p.doc.pecas[id]; q.tipo = item.tipo; q.item = item.id; q.virar = int(item.get("virar", 0)); q.opacidade = 1.0; q.cor = item.get("base", q.cor); Dados.cfg.modelos[chave_modelo(q.vinculo)] = item.id)
	Dados.salvar_cfg()

# ---------------------------------------------------------------- Distância e movimento
func entre(a: String, b: String) -> float:
	var x: Dictionary = p.doc.pecas[a]; var y: Dictionary = p.doc.pecas[b]; var r := INF; var m: Malha = p.doc.malha_em(Vector3(x.x, x.y, x.z))
	for c in m.ocupa(Vector3(x.x, 0, x.z), x.tamanho):
		for d in m.ocupa(Vector3(y.x, 0, y.z), y.tamanho): r = minf(r, m.distancia(m.centro(c, x.y), m.centro(d, y.y)))
	return r * m.valor / 1.5      # sempre em quadrados de 1,5 m
func na_vez(id: String) -> bool: return rodada() > 0 and vez() != "" and uid_de(id) == vez()
func resta(id: String) -> float: var d := de(id); return maxf(0.0, float(d.get("m", 0)) - float(d.get("mg", 0)))      # em metros
# Terminou de arrastar. false = passou do deslocamento com a trava ligada: a peça volta.
func pode_andar(id: String, a: Vector3, b: Vector3) -> bool:
	if not na_vez(id) or not Dados.cfg.travar: return true
	return p.doc.malha_em(b).metros(a, b) <= resta(id) + 0.01
func andou(id: String, a: Vector3, b: Vector3, sinal := 1.0) -> void:
	if not na_vez(id): return
	var m: float = p.doc.malha_em(b).metros(a, b); var r := resta(id)
	if m < 0.01: return
	if sinal > 0 and m > r + 0.01: p.ui.aviso("Passou do deslocamento em %s." % Malha.texto((m - r) / 1.5), true)
	liga.mandar({"c": "andou", "u": uid_de(id), "m": snappedf(m * sinal, 0.01)})
	if por_uid.has(uid_de(id)): por_uid[uid_de(id)].mg = maxf(0.0, float(por_uid[uid_de(id)].mg) + m * sinal)
	pintar()

# ---------------------------------------------------------------- Alvo
static func alcances(t: String) -> Array:      # [normal, longo] em metros; 0 = não sei
	var re := RegEx.create_from_string("(\\d+(?:[.,]\\d+)?)\\s*(?:/\\s*(\\d+(?:[.,]\\d+)?))?\\s*m"); var n := 0.0; var lg := 0.0
	for x in re.search_all(t):
		var a := x.get_string(1).replace(",", ".").to_float(); var b := x.get_string(2).replace(",", ".").to_float()
		n = maxf(n, a); lg = maxf(lg, maxf(a, b))
	if n == 0.0 and t.to_lower().contains("toque"): return [1.5, 1.5]
	return [n, lg]
func mirando() -> bool: return jan().get("k", "") == "mira" and int(jan().get("esp", 0)) == 0
# 0 = no alcance, 1 = longe (desvantagem), 2 = fora
func situacao(id: String) -> int:
	var j := jan(); var eu := peca_de(str(j.get("de", ""))); var a := alcances(str(j.get("alc", "")))
	if eu == "" or a[1] <= 0.0: return 0
	var m := entre(eu, id) * 1.5
	return 0 if m <= a[0] + 0.01 else (1 if m <= a[1] + 0.01 else 2)
func clicou(id: String) -> void:
	var u := uid_de(id); var j := jan()
	if u == "": p.ui.aviso("Esta peça não está no combate."); return
	if not u in j.al: p.ui.aviso("%s não pode ser alvo agora." % por_uid[u].n); return
	var s := situacao(id)
	if s == 2 and not (_insiste == u and Time.get_ticks_msec() - _insiste_t < 6000):
		_insiste = u; _insiste_t = Time.get_ticks_msec(); p.ui.aviso("Fora do alcance: está a %s. Clique de novo para atacar mesmo assim." % Malha.texto(entre(peca_de(j.de), id)), true); return
	mirar(u)
func mirar(u: String) -> void: liga.mandar({"c": "mira", "id": ("cmb:" + u) if u != "" and not u.begins_with("mira") else u, "mv": mv}); mv = 0

# ---------------------------------------------------------------- Áreas
const FORMAS := [["esfera", "Esfera"], ["cone", "Cone"], ["linha", "Linha"], ["cubo", "Cubo"]]
static func ler_area(t: String) -> Dictionary:
	var s := t.to_lower().replace("metros", "m"); var num := "(\\d+(?:,\\d+)?)\\s*m"
	for x in [["cone", "cone[^.\\d]{0,24}" + num], ["linha", "linha[^.\\d]{0,24}" + num], ["cubo", "cubo[^.\\d]{0,24}" + num], ["esfera", "raio[^.\\d]{0,24}" + num], ["esfera", num + "[^.\\d]{0,8}de raio"], ["esfera", "(?:esfera|cilindro)[^.\\d]{0,24}" + num]]:
		var r := RegEx.create_from_string(x[1]).search(s)
		if r: return {"forma": x[0], "tam": clampf(r.get_string(1).replace(",", ".").to_float(), 1.5, 90.0)}
	return {}
func comecar_area(forma: String, tam: float, modo: String, quem := "") -> void:
	p.parar_de_colocar(); p.ferramenta = "mover"; area = {"forma": forma, "tam": tam, "larg": 1.5, "de": null, "a": Vector3.ZERO, "quem": quem, "fixa": false, "modo": modo, "dentro": []}
	mover_area(p.get_viewport().get_mouse_position()); p.ui.atualizar(); p.ui.comb.mudou("area")
func parar_area() -> void: area = {}; pintar(); p.ui.atualizar(); p.ui.comb.mudou("area")
func marcando() -> bool: return not area.is_empty() and not area.fixa
func dirigida() -> bool: return area.forma in ["cone", "linha"]
func mover_area(m: Vector2) -> void:
	if not marcando(): return
	var pt = p.no_plano(m)
	if pt == null: return
	area.a = pt; pintar()
func _saida() -> Vector3:      # de onde sai o cone ou a linha: a borda de quem usa, do lado para onde aponta
	if area.quem != "" and p.doc.pecas.has(area.quem):
		var q: Dictionary = p.doc.pecas[area.quem]; var c := Vector3(q.x, 0, q.z); var d: Vector3 = area.a - c; d.y = 0
		if d.length() < 0.01: return c
		return c + d / maxf(absf(d.x), absf(d.z)) * q.tamanho * 0.75
	return area.de if area.de != null else area.a
func clicou_area(m: Vector2) -> void:
	mover_area(m)
	if dirigida() and area.quem == "" and area.de == null: area.de = p.doc.malha().encaixar(area.a, 2.0); p.ui.atualizar(); return
	area.fixa = true; pintar(); var us: Array = area.dentro.map(func(id): return uid_de(id)).filter(func(u): return u != "")
	if area.modo == "salva": liga.mandar({"c": "sg", "op": "alvos", "al": us})
	elif us.is_empty(): p.ui.aviso("Ninguém do combate está na área."); area.fixa = false; return
	else: liga.mandar({"c": "sg_abrir", "al": us, "tit": "Área no mapa"}); area.modo = "salva"
	p.ui.atualizar(); p.ui.comb.mudou("area")

func celulas_area() -> Array:
	var ma := _ma(); var l: float = ma.c.lado; var esc := l / ma.valor; var t: float = area.tam * esc; var r := []
	if dirigida():
		if area.quem == "" and area.de == null: return []
		var o := _saida(); var d: Vector3 = area.a - (Vector3(p.doc.pecas[area.quem].x, 0, p.doc.pecas[area.quem].z) if area.quem != "" and p.doc.pecas.has(area.quem) else o); d.y = 0
		if d.length() < 0.01: return []
		d = d.normalized(); var lado := Vector3(-d.z, 0, d.x)
		for c in _perto(ma, o, t + l):
			var v: Vector3 = ma.centro(c) - o; var a := v.dot(d); var b := absf(v.dot(lado))
			if a < 0.02 or a > t + 0.05: continue
			if b <= (a / 2.0 + l * 0.2 if area.forma == "cone" else area.larg * esc / 2.0 + 0.05): r.append(c)
		return r
	var ct := ma.encaixar(area.a, 2.0 if area.forma == "esfera" or int(round(area.tam / ma.valor)) % 2 == 0 else 1.0)
	for c in _perto(ma, ct, t + l):
		var v: Vector3 = ma.centro(c) - ct
		if area.forma == "esfera" and v.length() <= t + 0.05: r.append(c)
		elif area.forma == "cubo":
			var w := v.rotated(Vector3.UP, deg_to_rad(ma.c.giro))
			if maxf(absf(w.x), absf(w.z)) <= t / 2.0 + 0.05: r.append(c)
	return r
# A malha debaixo da área ou de quem age.
func _ma() -> Malha: return p.doc.malha_em(area.a if not area.is_empty() else Vector3(p.doc.pecas[p.sel[0]].x, p.doc.pecas[p.sel[0]].y, p.doc.pecas[p.sel[0]].z) if p.sel.size() == 1 and p.doc.pecas.has(p.sel[0]) else Vector3(0, -99, 0))
func _perto(ma: Malha, o: Vector3, raio: float) -> Array:
	var c := ma.celula(o); var n := mini(40, ceili(raio / ma.c.lado * (1.4 if ma.c.forma == "hexagonal" else 1.0))) + 1; var r := []; var w: float = p.doc.mesa.largura * 0.75; var h: float = p.doc.mesa.comprimento * 0.75
	for a in range(-n, n + 1):
		for b in range(-n, n + 1):
			var v := ma.centro(c + Vector2i(a, b))
			if p.cena.mundo.ligado or ma.dono != "" or absf(v.x) < w and absf(v.z) < h: r.append(c + Vector2i(a, b))
	return r
func dentro_de(cels: Array) -> Array:
	var s := {}; var ma := _ma()
	for c in cels: s[c] = true
	return p.doc.pecas.keys().filter(func(id): var q: Dictionary = p.doc.pecas[id]; return q.tipo != "mapa" and id != area.quem and ma.ocupa(Vector3(q.x, 0, q.z), q.tamanho).any(func(c): return s.has(c)))

# ---------------------------------------------------------------- Desenho no chão e anéis
func pintar() -> void:
	var cels := []; var cor := Color.TRANSPARENT; var ma := _ma(); var um: String = p.sel[0] if p.sel.size() == 1 else ""
	if not area.is_empty(): cels = celulas_area(); area.dentro = dentro_de(cels); cor = Color(LARANJA, 0.42)
	elif mirando() and peca_de(jan().de) != "":
		var a := alcances(str(jan().alc)); cels = _ate(ma, peca_de(jan().de), a[0]) if a[0] > 0 and a[0] <= 36 else []; cor = Color(VERMELHO, 0.2)
	elif um != "" and na_vez(um) and p.gesto != "mover": cels = _ate(ma, um, resta(um)); cor = Color(VERDE, 0.24)
	if p.gesto != "mover" or not area.is_empty(): _malha(ma, cels, cor)
	for id in p.cena.nos:
		if not p.doc.pecas.has(id): continue
		var c = null; var u := uid_de(id)
		if not area.is_empty(): c = LARANJA if id in area.dentro else null
		elif u != "" and mirando(): c = (VERDE if situacao(id) == 0 else (LARANJA if situacao(id) == 1 else VERMELHO)) if u in jan().al else null
		elif u != "" and u == vez(): c = DOURADO
		p.cena.nos[id].destacar(c)
	p.ui.sobre.queue_redraw()
func _ate(ma: Malha, id: String, metros: float) -> Array:
	var q: Dictionary = p.doc.pecas[id]; var eu := ma.ocupa(Vector3(q.x, 0, q.z), q.tamanho); var n := metros / ma.valor + 0.01
	return _perto(ma, Vector3(q.x, 0, q.z), metros * ma.c.lado / ma.valor + q.tamanho * ma.c.lado).filter(func(c): return not c in eu and eu.any(func(e): return ma.distancia(ma.centro(e), ma.centro(c)) <= n))
func _malha(ma: Malha, cels: Array, cor: Color) -> void:
	var ch := str(hash(cels)) + str(cor) + str(ma.c) + str(ma.ox)
	if ch == _pint_ch: return
	_pint_ch = ch; _pint.position.y = 0.035 + float(ma.c.altura); var em: float = p.cena.nos[ma.dono].position.y + p.cena.nos[ma.dono].altura if ma.dono != "" and p.cena.nos.has(ma.dono) else 0.0; var mu: bool = p.cena.mundo.ligado and em == 0.0
	if cels.is_empty(): _pint.mesh = null; return
	var v := PackedVector3Array(); var l: float = ma.c.lado; var hexa: bool = ma.c.forma == "hexagonal"; var cs := []
	if hexa: for k in 6: cs.append(Vector3(l / Malha.R3 * 0.95, 0, 0).rotated(Vector3.UP, deg_to_rad(60 * k + 30 - ma.c.giro)))
	else: for k in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]: cs.append((k * l * 0.475).rotated(Vector3.UP, deg_to_rad(-ma.c.giro)))
	for c in cels:
		var o := ma.centro(c, em); var ps := cs.map(func(x): return o + x if not mu else p.cena.no_chao(o + x) + Vector3(0, 0.05, 0))
		for k in range(1, ps.size() - 1): v.append(ps[0]); v.append(ps[k]); v.append(ps[k + 1])
	var co := PackedColorArray(); co.resize(v.size()); co.fill(cor); var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_COLOR] = co
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); _pint.mesh = m
