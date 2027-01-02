class_name BotaoCor
extends Button
# Um botão que mostra a cor de agora e abre a Paleta ao lado dele.
signal color_changed(c: Color)
signal popup_closed
signal abriu
var color := Color.WHITE:
	set(v): color = v; queue_redraw()
var edit_alpha := false; var pp: PopupPanel; var pal: Paleta
func _init() -> void: focus_mode = Control.FOCUS_NONE; pressed.connect(abrir); mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
func _draw() -> void:
	var r := Rect2(Vector2(5, 5), size - Vector2(10, 10)); var b := Tema.caixa(color, 6, Color(Tema.TINTA, 0.25), 0, 0); b.set_corner_radius_all(6); draw_style_box(b, r)
	if size.x > 60: var c := Color(0, 0, 0, 0.75) if color.get_luminance() > 0.5 else Color(1, 1, 1, 0.85); var o := Vector2(size.x - 17, size.y / 2 - 1); draw_polyline(PackedVector2Array([o + Vector2(-4, -2), o + Vector2(0, 2), o + Vector2(4, -2)]), c, 1.8, true)
func abrir() -> void:
	if pp: pp.queue_free()
	pp = PopupPanel.new(); pp.theme = theme if theme else _tema(); pp.add_theme_stylebox_override("panel", Tema.caixa(Tema.JANELA, 14, Tema.BORDA, 14, 14)); pal = Paleta.new(); pal.comecar(color); pp.add_child(pal); add_child(pp); pal.mudou.connect(func(c): color = c; color_changed.emit(c))
	pp.popup_hide.connect(func(): pal.guardar(); popup_closed.emit()); abriu.emit(); var g := get_global_rect(); var t := get_viewport().get_visible_rect().size; var m := Vector2(316, 470); var x := clampf(g.position.x + g.size.x / 2 - m.x / 2, 8, t.x - m.x - 8); var y := g.end.y + 6; if y + m.y > t.y - 8: y = maxf(8, g.position.y - m.y - 6)
	pp.popup(Rect2i(Vector2i(get_viewport().get_screen_transform() * Vector2(x, y)) if not get_viewport().gui_embed_subwindows else Vector2i(x, y), Vector2i(10, 10)))
func _tema() -> Theme:
	var n: Node = self
	while n:
		if n is Control and n.theme: return n.theme
		n = n.get_parent()
	return null
