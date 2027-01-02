class_name Rolagens
extends VBoxContainer
# Os dados, embaixo à esquerda: a bandeja para juntar dados, o campo para escrever "1d20+5" e a lista do que já foi rolado.
var p; var ui: Interface; var junta := {}; var soma := 0; var van := 0; var so := false; var lista := []
var _log := VBoxContainer.new(); var _band := PanelContainer.new(); var _barra := PanelContainer.new(); var _campo := LineEdit.new(); var _bts := {}; var _bt: Button; var _tx: Label; var _rolar: Button; var tudo := false; var _pv := Tema.pilula([[0, "Normal"], [1, "Vantagem"], [-1, "Desvantagem"]], 0, func(k): van = k; _ver(), 14, 9)
func _ready() -> void:
	add_theme_constant_override("separation", 6); mouse_filter = MOUSE_FILTER_IGNORE; alignment = BoxContainer.ALIGNMENT_END; _log.mouse_filter = MOUSE_FILTER_IGNORE; _log.add_theme_constant_override("separation", 3); var mg := MarginContainer.new(); mg.mouse_filter = MOUSE_FILTER_IGNORE; mg.add_theme_constant_override("margin_left", 56); mg.add_child(_log); add_child(mg)
	Tema.placa(_band, 12, 12); _band.visible = false; _band.size_flags_horizontal = SIZE_SHRINK_BEGIN; add_child(_band); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 9); _band.add_child(v); var g := HBoxContainer.new(); g.add_theme_constant_override("separation", 4); v.add_child(g)
	for l in Rolagem.LADOS: var b := BotaoDado.new(); b.lados = l; b.pressed.connect(func(): junta[l] = mini(20, junta.get(l, 0) + 1); _ver()); b.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT: junta[l] = maxi(0, junta.get(l, 0) - 1); _ver()); b.tooltip_text = "Clique soma um d%d. Botão direito tira." % l; g.add_child(b); _bts[l] = b
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 6); v.add_child(h); h.add_child(Tema.bt_icone("menos", "Tirar 1 do bônus", func(): soma -= 1; _ver(), 32)); _tx = Tema.rotulo("+0", 17, Tema.TINTA, "b"); _tx.custom_minimum_size.x = 40; _tx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; h.add_child(_tx); h.add_child(Tema.bt_icone("mais", "Somar 1 ao bônus", func(): soma += 1; _ver(), 32)); h.add_child(_pv)
	var k := HBoxContainer.new(); k.add_theme_constant_override("separation", 6); v.add_child(k); _rolar = Tema.botao("Rolar", _joga, true, "", "dado"); _rolar.size_flags_horizontal = SIZE_EXPAND_FILL; k.add_child(_rolar); k.add_child(Tema.bt_icone("desfazer", "Limpar", func(): junta = {}; soma = 0; van = 0; Tema.marcar(_pv, 0); _ver(), 36))
	var es := Tema.bt_icone("olho_nao", "Só o Mestre vê o resultado", func(): pass, 36); es.toggle_mode = true; es.toggled.connect(func(s): so = s); k.add_child(es); k.add_child(Tema.bt_icone("cor", "Meus dados: cor, tamanho e material", meus, 36))
	Tema.placa(_barra, 5, 5); _barra.size_flags_horizontal = SIZE_SHRINK_BEGIN; add_child(_barra); var x := HBoxContainer.new(); x.add_theme_constant_override("separation", 4); _barra.add_child(x); _bt = ui.leve("dado", "Dados (%s)" % Atalhos.texto(Atalhos.tecla("dados")), abrir, 36); _bt.toggle_mode = true; x.add_child(_bt)
	_campo.placeholder_text = "1d20+5"; _campo.custom_minimum_size = Vector2(118, 34); _campo.max_length = 60; _campo.add_theme_font_size_override("font_size", 15); _campo.tooltip_text = "Escreva e aperte Enter.\nExemplos: 1d20+5, 2d6+1d4, 1d20 vantagem, 4d6m3 (soma os 3 maiores)"; x.add_child(_campo)
	_campo.text_submitted.connect(_enviou); var ab := ui.leve("acima", "Ver tudo o que já foi rolado", func(): tudo = not tudo; _lista(), 30); ab.name = "ver_tudo"; x.add_child(ab); _ver()
func abrir() -> void: _band.visible = not _band.visible; _bt.set_pressed_no_signal(_band.visible); reset_size()
func _enviou(t: String) -> void:
	if t.strip_edges() != "" and p.rolar(t, so): _campo.text = ""
	_campo.release_focus()
func escrever() -> void: _campo.grab_focus()
func texto() -> String:
	var t := ""
	for l in Rolagem.LADOS: if junta.get(l, 0) > 0: t += ("+" if t != "" else "") + "%dd%d" % [junta[l], l]
	if t == "" and van != 0: t = "1d20"
	return t + ("%+d" % soma if soma != 0 and t != "" else "") + (" vantagem" if van > 0 else " desvantagem" if van < 0 else "")
func _ver() -> void:
	for l in _bts: _bts[l].quantos = junta.get(l, 0); _bts[l].queue_redraw()
	_tx.text = "%+d" % soma; var x := Rolagem.ler(texto()); _rolar.disabled = not x.ok; _rolar.text = "Rolar " + x.txt if x.ok else "Escolha os dados"
func _joga() -> void: p.rolar(texto(), so)
# Um resultado chegou: entra na lista quando os dados param.
func chega(r: Dictionary, nome: String, cor: Color, escondido: bool, demora: float) -> void:
	await get_tree().create_timer(maxf(0.0, demora)).timeout
	lista.append({"r": r, "n": nome, "c": cor, "so": escondido, "t": Time.get_ticks_msec(), "h": Time.get_time_string_from_system().left(5)}); if lista.size() > 200: lista.pop_front()
	_lista()
static func conta(r: Dictionary) -> String:
	var t := ""; for x in r.d: t += (" - " if x[3] < 0 else " + " if t != "" else "") + ("[color=#%s]%d[/color]" % [Tema.SUAVE.to_html(false), x[1]] if x[2] else "[color=#%s][s]%d[/s][/color]" % [Color(Tema.SUAVE, 0.5).to_html(), x[1]])
	return t + (" + %d" % r.b if r.b > 0 else " - %d" % -r.b if r.b < 0 else "")
func _linha(x: Dictionary) -> Control:
	var c := PanelContainer.new(); c.mouse_filter = MOUSE_FILTER_IGNORE; var cx := Tema.caixa(Color(Tema.PAINEL, 0.90), 9, Color.TRANSPARENT, 10, 5); cx.border_width_left = 3; cx.border_color = x.c; c.add_theme_stylebox_override("panel", cx); c.size_flags_horizontal = SIZE_SHRINK_BEGIN; var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 9); h.mouse_filter = MOUSE_FILTER_IGNORE; c.add_child(h)
	var nat := Rolagem.natural(x.r); var s := Tema.rotulo(str(int(x.r.s)), 22, {"maximo": Tema.OURO, "minimo": Tema.le(Color("ff6a5a"))}.get(nat, Tema.TINTA), "b"); s.custom_minimum_size.x = 34; s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; s.mouse_filter = MOUSE_FILTER_IGNORE; h.add_child(s); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", -3); v.mouse_filter = MOUSE_FILTER_IGNORE; h.add_child(v)
	var a := Tema.rotulo((x.n + ": " if x.n != "" else "") + str(x.r.txt) + ("  (escondido)" if x.so else ""), 14, Tema.TINTA); a.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(a); var b := RichTextLabel.new(); b.bbcode_enabled = true; b.fit_content = true; b.autowrap_mode = TextServer.AUTOWRAP_OFF; b.scroll_active = false; b.mouse_filter = MOUSE_FILTER_IGNORE; b.add_theme_font_size_override("normal_font_size", 13); b.text = conta(x.r) if x.r.d.size() <= 16 else "%d dados" % x.r.d.size(); v.add_child(b); return c
func _lista() -> void:
	for x in _log.get_children(): _log.remove_child(x); x.queue_free()
	if tudo and not lista.is_empty():
		var s := ScrollContainer.new(); s.custom_minimum_size = Vector2(300, minf(360, lista.size() * 52)); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 3); s.add_child(v); _log.add_child(s); for x in lista: v.add_child(_linha(x))
		await get_tree().process_frame; if is_instance_valid(s): s.scroll_vertical = 99999
		return
	for x in lista.slice(-4):
		var q: float = 14.0 - (Time.get_ticks_msec() - x.t) / 1000.0; if q <= 0.0: continue
		var c := _linha(x); _log.add_child(c); var t := c.create_tween(); t.tween_interval(q); t.tween_property(c, "modulate:a", 0.0, 0.8); t.tween_callback(c.queue_free); if x == lista[-1]: c.modulate.a = 0.0; c.create_tween().tween_property(c, "modulate:a", 1.0, 0.18)
# ---------------------------------------------------------------- A aparência dos dados
var _qual := "todos"; var _vp: SubViewport; var _prev: Node3D
func meus() -> void:
	var f: Flutuante = ui.jan.flutua("dados", "Meus dados", Vector2(760, 590), Vector2(600, 460)); f.fechou = func(): Dados.salvar_cfg(); _vp = null
	var cf: Dictionary = Dados.cfg.dados; var h := HBoxContainer.new(); h.size_flags_vertical = SIZE_EXPAND_FILL; h.add_theme_constant_override("separation", 14); f.corpo.add_child(h)
	var s := ScrollContainer.new(); s.size_flags_horizontal = SIZE_EXPAND_FILL; s.size_flags_vertical = SIZE_EXPAND_FILL; s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; h.add_child(s); var v := VBoxContainer.new(); v.size_flags_horizontal = SIZE_EXPAND_FILL; s.add_child(v); var gr := {}
	for e in Dado.estilos(): gr.get_or_add(e.grupo, []).append(e)
	for g in gr:
		v.add_child(Tema.rotulo(g, 15, Tema.OURO, "b")); var fl := HFlowContainer.new(); fl.add_theme_constant_override("h_separation", 6); fl.add_theme_constant_override("v_separation", 6); v.add_child(fl)
		for e in gr[g]: var b := BotaoDado.new(); b.lados = 20; b.estilo = e; b.toggle_mode = true; b.button_pressed = _de().get("id", "ouro") == e.id; b.tooltip_text = e.desc; b.pressed.connect(func(): _poe({"id": e.id}); meus.call_deferred()); fl.add_child(b)
	var d := VBoxContainer.new(); d.custom_minimum_size.x = 270; d.add_theme_constant_override("separation", 9); h.add_child(d); var cv := SubViewportContainer.new(); cv.stretch = true; cv.custom_minimum_size = Vector2(270, 190); d.add_child(cv); _vp = SubViewport.new(); _vp.own_world_3d = true; _vp.transparent_bg = true; _vp.msaa_3d = Viewport.MSAA_4X; cv.add_child(_vp)
	var cm := Camera3D.new(); cm.position = Vector3(0, 0, 5.4); cm.fov = 42; _vp.add_child(cm); var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-45, 35, 0); l.light_energy = 1.3; _vp.add_child(l); var we := WorldEnvironment.new(); var en := Environment.new(); en.background_mode = Environment.BG_COLOR; en.background_color = Color(0, 0, 0, 0); en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; en.ambient_light_color = Color("d4dcf0"); en.ambient_light_energy = 0.8; we.environment = en; _vp.add_child(we); _amostra()
	var o := Tema.pilula([["todos", "Todos"], ["4", "4"], ["6", "6"], ["8", "8"], ["10", "10"], ["12", "12"], ["20", "20"], ["100", "%"]], _qual, func(k): _qual = k; meus.call_deferred(), 13, 5); o.tooltip_text = "Um estilo para todos, ou um para cada dado"; d.add_child(o)
	var est := Dado.do_lado(cf.est, 20 if _qual == "todos" else int(_qual)); var g2 := GridContainer.new(); g2.columns = 2; g2.add_theme_constant_override("h_separation", 12); d.add_child(g2)
	for x in [["corpo", "Corpo"], ["corpo2", "Sombra"], ["aresta", "Quinas"], ["numero", "Números"], ["contorno", "Contorno"], ["cor_padrao", "Desenho"]]: var b := BotaoCor.new(); b.custom_minimum_size = Vector2(110, 32); b.color = Color(est[x[0]]) if est[x[0]] != "" else Color(est.corpo2); b.color_changed.connect(func(c): _poe({"cores": _de().get("cores", {}).merged({x[0]: "#" + c.to_html(false)}, true)}); _amostra()); var r := Tema.rotulo(x[1], 15, Tema.SUAVE); r.size_flags_horizontal = SIZE_EXPAND_FILL; g2.add_child(r); g2.add_child(b)
	d.add_child(Tema.pilula([[0.7, "Pequeno"], [1.0, "Médio"], [1.5, "Grande"], [2.2, "Gigante"]], float(cf.get("tam", 1.0)), func(k): cf.tam = k, 13, 6)); var fi := Tema.pilula([[1.5, "Rápido"], [3.5, "Normal"], [8.0, "Demora"], [60.0, "Um minuto"]], float(cf.get("fica", 3.5)), func(k): cf.fica = k, 13, 6); fi.tooltip_text = "Quanto tempo os dados ficam na mesa"; d.add_child(fi)
	var k := HBoxContainer.new(); d.add_child(k); var sm := Tema.liga(cf.get("som", true), func(z): cf.som = z); sm.text = "Som"; sm.size_flags_horizontal = SIZE_EXPAND_FILL; k.add_child(sm); k.add_child(Tema.botao("Testar", func(): p.rolar("1d20" if _qual == "todos" else "1d" + _qual, true), true)); d.add_child(Tema.botao("Voltar às cores do estilo", func(): _poe({"cores": {}}); meus.call_deferred()))
func _de() -> Dictionary: return Dados.cfg.dados.est.get(_qual, Dados.cfg.dados.est.get("todos", {}))
func _poe(d: Dictionary) -> void:
	var n := _de().duplicate(true).merged(d, true); if d.has("id"): n.cores = {}
	if _qual == "todos": Dados.cfg.dados.est = {"todos": n}
	else: Dados.cfg.dados.est[_qual] = n
func _amostra() -> void:
	if _vp == null or not is_instance_valid(_vp): return
	if _prev and is_instance_valid(_prev): _prev.queue_free()
	var l := 20 if _qual == "todos" else int(_qual); _prev = Dado.no(l, Dado.do_lado(Dados.cfg.dados.est, l), 1.6); _vp.add_child(_prev); _prev.basis = (Basis(Vector3.RIGHT, 1.35) * Dado.parado(l if l != 100 else 10, mini(l, 10) if l == 100 else l, Vector3(0, 0, -1))).scaled(Vector3.ONE * 1.6)
func _process(dt: float) -> void: if _prev and is_instance_valid(_prev) and _vp and is_instance_valid(_vp): _prev.rotate(Vector3.UP, dt * 0.6)
