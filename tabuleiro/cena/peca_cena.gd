class_name PecaCena
extends Node3D
# Uma peça na mesa: modelo 3D, token feito de imagem, ficha redonda ou mapa plano.

signal carregou
static var cenas := {}           # id do item -> PackedScene
static var infos := {}
static var texs := {}
static var marca: ShaderMaterial

var d := {}
var ordem := 0
var corpo: Node3D
var forma := StaticBody3D.new()
var anel := MeshInstance3D.new()
var rotulo: Label3D
var altura := 1.0                # para o nome e o foco da câmera
var animacoes: PackedStringArray = []
var _tocador: AnimationPlayer
var _feito := ""
var _esperando := false
var solo := 0.0                  # altura do chão embaixo dela, nos mundos sem fim
var lado := 1.5                  # o que ocupa no chão, em metros
var fina := false                # o clique usa a forma exata do modelo
var luz: Light3D; var luz_forca := 0.0
var na_nevoa := false            # escondida dos jogadores
static var _faces := {}          # id do item -> triângulos, para o clique exato

static func info(id: String) -> Dictionary:
	if Prontos.e(id): return Prontos.token(id) if id.begins_with("pronto:t_") else Prontos.info(id)
	if not infos.has(id): infos[id] = Recorte.renovar(Dados.ler(Dados.pasta_item(id) + "/info.json", {}))
	return infos[id]

static func textura(id: String) -> Texture2D:
	if Prontos.e(id) and not texs.has(id): Prontos.token(id)
	if texs.has(id) or Prontos.e(id): return texs.get(id)
	var a := Dados.pasta_item(id) + ("" if id.contains("/") else "/imagem")
	a += ".png" if FileAccess.file_exists(a + ".png") else ".webp"
	var i := Image.load_from_file(a) if FileAccess.file_exists(a) else null
	if i == null: return null
	if id.ends_with("/campo"): TokenMalha.campos[id.get_slice("/", 0)] = i
	else: encolher(i); i.generate_mipmaps()
	texs[id] = ImageTexture.create_from_image(i); return texs[id]

# Trocou de mesa: o que a nova não usa sai da memória (volta do disco, ou é feito de novo, quando alguém pedir). Só quando sobra muita coisa.
static func largar(usa: Dictionary) -> int:
	var sai := {}
	for k: String in cenas.keys() + texs.keys(): var id := k.get_slice("#", 0).get_slice("/", 0); if not (usa.has(id) or Pacote.remotos.has(id) or k.begins_with("foto:") or k.begins_with("aquece")): sai[id] = true
	if sai.size() <= (30 if int(Dados.cfg.get("nivel", 1)) == 0 else 90): return 0
	for d: Dictionary in [cenas, texs, _faces]: for k: String in d.keys(): if sai.has(k.get_slice("#", 0).get_slice("/", 0)): d.erase(k)
	for id: String in sai: TokenMalha.esquecer(id); if id.begins_with("pronto:t_"): Prontos.info(id).erase("med")
	Montar.largar(sai); return sai.size()
# O limite de tamanho das imagens é de cada PC.
static func encolher(i: Image) -> Image:
	var mx := int(Dados.cfg.get("textura", 0)); var g := maxi(i.get_width(), i.get_height())
	if mx > 0 and g > mx: i.resize(maxi(1, i.get_width() * mx / g), maxi(1, i.get_height() * mx / g), Image.INTERPOLATE_LANCZOS)
	return i
# Mudou o limite: as imagens são lidas de novo no tamanho certo.
static func reler_imagens() -> void:
	for k in texs.keys(): if not "/campo" in k and not k.begins_with("foto:") and not Prontos.e(k) and not Pacote.remotos.has(k.get_slice("/", 0)): texs.erase(k)
static func marca_de() -> ShaderMaterial:
	if marca == null:
		marca = ShaderMaterial.new(); var s := Shader.new()
		s.code = "shader_type spatial;\nrender_mode unshaded,depth_draw_never,cull_disabled,shadows_disabled;\ninstance uniform vec4 cor:source_color=vec4(1.0,0.78,0.3,1.0);\ninstance uniform float quadro=0.0;\nvarying flat vec2 tam;\nvoid vertex(){tam=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));}\nvoid fragment(){vec2 v=UV*2.0-1.0;float r=mix(length(v),max(abs(v.x),abs(v.y)),quadro);float w=fwidth(r);float a=smoothstep(0.90-w,0.90,r)*(1.0-smoothstep(0.99-w,0.99,r));if(quadro>0.5&&max(tam.x,tam.y)>2.4){vec2 e=(1.0-abs(v))*tam*0.5;float d=min(e.x,e.y);float f=max(fwidth(d)*1.6,0.045);a=1.0-smoothstep(f,f*1.6,d);}ALBEDO=cor.rgb;ALPHA=max(a,(1.0-step(0.99,r))*0.14)*cor.a;}"
		marca.shader = s; marca.render_priority = 11
	return marca
func _init() -> void:
	set_process(false); add_child(forma); forma.set_meta("peca", true); marca_de()
	var pl := PlaneMesh.new(); pl.size = Vector2.ONE; anel.mesh = pl; anel.material_override = marca; anel.position.y = 0.04; anel.visible = false; anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(anel)

# Na mão do Mestre a peça sobe; o anel fica no chão e mostra onde ela vai cair.
var _y0 := 0.0; var ergue := 0.0: set = _erguer
func _erguer(v: float) -> void:
	ergue = v
	if corpo: corpo.position.y = _y0 + v + _alto_voo()
	if rotulo: rotulo.position.y = altura + 0.35 + v + _alto_voo()
# ---- Voo: o quadrado fica no chão e só a figura sobe, com uma haste que liga os dois.
var _voo: Node3D; var _bal := 0.0
func _alto_voo() -> float: return float(d.get("voa", 0.0)) + _bal if float(d.get("voa", 0.0)) > 0.0 else 0.0
func _voar() -> void:
	var h: float = d.get("voa", 0.0); forma.position.y = maxf(0.0, h)
	if h <= 0.0:
		if _voo: _voo.queue_free(); _voo = null; _bal = 0.0; _erguer(ergue)
		return
	if _voo == null:
		_voo = Node3D.new(); add_child(_voo); var s := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.018; c.bottom_radius = 0.03; c.height = 1.0; c.radial_segments = 8; c.rings = 1; s.mesh = c; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.62, 0.86, 1.0, 0.75); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.material_override = m; s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; s.name = "haste"; _voo.add_child(s)
		var q := MeshInstance3D.new(); q.mesh = anel.mesh; q.material_override = marca; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.name = "chao"; _voo.add_child(q); q.set_instance_shader_parameter("quadro", 1.0); q.set_instance_shader_parameter("cor", Color(0.62, 0.86, 1.0))
		var l := Label3D.new(); l.font = load("res://fontes/Outfit-Bold.ttf"); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.fixed_size = true; l.pixel_size = 0.0005; l.font_size = 40; l.outline_size = 12; l.no_depth_test = true; l.render_priority = 20; l.outline_render_priority = 19; l.modulate = Color(0.8, 0.93, 1.0); l.name = "nota"; _voo.add_child(l)
	var ha: MeshInstance3D = _voo.get_node("haste"); ha.scale = Vector3(1, h, 1); ha.position.y = h / 2; var ch: MeshInstance3D = _voo.get_node("chao"); var t: float = maxf(0.5, d.tamanho) * 1.5; ch.scale = Vector3(t, 1, t); ch.position.y = 0.035; var nt: Label3D = _voo.get_node("nota"); nt.text = Malha.texto(h / 1.5); nt.position.y = h * 0.5; _erguer(ergue); set_process(true)
# A peça vai atrás da mão de verdade; quem pula de quadrado em quadrado é só o anel. Ao soltar, ela assenta no lugar.
var _leva := 0; var _vis := Vector3.ZERO; var _livre := Vector3.ZERO; var _c0 := Vector3.ZERO      # _leva: 0 parada, 1 na mão, 2 assentando
func seguir(v: Vector3) -> void:
	if Dados.cfg.parado or d.tipo == "mapa" and d.bloqueada or corpo == null: return
	if _leva == 0: _c0 = corpo.position; _vis = position; set_process(true)
	_leva = 1; _livre = v
func assentar() -> void: if _leva == 1: _leva = 2
# Na água ela sobe e inclina com a onda, sem sair do lugar. O aro e o nome vão junto.
var boia := false: set = _poe_boia
func _poe_boia(v: bool) -> void:
	if boia and not v and corpo: corpo.position.y = _y0 + ergue; corpo.basis = Basis(); anel.position.y = 0.04; if _dono: _dono.position.y = 0.03
	boia = v; if not v: _onda = {"y": 0.0, "base": Basis()}
var barco := ""; var _onda := {"y": 0.0, "base": Basis()}
func ir_com(n: PecaCena) -> void:
	var g := Basis(Vector3.UP, n.rotation.y); var v := g.inverse() * (position - n.position); var w: Vector3 = n._onda.base * v; var meu := Basis(Vector3.UP, rotation.y - n.rotation.y)
	boiar({"y": n._onda.y + w.y - v.y, "base": meu.inverse() * n._onda.base * meu})
func boiar(b: Dictionary) -> void:
	_onda = b
	if corpo == null: return
	corpo.position.y = _y0 + ergue + _alto_voo() + b.y; corpo.basis = b.base; anel.position.y = 0.04 + b.y; if _dono: _dono.position.y = 0.03 + b.y
	if rotulo: rotulo.position.y = altura + 0.35 + ergue + b.y
var _longe_de := false      # quem move está em outro PC: a peça desliza mais devagar, para ligar um aviso no outro sem soluço
func vem_de(v: Vector3, rede := false) -> void: seguir(v); if _leva == 1: _vis = v; _leva = 2; _longe_de = rede; _deslizar(0.0)
func visto() -> Vector3: return _vis if _leva > 0 else position
func _deslizar(dt: float) -> void:
	if _leva == 0 or corpo == null: _leva = 0; return
	_vis = _vis.lerp(_livre if _leva == 1 else position, 1.0 - exp(-(26.0 if _leva == 1 else 11.0 if _longe_de else 20.0) * dt)); var v := basis.inverse() * (_vis - position)
	if _leva == 2 and Vector2(v.x, v.z).length() < 0.004: v = Vector3.ZERO; _leva = 0
	corpo.position.x = _c0.x + v.x; corpo.position.z = _c0.z + v.z
	if dt > 0.0 and not boia and barco == "":      # pendura na mão: inclina para onde vai
		var an := basis.inverse() * (_vis - _vis0) / dt; _vis0 = _vis; var f := 0.016 if d.tipo != "mapa" else 0.005; var alvo := Vector2(clampf(an.z * f, -0.32, 0.32), clampf(-an.x * f, -0.32, 0.32)) if _leva == 1 else Vector2.ZERO
		_pende = _pende.lerp(alvo, 1.0 - exp(-10.0 * dt)); if _leva == 0: _pende = Vector2.ZERO
		corpo.basis = Basis.from_euler(Vector3(_pende.x, 0, _pende.y))
# Na mão ela sobe (a altura é de cada um); solta, cai com peso e quica de leve.
var _vis0 := Vector3.ZERO; var _pende := Vector2.ZERO; var _quer := 0.0; var _mao := false; var _vy := 0.0; var _cai := false
func na_mao(sim: bool, acima := 0.0) -> void:
	if not Dados.cfg.ergue: sim = false
	if sim: _quer = float(Dados.cfg.get("ergue_alt", 0.9)) * clampf(sqrt(d.tamanho * d.escala), 0.45, 2.0) + acima; _mao = true; _cai = false; _vis0 = visto()
	elif not _mao: return
	else: _mao = false; _cai = ergue > 0.001; _vy = 0.0
	if Dados.cfg.parado: ergue = _quer if sim else 0.0; _cai = false; return
	set_process(true)
func cair_de(h: float) -> void: ergue = h; _mao = false; _cai = h > 0.001 and not Dados.cfg.parado; _vy = 0.0; if not _cai: ergue = 0.0
func _altura_mao(dt: float) -> void:
	if _mao: ergue = lerpf(ergue, _quer, 1.0 - exp(-15.0 * dt))
	elif _cai:
		_vy -= 9.8 * Fisica.PESO * dt; var e := ergue + _vy * dt
		if e <= 0.0: e = 0.0; if _vy < -2.6: _vy *= -0.24
		else: _cai = false; _vy = 0.0
		ergue = e
# A física assume daqui: a figura volta para o lugar dela dentro da peça, e a peça inteira vai para onde a figura estava.
func largar_corpo() -> Transform3D:
	var v := visto(); var t := Transform3D(basis, Vector3(v.x, position.y + ergue, v.z)); _leva = 0; _mao = false; _cai = false; _pende = Vector2.ZERO; _luta_fim(); ergue = 0.0
	if corpo: corpo.position = Vector3(_c0.x, _y0, _c0.z) if _c0 != Vector3.ZERO else Vector3(corpo.position.x, _y0, corpo.position.z); corpo.basis = Basis()
	transform = t; return t
func _luta_fim() -> void: _vis = position; _livre = position
func caixa_chao() -> Vector2:
	var b := AABB(); var tem := false
	for c in forma.get_children(): if c is CollisionShape3D and c.shape: var a: AABB = c.transform * c.shape.get_debug_mesh().get_aabb(); b = b.merge(a) if tem else a; tem = true
	return Vector2(b.size.x, b.size.z) if tem else Vector2.ONE * lado

var nome_fora := true:           # no combate o nome vai junto da vida, desenhado por cima da tela
	set(v): if v != nome_fora: nome_fora = v; _estado()
var _sel := false
var _dono: MeshInstance3D
func dono(c) -> void:
	if c == null:
		if _dono: _dono.visible = false
		return
	if _dono == null: _dono = MeshInstance3D.new(); _dono.mesh = anel.mesh; _dono.material_override = marca; _dono.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _dono.position.y = 0.03; add_child(_dono)
	_dono.visible = true; _dono.scale = anel.scale * Vector3(0.94, 1, 0.94); _dono.set_instance_shader_parameter("quadro", 0.0); _dono.set_instance_shader_parameter("cor", c)
var destaque = null              # cor do anel no combate: a vez, um alvo no alcance, quem está na área
func escolher(s: bool) -> void: _sel = s; _anel()
func destacar(c) -> void:
	if c != destaque: destaque = c; _anel()
func _anel() -> void:
	anel.visible = (_sel or destaque != null) and not (d.tipo == "mapa" and (d.grosso > 0.0 or d.molde != ""))
	if not d.is_empty(): anel.set_instance_shader_parameter("cor", destaque if destaque != null else (Color(0.62, 0.68, 0.78) if d.bloqueada else Color(1.0, 0.78, 0.3)))
static func foto(nome: String) -> Texture2D:
	var k := "foto:" + nome
	if texs.has(k): return texs[k]
	var a := Dados.raiz + "/fotos/" + nome; var i := Image.load_from_file(a) if FileAccess.file_exists(a) else null
	if i == null: return null
	i.generate_mipmaps(); texs[k] = ImageTexture.create_from_image(i); return texs[k]

func aplicar(p: Dictionary, ord: int) -> void:
	d = p.duplicate(); ordem = ord; forma.set_meta("id", p.id)
	position = Vector3(p.x, p.y + (0.004 * ord if p.tipo == "mapa" else 0.0), p.z); position.y += solo; var tb: Array = p.get("tomba", []); rotation = Vector3(0, deg_to_rad(p.giro), 0)
	if tb.size() == 4 and tb.all(func(x): return x is float or x is int): var qt := Quaternion(tb[0], tb[1], tb[2], tb[3]); if qt.length_squared() > 0.1: quaternion = qt.normalized()
	var chave := str([p.get("tampo", ""), p.get("molde", ""), p.get("pes", ""), p.get("grosso", 0.0)]) + str(p.get("mancha", {}).is_empty()) + str(p.get("corte", 0)) + "%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [p.tipo, p.item + p.foto, p.virar, p.escala, p.tamanho, p.cor if p.tipo in ["ficha", "token"] or Prontos.e(p.item) or p.base != "" else "", p.opacidade, p.tinta + (str(p.partes) if not p.get("partes", {}).is_empty() else ""), p.base, Vector2(p.figura, p.figura_y), p.moldura + str(p.revela > 0) + (str(p.comprimento) + str(p.grade) + p.cor if p.tipo == "mapa" else "")] + (str(_ajuste()) if p.tipo == "modelo" else "")
	if chave != _feito:
		_feito = chave; var troca: bool = _est >= 0 and int(p.get("estado", 0)) != _est and corpo != null and not Dados.cfg.parado; var velho := corpo if troca else null; if troca: corpo = null
		if p.tipo == "modelo": _modelo()
		elif p.tipo == "token": _token()
		else: _plano()
		_y0 = corpo.position.y if corpo else 0.0; _c0 = corpo.position if corpo else Vector3.ZERO
		if ergue != 0.0: _erguer(ergue)
		_portas(true)
		if troca: _trocar_de(velho)
	elif p.get("portas", {}) != _po: _portas(false)
	if not p.get("mancha", {}).is_empty() or _mn > 0: _mancha()
	_est = int(p.get("estado", 0)); _acender(); _estado()
# Mudou de estado: a aparência antiga encolhe girando, a nova cresce no lugar.
var _est := -1
func _trocar_de(velho: Node3D) -> void:
	var t := create_tween().set_parallel(); t.tween_property(velho, "scale", Vector3(0.05, 0.05, 0.05), 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN); t.tween_property(velho, "rotation:y", velho.rotation.y + PI, 0.38).set_ease(Tween.EASE_IN); t.chain().tween_callback(velho.queue_free)
	if corpo == null: return
	corpo.scale = Vector3.ONE * 0.05; var c := corpo; var k := create_tween(); k.tween_interval(0.22); k.tween_method(func(f: float): if is_instance_valid(c): c.scale = Vector3.ONE * f, 0.05, 1.0, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

var previa = null                 # o ajuste que está sendo experimentado na janela
func _ajuste() -> Dictionary: return previa if previa != null else info(d.item).get("ajuste", {})
func _token() -> void:
	_limpar(); corpo = Node3D.new(); add_child(corpo); var i := info(d.item)
	if i.is_empty(): _reserva(); return
	var a := TokenMalha.montar(corpo, i, d.tamanho, d.escala, Color(d.cor), d.figura, d.figura_y, d.base); altura = a[0]; lado = maxf(d.tamanho * 1.5 * d.escala, a[1] * 1.04); _tingir(); anel.scale = Vector3(lado, 1, lado); _caixa(Vector3(a[1], altura, maxf(a[1] * 0.35, 0.3) if i.get("formato", "") == "figura" else a[1]), Vector3(0, altura / 2, 0))
	if i.get("formato", "") == "figura": _caixa(Vector3(d.tamanho * 1.29 * d.escala, 0.12, d.tamanho * 1.29 * d.escala), Vector3(0, 0.06, 0))
	carregou.emit()

func _limpar() -> void:
	if corpo: corpo.queue_free(); corpo = null
	for c in forma.get_children(): forma.remove_child(c); c.queue_free()
	_tocador = null; animacoes = []; fina = false; luz = null; _dorme = false; _sem_sombra = false

# O que se desenha: o item, ou só os primeiros andares dele.
func _id() -> String: return "%s#%d" % [d.item, d.corte] if int(d.get("corte", 0)) > 0 and Prontos.e(d.item) else d.item
# O líquido pintado: o desenho, e a folha que se deita no chão.
var _mn := 0; var _mb := PackedByteArray(); var _ms := ""; var _mk := []; var _mp := Vector3.ZERO
func folha_mancha() -> MeshInstance3D: return corpo.get_node_or_null("mancha") if corpo else null
func _mancha() -> void:
	var f := folha_mancha(); var x: Dictionary = d.get("mancha", {}); if f == null or x.is_empty(): _mn = 0; _ms = ""; return
	if x.b != _ms or f.get_meta("n", 0) != int(x.n):
		var b := Mancha.ler(x); if b.is_empty(): return
		var de := _mb; var mesmo: bool = _ms != "" and _mn == int(x.n) and not Dados.cfg.parado; _ms = x.b; mostrar_mancha(int(x.n), b, de if mesmo else PackedByteArray())
	deitar()
func mostrar_mancha(n: int, b: PackedByteArray, de := PackedByteArray()) -> void:
	var f := folha_mancha(); if f == null: return
	_mn = n; _mb = b; f.set_meta("n", n); var m: ShaderMaterial = f.material_override; var tx := Mancha.textura(n, b); m.set_shader_parameter("mancha", tx); m.set_shader_parameter("mancha0", Mancha.textura(n, de) if de.size() == n * n else tx); m.set_shader_parameter("cresce", 1.0)
	if luz:      # a luz fica em cima do líquido, não no meio de um vão
		var so := Vector2.ZERO; var q := 0; for j in range(0, n, 4): for i in range(0, n, 4): if b[j * n + i] > 130: so += Vector2(i, j); q += 1
		if q > 0:
			so /= q; var me := so; var md := INF; for j in range(0, n, 4): for i in range(0, n, 4): if b[j * n + i] > 130: var e := Vector2(i, j).distance_squared_to(so); if e < md: md = e; me = Vector2(i, j)
			var t2: float = d.tamanho * 1.5 * d.escala * d.figura; luz.position.x = (me.x / n - 0.5) * t2; luz.position.z = (me.y / n - 0.5) * t2
	if de.size() == n * n and de != b: m.set_shader_parameter("cresce", 0.0); var t := create_tween(); t.tween_method(func(v: float): m.set_shader_parameter("cresce", v), 0.0, 1.0, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
func deitar() -> void:
	var f := folha_mancha(); var ce = get_parent(); if f == null or not ce is MesaCena: return
	var k := [Vector3(d.x, d.y, d.z), d.giro, d.escala, d.tamanho, [ce.mundo.d.get("semente", 0), ce.mundo.d.get("relevo", 0), ce.mundo.d.get("barro", {}).hash()] if ce.mundo.ligado else []]; if k == _mk and f.has_meta("deitada"): return
	_mk = k; f.set_meta("deitada", 1); var t: float = d.tamanho * 1.5 * d.escala * d.figura; var eu := Vector3(d.x, 0, d.z); var g := deg_to_rad(d.giro); var s0: float = ce.solo_visto(d.x, d.z)
	f.material_override.set_shader_parameter("relevo", ce.mundo.ligado)
	f.mesh = Mancha.folha(t, func(x: float, z: float) -> float:
		var w := eu + Vector3(x, 0, z).rotated(Vector3.UP, g); var h: float = ce.solo_visto(w.x, w.z); for q in [Vector2(0.5, 0), Vector2(-0.5, 0), Vector2(0, 0.5), Vector2(0, -0.5)]: h = maxf(h, minf(ce.solo_visto(w.x + q.x, w.z + q.y), h + 0.35))
		return clampf(h - s0, -40.0, 40.0)) if ce.mundo.ligado else f.mesh
# Quanto líquido há neste ponto do mundo (0 a 1).
func na_mancha(v: Vector3) -> float:
	if _mn == 0: return 0.0
	var q := ponto_mancha(v); var i := int(floorf(q.x)); var j := int(floorf(q.y)); return _mb[j * _mn + i] / 255.0 if i >= 0 and j >= 0 and i < _mn and j < _mn else 0.0
func ponto_mancha(v: Vector3) -> Vector2: var t: float = d.tamanho * 1.5 * d.escala * d.figura; var q := (v - Vector3(d.x, v.y, d.z)).rotated(Vector3.UP, -deg_to_rad(d.giro)) / t; return (Vector2(q.x, q.z) + Vector2(0.5, 0.5)) * _mn
# As portas desta construção: cada uma no estado que a mesa guarda.
var _po := {}; var tem_portas := false
func da_figura() -> Transform3D: return corpo.get_child(0).global_transform if corpo and corpo.get_child_count() > 0 else global_transform
func portas() -> Array: return corpo.find_children("porta_*", "Node3D", true, false).filter(func(n): return n.has_meta("porta")) if corpo and d.tipo == "modelo" else []
func _portas(ja: bool) -> void:
	_po = (d.get("portas", {}) as Dictionary).duplicate(); tem_portas = not portas().is_empty(); for n in portas(): Portas.girar(n, Portas.aberta(n.get_meta("porta"), _po), ja)
func _modelo() -> void:
	var id := _id()
	if Prontos.e(id):
		if Especial.e(id): _especial(); return
		Prontos.cena(id)
	if cenas.has(id): _montar(cenas[id]); return
	var arq := Dados.pasta_item(id) + "/modelo.scn"
	_reserva()
	if not FileAccess.file_exists(arq): return
	ResourceLoader.load_threaded_request(arq); _esperando = true; set_process(true)

func _process(dt: float) -> void:
	_altura_mao(dt); _deslizar(dt); var voa: bool = _voo != null
	if voa: _bal = sin(Time.get_ticks_msec() * 0.0016 + position.x) * minf(0.07, float(d.voa) * 0.06) if not Dados.cfg.parado else 0.0; _erguer(ergue)
	if not _esperando: set_process(_leva > 0 or _mao or _cai or voa); return
	var id := _id()
	if not cenas.has(id):
		var arq := Dados.pasta_item(id) + "/modelo.scn"; var st := ResourceLoader.load_threaded_get_status(arq)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return
		_esperando = false
		if _liso.has(id):      # a animação está sendo alisada fora da tela principal
			if not WorkerThreadPool.is_task_completed(_liso[id][1]): _esperando = true; return
			WorkerThreadPool.wait_for_task_completion(_liso[id][1]); cenas[id] = _liso[id][0]; _liso.erase(id)
		elif st == ResourceLoader.THREAD_LOAD_LOADED: var ce: PackedScene = ResourceLoader.load_threaded_get(arq); _liso[id] = [ce, WorkerThreadPool.add_task(alisar.bind(ce))]; _esperando = true; return
		if not cenas.has(id): return
	_esperando = false; _montar(cenas[id]); _c0 = corpo.position; _y0 = corpo.position.y; _erguer(ergue); _estado()

# Enquanto carrega (ou se o modelo sumiu da biblioteca): um bloco no lugar, para nada se perder.
func _reserva() -> void:
	_limpar(); var t: float = d.tamanho * 1.5 * d.escala; corpo = Node3D.new(); add_child(corpo); altura = t
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(t * 0.6, t, t * 0.6); m.mesh = b; m.position.y = t / 2; var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.7, 0.7, 0.75, 0.35); mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.render_priority = 20; if Pacote.negados.has(d.item): mt.albedo_color = Color(0.5, 0.5, 0.56); mt.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	m.material_override = mt; corpo.add_child(m)
	_caixa(b.size, Vector3(0, t / 2, 0)); anel.scale = Vector3(t, 1, t)

func _caixa(t: Vector3, c: Vector3) -> void:
	var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = t.max(Vector3.ONE * 0.05); cs.shape = b; cs.position = c; forma.add_child(cs)

func _montar(cena: PackedScene) -> void:
	_limpar(); var i := info(d.item); var cx: Array = i.get("caixa", [0, 0, 0, 1, 1, 1])
	var caixa := AABB(Vector3(cx[0], cx[1], cx[2]), Vector3(cx[3], cx[4], cx[5])); var aj := _ajuste(); var fora: Array = aj.get("fora", []); var vira := Basis(Vector3.RIGHT, PI / 2 * int(d.virar))
	if not fora.is_empty():      # sem as partes escondidas, a medida é a do que sobrou
		var prim := true
		for x in i.get("partes", []):
			if x.no in fora: continue
			var b := AABB(Vector3(x.caixa[0], x.caixa[1], x.caixa[2]), Vector3(x.caixa[3], x.caixa[4], x.caixa[5])); caixa = b if prim else caixa.merge(b); prim = false
	if aj.has("q"): vira = Basis.from_euler(Vector3(deg_to_rad(aj.q[0]), deg_to_rad(aj.q[1]), deg_to_rad(aj.q[2]))) * vira
	var gc: AABB = Transform3D(vira, Vector3.ZERO) * caixa
	var alvo: float = d.tamanho * 1.5; var k: float = minf(alvo * 0.9 / maxf(maxf(gc.size.x, gc.size.z), 1e-6), alvo * 1.25 / maxf(gc.size.y, 1e-6)) * d.escala * d.figura * float(aj.get("escala", 1.0)); var ub: float = alvo * d.escala; var hb: float = 0.09 * sqrt(d.tamanho) * d.escala if d.base in ["redonda", "quadrada", "hexagonal"] else 0.0; var sobe: float = hb + d.figura_y
	var base := Vector3(gc.get_center().x, gc.position.y, gc.get_center().z)
	var tr := Transform3D(vira.scaled(Vector3.ONE * k), -base * k + Vector3(0, sobe, 0))
	corpo = Node3D.new(); add_child(corpo); var figura := Node3D.new(); figura.transform = tr; corpo.add_child(figura); var n := cena.instantiate(); figura.add_child(n)
	if Prontos.e(d.item): for m in n.find_children("*", "MeshInstance3D", true, false): m.mesh = Montar.trocada(m.mesh, d.get("partes", {}), d.tinta); m.set_instance_shader_parameter("peca", 1.0)
	if hb > 0.0: TokenMalha.base(corpo, d.base, ub, hb, Color(d.cor)); _caixa(Vector3(ub * 0.84, hb, ub * 0.84), Vector3(0, hb / 2, 0))
	_vivo(n); if i.get("cor") is bool and i.cor: _pintar(n, Color(d.cor) if d.base == "" else Color(d.tinta) if d.tinta != "" else Color(Dados.cfg.cor_objeto))
	else: _tingir()
	for x in fora:
		var no := n.get_node_or_null(NodePath(x))
		if no: no.visible = false
	altura = gc.size.y * k + sobe; var t := gc.size * k; lado = maxf(ub, maxf(t.x, t.z) * 1.08); anel.scale = Vector3(lado, 1, lado)
	var c: Array = i.get("casco", [])
	if c.size() >= 12 and fora.is_empty() and t.min_axis_index() >= 0 and t[t.min_axis_index()] > t[t.max_axis_index()] * 0.03:
		var pts := PackedVector3Array()
		for q in range(0, c.size(), 3): pts.append(tr * Vector3(c[q], c[q + 1], c[q + 2]))
		var cs := CollisionShape3D.new(); var f := ConvexPolygonShape3D.new(); f.points = pts; cs.shape = f; forma.add_child(cs)
	else: _caixa(t, Vector3(0, sobe + t.y / 2, 0))
	if fora.is_empty() and serve_de_piso(): _exata.call_deferred(n, tr)
	for a in n.find_children("*", "AnimationPlayer", true, false):
		_tocador = a; animacoes = Array(a.get_animation_list()).filter(func(x): return x != "RESET"); break
	if d.opacidade < 1.0: _transparente(d.opacidade)
	carregou.emit()

# Só a parte da peça pronta feita do material "cor" recebe a tinta do Mestre.
func _pintar(n: Node, c: Color) -> void:
	for m in n.find_children("*", "MeshInstance3D", true, false):
		for k in m.mesh.get_surface_count():
			var mt: Material = m.mesh.surface_get_material(k)
			if mt and mt.resource_name == "cor": var q := mt.duplicate(); q.albedo_color = c; m.set_surface_override_material(k, q)

func _plano() -> void:
	_limpar(); corpo = Node3D.new(); add_child(corpo); var tx := foto(d.foto) if d.item == "" and d.foto != "" else textura(d.item); var i := info(d.item); var asp: float = i.get("largura", 1.0) / maxf(i.get("altura", 1.0), 1.0)
	if d.tipo == "ficha":
		var r: float = d.tamanho * 1.5 * 0.45 * d.escala * d.figura; altura = 0.16
		var b := MeshInstance3D.new(); var cl := CylinderMesh.new(); cl.top_radius = r; cl.bottom_radius = r * 1.03; cl.height = 0.14; cl.radial_segments = 48; b.mesh = cl; b.position.y = 0.07
		var mb := StandardMaterial3D.new(); mb.albedo_color = Color(d.cor); mb.metallic = 0.35; mb.roughness = 0.45; b.material_override = mb; corpo.add_child(b)
		var f := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2.ONE * r * 1.8; f.mesh = p; f.position.y = 0.146; var mt := ShaderMaterial.new(); mt.shader = _sh_ficha(); mt.set_shader_parameter("img", tx); mt.set_shader_parameter("asp", asp); mt.set_shader_parameter("tem", tx != null); mt.set_shader_parameter("fundo", Color(d.cor).darkened(0.35)); f.material_override = mt; corpo.add_child(f)
		lado = r * 2.0; _tingir(); _caixa(Vector3(r * 2, 0.16, r * 2), Vector3(0, 0.08, 0)); anel.scale = Vector3(maxf(d.tamanho * 1.5, r * 2.2), 1, maxf(d.tamanho * 1.5, r * 2.2))
	else:
		# mapa: "tamanho" é a largura em quadrados
		var tb := Malha.tabuleiro(d, asp); var w := tb.x; var h := tb.y; altura = 0.02; var laje: bool = d.grosso > 0.0 or d.molde != "" or not d.pes in ["", "sem"]      # os tabuleiros de antes continuam como eram
		var m := MeshInstance3D.new(); m.mesh = MesaFeita.chapa(Tabuleiro.forma(d), w, h); m.position.y = 0.008; var mt := StandardMaterial3D.new(); mt.albedo_texture = tx; mt.roughness = 1.0; mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; if d.item == "pronto:tabuleiro" or tx == null: mt.albedo_color = Color(d.cor)
		mt.albedo_color.a = d.opacidade; mt.render_priority = mini(ordem, 9); m.material_override = mt; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; corpo.add_child(m)
		if laje: altura = Tabuleiro.corpo(d, w, h, corpo); m.position.y = altura + 0.006
		if laje and tx == null or d.item == "pronto:tabuleiro" and d.tampo != "": m.material_override = Tabuleiro.material(d, w, h); m.transparency = 1.0 - d.opacidade
		if not laje and d.moldura != "" and MesaFeita.BORDAS.has(d.moldura) and d.moldura != "sem":
			var bd: Array = MesaFeita.BORDAS[d.moldura]; var lg := minf(w, h) * 0.055; var mo := MesaFeita.new(); mo.borda(MesaFeita.contorno("retangular", w, h), d.moldura, lg, [bd[6], bd[7], bd[8]], true); mo.position.y = lg * 0.06; corpo.add_child(mo); m.position.y = lg * 0.05; altura = lg * 0.3
		if d.grade.get("on", false) and d.grade.get("visivel", true): _grade(w, h, m.position.y + maxf(0.006, minf(w, h) * 0.0006))
		if not laje and (d.moldura != "" or d.item == "pronto:tabuleiro"): var fd := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(w, maxf(altura, 0.06) * 0.9, h); fd.mesh = bx; fd.position.y = m.position.y - bx.size.y * 0.5 - 0.004; var mf := StandardMaterial3D.new(); mf.albedo_color = Color("2b2622"); mf.roughness = 0.9; fd.material_override = mf; corpo.add_child(fd)
		_tingir(); lado = maxf(w, h); if not laje: _caixa(Vector3(w, maxf(0.02, altura), h), Vector3(0, 0.0, 0))
		elif Tabuleiro.forma(d) == "retangular": _caixa(Vector3(w, altura, h), Vector3(0, altura / 2, 0))
		else:
			var cs := CollisionShape3D.new(); var cv := ConvexPolygonShape3D.new(); var pt := PackedVector3Array()
			for v in MesaFeita.contorno(d.molde, w, h)[0]: pt.append_array([Vector3(v.x, 0, v.y), Vector3(v.x, altura, v.y)])
			cv.points = pt; cv.margin = 0.001; cs.shape = cv; forma.add_child(cs)
		anel.scale = Vector3(w * 1.01, 1, h * 1.01)
	carregou.emit()

# A malha própria do tabuleiro, desenhada em cima da imagem dele.
static var _shg: Shader
func _grade(w: float, h: float, y: float) -> void:
	if _shg == null: _shg = Shader.new(); _shg.code = "shader_type spatial;\nrender_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;\n#include \"res://cena/comum.gdshaderinc\"\nvarying vec2 p;\nvoid vertex(){p=VERTEX.xz;}\nvoid fragment(){ALBEDO=cor_malha;ALPHA=linhas(p,dFdx(p),dFdy(p))*opacidade;}"
	var g: Dictionary = Malha.GRADE.merged(d.grade, true); var n := MeshInstance3D.new(); n.mesh = MesaFeita.chapa(Tabuleiro.forma(d), w, h); n.position.y = y; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m := ShaderMaterial.new(); m.shader = _shg; m.render_priority = mini(ordem + 1, 10)
	for x in [["hexagonal", g.forma == "hexagonal"], ["lado", w / maxf(0.2, g.n)], ["origem", Vector2(-w / 2 + g.dx + g.fx * w / maxf(0.2, g.n), -h / 2 + g.dz + g.fz * w / maxf(0.2, g.n))], ["giro", deg_to_rad(g.giro)], ["cor_malha", Color(g.cor)], ["opacidade", g.opacidade], ["espessura", g.espessura]]: m.set_shader_parameter(x[0], x[1])
	n.material_override = m; n.set_meta("grade", true); corpo.add_child(n)
static var _shf: Shader
static func _sh_ficha() -> Shader:
	if _shf == null:
		_shf = Shader.new(); _shf.code = "shader_type spatial;\nuniform sampler2D img:source_color,filter_linear_mipmap_anisotropic;\nuniform float asp=1.0;\nuniform float nitido=0.0;\nuniform bool tem=true;uniform vec3 fundo:source_color=vec3(0.16);uniform vec3 tinta:source_color=vec3(1.0);\nvoid fragment(){vec2 v=UV-0.5;float r=length(v)*2.0;if(r>1.0)discard;vec2 e=asp>1.0?vec2(1.0/asp,1.0):vec2(1.0,asp);vec2 u=v*e+vec2(0.5,asp<1.0?0.5*asp+(1.0-asp)*0.15:0.5);vec4 c=tem?texture(img,u,-0.6*nitido):vec4(0.0);if(tem){vec3 bo=texture(img,u,1.6).rgb;c.rgb=clamp(c.rgb+(c.rgb-bo)*0.45*nitido*c.a,0.0,1.0);}ALBEDO=mix(tem?vec3(0.16):fundo,c.rgb*tinta,c.a);ROUGHNESS=0.7;}"
	return _shf

func _estado() -> void:
	anel.set_instance_shader_parameter("quadro", 1.0 if d.tipo == "mapa" or d.tamanho != 1.0 else 0.0)
	_anel(); _ver(); _voar()
	if corpo: _transparente(0.35 if d.oculta else (d.opacidade if d.tipo != "mapa" else 1.0))
	if _tocador and not animacoes.is_empty():
		var a := int(d.animacao)
		if a < 0 or a >= animacoes.size(): _tocador.stop()
		elif _tocador.current_animation != animacoes[a]: _tocador.play(animacoes[a])
	if d.mostra_nome and d.nome != "" and not nome_fora:
		if rotulo == null:
			rotulo = Label3D.new(); rotulo.font = load("res://fontes/Outfit-Bold.ttf"); rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED; rotulo.fixed_size = true; rotulo.pixel_size = 0.0006; rotulo.font_size = 44; rotulo.outline_size = 14; rotulo.no_depth_test = true; rotulo.render_priority = 20; rotulo.outline_render_priority = 19; add_child(rotulo)
		rotulo.text = d.nome; rotulo.position.y = altura + 0.35 + ergue; rotulo.visible = true
	elif rotulo: rotulo.visible = false

func _transparente(a: float) -> void:
	for m in corpo.find_children("*", "GeometryInstance3D", true, false): TokenMalha.opacidade(m, a)

# ---------------------------------------------------------------- Luz, tinta e movimento
var longe := false              # está numa mesinha que não aparece agora
static var esconde := false      # mostrar como os jogadores veem: o que está na névoa some
func nevoa(sim: bool) -> void:
	na_nevoa = sim; _ver()
var na_treva := false            # numa área sem luz, fora do alcance de quem enxerga no escuro
func treva(sim: bool) -> void: if sim != na_treva: na_treva = sim; _ver()
# Pequena na tela ou atrás da câmera: a animação para, e a sombra dela sai da conta. Volta sozinha.
var _dorme := false; var _sem_sombra := false
func repousar(sim: bool, pontos: float) -> void:
	if _tocador and is_instance_valid(_tocador) and sim != _dorme: _tocador.active = not sim
	_dorme = sim; var ss := pontos < (14.0 if _sem_sombra else 10.0); if ss == _sem_sombra or corpo == null: return
	_sem_sombra = ss
	for m in corpo.find_children("*", "GeometryInstance3D", true, false):
		if ss and m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.set_meta("tinha", true)
		elif not ss and m.has_meta("tinha"): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; m.remove_meta("tinha")
var miuda := false               # longe demais para aparecer na tela: nem se desenha
var acima := false      # em cima de um morro cortado
func _ver() -> void: visible = not acima and not longe and not miuda and not ((na_nevoa or na_treva) and esconde)
# O que a peça ilumina: o que já vem no objeto, mais o que o Mestre mudou.
static func luz_de(p: Dictionary) -> Dictionary:
	var l: Dictionary = {"on": false, "cor": "ffb45a", "forca": 1.0, "alcance": 6.0}.merged(info(p.item).get("luz", {}), true) if p.tipo != "ficha" else {"on": false, "cor": "ffb45a", "forca": 1.0, "alcance": 6.0}
	if info(p.item).has("luz") and not info(p.item).luz.has("on"): l.on = true
	return l.merged(p.luz, true)
var _luz_ch := ""
func _acender() -> void:
	if corpo == null: return
	var l := luz_de(d); var ch := str(l) + str(altura) + str(d.escala)
	if luz != null and is_instance_valid(luz) and ch == _luz_ch: return
	_luz_ch = ch
	if luz != null and is_instance_valid(luz): luz.queue_free()
	luz = null; luz_forca = 0.0
	if not l.on: return
	var alto: float = l.get("alto", 0.0); var al: float = l.alcance * 1.5
	if l.get("foco", false):
		var s := SpotLight3D.new(); var h: float = alto if alto > 0.0 else 6.0; var ab: float = l.get("abre", 0.0); s.spot_range = maxf(al, h) * 1.15 + 2.0; s.spot_angle = clampf(ab if ab > 0.0 else rad_to_deg(atan(l.alcance * 0.75 / 6.0)), 2, 85); s.spot_angle_attenuation = 0.7; s.rotation.x = -PI / 2; s.position.y = h; s.spot_attenuation = 0.6; luz = s
	else:      # luz larga precisa vir de mais alto, senão o primeiro morrinho corta tudo
		var o := OmniLight3D.new(); o.omni_range = al; o.omni_attenuation = 1.35; o.position.y = alto if alto > 0.0 else altura * float(l.get("y", 1.0)) + 0.12 * sqrt(d.escala) + maxf(0.0, al - 9.0) * 0.16; o.light_size = 0.0; luz = o
	luz.light_color = Color(l.cor); luz_forca = float(l.forca) * (6.2 if l.get("foco", false) else 2.6 * lerpf(1.0, 1.7, clampf(al / 40.0, 0.0, 1.0))); luz.light_energy = luz_forca; luz.light_specular = 0.35; luz.shadow_bias = 0.06; luz.shadow_normal_bias = 1.2; luz.set("shadow_caster_mask", 0xFFFFFFFF & ~2); luz.set_meta("treme", l.get("treme", false)); luz.set_meta("sombra", l.get("sombra", true)); luz.light_volumetric_fog_energy = 1.6; corpo.add_child(luz)
	for m in corpo.find_children("*", "GeometryInstance3D", true, false): m.layers = 3; m.set_layer_mask_value(1, false); m.set_layer_mask_value(2, true)
# Multiplica a cor de qualquer peça, sem perder a pintura dela. A base não muda.
func _tingir() -> void:
	if d.tinta == "" or corpo == null: return
	var c := Color(d.tinta)
	for m in corpo.find_children("*", "MeshInstance3D", true, false):
		if m.has_meta("base"): continue
		if m.material_override is ShaderMaterial: m.material_override.set_shader_parameter("tinta", c); continue
		if m.material_override is BaseMaterial3D: m.material_override.albedo_color = Color(m.material_override.albedo_color * c, m.material_override.albedo_color.a); continue
		if m.mesh == null: continue
		for k in m.mesh.get_surface_count():
			var mt: Material = m.get_active_material(k)
			if mt is BaseMaterial3D: var q := mt.duplicate(); q.albedo_color = Color(q.albedo_color * c, q.albedo_color.a); m.set_surface_override_material(k, q)
			elif mt is ShaderMaterial and mt.shader and mt.shader.resource_path.get_file() in ["pedra.gdshader", "folhagem.gdshader"]: var q := mt.duplicate(); q.set_shader_parameter("tinta", c); m.set_surface_override_material(k, q)      # as de "obra" já foram tingidas na malha
# O fogo das peças prontas balança de verdade.
static var _fogo: Shader
func _vivo(n: Node) -> void:
	if not Prontos.e(d.item): return
	for m in n.find_children("*", "MeshInstance3D", true, false):
		for k in m.mesh.get_surface_count():
			var mt: Material = m.mesh.surface_get_material(k)
			if mt == null or not mt.resource_name in ["fogo", "fogo2"]: continue
			if _fogo == null: _fogo = Shader.new(); _fogo.code = "shader_type spatial;\nrender_mode unshaded,shadows_disabled;\nuniform vec3 cor:source_color;uniform float f=1.0;\nvarying float h;\nvoid vertex(){vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;float s=w.x*7.0+w.z*5.0+NODE_POSITION_WORLD.x*13.0;h=clamp(dot(NORMAL,vec3(0.0,1.0,0.0))*0.5+0.5,0.0,1.0);float a=0.035*h;VERTEX.x+=sin(TIME*9.0+s+VERTEX.y*9.0)*a;VERTEX.z+=cos(TIME*7.3+s*1.3+VERTEX.y*8.0)*a;VERTEX.y+=sin(TIME*11.0+s)*a*0.8;}\nvoid fragment(){ALBEDO=cor*f*(0.9+0.1*sin(TIME*8.0));}"
			var s := ShaderMaterial.new(); s.shader = _fogo; s.set_shader_parameter("cor", Color("ffd86a") if mt.resource_name == "fogo2" else Color("ff8a1e")); s.set_shader_parameter("f", 2.6 if mt.resource_name == "fogo2" else 1.7); m.set_surface_override_material(k, s)
# Modelo gravado "aos degraus" andava aos pulos: liga um quadro no outro.
static var _liso := {}      # id -> [cena, tarefa]
# Modelos do mesmo pacote trazem a mesma textura dentro: a memória guarda uma só, sem perder nada. marca: a impressão digital da imagem.
static var _marcas := {}; static var _tranca := Mutex.new()
static func digital(b: PackedByteArray) -> String: var h := HashingContext.new(); h.start(HashingContext.HASH_SHA1); h.update(b); return h.finish().hex_encode()
static func dividir(n: Node) -> void:
	var vi := {}; _tranca.lock()
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null: continue
		for s in mi.mesh.get_surface_count():
			for mt in [mi.mesh.surface_get_material(s), mi.get_surface_override_material(s)]:
				if not mt is BaseMaterial3D or vi.has(mt): continue
				vi[mt] = true
				for k in BaseMaterial3D.TEXTURE_MAX:
					var t: Texture2D = mt.get_texture(k); if t == null or not t.has_meta("marca"): continue
					var c: String = t.get_meta("marca"); var w: WeakRef = _marcas.get(c); var ja = w.get_ref() if w else null
					if ja == null: _marcas[c] = weakref(t)
					elif ja != t: mt.set_texture(k, ja)
	_tranca.unlock()
static func alisar(c: PackedScene) -> void:
	if c == null: return
	var n := c.instantiate(); dividir(n)
	for a in n.find_children("*", "AnimationPlayer", true, false):
		for k in a.get_animation_list(): alisar_ani(a.get_animation(k))
	n.free()
static func alisar_ani(x: Animation) -> void:
	_sem_degraus(x)
	for t in x.get_track_count():
		if x.track_get_type(t) in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D, Animation.TYPE_BLEND_SHAPE] and x.track_get_interpolation_type(t) == Animation.INTERPOLATION_NEAREST: x.track_set_interpolation_type(t, Animation.INTERPOLATION_LINEAR)
# Alguns modelos trazem a pose parada, parada e de repente um pulo (curvas gravadas em degraus). Fica só o começo de cada degrau, e o movimento passa liso de um para o outro.
const PAUSA := 75                # parada mais longa que isto é pausa de verdade e continua parada
static func _sem_degraus(x: Animation) -> void:
	var ts := []; var parado := 0; var anda := 0
	for t in x.get_track_count():
		var ty := x.track_get_type(t); var n := x.track_get_key_count(t)
		if not ty in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D] or n < 8: continue
		var tira := PackedInt32Array(); var ant = x.track_get_key_value(t, 0); var ini := 0; var mexeu := 0
		for i in range(1, n + 1):
			var v = x.track_get_key_value(t, i) if i < n else null
			if i < n and v.is_equal_approx(ant): continue
			if i < n: mexeu += 1
			var r := i - 1 - ini
			if r > 0 and r <= PAUSA and i < n: for k in range(ini + 1, i): tira.append(k)
			elif r > 1: for k in range(ini + 1, i - 1): tira.append(k)
			ini = i; ant = v
		if mexeu > 2: anda += mexeu; parado += tira.size(); ts.append([t, tira])
	if parado < anda * 0.25: return      # movimento normal: não mexe em nada
	for a in ts:
		for k in range(a[1].size() - 1, -1, -1): x.track_remove_key(a[0], a[1][k])
		x.track_set_interpolation_type(a[0], Animation.INTERPOLATION_LINEAR)
func anima() -> bool: return _tocador != null and _tocador.is_playing()

# ---------------------------------------------------------------- Clique e apoio
# Outras peças podem ficar em cima dela? Sozinho: tudo o que é largo e não se mexe.
func serve_de_piso() -> bool:
	if int(d.get("piso", 0)) != 0: return int(d.piso) == 1
	if d.tipo == "mapa": return true
	return d.tipo == "modelo" and (info(d.item).get("piso", false) or lado > 5.9 and not Prontos.e(d.item))
func _exata(n: Node, tr: Transform3D) -> void:
	if not is_instance_valid(n) or not n.is_inside_tree() or not n.find_children("*", "Skeleton3D", true, false).is_empty(): return
	var id := _id()
	if not _faces.has(id):
		var f := PackedVector3Array()
		for m in n.find_children("*", "MeshInstance3D", true, false): f.append_array(n.global_transform.affine_inverse() * m.global_transform * m.mesh.get_faces())
		_faces[id] = f if f.size() < 1500000 else PackedVector3Array()
	if _faces[id].is_empty(): return
	var espera := _feito; await get_tree().create_timer(0.25).timeout      # no meio do deslizar não refaz a cada passo
	if not is_instance_valid(n) or espera != _feito: return
	var s := ConcavePolygonShape3D.new(); s.set_faces(tr * _faces[id]); s.backface_collision = true
	for c in forma.get_children(): forma.remove_child(c); c.queue_free()
	var cs := CollisionShape3D.new(); cs.shape = s; forma.add_child(cs); fina = true
# O raio passa mesmo pelo corpo do modelo, na pose em que ele está?
func acerta(de: Vector3, ate: Vector3) -> bool:
	if d.tipo != "modelo" or corpo == null: return true
	for m in corpo.find_children("*", "MeshInstance3D", true, false):
		if not m.is_visible_in_tree() or m.mesh == null: continue
		var me: Mesh = m.bake_mesh_from_current_skeleton_pose() if m.skin != null else m.mesh; var tm := me.generate_triangle_mesh(); var iv: Transform3D = m.global_transform.affine_inverse()
		if tm and not tm.intersect_segment(iv * de, iv * ate).is_empty(): return true
	return false
func _especial() -> void:
	_limpar(); corpo = Node3D.new(); add_child(corpo); var t: float = d.tamanho * 1.5 * d.escala * d.figura; var r := Especial.montar(corpo, d, t); altura = r[0]; lado = r[1]; anel.scale = Vector3(lado, 1, lado); _caixa(r[2], r[3]); carregou.emit()
