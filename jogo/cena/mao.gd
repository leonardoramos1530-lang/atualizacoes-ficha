class_name Mao
extends Node3D
# A mão do Mestre: o cursor desenhado, os sons da mesa e o "olhe aqui". Quem levanta e solta as peças é a própria peça (PecaCena).

var p
var _tx := {}; var _agora := ""

func iniciar() -> void:
	sons.p = p; add_child(sons)
	refazer()

# ---------------------------------------------------------------- Cursor: ponteiro dourado, manopla, luva ou a seta do Windows
const ESTILOS := [["ponteiro", "Ponteiro"], ["mao", "Mão"], ["luva", "Luva"], ["manopla", "Manopla"], ["seta", "Windows"]]
const POSES := ["aberta", "fechada", "aponta"]
const COR := {"ponteiro": "e0ab4a", "mao": "f0c8a4", "manopla": "b0bacc", "luva": "966038", "seta": "ffffff"}
static func estilo() -> String: return Dados.cfg.get("mao_estilo", "ponteiro") if Dados.cfg.mao else "seta"
static func cor() -> Color: var c: String = Dados.cfg.mao_cor; return Color(COR[estilo()] if c in ["", "f0cda8"] else c)
static var minha := ""          # cor de quem está jogando: pinta o punho e os sinais
static func punho() -> Color: return Color(Dados.cfg.mao_punho) if Dados.cfg.mao_punho != "" else Color(minha) if minha != "" else Tema.DESTAQUE2
static func _h(c: Color) -> String: return "#" + c.to_html(false)
static func desenho(pose: String, c: Color, est := "") -> String:
	if est == "": est = estilo()
	var s := "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 48 52'>"; var o := "#14110f"; var cl := _h(c.lightened(0.45)); var me := _h(c); var es := _h(c.darkened(0.38)); var pu := punho(); var r := "stroke-linecap='round' stroke-linejoin='round'"
	if est == "ponteiro" and pose != "fechada":
		var k := 0.0 if pose == "aberta" else 1.0
		s += "<path d='M6 6 L36 21 L23.500 24.500 L17.500 37 Z' transform='translate(2 2.500)' fill='#000' stroke='#000' stroke-width='3' opacity='.35' %s/>" % r
		s += "<path d='M4 4 L37 20.500 L24 24.500 L17.500 37.500 Z' fill='%s' stroke='%s' stroke-width='4.500' %s/>" % [o, o, r]
		s += "<path d='M4 4 L17.500 37.500 L20.500 20.500 Z' fill='%s'/><path d='M4 4 L37 20.500 L20.500 20.500 Z' fill='%s'/><path d='M17.500 37.500 L24 24.500 L20.500 20.500 Z' fill='%s'/><path d='M37 20.500 L24 24.500 L20.500 20.500 Z' fill='%s'/>" % [cl, me, me, es]
		s += "<path d='M5.800 5.600 L17.300 33.800' stroke='#fff' stroke-opacity='.75' stroke-width='1' %s/>" % r
		s += "<circle cx='28' cy='30.500' r='6' fill='%s'/><circle cx='28' cy='30.500' r='4.700' fill='%s'/><circle cx='28' cy='30.500' r='3.100' fill='%s'/><circle cx='26.900' cy='29.300' r='1.100' fill='#fff' fill-opacity='.9'/>" % [o, me, _h(pu)]
		if k > 0: s += "<path d='M33 6 v7 M29.500 9.500 h7 M41 27 v5 M38.500 29.500 h5' stroke='%s' stroke-width='4' %s/><path d='M33 6 v7 M29.500 9.500 h7 M41 27 v5 M38.500 29.500 h5' stroke='%s' stroke-width='1.800' %s/>" % [o, r, cl, r]
		return s + "</svg>"
	return s + "</svg>"
# As mãos foram esculpidas uma vez (arte_fontes/maos.py): R é a claridade, G o punho, B o metal dourado. Aqui entram as cores.
static func textura(pose: String, c: Color, est: String, k: float) -> Texture2D:
	if est == "ponteiro" and pose != "fechada": return Icones.de_svg(desenho(pose, c), k)
	if est in ["ponteiro", "seta"]: est = "mao"; c = Color("f0cda8")
	var t: Texture2D = load("res://mao/%s_%s.png" % [est, pose]); var i := t.get_image(); var n := maxi(16, roundi(52.0 * k)); if i.is_compressed(): i.decompress()
	i.convert(Image.FORMAT_RGBA8); i.resize(n, n, Image.INTERPOLATE_LANCZOS); var d := i.get_data(); var pu := punho(); var ou := Color("edb857")
	for o in range(0, d.size(), 4):
		if d[o + 3] == 0: continue
		var s := d[o] / 255.0; var g := d[o + 1] / 255.0; var b := d[o + 2] / 255.0; var f := c * ((1.0 - g) * (1.0 - b)) + pu * g + ou * (b * (1.0 - g)); var e := maxf(0.0, s - 0.72) * 0.9; s *= 1.35
		d[o] = int(clampf(f.r * s + e, 0.0, 1.0) * 255.0); d[o + 1] = int(clampf(f.g * s + e, 0.0, 1.0) * 255.0); d[o + 2] = int(clampf(f.b * s + e, 0.0, 1.0) * 255.0)
	i.set_data(n, n, false, Image.FORMAT_RGBA8, d); return ImageTexture.create_from_image(i)
func refazer() -> void:
	_tx = {}; _agora = "?"; var k: float = float(Dados.cfg.mao_tam) / 48.0
	if estilo() != "seta": for n in POSES: _tx[n] = textura(n, cor(), estilo(), k)
	usar("")
# "" devolve a seta do Windows. O cursor é o do próprio sistema: não atrasa nem em máquina lenta.
func usar(n: String) -> void:
	if estilo() == "seta": n = ""
	if n == _agora: return
	_agora = n; var k: float = float(Dados.cfg.mao_tam) / 48.0; var pt := Vector2(4, 4) if estilo() == "ponteiro" and n != "fechada" else Vector2(14.3, 2.5) if n == "aponta" else Vector2(24, 27)
	for f in [Input.CURSOR_ARROW, Input.CURSOR_POINTING_HAND]:
		if n == "": Input.set_custom_mouse_cursor(null, f)
		else: Input.set_custom_mouse_cursor(_tx[n], f, pt * k)
func pose() -> String: return _agora
# Onde a minha mão aponta na mesa, para os outros verem. null = está num painel ou fora da mesa.
func onde():
	if p.ui == null or p.ui.em_cima() or p.ui.aberta() or not get_window().has_focus() and not p.testando: return null
	if p.gesto in ["orbitar", "arrastar"]: return null
	var m = p.lugar(get_viewport().get_mouse_position(), p.g_origem.keys() if p.gesto == "mover" else []); return p.cena.no_chao(m) if m != null else null
func gesto_de() -> String: return "fechada" if p.gesto == "mover" else "aponta" if p.ferramenta in ["medir", "apontar", "desenhar", "nevoa"] else "aberta"
# ---- As mãos dos outros: uma mão da cor de cada um, sobre o ponto da mesa em que ela está
var _outras := {}; var _tx_outras := {}
func _mostrar_maos(dt: float) -> void:
	var ms: Dictionary = p.rede.maos; var eu: String = p.rede.lugar if p.rede.sou_jogador() else "mestre"
	for l in _outras.keys(): if not ms.has(l) or l == eu: _outras[l].no.queue_free(); _outras.erase(l)
	for l in ms:
		if l == eu: continue
		var x: Dictionary = ms[l]; var cor: String = p.cor_de(l); var dn: Dictionary = Permissao.lugar(p.doc.mesa, l); var nome: String = "Mestre" if l == "mestre" else str(dn.get("nome", ""))
		if not _outras.has(l):
			var no := Node3D.new(); add_child(no); var s := Sprite3D.new(); s.billboard = BaseMaterial3D.BILLBOARD_ENABLED; s.fixed_size = true; s.pixel_size = 0.00062; s.no_depth_test = true; s.render_priority = 40; s.shaded = false; s.centered = false; s.name = "mao"; no.add_child(s)
			var lb := Label3D.new(); lb.font = load("res://fontes/Outfit-Bold.ttf"); lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lb.fixed_size = true; lb.pixel_size = 0.00052; lb.font_size = 40; lb.outline_size = 14; lb.no_depth_test = true; lb.render_priority = 41; lb.outline_render_priority = 40; lb.name = "nome"; lb.offset = Vector2(0, -44); no.add_child(lb)
			_outras[l] = {"no": no, "ch": "", "v": x.v}; no.position = x.v
		var o: Dictionary = _outras[l]; o.v = (o.v as Vector3).lerp(x.v, 1.0 - exp(-14.0 * dt)) if (o.v as Vector3).distance_to(x.v) < 60.0 else x.v; o.no.position = o.v; var ch := cor + str(x.e) + nome
		if o.ch != ch:
			o.ch = ch; var k := cor + str(x.e); if not _tx_outras.has(k): var ant := minha; minha = cor; _tx_outras[k] = textura(x.e if x.e in POSES else "aberta", Color(cor).lerp(Color("f0cda8"), 0.25), "luva", 1.7); minha = ant
			var s: Sprite3D = o.no.get_node("mao"); s.texture = _tx_outras[k]; s.offset = Vector2(-44, -42); var lb: Label3D = o.no.get_node("nome"); lb.text = nome; lb.modulate = Color(cor).lightened(0.35)
func passo() -> void:
	_marcar(); _mostrar_maos(get_process_delta_time())
	if p.testando and not p.has_meta("ver_mao"): return
	if p.ui.em_cima() or p.ui.aberta() or p.ui._ctx.visible: usar("aberta" if estilo() == "ponteiro" and not p.ui.aberta() else ""); return
	if p.gesto in ["mover", "arrastar", "orbitar"]: usar("fechada")
	elif p.ferramenta in ["medir", "apontar", "desenhar", "nevoa"] or p.combate.mirando() or p.combate.marcando(): usar("aponta")
	else: usar("aberta")

# ---------------------------------------------------------------- Olhe aqui: anéis no chão, um sinal por cima e, fora da vista, uma seta na beirada da tela
const DURA := 7.0
var marcas := []                 # [{v, t0, tela: onde está desenhada, fora}]
func apontar(v: Vector3, de_cor := "", nome := "") -> void:
	if de_cor == "": p.rede.apontei(v)
	var co: Color = Color(de_cor) if de_cor != "" else Color(minha) if p.rede.sou_jogador() else Tema.OURO_M
	som("aponta"); marcas.append({"cor": co, "nome": nome, "v": v, "t0": Time.get_ticks_msec(), "tela": Vector2.ZERO, "fora": false}); if marcas.size() > 5: marcas.pop_front()
	var g: float = maxf(3.6, p.cam._d * 0.11)
	for k in 6:
		var n := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2.ONE; n.mesh = pl; n.material_override = PecaCena.marca_de(); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); n.position = v + Vector3(0, 0.06 + k * 0.004, 0); n.scale = Vector3.ONE * 0.2; n.set_instance_shader_parameter("quadro", 0.0); n.set_instance_shader_parameter("cor", Color(co, 1.0)); n.visible = false
		var t := n.create_tween(); t.tween_interval(k * 0.95 if k > 2 else k * 0.28); t.tween_callback(n.show); t.tween_property(n, "scale", Vector3(g, 1, g), 1.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); t.parallel().tween_method(func(a: float): n.set_instance_shader_parameter("cor", Color(co, a)), 1.0, 0.0, 1.3); t.tween_callback(n.queue_free)
func _marcar() -> void:
	if marcas.is_empty(): return
	var a := Time.get_ticks_msec(); marcas = marcas.filter(func(x): return a - x.t0 < DURA * 1000.0); p.ui.sobre.queue_redraw(); if p.ui.mapa.visible: p.ui.mapa.queue_redraw()
func desenhar(s: Control) -> void:
	var c: Camera3D = p.cam.cam; var area: Rect2 = p.ui.livre_de_paineis().grow(-34); var ic := Icones.textura("apontar", 20)
	for x in marcas:
		var t = (Time.get_ticks_msec() - x.t0) / 1000.0; var a := clampf((DURA - t) / 0.6, 0, 1) * clampf(t / 0.15, 0, 1); var atras := c.is_position_behind(x.v); var q := c.unproject_position(x.v); var bate := 1.0 + 0.10 * sin(t * 6.0); var r := 19.0 * bate; x.fora = atras or not area.grow(20).has_point(q); var o := q - Vector2(0, 46 + 5 * absf(sin(t * 3.0))); var d := Vector2.DOWN
		if x.fora:
			var ct := area.get_center(); d = (q - ct) * (-1.0 if atras else 1.0); if atras and d.y < 0: d.y = absf(d.y)
			if d.length() < 1.0: d = Vector2.DOWN
			d = d.normalized(); var k := minf(area.size.x / 2 / maxf(absf(d.x), 0.001), area.size.y / 2 / maxf(absf(d.y), 0.001)); o = ct + d * k
		x.tela = o; var n := d.orthogonal(); var pt := PackedVector2Array([o + d * (r + 12), o + d * (r - 3) + n * 10, o + d * (r - 3) - n * 10])
		s.draw_circle(o, r + 4, Color(0, 0, 0, 0.55 * a), true, -1, true); s.draw_colored_polygon(PackedVector2Array([o + d * (r + 17), o + d * (r - 5) + n * 14, o + d * (r - 5) - n * 14]), Color(0, 0, 0, 0.55 * a)); s.draw_colored_polygon(pt, Color(x.cor, a)); s.draw_circle(o, r, Color(x.cor, a), true, -1, true); s.draw_circle(o, r - 3, Color(0.09, 0.08, 0.07, a), true, -1, true); s.draw_texture_rect(ic, Rect2(o - Vector2(11, 11), Vector2(22, 22)), false, Color(x.cor, a))
		if x.nome != "": Mapa.escrito(s, x.nome, o + Vector2(0, -r - 10), 15, Color(x.cor.lightened(0.35), a))
# Clicar na seta da beirada leva até lá.
func clicou(m: Vector2) -> bool:
	for x in marcas: if x.fora and x.tela.distance_to(m) < 34: p.cam.focar(Vector3(x.v.x, maxf(0.0, x.v.y - p.cena.solo(x.v.x, x.v.z)), x.v.z)); return true
	return false

const OUVIR := [["solta", "Peça"], ["pesada", "Peça pesada"], ["aponta", "Apontar"], ["raio", "Raio"], ["fogo", "Explosão"], ["gelo", "Gelo"], ["sagrado", "Luz sagrada"], ["trevas", "Trevas"], ["tremor", "Tremor"]]
var sons := Som.new()
func som(n: String, forca := 1.0) -> void: sons.toca(n, forca)
