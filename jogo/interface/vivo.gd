class_name Vivo
# Todo botão responde ao mouse: cresce um pouco quando o mouse passa e afunda quando é apertado.
static func ligar(n: Node) -> void:
	if not n is BaseButton or n.has_meta("vivo") or n is CheckButton or n is ScrollBar: return
	n.set_meta("vivo", true); var b: BaseButton = n; b.mouse_entered.connect(_vai.bind(b, 1)); b.mouse_exited.connect(_vai.bind(b, 0)); b.button_down.connect(_vai.bind(b, 2)); b.button_up.connect(_vai.bind(b, 3))
static func _vai(b: BaseButton, o: int) -> void:
	if b.disabled or not b.is_inside_tree() or Dados.cfg.get("parado", false): return
	var l := maxf(20.0, maxf(b.size.x, b.size.y)); var s := 1.0 + minf(0.09, 4.0 / l) if o in [1, 3] and b.is_hovered() else 1.0 - minf(0.12, 6.0 / l) if o == 2 else 1.0
	b.pivot_offset = b.size / 2.0; var t: Tween = b.get_meta("tw") if b.has_meta("tw") else null; if t: t.kill()
	t = b.create_tween(); b.set_meta("tw", t); t.tween_property(b, "scale", Vector2.ONE * s, 0.06 if o == 2 else 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK if o == 3 else Tween.TRANS_QUAD)
