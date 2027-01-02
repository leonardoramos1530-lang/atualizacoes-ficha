class_name Paleta
extends VBoxContainer
# O seletor de cores: o quadro para arrastar, as cores prontas com nome, tons da cor de agora, as usadas há pouco e as suas.
signal mudou(c: Color)
signal acabou
const PRONTAS := [["f2f2f4", "Branco"], ["bdbdc2", "Prata"], ["7d7d84", "Cinza"], ["3a3a40", "Chumbo"], ["17171b", "Preto"], ["86583a", "Marrom"], ["b8892e", "Ouro velho"], ["e6c34a", "Ouro"],
	["d83a34", "Vermelho"], ["e8782c", "Laranja"], ["ecc63c", "Amarelo"], ["a4cf46", "Lima"], ["3fae4c", "Verde"], ["2fb5a8", "Verde-água"], ["7cc8f2", "Celeste"], ["2f86e0", "Azul"],
	["8a1f34", "Vinho"], ["b0482a", "Ferrugem"], ["d2b48c", "Areia"], ["24703f", "Floresta"], ["1f6272", "Petróleo"], ["3a46b8", "Azul-escuro"], ["8e4fd0", "Roxo"], ["e86fb4", "Rosa"]]
var cor := Color.WHITE; var antes := Color.WHITE; var _h := 0.0; var _s := 0.0; var _v := 1.0
var _quadro := Control.new(); var _faixa := Control.new(); var _hex := LineEdit.new(); var _tons := HBoxContainer.new(); var _prev := Control.new(); var _mt: ShaderMaterial; var _usadas := HBoxContainer.new(); var _minhas := HFlowContainer.new(); var _nome := Tema.rotulo("", 14, Tema.SUAVE); var _pega = null
const L := 286
static func _bola(c: String, dica: String, f: Callable, t := 29) -> Button:
	var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.custom_minimum_size = Vector2(t, t); b.tooltip_text = dica
	for e in ["normal", "hover", "pressed", "focus"]: var x := Tema.caixa(Color(c), 15, Tema.OURO if e != "normal" else Color(Tema.TINTA, 0.22), 0, 0); x.set_corner_radius_all(t / 2); x.set_border_width_all(2 if e != "normal" else 1); b.add_theme_stylebox_override(e, x)
	b.pressed.connect(f); return b
func _ready() -> void:
	add_theme_constant_override("separation", 10); custom_minimum_size.x = L; var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); add_child(h)
	_quadro.custom_minimum_size = Vector2(L - 32, 150); _faixa.custom_minimum_size = Vector2(22, 150); for x in [_quadro, _faixa]: x.mouse_default_cursor_shape = CURSOR_CROSS; h.add_child(x)
	var q := ColorRect.new(); q.set_anchors_preset(PRESET_FULL_RECT); q.mouse_filter = MOUSE_FILTER_IGNORE; q.show_behind_parent = true; _mt = ShaderMaterial.new(); _mt.shader = _sh(false); q.material = _mt; _quadro.add_child(q); var f := ColorRect.new(); f.set_anchors_preset(PRESET_FULL_RECT); f.mouse_filter = MOUSE_FILTER_IGNORE; f.show_behind_parent = true; var mf := ShaderMaterial.new(); mf.shader = _sh(true); mf.set_shader_parameter("tam", Vector2(22, 150)); f.material = mf; _faixa.add_child(f); _mt.set_shader_parameter("tam", Vector2(L - 32, 150))
	_quadro.draw.connect(func(): var o := Vector2(_s, 1.0 - _v) * _quadro.size; _quadro.draw_circle(o, 8, Color(0, 0, 0, 0.55), false, 3.5, true); _quadro.draw_circle(o, 8, Color.WHITE, false, 2.0, true))
	_faixa.draw.connect(func(): var y := _h * _faixa.size.y; _faixa.draw_style_box(Tema.caixa(Color.TRANSPARENT, 5, Color(0, 0, 0, 0.6), 0, 0), Rect2(-3, y - 5, 28, 10)); var b := Tema.caixa(Color.TRANSPARENT, 5, Color.WHITE, 0, 0); b.set_border_width_all(2); _faixa.draw_style_box(b, Rect2(-2, y - 4, 26, 8)))
	_quadro.gui_input.connect(func(e): if _arrasta(e): _s = clampf(e.position.x / _quadro.size.x, 0, 1); _v = 1.0 - clampf(e.position.y / _quadro.size.y, 0, 1); _usa(Color.from_hsv(_h, _s, _v), false))
	_faixa.gui_input.connect(func(e): if _arrasta(e): _h = clampf(e.position.y / _faixa.size.y, 0, 0.9999); _usa(Color.from_hsv(_h, maxf(_s, 0.0), _v), false))
	var g := HBoxContainer.new(); g.add_theme_constant_override("separation", 8); add_child(g); _prev.custom_minimum_size = Vector2(74, 32); _prev.tooltip_text = "Antes e agora. Clique para voltar."; _prev.mouse_default_cursor_shape = CURSOR_POINTING_HAND; g.add_child(_prev)
	_prev.draw.connect(func(): var a := Tema.caixa(antes, 9, Color.TRANSPARENT, 0, 0); a.corner_radius_top_right = 0; a.corner_radius_bottom_right = 0; _prev.draw_style_box(a, Rect2(0, 0, 37, 32)); var b := Tema.caixa(cor, 9, Color.TRANSPARENT, 0, 0); b.corner_radius_top_left = 0; b.corner_radius_bottom_left = 0; _prev.draw_style_box(b, Rect2(37, 0, 37, 32)))
	_prev.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: usar(antes); acabou.emit())
	_hex.max_length = 7; _hex.custom_minimum_size = Vector2(88, 32); _hex.add_theme_font_size_override("font_size", 15); _hex.tooltip_text = "O código da cor"; g.add_child(_hex); _hex.text_submitted.connect(func(t): if Color.html_is_valid(t): usar(Color(t)); acabou.emit())
	_nome.size_flags_horizontal = SIZE_EXPAND_FILL; _nome.clip_text = true; g.add_child(_nome)
	_tons.add_theme_constant_override("separation", 3); add_child(_tons); var gr := GridContainer.new(); gr.columns = 8; gr.add_theme_constant_override("h_separation", 7); gr.add_theme_constant_override("v_separation", 7); add_child(gr)
	for x in PRONTAS: gr.add_child(_bola(x[0], x[1], func(): usar(Color(x[0])); acabou.emit()))
	_usadas.add_theme_constant_override("separation", 7); _minhas.add_theme_constant_override("h_separation", 7); _minhas.add_theme_constant_override("v_separation", 7); add_child(Tema.rotulo("Usadas há pouco", 14, Tema.SUAVE)); add_child(_usadas); add_child(Tema.rotulo("Minhas cores", 14, Tema.SUAVE)); add_child(_minhas); _listas(); _mostra()
static func _sh(faixa: bool) -> Shader:
	var s := Shader.new(); s.code = "shader_type canvas_item;uniform float h=0.0;uniform vec2 tam=vec2(250.0,150.0);vec3 m(float a){return clamp(abs(fract(a+vec3(0.0,0.6667,0.3333))*6.0-3.0)-1.0,0.0,1.0);}void fragment(){vec3 c=" + ("m(UV.y);" if faixa else "mix(vec3(1.0),m(h),UV.x)*(1.0-UV.y);") + "vec2 q=abs(UV-0.5)*tam-tam*0.5+9.0;float d=length(max(q,0.0))-9.0;COLOR=vec4(c,1.0-smoothstep(-0.7,0.7,d));}"; return s
func _arrasta(e: InputEvent) -> bool:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT: _pega = e.pressed; if not e.pressed: acabou.emit()
	return e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed or e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT != 0
func comecar(c: Color) -> void: antes = c; cor = c; _h = c.h; _s = c.s; _v = c.v; if is_node_ready(): _mostra()
func usar(c: Color) -> void: _usa(c, true)
func _usa(c: Color, hsv: bool) -> void:
	if hsv: _s = c.s; _v = c.v; if c.s > 0.01: _h = c.h
	c.a = 1.0; cor = c; _mostra(); mudou.emit(c)
func _mostra() -> void:
	_mt.set_shader_parameter("h", _h); _quadro.queue_redraw(); _faixa.queue_redraw(); _prev.queue_redraw(); if not _hex.has_focus(): _hex.text = "#" + cor.to_html(false)
	var n := ""; for x in PRONTAS: if Color(x[0]).is_equal_approx(cor): n = x[1]
	_nome.text = n; for x in _tons.get_children(): _tons.remove_child(x); x.queue_free()
	for k in 9: var t := Color.from_hsv(_h, clampf(_s * (1.25 - k * 0.11) if k > 4 else _s, 0, 1), clampf(0.22 + k * 0.095 + (_v - 0.6) * 0.1, 0.08, 1)); var b := _bola(t.to_html(false), "Um tom desta cor", func(): _usa(t, true); acabou.emit(), 20); b.size_flags_horizontal = SIZE_EXPAND_FILL; _tons.add_child(b); for e in ["normal", "hover", "pressed", "focus"]: (b.get_theme_stylebox(e) as StyleBoxFlat).set_corner_radius_all(6)
func _listas() -> void:
	for g in [_usadas, _minhas]: for x in g.get_children(): g.remove_child(x); x.queue_free()
	var us: Array = Dados.cfg.cores_usadas; for c in (us.slice(0, 8) if not us.is_empty() else ["f0c060", "a3271e"]): _usadas.add_child(_bola(c, "#" + c, func(): usar(Color(c)); acabou.emit()))
	for c in Dados.cfg.cores_salvas: var b := _bola(c, "#%s. Botão direito tira." % c, func(): usar(Color(c)); acabou.emit()); b.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT: Dados.cfg.cores_salvas.erase(c); Dados.salvar_cfg(); _listas.call_deferred()); _minhas.add_child(b)
	_minhas.add_child(Tema.bt_icone("mais", "Guardar a cor de agora", _guarda_minha, 29))
func _guarda_minha() -> void:
	var c := cor.to_html(false); var l: Array = Dados.cfg.cores_salvas; if not c in l: l.append(c)
	if l.size() > 24: l.pop_front()
	Dados.salvar_cfg(); _listas()
# Lembra a cor em que se parou.
func guardar() -> void:
	if cor.is_equal_approx(antes): return
	var c := cor.to_html(false); var l: Array = Dados.cfg.cores_usadas; l.erase(c); l.push_front(c); if l.size() > 12: l.resize(12)
	Dados.salvar_cfg()
