class_name Ajustador
extends HBoxContainer
# Acerta um modelo da biblioteca: qual lado fica para cima e para a frente, o tamanho e quais partes aparecem.

var p; var ui: Interface; var item := {}; var aj := {}; var prev := Previa.new(); var pc: PecaCena
func _ready() -> void:
	aj = {"q": [0.0, 0.0, 0.0], "fora": [], "escala": 1.0}.merged(item.get("ajuste", {}).duplicate(true), true); add_theme_constant_override("separation", 18)
	var q := PanelContainer.new(); q.size_flags_horizontal = SIZE_EXPAND_FILL; q.add_theme_stylebox_override("panel", Tema.caixa(Tema.CAMPO, 14, Tema.SUTIL, 4, 4)); add_child(q); prev.custom_minimum_size = Vector2(300, 340); prev.solto = false; prev.palco.rotation.y = 0.5; q.add_child(prev)
	pc = PecaCena.new(); prev.palco.add_child(pc); pc.carregou.connect(func(): prev.medir(pc.altura))
	var v := VBoxContainer.new(); v.custom_minimum_size.x = 400; add_child(v); var rs := ScrollContainer.new(); rs.custom_minimum_size.y = minf(430, ui.size.y - 260); rs.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(rs); var m := MarginContainer.new(); m.size_flags_horizontal = SIZE_EXPAND_FILL; m.add_theme_constant_override("margin_right", 10); rs.add_child(m); var o := VBoxContainer.new(); o.add_theme_constant_override("separation", 10); m.add_child(o)
	o.add_child(Tema.rotulo("Posição", 16, Tema.OURO, "b"))
	for x in [["Inclinar para a frente ou para trás", 0], ["Virar para os lados", 1], ["Tombar", 2]]:
		var h := HBoxContainer.new(); h.add_child(Tema.quebra(x[0], 15)); var n := Tema.rotulo("%d°" % aj.q[x[1]], 15, Tema.TINTA, "b"); n.custom_minimum_size.x = 44; n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; n.size_flags_vertical = SIZE_SHRINK_CENTER
		var gira := func(g): aj.q[x[1]] = wrapf(aj.q[x[1]] + g, -180, 180); n.text = "%d°" % roundi(aj.q[x[1]]); _ver()
		h.add_child(Tema.bt_icone("girar_esq", "Menos 15°. Com Shift, 90°", func(): gira.call(-90.0 if Input.is_key_pressed(KEY_SHIFT) else -15.0))); h.add_child(n); h.add_child(Tema.bt_icone("girar_dir", "Mais 15°. Com Shift, 90°", func(): gira.call(90.0 if Input.is_key_pressed(KEY_SHIFT) else 15.0))); o.add_child(h)
	var s := HSlider.new(); s.min_value = 0.3; s.max_value = 3; s.step = 0.05; s.value = aj.escala; s.focus_mode = FOCUS_NONE; s.scrollable = false; s.custom_minimum_size = Vector2(190, 24); var sn := Tema.rotulo("%d%%" % roundi(aj.escala * 100), 15, Tema.TINTA, "b"); sn.custom_minimum_size.x = 48; sn.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; var sh := HBoxContainer.new(); sh.add_child(Tema.quebra("Tamanho", 15)); sh.add_child(s); sh.add_child(sn); o.add_child(sh); s.value_changed.connect(func(x): aj.escala = x; sn.text = "%d%%" % roundi(x * 100); _ver())
	var ps: Array = item.get("partes", [])
	if ps.size() > 1:
		o.add_child(Tema.rotulo("Partes", 16, Tema.OURO, "b"))
		for x in ps: var b := Tema.liga(not x.no in aj.fora, func(k): if k: aj.fora.erase(x.no) else: aj.fora.append(x.no); _ver()); b.text = str(x.nome).replace("_", " ").left(38); b.add_theme_font_size_override("font_size", 15); b.clip_text = true; b.tooltip_text = x.nome; o.add_child(b)
	var h2 := HBoxContainer.new(); v.add_child(h2)
	for b in [Tema.botao("Como veio", func(): _guardar_como_veio(), false, "Desfaz todos os ajustes", "desfazer"), Tema.botao("Guardar", func(): _guardar(true), true, "", "certo")]: b.size_flags_horizontal = SIZE_EXPAND_FILL; b.custom_minimum_size.y = 42; h2.add_child(b)
	_ver()
func _ver() -> void: pc.previa = aj; pc.aplicar(Documento.PECA.merged({"id": "previa", "item": item.id, "virar": item.get("virar", 0), "animacao": -1}, true), 0)
func _guardar_como_veio() -> void: item.erase("ajuste"); _guardar(false)
func _guardar(com: bool) -> void:
	if com:
		if item.get("partes", []).size() > 0 and aj.fora.size() >= item.partes.size(): ui.aviso("Deixe pelo menos uma parte à mostra."); return
		item.ajuste = aj
	Dados.salvar_item(item); PecaCena.infos[item.id] = item; ui.fechar(); p.cena.refazer(item.id); p.mini.pedir(item.id); ui.aviso("Modelo ajustado." if com else "Modelo como veio.")
