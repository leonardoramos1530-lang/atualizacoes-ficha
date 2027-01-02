class_name UICombate
extends Node
# A parte de combate da interface: faixa de iniciativa, aba Combate, cartão da decisão aberta no Guia e o que aparece sobre as peças.

var p; var ui: Interface; var c: Combate; var liga: Ligacao
var faixa := PanelContainer.new(); var _cartas := HBoxContainer.new(); var _rol := ScrollContainer.new(); var _rod: Label; var _bts := HBoxContainer.new()
var cartao := PanelContainer.new(); var _corpo := VBoxContainer.new()
var procura := ""; var _sujo := {}; var _quem := ""; var _rolagem := 0
const SIGLAS := ["Força", "Destreza", "Constituição", "Inteligência", "Sabedoria", "Carisma"]

func iniciar() -> void:
	Tema.placa(faixa, 10, 8); ui.meio.add_child(faixa); ui.meio.move_child(faixa, 0); faixa.visible = false
	var h := HBoxContainer.new(); faixa.add_child(h); _rod = Tema.rotulo("", 18, Tema.OURO, "b"); h.add_child(_rod)
	_rol.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _rol.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; _rol.custom_minimum_size.y = 84; h.add_child(_rol); _rol.add_child(_cartas); _cartas.add_theme_constant_override("separation", 6)
	h.add_child(_bts); _bts.alignment = BoxContainer.ALIGNMENT_CENTER
	cartao.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; cartao.add_theme_stylebox_override("panel", Tema.caixa(Tema.JANELA, 16, Tema.OURO, 16, 12)); ui.meio.add_child(cartao); ui.meio.move_child(cartao, ui.barra_uso.get_index()); cartao.add_child(_corpo); cartao.visible = false

func paineis() -> Array: return [faixa, cartao]
func mudou(k: String) -> void:
	for x in {"comb": ["faixa", "aba"], "jan": ["cartao"], "pn": ["aba"], "camp": ["aba"], "mesa": ["aba", "faixa"], "area": ["cartao", "aba"]}.get(k, ["faixa", "aba", "cartao"]): _sujo[x] = true
	set_process(true)

# Refaz só com o mouse solto e sem ninguém escrevendo: o botão não some debaixo do clique.
func _process(_dt: float) -> void:
	if _sujo.is_empty(): return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): return
	var f := get_viewport().gui_get_focus_owner()
	if _sujo.has("faixa"): _sujo.erase("faixa"); _m_faixa()
	if _sujo.has("cartao") and not (f is LineEdit and cartao.is_ancestor_of(f)): _sujo.erase("cartao"); _m_cartao()
	if _sujo.has("aba") and not (f is LineEdit and ui.corpo.is_ancestor_of(f)):
		_sujo.erase("aba")
		if ui.aba == "comb" and ui.dir.visible: var r: int = ui.rol.scroll_vertical; ui._montar(); await get_tree().process_frame; ui.rol.scroll_vertical = r

func limpar(n: Node) -> void: for x in n.get_children(): n.remove_child(x); x.queue_free()
func mandar(d: Dictionary) -> void: liga.mandar(d)
static func num(v) -> String: return str(int(round(float(v))))
func quebra(t: String, tam := 15, cor = null, f := "r") -> Label: return Tema.quebra(t, tam, cor, f)
func fluxo() -> HFlowContainer: var h := HFlowContainer.new(); h.add_theme_constant_override("h_separation", 6); h.add_theme_constant_override("v_separation", 6); return h
func bt(t: String, f: Callable, forte := false, dica := "", ic := "") -> Button:
	var b := Tema.botao(t, f, forte, dica, ic); b.add_theme_font_size_override("font_size", 15); return b
# Barra de vida com o número dentro (ou só a barra, quando fina).
func vida(x: Dictionary, alto: int, texto := true) -> ProgressBar:
	var q := float(x.pv) / maxf(1, x.pvm); var b := ProgressBar.new(); b.show_percentage = false; b.custom_minimum_size.y = alto; b.max_value = maxf(1, x.pvm); b.value = x.pv; b.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_theme_stylebox_override("background", Tema.caixa(Tema.CAMPO, alto / 2, Color.TRANSPARENT, 0, 0)); b.add_theme_stylebox_override("fill", Tema.caixa(cor_vida(q).darkened(0.45) if texto else cor_vida(q), alto / 2, Color.TRANSPARENT, 0, 0))
	if texto: var l := Tema.rotulo("Vida %s de %s" % [num(x.pv), num(x.pvm)] + (", mais %s temporários" % num(x.pvt) if int(x.get("pvt", 0)) > 0 else ""), 16, Tema.TINTA if not Tema.ESCURO else Color.WHITE, "b"); l.set_anchors_preset(Control.PRESET_FULL_RECT); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.add_theme_constant_override("outline_size", 5); l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75) if Tema.ESCURO else Color(1, 1, 1, 0.8)); b.add_child(l)
	return b
func foto(x: Dictionary) -> Texture2D:
	var id := c.peca_de(x.u)      # quem tem token ou modelo na mesa aparece com ele
	if id != "" and p.doc.pecas[id].item != "":
		var t: Texture2D = ui._foto(p.doc.pecas[id].item)
		if t != null: return t
	return Combate.foto_de(c.pj(x.fic).get("ft", "") if x.tp == "pj" else str(x.get("ft", "")))
static func cor_vida(q: float) -> Color: return Color("5fcf7c") if q > 0.5 else (Color("f0c060") if q > 0.25 else Color("ff6a5c"))

# ---------------------------------------------------------------- Iniciativa
func _m_faixa() -> void:
	limpar(_cartas); limpar(_bts); var l := c.lista(); var jg: bool = p.rede.sou_jogador(); faixa.visible = (liga.on or jg) and not l.is_empty() and ui._ver("iniciativa")
	if not faixa.visible: return
	var rec: bool = ui.recolhido("iniciativa"); _rol.visible = not rec; faixa.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if rec else Control.SIZE_FILL
	_rod.text = "Rodada\n%d" % c.rodada() if c.rodada() > 0 else "Antes do\ncombate"
	if rec: var na: Array = l.filter(func(x): return x.u == c.vez()); _rod.text = ("Rodada %d" % c.rodada() if c.rodada() > 0 else "Antes do combate") + (": " + str(na[0].n).left(28) if not na.is_empty() else "")
	_rod.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; var alvo: Control = null
	for x in l:
		var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; var ft := foto(x); b.custom_minimum_size = Vector2(172 if ft else 128, 72); var e: bool = x.u == c.vez(); b.add_theme_stylebox_override("normal", Tema.caixa(Tema.DESTAQUE if e else Tema.CARTAO, 12, Tema.OURO if e else (Color("5a8fd0") if x.tp == "pj" else Tema.SUTIL)))
		if ft: var r = ui.retrato(ft, 52); r.position = Vector2(7, 10); r.size = Vector2(52, 52); r.modulate.a = 0.45 if x.cx else 1.0; b.add_child(r)
		var v := VBoxContainer.new(); v.set_anchors_preset(Control.PRESET_FULL_RECT); v.offset_left = 64 if ft else 7; v.offset_right = -7; v.offset_top = 4; v.offset_bottom = -6; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_theme_constant_override("separation", 2); b.add_child(v)
		var n := quebra(x.n, 14, Tema.NO_DESTAQUE if e else (Tema.TINTA if not x.cx else Tema.SUAVE), "b"); n.max_lines_visible = 2; n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; n.size_flags_vertical = Control.SIZE_EXPAND_FILL; n.mouse_filter = Control.MOUSE_FILTER_IGNORE; n.add_theme_constant_override("line_spacing", -3); v.add_child(n)
		if x.tp != "covil" and not x.get("sv", false): v.add_child(vida(x, 7, false))
		b.tooltip_text = "%s\nIniciativa: %s%s%s" % [x.n, "falta rolar" if x.falta else num(x.ini), "" if x.tp == "covil" or x.get("sv", false) else "\nVida: %s de %s" % [num(x.pv), num(x.pvm)], ("\n" + ", ".join(PackedStringArray(x.cd))) if not x.cd.is_empty() else ""]
		b.pressed.connect(_ver.bind(x.u)); b.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT: _menu(x))
		_cartas.add_child(b)
		if e: alvo = b
	if jg: pass
	elif c.rodada() > 0:
		if int(c.comb().volta) == 1: _bts.add_child(bt("Voltar", func(): mandar({"c": "volta"}), false, "Volta para o turno anterior", "voltar"))
		_bts.add_child(bt("Passar a vez", func(): mandar({"c": "passa"}), true, "", "passar"))
	else: _bts.add_child(bt("Começar", func(): mandar({"c": "comecar"}), true, "", "espada"))
	_bts.add_child(ui.leve("abaixo" if rec else "acima", "Mostrar a iniciativa" if rec else "Recolher a iniciativa", func(): Dados.cfg.min.iniciativa = not rec; Dados.salvar_cfg(); mudou("comb"), 32))
	for b in _bts.get_children(): b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for k in 3: await get_tree().process_frame
	if is_instance_valid(alvo):
		var quer: float = alvo.position.x - _rol.size.x / 2 + alvo.size.x / 2; var x0 := 0.0      # para sempre no começo de um cartão
		for b in _cartas.get_children(): if b.position.x <= quer: x0 = b.position.x
		_rol.scroll_horizontal = int(x0)
func ver(u: String) -> void:
	if p.rede.sou_jogador(): return
	_quem = u; c.escolheu(); ui.ir("comb")
func _ver(u: String) -> void:
	if c.mirando(): c.mirar(u); return
	var id := c.peca_de(u)
	if id != "": p.escolher([id]); c.olhar(id)
	else:
		if c.por_uid[u].tp != "covil": ui.aviso("%s ainda não está na mesa." % c.por_uid[u].n)
		p.escolher([]); _quem = u; c.escolheu()
	if not p.rede.sou_jogador(): ui.ir("comb")
func _menu(x: Dictionary) -> void:
	if p.rede.sou_jogador(): return
	ui._abrir_menu([["Dar a vez", func(): mandar({"c": "dar", "u": x.u}), "passar"], ["Mudar a iniciativa", func(): ui.pedir_texto("Iniciativa de " + x.n, num(x.ini), func(t): if t.is_valid_int(): mandar({"c": "ini", "u": x.u, "v": int(t)})), "desenhar"], [], ["Tirar do combate", func(): mandar({"c": "tirar", "u": x.u}), "lixo"]], ui.get_global_mouse_position())

# ---------------------------------------------------------------- Aba Combate
func montar(v: VBoxContainer) -> void:
	if not liga.on:
		v.add_child(ui.vazia("guia", "Sem ligação com o Guia", "Abra o Guia do Mestre %s e clique em Tabuleiro 3D." % Atualiza.NOME)); return
	var ids: Array = p.sel
	if ids.size() == 1 and c.uid_de(ids[0]) != "": _combatente(v, c.de(ids[0]), ids[0]); return
	if not ids.is_empty(): _fora(v, ids); return
	if c.por_uid.has(_quem) and c.peca_de(_quem) == "": _combatente(v, c.por_uid[_quem], ""); return
	_geral(v)

func _titulo(v: Node, t: String, d := "") -> void:
	if v.get_child_count() > 0: v.add_child(HSeparator.new())
	var h := HBoxContainer.new(); var a := quebra(t, 17, Tema.OURO, "b"); h.add_child(a); v.add_child(h)
	if d != "": var b := Tema.rotulo(d, 14, Tema.SUAVE); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(b)

func _geral(v: VBoxContainer) -> void:
	v.add_child(quebra(str(liga.parte("camp").get("n", "")), 19, Tema.TINTA, "b")); var falta := c.sem_peca().size(); var h := fluxo()
	if falta > 0: h.add_child(bt("Trazer %d para a mesa" % falta, func(): c.trazer(), true, "Quem está no combate do Guia e ainda não tem peça", "mais"))
	if int(c.comb().get("falta", 0)) > 0: h.add_child(bt("Rolar as iniciativas que faltam", func(): mandar({"c": "faltam"})))
	if not c.lista().is_empty(): h.add_child(bt("Área no mapa", func(): c.comecar_area("esfera", 6.0, "livre"), false, "Marca uma área e pede a salvaguarda de quem está dentro", "area"))
	if int(c.comb().get("desf", 0)) == 1: h.add_child(bt("Desfazer no combate", func(): mandar({"c": "desfaz"}), false, "Vida, condições e turnos. As peças têm o Desfazer de cima", "desfazer"))
	if c.rodada() > 0: h.add_child(bt("Finalizar combate", func(): mandar({"c": "fim"})))
	if h.get_child_count() > 0: v.add_child(h)
	var tr := Tema.liga(Dados.cfg.travar, func(k): Dados.cfg.travar = k; Dados.salvar_cfg()); tr.text = "Travar no deslocamento"; tr.tooltip_text = "Ligado: quem passa do deslocamento volta para o lugar"; tr.add_theme_font_size_override("font_size", 15); v.add_child(tr)
	_titulo(v, "Grupo"); var pjs: Array = liga.parte("camp").get("pj", [])
	if pjs.is_empty(): v.add_child(quebra("Esta campanha ainda não tem personagens."))
	for x in pjs:
		var na := c.lista().filter(func(k): return k.tp == "pj" and k.fic == x.a); var at: Dictionary = na[0] if not na.is_empty() else x      # em combate vale a vida do combate
		_linha_por(v, x.n, "Vida %s de %s, CA %s" % [num(at.pv), num(at.pvm), num(at.ca)], func(): c.por_pj(x.a), p.doc.pecas.values().any(func(q): return q.vinculo.get("k", "") == "pj" and q.vinculo.id == x.a), Combate.foto_de(x.ft))
	_titulo(v, "Criaturas"); var e := LineEdit.new(); e.name = "procura"; e.placeholder_text = "Nome da criatura"; e.text = procura; e.clear_button_enabled = true; v.add_child(e); var l := VBoxContainer.new(); v.add_child(l)
	e.text_changed.connect(func(t): procura = t; _criaturas(l)); e.text_submitted.connect(func(_t): e.release_focus()); _criaturas(l)
static func normal(t: String) -> String:
	var s := t.to_lower()
	for k in [["áàâãä", "a"], ["éèêë", "e"], ["íìîï", "i"], ["óòôõö", "o"], ["úùûü", "u"], ["ç", "c"]]:
		for x in k[0]: s = s.replace(x, k[1])
	return s
func _criaturas(l: VBoxContainer) -> void:
	limpar(l); var t := normal(procura.strip_edges()); var n := 0
	if t.length() < 2: return
	for passo in 2:
		for x in liga.parte("camp").get("best", []):
			var i := normal(x[0]).find(t)
			if i < 0 or (i == 0) != (passo == 0): continue
			n += 1
			if n > 12: l.add_child(quebra("Escreva mais letras para ver as outras.")); return
			_linha_por(l, x[0], "%s, ND %s" % [x[3], x[2]], func(): c.por_criatura(x[0]), false)
	if n == 0: l.add_child(quebra("Nenhuma criatura com esse nome."))
func _linha_por(v: Node, nome: String, sub: String, f: Callable, ja: bool, ft: Texture2D = null) -> void:
	var cx := PanelContainer.new(); cx.add_theme_stylebox_override("panel", Tema.caixa(Tema.CARTAO, 11, Tema.LINHA, 9, 7)); v.add_child(cx); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 9); cx.add_child(h)
	if ft: h.add_child(ui.retrato(ft, 40))
	var t := VBoxContainer.new(); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; t.add_theme_constant_override("separation", 0); h.add_child(t); t.add_child(quebra(nome, 16, Tema.TINTA, "b")); t.add_child(quebra(sub, 14))
	var b := bt("Ver" if ja else "Pôr", f, not ja, "Mostra a peça" if ja else "Põe na mesa"); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(b)

func _fora(v: VBoxContainer, ids: Array) -> void:
	var lg := ids.filter(func(i): return not p.doc.pecas[i].vinculo.is_empty() and c.uid_de(i) == ""); var um: Dictionary = p.doc.pecas[ids[0]]
	v.add_child(quebra(um.nome if ids.size() == 1 else "%d peças escolhidas" % ids.size(), 18, Tema.TINTA, "b"))
	if not lg.is_empty(): v.add_child(bt("Entrar no combate" if lg.size() == 1 else "Pôr %d no combate" % lg.size(), func(): c.entrar(lg), true, "", "espada")); v.add_child(bt("Trocar a aparência", func(): escolher_modelo(lg), false, "", "partes"))
	if ids.size() == 1:
		if um.vinculo.is_empty(): v.add_child(quebra("Esta peça ainda não tem ficha.", 15))
		_ligar(v, ids)
	if not um.vinculo.is_empty(): v.add_child(bt("Desligar da ficha", func(): c.desligar(ids), false, "", "link"))
func _ligar(v: VBoxContainer, ids: Array) -> void:
	_titulo(v, "Ligar a uma ficha"); var h := fluxo(); v.add_child(h)
	for x in liga.parte("camp").get("pj", []): h.add_child(bt(x.n, func(): c.ligar(ids, {"k": "pj", "id": x.a}, x.n, 1.0)))
	var e := LineEdit.new(); e.placeholder_text = "Nome da criatura"; e.text = procura; v.add_child(e); var l := VBoxContainer.new(); v.add_child(l)
	var f := func():
		limpar(l); var t := normal(procura.strip_edges()); var n := 0
		if t.length() < 2: return
		for x in liga.parte("camp").get("best", []):
			if not normal(x[0]).contains(t): continue
			n += 1
			if n > 8: break
			l.add_child(bt(x[0], func(): c.ligar(ids, {"k": "mon", "id": x[0], "u": ""}, x[0], x[1])))
	e.text_changed.connect(func(t): procura = t; f.call()); e.text_submitted.connect(func(_t): e.release_focus()); f.call()
func escolher_modelo(ids: Array) -> void:
	var v = ui.abrir_janela("Trocar a aparência", 700); var ms := Dados.itens().filter(func(i): return i.tipo in ["modelo", "token"])
	if ms.is_empty(): v.add_child(ui.vazia("biblioteca", "Biblioteca vazia", "Arraste um modelo 3D para a mesa ou crie um token.")); return
	var r := ScrollContainer.new(); r.custom_minimum_size.y = 420; r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(r); var g := GridContainer.new(); g.columns = 5; r.add_child(g)
	for i in ms:
		var b := Button.new(); b.custom_minimum_size = Vector2(122, 140); b.focus_mode = Control.FOCUS_NONE; b.icon = ui._foto(i.id); b.expand_icon = true; b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP; b.text = i.nome; b.clip_text = true; b.tooltip_text = i.nome; b.pressed.connect(func(): ui.fechar(); c.trocar_modelo(ids, i)); g.add_child(b)

func _combatente(v: VBoxContainer, x: Dictionary, id: String) -> void:
	if id == "": v.add_child(bt("Voltar", func(): _quem = ""; c.escolheu(); mudou("mesa")))
	var cb := HBoxContainer.new(); cb.add_theme_constant_override("separation", 11); v.add_child(cb); var ft := foto(x)
	if ft: cb.add_child(ui.retrato(ft, 58))
	var tx := VBoxContainer.new(); tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL; tx.alignment = BoxContainer.ALIGNMENT_CENTER; tx.add_theme_constant_override("separation", 0); cb.add_child(tx); tx.add_child(quebra(x.n, 19, Tema.TINTA, "b"))
	if x.tp != "covil":
		tx.add_child(quebra("CA %s. Iniciativa %s." % [num(x.ca), "falta rolar" if x.falta else num(x.ini)], 15)); v.add_child(vida(x, 28))
		if c.rodada() > 0: v.add_child(quebra("Deslocamento: restam %s." % Malha.texto(maxf(0, float(x.m) - float(x.mg)) / 1.5), 15, Tema.TINTA))
		if x.conc != "": v.add_child(quebra("Concentrando em %s." % x.conc, 15, Tema.OURO))
		var h := HBoxContainer.new(); v.add_child(h); var e := LineEdit.new(); e.name = "valor"; e.placeholder_text = "Valor"; e.max_length = 4; e.custom_minimum_size.x = 72; h.add_child(e)
		var f := fluxo(); v.add_child(f)
		for k in [["Dano", 1, 0], ["Cura", -1, 0], ["Vida temporária", 1, 1]]:
			var b := bt(k[0], func():
				var n := e.text.to_int(); e.release_focus()
				if n > 0: mandar({"c": "vida", "u": x.u, "v": n * k[1], "temp": k[2]}); e.text = ""); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; (f if k[2] == 1 else h).add_child(b)
		for n in x.cd: f.add_child(bt(n, func(): mandar({"c": "cond", "u": x.u, "n": n}), true, "Clique para tirar"))
		f.add_child(bt("Pôr condição", func(): ui._abrir_menu(liga.parte("camp").get("cds", []).filter(func(n): return not n in x.cd).map(func(n): return [n, func(): mandar({"c": "cond", "u": x.u, "n": n})]), ui.get_global_mouse_position())))
	if x.tp == "pj":
		var fic := c.pj(x.fic); _titulo(v, "Ataques", "rola na ficha")
		for a in fic.get("at", []): v.add_child(quebra("%s: %s para acertar, %s" % [a[0], a[1], a[2]], 15, Tema.TINTA))
	else: _painel(v, x)
	_titulo(v, "Mais"); var m := fluxo(); v.add_child(m)
	if c.rodada() > 0 and x.u != c.vez(): m.add_child(bt("Dar a vez", func(): mandar({"c": "dar", "u": x.u}), false, "", "passar"))
	if id != "" and x.tp != "covil":
		m.add_child(bt("Trocar a aparência", func(): escolher_modelo([id]), false, "", "partes"))
		if c.rodada() > 0 and float(x.mg) > 0: m.add_child(bt("Zerar o que andou", func(): mandar({"c": "andou", "u": x.u, "m": -float(x.mg)})))
	m.add_child(bt("Tirar do combate", func(): mandar({"c": "tirar", "u": x.u}), false, "", "fechar"))

# As linhas do painel de combate do Guia, com os mesmos comandos.
func pn(cmd: String) -> void: if cmd != "": mandar({"c": "pn", "v": cmd})
func _painel(v: VBoxContainer, x: Dictionary) -> void:
	var d = liga.parte("pn")
	if d.get("u", "") != x.u: v.add_child(quebra("Buscando as ações…")); return
	if x.tp != "covil": _titulo(v, "Neste turno"); var g := HBoxContainer.new(); v.add_child(g); for k in [["Ação", d.ac], ["Bônus", d.bo], ["Reação", d.re]]: _gasto(g, k[0], k[1])
	var pg: Dictionary = d.p; var ab := fluxo(); var aba := str(pg.get("aba", ""))
	if pg.has("fol"):
		var h := HBoxContainer.new(); v.add_child(h); h.add_child(quebra(str(pg.get("tit", "")), 17, Tema.OURO, "b")); h.add_child(bt("Voltar", func(): pn("fol-")))
	else:
		if aba in ["luta", "mesa", "vida"]: pn("aba:agir"); return
		for a in pg.get("abas", []):
			if a[0] in ["luta", "mesa", "vida"]: continue
			var b := bt(a[1], func(): pn("aba:" + a[0])); b.toggle_mode = true; b.set_pressed_no_signal(a[0] == aba); ab.add_child(b)
		v.add_child(ab)
	if pg.get("ent") is Dictionary:
		var e := LineEdit.new(); e.text = str(pg.ent.get("v", "")); e.placeholder_text = str(pg.ent.get("ph", "")); v.add_child(e); var cm := str(pg.ent.get("cmd", ""))
		e.text_submitted.connect(func(t): e.release_focus(); pn(cm + t))
	for l in pg.get("l", []): _pn_linha(v, l)
	if pg.get("b") is Array: _botoes(v, pg.b)
func _gasto(g: Node, t: String, q: Array) -> void:
	var b := PanelContainer.new(); var tem := float(q[0]) > 0; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.add_theme_stylebox_override("panel", Tema.caixa(Tema.CARTAO, 10, Tema.VERDE if tem else Tema.LINHA, 6, 5)); g.add_child(b); var l := Tema.rotulo("%s\n%s" % [t, "pronta" if tem else ("não tem" if float(q[1]) == 0 else "usada")], 14, Tema.TINTA if tem else Tema.SUAVE); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.add_child(l)
func _botoes(v: Node, l: Array) -> void:
	var f := fluxo(); v.add_child(f)
	for b in l:
		if str(b[1]) in ["fquem", "fixo", "desfaz"]: continue
		var cr := str(b[2]) if b.size() > 2 else ""; var x := bt(str(b[0]), func(): pn(str(b[1])), cr in ["v", "r", "o", "g"], str(b[3]) if b.size() > 3 else "")
		x.disabled = cr == "-"; f.add_child(x)
func _pn_linha(v: Node, l: Dictionary) -> void:
	match str(l.get("k", "")):
		"t": _titulo(v, str(l.x), str(l.get("v", "")))
		"x": v.add_child(quebra(str(l.x), 15, Tema.TINTA))
		"b", "e": _botoes(v, l.b)
		"a": _botoes(v, l.l)
		"o":
			for o in l.l:
				var h := HBoxContainer.new(); v.add_child(h); h.add_child(quebra("%s: %s de %s" % [o[0], num(o[1]), num(o[2])], 15, Tema.TINTA)); h.add_child(bt("Gastar", func(): pn(str(o[3])))); h.add_child(bt("Devolver", func(): pn(str(o[4]))))
		"g":
			var f := fluxo(); v.add_child(f)
			for o in l.l: f.add_child(bt("%s %s" % [o[0], o[1]], func(): pn(str(o[2])), false, str(o[5]) if o.size() > 5 else ""))
		"n": pass
		_:
			if not l.has("x"): return
			var cx := PanelContainer.new(); cx.add_theme_stylebox_override("panel", Tema.caixa(Tema.CARTAO, 11, Tema.OURO if l.has("on") else Tema.LINHA, 11, 8)); v.add_child(cx); var q := VBoxContainer.new(); q.add_theme_constant_override("separation", 3); cx.add_child(q); var h := HBoxContainer.new(); q.add_child(h); h.add_child(quebra(str(l.x), 16, Tema.TINTA, "b"))
			if str(l.get("v", "")) != "": var n := Tema.rotulo(str(l.v), 16, Tema.OURO, "b"); n.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; h.add_child(n)
			if str(l.get("s", "")) != "": q.add_child(quebra(str(l.s), 14))
			if l.get("p") is Array: q.add_child(quebra("Restam %s de %s" % [num(l.p[0]), num(l.p[1])], 14, Tema.OURO))
			var bs: Array = l.get("b", []).duplicate(); var cm := str(l.get("c", ""))
			if cm != "": bs.append(["Ler", cm, "", str(l.get("d", ""))])
			if not bs.is_empty(): _botoes(q, bs)

# ---------------------------------------------------------------- O que o Guia está esperando
func _m_cartao() -> void:
	limpar(_corpo); var j := c.jan(); var k := str(j.get("k", "")); cartao.visible = liga.on and (k != "" or not c.area.is_empty()); cartao.custom_minimum_size.x = minf(640, ui._cabe())
	if cartao.visible:
		if c.marcando() and k in ["", "salva"]: _c_area()
		else:
			match k:
				"conf": _c_conf(j)
				"mira": _c_mira(j)
				"lote": _c_lote(j)
				"salva": _c_salva(j)
				"outra": _cab("Continue no Guia do Mestre", ""); _pe([["Fechar a janela", func(): mandar({"c": "fechar"})], ["Mostrar o Guia", func(): mandar({"c": "frente"}), true]])
				"": _c_area()
	ui._arrumar()
func _cab(t: String, s := "") -> void:
	_corpo.add_child(quebra(t.replace(" — ", ": "), 18, Tema.TINTA, "b"))
	if s != "": _corpo.add_child(quebra(s, 15))
func _pe(l: Array) -> void:
	var h := fluxo(); h.alignment = FlowContainer.ALIGNMENT_END; _corpo.add_child(h)
	for b in l: h.add_child(bt(b[0], b[1], b.size() > 2 and b[2], b[3] if b.size() > 3 else ""))
func _rolavel(n: int, alt: int, cabem: int) -> VBoxContainer:
	var r := ScrollContainer.new(); r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; r.custom_minimum_size.y = mini(n, cabem) * alt; _corpo.add_child(r); var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 6); r.add_child(v); return v
func _cabem(alt: int) -> int: return maxi(1, int((ui.size.y - 480) / alt))

func _c_conf(j: Dictionary) -> void:
	_cab(j.tit, j.x); var l := [["Cancelar", func(): mandar({"c": "conf", "v": "nao"})]]
	if j.alt != "": l.append([j.alt, func(): mandar({"c": "conf", "v": "alt"})])
	l.append([j.ok, func(): mandar({"c": "conf", "v": "ok"}), true]); _pe(l)
func _c_mira(j: Dictionary) -> void:
	if int(j.esp) == 1: _cab(j.tit, "Esperando a confirmação da vantagem."); return
	var a := Combate.alcances(str(j.alc)); var s := "Clique no alvo."
	if a[0] > 0: s += " Alcance: %s%s." % [Malha.texto(a[0] / 1.5), (", longe até %s" % Malha.texto(a[1] / 1.5)) if a[1] > a[0] else ""]
	_cab(j.tit, s); var lg := []
	for u in j.al:
		var id := c.peca_de(u)
		if id != "" and c.situacao(id) == 1: lg.append(c.por_uid[u].n)
	if not lg.is_empty(): _corpo.add_child(quebra("Longe, com desvantagem pela regra: %s." % ", ".join(PackedStringArray(lg)), 15, Tema.OURO))
	var fora: Array = j.al.filter(func(u): return c.peca_de(u) == "" and c.por_uid.has(u))
	if not fora.is_empty():
		var f := fluxo(); _corpo.add_child(f)
		for u in fora: f.add_child(bt(c.por_uid[u].n, func(): c.mirar(u), false, "Ainda não está na mesa"))
	var h := HBoxContainer.new(); _corpo.add_child(h)
	for o in [["Desvantagem", -1], ["O que a ficha manda", 0], ["Vantagem", 1]]: var b := Tema.chave(o[0], func(): c.mv = o[1]; mudou("jan")); b.set_pressed_no_signal(c.mv == o[1]); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b)
	_pe([["Cancelar", func(): c.mirar("mira_nao")], ["Rolar sem alvo", func(): c.mirar("mira_sem")]])
func _numero(v: int, f: Callable) -> LineEdit:
	var e := LineEdit.new(); e.text = str(v); e.max_length = 4; e.custom_minimum_size.x = 62; e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var ok := func(): if e.text.is_valid_int() and e.text.to_int() != v: f.call(e.text.to_int())
	e.text_submitted.connect(func(_t): e.release_focus()); e.focus_exited.connect(func(): ok.call()); return e
func _dupla(h: Node, a: String, b: String, primeiro: bool, f: Callable) -> void:
	for o in [[a, true], [b, false]]: var x := Tema.chave(o[0], func(): f.call(1 if o[1] else 0)); x.set_pressed_no_signal(primeiro == o[1]); h.add_child(x)
func _c_lote(j: Dictionary) -> void:
	var sub := ("Dano: %s%s." % [num(j.v), " de " + j.tp if j.tp != "" else ""]) if float(j.v) > 0 else ""
	if int(j.cr) == 1: sub = "Acerto crítico. " + sub
	if int(j.qt) > 1: sub += " Mais %d na fila." % (int(j.qt) - 1)
	_cab(j.tit, sub.strip_edges()); var v := _rolavel(j.l.size(), 78, _cabem(78)); var n := 0; var ped := func(d: Dictionary): mandar(d.merged({"c": "lote", "id": j.id}))
	for x in j.l:
		var i := n; n += 1; var q := VBoxContainer.new(); q.add_theme_constant_override("separation", 4); v.add_child(q); var h := HBoxContainer.new(); q.add_child(h); h.add_child(quebra(x.n, 17, Tema.TINTA, "b"))
		if int(x.on) == 0 and int(x.rl) == 0:
			if int(j.tem) == 1: _dupla(h, "Falhou" if int(j.sv) == 1 else "Acertou", "Passou" if int(j.sv) == 1 else "Errou", int(x.pg) == 1, func(k): ped.call({"op": "pega", "i": i, "v": k}))
			if float(j.v) > 0: h.add_child(Tema.rotulo("Dano", 15, Tema.SUAVE)); h.add_child(_numero(int(x.v), func(k): ped.call({"op": "valor", "i": i, "v": k})))
		q.add_child(quebra(x.x, 15, Tema.TINTA))
	if j.rot != "": _pe([["Descartar", func(): ped.call({"op": "fechar"})], [j.rot, func(): ped.call({"op": "aplicar"}), true]])
	else: _pe([["Pronto", func(): ped.call({"op": "fechar"}), true]])
func _c_salva(j: Dictionary) -> void:
	var sg := func(op: String, v = null, mais := {}): mandar({"c": "sg", "op": op, "v": v}.merged(mais))
	_cab(j.tit if j.tit != "" else "Salvaguarda contra " + c.por_uid.get(j.de, {"n": "a área"}).n)
	if not j.ops.is_empty():
		var o := OptionButton.new(); o.focus_mode = Control.FOCUS_NONE
		for x in j.ops: o.add_item(x)
		o.selected = int(j.op); o.item_selected.connect(func(i): sg.call("op", i)); _corpo.add_child(o)
	var h := fluxo(); _corpo.add_child(h); var a := OptionButton.new(); a.focus_mode = Control.FOCUS_NONE
	for x in SIGLAS: a.add_item(x)
	a.selected = int(j.atr); a.item_selected.connect(func(i): sg.call("atr", i)); h.add_child(a); h.add_child(Tema.rotulo("CD", 15, Tema.SUAVE)); h.add_child(_numero(int(j.cd), func(v): sg.call("cd", v))); h.add_child(Tema.rotulo("Dano", 15, Tema.SUAVE))
	var d := LineEdit.new(); d.text = str(j.dn); d.placeholder_text = "8d6 fogo"; d.custom_minimum_size.x = 150; d.text_submitted.connect(func(_t): d.release_focus()); d.focus_exited.connect(func(): if d.text != str(j.dn): sg.call("dano", d.text)); h.add_child(d)
	var m := Tema.chave("Metade se passar", func(): sg.call("met", 0 if int(j.met) == 1 else 1)); m.set_pressed_no_signal(int(j.met) == 1); h.add_child(m)
	h.add_child(bt("Condição: %s" % (j.cond if j.cond != "" else "nenhuma"), func(): ui._abrir_menu([["Nenhuma", func(): sg.call("cond", "")]] + liga.parte("camp").get("cds", []).map(func(n): return [n, func(): sg.call("cond", n)]), ui.get_global_mouse_position()), false, "O que acontece com quem falhar"))
	for x in _corpo.find_children("*", "Label", true, false): if x.get_parent() == h: x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if j.res.is_empty():
		var f := fluxo(); _corpo.add_child(f)
		for x in j.l: var b := Tema.chave(x[1], func(): sg.call("alvos", null, {"al": j.al.filter(func(k): return k != x[0]) if x[0] in j.al else j.al + [x[0]]})); b.set_pressed_no_signal(x[0] in j.al); f.add_child(b)
	else:
		if float(j.tot) > 0: _corpo.add_child(quebra("Dano rolado: %s." % num(j.tot), 16, Tema.OURO, "b"))
		var v := _rolavel(j.res.size(), 44, _cabem(60))
		for x in j.res:
			var q := HBoxContainer.new(); v.add_child(q); q.add_child(quebra("%s: %s%s" % [x.n, str(x.x).left(1).to_lower() + str(x.x).substr(1), (("" if str(x.x).ends_with("?") else ".") + " Sofre %s." % num(x.v)) if float(j.tot) > 0 and int(x.on) == 0 else ""], 15, Tema.TINTA))
			if int(x.on) == 0: _dupla(q, "Passou", "Falhou", int(x.ps) == 1, func(k): sg.call("passou", k, {"u2": x.u}))
	var l := [["Cancelar" if j.res.is_empty() else "Fechar", func(): c.parar_area(); sg.call("fechar")], ["Marcar no mapa", func(): var ar := Combate.ler_area(j.tx); c.comecar_area(ar.get("forma", "esfera"), ar.get("tam", 6.0), "salva", c.peca_de(j.de))]]
	if int(j.ng) > 0: l.append(["Rolar para %d" % int(j.ng), func(): sg.call("rolar"), int(j.pode) == 0])
	if int(j.pode) == 1: l.append(["Aplicar", func(): c.parar_area(); sg.call("aplicar"), true])
	_pe(l)
func _c_area() -> void:
	var a := c.area
	if a.is_empty(): return
	_cab("Área no mapa", ("Clique de onde ela sai." if c.dirigida() and a.quem == "" and a.de == null else "Aponte e clique para marcar.") if not a.fixa else "")
	var h := HBoxContainer.new(); _corpo.add_child(h)
	for f in Combate.FORMAS: var b := Tema.chave(f[1], func(): a.forma = f[0]; a.de = null; c.pintar(); mudou("area")); b.set_pressed_no_signal(a.forma == f[0]); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b)
	var t := HBoxContainer.new(); _corpo.add_child(t); t.add_child(bt("Menor", func(): a.tam = maxf(1.5, a.tam - 1.5); c.pintar(); mudou("area"))); var l := quebra("%s: %s" % [{"esfera": "Raio", "cubo": "Lado"}.get(a.forma, "Comprimento"), Malha.texto(a.tam / 1.5)], 17, Tema.TINTA, "b"); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; t.add_child(l); t.add_child(bt("Maior", func(): a.tam = minf(90, a.tam + 1.5); c.pintar(); mudou("area")))
	_pe([["Cancelar", func(): c.parar_area()]])

# ---------------------------------------------------------------- Por cima das peças: vida e condições
func desenhar(s: Control) -> void:
	var cam: Camera3D = p.cam.cam; var f := Tema.fonte("b"); var em: String = p.sobre_peca; var ids: Array = p.doc.pecas.keys(); var usados := []; var textos := []
	ids.sort_custom(func(a, b): return int(a in p.sel or a == em) > int(b in p.sel or b == em))
	for id in ids:
		var x := c.de(id)
		var q: Dictionary = p.doc.pecas[id]; var luta: bool = not x.is_empty() and Dados.cfg.vida
		if not p.cena.nos.has(id) or not p.cena.nos[id].visible or not luta and (not q.mostra_nome or q.nome == ""): continue
		var b: Vector3 = p.cena.no_chao(Vector3(q.x, q.y + 0.05, q.z))
		if cam.is_position_behind(b): continue
		var lado: float = q.tamanho * 0.75; var dr: Vector3 = cam.global_transform.basis.x; var ea := cam.unproject_position(b - dr * lado); var eb := cam.unproject_position(b + dr * lado); var w := clampf(ea.distance_to(eb) * 0.86, 30, 150)
		var frente := cam.global_transform.basis.z; frente.y = 0
		if frente.length() < 0.05: frente = -cam.global_transform.basis.y; frente.y = 0
		var o := cam.unproject_position(b + frente.normalized() * lado * 0.95) - Vector2(w / 2, 0)
		if not luta: textos.append([o + Vector2(w / 2, 4), [q.nome]]); continue
		if x.get("sv", false): textos.append([o + Vector2(w / 2, 4), ([q.nome] if q.nome != "" else []) + (["Fora de combate"] if x.cx else x.cd)]); continue      # a vida das criaturas é segredo do Mestre
		var barra := Rect2(o - Vector2(2, 2), Vector2(w + 4, 11)); s.draw_rect(barra, Color(0, 0, 0, 0.8)); var k := clampf(float(x.pv) / maxf(1, x.pvm), 0, 1); s.draw_rect(Rect2(o, Vector2(w * k, 7)), cor_vida(k)); usados.append(barra)
		var t := [q.nome] if q.mostra_nome else []
		if x.cx: t.append("Fora de combate")
		elif id in p.sel or id == em: t.append("%s de %s" % [num(x.pv), num(x.pvm)])
		if not x.cx: t.append_array(x.cd)
		textos.append([o + Vector2(w / 2, 12), t])
	# os textos descem até achar lugar: um nome nunca fica por cima do outro
	for x in textos:
		var y: float = x[0].y
		for l in x[1]:
			var tw := f.get_string_size(str(l), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x; var r := Rect2(x[0].x - tw / 2 - 2, y, tw + 4, 16)
			for k in 12:
				if not usados.any(func(z): return z.intersects(r)): break
				r.position.y += 6
			usados.append(r); y = r.position.y + 16; var po := r.position + Vector2(2, 13)
			s.draw_string_outline(f, po, str(l), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 6, Color(0, 0, 0, 0.9)); s.draw_string(f, po, str(l), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("f3f3f5"))
