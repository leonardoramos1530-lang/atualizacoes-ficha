class_name Tema
# Aparência: a do visual Requintado do Guia. Ligado ao Guia, usa as cores que o Mestre escolheu lá; sozinho, as últimas que viu.
# vidro neutro sobre a mesa, uma só cor de destaque, Outfit em tudo, Arsenal em versaletes só no título. Cantos 14 (painel) e 9 (botão); pílula nas escolhas.

# Os visuais: d destaque, p painel, o dourado (ou o metal que faz as vezes dele). rp canto do painel, rb do botão, pil da pílula, corta: canto chanfrado, folha: cantos opostos,
# borda: grossura, tex: 1 madeira 2 papel 3 pedra 4 metal 5 couro 6 céu 7 gelo 8 escamas 9 vitral, enf: enfeite, n/r letras do título e do texto.
const VISUAIS := {
	"requintado": {"nome": "Requintado"},
	"medieval": {"nome": "Medieval", "d": "8c1f1f", "p": "211a17", "o": "e2b45a", "rp": 3, "rb": 3, "pil": 4, "borda": 2, "tex": 5, "enf": "dupla", "n": "Palatino Linotype"},
	"quadrado": {"nome": "Quadrado", "d": "c2571a", "p": "1a1b1e", "o": "f0c060", "rp": 0, "rb": 0, "pil": 0, "borda": 1},
	"rustico": {"nome": "Rústico", "d": "9a5a1e", "p": "35231a", "o": "f0c27a", "rp": 7, "rb": 5, "pil": 7, "borda": 3, "tex": 1, "enf": "rebites", "n": "Georgia"},
	"pergaminho": {"nome": "Pergaminho", "d": "8a2b1c", "p": "ead9b5", "o": "7a4a10", "rp": 4, "rb": 4, "pil": 6, "borda": 2, "tex": 2, "enf": "cantos", "n": "Palatino Linotype", "r": "Palatino Linotype"},
	"pedra": {"nome": "Pedra", "d": "4f6b7c", "p": "2e3033", "o": "d8cba4", "rp": 9, "rb": 6, "pil": 7, "borda": 2, "tex": 3, "corta": true},
	"ferro": {"nome": "Anão", "d": "b06a1c", "p": "24272b", "o": "f2b25c", "rp": 11, "rb": 7, "pil": 9, "borda": 2, "tex": 4, "corta": true, "enf": "rebites", "n": "Georgia"},
	"elfico": {"nome": "Élfico", "d": "2f7d5c", "p": "14241f", "o": "cfe3b0", "rp": 20, "rb": 11, "pil": 15, "borda": 1, "folha": true, "enf": "dupla", "n": "Palatino Linotype"},
	"infernal": {"nome": "Infernal", "d": "c23a12", "p": "190e0d", "o": "ff9a4a", "rp": 12, "rb": 8, "pil": 10, "borda": 2, "tex": 3, "corta": true, "enf": "pontas"},
	"arcano": {"nome": "Arcano", "d": "6b3fc0", "p": "171432", "o": "d3bcff", "rp": 16, "rb": 10, "pil": 20, "borda": 1, "tex": 6, "enf": "cantos", "n": "Georgia"},
	"gelo": {"nome": "Vale gelado", "d": "1f7397", "p": "14222e", "o": "bfe6f7", "rp": 12, "rb": 8, "pil": 10, "borda": 1, "tex": 7, "corta": true},
	"gotico": {"nome": "Catedral", "d": "7d1738", "p": "15131c", "o": "d8c3e8", "rp": 5, "rb": 4, "pil": 5, "borda": 2, "tex": 9, "enf": "arcos", "n": "Palatino Linotype"},
	"real": {"nome": "Corte real", "d": "2c479c", "p": "121829", "o": "f4d27a", "rp": 10, "rb": 7, "pil": 12, "borda": 2, "tex": 5, "enf": "coroas", "n": "Palatino Linotype"},
	"grimorio": {"nome": "Grimório", "d": "4c7a28", "p": "1e1726", "o": "c9e48a", "rp": 6, "rb": 6, "pil": 8, "borda": 2, "tex": 5, "enf": "runas", "n": "Georgia"},
	"dragao": {"nome": "Dracônico", "d": "ad2a14", "p": "1b1513", "o": "f3b03c", "rp": 13, "rb": 8, "pil": 10, "borda": 2, "tex": 8, "corta": true, "enf": "pontas", "n": "Georgia"},
	"limpo": {"nome": "Limpo", "d": "3a6ea8", "p": "101114", "o": "e6e6ea", "rp": 18, "rb": 12, "pil": 20, "borda": 0}}
static func visual() -> Dictionary: return VISUAIS.get(Dados.cfg.get("visual", "requintado"), VISUAIS.requintado)
const PADRAO := {"esc": 1, "d": "a3271e", "p": "18181b", "f": "0d0d0f", "c": "252529", "l": "2a2a2d", "b": "5d5d5f", "bs": "38383b", "t": "f3f3f5", "s": "bebec5", "o": "f0c060"}
static var FUNDO := Color("0d0d0f"); static var PAINEL := Color("18181b"); static var CARTAO := Color("252529"); static var SOBRE := Color("36363d"); static var LINHA := Color("2a2a2d"); static var BORDA := Color("5d5d5f"); static var SUTIL := Color("38383b"); static var CAMPO := Color("101013"); static var JANELA := Color("1b1b1f")
static var TINTA := Color("f3f3f5"); static var SUAVE := Color("bebec5"); static var DESTAQUE := Color("a3271e"); static var DESTAQUE2 := Color("b93329"); static var NO_DESTAQUE := Color.WHITE; static var OURO := Color("f0c060"); static var VERDE := Color("5fcf7c"); static var ESCURO := true
const OURO_M := Color("f0c060")      # sobre a mesa, onde o fundo é sempre desenhado escuro
static var usando := {}
static var _vidro: ShaderMaterial

static func contraste(a: Color, b: Color) -> float:
	var l := func(c: Color) -> float: var k := c.srgb_to_linear(); return 0.2126 * k.r + 0.7152 * k.g + 0.0722 * k.b
	var x: float = l.call(a); var y: float = l.call(b); return (maxf(x, y) + 0.05) / (minf(x, y) + 0.05)
# A mesma cor, puxada até dar para ler em cima do painel.
static func le(c: Color, fundo = null) -> Color:
	var f: Color = fundo if fundo != null else CARTAO; var alvo := Color.WHITE if ESCURO else Color.BLACK; var r := c
	for k in 14:
		if contraste(r, f) >= 4.6: break
		r = r.lerp(alvo, 0.12)
	return r
# As cores em uso: as do Guia, ou as que o Mestre escolheu só para o tabuleiro (d = destaque, p = painéis).
static func minhas() -> Dictionary:
	var vi := visual(); var m: Dictionary = Dados.cfg.cores_minhas; var r: Dictionary = PADRAO.merged(Dados.cfg.cores, true) if not vi.has("d") else PADRAO.merged({"d": vi.d, "o": vi.o}, true)
	if vi.has("p") and not m.has("p"): m = m.merged({"p": vi.p})
	if m.has("d"): r.d = m.d
	if m.has("p"):
		var p := Color(m.p); var esc := contraste(Color.WHITE, p) >= 4.0
		for k in 20: if contraste(Color.WHITE if esc else Color.BLACK, p) < 7.5: p = p.lerp(Color.BLACK if esc else Color.WHITE, 0.08)      # cor no meio do caminho é puxada até a letra ler bem
		m = m.merged({"p": p.to_html(false)}, true)
		var t := Color("f4f4f6") if esc else Color("17171a"); var h := func(k: float) -> String: return p.lerp(t, k).to_html(false)
		r.merge({"esc": int(esc), "p": m.p, "f": p.darkened(0.45).to_html(false) if esc else p.lightened(0.4).to_html(false), "c": h.call(0.065), "l": h.call(0.09), "b": h.call(0.34), "bs": h.call(0.16), "t": t.to_html(false), "s": h.call(0.76)}, true)
	return r
static func definir(d: Dictionary) -> bool:
	var n := PADRAO.merged(d, true)
	if n == usando and _vis == Dados.cfg.get("visual", ""): return false
	_vis = Dados.cfg.get("visual", ""); _nova_letra = {}; usando = n; ESCURO = int(n.esc) == 1; DESTAQUE = Color(n.d); FUNDO = Color(n.f); PAINEL = Color(n.p); CARTAO = Color(n.c); LINHA = Color(n.l); BORDA = Color(n.b); SUTIL = Color(n.bs); TINTA = Color(n.t); SUAVE = Color(n.s)
	SOBRE = CARTAO.lerp(TINTA, 0.10); CAMPO = PAINEL.lerp(Color.BLACK, 0.32) if ESCURO else PAINEL.lerp(Color.WHITE, 0.6); JANELA = PAINEL.lerp(TINTA, 0.015); DESTAQUE2 = DESTAQUE.lerp(Color.WHITE, 0.12)
	NO_DESTAQUE = Color.WHITE if contraste(Color.WHITE, DESTAQUE) >= 3.4 else Color("16161a"); OURO = le(Color(n.o)); VERDE = le(Color("5fcf7c")); _vidro = null; return true

static var _vis := "?"; static var _nova_letra := {}
static func fonte(n: String) -> Font:
	var no: String = visual().get("n" if n == "n" else "r", "")
	if no != "":
		if not _nova_letra.has(n): var f := SystemFont.new(); f.font_names = PackedStringArray([no]); f.font_weight = 400 if n == "r" else 700; f.fallbacks = [_outfit("b" if n == "b" else "r")]; _nova_letra[n] = f
		return _nova_letra[n]
	return _outfit(n)
static func _outfit(n: String) -> Font: return load("res://fontes/" + {"r": "Outfit-Regular.ttf", "b": "Outfit-Bold.ttf", "n": "ArsenalSC-Regular.ttf"}[n])
static func caixa(cor: Color, raio := 9, borda := Color.TRANSPARENT, mx := 12, my := 7) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); var vi := visual(); s.bg_color = cor; s.corner_detail = 1 if vi.get("corta", false) and not raio in [15, 16] else 10; _cantos(s, raio, vi); s.content_margin_left = mx; s.content_margin_right = mx; s.content_margin_top = my; s.content_margin_bottom = my
	if borda.a > 0: s.set_border_width_all(1 if raio < 12 or not vi.has("borda") else int(vi.borda)); s.border_color = borda
	return s
# 17 ou mais é pílula, 15 e 16 são bolinhas, de 12 a 14 painel, o resto botão.
static func _cantos(s: StyleBoxFlat, raio: int, vi: Dictionary) -> void:
	if not vi.has("rp") or raio in [0, 15, 16]: s.set_corner_radius_all(raio); return
	var r: float = vi.pil if raio >= 17 else vi.rp * raio / 14.0 if raio >= 12 else vi.rb * raio / 9.0
	if vi.get("folha", false) and raio < 17: s.corner_radius_top_left = int(r * 1.15); s.corner_radius_bottom_right = int(r * 1.15); s.corner_radius_top_right = int(r * 0.25); s.corner_radius_bottom_left = int(r * 0.25)
	else: s.set_corner_radius_all(int(r))

# Placa de vidro: a mesa aparece desfocada atrás, escurecida até as letras lerem bem.
static var _vidro_de := []
const TEX := ["", "float g=texture(ruido,v*vec2(0.0009,0.011)).x*0.6+texture(ruido,v*vec2(0.004,0.05)).y*0.4;float tb=smoothstep(0.0,2.5,mod(v.y+6.0,84.0));k=(g-0.5)*0.34-(1.0-tb)*0.22;",
	"k=(texture(ruido,v*0.0021).x-0.5)*0.16+(texture(ruido,v*0.02).y-0.5)*0.07;", "k=(texture(ruido,v*0.0035).x-0.5)*0.26+(texture(ruido,v*0.021).y-0.5)*0.16;",
	"k=(texture(ruido,v*vec2(0.0007,0.09)).x-0.5)*0.16+(texture(ruido,v*0.002).y-0.5)*0.10;", "k=(texture(ruido,v*0.03).x-0.5)*0.17+(texture(ruido,v*0.003).y-0.5)*0.14;",
	"float e=texture(ruido,v*0.0023).x;c.rgb+=vec3(0.05,0.02,0.13)*smoothstep(0.45,0.8,e);vec2 q=floor(v/3.0);float h=fract(sin(dot(q,vec2(12.9898,78.233)))*43758.5453);c.rgb+=vec3(0.5,0.45,0.7)*step(0.9965,h)*0.6;",
	"k=(texture(ruido,vec2(v.x+v.y*0.6,v.y-v.x*0.3)*vec2(0.0012,0.008)).x-0.5)*0.24;",
	"vec2 q=v/vec2(22.0,15.0);q.x+=0.5*mod(floor(q.y),2.0);vec2 e=vec2(fract(q.x)-0.5,fract(q.y));float r=length(e*vec2(1.0,0.72));k=(0.5-r)*0.20-smoothstep(0.50,0.58,r)*0.10+(texture(ruido,v*0.004).x-0.5)*0.12;",
	"vec2 q=abs(fract(vec2(v.x+v.y,v.x-v.y)/58.0)-0.5);float e=texture(ruido,v*0.0016).x;k=(e-0.5)*0.16-(1.0-smoothstep(0.0,0.018,min(q.x,q.y)))*0.17;c.rgb+=mix(vec3(0.05,0.0,0.03),vec3(0.01,0.02,0.07),smoothstep(0.4,0.6,e))*0.55;"]
static func _codigo(vd: bool, tx: int) -> String:
	var s := "shader_type canvas_item;\nuniform float cheio=0.8;uniform vec3 fundo:source_color;varying vec2 v;uniform sampler2D ruido:repeat_enable,filter_linear;\n"
	if vd: s += "uniform sampler2D tela:hint_screen_texture,filter_linear_mipmap,repeat_disable;\n"
	s += "void vertex(){v=VERTEX;}\nvoid fragment(){vec4 c=COLOR;float k=0.0;" + TEX[tx] + "c.rgb*=1.0+k;"
	if vd: s += "vec3 t=vec3(0.0);vec2 p=SCREEN_PIXEL_SIZE*9.0;for(int i=0;i<8;i++){float a=float(i)*0.785398;t+=textureLod(tela,SCREEN_UV+vec2(cos(a),sin(a))*p,4.0).rgb;}t/=8.0;t=mix(t,fundo,0.35);c.rgb=mix(t,c.rgb,cheio);"
	return s + "COLOR=c;}"
static func vidro() -> ShaderMaterial:
	if _vidro == null or _vidro_de != [Dados.cfg.get("vidro", true), visual().get("tex", 0)]:
		var s := Shader.new(); var tx: int = visual().get("tex", 0); var vd: bool = Dados.cfg.get("vidro", true); _vidro = ShaderMaterial.new(); _vidro.set_shader_parameter("ruido", load("res://texturas/ruido.png")); _vidro.shader = s
		s.code = _codigo(vd, tx)
		_vidro_de = [vd, tx]
	_vidro.set_shader_parameter("cheio", clampf(float(Dados.cfg.get("vidro_forca", 0.8)) + (0.0 if ESCURO else 0.08), 0.0, 1.0) if Dados.cfg.get("vidro", true) else 1.0); _vidro.set_shader_parameter("fundo", FUNDO); return _vidro
static func placa(p: PanelContainer, mx := 12, my := 12, raio := 14, borda = null) -> PanelContainer:
	var vi := visual(); var enf: String = vi.get("enf", ""); var f: int = 8 if enf != "" else 5
	var cx := caixa(PAINEL, raio, (LINHA if not vi.has("borda") else BORDA.lerp(Color(vi.o), 0.25)) if borda == null else borda, maxi(mx, f), maxi(my, f))
	if int(Dados.cfg.get("nivel", 1)) > 0: cx.shadow_color = Color(0, 0, 0, 0.30); cx.shadow_size = 9; cx.shadow_offset = Vector2(0, 3)      # solta a placa da mesa
	p.add_theme_stylebox_override("panel", cx); p.material = vidro()
	if enf != "" and not p.has_meta("enf"): p.set_meta("enf", true); p.draw.connect(func(): enfeite(p))
	return p
# O acabamento de cada visual, riscado por dentro da borda, atrás do conteúdo.
static func enfeite(p: Control) -> void:
	var vi := visual(); var s := p.size; var c := Color(OURO, 0.55); if s.x < 40 or s.y < 30 or p.get_meta("sem_enf", false): return
	var qs := [[Vector2(0, 0), Vector2(1, 1)], [Vector2(s.x, 0), Vector2(-1, 1)], [Vector2(s.x, s.y), Vector2(-1, -1)], [Vector2(0, s.y), Vector2(1, -1)]]
	match vi.get("enf", ""):
		"dupla": var b := caixa(Color.TRANSPARENT, 12, c, 0, 0); b.draw_center = false; b.set_border_width_all(1); p.draw_style_box(b, Rect2(Vector2(4, 4), s - Vector2(8, 8)))
		"rebites": for q in qs: var o: Vector2 = q[0] + q[1] * 7.0; p.draw_circle(o, 2.6, Color(0, 0, 0, 0.55), true, -1, true); p.draw_circle(o - Vector2(0.4, 0.5), 1.9, Color(OURO, 0.8), true, -1, true)
		"cantos":
			for q in qs: var o: Vector2 = q[0] + q[1] * 4.5; var d: Vector2 = q[1]; p.draw_polyline(PackedVector2Array([o + Vector2(d.x * 20, 0), o, o + Vector2(0, d.y * 20)]), c, 1.2, true); var z := o + d * 3.6; p.draw_colored_polygon(PackedVector2Array([z + Vector2(0, -2.4), z + Vector2(2.4, 0), z + Vector2(0, 2.4), z + Vector2(-2.4, 0)]), c)
		"arcos":      # ogivas de igreja nos cantos
			for q in qs:
				var o: Vector2 = q[0] + q[1] * 4.5; var d: Vector2 = q[1]; var l := PackedVector2Array(); for k in 9: var a := PI * 0.5 * k / 8.0; l.append(o + Vector2((1.0 - sin(a)) * d.x, (1.0 - cos(a)) * d.y) * 19.0)
				p.draw_polyline(l, c, 1.2, true); p.draw_polyline(PackedVector2Array([o + Vector2(d.x * 19, 0), o, o + Vector2(0, d.y * 19)]), c, 1.2, true); p.draw_circle(o + d * 4.6, 1.7, c, true, -1, true)
		"coroas":
			var b := caixa(Color.TRANSPARENT, 12, Color(OURO, 0.40), 0, 0); b.draw_center = false; b.set_border_width_all(1); p.draw_style_box(b, Rect2(Vector2(4, 4), s - Vector2(8, 8)))
			if s.x > 150: var o := Vector2(s.x / 2, 4.5); p.draw_rect(Rect2(o - Vector2(11, 2), Vector2(22, 4)), PAINEL); p.draw_colored_polygon(PackedVector2Array([o + Vector2(-7, 3), o + Vector2(-8, -3.5), o + Vector2(-3.5, -0.5), o + Vector2(0, -4.5), o + Vector2(3.5, -0.5), o + Vector2(8, -3.5), o + Vector2(7, 3)]), Color(OURO, 0.9))
		"runas":
			for q in qs: var o: Vector2 = q[0] + q[1] * 5.0; var d: Vector2 = q[1]; p.draw_polyline(PackedVector2Array([o + Vector2(d.x * 22, 0), o, o + Vector2(0, d.y * 22)]), c, 1.2, true); p.draw_polyline(PackedVector2Array([o + Vector2(d.x * 5, d.y * 12), o + Vector2(d.x * 5, d.y * 4), o + Vector2(d.x * 9, d.y * 8), o + Vector2(d.x * 5, d.y * 9)]), c, 1.2, true); p.draw_polyline(PackedVector2Array([o + Vector2(d.x * 13, d.y * 4), o + Vector2(d.x * 16, d.y * 8), o + Vector2(d.x * 19, d.y * 4)]), c, 1.2, true)
		"pontas":
			for q in qs: var d: Vector2 = q[1]; var o: Vector2 = q[0]; var r: float = vi.rp; p.draw_colored_polygon(PackedVector2Array([o + Vector2(d.x * r * 1.5, 0), o + Vector2(d.x * r * 0.5, d.y * r * 0.5) - d * 6.0, o + Vector2(0, d.y * r * 1.5), o + d * r * 0.55]), Color(DESTAQUE2, 0.95))

# A beirada que acende quando o mouse passa: puxa para o metal do visual.
static func beira_viva() -> Color: return BORDA.lerp(OURO, 0.42)
static func criar() -> Theme:
	var t := Theme.new(); t.default_font = fonte("r"); t.default_font_size = 16
	for c in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", c, caixa(CARTAO, 9, SUTIL)); t.set_stylebox("hover", c, caixa(SOBRE, 9, beira_viva())); t.set_stylebox("pressed", c, caixa(DESTAQUE, 9, DESTAQUE)); t.set_stylebox("hover_pressed", c, caixa(DESTAQUE2, 9, DESTAQUE2)); t.set_stylebox("disabled", c, caixa(PAINEL.lerp(CARTAO, 0.4), 9, LINHA)); t.set_stylebox("focus", c, caixa(Color.TRANSPARENT, 9, OURO))
		for q in ["font", "icon"]:
			var a: String = "_color" if q == "font" else "_color"
			for e in [q + a if q == "font" else "icon_normal_color", q + "_hover" + a, q + "_focus" + a]: t.set_color(e, c, TINTA)
			t.set_color(q + "_pressed" + a, c, NO_DESTAQUE); t.set_color(q + "_hover_pressed" + a, c, NO_DESTAQUE); t.set_color(q + "_disabled" + a, c, SUAVE.lerp(PAINEL, 0.35))
		t.set_constant("h_separation", c, 7)
	t.set_icon("arrow", "OptionButton", Icones.de_svg("<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24'><path d='M6 9l6 6 6-6' fill='none' stroke='#%s' stroke-width='3' stroke-linecap='round' stroke-linejoin='round'/></svg>" % SUAVE.to_html(false), 0.7)); t.set_constant("arrow_margin", "OptionButton", 10)
	t.set_color("font_color", "Label", TINTA)
	t.set_stylebox("normal", "LineEdit", caixa(CAMPO, 9, SUTIL)); t.set_stylebox("focus", "LineEdit", caixa(CAMPO, 9, DESTAQUE2)); t.set_color("font_color", "LineEdit", TINTA); t.set_color("font_placeholder_color", "LineEdit", SUAVE.lerp(PAINEL, 0.18)); t.set_color("caret_color", "LineEdit", OURO); t.set_color("selection_color", "LineEdit", Color(DESTAQUE, 0.6)); t.set_color("clear_button_color", "LineEdit", SUAVE)
	t.set_stylebox("panel", "PanelContainer", caixa(PAINEL, 14, LINHA, 12, 12))
	t.set_stylebox("panel", "PopupMenu", caixa(JANELA, 12, SUTIL, 7, 7)); t.set_stylebox("hover", "PopupMenu", caixa(DESTAQUE, 7)); t.set_color("font_color", "PopupMenu", TINTA); t.set_color("font_hover_color", "PopupMenu", NO_DESTAQUE); t.set_color("font_accelerator_color", "PopupMenu", SUAVE); t.set_color("font_disabled_color", "PopupMenu", SUAVE.lerp(PAINEL, 0.3)); t.set_color("font_separator_color", "PopupMenu", OURO); t.set_constant("v_separation", "PopupMenu", 9); t.set_constant("h_separation", "PopupMenu", 10); t.set_constant("item_start_padding", "PopupMenu", 8); t.set_constant("item_end_padding", "PopupMenu", 10); t.set_constant("icon_max_width", "PopupMenu", 18)
	var sp := StyleBoxLine.new(); sp.color = SUTIL; sp.grow_begin = -6; sp.grow_end = -6; t.set_stylebox("separator", "PopupMenu", sp)
	t.set_stylebox("panel", "TooltipPanel", caixa(JANELA, 9, SUTIL, 11, 7)); t.set_color("font_color", "TooltipLabel", TINTA); t.set_font_size("font_size", "TooltipLabel", 15)
	var tr := caixa(SOBRE, 4, Color.TRANSPARENT, 0, 3); var ch := caixa(DESTAQUE2, 4, Color.TRANSPARENT, 0, 3); var bola := func(cor: Color, r: float) -> Texture2D: return Icones.de_svg("<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 20 20'><circle cx='10' cy='10' r='%s' fill='#%s' stroke='#%s' stroke-width='2'/></svg>" % [r, cor.to_html(false), PAINEL.to_html(false)], 1.0)
	t.set_stylebox("slider", "HSlider", tr); t.set_stylebox("grabber_area", "HSlider", ch); t.set_stylebox("grabber_area_highlight", "HSlider", ch); t.set_icon("grabber", "HSlider", bola.call(TINTA, 7.5)); t.set_icon("grabber_highlight", "HSlider", bola.call(TINTA, 9)); t.set_icon("grabber_disabled", "HSlider", bola.call(SUAVE, 7.5))
	for on in [true, false]:
		var im := Icones.de_svg("<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 44 24'><rect x='1' y='1' width='42' height='22' rx='11' fill='#%s' stroke='#%s' stroke-width='1.200'/><circle cx='%d' cy='12' r='7.500' fill='#%s'/></svg>" % [(DESTAQUE if on else CAMPO).to_html(false), (DESTAQUE2 if on else BORDA).to_html(false), 32 if on else 12, (NO_DESTAQUE if on else SUAVE).to_html(false)], 1.0)
		for e in ["checked" if on else "unchecked", "checked_disabled" if on else "unchecked_disabled"]: t.set_icon(e, "CheckButton", im)
	for e in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]: t.set_stylebox(e, "CheckButton", StyleBoxEmpty.new())
	for e in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]: t.set_color(e, "CheckButton", TINTA)
	t.set_stylebox("scroll", "VScrollBar", caixa(Color.TRANSPARENT, 4, Color.TRANSPARENT, 4, 0)); t.set_stylebox("grabber", "VScrollBar", caixa(BORDA, 4)); t.set_stylebox("grabber_highlight", "VScrollBar", caixa(SUAVE, 4)); t.set_stylebox("grabber_pressed", "VScrollBar", caixa(DESTAQUE2, 4))
	t.set_stylebox("scroll", "HScrollBar", caixa(Color.TRANSPARENT, 4, Color.TRANSPARENT, 0, 3)); t.set_stylebox("grabber", "HScrollBar", caixa(BORDA, 3)); t.set_stylebox("grabber_highlight", "HScrollBar", caixa(SUAVE, 3)); t.set_stylebox("grabber_pressed", "HScrollBar", caixa(DESTAQUE2, 3))
	var ls := StyleBoxLine.new(); ls.color = SUTIL; t.set_stylebox("separator", "HSeparator", ls); var lv := StyleBoxLine.new(); lv.color = SUTIL; lv.vertical = true; t.set_stylebox("separator", "VSeparator", lv)
	t.set_constant("separation", "HBoxContainer", 8); t.set_constant("separation", "VBoxContainer", 8); t.set_constant("h_separation", "GridContainer", 8); t.set_constant("v_separation", "GridContainer", 8)
	return t

static func rotulo(txt: String, tam := 16, cor = null, f := "r") -> Label:
	var l := Label.new(); l.text = txt; l.add_theme_font_size_override("font_size", tam); l.add_theme_color_override("font_color", TINTA if cor == null else cor)
	if f != "r": l.add_theme_font_override("font", fonte(f))
	return l
static func quebra(txt: String, tam := 15, cor = null, f := "r") -> Label: var l := rotulo(txt, tam, SUAVE if cor == null else cor, f); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return l
static func botao(txt: String, f: Callable, forte := false, dica := "", icone := "") -> Button:
	var b := Button.new(); b.text = txt; b.tooltip_text = dica; b.focus_mode = Control.FOCUS_NONE; b.pressed.connect(f); b.custom_minimum_size.y = 36
	if icone != "" and txt != "": _junto(b, icone, 18, 12, forte)
	elif icone != "": por_icone(b, icone, 18)
	if forte:
		if icone == "" or txt == "": b.add_theme_stylebox_override("normal", caixa(DESTAQUE, 9, DESTAQUE)); b.add_theme_stylebox_override("hover", caixa(DESTAQUE2, 9, DESTAQUE2.lerp(OURO, 0.5)))
		b.add_theme_font_override("font", fonte("b"))
		for e in ["font_color", "font_hover_color", "icon_normal_color", "icon_hover_color"]: b.add_theme_color_override(e, NO_DESTAQUE)
	return b
# Ícone colado ao texto: o Button do Godot encosta o ícone na borda e deixa o texto longe dele em botões largos.
static func _junto(b: Button, n: String, tam: int, mx: int, forte := false) -> void:
	var tx := Icones.textura(n, tam); var sob := tam + 7
	for e in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var s: StyleBoxFlat = {"normal": caixa(DESTAQUE, 9, DESTAQUE) if forte else caixa(CARTAO, 9, SUTIL), "hover": caixa(DESTAQUE2, 9, DESTAQUE2.lerp(OURO, 0.5)) if forte else caixa(SOBRE, 9, beira_viva()), "pressed": caixa(DESTAQUE, 9, DESTAQUE), "hover_pressed": caixa(DESTAQUE2, 9, DESTAQUE2), "disabled": caixa(PAINEL.lerp(CARTAO, 0.4), 9, LINHA)}[e]
		s.content_margin_left = mx + sob; s.content_margin_right = mx; b.add_theme_stylebox_override(e, s)
	_desenha_icone(b, tx, tam, mx)
static func _desenha_icone(b: Button, tx: Texture2D, tam: int, mx: int) -> void:
	var sob := tam + 7
	b.draw.connect(func():
		var w := b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x; var x: float = mx if b.alignment == HORIZONTAL_ALIGNMENT_LEFT else roundf((b.size.x - w - sob) / 2.0); var m := b.get_draw_mode()
		var c := b.get_theme_color({BaseButton.DRAW_PRESSED: "font_pressed_color", BaseButton.DRAW_HOVER: "font_hover_color", BaseButton.DRAW_DISABLED: "font_disabled_color", BaseButton.DRAW_HOVER_PRESSED: "font_hover_pressed_color"}.get(m, "font_color"))
		b.draw_texture_rect(tx, Rect2(x, roundf((b.size.y - tam) / 2.0), tam, tam), false, c))
static func por_icone(b: Button, n: String, tam := 18) -> void: b.icon = Icones.textura(n, tam); b.add_theme_constant_override("icon_max_width", tam)
static func bt_icone(n: String, dica: String, f: Callable, tam := 36) -> Button:
	var b := botao("", f, false, dica, n); b.custom_minimum_size = Vector2(tam, tam); b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for e in ["normal", "hover", "pressed", "hover_pressed", "disabled"]: var cx: StyleBoxFlat = {"normal": caixa(CARTAO, 9, SUTIL, 6, 6), "hover": caixa(SOBRE, 9, beira_viva(), 6, 6), "pressed": caixa(DESTAQUE, 9, DESTAQUE, 6, 6), "hover_pressed": caixa(DESTAQUE2, 9, DESTAQUE2, 6, 6), "disabled": caixa(PAINEL.lerp(CARTAO, 0.4), 9, LINHA, 6, 6)}[e]; b.add_theme_stylebox_override(e, cx)
	return b
static func chave(txt: String, f: Callable, dica := "", icone := "") -> Button: var b := botao(txt, f, false, dica, icone); b.toggle_mode = true; return b
static func liga(on: bool, f: Callable) -> CheckButton: var b := CheckButton.new(); b.focus_mode = Control.FOCUS_NONE; b.button_pressed = on; b.toggled.connect(f); return b

# Escolha em pílula: uma só acesa. ops = [[valor, texto, ícone]].
static func pilula(ops: Array, atual, f: Callable, letra := 15, folga := 10) -> PanelContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", caixa(CAMPO, 20, SUTIL, 3, 3)); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 2); p.add_child(h); var bs := {}
	for o in ops:
		var b := Button.new(); b.text = o[1]; b.toggle_mode = true; b.focus_mode = Control.FOCUS_NONE; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size.y = 30; b.add_theme_font_size_override("font_size", letra); b.add_theme_font_override("font", fonte("b"))
		var ic: bool = o.size() > 2 and o[2] != ""
		if ic: _desenha_icone(b, Icones.textura(o[2], 17), 17, folga)
		b.add_theme_stylebox_override("normal", caixa(Color.TRANSPARENT, 17, Color.TRANSPARENT, folga, 4)); b.add_theme_stylebox_override("hover", caixa(SOBRE, 17, Color.TRANSPARENT, folga, 4)); b.add_theme_stylebox_override("pressed", caixa(DESTAQUE, 17, Color.TRANSPARENT, folga, 4)); b.add_theme_stylebox_override("hover_pressed", caixa(DESTAQUE2, 17, Color.TRANSPARENT, folga, 4)); b.add_theme_color_override("font_color", SUAVE); 
		if ic: for e in ["normal", "hover", "pressed", "hover_pressed"]: b.get_theme_stylebox(e).content_margin_left += 24
		var v = o[0]; b.pressed.connect(func(): marcar(p, v); f.call(v)); h.add_child(b); bs[v] = b
	p.set_meta("bs", bs); marcar(p, atual); return p
static func marcar(p: PanelContainer, v) -> void: var bs: Dictionary = p.get_meta("bs"); for k in bs: bs[k].set_pressed_no_signal(typeof(k) == typeof(v) and k == v or (k is float or k is int) and (v is float or v is int) and is_equal_approx(k, v))

# Título dourado, do mesmo desenho do "GUIA DO MESTRE".
static func dourado(txt: String, tam: int) -> Label:
	var l := rotulo(txt, tam, Color.WHITE, "n"); var s := Shader.new(); s.code = "shader_type canvas_item;\nuniform float alto=40.0;uniform float claro=0.0;varying float y;\nvoid vertex(){y=VERTEX.y/alto;}\nvoid fragment(){vec3 a=mix(vec3(1.0,0.93,0.70),vec3(0.66,0.42,0.08),claro),b=mix(vec3(0.93,0.71,0.32),vec3(0.52,0.31,0.05),claro),c=mix(vec3(0.72,0.45,0.15),vec3(0.36,0.20,0.03),claro);float t=clamp((y-0.18)/0.64,0.0,1.0);COLOR.rgb=t<0.5?mix(a,b,t*2.0):mix(b,c,t*2.0-1.0);}"
	var m := ShaderMaterial.new(); m.shader = s; m.set_shader_parameter("alto", tam * 1.2); m.set_shader_parameter("claro", 0.0 if ESCURO else 1.0); l.material = m; return l
# Quadro com o ícone, como nos cartões do menu do Guia.
static func quadro(n: String, tam := 40, aceso := false) -> PanelContainer:
	var p := PanelContainer.new(); p.custom_minimum_size = Vector2(tam, tam); p.size_flags_vertical = Control.SIZE_SHRINK_CENTER; p.add_theme_stylebox_override("panel", caixa(DESTAQUE if aceso else SOBRE, 10, Color.TRANSPARENT, 0, 0)); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; var i := TextureRect.new(); i.texture = Icones.textura(n, int(tam * 0.5)); i.modulate = NO_DESTAQUE if aceso else TINTA; i.custom_minimum_size = Vector2.ONE * int(tam * 0.5); i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; i.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; i.size_flags_vertical = Control.SIZE_SHRINK_CENTER; i.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(i); return p
