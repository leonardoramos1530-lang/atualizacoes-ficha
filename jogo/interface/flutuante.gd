class_name Flutuante
extends PanelContainer
# Janela solta: arrasta pelo topo, aumenta e diminui pelas beiradas, dois cliques no topo enchem a tela. Lembra onde ficou.

var ui: Interface; var id := ""; var corpo := VBoxContainer.new(); var topo := HBoxContainer.new(); var fechou := Callable()
var _v := VBoxContainer.new(); var _pega := Vector2i.ZERO; var _move := false; var _m0 := Vector2.ZERO; var _r0 := Rect2(); var _antes := Rect2()
const BORDA := 11.0
func montar(u: Interface, i: String, titulo: String, tam: Vector2, minimo: Vector2) -> Flutuante:
	ui = u; id = i; custom_minimum_size = minimo; mouse_filter = MOUSE_FILTER_STOP; Tema.placa(self, 14, 12, 14, Tema.BORDA)
	_v.add_theme_constant_override("separation", 10); add_child(_v); _v.mouse_filter = MOUSE_FILTER_IGNORE; _v.add_child(topo); topo.mouse_filter = MOUSE_FILTER_IGNORE
	var t := Tema.rotulo(titulo, 21, Tema.TINTA, "b"); t.size_flags_horizontal = SIZE_EXPAND_FILL; t.mouse_filter = MOUSE_FILTER_IGNORE; topo.add_child(t)
	topo.add_child(Tema.bt_icone("tela", "Encher a tela e voltar", encher, 32)); topo.add_child(Tema.bt_icone("fechar", "Fechar (Esc)", fechar, 32))
	corpo.size_flags_vertical = SIZE_EXPAND_FILL; corpo.mouse_filter = MOUSE_FILTER_IGNORE; _v.add_child(corpo); ui.add_child(self)
	var g = Dados.cfg.janelas.get(id); var ca := ui.size
	if g is Array and g.size() == 4: position = Vector2(g[0], g[1]); size = Vector2(g[2], g[3])
	else:
		var liv := ui.livre_de_paineis().grow(-6); if liv.size.x < minimo.x or liv.size.y < minimo.y: liv = Rect2(Vector2(12, 12), ca - Vector2(24, 24))
		size = tam.min(liv.size).max(minimo); position = (liv.get_center() - size / 2).floor()
	_cabe(); ui.resized.connect(_cabe); return self
func _cabe() -> void: var ca := ui.size; size = size.max(custom_minimum_size).min(ca - Vector2(8, 8)); position = position.clamp(Vector2(4, 4), (ca - size - Vector2(4, 4)).max(Vector2(4, 4))).floor()
func fechar() -> void:
	if fechou.is_valid(): fechou.call()
	ui.jan.flut.erase(id); queue_free()
func encher() -> void:
	if _antes.size != Vector2.ZERO: position = _antes.position; size = _antes.size; _antes = Rect2()
	else: _antes = Rect2(position, size); position = Vector2(8, 8); size = ui.size - Vector2(16, 16)
	_cabe(); _guarda()
func _guarda() -> void: Dados.cfg.janelas[id] = [position.x, position.y, size.x, size.y]; Dados.salvar_cfg()
func _lado(m: Vector2) -> Vector2i:
	var r := Vector2i.ZERO
	if m.x < BORDA: r.x = -1
	elif m.x > size.x - BORDA: r.x = 1
	if m.y < BORDA * 0.7: r.y = -1
	elif m.y > size.y - BORDA: r.y = 1
	if r != Vector2i.ZERO: # perto do canto vale pelos dois lados
		if r.x == 0 and m.x > size.x - 26: r.x = 1
		if r.y == 0 and m.y > size.y - 26: r.y = 1
	return r
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				move_to_front(); _pega = _lado(e.position); _move = _pega == Vector2i.ZERO and e.position.y < 58; _m0 = get_global_mouse_position() if not ui.p.testando else position + e.position; _r0 = Rect2(position, size)
				if e.double_click and _move: _move = false; encher()
			else:
				if _move or _pega != Vector2i.ZERO: _antes = Rect2(); _guarda()
				_move = false; _pega = Vector2i.ZERO
		accept_event()
	elif e is InputEventMouseMotion:
		if _move or _pega != Vector2i.ZERO:
			var d: Vector2 = (get_global_mouse_position() if not ui.p.testando else position + e.position) - _m0
			if _move: position = _r0.position + d
			else:
				var mi := custom_minimum_size; var ca := ui.size; var r := _r0
				if _pega.x > 0: r.size.x = clampf(_r0.size.x + d.x, mi.x, ca.x - r.position.x - 4)
				if _pega.y > 0: r.size.y = clampf(_r0.size.y + d.y, mi.y, ca.y - r.position.y - 4)
				if _pega.x < 0: var w := clampf(_r0.size.x - d.x, mi.x, _r0.end.x - 4); r.position.x = _r0.end.x - w; r.size.x = w
				if _pega.y < 0: var h := clampf(_r0.size.y - d.y, mi.y, _r0.end.y - 4); r.position.y = _r0.end.y - h; r.size.y = h
				position = r.position; size = r.size
			_cabe(); accept_event()
		else:
			var l := _lado(e.position); mouse_default_cursor_shape = CURSOR_ARROW if l == Vector2i.ZERO else CURSOR_HSIZE if l.y == 0 else CURSOR_VSIZE if l.x == 0 else CURSOR_FDIAGSIZE if l.x == l.y else CURSOR_BDIAGSIZE
func _draw() -> void:      # o canto que aumenta
	for k in 3: draw_line(Vector2(size.x - 6 - k * 4, size.y - 4), Vector2(size.x - 4, size.y - 6 - k * 4), Color(Tema.SUAVE, 0.7), 1.5, true)
