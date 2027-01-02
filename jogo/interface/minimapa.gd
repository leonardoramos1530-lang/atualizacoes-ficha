class_name Minimapa
extends Control
# O mapa pequeno dos mundos sem fim, no canto de cima à direita, redondo ou quadrado. Clique vai até lá; a roda aproxima; o botão direito muda a forma, o tamanho e o giro.
# São quatro folhas: o chão (Mapa.Fundo, que só se redesenha quando precisa), a vista da câmera, as peças (no máximo 15 vezes por segundo) e a moldura.

const LADO := 200                # o tamanho de quem nunca mexeu; o de verdade é lado()
static func lado() -> int: return clampi(int(Dados.cfg.get("mapa_tam", LADO)), 150, 320)
static func redondo() -> bool: return Dados.cfg.get("mapa_forma", "quadrado") == "redondo"
static func gira() -> bool: return Dados.cfg.get("mapa_gira", false)
var p; var ui: Interface
var zoom := 1.0                  # pontos por metro
var _fundo := Mapa.Fundo.new(); var _vis := Control.new(); var _cima := Control.new(); var _mold := Control.new(); var _norte := Control.new()
var _bm: Button; var _bn: Button; var _ba: Button; var _ch := ""; var _t := 0.0; var _suja := true; var _ca := Vector3.INF; var _cg := 1e9; var _ci := 1e9; var _cd := 0.0; var _gp := Vector2.INF
var _c0 := Vector2.ZERO; var _a0 := 0.0; var _z0 := 1.0      # de onde as peças foram desenhadas: entre um desenho e outro a folha anda junto com o chão
var _lg := []; var _lg_c := Vector2.INF; var _lg_z := 0.0
func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP; clip_contents = true; mouse_default_cursor_shape = CURSOR_POINTING_HAND; zoom = clampf(float(Dados.cfg.get("mapa_zoom", 1.0)), 0.03, 6.0)
	add_child(_fundo)
	for x in [_vis, _cima, _mold, _norte]: x.mouse_filter = MOUSE_FILTER_IGNORE; add_child(x)
	_vis.material = Mapa.tinta_de(-1.0); _cima.material = Mapa.tinta_de(-1.0); _vis.draw.connect(_pinta_vista); _cima.draw.connect(_pinta); _mold.draw.connect(_pinta_moldura); _norte.draw.connect(_pinta_norte)
	_ba = _bt("tela", "Abrir o mapa (%s)" % Atalhos.texto(Atalhos.tecla("mapa")), func(): ui.jan.mapa()); _bm = _bt("mais", "Aproximar", func(): _aproxima(1.5)); _bn = _bt("menos", "Afastar", func(): _aproxima(1.0 / 1.5)); _medidas()
func _bt(ic: String, dica: String, f: Callable) -> Button: var b := Tema.bt_icone(ic, dica, f, 26); Tema.por_icone(b, ic, 14); b.modulate.a = 0.9; add_child(b); return b
func ligar() -> void: _fundo.ligar(p.cena.mundo, "mini"); arrumar()
func _medidas() -> void: custom_minimum_size = Vector2.ONE * lado(); size = custom_minimum_size
# Mudou a forma, o tamanho ou o visual: tudo toma o seu lugar.
func arrumar() -> void:
	var antes := _ch; _ch = _jeito(); _medidas(); zoom = clampf(float(Dados.cfg.get("mapa_zoom", 1.0)), 0.03, 6.0); var l := float(lado()); var o := Vector2.ONE * l / 2.0
	for x in [_vis, _cima, _mold]: x.size = size; x.pivot_offset = o
	_norte.size = Vector2(22, 22)
	for b: Button in [_ba, _bm, _bn]: b.size = Vector2(26, 26)
	if redondo():
		var r := o.x - 10.0; _ba.position = o + Vector2.from_angle(-PI / 4) * r - Vector2(13, 13); _bm.position = o + Vector2.from_angle(deg_to_rad(31)) * r - Vector2(13, 13); _bn.position = o + Vector2.from_angle(deg_to_rad(59)) * r - Vector2(13, 13)
	else: _ba.position = Vector2(l - 32, 6); _bm.position = Vector2(l - 32, l - 61); _bn.position = Vector2(l - 32, l - 32)
	var cx := get_parent() as PanelContainer      # o redondo não tem placa atrás
	if cx:
		cx.set_meta("sem_enf", redondo())
		if redondo(): cx.add_theme_stylebox_override("panel", StyleBoxEmpty.new()); cx.material = null
		else: Tema.placa(cx, 5, 5)
		cx.reset_size()
	_gp = Vector2.INF; _fundo.de_novo(); _suja = true; _cg = 1e9; _mold.queue_redraw(); _norte.queue_redraw()
	if antes != "": ui._arrumar.call_deferred()
func _jeito() -> String: return "%d|%s|%s|%s" % [lado(), redondo(), gira(), Dados.cfg.visual]
# Quem pede para redesenhar o minimapa (a interface, a mão) só avisa que algo mudou.
func _draw() -> void:
	_suja = true; if _ch != "" and _ch != _jeito(): arrumar.call_deferred()
func _ang() -> float: return deg_to_rad(p.cam._g) if gira() else 0.0
func _para(v: Vector3) -> Vector2: return ((Vector2(v.x, v.z) - Vector2(p.cam._a.x, p.cam._a.z)) * zoom).rotated(_ang()) + size / 2
func _has_point(m: Vector2) -> bool: return m.distance_to(size / 2) <= size.x / 2 if redondo() else Rect2(Vector2.ZERO, size).has_point(m)
func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	_t += dt; var cam: CameraMesa = p.cam; var c := Vector2(cam._a.x, cam._a.z); var a := _ang(); var o := size / 2; var mu: Mundo = p.cena.mundo
	if global_position != _gp:
		_gp = global_position; var mr := size / 2 - Vector2.ONE * (3.0 if redondo() else 0.0); var ct := mr.x if redondo() else 6.0; _fundo.recorte(_gp + o, mr, ct)
		for x in [_vis, _cima]: x.material.set_shader_parameter("centro", _gp + o); x.material.set_shader_parameter("meio", mr); x.material.set_shader_parameter("canto", ct)
	if mu.ligado: _fundo.olhar(c, zoom, size * (1.415 if gira() and not redondo() else 1.0), o, a, dt)
	if cam._a != _ca or cam._g != _cg or cam._i != _ci or cam._d != _cd:
		if cam._g != _cg: _poe_norte(a)
		_ca = cam._a; _cg = cam._g; _ci = cam._i; _cd = cam._d; _suja = true; _vis.queue_redraw()
	if not p.mao.marcas.is_empty() or not Mapa.maos_de(p).is_empty(): _suja = true
	if _suja and _t > 0.066 or zoom != _z0: _suja = false; _t = 0.0; _c0 = c; _a0 = a; _z0 = zoom; _cima.rotation = 0.0; _cima.position = Vector2.ZERO; _cima.queue_redraw()
	else: _cima.rotation = a - _a0; _cima.position = ((_c0 - c) * zoom).rotated(a)
func _aproxima(k: float) -> void: zoom = clampf(zoom * k, 0.03, 6.0); Dados.cfg.mapa_zoom = zoom; _vis.queue_redraw()
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: _aproxima(1.25 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8); accept_event()
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: _vai(e.position)
			accept_event()
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			if not e.pressed: _menu()
			accept_event()
func _vai(m: Vector2) -> void: var v := (m - size / 2).rotated(-_ang()) / zoom; p.cam.focar(Vector3(p.cam._a.x + v.x, 0, p.cam._a.z + v.y))
func _menu() -> void:
	var l := [["Abrir o mapa", func(): ui.jan.mapa(), "mapa"], [], ["Mapa quadrado" if redondo() else "Mapa redondo", func(): _escolhe("mapa_forma", "quadrado" if redondo() else "redondo"), "quadrado" if redondo() else "redondo"], ["Norte sempre em cima" if gira() else "Girar com a câmera", func(): _escolhe("mapa_gira", not gira()), "girar_dir"]]
	if lado() < 320: l.append(["Maior", func(): _escolhe("mapa_tam", mini(320, lado() + 40)), "mais"])
	if lado() > 150: l.append(["Menor", func(): _escolhe("mapa_tam", maxi(150, lado() - 40)), "menos"])
	ui._abrir_menu(l, get_global_mouse_position())
func _escolhe(ch: String, v) -> void: Dados.cfg[ch] = v; Dados.salvar_cfg(); arrumar()
func _dentro(m: Vector2, f: float) -> bool: return m.distance_to(size / 2) < size.x / 2 - f if redondo() else Rect2(Vector2.ONE * f, size - Vector2.ONE * f * 2).has_point(m)
# O ponto da beirada naquela direção.
func _beira(d: Vector2, f: float) -> Vector2:
	var r := size.x / 2 - f; if d.length() < 0.001: d = Vector2.UP
	d = d.normalized(); return size / 2 + d * (r if redondo() else r / maxf(absf(d.x), absf(d.y)))

# ---------------------------------------------------------------- As folhas
func _pinta_vista() -> void:
	Mapa.visao(_vis, p, _para); var o := size / 2; var d := Vector2(-sin(deg_to_rad(p.cam._g)), -cos(deg_to_rad(p.cam._g))).rotated(_ang()); var n := d.orthogonal()
	_vis.draw_colored_polygon(PackedVector2Array([o + d * 9.5, o - d * 7 + n * 7.5, o - d * 3.4, o - d * 7 - n * 7.5]), Color(0, 0, 0, 0.75)); _vis.draw_colored_polygon(PackedVector2Array([o + d * 7, o - d * 5 + n * 5.2, o - d * 2.2, o - d * 5 - n * 5.2]), Color.WHITE)
func _pinta() -> void:
	var mu: Mundo = p.cena.mundo; var s := _cima; var c := Vector2(p.cam._a.x, p.cam._a.z)
	if mu.ligado and mu.forma() == "" and zoom > 0.045:
		if c.distance_to(_lg_c) * zoom > size.x * 0.2 or _lg_z != zoom: _lg_c = c; _lg_z = zoom; _lg = mu.lugares_perto(c, size.x / zoom)
		for x in _lg:
			if x.r * zoom > 70.0: continue
			var m := _para(Vector3(x.x, 0, x.z)); if not _dentro(m, 2.0): continue
			var g: bool = x.t in ["cidade", "burgo", "castelo"]; Mapa.selo(s, m, x.t, 8.5 if g else 7.0); if g and size.x >= 230 and x.get("nome", "") != "": Mapa.escrito(s, x.nome, m + Vector2(0, 21), 13, Color("fff4dc"), true, "n")
	var cs := {}; for l in p.doc.mesa.lugares.lista: cs[l.id] = Color(l.cor)
	var longe: bool = p.doc.pecas.size() <= 60
	for id in p.doc.pecas:
		var g: Dictionary = p.doc.pecas[id]; if g.tipo == "mapa" or p.cena.nos.has(id) and not p.cena.nos[id].visible: continue
		var m := _para(Vector3(g.x, 0, g.z)); var on: bool = id in p.sel; var cor: Color = Tema.OURO_M if on else cs.get(g.lugar, Color("f3f3f5"))
		if _dentro(m, 7.0): s.draw_circle(m, 5.4 if on else 4.8, Color(0, 0, 0, 0.8), true, -1, true); s.draw_circle(m, 4.0 if on else 3.5, cor, true, -1, true)
		elif longe: _seta(m, cor)      # longe: seta na beirada
	for x in p.doc.mesa.marcas: var m := _para(Vector3(x.x, 0, x.z)); if _dentro(m, 6.0): Mapa.marca(s, m, x, 8.0)
	for x in Mapa.maos_de(p): var m := _para(x.v); Mapa.mao(s, m if _dentro(m, 12.0) else _beira(m - size / 2, 14.0), x.cor, 7.5)
	for x in p.mao.marcas:
		var m := _para(x.v); var t: float = fmod((Time.get_ticks_msec() - x.t0) / 1000.0, 1.0); var co: Color = x.get("cor", Tema.OURO_M); if not _dentro(m, 10.0): m = _beira(m - size / 2, 12.0)
		s.draw_arc(m, 5.0 + t * 8.0, 0, TAU, 24, Color(co, 1.0 - t * 0.7), 2.5, true); s.draw_circle(m, 3.0, co, true, -1, true)
func _seta(m: Vector2, cor: Color) -> void:
	var d := (m - size / 2).normalized(); var b := _beira(d, 12.0); var n := d.orthogonal(); _cima.draw_colored_polygon(PackedVector2Array([b + d * 8.5, b - d * 4.5 + n * 6.5, b - d * 4.5 - n * 6.5]), Color(0, 0, 0, 0.7)); _cima.draw_colored_polygon(PackedVector2Array([b + d * 6, b - d * 3 + n * 4.5, b - d * 3 - n * 4.5]), cor)
func _poe_norte(a: float) -> void: _norte.position = _beira(Vector2.UP.rotated(a), 11.0) - _norte.size / 2; _norte.visible = gira() or redondo()
func _pinta_norte() -> void: var o := _norte.size / 2; _norte.draw_circle(o, 10.5, Color(0, 0, 0, 0.55), true, -1, true); _norte.draw_circle(o, 9.5, Tema.OURO, true, -1, true); _norte.draw_circle(o, 8.0, Tema.PAINEL, true, -1, true); Mapa.escrito(_norte, "N", o + Vector2(0, 4.5), 12, Color.WHITE)
# A moldura combina com o visual em uso: o metal dele, e o enfeite dele nos quatro lados.
func _pinta_moldura() -> void:
	var s := _mold; var o := size / 2; var vi := Tema.visual(); var enf: String = vi.get("enf", "")
	if not redondo():
		var cx := Tema.caixa(Color.TRANSPARENT, 9, Tema.BORDA, 0, 0); cx.draw_center = false; cx.set_border_width_all(2); s.draw_style_box(cx, Rect2(Vector2.ZERO, size)); var cy := Tema.caixa(Color.TRANSPARENT, 9, Color(0, 0, 0, 0.35), 0, 0); cy.draw_center = false; cy.set_border_width_all(1); s.draw_style_box(cy, Rect2(Vector2(2, 2), size - Vector2(4, 4)))
		if not gira(): s.draw_colored_polygon(PackedVector2Array([Vector2(o.x, 3), Vector2(o.x + 5, 11), Vector2(o.x - 5, 11)]), Color(0, 0, 0, 0.6)); s.draw_colored_polygon(PackedVector2Array([Vector2(o.x, 4.5), Vector2(o.x + 3.4, 10), Vector2(o.x - 3.4, 10)]), Color("e8503a")); Mapa.escrito(s, "N", Vector2(o.x, 23), 12, Color.WHITE)
		return
	var r := o.x - 4.5; s.draw_arc(o, r, 0, TAU, 96, Color(0, 0, 0, 0.55), 9.0, true); s.draw_arc(o, r, 0, TAU, 96, Tema.PAINEL.lerp(Tema.TINTA, 0.10), 6.4, true); s.draw_arc(o, r + 2.9, 0, TAU, 96, Tema.OURO, 1.2, true); s.draw_arc(o, r - 2.9, 0, TAU, 96, Tema.OURO.darkened(0.25), 1.2, true)
	for k in 32:
		var d := Vector2.from_angle(TAU * k / 32); var q := k % 8 == 0
		if enf == "rebites" and k % 4 == 2: s.draw_circle(o + d * r, 2.4, Color(0, 0, 0, 0.5), true, -1, true); s.draw_circle(o + d * r, 1.8, Tema.OURO, true, -1, true)
		elif q: var n := d.orthogonal(); var f := 6.5 if enf == "pontas" else 4.0; s.draw_colored_polygon(PackedVector2Array([o + d * (r + 4), o + d * r + n * 3.4, o + d * (r - f), o + d * r - n * 3.4]), Tema.OURO)
		elif k % 2 == 0: s.draw_line(o + d * (r - 1.6), o + d * (r + 1.6), Color(Tema.OURO, 0.7), 1.2, true)
