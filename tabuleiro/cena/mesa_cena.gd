class_name MesaCena
extends Node3D
# Desenha o documento: mesa, malha, luz, lugares dos jogadores, mundo, névoa e peças. Nunca muda os dados.

const MODELOS := {   # nome, desenho do tampo, cor1, cor2, cor da borda que combina
	"madeira": ["Madeira", 1, "6e5540", "43332a", "2b211b"], "medieval": ["Carvalho", 1, "6b3f22", "3c2012", "8a6a2c"], "escura": ["Ébano", 1, "38322e", "1d1917", "121011"], "clara": ["Pinho", 1, "b08a5c", "8a663f", "5a3d24"],
	"pedra": ["Pedra", 2, "8b8a86", "55544f", "3c3a37"], "pedra_escura": ["Cripta", 2, "56545a", "2c2b32", "232227"], "marmore": ["Mármore", 5, "e8e4dc", "6a6670", "4a4640"], "marmore_negro": ["Ônix", 5, "26252c", "b8a070", "1a191e"],
	"feltro": ["Feltro", 3, "2f6b48", "1d4a31", "4a2c18"], "feltro_vinho": ["Veludo", 3, "7a2230", "4c121d", "4a1717"], "feltro_azul": ["Azul real", 3, "2a4a7c", "182c50", "2b211b"], "couro": ["Couro", 6, "6e4428", "3c2214", "2e1c12"], "pergaminho": ["Pergaminho", 7, "dcc69a", "b0905e", "53351f"],
	"grama": ["Grama", 11, "5f8a40", "3a5f2c", "5a432c"], "terra": ["Terra", 15, "7a5c40", "4a3626", "3a2a20"], "areia": ["Areia", 12, "d8b67c", "b08a54", "6b4a2c"], "neve": ["Neve", 16, "eef3fa", "b8cade", "7fb2d8"], "gelo": ["Gelo", 8, "bcdcf0", "5a90b8", "7fb2d8"], "agua": ["Água", 13, "3a90b8", "123f60", "4d3a2a"], "brasa": ["Lava", 10, "ff6a20", "241a1a", "2b2022"],
	"metal": ["Metal", 9, "8a8c92", "44464c", "6b4a2c"], "ouro_velho": ["Ouro velho", 9, "a8813c", "5a4020", "7a2420"], "estrelas": ["Estrelas", 14, "4a5ab8", "120e30", "3a3550"], "futurista": ["Futurista", 4, "35c6e8", "101820", "1c2733"], "minimalista": ["Branca", 0, "d9d6cf", "d9d6cf", "b9b5ac"], "personalizada": ["Lisa", 0, "6d6a75", "6d6a75", "35333a"]}
const AMBIENTES := {   # nome, cor da luz, força, luz ambiente, força, fundo de cima, fundo de baixo, ângulo
	"taverna": ["Taverna", "ffd9a8", 1.5, "b89a86", 0.55, "2a201c", "120e0d", -52], "dia": ["Clareira", "fff3d6", 1.45, "c4d2c0", 0.5, "9dbbdc", "d9e3ec", -55],
	"entardecer": ["Castelo", "ffb070", 1.7, "9a86b4", 0.55, "5a4a78", "e0956a", -28], "noite": ["Floresta à noite", "b4c8ff", 1.15, "6878a8", 0.6, "0b1024", "1a2240", -50],
	"masmorra": ["Masmorra", "ffcf9c", 1.1, "7a7280", 0.45, "0c0b0e", "050506", -65], "neve": ["Montanha nevada", "d4e2ff", 1.7, "8fb0e0", 0.7, "0a1a38", "23406e", -48], "vulcao": ["Vulcão", "ffc8a4", 1.7, "8c6a68", 0.55, "1c0d12", "3a1612", -45], "astral": ["Astral", "dcd2ff", 1.6, "8678cc", 0.7, "0a0618", "1c1040", -55],
	"neutro": ["Vazio", "ffffff", 1.4, "c8c8d0", 0.7, "2b2d33", "17181c", -52]}
# Jeitos de luz: nome, cor do sol ("" = a do cenário), força, cor do ambiente, força, cor do cenário, força
const JEITOS := {"": ["Do cenário", "", 1.0, "", 1.0, "ffffff", 1.0], "clara": ["Clara", "ffffff", 1.25, "dfe4ee", 1.35, "ffffff", 1.12], "quente": ["Pôr do sol", "ffa25a", 1.2, "a07a80", 0.9, "ffdcb8", 0.95], "luar": ["Luar", "9db8ff", 0.5, "4a5c94", 0.55, "8aa4e0", 0.5], "velas": ["Só as velas", "ffb070", 0.05, "5a4a50", 0.28, "c89a78", 0.26], "tempestade": ["Tempestade", "b8c8d8", 0.6, "6a7888", 0.75, "a8b8c8", 0.55], "sangue": ["Lua de sangue", "ff5a48", 0.8, "6a2a34", 0.7, "ff8a78", 0.5], "feerica": ["Feérica", "d8a8ff", 0.8, "5a8aa0", 0.9, "c8b8ff", 0.7]}
static var _fotos := {}
static func foto(k: String) -> Texture2D:
	if not _fotos.has(k): var a = Prontos.pasta() + "/cenarios/%s_mini.jpg" % k; _fotos[k] = ImageTexture.create_from_image(Image.load_from_file(a)) if FileAccess.file_exists(a) else null
	return _fotos[k]
# Medidas da mesa: w e d da área de jogo, W e D da mesa inteira com os lugares, cx e cz do meio dela.
static func medidas(m: Dictionary) -> Dictionary:
	var w: float = m.largura * 1.5; var d: float = m.comprimento * 1.5; var r := {"w": w, "d": d, "W": w, "D": d, "cx": 0.0, "cz": 0.0, "tras": 0.0, "lado": 0.0, "frente": 0.0}; var l: Dictionary = m.lugares
	if not l.on or m.forma != "retangular" or m.mundo.get("tipo", "") != "": return r
	var f: float = l.fundo * 1.5; if not Mesinhas.jogam(m).is_empty(): r.tras = f; if l.get("volta", false): r.lado = f
	if l.mestre: var af: float = l.get("area", {}).get("fundo", 0.0); r.frente = af * 1.5 if af > 0.0 else f
	r.W = w + r.lado * 2; r.D = d + r.tras + r.frente; r.cz = (r.frente - r.tras) / 2; return r
# Onde fica o lugar de cada um: [dados, retângulo em metros]. Estica junto com a mesa.
static func lugares(m: Dictionary) -> Array:
	var x := medidas(m); var l: Array = Mesinhas.jogam(m); var s := []; if x.tras <= 0.0 and x.frente <= 0.0: return s
	if x.tras > 0.0:
		var n := l.size(); var nl := 0
		if x.lado > 0.0: nl = mini(n / 2, roundi(n * x.d / (x.w + x.d * 2.0)))
		var nt := n - nl * 2; var k := 0
		for i in nl: s.append([l[k], Rect2(-x.w / 2 - x.lado, x.d / 2 - x.d / nl * (i + 1), x.lado, x.d / nl)]); k += 1
		for i in nt: s.append([l[k], Rect2(-x.w / 2 + x.w / nt * i, -x.d / 2 - x.tras, x.w / nt, x.tras)]); k += 1
		for i in nl: s.append([l[k], Rect2(x.w / 2, -x.d / 2 + x.d / nl * i, x.lado, x.d / nl)]); k += 1
	if x.frente > 0.0: s.append([{"id": "mestre", "nome": "Mestre", "cor": m.lugares.get("cor_mestre", "f0c060")}, Rect2(-x.W / 2, x.d / 2, x.W, x.frente)])
	return s

var doc: Documento
var nos := {}                    # id -> PecaCena
var tampo := MeshInstance3D.new()
var malha_no := MeshInstance3D.new()
var corpo := MesaFeita.new()
var luz := DirectionalLight3D.new()
var ambiente := WorldEnvironment.new()
var clima := Clima.new(); var _mergulho := false; var _bolhas: Node3D; var longe := Longe.new(); var pisado := Pisado.new(); var cenario := Cenario.new(); var mundo = Mundo.new(); var nevoa := Nevoa.new(); var ar := Ar.new(); var zonas := Node3D.new(); var mesinhas := Mesinhas.new()
var _mesa_vista := {}
var escolhidas := []
var riscos := MeshInstance3D.new(); var _riscos_ch := -1

func _ready() -> void:
	add_child(clima); clima.chao = solo
	var m := ShaderMaterial.new(); m.shader = load("res://cena/superficie.gdshader"); tampo.material_override = m; add_child(tampo)
	var g := ShaderMaterial.new(); g.shader = load("res://cena/malha.gdshader"); g.render_priority = 10; malha_no.material_override = g
	malha_no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(malha_no); add_child(corpo); add_child(zonas)
	var mr := StandardMaterial3D.new(); mr.vertex_color_use_as_albedo = true; mr.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mr.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mr.cull_mode = BaseMaterial3D.CULL_DISABLED; mr.render_priority = 9; riscos.material_override = mr; riscos.position.y = 0.026; riscos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(riscos)
	luz.shadow_enabled = true; luz.directional_shadow_max_distance = 90.0; luz.shadow_blur = 1.4; luz.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; add_child(luz); add_child(cenario); add_child(mundo); add_child(longe); add_child(ar); add_child(nevoa); mesinhas.cena = self; add_child(mesinhas)
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; var ceu := Sky.new(); ceu.sky_material = cenario.ceu; ceu.radiance_size = Sky.RADIANCE_SIZE_64; e.sky = ceu
	ceu.process_mode = Sky.PROCESS_MODE_INCREMENTAL if not Mundo.ECO else Sky.PROCESS_MODE_AUTOMATIC; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.15
	if Mundo.ECO: e.tonemap_mode = Environment.TONE_MAPPER_LINEAR; e.tonemap_exposure = 1.0      # no econômico a outra curva sai esmagada (cena/tom.gdshaderinc)
	ambiente.environment = e; add_child(ambiente)

func solo(x: float, z: float, r := 0.0) -> float:
	if not mundo.ligado: return 0.0
	var h = mundo.pisa(x, z)
	if r > 0.0: for v in [Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]: h = maxf(h, mundo.pisa(x + v.x, z + v.y))
	return h
# Um tabuleiro pousa no ponto mais alto do chão que ele cobre: nada o atravessa.
func _solo_de(p: Dictionary) -> float:
	if not mundo.ligado: return 0.0
	if p.tipo != "mapa":
		if not p.get("mancha", {}).is_empty(): return solo_visto(p.x, p.z)
		var s := solo(p.x, p.z, p.tamanho * 0.5); if p.get("y", 0.0) > -0.25 or mundo._cav.is_empty(): return s
		var c := mundo._cava_em(p.x, p.z); if c.is_empty() or int(c[5]) == 0: return s
		var m := solo(p.x, p.z); return m if absf(m + p.y - float(c[2])) <= absf(s + p.y - float(c[2])) else s      # debaixo da terra, a encosta lá em cima não empurra a peça
	var t := Malha.tabuleiro(p, Documento.aspecto(p)) / 2.0; var h := -INF; var n := clampi(ceili(maxf(t.x, t.y) / 2.0), 2, 12)
	for i in n + 1: for j in n + 1: var v := Vector2((i * 2.0 / n - 1.0) * t.x, (j * 2.0 / n - 1.0) * t.y).rotated(-deg_to_rad(p.giro)); h = maxf(h, mundo.pisa(p.x + v.x, p.z + v.y))
	return h
# Quanto descer, a partir da água, para pousar no fundo. 0 = não há água aqui.
func fundo_de(q: Dictionary) -> float:
	if not mundo.ligado or mundo.tipo.agua == null or int(mundo.tipo.agua) == 2: return 0.0
	var h := mundo.altura(q.x, q.z); return 0.0 if h < -900.0 or h > mundo.nivel() - 0.3 else snappedf(h - _solo_de(q), 0.01)
# As salas vão mudar para l: quem está lá dentro continua no mesmo piso, com ou sem teto. Devolve id -> altura nova.
func ao_escavar(pecas: Dictionary, l: Array) -> Dictionary:
	var r := {}; if not mundo.ligado: return r
	var antes := {}
	for id in pecas:
		var q: Dictionary = pecas[id]; var c := mundo._cava_em(q.x, q.z); if c.is_empty(): continue
		var y := _solo_de(q) + float(q.y); if int(c[5]) == 0 or y < mundo.altura(q.x, q.z) - 0.5 or absf(y - float(c[2])) < 0.3: antes[id] = y
	if antes.is_empty(): return r
	mundo._esperar(); var d0: Dictionary = mundo.d; mundo.d = d0.merged({"cavas": l}, true); mundo._ler_cavas()
	for id in antes:
		var q: Dictionary = pecas[id]; var c := mundo._cava_em(q.x, q.z); var y: float = antes[id] - _solo_de(q) if not c.is_empty() else maxf(0.0, q.y)
		if absf(y) < 0.02: y = 0.0
		if absf(y - float(q.y)) > 0.01: r[id] = snappedf(y, 0.001)
	mundo.d = d0; mundo._ler_cavas(); return r
# Peça que anda dentro de uma sala com teto ou no fundo da água: a altura que a mantém no piso de lá. null = não é o caso. o: de onde ela saiu.
func na_sala(q: Dictionary, o: Vector3):
	if not mundo.ligado: return null
	if mundo.corte.z > 0.0: var sc := mundo.sala_do_corte(q.x, q.z); if not sc.is_empty(): return float(sc[2]) - _solo_de(q)
	if o.y < -0.25 and absf(o.y - fundo_de(q.merged({"x": o.x, "z": o.z}, true))) < 0.4: return minf(0.0, fundo_de(q))      # estava no fundo da água: anda pelo fundo
	if mundo._cav.is_empty(): return null
	var c0 := mundo._cava_em(o.x, o.z); var c := mundo._cava_em(q.x, q.z); if c0.is_empty() or c.is_empty() or int(c[5]) == 0: return null
	if absf(_solo_de(q.merged({"x": o.x, "z": o.z}, true)) + o.y - float(c0[2])) > 1.5: return null
	var s := _solo_de(q); return float(c[2]) - s if s > float(c[2]) + 0.5 else null
# O chão que se vê: com o morro cortado, é a fatia ou o piso da sala. A câmera e o mouse andam por ele.
func solo_visto(x: float, z: float) -> float:
	var h := solo(x, z); var c: Vector4 = mundo.corte; if c.z <= 0.0 or h <= c.w or Vector2(x - c.x, z - c.y).length() > c.z: return h
	var s := mundo.sala_do_corte(x, z); return float(s[2]) if not s.is_empty() else c.w
func ver_por_dentro(v: Vector3, y: float) -> void: mundo.cortar(Vector2(v.x, v.z), y); _acima()
func parar_de_ver_por_dentro() -> void: mundo.descortar(); _acima()
# Quem está em cima do pedaço cortado sai da vista com ele.
func _acima() -> void:
	var c: Vector4 = mundo.corte; for id in nos: var n: PecaCena = nos[id]; var a: bool = c.z > 0.0 and n.position.y > c.w + 0.3 and Vector2(n.position.x - c.x, n.position.z - c.y).length() < c.z; if a != n.acima: n.acima = a; n._ver()
func no_chao(v: Vector3) -> Vector3: return v + Vector3(0, solo(v.x, v.z), 0) if mundo.ligado else v

# A câmera andou: o mundo cresce em volta dela, a sombra se ajusta à distância e as luzes mais perto fazem sombra.
var _olhou := Vector3.INF
var _onde := Vector3.ZERO
func mudou_olhar(c: Camera3D, alvo: Vector3, dist: float) -> void:
	_onde = alvo
	if mundo.ligado: mundo.seguir(alvo); longe.seguir(c.global_position, Mundo.alcance()); ar.position = c.global_position.lerp(no_chao(alvo), 0.4) - Vector3(0, 6, 0); var v := Vector2(alvo.x, alvo.z); var mr := clampf(dist * 1.5, 48.0, 190.0); for g in mundo.materiais(): g.set_shader_parameter("centro", v); g.set_shader_parameter("malha_raio", mr)
	var s := clampf(snappedf(dist * 2.6, maxf(4.0, dist * 0.25)), 14.0, 900.0); if absf(luz.directional_shadow_max_distance - s) > s * 0.12: luz.directional_shadow_max_distance = s
	if cenario.visible: cenario.olhar(dist)
	if _acesas.size() > 1 and alvo.distance_to(_olhou) > 4.0: _olhou = alvo; acender()
func de_novo() -> void: cenario._feito = ""; cenario._usa = ""; mundo._esperar(); mundo.d = {}; _mesa_vista = {}; atualizar()

func atualizar() -> void:
	if doc.mesa != _mesa_vista: _mesa_vista = doc.mesa.duplicate(true); _tampo()
	for id in nos.keys():
		if not doc.pecas.has(id): nos[id].queue_free(); nos.erase(id); _pe_k.erase(id)
	var ordem := 0; mundo.assentar(doc.pecas)
	for id in doc.pecas:
		var p: Dictionary = doc.pecas[id]
		if p.tipo == "mapa": ordem += 1
		if not nos.has(id): var n := PecaCena.new(); n.name = id; add_child(n); nos[id] = n
		nos[id].solo = _solo_de(p); nos[id].aplicar(p, ordem); nos[id].boia = _boia(p); nos[id].barco = _barco_de(p); nos[id].escolher(id in escolhidas); _alicerce(id, p)
	mesinhas.aplicar(doc.mesa); _donos(); enxergar(); acender(); _acima(); _quinas()

# Onde duas paredes se encontram em canto nasce uma coluna que fecha a fresta, em qualquer ângulo.
var _qn: Node3D; var _qn_k := ""
func _quinas() -> void:
	var ps := []; for id in doc.pecas:
		var q: Dictionary = doc.pecas[id]; if q.tipo != "modelo" or q.oculta or not str(q.item).begins_with("pronto:c_") or int(q.virar) != 0 or not q.tomba.is_empty() or q.voa > 0.0 or not nos.has(id): continue
		var e := Montar.encaixe_de(q); if e.get("tipo", "") == "parede": ps.append([id, q, e, nos[id].position])
	var k := str(ps.map(func(x): return [x[1].item, x[3].snappedf(0.01), snappedf(x[1].giro, 0.1), x[1].escala, x[1].tinta, x[1].partes, nos[x[0]].visible])); if k == _qn_k: return
	_qn_k = k; if _qn: _qn.queue_free(); _qn = null
	if ps.size() < 2: return
	var pts := {}
	for x in ps:
		var f := Montar._fator(x[1]); var d := Vector3(float(x[2].w) * 0.75 * f, 0, 0).rotated(Vector3.UP, deg_to_rad(x[1].giro))
		for s in [-1.0, 1.0]: var v: Vector3 = x[3] + d * s; pts.get_or_add(Vector3i((v * 8.0).round()), []).append([v, x, f])
	var gr := {}
	for c in pts:
		var l: Array = pts[c]; if l.size() < 2: continue
		var canto := false; for a in l: if absf(sin(deg_to_rad(float(a[1][1].giro) - float(l[0][1][1].giro)))) > 0.12: canto = true
		if not canto: continue
		var y: Dictionary = l[0][1][1]; var m: String = str(y.item).rsplit("_", true, 1)[1].left(1); var ch := "%s|%s|%s" % [m, y.partes, y.tinta]; if not gr.has(ch): gr[ch] = [Obra.new(), y]
		var h: float = l.map(func(a): return float(a[1][2].h) * a[2]).min(); Montar.quina(gr[ch][0], m, Transform3D(Basis(Vector3.UP, deg_to_rad(y.giro)), l[0][0]), h, l[0][2])
	if gr.is_empty(): return
	_qn = Node3D.new(); add_child(_qn); for ch in gr: var mi := MeshInstance3D.new(); mi.mesh = Montar.trocada(Montar._fim(gr[ch][0]), gr[ch][1].partes, gr[ch][1].tinta); _qn.add_child(mi)
# A base de pedra que leva a construção até o chão da encosta. Casa e piso abrem espaço no morro; parede, torre e muro só ganham a base.
var _pe_k := {}
func _alicerce(id: String, p: Dictionary) -> void:
	if p.tipo != "modelo": return
	var n: PecaCena = nos[id]; var a := {}
	if mundo.ligado and p.voa <= 0.0 and p.y <= 0.6 and p.y > -0.3 and int(p.virar) == 0 and p.tomba.is_empty() and Prontos.e(p.item):
		if mundo.assentadas.has(id): a = mundo.assentadas[id]
		elif Prontos.info(p.item).get("saia", false) and not mundo.forma() in ["masmorra", "astral", "ilhas"]:
			var i := Prontos.info(p.item); var c: Array = i.caixa; var al: float = p.tamanho * 1.5; var k: float = minf(al * 0.9 / maxf(c[3], c[5]), al * 1.25 / c[4]) * p.escala * p.figura * i.escala; a = {"id": id, "x": p.x, "z": p.z, "g": p.giro, "w": c[3] * k, "l": c[5] * k, "y": n.solo + p.y, "red": i.get("red", false)}
			for o in mundo.assentadas.values(): if absf(o.x - a.x) < (o.w + o.l + a.w + a.l) * 0.5 and Plantas.bate(o, a, -0.05): a = {}; break
			if not a.is_empty(): a.fundo = mundo._sob(a, mundo.quadra(a.x, a.z)).x - 0.3; a.desce = 0.0
	var ch := str(a); if _pe_k.get(id, "{}") == ch: return
	_pe_k[id] = ch; Predio.por_pe(n, a)
func uma(id: String) -> void: if nos.has(id) and doc.pecas.has(id): var p: Dictionary = doc.pecas[id]; nos[id].solo = _solo_de(p); nos[id].aplicar(p, nos[id].ordem); nos[id].boia = _boia(p); nos[id].barco = _barco_de(p)

# Um item da biblioteca mudou: refaz as peças que o usam.
func refazer(item: String) -> void:
	PecaCena._faces.erase(item)
	for id in nos:
		if doc.pecas.has(id) and doc.pecas[id].item == item: nos[id]._feito = ""; uma(id)

# Os riscos da mesa. mais = o que ainda está sendo desenhado.
func riscar(mais := {}) -> void:
	var v := PackedVector3Array(); var c := PackedColorArray(); for x in riscos.get_children(): riscos.remove_child(x); x.queue_free()
	for t in doc.mesa.tracos + ([mais] if not mais.is_empty() else []):
		var cor := Color(t.c); var r: float = t.l / 2.0; var ult = null; var pt: Array = t.p; var tx = t.get("tx", ""); var fe = t.get("f", 0.0)
		if tx is String and tx != "": _letreiro(tx, cor, r, Vector3(pt[0], solo(pt[0], pt[1]), pt[1])); continue
		if (fe is float or fe is int) and fe > 0.0 and pt.size() >= 6:      # por dentro, mais claro
			var pl := PackedVector2Array(); for k in range(0, pt.size() - 1, 2): var w := Vector2(pt[k], pt[k + 1]); if pl.is_empty() or pl[-1].distance_to(w) > 0.02 and pl[0].distance_to(w) > 0.02: pl.append(w)
			var ix := Geometry2D.triangulate_polygon(pl); for k in ix: v.append(Vector3(pl[k].x, solo(pl[k].x, pl[k].y) - 0.004, pl[k].y))
			while c.size() < v.size(): c.append(Color(cor, clampf(fe, 0.0, 1.0)))
		if t.get("tr", false) == true: _tracejado(pt, r, v)
		else:
			for k in range(0, pt.size() - 1, 2):
				var a := Vector3(pt[k], solo(pt[k], pt[k + 1]), pt[k + 1])
				for q in 8: v.append(a); v.append(a + Vector3(r, 0, 0).rotated(Vector3.UP, TAU * q / 8)); v.append(a + Vector3(r, 0, 0).rotated(Vector3.UP, TAU * (q + 1) / 8))
				if ult != null and a.distance_to(ult) > 0.001: var n: Vector3 = (a - ult).normalized().cross(Vector3.UP) * r; v.append_array([ult - n, ult + n, a + n, ult - n, a + n, a - n])
				ult = a
		while c.size() < v.size(): c.append(cor)
	if v.is_empty(): riscos.mesh = null; return
	var ar_ := []; ar_.resize(Mesh.ARRAY_MAX); ar_[Mesh.ARRAY_VERTEX] = v; ar_[Mesh.ARRAY_COLOR] = c; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar_); riscos.mesh = m
func _tracejado(pt: Array, r: float, v: PackedVector3Array) -> void:
	var passo := maxf(0.35, r * 7.0); var anda := 0.0
	for k in range(0, pt.size() - 3, 2):
		var a := Vector2(pt[k], pt[k + 1]); var b := Vector2(pt[k + 2], pt[k + 3]); var l := a.distance_to(b); if l < 0.001: continue
		var d := (b - a) / l; var n := Vector3(-d.y, 0, d.x) * r; var t := 0.0
		while t < l - 0.0001:
			var fase := fposmod(anda + t, passo); var corre := minf(l - t, (passo * 0.6 - fase) if fase < passo * 0.6 else (passo - fase)); corre = maxf(corre, 0.001)
			if fase < passo * 0.6: var q0 := a + d * t; var q1 := a + d * (t + corre); var p0 := Vector3(q0.x, solo(q0.x, q0.y), q0.y); var p1 := Vector3(q1.x, solo(q1.x, q1.y), q1.y); v.append_array([p0 - n, p0 + n, p1 + n, p0 - n, p1 + n, p1 - n])
			t += corre
		anda += l
func _letreiro(tx: String, cor: Color, r: float, a: Vector3) -> void:
	var lb := Label3D.new(); lb.text = tx; lb.font = load("res://fontes/Outfit-Bold.ttf"); lb.font_size = 96; lb.outline_size = 18; lb.modulate = cor; lb.outline_modulate = Color(0, 0, 0, 0.55) if cor.get_luminance() > 0.25 else Color(1, 1, 1, 0.6); lb.pixel_size = clampf(r * 9.0, 0.35, 6.0) / 96.0; lb.rotation.x = -PI / 2; lb.position = a + Vector3(0, 0.02, 0); lb.render_priority = 10; lb.outline_render_priority = 9; riscos.add_child(lb)

static func luzes_de(m: Dictionary) -> Dictionary: return Tempo.PADRAO.merged(m.luzes, true)
static func efeitos_de(m: Dictionary) -> Dictionary:
	if not m.efeitos.is_empty() or not m.particulas: return m.efeitos
	return Mundo.TIPOS[m.mundo.tipo].get("ar", {}) if Mundo.TIPOS.has(m.mundo.get("tipo", "")) else Cenario.efeitos(m.ambiente)
var _corpo_ch := ""
func _tampo() -> void:
	var m := doc.mesa; var x := medidas(m); Malha.vale = maxf(0.01, float(m.malha.valor)); mundo.aplicar(m.mundo); mundo.seguir(_onde); var so_mesa = not mundo.ligado
	var rc := hash(doc.mesa.tracos) + hash(m.mundo)
	if rc != _riscos_ch: _riscos_ch = rc; riscar()
	var ch := str([x, m.forma, m.borda, m.borda_tema, m.borda_larg, m.borda_cor, m.metal_cor, m.brilho_cor, m.pes, so_mesa, m.lugares, mesinhas.eu == "mestre"])
	tampo.visible = so_mesa; corpo.visible = so_mesa; zonas.visible = so_mesa
	if ch != _corpo_ch:
		_corpo_ch = ch; tampo.mesh = MesaFeita.chapa(m.forma, x.W, x.D); malha_no.mesh = MesaFeita.chapa(m.forma, x.w, x.d); var ce := Vector3(x.cx, 0, x.cz); tampo.position = ce; corpo.position = ce
		if so_mesa: corpo.montar(m, x.W, x.D, -Cenario.TAMPO * maxf(x.W / 2.7, x.D / 2.0)); _zonas()
		else: corpo.limpar()
	var s: ShaderMaterial = tampo.material_override; var img: Texture2D = null
	if m.imagem != "": img = PecaCena.textura(m.imagem)
	s.set_shader_parameter("tipo", MODELOS.get(m.modelo, MODELOS.madeira)[1]); s.set_shader_parameter("tem_imagem", img != null); s.set_shader_parameter("imagem", img)
	if img: s.set_shader_parameter("asp", float(img.get_width()) / maxf(1, img.get_height())); s.set_shader_parameter("modo", ["preenche", "inteira", "estica", "repete"].find(m.imagem_modo)); s.set_shader_parameter("aumento", m.imagem_zoom); s.set_shader_parameter("desvio", Vector2(m.imagem_x, m.imagem_y)); s.set_shader_parameter("vira", deg_to_rad(float(m.imagem_gira)))
	s.set_shader_parameter("cor1", Color(m.cor1)); s.set_shader_parameter("cor2", Color(m.cor2)); s.set_shader_parameter("medida", Vector2(x.w, x.d))
	var c: Dictionary = m.malha; var ma := doc.malha(); malha_no.visible = c.visivel and so_mesa; malha_no.position.y = maxf(0.03, minf(x.W, x.D) * 0.0004) + c.altura
	for g in [malha_no.material_override] + mundo.materiais():
		g.set_shader_parameter("hexagonal", c.forma == "hexagonal"); g.set_shader_parameter("lado", c.lado); g.set_shader_parameter("origem", Vector2(ma.ox + c.dx, ma.oz + c.dz)); g.set_shader_parameter("giro", deg_to_rad(c.giro)); g.set_shader_parameter("cor_malha", Color(c.cor)); g.set_shader_parameter("opacidade", c.opacidade); g.set_shader_parameter("espessura", c.espessura); g.set_shader_parameter("com_malha", c.visivel)
	_clarear()
	# ar e névoa
	var area := Vector3(70, 26, 70) if mundo.ligado else Vector3(x.W * 1.25, maxf(x.W, x.D) * 0.55, x.D * 1.25); ar.aplicar(efeitos_de(m) if so_mesa else efeitos_de(m).merged({"bruma": 0.0}, true), area, 1.0 if mundo.ligado else maxf(0.12, maxf(x.W, x.D) / 36.0)); if so_mesa: ar.position = Vector3.ZERO
	nevoa.aplicar(m.nevoa, Nevoa.area_do_mundo(m.nevoa) if mundo.ligado else Rect2(-x.w / 2, -x.d / 2, x.w, x.d), mundo.ligado)

# ---------------------------------------------------------------- A luz: cenário ou hora do dia, e por cima o que o Mestre mudou
var noite := 0.0; var _hora := -1.0
func hora() -> float: var h: float = luzes_de(doc.mesa).hora; return _hora if _hora >= 0.0 else h if h >= 0.0 else 10.5 if mundo.ligado else -1.0
func _clarear() -> void:
	var m := doc.mesa; var a: Array = AMBIENTES.get(m.ambiente, AMBIENTES.taverna).duplicate(); var e := ambiente.environment; var lz := luzes_de(m); var j: Array = JEITOS.get(lz.jeito, JEITOS[""]); var h := hora(); var t := {}; var ceu := cenario.ceu; var mu = mundo.ligado; var tc: Array = mundo.tipo.ceu if mu else [a[5], a[6], 1]; var tinta := Color.WHITE; var vira: float = lz.giro; noite = 0.0; var eco = Mundo.ECO
	if _mergulho: Agua.sob(e, false, Color())
	if mu and tc[2] in [2, 4]: a = ["", "dcd2ff" if tc[2] == 2 else "c8c0d8", 1.35 if tc[2] == 2 else 0.85, "8678cc" if tc[2] == 2 else "8a88a8", 0.6 if tc[2] == 2 else 1.35, tc[0], tc[1], -55]; noite = 1.0 if tc[2] == 4 else 0.0
	elif h >= 0.0:
		t = Tempo.de(h, tc); noite = t.noite; vira += t.vira; var dentro: bool = not mu and m.ambiente in ["taverna", "masmorra"]; tinta = t.tinta if not dentro else Color.WHITE.lerp(t.tinta, 0.35)
		if mu: a = ["", t.cor.to_html(false), t.forca, t.amb.to_html(false), t.amb_f, t.alto.to_html(false), t.baixo.to_html(false), -t.sobe]
		else: var f: float = clampf(t.forca / 1.35, 0.22, 1.0) if not dentro else 0.85; a[1] = Color(a[1]).lerp(t.cor, 0.75 if not dentro else 0.2).to_html(false); a[2] *= f; a[3] = Color(a[3]).lerp(t.amb, 0.7 if not dentro else 0.2).to_html(false); a[4] *= lerpf(1.0, 0.72, t.noite); a[7] = -t.sobe if not dentro else a[7]
	if lz.ceu_alto != "": a[5] = lz.ceu_alto
	if lz.ceu_baixo != "": a[6] = lz.ceu_baixo
	var fe: float = lz.fechado if mu and tc[2] == 1 else 0.0
	if fe > 0.0: var cf := Tempo.fechar(Color(a[5]), Color(a[6]), fe); a[5] = cf[0].to_html(false); a[6] = cf[1].to_html(false); var sb := Tempo.sobra(fe); a[2] *= sb.x; a[4] *= sb.y
	luz.light_color = Color(lz.sol_cor if lz.sol_cor != "" else j[1] if j[1] != "" else a[1]); luz.light_energy = a[2] * m.luz * lz.sol * j[2] * (lz.lua if t.get("lua", false) else 1.0); luz.rotation_degrees = Vector3(a[7] if lz.alto == 0.0 else -lz.alto, vira, 0); luz.visible = luz.light_energy > 0.01
	e.ambient_light_color = Color(lz.amb_cor if lz.amb_cor != "" else j[3] if j[3] != "" else a[3]); e.ambient_light_energy = a[4] * lerpf(0.35, 1.0, clampf(m.luz, 0, 1)) * lz.amb * j[4]
	if eco: var ab := pow(maxf(e.ambient_light_energy, 0.0), 0.45); luz.light_energy = pow(e.ambient_light_energy + luz.light_energy, 0.45) - ab; e.ambient_light_energy = ab      # lá a luz soma em sRGB: mesma claridade, contas diferentes
	var fc: float = lerpf(0.3, 1.0, clampf(m.luz, 0.0, 1.0)) * (1.0 + maxf(0.0, m.luz - 1.0) * 0.35) * j[6] * lz.cena; var cc := Color(j[5]) * tinta * fc
	var cs := (Color(j[5]) * fc) if mu else cc; for q in [["alto", Color(a[5])], ["baixo", Color(a[6])], ["mundo", tc[2] if mu else 0], ["noite", noite if mu and tc[2] != 4 or not mu else 0.0], ["leve", 1.0 if Cenario.leve() else 0.0], ["ruido", Recursos.ruido], ["infinito", 1.0 if mu and mundo.forma() == "ilhas" else 0.0], ["astro", luz.transform.basis.z.normalized()], ["astro_cor", luz.light_color], ["e_lua", 1.0 if t.get("lua", false) else 0.0], ["astro_tam", 0.0 if t.is_empty() or mu and tc[2] != 1 or not mu and m.ambiente in ["taverna", "masmorra"] else lz.lua_tam if t.lua else lz.sol_tam], ["fase", lz.fase], ["astro_forca", clampf(t.get("forca", 1.0) * (lz.lua if t.get("lua", false) else lz.sol), 0.0, 2.0)], ["est", Vector4(lz.estrelas, lz.estrela_brilho, lz.estrela_tam, lz.galaxia)], ["nuvens", lz.nuvens if mu else 0.0], ["fechado", fe], ["aurora", lz.aurora], ["recorte", {"dia": Vector2(0.28, 0.5), "entardecer": Vector2(0.16, 0.34)}.get(m.ambiente, Vector2(0.0, 0.05))]]: ceu.set_shader_parameter(q[0], q[1])
	cenario.position = Vector3(medidas(m).cx, 0, medidas(m).cz); cenario.aplicar(m.merged({"largura": medidas(m).W / 1.5, "comprimento": medidas(m).D / 1.5}, true), cs, mu)
	longe.aplicar(mundo.d if mu else {}, Color(a[5]))
	e.fog_enabled = mu and lz.neblina > 0.01
	if mu:
		var al = Mundo.alcance(); var nb: float = lz.neblina; e.fog_mode = Environment.FOG_MODE_DEPTH; e.fog_depth_begin = al * lerpf(0.45, 0.02, clampf(nb - 0.5, 0.0, 1.0)); e.fog_depth_end = al * 0.98 / maxf(1.0, nb * nb); _neb = [e.fog_depth_begin, e.fog_depth_end, al]; e.fog_depth_curve = 2.6 if eco else 1.5; e.fog_density = 1.0; var fg := Color(a[6]).srgb_to_linear() * cs; e.fog_light_color = Mundo.desfaz(Color(minf(fg.r, 0.97), minf(fg.g, 0.97), minf(fg.b, 0.97)).linear_to_srgb()); e.fog_light_energy = 1.0; e.fog_sky_affect = 0.0; e.fog_sun_scatter = 0.0; var br: float = efeitos_de(m).get("bruma", 0.0); e.fog_height = mundo.nivel() + 1.5 + br * 2.5; e.fog_height_density = br * br * 0.35; mundo.ceu(Color(a[6]).lerp(Color(a[5]), 0.45), noite)
	var fr: float = mundo.tipo.get("frio", 0.0) if mu else 0.0; RenderingServer.global_shader_parameter_set("clima", Vector4(fr, maxf(noite, 1.0 if mu and tc[2] == 4 else 0.0), 1.0 if Dados.cfg.vento and not Dados.cfg.parado else 0.0, clampf(float(efeitos_de(m).get("chuva", 0.0)) * 1.4, 0.0, 1.0) if mu else 0.0)); grafico()
	clima.aplicar(lz, 1.0 if mu and tc[2] == 2 else noite, tc[2] in [1, 2] if mu else h >= 0.0 and not m.ambiente in ["taverna", "masmorra"], ceu)
	if _mergulho: Agua.sob(e, true, Color("0d4a63"))
# As chaves de qualidade que não pedem refazer nada.
func grafico() -> void:
	var c := Dados.cfg; var e := ambiente.environment; var eco = Mundo.ECO; RenderingServer.global_shader_parameter_set("grafico", Vector4(float(c.normal), float(c.aspereza), float(c.ruido), float(mini(int(c.nivel), 2))))
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY if c.hdri else Environment.REFLECTION_SOURCE_DISABLED; e.ambient_light_sky_contribution = 0.0
	if c.hdri and mundo.ligado and not eco and mundo.tipo.ceu[2] == 1: e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_sky_contribution = 0.35
	var sg: bool = get_parent().seguro; e.ssao_enabled = c.oclusao and not eco and not sg; e.ssao_radius = 0.9 if mundo.ligado else 0.6; e.ssao_intensity = 1.6; e.ssil_enabled = c.gi and not eco and not sg; e.ssr_enabled = c.ssr and not eco and not sg; e.ssr_max_steps = 48; e.sdfgi_enabled = false
	e.glow_enabled = c.brilho and not eco; e.glow_intensity = 0.25 + c.brilho_forca; e.glow_bloom = 0.02 + c.brilho_forca * 0.08; e.glow_hdr_threshold = 0.9; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT if false else Environment.GLOW_BLEND_MODE_SCREEN      # no econômico os dois cortam as cores claras
	e.volumetric_fog_enabled = c.volume and not eco; e.volumetric_fog_density = 0.0022 * clampf(float(luzes_de(doc.mesa).neblina) + 0.3, 0.3, 3.0) if mundo.ligado else 0.0; e.volumetric_fog_albedo = Color(0.95, 0.95, 1.0); e.volumetric_fog_length = 90.0; e.volumetric_fog_anisotropy = 0.55; e.volumetric_fog_ambient_inject = 0.25; e.volumetric_fog_sky_affect = 0.0; e.volumetric_fog_gi_inject = 0.0
	var f: Array = FILMES.get(c.filme, FILMES[""]); e.adjustment_enabled = c.filme != "" or c.satura != 1.0 or c.contraste != 1.0 or c.claro != 1.0; e.adjustment_saturation = c.satura * f[1]; e.adjustment_contrast = c.contraste * f[2]; e.adjustment_brightness = c.claro * f[3]; e.adjustment_color_correction = _rampa(f) if f[4] != "" else null
# Cor de filme: nome, saturação, contraste, claridade, cor da sombra, cor da luz
const FILMES := {"": ["Natural", 1.0, 1.0, 1.0, "", ""], "quente": ["Quente", 1.05, 1.03, 1.0, "140a06", "fff4dc"], "frio": ["Frio", 0.95, 1.04, 1.0, "060a16", "e8f2ff"], "sonho": ["Sonho", 1.12, 0.94, 1.03, "181026", "fff0fa"], "sombrio": ["Sombrio", 0.72, 1.12, 0.92, "04080a", "eef0e4"], "antigo": ["Pergaminho", 0.45, 1.02, 1.0, "1a1008", "fff0d0"], "vivo": ["Vibrante", 1.28, 1.06, 1.0, "000000", "ffffff"], "inferno": ["Brasa", 0.95, 1.10, 0.97, "1a0404", "ffe4c4"]}
static var _rp := {}
static func _rampa(f: Array) -> Texture2D:
	if not _rp.has(f[0]): var g := Gradient.new(); g.colors = PackedColorArray([Color(f[4]), Color(f[5])]); var t := GradientTexture1D.new(); t.gradient = g; t.width = 256; _rp[f[0]] = t
	return _rp[f[0]]

static var _shz: Shader
func _zonas() -> void:
	for n in zonas.get_children(): zonas.remove_child(n); n.queue_free()
	var am := AreaMestre.onde(doc.mesa); var meu: bool = mesinhas.eu == "mestre"
	if doc.mesa.lugares.on and am.size.y > 0.0: var a := AreaMestre.new(); zonas.add_child(a); a.montar(am, AreaMestre.de(doc.mesa), Color(doc.mesa.lugares.get("cor_mestre", "f0c060")), not meu)
	if meu and doc.mesa.lugares.on: var md := medidas(doc.mesa); var pg := AreaMestre.pegadores(doc.mesa); for k in pg: var g := AreaMestre.pegador(MesaFeita.largura(md.W, md.D, float(doc.mesa.borda_larg)), maxf(1.6, md.W * 0.07)); g.position = pg[k]; zonas.add_child(g)
	if _shz == null: _shz = Shader.new(); _shz.code = "shader_type spatial;\nrender_mode cull_back,depth_draw_never;\nuniform vec3 cor:source_color;uniform vec2 tam;uniform float canto;uniform float filete;\nvoid fragment(){vec2 v=(UV-0.5)*tam;vec2 q=abs(v)-tam*0.5+canto;float d=length(max(q,0.0))+min(max(q.x,q.y),0.0)-canto;float w=max(fwidth(d),0.0005);float fora=1.0-smoothstep(-w,w,d);float linha=smoothstep(-filete-w,-filete+w,d);float brilho=exp((d+filete)/(filete*5.0))*(1.0-linha);ALBEDO=cor*(0.55+0.45*linha);EMISSION=cor*(linha*0.25+brilho*0.06);ROUGHNESS=0.5;METALLIC=linha*0.25;ALPHA=fora*max(linha*0.95,brilho*0.28+0.02);}"
	for l in lugares(doc.mesa):
		var r: Rect2 = l[1]; var f := minf(r.size.x, r.size.y) * 0.05; var t := r.size - Vector2.ONE * f * 2; var n := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = t; n.mesh = pl; var mt := ShaderMaterial.new(); mt.shader = _shz; mt.set_shader_parameter("cor", Color(l[0].cor)); mt.set_shader_parameter("tam", t); mt.set_shader_parameter("canto", minf(t.x, t.y) * 0.07); mt.set_shader_parameter("filete", clampf(minf(t.x, t.y) * 0.014, 0.03, 0.14)); mt.render_priority = -2; n.material_override = mt; n.position = Vector3(r.get_center().x, 0.014, r.get_center().y); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; zonas.add_child(n)
		var lb := Label3D.new(); lb.text = l[0].nome; lb.font = load("res://fontes/Outfit-Bold.ttf"); lb.font_size = 96; lb.outline_size = 0; lb.modulate = Color(l[0].cor).lightened(0.35); lb.rotation.x = -PI / 2; lb.render_priority = 3; var larg := lb.font.get_string_size(lb.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x; lb.pixel_size = minf(minf(t.y * 0.17, 1.6) / 96.0, t.x * 0.86 / maxf(larg, 1)); lb.position = Vector3(r.get_center().x, 0.03, r.end.y - f - t.y * 0.14 if l[0].id != "mestre" else r.end.y - f - t.y * 0.16); zonas.add_child(lb)
# A cor do dono aparece num aro em volta da base.
func _donos() -> void:
	var cs := {}; for l in doc.mesa.lugares.lista: cs[l.id] = Color(l.cor)
	for id in nos: if doc.pecas.has(id): nos[id].dono(cs.get(doc.pecas[id].lugar))

# ---------------------------------------------------------------- Névoa: quem revela e o que tapa a vista
var _olhos := {}; var _rastro := []; var _tol := 0.0; var muros_v := []
# Quem revela, no lugar em que a peça está agora, mesmo no meio do caminho.
func olho_de(id: String, q: Dictionary, vivo := false) -> Array:
	var r: float = q.revela if q.revela != 0.0 else float(PecaCena.info(q.item).get("revela", 0)) if q.item != "" else 0.0; if r <= 0.0: return []
	var po := Vector3(q.x, 0, q.z); var gi: float = q.giro; if vivo and nos.has(id): po = Vector3(snappedf(nos[id].visto().x, 0.05), 0, snappedf(nos[id].visto().z, 0.05)); gi = rad_to_deg(nos[id].rotation.y)
	return [po, (r + q.tamanho * 0.5) * float(doc.mesa.malha.lado), gi, float(q.abre), bool(q.olho_so), bool(q.olho_passa)]
# Com a peça andando a névoa abre pelo caminho, como uma lanterna.
func _varrer(dt: float) -> void:
	_tol -= dt; if _tol > 0.0 or doc == null or not nevoa.ligada: return
	_tol = 0.12 if Cenario.leve() else 0.045; var mudou := false
	for id in doc.pecas:
		var q: Dictionary = doc.pecas[id]; if q.revela == 0.0 and q.item == "" or not nos.has(id) or q.oculta: continue
		var v: Vector3 = nos[id].visto(); if _olhos.has(id) and _olhos[id].distance_squared_to(v) < 0.01: continue
		if olho_de(id, q).is_empty(): continue
		if _olhos.has(id) and nevoa.ligada:      # andou muito de uma vez: olha também dos pontos do caminho
			var o := olho_de(id, q, true); var de: Vector3 = _olhos[id]; var n := mini(8, int(Vector2(v.x - de.x, v.z - de.z).length() / maxf(0.5, o[1] * 0.5))); for k in n: var z := o.duplicate(); z[0] = Vector3(de.x, 0, de.z).lerp(Vector3(v.x, 0, v.z), float(k + 1) / (n + 1)); _rastro.append(z)
		mudou = mudou or _olhos.has(id); _olhos[id] = v
	if mudou: enxergar(true)
func enxergar(vivo := false) -> bool:
	var altas := {}; for id in nos: if doc.pecas.has(id): var mz := mesinhas.de_peca(doc.pecas[id]); nos[id].longe = mz != "" and not mesinhas.a_vista(mz) or mesinhas.eu != "mestre" and not mundo.ligado and AreaMestre.cobre(doc.mesa, doc.pecas[id].x, doc.pecas[id].z); if mz != "": altas[id] = 1
	if not doc.mesa.nevoa.on: for id in nos: nos[id].nevoa(false); nos[id].treva(false)
	if not doc.mesa.nevoa.on: return false
	var quem := []; var muros := []; var claras := []
	for id in doc.pecas:
		var q: Dictionary = doc.pecas[id]; if q.oculta or altas.has(id): continue
		var ld: float = doc.mesa.malha.lado; var po := Vector3(q.x, 0, q.z); var ol := olho_de(id, q, vivo); if not ol.is_empty(): quem.append(ol)
		if nevoa.tem_treva:
			if q.escuro > 0.0 and q.tipo != "mapa" and (q.lugar == mesinhas.eu or mesinhas.eu == "mestre"): claras.append([po, (q.escuro + q.tamanho * 0.5) * ld, float(q.giro), float(q.abre), 0.72])
			if doc.mesa.nevoa.luzes and q.tipo != "mapa": var lp := PecaCena.luz_de(q); if lp.on: claras.append([po, maxf(1.0, lp.alcance * (1.35 if not lp.get("foco", false) else 0.8)), 0.0, 0.0, clampf(0.55 + lp.forca * 0.45, 0.0, 1.0)])
			if q.lugar != "" and q.lugar == mesinhas.eu: claras.append([po, q.tamanho * ld * 0.9, 0.0, 0.0, 0.6])      # a própria peça nunca some da vista de quem joga com ela
		if q.barra and nos.has(id): muros.append_array(_cantos(q, nos[id]))
	quem.append_array(_rastro); _rastro = []; muros_v = muros; var novo := nevoa.ver(quem, muros, doc.mesa.nevoa.memoria)
	nevoa.clarear(claras, muros)
	for id in nos: if doc.pecas.has(id): var q: Dictionary = doc.pecas[id]; nos[id].treva(nevoa.tem_treva and not (mesinhas.eu != "mestre" and q.lugar == mesinhas.eu) and not q.isenta and not altas.has(id) and q.tipo != "mapa" and nos[id].lado < 6.0 and not PecaCena.luz_de(q).on and nevoa.no_escuro(Vector3(q.x, 0, q.z)))
	for id in nos: if doc.pecas.has(id): var q: Dictionary = doc.pecas[id]; nos[id].nevoa(not (mesinhas.eu != "mestre" and q.lugar == mesinhas.eu) and not q.isenta and not altas.has(id) and q.revela == 0.0 and _coberta(q, nos[id]))
	return novo
# A peça pequena some quando o meio dela está coberto; a grande e o tabuleiro, só quando nada deles foi revelado.
func _coberta(q: Dictionary, n: PecaCena) -> bool:
	var v := Vector3(q.x, 0, q.z); if q.tipo != "mapa" and n.lado < 3.2: return not nevoa.revelado(v)
	if q.tipo == "mapa" and doc.mesa.nevoa.get("vulto", false): return false
	return nevoa.todo_coberto(v, Malha.tabuleiro(q, Documento.aspecto(q)) * 0.5 if q.tipo == "mapa" else Vector2.ONE * n.lado * 0.5, q.giro)
func _cantos(q: Dictionary, n: PecaCena) -> Array:
	var cx := AABB(); var tem := false
	for c in n.forma.get_children(): if c is CollisionShape3D and c.shape: var b: AABB = c.transform * c.shape.get_debug_mesh().get_aabb(); cx = b if not tem else cx.merge(b); tem = true
	if not tem: return []
	var p := []; for v in [Vector3(cx.position.x, 0, cx.position.z), Vector3(cx.end.x, 0, cx.position.z), Vector3(cx.end.x, 0, cx.end.z), Vector3(cx.position.x, 0, cx.end.z)]: var w: Vector3 = v.rotated(Vector3.UP, deg_to_rad(q.giro)) + Vector3(q.x, 0, q.z); p.append(Vector2(w.x, w.z))
	return [[p[0], p[1]], [p[1], p[2]], [p[2], p[3]], [p[3], p[0]]]

# ---------------------------------------------------------------- Velas, tochas e focos
var _acesas := []; var _tr := 0.0; var treme := false
func acender() -> void:
	_acesas = []; treme = false
	for id in nos: var l: Light3D = nos[id].luz; if l != null and is_instance_valid(l): _acesas.append(nos[id]); treme = treme or l.get_meta("treme", false)
	var v := get_viewport().get_camera_3d().global_position if get_viewport() and get_viewport().get_camera_3d() else Vector3.ZERO; var s := int(Dados.cfg.sombras); var n: int = 0 if Cenario.leve() else [0, 0, 2, 4, 10][s]; _acesas.sort_custom(func(a, b): return a.global_position.distance_squared_to(v) < b.global_position.distance_squared_to(v))
	var mx := int(Dados.cfg.get("luzes", 24))      # as mais perto de quem olha; as outras continuam na mesa, só não iluminam neste PC
	for k in _acesas.size(): _acesas[k].luz.visible = k < mx; _acesas[k].luz.shadow_enabled = k < n and _acesas[k].luz.get_meta("sombra", true)
# Cai um raio, estoura uma bola de fogo, treme o chão.
func raio(v: Vector3, k := "raio", tam := 1.0) -> void: Efeito.golpe(self, v, k, tam, get_parent().cam)
# Reflexo plano: a cena vista por uma câmera espelhada debaixo da água, em metade do tamanho.
var _esp: SubViewport; var _espc: Camera3D
func _espelhar(c: Camera3D) -> void:
	var quer: bool = Dados.cfg.reflexo and mundo.ligado and mundo.tipo.agua in [1, 3] and c.projection == Camera3D.PROJECTION_PERSPECTIVE; mundo.agua.material_override.set_shader_parameter("espelha", 1.0 if quer else 0.0)
	if not quer:
		if _esp: _esp.queue_free(); _esp = null
		return
	if _esp == null: _esp = SubViewport.new(); _esp.world_3d = get_world_3d(); _esp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; _esp.positional_shadow_atlas_size = 0; _esp.mesh_lod_threshold = 4.0; add_child(_esp); _espc = Camera3D.new(); _espc.cull_mask = 0xFFFFF & ~(1 << 9) & ~Contorno.CAMADA; _esp.add_child(_espc)
	var t := Vector2i(get_viewport().get_visible_rect().size * (0.5 if int(Dados.cfg.nivel) < 3 else 0.75)); if _esp.size != t: _esp.size = t
	var n: float = mundo.nivel(); var g := c.global_transform; var e := g.basis.get_euler(); _espc.current = true; _espc.global_transform = Transform3D(Basis.from_euler(Vector3(-e.x, e.y, 0)), Vector3(g.origin.x, 2.0 * n - g.origin.y, g.origin.z)); _espc.fov = c.fov; _espc.near = c.near; _espc.far = c.far * 0.6; mundo.agua.material_override.set_shader_parameter("espelho", _esp.get_texture())
# Borrão de movimento: só quando a câmera anda depressa.
var _bor: MeshInstance3D; var _pv := Projection(); var _bt := 0.0
func _borrar(c: Camera3D) -> void:
	var f: float = Dados.cfg.borrao; if f <= 0.01 or Mundo.ECO: if _bor: _bor.queue_free(); _bor = null
	if f <= 0.01 or Mundo.ECO: return
	if _bor == null: _bor = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(2, 2); _bor.mesh = q; _bor.extra_cull_margin = 16384; var m := ShaderMaterial.new(); m.shader = load("res://cena/borrao.gdshader"); m.render_priority = 30; _bor.material_override = m; add_child(_bor); _pv = Projection()
	var pv := c.get_camera_projection() * Projection(c.get_camera_transform().affine_inverse()); _bor.material_override.set_shader_parameter("antes", _pv if _pv != Projection() else pv); _bor.material_override.set_shader_parameter("forca", f); _bor.visible = _pv != pv; _pv = pv
var _anda := 0.0; var _vai := 0.0
# A neblina se conta a partir de onde a câmera olha: afastar não esconde a mesa.
var _neb := []
func _afasta(c: Camera3D) -> void:
	var o: Vector3 = mundo._onde; var q := maxf(0.0, c.global_position.distance_to(Vector3(o.x, solo(o.x, o.z), o.z)) - _neb[2] * 0.1); var e := ambiente.environment
	if absf(e.fog_depth_end - _neb[1] - q) > 1.0: e.fog_depth_begin = _neb[0] + q; e.fog_depth_end = _neb[1] + q
# O mar: a onda que se vê é a mesma que balança as peças, e a câmera pode entrar nela.
func _boia(p: Dictionary) -> bool: return mundo.ligado and mundo.tipo.agua == 1 and p.tipo != "mapa" and absf(p.y) < 0.6 and mundo.altura(p.x, p.z) < mundo.nivel() - 0.3
# Quem está no convés sobe, desce e inclina com o navio.
func _barco_de(p: Dictionary) -> String:
	if not mundo.ligado or mundo.tipo.agua != 1 or p.item.begins_with("pronto:b_"): return ""
	for k in doc.pecas:
		var q: Dictionary = doc.pecas[k]; if not q.item.begins_with("pronto:b_") or not _boia(q): continue
		var cx: Array = PecaCena.info(q.item).get("caixa", [0, 0, 0, 1, 1, 1]); var v := Vector2(p.x - q.x, p.z - q.z).rotated(deg_to_rad(q.giro)); if absf(v.x) < cx[3] * 0.5 * q.escala and absf(v.y) < cx[5] * 0.5 * q.escala: return k
	return ""
func _mar(c: Camera3D, dt: float) -> void:
	if c and mundo.ligado and mundo.tipo.agua == 1:
		var dentro := Agua.passo(mundo.agua.material_override, mundo.agua, float(luzes_de(doc.mesa).mar), c.global_position, dt)
		if dentro != _mergulho:
			_mergulho = dentro; Agua.sob(ambiente.environment, dentro, Color("0d4a63"))
			if dentro: _bolhas = Agua.bolhas(); add_child(_bolhas)
			elif _bolhas: _bolhas.queue_free(); _bolhas = null
		if _bolhas: _bolhas.global_position = c.global_position
		if Agua.amplitude(Agua.agora) > 0.0 and not Dados.cfg.parado: 
			for id in nos: var n = nos[id]; if n.boia and n.visible and not nos.has(n.barco): n.boiar(Agua.balanco(n.position.x, n.position.z, n.lado * 0.4, n.d.giro, Agua.tempo(), Agua.agora))
			for id in nos: var n = nos[id]; if n.visible and nos.has(n.barco): n.ir_com(nos[n.barco])
	elif _mergulho: _mergulho = false; Agua.sob(ambiente.environment, false, Color()); if _bolhas: _bolhas.queue_free(); _bolhas = null
func _process(dt: float) -> void:
	pisado.passo(dt, self); _varrer(dt)
	var c := get_viewport().get_camera_3d(); if c: _espelhar(c); _borrar(c)
	if c and not _neb.is_empty() and mundo.ligado and not _mergulho: _afasta(c)
	_mar(c, dt)
	# as nuvens andam e, se o Mestre quiser, o dia também passa
	_anda -= dt
	if _anda <= 0.0 and doc != null:
		_anda = 0.12 if int(Dados.cfg.nivel) > 0 else 1.0; var lz := luzes_de(doc.mesa)
		if lz.corre > 0.0 and hora() >= 0.0 and not Dados.cfg.parado: _hora = fposmod(hora() + lz.corre * _anda / 60.0, 24.0); _clarear()
		elif lz.corre <= 0.0 and _hora >= 0.0: _hora = -1.0; _clarear()
		if int(Dados.cfg.nivel) > 0 and not Dados.cfg.parado and mundo.ligado and (lz.nuvens > 0.01 or lz.aurora > 0.01 or lz.fechado > 0.01 or noite > 0.5): _vai += 0.00006; cenario.ceu.set_shader_parameter("pisca", fmod(Time.get_ticks_msec() / 1000.0, 1000.0)); cenario.ceu.set_shader_parameter("vai", _vai)
	if not treme or Dados.cfg.parado: return
	_tr += dt
	for n in _acesas:
		if not is_instance_valid(n) or not is_instance_valid(n.luz): continue
		if n.luz.get_meta("treme", false): var f: float = _tr * 7.0 + n.position.x * 3.1 + n.position.z * 1.7; n.luz.light_energy = n.luz_forca * (0.93 + 0.05 * sin(f) + 0.035 * sin(f * 2.3 + 1.0) + 0.02 * sin(f * 5.1))

func escolher(ids: Array) -> void:
	escolhidas = ids.duplicate()
	for id in nos: nos[id].escolher(id in ids)
