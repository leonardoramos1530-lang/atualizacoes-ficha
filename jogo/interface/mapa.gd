class_name Mapa
extends Control
# O mapa aberto: a mesa ou o mundo visto de cima, com as peças, os lugares e as marcas do Mestre. Clicar leva a câmera; arrastar anda pelo mapa (o botão do meio sempre arrasta); dois cliques chegam perto.

const ICONES := [["bandeira", "Bandeira"], ["espada", "Luta"], ["castelo", "Castelo"], ["estrela", "Estrela"], ["fogo", "Fogueira"], ["pinheiro", "Mata"], ["agua", "Água"], ["pessoa", "Pessoa"], ["escudo", "Guarda"], ["coracao", "Aliado"]]
const CORES := ["f0c060", "e8503a", "5fcf7c", "5aa8f0", "c08af0", "f4f4f6"]
var p; var ui: Interface
var c := Vector2.ZERO; var z := 1.0; var modo := "andar"; var vista := "pecas"
var _m0 := Vector2.ZERO; var _c0 := Vector2.ZERO; var _ap := false; var _andou := false; var _constroi := false; var _sobre := {}
var lista: VBoxContainer; var busca := LineEdit.new(); var _ch := ""; var area := Control.new(); var _nomes := []
var _chao := Fundo.new(); var topo := Control.new()      # o chão embaixo, e por cima dele o que muda toda hora
# ---------------------------------------------------------------- Partes que o minimapa também usa
# Junta a cor da telha com a luz do relevo (que vem na transparência) e recorta na forma do mapa: meio = metade do lado, canto = raio dos cantos (igual ao meio, vira um círculo). relevo negativo: só recorta.
const SOMBRA := "shader_type canvas_item;\nuniform float relevo=1.0;uniform vec2 centro=vec2(0.0);uniform vec2 meio=vec2(100000.0);uniform float canto=0.0;varying vec2 g;\nvoid vertex(){g=(MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy;}\nvoid fragment(){vec4 c=COLOR;if(relevo>=0.0){c.rgb*=mix(1.0,c.a*2.0,relevo);c.a=1.0;}vec2 q=abs(g-centro)-meio+canto;float d=length(max(q,vec2(0.0)))+min(max(q.x,q.y),0.0)-canto;c.a*=clamp(0.5-d,0.0,1.0);COLOR=c;}"
static var _sh: Shader
static func tinta_de(relevo: float) -> ShaderMaterial:
	if _sh == null: _sh = Shader.new(); _sh.code = SOMBRA
	var m := ShaderMaterial.new(); m.shader = _sh; m.set_shader_parameter("relevo", relevo); return m
static func camada(k: String) -> bool: return Dados.cfg.get("mapa_camadas", {}).get(k, true)

# O fundo do mapa: terreno, rios e estradas num nó só deles, maior do que a janela. Andar e girar só muda o nó de lugar; ele se desenha de novo quando a folga acaba, o zoom muda ou chega telha nova.
class Fundo extends Control:
	var mu: Mundo; var quem := "mini"; var folga := 0.25; var linhas := Control.new()
	var _cr := Vector2.INF; var _zr := 1.0; var _novo := true; var _t := 0.0
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE; linhas.mouse_filter = MOUSE_FILTER_IGNORE; material = Mapa.tinta_de(1.0); linhas.material = Mapa.tinta_de(-1.0); add_child(linhas); linhas.draw.connect(_riscos)
	func ligar(m: Mundo, q: String) -> void: mu = m; quem = q; mu.telha_nova.connect(_chegou)
	func _chegou() -> void: _novo = true
	func _exit_tree() -> void: if mu: mu.mapa_larga(quem, get_instance_id())
	func recorte(centro: Vector2, meio: Vector2, canto: float) -> void:
		for m: ShaderMaterial in [material, linhas.material]: m.set_shader_parameter("centro", centro); m.set_shader_parameter("meio", meio); m.set_shader_parameter("canto", canto)
	func de_novo() -> void: _cr = Vector2.INF
	# c: ponto do mundo no centro; zo: pontos por metro; tela: o que tem de ficar coberto; onde: o centro no nó de cima; ang: giro.
	func olhar(c: Vector2, zo: float, tela: Vector2, onde: Vector2, ang: float, dt: float) -> void:
		_t -= dt; var t := (tela * (1.0 + 2.0 * folga)).ceil()
		if t != size: size = t; pivot_offset = t / 2.0; linhas.size = t; _cr = Vector2.INF
		if not _cr.is_finite() or zo != _zr or absf(c.x - _cr.x) * zo > tela.x * folga or absf(c.y - _cr.y) * zo > tela.y * folga or _novo and _t <= 0.0:
			_cr = c; _zr = zo; _novo = false; _t = 0.12; queue_redraw(); linhas.queue_redraw()
		rotation = ang; position = onde - t / 2.0 + ((_cr - c) * zo).rotated(ang)
	func _draw() -> void:
		if mu and mu.ligado and _cr.is_finite(): draw_rect(Rect2(Vector2.ZERO, size), Color(0.10, 0.105, 0.12, 0.5)); Mapa.chao(self, mu, _cr, _zr, quem)
	func _riscos() -> void: if mu and mu.ligado and _cr.is_finite(): Mapa.linhas(linhas, mu, _cr, _zr)

static func nivel_de(zo: float) -> int: return clampi(floori(-log(zo) / log(2.0) + (0.9 if Cenario.leve() else 0.5)), -3, 9)
static func _perto_antes(a: Array, b: Array) -> bool: return a[0] < b[0]
static func chao(s: Control, mu: Mundo, cen: Vector2, zo: float, quem: String) -> void:
	var n := nivel_de(zo); var al := s.size / zo; var a := cen - al / 2.0; var b := a + al; var meio := s.size / 2.0; var gro := []; var fin := []; var uso := {}
	var g := mini(n + 3, 11); var lg := Mundo.TEL * pow(2.0, g)      # primeiro o grosso, que cobre a tela com poucas telhas; depois o fino, do centro para fora
	for i in range(floori(a.x / lg), floori(b.x / lg) + 1):
		for j in range(floori(a.y / lg), floori(b.y / lg) + 1):
			var k := Vector3i(g, i, j); if mu._tel.has(k): uso[k] = true
			if not mu.telha_boa(k): gro.append([(Vector2(i + 0.5, j + 0.5) * lg - cen).length_squared(), k])
	var l := Mundo.TEL * pow(2.0, n)
	for i in range(floori(a.x / l), floori(b.x / l) + 1):
		for j in range(floori(a.y / l), floori(b.y / l) + 1):
			var k := Vector3i(n, i, j); var r := Rect2((Vector2(i, j) * l - cen) * zo + meio, Vector2.ONE * (l * zo + 0.7)); var t := mu.telha_de(n, i, j)
			if not mu.telha_boa(k): fin.append([(Vector2(i + 0.5, j + 0.5) * l - cen).length_squared(), k])
			if t: uso[k] = true; s.draw_texture_rect(t, r, false)
			else: _remenda(s, mu, k, r, uso)
	gro.sort_custom(_perto_antes); fin.sort_custom(_perto_antes); mu.mapa_pede(quem, s.get_instance_id(), (gro + fin).map(func(x): return x[1]), uso)
# Enquanto a telha fina não vem, aparece o pedaço da mais grossa, ou as quatro mais finas que já existirem.
static func _remenda(s: Control, mu: Mundo, k: Vector3i, r: Rect2, uso: Dictionary) -> void:
	for q in range(1, 7):
		var e := 1 << q; var pi := Vector3i(k.x + q, floori(k.y / float(e)), floori(k.z / float(e))); var tp := mu.telha_de(pi.x, pi.y, pi.z)
		if tp: var w := Mundo.TEL / float(e); uso[pi] = true; s.draw_texture_rect_region(tp, r, Rect2((k.y - pi.y * e) * w, (k.z - pi.z * e) * w, w, w)); return
	for a in 2:
		for b in 2:
			var fi := Vector3i(k.x - 1, k.y * 2 + a, k.z * 2 + b); var tf := mu.telha_de(fi.x, fi.y, fi.z)
			if tf: uso[fi] = true; s.draw_texture_rect(tf, Rect2(r.position + Vector2(a, b) * r.size / 2.0, r.size / 2.0), false)
static func linhas(s: Control, mu: Mundo, cen: Vector2, zo: float) -> void:
	var todas := mu.linhas_mapa(Rect2(cen - s.size / zo / 2.0, s.size / zo).grow(4.0)); var liso: bool = todas.size() < 160; var xf := Transform2D(0.0, Vector2(zo, zo), 0.0, s.size / 2.0 - cen * zo); var ag := mu.cor_agua(); var fio := []
	for l in todas: fio.append([xf * Mundo.enxuta(l, zo), l[1] * zo, l[2] == "rio"])
	for rio in [true, false]:      # as estradas passam por cima dos rios
		for l in fio:
			if l[2] != rio or l[0].size() < 2: continue
			var w: float = clampf(l[1] * (2.0 if rio else 1.6), 2.2 if rio else 1.8, 400.0)
			s.draw_polyline(l[0], Color(ag.darkened(0.42), 0.85) if rio else Color(0.24, 0.16, 0.09, 0.8), w + minf(2.4, 1.2 + w * 0.2), liso)
		for l in fio:
			if l[2] != rio or l[0].size() < 2: continue
			var w: float = clampf(l[1] * (2.0 if rio else 1.6), 2.2 if rio else 1.8, 400.0); s.draw_polyline(l[0], ag if rio else Color("e6cd9c"), w, liso)
# Onde está a mão de cada um que joga agora: [{v, cor, nome}]. Quem ainda não manda a mão não aparece.
static func maos_de(p) -> Array:
	var r := []; var l = p.rede.get("maos"); if not l is Dictionary: return r
	for id in l:
		var x = l[id]; if not x is Dictionary or not x.get("v") is Vector3 or id == p.cena.mesinhas.eu: continue
		var nome := "Mestre" if id == "mestre" else "Alguém"; for y in p.doc.mesa.lugares.lista: if y.id == id: nome = y.nome
		r.append({"v": x.v, "cor": Color(p.cor_de(id)), "nome": nome, "lugar": id})
	return r
static func mao(s: Control, o: Vector2, cor: Color, r: float) -> void:
	s.draw_circle(o, r + 2.0, Color(0, 0, 0, 0.75), true, -1, true); s.draw_circle(o, r, cor, true, -1, true); s.draw_texture_rect(Icones.textura("mao", 20), Rect2(o - Vector2.ONE * r * 0.74, Vector2.ONE * r * 1.48), false, Pessoas.letra(cor))
# O selo de uma cidade, um castelo ou uma masmorra.
const SELO := {"cidade": "cidade", "burgo": "cidade", "vila": "casa", "castelo": "castelo", "masmorra": "masmorra"}
static func selo(s: Control, o: Vector2, t: String, r: float) -> void:
	s.draw_circle(o + Vector2(0, 1), r + 2.0, Color(0, 0, 0, 0.55), true, -1, true); s.draw_circle(o, r + 0.8, Color("5a3d22"), true, -1, true); s.draw_circle(o, r - 0.6, Color("f1e4c4") if t != "masmorra" else Color("d9cbb4"), true, -1, true)
	s.draw_texture_rect(Icones.textura(SELO.get(t, "casa"), 20), Rect2(o - Vector2.ONE * r * 0.74, Vector2.ONE * r * 1.48), false, Color("3a2413"))
static func visao(s: Control, p, para: Callable) -> void:
	var cam: Camera3D = p.cam.cam; var t: Vector2 = p.get_viewport().get_visible_rect().size; var q := PackedVector2Array()
	for x in [Vector2(0, t.y), Vector2(t.x, t.y), Vector2(t.x, 0), Vector2.ZERO]:
		var d := cam.project_ray_normal(x); var o := cam.project_ray_origin(x); var k := o.y / -d.y if d.y < -0.02 else 1e6; k = minf(k, maxf(260.0, p.cam._d * 3.0)); q.append(para.call(o + d * k))
	if Geometry2D.triangulate_polygon(q).is_empty(): return
	s.draw_colored_polygon(q, Color(1, 1, 1, 0.10)); q.append(q[0]); s.draw_polyline(q, Color(1, 1, 1, 0.6), 1.5, true)
static func marca(s: Control, o: Vector2, m: Dictionary, r: float) -> void:      # alfinete com ícone
	var co := Color(m.get("cor", "f0c060")); var k := o - Vector2(0, r * 1.7)
	s.draw_colored_polygon(PackedVector2Array([o, k + Vector2(-r * 0.86, r * 0.5), k + Vector2(r * 0.86, r * 0.5)]), Color(0, 0, 0, 0.8)); s.draw_circle(k, r + 1.5, Color(0, 0, 0, 0.8), true, -1, true)
	s.draw_colored_polygon(PackedVector2Array([o - Vector2(0, 3), k + Vector2(-r * 0.6, r * 0.6), k + Vector2(r * 0.6, r * 0.6)]), co); s.draw_circle(k, r, co, true, -1, true); s.draw_circle(k, r * 0.78, Color("17171b"), true, -1, true); s.draw_texture_rect(Icones.textura(m.get("icone", "bandeira"), 20), Rect2(k - Vector2.ONE * r * 0.55, Vector2.ONE * r * 1.1), false, co)
static func escrito(s: Control, t: String, o: Vector2, tam: int, cor: Color, meio := true, letra := "b") -> void:
	var f := Tema.fonte(letra); var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x; var q := o - Vector2(w / 2 if meio else 0.0, 0)
	s.draw_string_outline(f, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, Color(0, 0, 0, 0.82)); s.draw_string(f, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)
static func disco(s: Control, tx: Texture2D, o: Vector2, r: float, borda: Color, grosso := 2.5) -> void:
	s.draw_circle(o, r + grosso, Color(0, 0, 0, 0.7), true, -1, true); s.draw_circle(o, r + grosso - 1.0, borda, true, -1, true)
	if tx == null: return
	var v := PackedVector2Array(); var u := PackedVector2Array(); var asp := tx.get_width() / float(maxi(1, tx.get_height())); var e := Vector2(minf(1.0, 1.0 / asp), minf(1.0, asp)) * 0.5
	for k in 24: var d := Vector2.from_angle(TAU * k / 24); v.append(o + d * (r - 1.0)); u.append(Vector2(0.5, 0.5 if asp >= 1.0 else minf(0.5, e.y)) + d * e)
	s.draw_circle(o, r - 0.5, Color("2a2a30"), true, -1, true); s.draw_polygon(v, PackedColorArray([Color.WHITE]), u, tx)

# ---------------------------------------------------------------- Montagem
const CAMADAS := [["pecas", "token", "Peças"], ["jogadores", "grupo", "Jogadores ligados"], ["marcas", "bandeira", "Marcas"], ["nomes", "livro", "Lugares e nomes"], ["estradas", "pincel", "Estradas e rios"], ["malha", "malha", "Malha"], ["relevo", "construir", "Relevo e curvas de nível"]]
func montar(pr, u: Interface, corpo: VBoxContainer) -> void:
	p = pr; ui = u; _mu = p.cena.mundo.ligado; c = Vector2(p.cam._a.x, p.cam._a.z); var mu: Mundo = p.cena.mundo; area.custom_minimum_size = Vector2(300, 200)
	var b := HBoxContainer.new(); corpo.add_child(b); b.add_theme_constant_override("separation", 6)
	var ops := [["andar", "Ir", "mao"], ["apontar", "Apontar", "apontar"], ["marcar", "Marcar", "bandeira"], ["medir", "Medir", "medir"]]
	if ui.construir.vale(): ops.append(["construir", "Construir", "construir"])
	if p.ferramenta == "construir" and ui.construir.vale(): modo = "construir"
	b.add_child(Tema.pilula(ops, modo, func(k): _troca(k), 14, 9)); var e := Control.new(); e.size_flags_horizontal = SIZE_EXPAND_FILL; b.add_child(e)
	b.add_child(Tema.bt_icone("camera", "Onde a câmera está", func(): c = Vector2(p.cam._a.x, p.cam._a.z); _re())); b.add_child(Tema.bt_icone("partes", "Ver tudo", tudo)); b.add_child(Tema.bt_icone("menos", "Afastar", func(): _zoom(0.62, area.size / 2))); b.add_child(Tema.bt_icone("mais", "Aproximar", func(): _zoom(1.6, area.size / 2)))
	var h := HBoxContainer.new(); h.size_flags_vertical = SIZE_EXPAND_FILL; h.add_theme_constant_override("separation", 12); corpo.add_child(h)
	var v := VBoxContainer.new(); v.custom_minimum_size.x = 250; h.add_child(v); v.add_child(Tema.pilula([["pecas", "Peças"], ["lugares", "Lugares"], ["marcas", "Marcas"]] if mu.ligado else [["pecas", "Peças"], ["marcas", "Marcas"]], vista, func(k): vista = k; _listar(true), 14, 8))
	busca.placeholder_text = "Procurar"; busca.clear_button_enabled = true; busca.text_changed.connect(func(_t): _listar(true)); v.add_child(busca); var r := ScrollContainer.new(); r.size_flags_vertical = SIZE_EXPAND_FILL; r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(r); lista = VBoxContainer.new(); lista.size_flags_horizontal = SIZE_EXPAND_FILL; lista.add_theme_constant_override("separation", 4); r.add_child(lista)
	v.add_child(Tema.rotulo("Mostrar no mapa", 14, Tema.OURO, "b")); var cm := HBoxContainer.new(); cm.add_theme_constant_override("separation", 4); v.add_child(cm)
	for x in CAMADAS:
		if not mu.ligado and x[0] in ["nomes", "estradas", "relevo"]: continue
		var bt := Tema.chave("", func(): pass, x[2], x[1]); bt.custom_minimum_size = Vector2(32, 32); bt.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; bt.set_pressed_no_signal(camada(x[0])); for q in ["normal", "hover", "pressed", "hover_pressed"]: var cx: StyleBoxFlat = Tema.caixa(Tema.DESTAQUE if "pressed" in q else Tema.SOBRE if q == "hover" else Tema.CARTAO, 9, Tema.SUTIL, 4, 4); bt.add_theme_stylebox_override(q, cx)
		bt.toggled.connect(func(on): Dados.cfg.mapa_camadas = Dados.cfg.get("mapa_camadas", {}).merged({x[0]: on}, true); Dados.salvar_cfg(); _camadas()); cm.add_child(bt)
	area.size_flags_horizontal = SIZE_EXPAND_FILL; area.clip_contents = true; area.mouse_filter = MOUSE_FILTER_STOP; area.gui_input.connect(_mexe); area.mouse_exited.connect(func(): _sobre = {}; _re()); h.add_child(area); corpo.add_child(self); visible = false
	var fu := ColorRect.new(); fu.color = Color("131316"); fu.set_anchors_preset(PRESET_FULL_RECT); fu.mouse_filter = MOUSE_FILTER_IGNORE; area.add_child(fu); area.add_child(_chao); _chao.folga = 0.15; _chao.ligar(mu, "mapa"); _chao.visible = mu.ligado
	topo.set_anchors_preset(PRESET_FULL_RECT); topo.mouse_filter = MOUSE_FILTER_IGNORE; topo.draw.connect(_pinta); area.add_child(topo)
	p.doc.mudou.connect(_mudou); area.resized.connect(_re)
	z = clampf(3.0 * 200.0 / maxf(60.0, p.cam._d * 6.0), 0.02, 4.0) if mu.ligado else 1.0
	if not mu.ligado: tudo.call_deferred(); _fotografar()
	_camadas(); _listar(true)
func _camadas() -> void: _chao.linhas.visible = camada("estradas"); (_chao.material as ShaderMaterial).set_shader_parameter("relevo", 1.0 if camada("relevo") else 0.0); _re()
func _exit_tree() -> void:
	if p and p.doc.mudou.is_connected(_mudou): p.doc.mudou.disconnect(_mudou)
func _troca(k: String) -> void:
	modo = k; _rg = PackedVector2Array(); _rg_fim = false
	if k == "construir": p.usar_ferramenta("construir")
	elif p.ferramenta == "construir": p.usar_ferramenta("mover")
	_re()
var _mu := false      # abriu num mundo sem fim
func _mudou() -> void:
	if _mu != p.cena.mundo.ligado: ui.jan.flut.mapa.fechar(); ui.jan.mapa(); return      # trocou de mesa
	_listar(false); _foto_t = 0.35; _re()
func tudo() -> void:
	var r := Rect2(); var tem := false
	if p.cena.mundo.ligado:
		if p.cena.mundo.carta: r = p.cena.mundo.carta.area(); tem = true
		for i in p.doc.pecas: var g: Dictionary = p.doc.pecas[i]; r = Rect2(g.x, g.z, 0, 0) if not tem else r.expand(Vector2(g.x, g.z)); tem = true
		if not tem: r = Rect2(c, Vector2.ZERO)
		r = r.grow(maxf(40.0, r.size.length() * (0.01 if p.cena.mundo.carta else 0.1)))
	else: var x := MesaCena.medidas(p.doc.mesa); r = Rect2(x.cx - x.W / 2, x.cz - x.D / 2, x.W, x.D).grow(maxf(x.W, x.D) * 0.05)
	c = r.get_center(); z = clampf(minf(area.size.x / maxf(1.0, r.size.x), area.size.y / maxf(1.0, r.size.y)), 0.004, 60.0); _re()
func _para(v) -> Vector2: return ((Vector2(v.x, v.z) if v is Vector3 else v) - c) * z + area.size / 2
func _mundo(m: Vector2) -> Vector2: return c + (m - area.size / 2) / z
func _ponto(m: Vector2) -> Vector3: var v := _mundo(m); return Vector3(v.x, p.cena.solo(v.x, v.y), v.y)
func _zoom(k: float, m: Vector2) -> void: var a := _mundo(m); z = clampf(z * k, 0.004, 60.0); c = a - (m - area.size / 2) / z; _re()
# Mexeu no mapa: o chão anda junto na hora e o que está por cima se desenha de novo.
func _re() -> void:
	topo.queue_redraw(); _tt = 0.0
	if _mu and area.size.x > 1.0: _chao.olhar(c, z, area.size, area.size / 2, 0.0, 0.0)
var _tt := 0.0; var _suja := false
func _process(dt: float) -> void:
	_tt += dt; if _mu and area.size.x > 1.0: _chao.olhar(c, z, area.size, area.size / 2, 0.0, dt)
	if not p.mao.marcas.is_empty() or not maos_de(p).is_empty(): _suja = true
	if p.cam._a != _ca or p.cam._g != _cg or p.cam._d != _cd or p.cam._i != _ci: _ca = p.cam._a; _cg = p.cam._g; _cd = p.cam._d; _ci = p.cam._i; _suja = true
	if _suja and _tt > 0.05: _suja = false; _tt = 0.0; topo.queue_redraw()
	if _foto_t > 0.0:
		_foto_t -= dt; if _foto_t <= 0.0: _fotografar()
var _ca := Vector3.ZERO; var _cg := 0.0; var _cd := 0.0; var _ci := 0.0

# Sem mundo, o fundo é a própria mesa fotografada de cima.
var _foto: SubViewport; var _foto_r := Rect2(); var _foto_t := 0.0
func _fotografar() -> void:
	if p.cena.mundo.ligado: return
	var x := MesaCena.medidas(p.doc.mesa); var r := Rect2(x.cx - x.W / 2, x.cz - x.D / 2, x.W, x.D).grow(maxf(x.W, x.D) * 0.04); var q: float = (1024.0 if Cenario.leve() else 2048.0) / maxf(r.size.x, r.size.y)
	if _foto == null:
		_foto = SubViewport.new(); _foto.world_3d = p.get_world_3d(); _foto.positional_shadow_atlas_size = 0; add_child(_foto); var cm := Camera3D.new(); _foto.add_child(cm); var am := Environment.new(); am.background_mode = Environment.BG_COLOR; am.background_color = Color("131316"); am.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; am.ambient_light_color = Color.WHITE; am.ambient_light_energy = 0.9; cm.environment = am
	_foto_r = r; _foto.size = Vector2i((r.size * q).max(Vector2(16, 16))); var k: Camera3D = _foto.get_child(0); k.projection = Camera3D.PROJECTION_ORTHOGONAL; k.size = r.size.y; k.near = 0.1; k.far = 60.0; k.position = Vector3(r.get_center().x, 9.0, r.get_center().y); k.rotation_degrees = Vector3(-90, 0, 0); k.current = true; _foto.render_target_update_mode = SubViewport.UPDATE_ONCE
	await get_tree().process_frame; await get_tree().process_frame
	if is_inside_tree(): _re()

# ---------------------------------------------------------------- O desenho
func _mini(q: Dictionary) -> Texture2D:
	if q.tipo in ["token", "ficha"] and q.item != "" and not Prontos.e(q.item): return PecaCena.textura(q.item)
	if q.foto != "": return PecaCena.foto(q.foto)
	return ui._foto(q.item) if q.item != "" else null
func _pinta() -> void:
	var mu: Mundo = p.cena.mundo; _nomes = []; var tela := Rect2(Vector2.ZERO, area.size)
	if not mu.ligado and _foto: topo.draw_texture_rect(_foto.get_texture(), Rect2(_para(_foto_r.position), _foto_r.size * z), false)
	var lado: float = p.doc.mesa.malha.lado; if camada("malha") and lado * z > 7.0: _malha(lado, minf(0.30, (lado * z - 7.0) * 0.012))
	visao(topo, p, func(v): return _para(v))
	if mu.ligado and camada("nomes"): _pinta_lugares(mu, tela)
	if camada("pecas"): _pinta_pecas(tela)
	if camada("marcas"):
		for k in p.doc.mesa.marcas.size(): var m: Dictionary = p.doc.mesa.marcas[k]; var o := _para(Vector2(m.x, m.z)); if tela.grow(40).has_point(o): marca(topo, o, m, 13.0 if _sobre.get("marca", -1) != k else 15.0); escrito(topo, m.nome, o + Vector2(0, 17), 15, Color(m.cor).lightened(0.25))
	if camada("jogadores"):
		for x in maos_de(p): var o := _para(x.v).clamp(Vector2(16, 16), (area.size - Vector2(16, 30)).max(Vector2(16, 16))); mao(topo, o, x.cor, 11.0); escrito(topo, x.nome, o + Vector2(0, 27), 14, x.cor.lightened(0.35))
	for x in p.mao.marcas:
		var o := _para(x.v).clamp(Vector2(14, 14), (area.size - Vector2(14, 14)).max(Vector2(14, 14))); var t: float = (Time.get_ticks_msec() - x.t0) / 1000.0; var co: Color = x.get("cor", Tema.OURO_M)
		for k in 2: var f := fmod(t * 0.9 + k * 0.5, 1.0); topo.draw_arc(o, 5 + f * 26, 0, TAU, 36, Color(co, 1.0 - f), 3, true)
		topo.draw_circle(o, 5, co, true, -1, true)
	var oc := _para(p.cam._a); topo.draw_circle(oc, 4.5, Color(0, 0, 0, 0.7), true, -1, true); topo.draw_circle(oc, 3, Color.WHITE, true, -1, true)
	if modo == "construir" and ui.construir.vale(): _pincel()
	_regua(); _escala()
func _pinta_lugares(mu: Mundo, tela: Rect2) -> void:
	var tomados := []; var ls = mu.lugares_perto(c, area.size.length() / z * 0.55) if mu.forma() == "" else []; ls.sort_custom(func(a, b): return a.r > b.r)
	for s in ls: if s.r > 200.0 and s.r * z < 9.0: tomados.append(Rect2(_para(Vector2(s.x, s.z)) - Vector2(5, 5), Vector2(10, 10)))
	if mu.carta: for g in mu.carta.nomes: ls.append({"t": "nome", "nome": g.nome, "x": g.x * mu.carta.esc, "z": g.z * mu.carta.esc, "r": 0.0})
	for s in ls:
		if s.get("nome", "") == "": continue
		var o := _para(Vector2(s.x, s.z)); var g: bool = s.t in ["cidade", "burgo", "castelo"]; var tam := 19 if g else 16; var w := Tema.fonte("n").get_string_size(s.nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x; var bx := minf(s.r * z, 60.0)
		if not tela.grow(w / 2 + 20).has_point(o): continue
		if s.t == "nome":
			if tomados.any(func(q): return q.intersects(Rect2(o.x - w / 2, o.y - 14, w, 20))): continue
			tomados.append(Rect2(o.x - w / 2, o.y - 14, w, 20)); escrito(topo, s.nome, o, 17, Color("cfe6ff"), true, "n"); continue
		var rs := 0.0      # o selo some quando o lugar já aparece inteiro
		if s.r * z < 34.0: rs = 11.0 if g else 9.0; selo(topo, o, s.t, rs); bx = maxf(bx, rs + 1.0)
		var on := Vector2.INF; var r := Rect2(o - Vector2(10, 10), Vector2(20, 20))      # o nome vai para onde couber: embaixo, em cima ou de um dos lados
		for v in [Vector2(0, bx + 19), Vector2(0, -bx - 7), Vector2(w / 2 + bx + 7, 6), Vector2(-w / 2 - bx - 7, 6)]:
			var t := Rect2(o + v - Vector2(w / 2 + 3, tam), Vector2(w + 6, tam + 5)); if tela.grow(-2).encloses(t) and not tomados.any(func(q): return q.intersects(t)): on = o + v; r = t.expand(o); tomados.append(t); break
		tomados.append(Rect2(o - Vector2(8, 8), Vector2(16, 16))); _nomes.append([r, s]); if on != Vector2.INF: escrito(topo, s.nome, on, tam, Color("fff4dc"), true, "n")
func _pinta_pecas(tela: Rect2) -> void:
	var cs := {}; for l in p.doc.mesa.lugares.lista: cs[l.id] = Color(l.cor)
	for i in p.doc.pecas:
		var g: Dictionary = p.doc.pecas[i]; if g.tipo == "mapa": continue
		var o := _para(Vector3(g.x, 0, g.z)); var n: PecaCena = p.cena.nos.get(i); var r := clampf((n.lado if n else 1.5) * z * 0.5, 5.0 if g.vinculo.is_empty() and not g.tipo in ["token", "ficha"] else 11.0, 60.0)
		if not tela.grow(r).has_point(o): continue
		var on: bool = i in p.sel; var cor: Color = Tema.OURO_M if on else cs.get(g.lugar, Color("f3f3f5"))
		if r >= 9.0: disco(topo, _mini(g), o, r, cor, 3.5 if on else 2.5)
		else: topo.draw_circle(o, r + 1.6, Color(0, 0, 0, 0.8), true, -1, true); topo.draw_circle(o, r, cor, true, -1, true)
		if g.nome != "" and (on or g.mostra_nome or _sobre.get("peca", "") == i): escrito(topo, g.nome, o + Vector2(0, r + 19), 15, cor if on else Color.WHITE)
func _malha(l: float, a: float) -> void:
	var de := _mundo(Vector2.ZERO); var i := floorf(de.x / l) * l; var q := PackedVector2Array()
	while i < de.x + area.size.x / z: var x := (i - c.x) * z + area.size.x / 2; q.append(Vector2(x, 0)); q.append(Vector2(x, area.size.y)); i += l
	i = floorf(de.y / l) * l
	while i < de.y + area.size.y / z: var y := (i - c.y) * z + area.size.y / 2; q.append(Vector2(0, y)); q.append(Vector2(area.size.x, y)); i += l
	if q.size() >= 2: topo.draw_multiline(q, Color(0, 0, 0, a), 1.0)
func _escala() -> void:
	var q := 130.0 / z; var e := pow(10.0, floorf(log(q) / log(10.0))); var v := e * (5.0 if q / e >= 5.0 else 2.0 if q / e >= 2.0 else 1.0); var w := v * z; var o := Vector2(16, area.size.y - 18)
	topo.draw_style_box(Tema.caixa(Color(0, 0, 0, 0.55), 9), Rect2(o - Vector2(8, 24), Vector2(w + 16, 34))); topo.draw_line(o, o + Vector2(w, 0), Color.WHITE, 3); for x in [0.0, w]: topo.draw_line(o + Vector2(x, -6), o + Vector2(x, 4), Color.WHITE, 2)
	escrito(topo, "%s km" % _n(v / 1000.0) if v >= 1000.0 else "%s m" % _n(v), o + Vector2(w / 2, -8), 13, Color.WHITE)
	var nt := Vector2(area.size.x - 26, 26); topo.draw_circle(nt, 15, Color(0, 0, 0, 0.6), true, -1, true); topo.draw_colored_polygon(PackedVector2Array([nt + Vector2(0, -12), nt + Vector2(5, -3), nt + Vector2(-5, -3)]), Color("e8503a")); escrito(topo, "N", nt + Vector2(0, 10), 13, Color.WHITE)
static func _n(v: float) -> String: return str(snappedf(v, 0.1)).trim_suffix(".0").replace(".", ",")
# A régua: cada clique é uma curva do caminho; dois cliques terminam, o botão direito apaga.
var _rg := PackedVector2Array(); var _rg_fim := false; var _rg_m := Vector2.ZERO
func _regua() -> void:
	if modo != "medir" or _rg.is_empty(): return
	var l := _rg.duplicate(); if not _rg_fim: l.append(_rg_m)
	var q := PackedVector2Array(); var t := 0.0
	for k in l.size():
		q.append(_para(l[k])); if k > 0: t += l[k].distance_to(l[k - 1])
	if q.size() < 2: topo.draw_circle(q[0], 5, Tema.OURO_M, true, -1, true); return
	topo.draw_polyline(q, Color(0, 0, 0, 0.7), 6, true); topo.draw_polyline(q, Tema.OURO_M, 3, true)
	for v in q: topo.draw_circle(v, 5.5, Color(0, 0, 0, 0.75), true, -1, true); topo.draw_circle(v, 4, Tema.OURO_M, true, -1, true)
	var s := "%s, %d quadrado%s" % [_dist(t), roundi(t / p.doc.mesa.malha.lado), "" if roundi(t / p.doc.mesa.malha.lado) == 1 else "s"]; var w := Tema.fonte("b").get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x; var o := (q[q.size() - 1] + Vector2(14, -14)).clamp(Vector2(10, 26), (area.size - Vector2(w + 20, 12)).max(Vector2(10, 26)))
	topo.draw_style_box(Tema.caixa(Color("151518f2"), 9, Tema.OURO_M), Rect2(o - Vector2(9, 20), Vector2(w + 18, 29))); topo.draw_string(Tema.fonte("b"), o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("f3f3f5"))
func _pincel() -> void:
	var m := area.get_local_mouse_position() if not p.testando else _m0; var k: Construir = ui.construir; if not Rect2(Vector2.ZERO, area.size).has_point(m): return
	var r := k.alcance() * z; topo.draw_arc(m, maxf(r, 3.0), 0, TAU, 48, Color(0, 0, 0, 0.7), 4, true); topo.draw_arc(m, maxf(r, 3.0), 0, TAU, 48, Tema.OURO_M, 2, true)
	if k._linha.size() >= 4:
		var q := PackedVector2Array(); for i in range(0, k._linha.size(), 2): q.append(_para(Vector2(k._linha[i], k._linha[i + 1])))
		topo.draw_polyline(q, Color("6ab8ff") if k.f == "rio" else Tema.OURO_M, 3, true)

# ---------------------------------------------------------------- Mouse
func _acha(m: Vector2) -> Dictionary:
	if camada("marcas"): for k in p.doc.mesa.marcas.size(): var x: Dictionary = p.doc.mesa.marcas[k]; var o := _para(Vector2(x.x, x.z)); if m.distance_to(o - Vector2(0, 18)) < 19 or m.distance_to(o) < 7: return {"marca": k}
	if camada("jogadores"): for x in maos_de(p): if m.distance_to(_para(x.v)) < 13.0: return {"mao": x.lugar, "v": x.v}
	var me := 1e9; var r := {}
	if camada("pecas"):
		for i in p.doc.pecas:
			var g: Dictionary = p.doc.pecas[i]; if g.tipo == "mapa": continue
			var n: PecaCena = p.cena.nos.get(i); var d := m.distance_to(_para(Vector3(g.x, 0, g.z))); if d < maxf(12.0, (n.lado if n else 1.5) * z * 0.5) and d < me: me = d; r = {"peca": i}
	if r.is_empty(): for x in _nomes: if x[0].has_point(m): return {"lugar": x[1]}
	return r
func _mexe(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if e.pressed: _zoom(1.25 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8, e.position)
		elif e.button_index == MOUSE_BUTTON_LEFT and modo == "construir" and ui.construir.vale():
			if e.pressed: _constroi = true; ui.construir.comeca(_ponto(e.position))
			elif _constroi: _constroi = false; ui.construir.termina()
		elif e.button_index == MOUSE_BUTTON_LEFT and e.pressed and e.double_click: _dois(e.position)
		elif e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT]:
			if e.pressed: _ap = true; _andou = false; _m0 = e.position; _c0 = c
			elif _ap:
				_ap = false
				if not _andou and e.button_index == MOUSE_BUTTON_LEFT: _clicou(e.position)
				elif not _andou and e.button_index == MOUSE_BUTTON_RIGHT:
					if modo == "medir" and not _rg.is_empty(): _rg = PackedVector2Array(); _rg_fim = false; _re()
					else: _menu(e.position)
		area.accept_event()
	elif e is InputEventMouseMotion:
		if p.testando: _m0 = e.position if not _ap else _m0
		_rg_m = _mundo(e.position)
		if _constroi: ui.construir.passa(_ponto(e.position)); _re()
		elif _ap:
			if e.position.distance_to(_m0) > 4: _andou = true
			if _andou: c = _c0 - (e.position - _m0) / z; _re()
		else:
			var a := _acha(e.position); if a != _sobre: _sobre = a; area.mouse_default_cursor_shape = CURSOR_POINTING_HAND if not a.is_empty() else CURSOR_ARROW; _suja = true
			elif modo == "construir" or modo == "medir" and not _rg.is_empty() and not _rg_fim: _suja = true
# Dois cliques: a câmera vai até lá, de perto, e o mapa vai junto. Medindo, termina o caminho.
func _dois(m: Vector2) -> void:
	if modo == "medir": _rg_fim = _rg.size() > 1; _re(); return
	if modo == "andar": var v := _mundo(m); p.cam.focar(Vector3(v.x, 0, v.y), _perto()); c = v; _re()
func _clicou(m: Vector2) -> void:
	if modo == "apontar": p.mao.apontar(_ponto(m)); return
	if modo == "marcar": nova_marca(_mundo(m)); return
	if modo == "medir":
		if _rg_fim: _rg = PackedVector2Array(); _rg_fim = false
		_rg_m = _mundo(m); _rg.append(_rg_m); _re(); return
	var a := _acha(m)
	if a.has("peca"): ir_peca(a.peca)
	elif a.has("mao"): p.cam.focar(Vector3(a.v.x, 0, a.v.z), _perto())
	elif a.has("marca"): var x: Dictionary = p.doc.mesa.marcas[a.marca]; p.cam.focar(Vector3(x.x, 0, x.z), _perto())
	elif a.has("lugar"): p.cam.focar(Vector3(a.lugar.x, 0, a.lugar.z), clampf(a.lugar.r * 2.2, 40.0, 320.0))
	else: var v := _mundo(m); p.cam.focar(Vector3(v.x, 0, v.y))
func _perto() -> float: return minf(p.cam.dist, 45.0) if p.cena.mundo.ligado else p.cam.dist
func ir_peca(i: String) -> void:
	p.escolher([i]); p.fazer("focar"); var g: Dictionary = p.doc.pecas[i]; c = Vector2(g.x, g.z); ui.atualizar(); _re()
func _menu(m: Vector2) -> void:
	var v := _mundo(m); var a := _acha(m); var l := []
	if a.has("marca"): var k: int = a.marca; l += [["Mudar a marca", func(): editar_marca(k), "desenhar"], ["Tirar a marca", func(): _tirar_marca(k), "lixo"], []]
	if a.has("lugar") and p.cena.mundo.carta and ui.construir.vale(): var s: Dictionary = a.lugar; l += [["Mudar o nome", func(): ui.pedir_texto("Nome do lugar", s.nome, func(t): ui.construir.renomear(s, t)), "desenhar"], []]
	l += [["Ir para cá", func(): p.cam.focar(Vector3(v.x, 0, v.y), _perto()), "camera"], ["Apontar aqui", func(): p.mao.apontar(Vector3(v.x, p.cena.solo(v.x, v.y), v.y)), "apontar"], ["Pôr uma marca", func(): nova_marca(v), "bandeira"]]
	if not p.sel.is_empty(): l.append(["Trazer as peças escolhidas para cá", func(): trazer(v), "colar"])
	ui._abrir_menu(l, get_global_mouse_position())
func trazer(v: Vector2) -> void:
	var ce: Vector3 = p.centro_sel(); p.cada_livre("Trazer as peças", func(q): q.x += v.x - ce.x; q.z += v.y - ce.z)

# ---------------------------------------------------------------- Marcas
func nova_marca(v: Vector2) -> void: _janela_marca({"nome": "", "x": snappedf(v.x, 0.01), "z": snappedf(v.y, 0.01), "cor": CORES[0], "icone": "bandeira"}, -1)
func por_marca(m: Dictionary, k := -1) -> void:
	var l: Array = p.doc.mesa.marcas.duplicate(true)
	if k < 0: l.append(m)
	else: l[k] = m
	p.editar("Marca no mapa", func(): p.doc.mesa.marcas = l)
func _tirar_marca(k: int) -> void: p.editar("Tirar a marca", func(): var l: Array = p.doc.mesa.marcas.duplicate(); l.remove_at(k); p.doc.mesa.marcas = l)
func editar_marca(k: int) -> void: _janela_marca(p.doc.mesa.marcas[k].duplicate(), k)
func _janela_marca(m: Dictionary, k: int) -> void:
	var v = ui.abrir_janela("Marca no mapa", 520); var e := LineEdit.new(); e.text = m.nome; e.placeholder_text = "Nome"; e.max_length = 40; v.add_child(e); var g := HFlowContainer.new(); g.add_theme_constant_override("h_separation", 6); v.add_child(g); var bs := []
	for x in ICONES: var b := Tema.chave("", func(): m.icone = x[0]; for q in bs: q[1].set_pressed_no_signal(q[0] == x[0]), x[1], x[0]); b.custom_minimum_size = Vector2(40, 40); b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.set_pressed_no_signal(m.icone == x[0]); bs.append([x[0], b]); g.add_child(b)
	var h := HBoxContainer.new(); v.add_child(h); var ref := [null]; var pinta := func(f): for q in h.get_children(): h.remove_child(q); q.queue_free()
	ref[0] = func():
		pinta.call(0); for x in CORES: h.add_child(ui.bolinha(x, x == m.cor, func(): m.cor = x; ref[0].call(), 32))
	ref[0].call()
	var ok := func():
		m.nome = e.text.strip_edges() if e.text.strip_edges() != "" else "Marca"; ui.fechar(); por_marca(m, k)
	e.text_submitted.connect(func(_t): ok.call()); v.add_child(Tema.botao("Guardar", func(): ok.call(), true)); e.edit()

# ---------------------------------------------------------------- A lista
func _listar(forca: bool) -> void:
	var t := UICombate.normal(busca.text.strip_edges()); var l := []; var ca := Vector2(p.cam._a.x, p.cam._a.z)
	match vista:
		"pecas": for i in p.doc.pecas: var g: Dictionary = p.doc.pecas[i]; if g.tipo != "mapa" or Prontos.e(g.item): l.append([g.nome if g.nome != "" else "Sem nome", Vector2(g.x, g.z), {"peca": i}, g.vinculo.is_empty()])
		"lugares": for s in p.cena.mundo.lugares_todos(): if s.get("nome", "") != "": l.append([s.nome, Vector2(s.x, s.z), {"lugar": s}, false])
		"marcas": for k in p.doc.mesa.marcas.size(): var m: Dictionary = p.doc.mesa.marcas[k]; l.append([m.nome, Vector2(m.x, m.z), {"marca": k}, false])
	if t != "": l = l.filter(func(x): return t in UICombate.normal(x[0]))
	var ch := vista + str(l.map(func(x): return [x[0], x[2] if vista != "lugares" else 0])) + str(p.sel); if ch == _ch and not forca: return
	_ch = ch; for x in lista.get_children(): lista.remove_child(x); x.queue_free()
	if l.is_empty(): lista.add_child(Tema.quebra({"pecas": "Nenhuma peça na mesa.", "lugares": "Nenhum lugar por perto.", "marcas": "Clique em Marcar e depois no mapa."}[vista] if t == "" else "Nada encontrado.")); return
	if vista == "lugares": l.sort_custom(func(a, b): return a[1].distance_to(ca) < b[1].distance_to(ca))
	else: l.sort_custom(func(a, b): return a[0].naturalnocasecmp_to(b[0]) < 0 if a[3] == b[3] else not a[3])
	for x in l.slice(0, 250):
		var b := Button.new(); b.focus_mode = FOCUS_NONE; b.custom_minimum_size.y = 42; b.tooltip_text = x[0]; lista.add_child(b); var h := HBoxContainer.new(); h.set_anchors_preset(PRESET_FULL_RECT); h.offset_left = 7; h.offset_right = -8; h.mouse_filter = MOUSE_FILTER_IGNORE; b.add_child(h); var q: Dictionary = x[2]; var tx: Texture2D = null; var ic := "castelo"; var cor := Tema.SUAVE
		if q.has("peca"):
			tx = _mini(p.doc.pecas[q.peca]); ic = "token"; if q.peca in p.sel: b.add_theme_stylebox_override("normal", Tema.caixa(Tema.SOBRE, 9, Tema.OURO))
		elif q.has("marca"): ic = p.doc.mesa.marcas[q.marca].get("icone", "bandeira"); cor = Tema.le(Color(p.doc.mesa.marcas[q.marca].cor))
		else: ic = SELO.get(q.lugar.t, "casa")
		var im := TextureRect.new(); im.texture = tx if tx else Icones.textura(ic, 20); im.modulate = Color.WHITE if tx else cor; im.custom_minimum_size = Vector2(30, 30); im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; im.size_flags_vertical = SIZE_SHRINK_CENTER; im.mouse_filter = MOUSE_FILTER_IGNORE; h.add_child(im)
		var n := Tema.rotulo(x[0], 15); n.clip_text = true; n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; n.size_flags_horizontal = SIZE_EXPAND_FILL; n.mouse_filter = MOUSE_FILTER_IGNORE; h.add_child(n)
		if p.cena.mundo.ligado: var d := Tema.rotulo(_dist(x[1].distance_to(ca)), 13, Tema.SUAVE); d.mouse_filter = MOUSE_FILTER_IGNORE; h.add_child(d)
		b.pressed.connect(func(): _escolheu(q, x[1]))
		b.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and q.has("marca"): ui._abrir_menu([["Mudar a marca", func(): editar_marca(q.marca), "desenhar"], ["Tirar a marca", func(): _tirar_marca(q.marca), "lixo"]], get_global_mouse_position()))
static func _dist(d: float) -> String: return "%s km" % _n(d / 1000.0) if d >= 1000.0 else "%d m" % roundi(d)
func _escolheu(q: Dictionary, v: Vector2) -> void:
	if q.has("peca"):
		if p.doc.pecas.has(q.peca): ir_peca(q.peca)
	elif q.has("lugar"): p.cam.focar(Vector3(v.x, 0, v.y), clampf(q.lugar.r * 2.2, 40.0, 320.0))
	else: p.cam.focar(Vector3(v.x, 0, v.y), _perto())
	c = v; z = maxf(z, 0.5) if p.cena.mundo.ligado else z; _re()
