class_name Construir
extends RefCounted
# "Construir o mapa": o Mestre ergue montanhas, pinta o terreno e põe cidades, castelos, masmorras, estradas e rios. Vale no chão 3D e na janela do mapa.
# Escavar salas e corredores e pôr icebergs vale em qualquer mundo com chão; o resto só no "Construir do zero".

const FERR := [["subir", "Erguer", "subir"], ["descer", "Cavar", "descer"], ["nivelar", "Aplainar", "malha"], ["terreno", "Terreno", "cor"], ["mata", "Mata", "pinheiro"], ["lugar", "Lugar", "castelo"], ["estrada", "Estrada", "pincel"], ["rio", "Rio", "agua"], ["ilha", "Ilha", "agua"], ["apagar", "Apagar", "borracha"]]
const OBRAS := [["sala", "Escavar sala", "descer"], ["corredor", "Corredor", "pincel"], ["tapar", "Tapar", "borracha"], ["iceberg", "Iceberg", "gelo"]]
const GELOS := [["iceberg_p", "Bloco", 3.0], ["iceberg", "Iceberg", 9.0], ["iceberg_g", "Gigante", 19.0]]
const Q := 1.5
const TERRENOS := [["campo", "Campo"], ["floresta", "Floresta"], ["montanha", "Montanha"], ["tundra", "Neve"], ["taiga", "Mata gelada"], ["deserto", "Deserto"], ["ermo", "Ermo"], ["pantano", "Pântano"], ["lava", "Vulcão"], ["avernus", "Avernus"], ["faeria", "Agrestia das Fadas"], ["sombras", "Pendor das Sombras"], ["fungos", "Subterrâneo"]]
const LUGARES := [["cidade", "Cidade", 110.0], ["vila", "Vila", 44.0], ["castelo", "Castelo", 66.0], ["masmorra", "Masmorra", 42.0]]
const TAMANHOS := [[4.0, "Região, 1 km"], [16.0, "Reino, 4 km"], [48.0, "Terra, 12 km"], [160.0, "País, 40 km"]]
const PINCEIS := [[0.012, "Pequeno"], [0.035, "Médio"], [0.09, "Grande"], [0.22, "Enorme"]]
var p; var ui: Interface
var f := "subir"; var tam := 0.035; var forca := 0.5; var ter := "floresta"; var mata := 230; var lug := "cidade"; var vezes := 1.0; var fundo := 3.0; var teto := 0; var redonda := false; var larg := 2; var gelo := "iceberg"
var _on := false; var _ult := Vector3.INF; var _alt0 := 0.0; var _linha := []; var _t := 0; var _sujo := Rect2(); var _tem := false
func carta() -> Carta: return p.cena.mundo.carta
func vale() -> bool: return carta() != null and p.doc.mesa.mundo.get("tipo", "") == "meu"
# Dá para escavar aqui? Nos mundos de chão contínuo, sim; em masmorras, ilhas do ar e no Plano Astral, não.
func escava() -> bool: return p.cena.mundo.ligado and p.cena.mundo.forma() in ["", "caverna", "metropole"] and p.doc.mesa.mundo.get("tipo", "") != "oceano"
func pode() -> bool: return vale() or f in ["sala", "corredor", "tapar"] and escava() or f == "iceberg" and p.cena.mundo.ligado and p.cena.mundo.tipo.get("agua") != null
func acha_ferr() -> void:      # num mundo sem mapa desenhado só ficam as ferramentas que funcionam nele
	if not pode(): f = "subir" if vale() else "sala" if escava() else "iceberg"
func alcance() -> float: return LUGARES.filter(func(q): return q[0] == lug)[0][2] * vezes if f == "lugar" else larg * Q * 0.5 if f == "corredor" else 1.0 if f in ["sala", "tapar"] else GELOS.filter(func(q): return q[0] == gelo)[0][2] if f == "iceberg" else maxf(2.0, carta().m * 0.4) if f in ["estrada", "rio", "apagar"] else raio()
func renomear(s: Dictionary, t: String) -> void:
	var c := carta(); p.doc.comecar("Mudar o nome")
	for l in c.lugares: if Vector2(roundf(l.x * c.esc / 1.5) * 1.5, roundf(l.z * c.esc / 1.5) * 1.5).distance_to(Vector2(s.x, s.z)) < 1.0: l.nome = t
	_grava(); p.doc.fechar(); p.cena.mundo._sit = {}; p.cena.mundo._mac = {}; p.cena.atualizar(); ui.atualizar()
func raio() -> float: return carta().lado() * tam * 0.5 if carta() else 10.0

func barra(h: HFlowContainer) -> void:
	acha_ferr(); var troca := func(k): f = k; ui._uso_ch = "?"; ui._uso.call_deferred()
	if vale(): for g in [FERR.slice(0, 5), FERR.slice(5)]: h.add_child(Tema.pilula(g.map(func(x): return [x[0], x[1]]), f, troca, 14, 8))
	var ob := OBRAS.filter(func(x): return escava() if x[0] != "iceberg" else p.cena.mundo.tipo.get("agua") != null); if not ob.is_empty(): h.add_child(Tema.pilula(ob.map(func(x): return [x[0], x[1]]), f, troca, 14, 8))
	match f:
		"terreno": h.add_child(_lista(TERRENOS, ter, func(k): ter = k))
		"mata": h.add_child(Tema.pilula([[0, "Sem árvores"], [90, "Normal"], [160, "Fechada"], [245, "Muito fechada"]], mata, func(k): mata = k, 14, 8))
		"lugar": h.add_child(Tema.pilula(LUGARES.map(func(x): return [x[0], x[1]]), lug, func(k): lug = k, 14, 8)); h.add_child(Tema.pilula([[0.6, "Menor"], [1.0, "Normal"], [1.5, "Maior"], [2.2, "Enorme"]], vezes, func(k): vezes = k, 14, 8))
		"sala", "corredor":
			if f == "sala": h.add_child(Tema.pilula([[false, "Reta"], [true, "Redonda"]], redonda, func(k): redonda = k, 14, 8))
			else: h.add_child(Tema.pilula([[1, "1 quadrado"], [2, "2 quadrados"], [3, "3 quadrados"]], larg, func(k): larg = k, 14, 8))
			h.add_child(Tema.pilula([[0.0, "No nível"], [3.0, "3 m abaixo"], [6.0, "6 m abaixo"]], fundo, func(k): fundo = k, 14, 8)); h.add_child(Tema.pilula([[0, "Aberta em cima"], [1, "Com teto"]], teto, func(k): teto = k, 14, 8))
		"iceberg": h.add_child(Tema.pilula(GELOS.map(func(x): return [x[0], x[1]]), gelo, func(k): gelo = k, 14, 8))
	if f in ["sala", "corredor", "tapar"]: h.add_child(Tema.botao("Abrir tetos", func(): _tetos(0), false, "Mostra por dentro todas as salas escavadas")); h.add_child(Tema.botao("Fechar tetos", func(): _tetos(1), false, "O morro volta a cobrir as salas"))
	if not f in ["lugar", "estrada", "rio", "sala", "corredor", "tapar", "iceberg"]: h.add_child(Tema.pilula(PINCEIS, tam, func(k): tam = k; ui.sobre.queue_redraw(), 14, 8))
	if f in ["subir", "descer"]: h.add_child(Tema.pilula([[0.2, "Devagar"], [0.5, "Médio"], [1.0, "Rápido"]], forca, func(k): forca = k, 14, 8))
	if not vale(): return
	h.add_child(Tema.botao("Mapa", func(): ui.jan.mapa(), false, "Construir olhando de cima", "escala")); h.add_child(Tema.botao("Começar de", comecar_de, false, "Terra vazia, mar ou um país sorteado", "mais"))
func _lista(ops: Array, at: String, g: Callable) -> OptionButton:
	var o := OptionButton.new(); o.focus_mode = Control.FOCUS_NONE; for x in ops: o.add_item(x[1])
	o.selected = ops.map(func(x): return x[0]).find(at); o.item_selected.connect(func(i): g.call(ops[i][0])); return o
func comecar_de() -> void:
	var v = ui.abrir_janela("Começar o mapa", 620); var e := {"m": 16.0, "b": "pais"}
	v.add_child(Tema.rotulo("Tamanho", 16, Tema.OURO, "b")); v.add_child(Tema.pilula(TAMANHOS, e.m, func(k): e.m = k, 14, 8)); v.add_child(Tema.rotulo("Começa com", 16, Tema.OURO, "b")); v.add_child(Tema.pilula([["pais", "Sorteado"], ["terra", "Terra vazia"], ["mar", "Só mar"]], e.b, func(k): e.b = k, 14, 8))
	v.add_child(Tema.quebra("O sorteado já traz montanhas, rios, estradas e cidades para você mudar.")); v.add_child(Tema.botao("Começar", func(): ui.fechar(); novo(e.b, e.m), true))
func novo(b: String, m: float, semente := -1) -> void:
	var c := Carta.nova(256, m); var s := semente if semente >= 0 else randi() % 99999
	if b == "mar": c.alt.fill(-9.0)
	elif b == "pais": sortear(c, s)
	p.doc.comecar("Mapa novo"); p.doc.mesa.mundo = Mundo.PADRAO.merged(p.doc.mesa.mundo, true).merged({"tipo": "meu", "carta": c.guardar(), "tirados": [], "sem_teto": [], "corte": {}, "cavas": [], "semente": s}, true); p.doc.fechar(); p.cena.atualizar(); p.ver_tudo()
	if not c.lugares.is_empty(): var l: Dictionary = c.lugares[0]; p.cam.alvo = Vector3(l.x, 0, l.z + l.r * 1.1); p.cam.dist = 130.0
	p.cam.pular(); p.usar_ferramenta("construir"); ui.atualizar()

# ---------------------------------------------------------------- O gesto: começa, passa e termina em pontos do mundo
func apertou(m: Vector2, _e) -> void:
	if not pode(): ui.aviso("Aqui dá para escavar salas. Para mudar o terreno, escolha \"Construir do zero\" em Cenário." if escava() else "Escolha \"Construir do zero\" em Cenário, Cidades e masmorras."); return
	var pt = p.no_plano(m); if pt != null: p.gesto = "construir"; comeca(pt)
func moveu(m: Vector2) -> void: var pt = p.no_plano(m); if pt != null: passa(pt)
func largou(_m: Vector2) -> void: termina()
func comeca(v: Vector3) -> void:
	if not pode(): return
	if f == "iceberg": _por_gelo(v); return
	if f in ["sala", "corredor", "tapar"]: _on = true; _ult = v; _linha = [v.x, v.z, v.x, v.z]; if f == "tapar": _tapa(v); _on = false; _linha = []
	if f in ["sala", "corredor", "tapar"]: return
	_on = true; _ult = v; _tem = false; _linha = [v.x, v.z]; _alt0 = carta().altura(v.x, v.z); p.doc.comecar({"subir": "Erguer o chão", "descer": "Cavar o chão", "nivelar": "Aplainar", "terreno": "Pintar o terreno", "mata": "Mudar a mata", "lugar": "Novo lugar", "ilha": "Nova ilha", "estrada": "Nova estrada", "rio": "Novo rio", "apagar": "Apagar do mapa"}[f])
	if f == "lugar": _por_lugar(v); termina()
	elif f == "ilha": _por_ilha(v); termina()
	elif f == "apagar": _apaga(v)
	elif not f in ["estrada", "rio"]: _pinta(v)
func passa(v: Vector3) -> void:
	if not _on: return
	if f in ["sala", "corredor"]: _linha[2] = v.x; _linha[3] = v.z; ui.sobre.queue_redraw(); return
	if f == "ilha": return
	if f in ["estrada", "rio"]:
		if Vector2(v.x - _linha[-2], v.z - _linha[-1]).length() > maxf(5.0, carta().m * 0.7): _linha.append_array([snappedf(v.x, 0.1), snappedf(v.z, 0.1)]); ui.sobre.queue_redraw()
		return
	if f == "apagar": _apaga(v); return
	var d := Vector2(v.x - _ult.x, v.z - _ult.z).length(); var n := clampi(int(d / maxf(raio() * 0.3, 0.5)), 1, 24)
	for k in n: _pinta(_ult.lerp(v, (k + 1.0) / n))
	_ult = v
	if Time.get_ticks_msec() - _t > 260: _solta_parcial()
func termina() -> void:
	if not _on: return
	if f in ["sala", "corredor"]: _on = false; _cava(); _linha = []; return
	_on = false; var c := carta()
	if f in ["estrada", "rio"] and _linha.size() >= 4: c.linhas.append({"t": f, "p": _liso(_linha), "l": 3.2 if f == "estrada" else clampf(c.m * 0.9, 7.0, 40.0)}); _marca(_caixa(_linha), 24.0)
	_solta_parcial(); _linha = []; _grava(); p.doc.fechar(); p.cena.atualizar(); ui.atualizar()
func cancela() -> void:
	if f in ["sala", "corredor", "tapar", "iceberg"]: _on = false; _linha = []; ui.sobre.queue_redraw(); return
	_on = false; _linha = []; _tem = false; p.doc.cancelar(); p.cena.mundo._esperar(); p.cena.mundo.d = {}; p.cena._mesa_vista = {}; p.cena.atualizar()
func _grava() -> void: var g := carta().guardar(); p.cena.mundo.viva = g; p.doc.mesa.mundo = p.doc.mesa.mundo.merged({"carta": g}, true)
func _marca(r: Rect2, folga := 0.0) -> void: r = r.grow(folga); _sujo = r if not _tem else _sujo.merge(r); _tem = true
func _solta_parcial() -> void:
	_t = Time.get_ticks_msec(); if not _tem: return
	_tem = false; p.cena.mundo.carta_mudou(_sujo)
static func _caixa(l: Array) -> Rect2:
	var r := Rect2(l[0], l[1], 0, 0)
	for k in range(0, l.size(), 2): r = r.expand(Vector2(l[k], l[k + 1]))
	return r
static func _liso(l: Array) -> Array:      # a mão treme: a curva não
	var q := l.duplicate()
	for volta in 3: var z := q.duplicate(); for k in range(2, q.size() - 2): q[k] = (z[k - 2] + z[k] * 2.0 + z[k + 2]) / 4.0
	return q
func _pinta(v: Vector3) -> void:
	var c := carta(); var r := raio(); var sobe := maxf(0.25, r * 0.035) * forca * 2.0; var b := maxi(0, Carta.BIOS.find(ter)); var a0 := maxf(_alt0, 0.5)
	match f:
		"subir": c.pincel(v.x, v.z, r, func(k, q): c.alt[k] = minf(c.alto, c.alt[k] + sobe * q))
		"descer": c.pincel(v.x, v.z, r, func(k, q): c.alt[k] = maxf(-30.0, c.alt[k] - sobe * q))
		"nivelar": c.pincel(v.x, v.z, r, func(k, q): c.alt[k] = lerpf(c.alt[k], a0, q * 0.45))
		"terreno": c.pincel(v.x, v.z, r, func(k, q): if q > 0.35: c.bio[k] = b)
		"mata": c.pincel(v.x, v.z, r, func(k, q): c.mata[k] = int(lerpf(c.mata[k], mata, q)))
	_marca(Rect2(v.x - r, v.z - r, r * 2, r * 2), c.m)
func _por_lugar(v: Vector3) -> void:
	var c := carta(); var x: Array = LUGARES.filter(func(q): return q[0] == lug)[0]; var r := RandomNumberGenerator.new(); r.randomize(); var l := {"t": lug, "x": snappedf(v.x, 1.5), "z": snappedf(v.z, 1.5), "r": x[2] * vezes, "nome": Plantas.nome(r), "s": r.randi() % 999999}
	if lug == "castelo": l.tam = clampf(vezes, 0.7, 3.0)
	if c.altura(v.x, v.z) < 1.0: c.pincel(v.x, v.z, maxf(l.r * 1.6, c.m * 1.5), func(k, q): c.alt[k] = lerpf(c.alt[k], 2.0, q))
	c.lugares.append(l); _marca(Rect2(v.x - l.r, v.z - l.r, l.r * 2, l.r * 2), l.r * 0.8 + 30.0); ui.aviso("%s: %s. Para mudar o nome, clique nela no mapa." % [x[1], l.nome])
func _apaga(v: Vector3) -> void:
	var c := carta(); var q := Vector2(v.x, v.z); var folga := maxf(6.0, c.m * 0.6)
	for l in c.lugares.duplicate(): if Vector2(l.x, l.z).distance_to(q) < maxf(l.r, folga): c.lugares.erase(l); _marca(Rect2(l.x - l.r, l.z - l.r, l.r * 2, l.r * 2), l.r * 0.8 + 30.0)
	for l in c.linhas.duplicate():
		for k in range(0, l.p.size() - 3, 2):
			if Geometry2D.get_closest_point_to_segment(q, Vector2(l.p[k], l.p[k + 1]), Vector2(l.p[k + 2], l.p[k + 3])).distance_to(q) < folga + l.l: c.linhas.erase(l); _marca(_caixa(l.p), 30.0); break
	if _tem: _solta_parcial()
# ---- Escavar. Cada sala é um retângulo na malha (ou um círculo), guardado em mesa.mundo.cavas.
func _cavas() -> Array: return p.doc.mesa.mundo.get("cavas", [])
func _guarda_cavas(nome: String, l: Array) -> void:
	var ys: Dictionary = p.cena.ao_escavar(p.doc.pecas, l)
	p.editar(nome, func(): p.doc.mesa.mundo = p.doc.mesa.mundo.merged({"cavas": l}, true); for k in ys: p.doc.pecas[k].y = ys[k])
	ui.atualizar()
# Os retângulos do que está sendo riscado: [x, z, largura, comprimento (0 = raio)].
func _riscado() -> Array:
	if _linha.size() < 4: return []
	var a := Vector2(_linha[0], _linha[1]); var b := Vector2(_linha[2], _linha[3])
	if f == "corredor":      # em L: primeiro anda para o lado em que foi mais longe
		var w := larg * Q; var g := func(v: float) -> float: return roundf((v - w / 2) / Q) * Q + w / 2
		var a2 := Vector2(g.call(a.x), g.call(a.y)); var b2 := Vector2(g.call(b.x), g.call(b.y)); var l := []; var em_x := absf(b2.x - a2.x) >= absf(b2.y - a2.y); var canto := Vector2(b2.x, a2.y) if em_x else Vector2(a2.x, b2.y)
		for s in [[a2, canto], [canto, b2]]: var d: Vector2 = s[1] - s[0]; var m: Vector2 = (s[0] + s[1]) / 2.0; if d.length() > 0.1 or l.is_empty() and s[0] == canto: l.append([m.x, m.y, absf(d.x) + w, absf(d.y) + w])
		return l
	if redonda: var r := maxf(3.0, roundf(a.distance_to(b) / Q) * Q); return [[roundf(a.x / Q) * Q, roundf(a.y / Q) * Q, r, 0.0]]
	if a.distance_to(b) < Q: b = a + Vector2(Q * 3.5, Q * 3.5); a -= Vector2(Q * 0.5, Q * 0.5)      # só um clique: uma sala de 4 por 4
	var mi := (a.min(b) / Q).floor() * Q; var ma := (a.max(b) / Q).ceil() * Q; return [[(mi.x + ma.x) / 2, (mi.y + ma.y) / 2, ma.x - mi.x, ma.y - mi.y]]
func _cava() -> void:
	var l := _cavas().duplicate(true); var novas := _riscado(); if novas.is_empty(): return
	if l.size() + novas.size() > 200: ui.aviso("Este mundo já tem salas demais. Tape alguma antes."); return
	var m: Mundo = p.cena.mundo; var ja := m._cava_em(_linha[0], _linha[1]); var y: float = ja[2] if not ja.is_empty() else m.altura(_linha[0], _linha[1]) - fundo      # começou dentro de uma sala: segue no piso dela
	for q in novas: l.append([q[0], q[1], snappedf(y, 0.01), q[2], q[3], teto])
	_guarda_cavas("Escavar", l)
func _tapa(v: Vector3) -> void:
	var l := _cavas().filter(func(c): return Mundo._fora_cava(c, v.x, v.z) > 0.0); if l.size() != _cavas().size(): _guarda_cavas("Tapar a sala", l)
func _tetos(t: int) -> void: teto = t; _guarda_cavas("Tetos das salas", _cavas().map(func(c): var q: Array = c.duplicate(); q[5] = t; return q))
func _por_gelo(v: Vector3) -> void:
	var i := Prontos.info("pronto:v_" + gelo); if i.is_empty(): return
	var q: Dictionary = p.nova_de(i, "modelo"); q.giro = float(randi() % 24) * 15.0; p._acrescentar(q, Vector3(v.x, 0.0, v.z)); p.cena.atualizar(); ui.atualizar()
# Uma ilha no mar: praia, miolo mais alto e costa recortada.
func _por_ilha(v: Vector3) -> void:
	var c := carta(); var r := raio(); var n := FastNoiseLite.new(); n.seed = randi() % 99999; n.frequency = 0.9 / maxf(r / c.m, 2.0); n.fractal_octaves = 3; var b := maxi(0, Carta.BIOS.find("ilhas")); var alto := 2.2 + r * 0.03
	c.pincel(v.x, v.z, r, func(k, q): var h := lerpf(-5.0, alto, q) + n.get_noise_2d(k % c.n, k / c.n) * (1.5 + alto * 0.7) * minf(1.0, q * 3.0); if h > c.alt[k]: c.alt[k] = h; if h > -1.0: c.bio[k] = b; c.mata[k] = 110)
	_marca(Rect2(v.x - r, v.z - r, r * 2, r * 2), c.m)
# O pincel sobre o chão, e a estrada que está sendo riscada.
func desenhar(s: Control) -> void:
	if not pode() or ui.em_cima() and not _on: return
	var pt = p.no_plano(s.get_viewport().get_mouse_position()); if pt == null: return
	var cor := Tema.OURO_M; var r := alcance()
	ui._circulo(p.cena.no_chao(pt), r, cor if f != "apagar" else Color("ff6a5c"), true)
	if f in ["sala", "corredor"]: _desenha_sala(s); return
	if _linha.size() >= 4:
		var c: Camera3D = p.cam.cam; var l := PackedVector2Array()
		for k in range(0, _linha.size(), 2): var w: Vector3 = p.cena.no_chao(Vector3(_linha[k], 0.3, _linha[k + 1])); if not c.is_position_behind(w): l.append(c.unproject_position(w))
		if l.size() > 1: s.draw_polyline(l, Color(0, 0, 0, 0.6), 7, true); s.draw_polyline(l, cor if f == "estrada" else Color("6ab8ff"), 4, true)
func _desenha_sala(s: Control) -> void:
	var c: Camera3D = p.cam.cam; var y: float = p.cena.mundo.altura(_linha[0], _linha[1]) + 0.1 if _linha.size() >= 4 else 0.0
	for q in _riscado():
		var v := []; if q[3] <= 0.0: for k in 33: v.append(Vector2(q[0], q[1]) + Vector2.from_angle(TAU * k / 32) * q[2])
		else: for k in [[-1, -1], [1, -1], [1, 1], [-1, 1], [-1, -1]]: v.append(Vector2(q[0] + k[0] * q[2] / 2, q[1] + k[1] * q[3] / 2))
		var l := PackedVector2Array(); for o in v: var w := Vector3(o.x, y, o.y); if not c.is_position_behind(w): l.append(c.unproject_position(w))
		if l.size() > 1: s.draw_polyline(l, Color(0, 0, 0, 0.6), 7, true); s.draw_polyline(l, Tema.OURO_M, 3, true)

# ---------------------------------------------------------------- Um país sorteado: terras, climas, rios, cidades e estradas
static func sortear(c: Carta, s: int) -> void:
	var a := FastNoiseLite.new(); a.seed = s; a.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; a.frequency = 0.011; a.fractal_octaves = 5; var b := FastNoiseLite.new(); b.seed = s + 9; b.frequency = 0.016; b.fractal_type = FastNoiseLite.FRACTAL_RIDGED; b.fractal_octaves = 3; var u := FastNoiseLite.new(); u.seed = s + 31; u.frequency = 0.013; u.fractal_octaves = 3
	var n := c.n; var r := RandomNumberGenerator.new(); r.seed = s; var ma := clampf(c.m * 3.2, 18.0, 300.0); var bi := func(x: String) -> int: return Carta.BIOS.find(x)
	for j in n:
		for i in n:
			var k := j * n + i; var v := Vector2(i - n / 2.0, j - n / 2.0) / (n / 2.0); var h := a.get_noise_2d(i, j) * 0.75 + 0.34 - pow(clampf(v.length(), 0, 1.4), 3.0) * 1.05; var se := maxf(0.0, b.get_noise_2d(i, j) * 0.5 + 0.5 - 0.58) * 2.6 * smoothstep(0.12, 0.34, h); c.alt[k] = (h * 26.0 if h < 0.0 else 0.8 + h * 9.0) + se * ma
			var frio := -v.y * 0.75 + u.get_noise_2d(i + 900, j) * 0.5; var um := u.get_noise_2d(i, j); var nb := "campo"
			if se > 0.28: nb = "montanha"
			elif frio > 0.55: nb = "taiga" if um > 0.0 else "tundra"
			elif frio < -0.5: nb = "deserto" if um < 0.12 else "ilhas"
			elif um > 0.16: nb = "floresta"
			elif um < -0.30: nb = "ermo"
			elif h < 0.09 and um > 0.05: nb = "pantano"
			c.bio[k] = bi.call(nb); c.mata[k] = int(clampf(90.0 + um * 190.0, 25.0, 220.0))
	# lugares em terra baixa, longe uns dos outros
	var ps := []; var falta := 14; var nr := RandomNumberGenerator.new(); nr.seed = s + 5; var dist := maxf(n * 0.11, 320.0 / c.m)
	for t in 900:
		if falta == 0: break
		var i := r.randi_range(14, n - 15); var j := r.randi_range(14, n - 15); var h := c.alt[j * n + i]; if h < 1.4 or h > 14.0 or ps.any(func(q): return Vector2(q[0], q[1]).distance_to(Vector2(i, j)) < dist): continue
		ps.append([i, j]); falta -= 1; var t2 = "cidade" if ps.size() <= 4 else ["vila", "vila", "castelo", "masmorra"][r.randi() % 4]; var ra: float = {"cidade": r.randf_range(85, 135), "vila": r.randf_range(36, 54), "castelo": 66.0, "masmorra": 42.0}[t2]
		c.lugares.append({"t": t2, "x": snappedf((i + 0.5) * c.m - c.ox, 1.5), "z": snappedf((j + 0.5) * c.m - c.oz, 1.5), "r": ra, "nome": Plantas.nome(nr), "s": r.randi() % 999999})
	# estradas pelo caminho mais fácil
	var g := AStarGrid2D.new(); var e := 4; g.region = Rect2i(0, 0, n / e, n / e); g.default_compute_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN; g.update()
	for j in n / e: for i in n / e: var h := c.alt[(j * e + 2) * n + i * e + 2]; var q := Vector2i(i, j); if h < 0.6: g.set_point_solid(q)
	else: g.set_point_weight_scale(q, 1.0 + clampf(h / (ma * 0.10), 0.0, 14.0))
	var dentro := [0]; var fora := range(1, ps.size())
	while not fora.is_empty() and not ps.is_empty():
		var me := [INF, 0, 0]; for x in dentro: for y in fora: var d := Vector2(ps[x][0], ps[x][1]).distance_to(Vector2(ps[y][0], ps[y][1])); if d < me[0]: me = [d, x, y]
		dentro.append(me[2]); fora.erase(me[2]); var ca := g.get_id_path(Vector2i(ps[me[1]][0], ps[me[1]][1]) / e, Vector2i(ps[me[2]][0], ps[me[2]][1]) / e); if ca.size() < 2: continue
		var l := [c.lugares[me[1]].x, c.lugares[me[1]].z]; for k in range(1, ca.size() - 1): l.append((ca[k].x * e + 2.5) * c.m - c.ox); l.append((ca[k].y * e + 2.5) * c.m - c.oz)
		l.append_array([c.lugares[me[2]].x, c.lugares[me[2]].z]); c.linhas.append({"t": "estrada", "p": _liso(l), "l": 3.2})
	# rios: da montanha para o mar, sempre descendo
	for t in 60:
		if c.linhas.filter(func(x): return x.t == "rio").size() >= 6: break
		var i := r.randi_range(20, n - 21); var j := r.randi_range(20, n - 21); if c.alt[j * n + i] < ma * 0.28: continue
		var l := []; var q := Vector2i(i, j); var ok := false; var foi := {}
		for k in 160:
			foi[q] = true; l.append_array([(q.x + 0.5) * c.m - c.ox, (q.y + 0.5) * c.m - c.oz]); if c.alt[q.y * n + q.x] < -0.3: ok = true; break
			var melhor := q; var mh := INF
			for dy in range(-2, 3): for dx in range(-2, 3): var z := (q + Vector2i(dx, dy)).clamp(Vector2i.ZERO, Vector2i(n - 1, n - 1)); var h := c.alt[z.y * n + z.x] + (0.0 if absi(dx) + absi(dy) > 1 else 0.4); if not foi.has(z) and h < mh: mh = h; melhor = z
			if melhor == q or mh > c.alt[q.y * n + q.x] + 2.5: break
			q = melhor
		if ok and l.size() >= 16 and not c.lugares.any(func(x): return range(0, l.size(), 2).any(func(k): return Vector2(l[k] - x.x, l[k + 1] - x.z).length() < x.r * 1.3)): c.linhas.append({"t": "rio", "p": _liso(l), "l": clampf(c.m * 0.55, 7.0, 26.0)})
