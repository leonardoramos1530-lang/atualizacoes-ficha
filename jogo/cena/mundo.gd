class_name Mundo
extends Node3D
# Mundos sem fim: o chão nasce em pedaços em volta da câmera, feito fora da tela principal, e some quando fica longe. Mais longe, uma malha só desenha o horizonte.
# A mesma semente faz sempre o mesmo lugar. O que o Mestre tira, abre ou escava fica anotado em d (tirados, sem_teto, corte, cavas).

const LADO := 48.0
const PASSOS := 24
const MACRO := 192.0             # lugares e estradas são procurados por quadras deste tamanho
const TIPOS := Bioma.TIPOS
const PADRAO := Bioma.PADRAO
const MATO := ["capim", "capim_seco", "flor", "junco", "samambaia", "cogumelo"]
const LONGE := {"arvore1": "arvore1_l", "arvore2": "arvore2_l", "arvore3": "arvore3_l", "pinheiro": "pinheiro_l", "pinheiro2": "pinheiro2_l", "pinheiro_neve": "pinheiro_neve_l"}
static var ECO := RenderingServer.get_current_rendering_method() == "gl_compatibility"
var d := {}; var tipo := {}; var ligado := false; var carta: Carta; var cova: Plantas.Cova
var _n1 := FastNoiseLite.new(); var _n2 := FastNoiseLite.new(); var _n3 := FastNoiseLite.new(); var _n4 := FastNoiseLite.new(); var _ns := FastNoiseLite.new()
var _ped := {}                   # Vector2i -> Node3D pronto
var _obj := {}                   # Vector2i -> {peça: [Transform3D]}, para achar o que está debaixo do mouse
var _casas := {}                 # Vector2i -> [casa], idem
var _fila := []; var _faz := {}; var _prontos := []; var _trava := Mutex.new(); var _vez := 0; var _centro := Vector2i(99999, 0)
var chao: ShaderMaterial; var obra: ShaderMaterial; var longe: ShaderMaterial; var agua := MeshInstance3D.new(); var _hz := MeshInstance3D.new(); var _cl := MultiMeshInstance3D.new()
var _mascara := Image.create_empty(32, 32, false, Image.FORMAT_R8); var _mtx: ImageTexture
var _tira := {}; var _sem := {}  # tirados por pedaço; casas sem telhado
var _mac := {}; var _sit := {}; var _tm := Mutex.new(); var _tp := Mutex.new()
var _luzes := {}; var _lamp := []; var noite := 0.0
signal cresceu
signal chao_mudou(area: Rect2)      # um pedaço com casas chegou ou foi refeito: quem está em cima confere a altura

func _ready() -> void:
	chao = Recursos.mat("terreno"); obra = Recursos.mat("obra"); longe = Recursos.mat("longe"); _mtx = ImageTexture.create_from_image(_mascara)
	for m in [longe, Recursos.mat("casa_longe")]: m.set_shader_parameter("perto", _mtx)
	agua.mesh = PlaneMesh.new(); var m := ShaderMaterial.new(); m.shader = load("res://cena/agua.gdshader"); m.set_shader_parameter("ruido", Recursos.ruido); m.set_shader_parameter("piso_cor", Recursos.cor); agua.material_override = m; agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(agua)
	_hz.material_override = longe; _hz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_hz); _cl.material_override = Recursos.mat("casa_longe"); _cl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_cl); visible = false
# Quantas árvores e pedras este PC desenha. As que sobram ficam sempre nos mesmos lugares que as dos outros.
static func densidade() -> float: return clampf(float(Dados.cfg.get("densidade", 1.0)), 0.0, 1.0)
# Num PC que pediu menos, o Mestre pode tirar mata, nunca pôr mais do que o limite dele.
static func _cabe(v: float, meu: float) -> float: return meu * (minf(v, 1.0) if meu < 1.0 else v)
static func raio() -> int: return int(Dados.cfg.get("pedacos", 4))
static func alcance() -> float: return maxf(float(Dados.cfg.get("visao", 400.0)), raio() * LADO)
func materiais() -> Array: return [chao, obra, longe, agua.material_override, Recursos.mat("astral"), Recursos.mat("casa_longe"), mt_corte(), Recursos.mat("topo")]

func aplicar(m: Dictionary) -> void:
	var novo: Dictionary = PADRAO.merged(m, true)
	if novo == d: return
	var antes := d; d = novo
	if antes.get("tipo", "") == d.tipo and antes.size() == d.size() and ligado:      # só tirou uma árvore ou um telhado: refaz o pedaço, não o mundo
		var mudou := d.keys().filter(func(k): return antes.get(k) != d[k])
		if mudou.all(func(k): return k in ["tirados", "sem_teto", "corte", "cavas", "barro", "portas"]): _so_pedacos(antes); return
		if mudou == ["carta"] and not viva.is_empty() and d.carta == viva: return
	_limpar(); ligado = TIPOS.has(d.tipo); visible = ligado; set_process(ligado)
	if not ligado: return
	tipo = TIPOS[d.tipo]; var s := int(d.semente)
	for x in [[_n1, 0.012, 3, 0], [_n2, 0.0021, 3, 11], [_n3, 0.0042, 2, 23], [_n4, 0.05, 2, 37]]: x[0].noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; x[0].frequency = x[1]; x[0].fractal_octaves = x[2]; x[0].seed = s * 7 + x[3]
	_ns.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; _ns.frequency = 0.0034; _ns.fractal_type = FastNoiseLite.FRACTAL_RIDGED; _ns.fractal_octaves = 5; _ns.fractal_gain = 0.46; _ns.seed = s * 7 + 51; _ns.domain_warp_enabled = true; _ns.domain_warp_amplitude = 46.0; _ns.domain_warp_frequency = 0.006
	carta = null
	if tipo.get("carta", "") == "vale":
		carta = Carta.do_disco(Prontos.pasta() + "/vale"); if carta: carta.esc = d.distancia
	elif tipo.get("carta", "") == "minha": carta = Carta.abrir(d.get("carta", {})); if carta == null: carta = Carta.nova(256, 4.0)
	cova = Plantas.Cova.new([s, "cova"], d.sala, int(d.corredor), d.voltas, int(d.limite)) if tipo.get("forma", "") == "masmorra" else null
	var cm := [0, 1, 2, 3, 4, 5, 6, 7]; var tn := []; for k in 8: cm[k] = tipo.get("cam", {}).get(k, k); tn.append(_v3(Color(tipo.get("tons", {}).get(k, TONS[k]))))
	var nv := nivel(); var lv := Vector4(1.0 if tipo.agua == 2 else 0.0, nv if tipo.agua != null else -99.0, 1.0 if tipo.agua == 1 else 0.0, 0.0)
	for g in [chao, longe]: g.set_shader_parameter("camada", PackedInt32Array(cm)); g.set_shader_parameter("tons", PackedVector3Array(tn)); g.set_shader_parameter("tom_rocha", _v3(Color(tipo.get("rocha", "ffffff")))); g.set_shader_parameter("lava", lv)
	Recursos.mat("topo").set_shader_parameter("camada", float(cm[0]))
	var sf := forma() in ["astral", "ilhas"]; agua.visible = tipo.agua != null or sf; var am: ShaderMaterial = agua.material_override
	if forma() == "astral": agua.material_override = Recursos.mat("astral"); agua.material_override.set_shader_parameter("c1", Color("3a2e8a")); agua.material_override.set_shader_parameter("c2", Color("140c34"))
	else:
		if am == Recursos.mat("astral"): am = ShaderMaterial.new(); am.shader = load("res://cena/agua.gdshader"); am.set_shader_parameter("ruido", Recursos.ruido); am.set_shader_parameter("piso_cor", Recursos.cor); agua.material_override = am
		am.shader = Agua.desenho(4 if sf else int(tipo.agua) if tipo.agua != null else 1, tipo.bio == "mar")
		am.set_shader_parameter("tipo", 4 if sf else int(tipo.agua) if tipo.agua != null else 1); var ac: Array = tipo.get("agua_cor", ["06304c", "0f5a70"]); am.set_shader_parameter("funda", Color(ac[0])); am.set_shader_parameter("rasa", Color(ac[1]))
	var la := maxf(alcance() * 2.6, 1600.0) if not sf else 1400.0
	if not sf and tipo.agua == 1 and not Cenario.leve(): agua.mesh = Agua.malha(la); agua.extra_cull_margin = 8.0
	else: var pma := PlaneMesh.new(); pma.size = Vector2.ONE * la; agua.mesh = pma
	Agua.ganho = 1.0 if tipo.bio == "mar" else 0.2 if d.tipo == "pantano" else 0.35; Agua.agora = -1.0
	_anotar()
func ceu(c: Color, n: float) -> void:
	noite = n; agua.material_override.set_shader_parameter("ceu_cor", c)
const TONS := ["ffffff", "ffffff", "b0ba94", "ffffff", "ffffff", "ffffff", "b7b9a2", "ffffff"]
func nivel() -> float: return float(tipo.get("nivel", 0.0))
func forma() -> String: return tipo.get("forma", "") if not tipo.is_empty() else ""
static func _v3(c: Color) -> Vector3: c = c.srgb_to_linear(); return Vector3(c.r, c.g, c.b)
func _anotar() -> void:
	_tira = {}; _sem = {}
	for x in d.tirados: for a in range(floori((x[0] - x[2]) / LADO), floori((x[0] + x[2]) / LADO) + 1): for b in range(floori((x[1] - x[2]) / LADO), floori((x[1] + x[2]) / LADO) + 1): _tira.get_or_add(Vector2i(a, b), []).append(x)
	for x in d.sem_teto: _sem[x] = true
	_ler_barro()
	_ler_cavas()
func _so_pedacos(antes: Dictionary) -> void:
	_esperar(); var ks := {}; if d.portas != antes.get("portas", {}): _portas_suja = true; _porta_anima = true
	for x in d.tirados: if not x in antes.tirados: _toca(ks, x[0], x[1], x[2])
	for x in antes.tirados: if not x in d.tirados: _toca(ks, x[0], x[1], x[2])
	for x in d.sem_teto + antes.sem_teto:
		if (x in d.sem_teto) != (x in antes.sem_teto): var q: PackedStringArray = str(x).split(","); _toca(ks, float(q[0]), float(q[1]), float(q[2]) if q.size() > 2 else 1.0)
	for x in d.corte.keys() + antes.corte.keys():
		if d.corte.get(x, -1) != antes.corte.get(x, -1): var q: PackedStringArray = str(x).split(","); if q.size() > 1: _toca(ks, float(q[0]), float(q[1]), float(q[2]) if q.size() > 2 else 1.0)
	for x in d.cavas + antes.cavas:
		if (x in d.cavas) != (x in antes.cavas): var r := maxf(x[3], x[4]) + _funil(x); _toca(ks, x[0], x[1], r); _tel_suja(Rect2(x[0] - r, x[1] - r, r * 2, r * 2))
	for x in _barro_mudou(antes.get("barro", {}), d.barro): var r := Rect2(x.x * LADO, x.y * LADO, LADO, LADO); for a in range(-1, 2): for b in range(-1, 2): ks[x + Vector2i(a, b)] = true; _tel_suja(r)
	for x in d.portas.keys() + antes.get("portas", {}).keys():
		if d.portas.get(x, {}).keys() != antes.get("portas", {}).get(x, {}).keys(): var q: PackedStringArray = str(x).split(","); if q.size() > 1: _toca(ks, float(q[0]), float(q[1]), 1.0)
	if d.barro != antes.get("barro", {}): _ass_sujo = true; _mac = {}; _sit = {}; _hz_de = Vector2.INF
	_lam_de = Vector4(0, 0, -1, 0)      # a fatia do morro se refaz
	_anotar(); if d.cavas != antes.cavas or _ass_sujo: _sit_casas = {}
	refazer(ks.keys())
# Quanto, em volta de uma sala aberta, o morro desce para ela aparecer.
func _funil(x: Array) -> float:
	if int(x[5]) == 1: return 3.0
	var m := -1e9; for r in [0.0, 24.0, 60.0]: for a in 8: var px: float = x[0] + cos(a * PI / 4) * r; var pz: float = x[1] + sin(a * PI / 4) * r; m = maxf(m, _altura0(px, pz, quadra(px, pz)))
	return clampf((m - x[2] - PAREDE) / RAMPA, 0.0, 84.0) + 6.0
func _toca(ks: Dictionary, x: float, z: float, r: float) -> void: for a in range(floori((x - r) / LADO), floori((x + r) / LADO) + 1): for b in range(floori((z - r) / LADO), floori((z + r) / LADO) + 1): ks[Vector2i(a, b)] = true
func refazer(ks: Array) -> void:      # o pedaço velho fica à vista até o novo ficar pronto
	for k in ks: if (_ped.has(k) or _obj.has(k)) and not k in _fila: _fila.push_front(k)
# Mudou o mapa desenhado: refaz só o que foi tocado.
var viva := {}      # o mapa que esta sessão desenhou: já está no chão, não precisa refazer
func carta_mudou(a: Rect2) -> void:
	_esperar(); _mac = {}; _sit = {}; _sit_casas = {}; _tel_suja(a); var ks := {}; for i in range(maxi(floori((a.position.x - 4) / LADO), _centro.x - 12), mini(floori((a.end.x + 4) / LADO), _centro.x + 12) + 1): for j in range(maxi(floori((a.position.y - 4) / LADO), _centro.y - 12), mini(floori((a.end.y + 4) / LADO), _centro.y + 12) + 1): ks[Vector2i(i, j)] = true
	refazer(ks.keys().filter(func(k): return _ped.has(k))); _hz_de = Vector2.INF; _horizonte()
func _esperar() -> void:
	for t in _tel_t: WorkerThreadPool.wait_for_task_completion(t)
	_tel_t = []
	for k in _faz: WorkerThreadPool.wait_for_task_completion(_faz[k])
	if _hz_t >= 0: WorkerThreadPool.wait_for_task_completion(_hz_t); _hz_t = -1
	if _lam_t >= 0: WorkerThreadPool.wait_for_task_completion(_lam_t); _lam_t = -1; _lam_x = null; _lam_de = Vector4(0, 0, -1, 0)
	var volta := _faz.keys(); _faz = {}; _trava.lock(); var jp := _prontos.map(func(x): return x.k); _trava.unlock(); for k in volta: if not k in jp: _fila.push_front(k)
func _limpar() -> void:
	_esperar(); descortar(); barro = {}; _barro_d = {}; _prontos = []; _vez += 1; _fila = []; _centro = Vector2i(99999, 0); _mac = {}; _sit = {}; _obj = {}; _casas = {}; _cobre = {}; _sit_casas = {}; _ass = {}; _ass_l = []; assentadas = {}; _luzes = {}; _portoes = {}; _portas_suja = true; _hz_de = Vector2.INF; _hz.mesh = null; _hz_novo = {}; _cl.multimesh = null
	for k in _ped: _ped[k].queue_free()
	_tel_lixo = _tel.values(); _tel = {}; telha_nova.emit(); _tel_fila = []; _tel_pronta = []; _ped = {}; _mascara.fill(Color.BLACK); if _mtx: _mtx.update(_mascara)
func _exit_tree() -> void: _esperar()

# A mesma conta de tom.gdshaderinc: a neblina fica exatamente da cor do horizonte.
static func desfaz(c: Color) -> Color:
	if ECO: return c
	c = c.srgb_to_linear(); var y := Vector3(c.r, c.g, c.b); var u := [0.5372 * y.x + 0.3934 * y.y + 0.0694 * y.z, 0.1774 * y.x + 0.7752 * y.y + 0.0474 * y.z, 0.0955 * y.x + 0.1668 * y.y + 0.7377 * y.z]
	for k in 3: var q := clampf(u[k], 0.00001, 1.0); u[k] = 0.5623 * pow(q, 0.8484) / pow(1.001 - 0.9993 * q, 0.9857)
	return Color(maxf(0, 2.5066 * u[0] - 1.4154 * u[1] - 0.0912 * u[2]), maxf(0, -0.5648 * u[0] + 1.7554 * u[1] - 0.1906 * u[2]), maxf(0, -0.1615 * u[0] - 0.2897 * u[1] + 1.4512 * u[2])).linear_to_srgb()

# ---------------------------------------------------------------- Lugares e estradas
func _cid() -> float: return float(tipo.cid) if d.cidades < 0.0 else float(d.cidades)
func _malha_cid() -> float: return 1350.0 / sqrt(maxf(0.1, _cid()))
# Um lugar da grade das cidades: {t, x, z, r, h, nome, s} ou {} se ali não há nada.
func _lugar(i: int, j: int) -> Dictionary:
	var k := Vector2i(i, j); _tm.lock(); var q = _sit.get(k); _tm.unlock(); if q != null: return q
	var r := Plantas._rng([d.semente, i, j, "lugar"]); var l := _malha_cid(); var x := (i + r.randf_range(-0.26, 0.26)) * l; var z := (j + r.randf_range(-0.26, 0.26)) * l; var t := r.randf(); var s := {}
	if k == Vector2i.ZERO and tipo.has("origem"): x = 0.0; z = 0.0; t = 0.0 if tipo.origem == "cidade" else 0.75
	s = {"t": "cidade", "r": r.randf_range(80, 140)} if t < 0.34 else {"t": "vila", "r": r.randf_range(34, 56)} if t < 0.72 else {"t": "castelo", "r": 66.0} if t < 0.84 else {"t": "masmorra", "r": 42.0}
	s.x = roundf(x / 1.5) * 1.5; s.z = roundf(z / 1.5) * 1.5; s.s = [d.semente, i, j]; s.nome = Plantas.nome(r); _acerta(s); var h := _base(s.x, s.z)
	var ok: bool = tipo.has("origem") and k == Vector2i.ZERO or (_cid() > 0.05 and h > nivel() + 1.0 and h < 30.0 and absf(_base(s.x + s.r, s.z) - h) + absf(_base(s.x, s.z + s.r) - h) < s.r * 0.35); s.h = maxf(h, nivel() + 1.2) if tipo.agua != null else h; if not ok: s = {}
	_tm.lock(); _sit[k] = s; _tm.unlock(); return s
func _acerta(s: Dictionary) -> void: if s.t == "castelo": var q: float = s.get("tam", d.castelo if s.x == 0.0 and s.z == 0.0 else 1.0); s.tam = q; s.r = Vector2(33.0 * q + 6.0, 39.0 * q + 6.0).length() + 8.0
func planta(s: Dictionary) -> Dictionary:
	_tp.lock()
	if not s.has("pl"):
		var op := {"frio": tipo.get("frio", 0.0) > 0.5 or s.get("frio", false), "alinha": d.alinha}
		match s.t:
			"cidade", "vila": s.pl = Plantas.cidade(s.r, s.s, op)
			"burgo": s.pl = Plantas.medida(s.dados, s.s)
			"castelo": s.pl = Plantas.castelo(s.tam, s.s, op)
			"quadra": s.pl = Plantas.quarteirao(s.k, 48.0, s.s)
			"masmorra": var c := Plantas.Cova.new(s.s, 0.72, 2, 0.5, 4 if s.r < 50 else 8); s.pl = {"r": s.r, "casas": [], "muros": [], "ruas": [], "coisas": [], "piso": 6, "cova": c}
			_: s.pl = {"r": s.r, "casas": [], "muros": [], "ruas": [], "coisas": [], "piso": 6}
	var pl: Dictionary = s.pl; _tp.unlock(); return pl
# O que há perto: lugares e trechos de estrada ou rio desta quadra.
func quadra(x: float, z: float) -> Dictionary:
	var k := Vector2i(floori(x / MACRO), floori(z / MACRO)); _tm.lock(); var q = _mac.get(k); _tm.unlock(); if q != null: return q
	q = {"s": [], "l": []}; var c := Rect2(k.x * MACRO, k.y * MACRO, MACRO, MACRO)
	if forma() == "metropole":
		for a in range(floori(c.position.x / 48.0), ceili(c.end.x / 48.0)): for b in range(floori(c.position.y / 48.0), ceili(c.end.y / 48.0)): q.s.append({"t": "quadra", "k": Vector2i(a, b), "x": a * 48.0 + 24.0, "z": b * 48.0 + 24.0, "r": 23.0, "h": 0.0, "s": d.semente, "nome": ""})
	elif carta:
		for s in carta.lugares: if _perto(c, s.x * carta.esc, s.z * carta.esc, s.r * 1.5 + 40.0): q.s.append(_da_carta(s))
		for l in carta.linhas: _trechos(q.l, c, l.p, l.l, l.t, carta.esc)
	elif _cid() > 0.05 or tipo.has("origem"):
		var l := _malha_cid(); var i0 := roundi(c.get_center().x / l); var j0 := roundi(c.get_center().y / l)
		for i in range(i0 - 1, i0 + 2):
			for j in range(j0 - 1, j0 + 2):
				var s := _lugar(i, j); if s.is_empty(): continue
				if _perto(c, s.x, s.z, s.r * 1.5 + 40.0): q.s.append(s)
				if d.trilhas: for o in [Vector2i(1, 0), Vector2i(0, 1)]: var v := _lugar(i + o.x, j + o.y); if not v.is_empty(): _trechos(q.l, c, _estrada(s, v), 2.6, "estrada", 1.0)
	_tm.lock(); _mac[k] = q; _tm.unlock(); return q
static func _perto(c: Rect2, x: float, z: float, r: float) -> bool: return c.grow(r).has_point(Vector2(x, z))
func _da_carta(s: Dictionary) -> Dictionary:
	var k := "%s|%s|%s" % [s.t, s.x, s.z]; _tm.lock(); var q = _sit.get(k); _tm.unlock(); if q != null: return q
	q = s.duplicate(); q.x = roundf(s.x * carta.esc / 1.5) * 1.5; q.z = roundf(s.z * carta.esc / 1.5) * 1.5; q.s = s.get("s", k); _acerta(q); if s.has("dados") and s.dados.has("chao"): q.chao = {"n": int(s.dados.chao.n), "m": s.dados.chao.m, "o": s.dados.chao.o, "b": Marshalls.base64_to_raw(s.dados.chao.b)}
	q.h = s.h if s.has("h") else maxf(_base(q.x, q.z), nivel() + 1.2); _tm.lock(); if _sit.has(k): q = _sit[k]
	else: _sit[k] = q
	_tm.unlock(); return q
func _estrada(a: Dictionary, b: Dictionary) -> Array:      # sai de um lugar e chega no outro fazendo curvas
	var p := []; var v := Vector2(b.x - a.x, b.z - a.z); var n := v.normalized().orthogonal(); for i in 25: var u := i / 24.0; var w := Vector2(a.x, a.z) + v * u + n * _n3.get_noise_2d(a.x + u * 900.0, b.z) * v.length() * 0.32 * sin(u * PI); p.append(w.x); p.append(w.y)
	return p
func _trechos(saida: Array, c: Rect2, p: Array, larg: float, t: String, e: float) -> void:
	var g := c.grow(larg + 14.0)
	for k in range(0, p.size() - 3, 2):
		var a := Vector2(p[k], p[k + 1]) * e; var b := Vector2(p[k + 2], p[k + 3]) * e; if g.intersects(Rect2(a, Vector2.ZERO).expand(b).grow(0.1)): saida.append([a, b, larg, t])
func lugares_todos() -> Array:      # para a lista "Ir para"
	var s := []
	if carta: for x in carta.lugares: s.append(_da_carta(x))
	elif (_cid() > 0.05 or tipo.has("origem")) and forma() == "": var l := _malha_cid(); var c := Vector2i(roundi(_onde.x / l), roundi(_onde.z / l)); for i in range(-3, 4): for j in range(-3, 4): var x := _lugar(c.x + i, c.y + j); if not x.is_empty(): s.append(x)
	return s

# ---------------------------------------------------------------- A forma do lugar
func _serra(x: float, z: float) -> float:
	var s := smoothstep(0.06, 0.52, _n2.get_noise_2d(x * 0.62, z * 0.62)); if s <= 0.0: return 0.0
	var r := clampf(_ns.get_noise_2d(x, z) * 0.5 + 0.5, 0.0, 1.0); return s * (0.24 * s + r * r * 0.95)
# O terreno antes das cidades e das estradas.
func _base(x: float, z: float) -> float:
	if d.plano and carta == null: return 0.6 if tipo.agua == 1 and d.tipo != "oceano" else -3.0 if d.tipo == "oceano" else 0.0
	var n := _n1.get_noise_2d(x, z); var rl: float = tipo.relevo * d.relevo
	if carta:
		var c := carta.altura(x, z); if d.plano and c > 0.0: return 0.6
		if c < 0.35: return c
		var g := clampf((c - 0.35) / 4.0, 0.0, 1.0); var h := c + n * rl * g; if c > 14.0: var q := clampf(_ns.get_noise_2d(x, z) * 0.5 + 0.5, 0.0, 1.0); h += (q * q - 0.3) * minf(c * 0.62, 110.0) * d.serra * (0.5 if d.tipo == "vale" else 1.0)
		return h
	var r := sqrt(x * x + z * z); var perto := smoothstep(26.0, 80.0, r)
	match forma():
		"caverna": var c := _n2.get_noise_2d(x * 9.0, z * 9.0) + 0.45 * _n1.get_noise_2d(x * 1.6, z * 1.6); return n * rl * 0.5 + 15.0 * smoothstep(0.04, 0.20, c - 0.30 * (1.0 - smoothstep(12.0, 30.0, r)))
		"masmorra", "metropole", "astral": return 0.0
	var h := n * rl * lerpf(0.25, 1.0, perto)
	if d.tipo == "oceano": return -4.0
	if tipo.serra > 0.0 and d.serra > 0.0: h += _serra(x, z) * tipo.serra * d.serra * smoothstep(60.0, 230.0, r)
	match d.tipo:
		"mar": return lerpf(1.1, _n2.get_noise_2d(x + 400.0, z) * 18.0 - 1.9, smoothstep(14.0, 52.0, r)) + h * 0.6
		"faerun": return h + lerpf(2.5, clampf(_n2.get_noise_2d(x * 0.33 + 900.0, z * 0.33) * 46.0 + 9.0, -9.0, 7.0), smoothstep(60.0, 300.0, r))
		"pantano": return h * 0.8 + 0.25 - 1.5 * smoothstep(0.02, 0.35, _n3.get_noise_2d(x * 2.2, z * 2.2)) * smoothstep(12.0, 26.0, r)
		"vulcao", "avernus": var l := absf(_n3.get_noise_2d(x * 1.3 + 900.0, z * 1.3)); return h + 0.9 - (3.0 - nivel() * 1.3) * (1.0 - smoothstep(0.02, 0.07, l)) * smoothstep(22.0, 45.0, r)
	return h
func trilha(x: float, z: float) -> float:      # 1 no meio do caminho de terra, 0 fora
	if not d.trilhas or carta != null or forma() != "" or d.tipo in ["mar", "oceano"] or _cid() > 0.05: return 0.0
	return 1.0 - smoothstep(0.009, 0.022, absf(_n3.get_noise_2d(x, z)))
# Distância até a estrada (negativo = em cima dela) e até o rio.
static func _beira(q: Dictionary, x: float, z: float) -> Array:
	var e := 99.0; var r := 99.0; var v := Vector2(x, z)
	for s in q.l: var t: float = Geometry2D.get_closest_point_to_segment(v, s[0], s[1]).distance_to(v) - s[2]; if s[3] == "rio": r = minf(r, t)
	else: e = minf(e, t)
	return [e, r]
func altura(x: float, z: float) -> float:
	if d.is_empty(): return 0.0
	if forma() == "ilhas": var i := ilha_em(x, z); return -1000.0 if i.is_empty() else _topo(i, x, z)
	if cova: return 0.0 if cova.em(floori(x / 1.5), floori(z / 1.5)) > 0 else Obra.ALTO
	return _altura(x, z, quadra(x, z))
# O chão como se vê: com casas e peças encaixadas no terreno e as salas escavadas. furo = false: sem descer nas salas (serve à malha do chão).
func _altura(x: float, z: float, q: Dictionary, furo := true, folga := 3.0) -> float:
	var h := _altura0(x, z, q)
	for s in q.s: if s.t == "burgo" and absf(x - s.x) < s.r + 20.0 and absf(z - s.z) < s.r + 20.0: for c in _casas_do(s, q).perto(x, z): h = _rebaixa(h, c, x, z, folga)
	if not _ass.is_empty(): for c in _ass.get(Vector2i(floori(x / LADO), floori(z / LADO)), []): h = _rebaixa(h, c, x, z, folga)
	if not _cav.is_empty(): h = _cavado(h, x, z, furo)
	return h
# O relevo feito à mão em cima do que a semente fez.
var barro := {}; var _barro_d := {}; var _ass_sujo := false
func _ler_barro() -> void:
	var b: Dictionary = d.get("barro", {}); if b == _barro_d: return
	_esperar(); for k in _barro_mudou(_barro_d, b): barro.erase(k); var so := {}; var nome := "%d,%d" % [k.x, k.y]; if b.has(nome): so[nome] = b[nome]; barro.merge(Barro.ler(so), true)
	_barro_d = b.duplicate()
static func _barro_mudou(a: Dictionary, b: Dictionary) -> Array:
	var l := []; for k in b: if a.get(k) != b[k]: l.append(k)
	for k in a: if not b.has(k): l.append(k)
	return l.map(func(k): var q: PackedStringArray = str(k).split(","); return Vector2i(int(q[0]), int(q[1])) if q.size() == 2 else Vector2i(99999, 99999))
func _altura0(x: float, z: float, q: Dictionary) -> float: return _altura1(x, z, q) + (Barro.em(barro, x, z) if not barro.is_empty() else 0.0)
func _altura1(x: float, z: float, q: Dictionary) -> float:
	var h := _base(x, z); if q.s.is_empty() and q.l.is_empty(): var t := trilha(x, z); return h if t <= 0.0 else h - 0.14 * t
	if not q.l.is_empty():
		var b := _beira(q, x, z); if b[0] < 6.0: h = lerpf(h - 0.10, h, smoothstep(-0.5, 3.0, b[0])) if h > nivel() + 0.3 else lerpf(nivel() + 0.55, h, smoothstep(0.0, 4.0, b[0]))
		if b[1] < 9.0: h = lerpf(nivel() - 1.3, h, smoothstep(-3.0, 9.0, b[1]))
	for s in q.s:
		var dx: float = absf(x - s.x); var dz: float = absf(z - s.z); var lim: float = s.r * 1.35 + 14.0; if dx > lim or dz > lim: continue
		var r := sqrt(dx * dx + dz * dz); var k := smoothstep(s.r * 1.02, lim, r); h = lerpf(_chao(s.chao, x - s.x, z - s.z) if s.has("chao") else s.h, h, k)
		if s.t == "masmorra" and not _aberta(s): h += s.r * 0.26 * pow(maxf(0.0, 1.0 - pow(r / (s.r * 1.02), 2.4)), 0.7) * (1.0 + 0.35 * _n1.get_noise_2d(x * 2.0, z * 2.0))
	return h
# Tira o terreno que entraria numa casa: debaixo dela e numa folga em volta ele fica logo abaixo do piso; depois volta ao morro numa encosta curta.
static func _rebaixa(h: float, c: Dictionary, x: float, z: float, folga: float) -> float:
	var alvo: float = c.y - 0.05; if h <= alvo: return h
	var v := Vector2(x - c.x, z - c.z).rotated(deg_to_rad(c.g)); var k := Vector2(maxf(0.0, absf(v.x) - c.w * 0.5), maxf(0.0, absf(v.y) - c.l * 0.5)).length(); if k <= folga: return alvo
	return lerpf(alvo, h, smoothstep(folga, folga + clampf((h - alvo) * 1.3, 2.5, 10.0), k))
# As casas de um burgo, cada uma na altura do chão dela.
var _sit_casas := {}
func _casas_do(s: Dictionary, q: Dictionary) -> Plantas.Grade:
	var k := Vector2(s.x, s.z); _tm.lock(); var g = _sit_casas.get(k); _tm.unlock(); if g != null: return g
	var n := Plantas.Grade.new(); for c in planta(s).casas: var x: float = c.x + s.x; var z: float = c.z + s.z; n.poe({"x": x, "z": z, "g": c.g, "w": c.w, "l": c.l, "y": _piso_de(x, z, c.w, c.l, c.g, q)})
	_tm.lock(); _sit_casas[k] = n; _tm.unlock(); return n
# A altura boa para assentar uma planta num declive: metade corta, metade fica no alicerce.
func _piso_de(x: float, z: float, w: float, l: float, g: float, q: Dictionary) -> float:
	var s := 0.0; var mx := -1e9; var gr := -deg_to_rad(g)
	for a in [-0.5, 0.0, 0.5]: for b in [-0.5, 0.0, 0.5]: var v := Vector2(a * w, b * l).rotated(gr); var h := _altura0(x + v.x, z + v.y, q); s += h / 9.0; mx = maxf(mx, h)
	var y := mx if mx - s < 0.25 else s; return maxf(y, nivel() + 0.3) if tipo.agua != null else y
# Até onde o alicerce desce e quanto o chão cai na frente da porta.
func _sob(c: Dictionary, q: Dictionary) -> Vector2:
	var m := 1e9; var gr := -deg_to_rad(c.g); var w: float = c.w; var l: float = c.l; var n := maxi(3, ceili(maxf(w, l) / 2.0)); var fo: float = 0.6 + 2.0 * float(c.get("cantos", 0.0))
	for i in n + 1: for s in [-0.5, 0.0, 0.5]: var u := float(i) / n - 0.5; for p in [Vector2(u * (w + fo), s * (l + fo)), Vector2(s * (w + fo), u * (l + fo))]: var v := (p as Vector2).rotated(gr); m = minf(m, _altura(c.x + v.x, c.z + v.y, q))
	var f := Vector2(0.0, l * 0.5 + 1.2).rotated(gr); var fr := _altura(c.x + f.x, c.z + f.y, q); return Vector2(clampf((c.y - m) * 1.15 + 0.6, 0.6, 40.0), clampf(c.y - fr, 0.0, 6.0))

# ---------------------------------------------------------------- Peças que assentam no mundo (pisos, casas, alicerces): o chão abre espaço e o mato some
var _ass := {}; var _ass_l := []; var assentadas := {}      # id da peça -> {y: altura do chão dela, fundo, desce, w, l, porta}
# pecas: doc.pecas. Chamar quando uma peça muda de lugar (não a cada passo do arrasto). Devolve true se algo mudou.
func assentar(pecas: Dictionary) -> bool:
	if not ligado or forma() in ["masmorra", "astral"]: assentadas = {}; return false
	var l := []; var ids := {}
	for id in pecas:
		var p: Dictionary = pecas[id]; if p.tipo != "modelo" or p.y > 0.6 or int(p.virar) != 0 or not Prontos.e(p.item): continue
		var i := Prontos.info(p.item); if not i.get("assenta", false): continue
		var c: Array = i.caixa; var al: float = p.tamanho * 1.5; var k: float = minf(al * 0.9 / maxf(c[3], c[5]), al * 1.25 / c[4]) * p.escala * p.figura * i.escala; var b := {"x": snappedf(p.x, 0.01), "z": snappedf(p.z, 0.01), "g": snappedf(p.giro, 0.1), "w": snappedf(c[3] * k, 0.01), "l": snappedf(c[5] * k, 0.01), "id": id}
		if p.item == "pronto:p_castelo": b.cantos = 2.9 * k
		if i.has("porta"): b.porta = i.porta.map(func(v): return v * k)
		l.append(b); ids[id] = b
	if str(l) == str(_ass_l) and not _ass_sujo: return false
	_ass_sujo = false
	_esperar(); var velhas := {}; for b in _ass_l: velhas[b.id] = str(b)
	var ks := {}; for b in _ass_l: if not ids.has(b.id) or str(ids[b.id]) != velhas[b.id]: _toca(ks, b.x, b.z, _raio_ass(b))
	var antes := assentadas; assentadas = {}; _ass_l = l.duplicate(true); _ass = {}
	for b in l:      # as que se tocam ficam na mesma altura: a primeira manda
		var y := INF; for o in assentadas.values(): if absf(o.x - b.x) < (o.w + o.l + b.w + b.l) * 0.5 and Plantas.bate(o, b, 0.35): y = o.y; break
		if y == INF: y = _piso_de(b.x, b.z, b.w, b.l, b.g, quadra(b.x, b.z)) if forma() != "ilhas" else pisa(b.x, b.z); var cv := _cava_em(b.x, b.z); if not cv.is_empty() and int(cv[5]) == 0: y = cv[2]
		var a: Dictionary = b.duplicate(); a.y = y; assentadas[b.id] = a
	for a in assentadas.values():
		if not antes.has(a.id) or absf(antes[a.id].y - a.y) > 0.001 or str(_sem_y(antes[a.id])) != str(_sem_y(a)): _toca(ks, a.x, a.z, _raio_ass(a))
		var r := _raio_ass(a); for i in range(floori((a.x - r) / LADO), floori((a.x + r) / LADO) + 1): for j in range(floori((a.z - r) / LADO), floori((a.z + r) / LADO) + 1): _ass.get_or_add(Vector2i(i, j), []).append(a)
	for a in assentadas.values(): var v := _sob(a, quadra(a.x, a.z)) if forma() != "ilhas" else Vector2(0.6, 0.0); a.fundo = v.x; a.desce = v.y
	refazer(ks.keys()); return true
static func _sem_y(a: Dictionary) -> Dictionary: return {"x": a.x, "z": a.z, "g": a.g, "w": a.w, "l": a.l}
static func _raio_ass(b: Dictionary) -> float: return Vector2(b.w, b.l).length() * 0.5 + 16.0

# ---------------------------------------------------------------- Salas e corredores escavados: d.cavas
const PAREDE := 4.5; const RAMPA := 1.1; const TETO := 3.0      # altura da parede de rocha, inclinação do corte no morro, pé-direito de quem tem teto
var _cav := {}      # Vector2i -> [cava]
func _ler_cavas() -> void:
	_cav = {}
	for x in d.cavas: if x is Array and x.size() >= 6: var r := maxf(x[3], x[4]) + _funil(x) + 1.0; for i in range(floori((x[0] - r) / LADO), floori((x[0] + r) / LADO) + 1): for j in range(floori((x[1] - r) / LADO), floori((x[1] + r) / LADO) + 1): _cav.get_or_add(Vector2i(i, j), []).append(x)
	var s := []; for x in d.cavas: if x is Array and x.size() >= 6 and s.size() < 16 and x[2] < nivel() + 0.1: s.append(Vector4(x[0], x[1], x[3] if x[4] <= 0.0 else x[3] * 0.5, x[3] if x[4] <= 0.0 else x[4] * 0.5))
	var n := s.size(); while s.size() < 16: s.append(Vector4.ZERO)
	agua.material_override.set_shader_parameter("secas", PackedVector4Array(s)); agua.material_override.set_shader_parameter("n_secas", n)      # a água não entra nas salas
static func _fora_cava(c: Array, x: float, z: float) -> float:      # distância até a borda; negativo ou zero = dentro
	if c[4] <= 0.0: return Vector2(x - c[0], z - c[1]).length() - c[3]
	var a: float = absf(x - c[0]) - c[3] * 0.5; var b: float = absf(z - c[1]) - c[4] * 0.5; return Vector2(maxf(a, 0.0), maxf(b, 0.0)).length() if a > 0.0 or b > 0.0 else maxf(a, b)
# A sala que há neste ponto ([] = nenhuma). Onde duas se cruzam vale a mais funda.
func _cava_em(x: float, z: float) -> Array:
	var m := []; for c in _cav.get(Vector2i(floori(x / LADO), floori(z / LADO)), []): if _fora_cava(c, x, z) <= 0.0 and (m.is_empty() or c[2] < m[2]): m = c
	return m
func _cavado(h: float, x: float, z: float, furo: bool) -> float:
	var d0 := Vector2i(floori(x / LADO), floori(z / LADO)); var dentro := INF
	for c in _cav.get(d0, []):
		var f := _fora_cava(c, x, z); var y: float = c[2]
		if int(c[5]) == 0: h = lerpf(minf(h, y + PAREDE + maxf(0.0, f) * RAMPA), h, smoothstep(56.0, 88.0, f)); if f <= 0.0: dentro = minf(dentro, y)
		elif f <= 0.0 and h > y - 0.1 and h < y + TETO + 0.05: dentro = minf(dentro, y)      # a boca do túnel
	return dentro if furo and dentro < INF else h
# O relevo miúdo de um burgo: margem do lago, porto e barranco, medidos no mapa dele.
static func _chao(g: Dictionary, x: float, z: float) -> float:
	var n: int = g.n; var a := clampf((x - g.o) / g.m, 0.0, n - 1.001); var b := clampf((z - g.o) / g.m, 0.0, n - 1.001); var i := int(a); var j := int(b); var u := a - i; var v := b - j; var k := (j * n + i) * 2; var t: PackedByteArray = g.b
	return lerpf(lerpf(t.decode_u16(k), t.decode_u16(k + 2), u), lerpf(t.decode_u16(k + n * 2), t.decode_u16(k + n * 2 + 2), u), v) * 0.01 - 20.0
func _aberta(s: Dictionary) -> bool: return corte_de(chave(s)) > 0
# Quantos andares de uma casa estão à vista: 0 = inteira, com telhado; n = os n de baixo.
func corte_de(ch: String) -> int: return maxi(0, int(d.corte[ch])) if d.corte.has(ch) else 1 if not d.tetos or _sem.has(ch) else 0
# O que gravar em mesa.mundo para abrir (passo = -1) ou fechar (+1) um andar da casa que o mouse achou (acha). passo 0: abre tudo ou fecha tudo.
static func mudar_corte(m: Dictionary, a: Dictionary, passo: int) -> Dictionary:
	var an := maxi(1, int(a.get("an", 1))); var at: int = int(a.get("corte", 0 if a.get("fechado", true) else 1)); var n := at if at > 0 else an + 1; n = clampi(n + passo, 1, an + 1) if passo != 0 else 1 if at == 0 else an + 1
	var co: Dictionary = m.get("corte", {}).duplicate(); var st: Array = m.get("sem_teto", []).duplicate(); st.erase(a.ch); co.erase(a.ch)
	if n <= an: co[a.ch] = n
	elif not m.get("tetos", true): co[a.ch] = 0
	return {"corte": co, "sem_teto": st}
static func chave(c: Dictionary) -> String: return "%.1f,%.1f,%.1f" % [c.x, c.z, c.get("r", 1.0)]
# Onde uma peça pisa: o chão, a água ou, no Plano do Ar, o nada.
func pisa(x: float, z: float) -> float:
	var h := altura(x, z); if h < -900.0: return 0.0
	if not _cobre.is_empty(): var c := casa_em(x, z); if not c.is_empty(): return c.y + Predio.PISO
	return maxf(h, nivel() + 0.05) if tipo.agua != null and (_cav.is_empty() or _cava_em(x, z).is_empty()) else h

# ---------------------------------------------------------------- Ver por dentro: o morro cortado numa altura, com as salas à vista
var corte := Vector4.ZERO; var _lam: MeshInstance3D; var _lam_t := -1; var _lam_x = null; var _lam_de := Vector4(0, 0, -1, 0)
func cortar(v: Vector2, y: float) -> void:
	var r := 42.0 if Cenario.leve() else 66.0; corte = Vector4(snappedf(v.x, 1.5), snappedf(v.y, 1.5), r, y); RenderingServer.global_shader_parameter_set("corte_mundo", corte); _fatia()
func descortar() -> void:
	corte = Vector4.ZERO; RenderingServer.global_shader_parameter_set("corte_mundo", corte); _lam_de = Vector4(0, 0, -1, 0); if _lam: _lam.visible = false
func _fatia(de_novo := false) -> void:
	if corte.z <= 0.0 or _lam_t >= 0 or _lam_de == corte and not de_novo: return
	_lam_de = corte; _lam_t = WorkerThreadPool.add_task(_fazer_fatia.bind(corte), false, "fatia")
func _fazer_fatia(c: Vector4) -> void:
	var t := 1.5; var n := int(ceil(c.z / t)) * 2; var o := Vector2(c.x - n * t * 0.5, c.y - n * t * 0.5); var h := PackedFloat32Array(); h.resize((n + 1) * (n + 1))
	for b in n + 1: for a in n + 1: var x := o.x + a * t; var z := o.y + b * t; h[b * (n + 1) + a] = (_altura(x, z, quadra(x, z), false) - c.w) if Vector2(x - c.x, z - c.y).length() < c.z + 2.0 else -5.0
	var cs := []; for q in d.cavas: if q is Array and q.size() >= 6 and q[2] < c.w - 0.05 and (int(q[5]) == 0 or q[2] + TETO + 0.1 > c.w): cs.append(q)
	var v := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array()
	for b in n:
		for a in n:
			var k := b * (n + 1) + a; if maxf(maxf(h[k], h[k + 1]), maxf(h[k + n + 1], h[k + n + 2])) < 0.0: continue
			for e in 4:      # quartos de quadrado: a parede da sala cai em cima da linha
				var x0 := o.x + (a + (e % 2) * 0.5) * t; var z0 := o.y + (b + (e / 2) * 0.5) * t; var i := v.size()
				for w in [[0, 0], [1, 0], [1, 1], [0, 1]]:
					var x: float = x0 + w[0] * t * 0.5; var z: float = z0 + w[1] * t * 0.5; var fx := (x - o.x) / t - a; var fz := (z - o.y) / t - b; var s := 9.0; for q in cs: s = minf(s, _fora_cava(q, x, z))
					v.append(Vector3(x, c.w - 0.02, z)); u.append(Vector2(lerpf(lerpf(h[k], h[k + 1], fx), lerpf(h[k + n + 1], h[k + n + 2], fx), fz), s))
				ix.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
	_lam_x = [v, u, ix]
func _mostrar_fatia() -> void:
	if corte.z > 0.0 and _lam_t < 0 and _lam_de != corte: _fatia()
	if _lam_t < 0 or not WorkerThreadPool.is_task_completed(_lam_t): return
	WorkerThreadPool.wait_for_task_completion(_lam_t); _lam_t = -1; var x = _lam_x; _lam_x = null; if corte.z <= 0.0 or x == null: return
	if _lam == null: _lam = MeshInstance3D.new(); _lam.material_override = mt_corte(); _lam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_lam)
	_lam.visible = true; if x[0].is_empty(): _lam.mesh = null; return
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = x[0]; ar[Mesh.ARRAY_TEX_UV] = x[1]; ar[Mesh.ARRAY_INDEX] = x[2]; var nn := PackedVector3Array(); nn.resize(x[0].size()); nn.fill(Vector3.UP); ar[Mesh.ARRAY_NORMAL] = nn; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); _lam.mesh = m
	if _lam_de != corte: _fatia()
static var _mtc: ShaderMaterial
func mt_corte() -> ShaderMaterial:
	if _mtc == null: _mtc = Recursos._novo("corte")
	return _mtc
# A sala que o corte mostra neste ponto ([] = nenhuma): é nela que o mouse mexe.
func sala_do_corte(x: float, z: float) -> Array:
	if corte.z <= 0.0 or Vector2(x - corte.x, z - corte.y).length() > corte.z: return []
	var m := []; for c in _cav.get(Vector2i(floori(x / LADO), floori(z / LADO)), []): if c[2] < corte.w - 0.05 and c[2] > corte.w - 12.0 and _fora_cava(c, x, z) <= 0.0 and (m.is_empty() or c[2] < m[2]): m = c
	return m
# ---------------------------------------------------------------- Portas: as que alguém mexeu saem da malha da casa e viram folhas que giram
var _portoes := {}; var _portas_no := {}; var _portas_suja := false; var _porta_anima := false
func _vaos(c: Dictionary) -> Array:
	if not c.has("vaos"): c.vaos = Portas.de_casa(c.pl, int(c.get("corte", 0)))
	return c.vaos
func _ver_portas() -> void:
	_portas_suja = false; var usa := {}
	for k in _casas: for c in _casas[k]: if c.has("pl") and d.portas.has(c.ch): for x in _vaos(c): if d.portas[c.ch].has(x.k): usa[c.ch + "|" + x.k] = [Predio.lugar_de(c, c.y) * (x.tr as Transform3D), x, d.portas[c.ch]]
	for k in _portoes: for g in _portoes[k]: usa[g.ch + "|0"] = [(g.tr as Transform3D) * (g.x.tr as Transform3D), g.x, d.portas.get(g.ch, {})]
	for n in _portas_no.keys(): if not usa.has(n) or not (_portas_no[n] as Node3D).transform.is_equal_approx(usa[n][0]): _portas_no[n].queue_free(); _portas_no.erase(n)
	for n in usa:
		var u: Array = usa[n]; var ab := Portas.aberta(u[1], u[2])
		if not _portas_no.has(n): var no := Portas.no(u[1], (1.0 if u[1].aberta else 0.0) if _porta_anima else 1.0 if ab else 0.0); no.transform = u[0]; add_child(no); _portas_no[n] = no
		Portas.girar(_portas_no[n], ab, not _porta_anima)
	_porta_anima = false
func tem_porta(ch: String, k: String) -> bool:
	for q in _portoes: if _portoes[q].any(func(g): return g.ch == ch and k == "0"): return true
	for q in _casas: for c in _casas[q]: if c.ch == ch and c.has("pl"): return _vaos(c).any(func(x): return x.k == k)
	return RegEx.create_from_string("^-?[0-9.]+,-?[0-9.]+,[0-9.p]+$").search(ch) != null and RegEx.create_from_string("^d?[0-9]+(_[0-9]+)*$").search(k) != null and d.portas.size() < 3000      # longe de onde o Mestre olha
# A porta do mundo que o raio acerta primeiro: {d, casa, id, k, aberta, trancada}.
func porta_no_raio(de: Vector3, dir: Vector3, ate: float) -> Dictionary:
	var m := {}; var md := ate
	for k in _casas:
		if Vector2((k.x + 0.5) * LADO - de.x, (k.y + 0.5) * LADO - de.z).length() > md + LADO: continue
		for c in _casas[k]:
			if not c.has("pl"): continue
			var v := Vector3(c.x, c.y + 2.0, c.z) - de; var t := v.dot(dir); var r := Vector2(c.w, c.l).length() * 0.5 + 3.0 * float(c.an); if t < -r or t - r > md or (v - dir * t).length() > r: continue
			var tr := Predio.lugar_de(c, c.y); var e: Dictionary = d.portas.get(c.ch, {})
			for x in _vaos(c): var ab := Portas.aberta(x, e); var q := Portas.toca(tr * (x.tr as Transform3D), x, 1.0 if ab else 0.0, de, dir); if q < md: md = q; m = {"d": q, "casa": true, "id": c.ch, "k": x.k, "aberta": ab, "trancada": Portas.trancada(x, e), "irmas": _vaos(c).map(func(z): return z.k)}
		for g in _portoes.get(k, []): var e: Dictionary = d.portas.get(g.ch, {}); var ab := Portas.aberta(g.x, e); var q := Portas.toca((g.tr as Transform3D) * (g.x.tr as Transform3D), g.x, 1.0 if ab else 0.0, de, dir); if q < md: md = q; m = {"d": q, "casa": true, "id": g.ch, "k": "0", "aberta": ab, "trancada": Portas.trancada(g.x, e), "irmas": ["0"]}
	return m
# ---------------------------------------------------------------- Andares
var _cobre := {}      # Vector2i de 12 m -> [casa], para achar depressa quem cobre um ponto
func casa_em(x: float, z: float) -> Dictionary:
	for c in _cobre.get(Vector2i(floori(x / 12.0), floori(z / 12.0)), []): var v := Vector2(x - c.x, z - c.z).rotated(deg_to_rad(c.g)); if absf(v.x) < c.w * 0.5 and absf(v.y) < c.l * 0.5: return c
	return {}
# A altura do piso em que uma peça pousa neste ponto, sem passar de y (altura de quem está caindo). Conta os andares à vista, as escadas e as salas com teto.
func andar_em(x: float, z: float, y := 1e9) -> float:
	var h := pisa(x, z); var c := casa_em(x, z)
	if c.is_empty():
		if not _cav.is_empty(): var k := _cava_em(x, z); if not k.is_empty() and y < h - 0.5 and y > k[2] - 1.0: return k[2]
		return h
	var p: Dictionary = c.pl; var v := Vector2(x - c.x, z - c.z).rotated(deg_to_rad(c.g)); var n := maxi(1, int(c.corte)); var esc: Rect2 = p.esc; var na_escada := esc.size.x > 0.1 and esc.has_point(v)
	for k in range(mini(n, p.an) - 1, -1, -1):
		var b: float = c.y + p.ys[k]; var t := b
		if na_escada: if k < p.an - 1 and c.corte > 0: t = b + p.alt * clampf((esc.end.y - v.y) / esc.size.y, 0.0, 1.0)
		if k > 0 and na_escada and t > y + 0.3: continue      # no vão: cai para o de baixo
		if t <= y + 0.3 or k == 0: return t
	return h
# Onde o raio do mouse toca um piso de casa aberta: o andar mais alto à vista. null = nenhum antes de ate.
func piso_no_raio(de: Vector3, dir: Vector3, ate: float):
	var m = null; var md := ate; if absf(dir.y) < 0.001: return null
	for k in _casas:
		for c in _casas[k]:
			if int(c.get("corte", 0)) < 1 or not c.has("pl"): continue
			var n := mini(int(c.corte), c.pl.an)
			for a in range(n - 1, -1, -1):
				var t: float = (c.y + c.pl.ys[a] - de.y) / dir.y; if t <= 0.0 or t >= md: continue
				var p := de + dir * t; var v := Vector2(p.x - c.x, p.z - c.z).rotated(deg_to_rad(c.g)); if absf(v.x) > c.w * 0.5 or absf(v.y) > c.l * 0.5: continue
				if a > 0 and (c.pl.esc as Rect2).has_point(v): continue
				md = t; m = p; break
	return m
func _quadros(c: Dictionary) -> Array:
	var l := []; var r: float = Vector2(c.w, c.l).length() * 0.5; for i in range(floori((c.x - r) / 12.0), floori((c.x + r) / 12.0) + 1): for j in range(floori((c.z - r) / 12.0), floori((c.z + r) / 12.0) + 1): l.append(Vector2i(i, j))
	return l
func _anota_casa(c: Dictionary) -> void: for q in _quadros(c): _cobre.get_or_add(q, []).append(c)
func _esquece_casas(k: Vector2i) -> void:
	for c in _casas.get(k, []):
		if not c.has("pl"): continue
		for q in _quadros(c): if _cobre.has(q): _cobre[q] = _cobre[q].filter(func(o): return not is_same(o, c)); if _cobre[q].is_empty(): _cobre.erase(q)

func bioma(x: float, z: float, h := 1.0) -> String:
	if carta: return carta.bioma(x + _n4.get_noise_2d(x, z) * carta.m * 0.4, z + _n4.get_noise_2d(z, x) * carta.m * 0.4)
	if tipo.bio != "misto": return tipo.bio
	var j := _n4.get_noise_2d(x, z) * 0.05; if h < nivel() + 0.9: return "ilhas"
	var t := _n2.get_noise_2d(x * 0.28 - 3000.0, z * 0.28) * 1.5 + j; var u := _n2.get_noise_2d(x * 0.45, z * 0.45 + 7000.0) * 1.5 + j
	if t < -0.42: return "tundra" if u < 0.1 else "taiga"
	if t > 0.44 and u < 0.15: return "deserto"
	if u > 0.20: return "floresta" if u < 0.55 or h > 5.0 else "pantano"
	return "ermo" if u < -0.45 else "campo"
# O peso dos oito pisos num ponto.
func _pesos(x: float, z: float, h: float, ny: float, q: Dictionary, ruas: Array) -> PackedFloat32Array:
	var w := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0]); var b: Dictionary = Bioma.BIOMAS[bioma(x, z, h)]; var mn := _n1.get_noise_2d(x * 2.3 + 70.0, z * 2.3) * 0.5 + 0.5; var lm: float = 0.82 - b.mix * 0.62; var mb := smoothstep(lm - 0.13, lm + 0.13, mn) if b.a != b.b else 0.0
	w[b.a] += 1.0 - mb; w[b.b] += mb
	if carta and b.a == 0: var f := clampf(carta.matas(x, z) - 1.3, 0.0, 1.0); if f > 0.0: _so(w, 2, f * 0.8)
	var topo: Array = tipo.get("topo", [900.0, 999.0]); if h > topo[0]: _so(w, 3, smoothstep(topo[0], topo[1], h + mn * 8.0))
	if tipo.agua == 1 and not b.a == 3: _so(w, 4 if d.tipo != "pantano" else 6, 1.0 - smoothstep(0.35, 1.1, h - nivel() + (mn - 0.5) * 0.7))
	var pt: int = b.get("pt", b.t); var t := trilha(x, z); var ft := 0.85 if b.a != 3 else 0.55
	if t > 0.0: _so(w, pt, t * ft)
	if not q.l.is_empty(): var e: float = _beira(q, x, z)[0]; if e < 1.4: _so(w, pt, (1.0 - smoothstep(-0.6, 1.4, e + (mn - 0.5))) * ft)
	for s in q.s:
		var r := Vector2(x - s.x, z - s.z).length(); if r > s.r * 1.05: continue
		var k := 1.0 - smoothstep(s.r * 0.9, s.r * 1.03, r + (mn - 0.5) * 6.0)
		match s.t:
			"masmorra": if _aberta(s): _so(w, 6, k)
			"quadra": _so(w, 7, 1.0); _so(w, 6, (1.0 - smoothstep(8.0, 12.0, r + (mn - 0.5) * 5.0)) * 0.9)
			_:
				var pl := planta(s); var g := Plantas.dist_ruas(ruas, Vector2(x - s.x, z - s.z)) if not ruas.is_empty() else 99.0; var pc := clampf(s.r * 0.16, 9.0, 24.0)
				if s.t == "castelo": _so(w, 6, k * 0.75); _so(w, 7, k * (1.0 - smoothstep(0.0, 2.0, g)))
				elif s.t == "burgo": var pi := (1.0 - smoothstep(-1.0, 3.4, g + (mn - 0.5) * 2.0)) * 0.9; if h > nivel() + 0.25: _so(w, 6, maxf(pi, k * smoothstep(0.42, 0.62, mn) * 0.5))
				else: _so(w, 6, k * smoothstep(0.30, 0.55, mn) * 0.85); _so(w, pl.piso, k * maxf(1.0 - smoothstep(-0.2, 1.9, g + (mn - 0.5) * 0.9), 1.0 - smoothstep(pc - 1.0, pc + 2.0, r)))
	return w
static func _so(w: PackedFloat32Array, k: int, f: float) -> void:
	if f <= 0.0: return
	for i in 8: w[i] *= 1.0 - f
	w[k] += f

# ---------------------------------------------------------------- Ilhas do Plano do Ar
func _passo_ilha() -> float: return 110.0 * d.ilha_tam * d.ilha_longe / sqrt(maxf(0.15, d.ilhas))
func ilha(i: int, j: int) -> Dictionary:
	var k := Vector2i(i, j); _tm.lock(); var q = _sit.get(k); _tm.unlock(); if q != null: return q
	var r := Plantas._rng([d.semente, i, j, "ilha"]); var l := _passo_ilha(); var zero := k == Vector2i.ZERO; var rr: float = minf(l * 0.46, r.randf_range(15, 46) * d.ilha_tam); if zero: rr = minf(l * 0.48, 40.0 * d.ilha_tam)
	q = {"x": 0.0 if zero else (i + r.randf_range(-0.22, 0.22)) * l, "z": 0.0 if zero else (j + r.randf_range(-0.22, 0.22)) * l, "r": rr, "y": 0.0 if zero or d.plano else r.randf_range(-15, 15) * d.ilha_alt, "a": r.randf() * TAU, "b": r.randf() * TAU, "fundo": rr * r.randf_range(0.7, 1.25), "s": r.randi() % 9999, "bio": ["campo", "campo", "floresta", "ermo"][r.randi() % 4] if not zero else "campo", "tem": zero or r.randf() < 0.86}
	_tm.lock(); _sit[k] = q; _tm.unlock(); return q
func _borda_ilha(i: Dictionary, a: float) -> float:
	var r: float = i.r
	match d.ilha_forma:
		"redonda": return r * (1.0 + 0.05 * sin(a * 3.0 + i.a) + 0.03 * sin(a * 7.0 + i.b))
		"comprida": var e = a - i.a; return r * 0.62 / sqrt(pow(cos(e) * 0.62, 2.0) + pow(sin(e), 2.0)) * (1.0 + 0.10 * sin(a * 5.0 + i.b))
		"recortada": return r * (0.80 + 0.20 * sin(a * 3.0 + i.a) + 0.13 * sin(a * 7.0 + i.b) + 0.07 * sin(a * 13.0 + i.a))
		"lua": return r * (0.28 + 0.72 * smoothstep(0.25, 1.25, absf(angle_difference(a, i.a)))) * (1.0 + 0.06 * sin(a * 6.0 + i.b))
	return r * (0.94 + 0.12 * sin(a * 2.0 + i.a) + 0.08 * sin(a * 5.0 + i.b) + 0.04 * sin(a * 11.0 + i.a * 2.0))
func ilha_em(x: float, z: float) -> Dictionary:
	var l := _passo_ilha(); var i0 := roundi(x / l); var j0 := roundi(z / l)
	for i in range(i0 - 1, i0 + 2): for j in range(j0 - 1, j0 + 2): var q := ilha(i, j); var v := Vector2(x - q.x, z - q.z); if q.tem and v.length() < q.r * 1.7 and v.length() < _borda_ilha(q, v.angle()): return q
	return {}
func _topo(i: Dictionary, x: float, z: float) -> float:
	if d.plano: return i.y
	var v := Vector2(x - i.x, z - i.z); var u := clampf(v.length() / maxf(1.0, _borda_ilha(i, v.angle())), 0.0, 1.0); return i.y + (_n1.get_noise_2d(x * 1.4, z * 1.4) * 2.6 * d.relevo + 0.6 * (1.0 - u)) * (1.0 - smoothstep(0.72, 1.0, u)) * smoothstep(0.0, 0.4, v.length() / 24.0 + (0.2 if i.y != 0.0 else 0.0))

# ---------------------------------------------------------------- Pedaços
var _onde := Vector3.ZERO
func _lado_k() -> float: return _passo_ilha() if forma() == "ilhas" else LADO
func seguir(v: Vector3) -> void:
	if not ligado: return
	_onde = v; agua.position = Vector3(snappedf(v.x, 40.0), nivel() if not forma() in ["astral", "ilhas"] else -0.02, snappedf(v.z, 40.0)); var l := _lado_k(); var c := Vector2i(floori(v.x / l), floori(v.z / l)) if forma() != "ilhas" else Vector2i(roundi(v.x / l), roundi(v.z / l))
	_horizonte(); if c == _centro: return
	_centro = c; var r := raio(); var r2 := r + int(Dados.cfg.get("arvores_longe", 0)); var quer := []
	if forma() == "ilhas": r = clampi(ceili(minf(alcance(), 1400.0) / l), 2, 9); r2 = r
	if forma() == "masmorra" or tipo.bio == "mar": r2 = r
	for a in range(-r2, r2 + 1):
		for b in range(-r2, r2 + 1): if a * a + b * b <= (r2 + 0.5) * (r2 + 0.5): quer.append(c + Vector2i(a, b))
	for k in _ped.keys():
		var dd := Vector2(k - c).length(); var so: bool = _ped[k].get_meta("so_obj", false)
		if dd > r2 + 1.6 or so and dd <= r + 0.5 or not so and dd > r + 1.6: _tirar(k)
	_fila = quer.filter(func(k): return not _faz.has(k) and (not _ped.has(k) or not _ped[k].get_meta("so_obj", false) and _ped[k].get_meta("ps", PASSOS) < _passos(k))); _fila.sort_custom(func(x, y): return (x - c).length_squared() < (y - c).length_squared()); cresceu.emit()
func _tirar(k: Vector2i) -> void:
	if _ped.has(k): _ped[k].queue_free(); _ped.erase(k)
	_portoes.erase(k); _portas_suja = true; _esquece_casas(k); _obj.erase(k); _casas.erase(k); _luzes.erase(k); _marca(k, false)
func _marca(k: Vector2i, sim: bool) -> void: _mascara.set_pixel(posmod(k.x, 32), posmod(k.y, 32), Color.WHITE if sim else Color.BLACK); _mtx.update(_mascara)
func falta() -> int: return _fila.size() + _faz.size() + _prontos.size()
func _process(_dt: float) -> void:
	for k in _faz.keys(): if WorkerThreadPool.is_task_completed(_faz[k]): WorkerThreadPool.wait_for_task_completion(_faz[k]); _faz.erase(k)
	var mx := 1 if OS.get_processor_count() <= 2 else 2 if Cenario.leve() else clampi(OS.get_processor_count() - 3, 2, 6)
	while not _fila.is_empty() and _faz.size() < mx: var k: Vector2i = _fila.pop_front(); var so := forma() != "ilhas" and Vector2(k - _centro).length() > raio() + 0.5; _faz[k] = WorkerThreadPool.add_task(_fazer.bind(k, _vez, so, _passos(k)), false, "chão")
	_trava.lock(); var x = _prontos.pop_front(); _trava.unlock()
	if x != null and x.vez == _vez: _mostrar(x)
	if _hz_t >= 0 and WorkerThreadPool.is_task_completed(_hz_t): WorkerThreadPool.wait_for_task_completion(_hz_t); _hz_t = -1; _mostrar_hz()
	_mostrar_fatia(); if _portas_suja: _ver_portas()
	_lampadas(_dt); _tel_passo()

# Roda fora da tela principal: só faz contas e listas.
func _passos(k: Vector2i) -> int: return (64 if int(Dados.cfg.get("nivel", 1)) > 0 else 32) if barro.has(k) else PASSOS if int(Dados.cfg.get("nivel", 1)) > 0 or forma() != "" or Vector2(k - _centro).length() < 1.5 else PASSOS / 2
func _fazer(k: Vector2i, vez: int, so_obj: bool, ps := PASSOS) -> void:
	var s := {"vez": vez, "k": k, "so": so_obj, "ps": ps, "obj": {}, "casas": [], "luzes": []}
	if forma() == "ilhas": _fazer_ilha(k, s)
	elif forma() == "masmorra": _fazer_cova(k, s)
	else: _fazer_chao(k, s)
	var t: Array = _tira.get(k, []) if forma() != "ilhas" else d.tirados
	_limpa_mato(k, s)
	if not t.is_empty(): for o in s.obj: s.obj[o] = s.obj[o].filter(func(x): return not t.any(func(q): return Vector2(x.origin.x - q[0], x.origin.z - q[1]).length() < q[2]))
	_trava.lock(); _prontos.append(s); _trava.unlock()
# Nada cresce dentro de uma peça assentada, de uma casa ou de uma sala escavada, nem rente à parede.
func _limpa_mato(k: Vector2i, s: Dictionary) -> void:
	var l: Array = _ass.get(k, []) if forma() != "ilhas" else _ass_l; var cv: Array = _cav.get(k, []); if l.is_empty() and cv.is_empty(): return
	for o in s.obj:
		if o.begins_with("pronto:") or o == "barco": continue
		var folga := 0.25 if o in MATO else 1.3 if o.begins_with("rocha") or o in ["moita", "moita_seca"] else 1.0
		s.obj[o] = s.obj[o].filter(func(x):
			for c in l: var v := Vector2(x.origin.x - c.x, x.origin.z - c.z).rotated(deg_to_rad(c.g)); if absf(v.x) < c.w * 0.5 + folga and absf(v.y) < c.l * 0.5 + folga: return false
			for c in cv: if _fora_cava(c, x.origin.x, x.origin.z) < folga and (int(c[5]) == 0 or x.origin.y < c[2] + TETO + 0.6): return false
			return true)
func _fazer_chao(k: Vector2i, s: Dictionary) -> void:
	var n: int = s.ps; var l := LADO / n; var ox := k.x * LADO; var oz := k.y * LADO; var q := quadra(ox + 1.0, oz + 1.0); var ru := []; var sem_chao = forma() == "astral" or tipo.bio == "mar"
	for x in q.s:      # só as ruas que passam por aqui
		if absf(ox + 24 - x.x) > x.r * 1.1 + 24 or absf(oz + 24 - x.z) > x.r * 1.1 + 24: continue
		var cx := Rect2(ox - x.x, oz - x.z, LADO, LADO).grow(6.0)
		for r in planta(x).ruas: for i in r.p.size() - 1: if cx.intersects(Rect2(r.p[i], Vector2.ZERO).expand(r.p[i + 1]).grow(0.1)): ru.append({"p": PackedVector2Array([r.p[i], r.p[i + 1]]), "l": r.l})
	if not s.so and not sem_chao:
		var h := PackedFloat32Array(); h.resize((n + 3) * (n + 3)); for b in n + 3: for a in n + 3: h[b * (n + 3) + a] = _altura(ox + (a - 1) * l, oz + (b - 1) * l, q, false, l * 1.5)
		var t := (n + 1) * (n + 1); var v := PackedVector3Array(); var no := PackedVector3Array(); var c := PackedColorArray(); var c0 := PackedByteArray(); var ix := PackedInt32Array(); v.resize(t); no.resize(t); c.resize(t); c0.resize(t * 4); var mi := 1e9; var ma := -1e9
		for b in n + 1:
			for a in n + 1:
				var p := (b + 1) * (n + 3) + a + 1; var i := b * (n + 1) + a; v[i] = Vector3(a * l, h[p], b * l); no[i] = Vector3(h[p - 1] - h[p + 1], l * 2.0, h[p - n - 3] - h[p + n + 3]).normalized(); var w := _pesos(ox + a * l, oz + b * l, h[p], no[i].y, q, ru); c[i] = Color(w[0], w[1], w[2], w[3]); for j in 4: c0[i * 4 + j] = int(clampf(w[4 + j], 0, 1) * 255.0)
				mi = minf(mi, h[p]); ma = maxf(ma, h[p])
		var furadas := _cav.get(k, []) as Array; var pula := {}
		for b in n: for a in n: var i := b * (n + 1) + a; if not furadas.is_empty() and _toca_cava(furadas, ox + a * l, oz + b * l, l): pula[Vector2i(a, b)] = true
		else: ix.append_array([i, i + 1, i + n + 2, i, i + n + 2, i + n + 1] if absf(v[i].y - v[i + n + 2].y) < absf(v[i + 1].y - v[i + n + 1].y) else [i, i + 1, i + n + 1, i + 1, i + n + 2, i + n + 1])
		_saia(v, no, c, c0, ix, n, pula); if not pula.is_empty(): s.cv = _escavar(k, v, no, c, c0, ix, n, l, pula)
		s.merge({"v": v, "n": no, "c": c, "c0": c0, "ix": ix, "mi": mi, "ma": ma})
	_plantar(k, s, q, func(x, z): return _altura(x, z, q))
	if not s.so: _levantar(k, s, q)
# Uma beirada que desce: sem frestas entre um pedaço e outro, nem com o horizonte.
static func _saia(v: PackedVector3Array, no: PackedVector3Array, c: PackedColorArray, c0: PackedByteArray, ix: PackedInt32Array, n: int, pula := {}) -> void:
	var b := []; for a in n: b.append(a)
	for a in n: b.append(a * (n + 1) + n)
	for a in n: b.append((n + 1) * (n + 1) - 1 - a)
	for a in n: b.append((n - a) * (n + 1))
	var ini := v.size(); var m := b.size()
	for i in b: v.append(v[i] - Vector3(0, 5.0, 0)); no.append(no[i]); c.append(c[i]); for j in 4: c0.append(c0[i * 4 + j])
	for i in m:
		var j := (i + 1) % m; if not pula.is_empty(): var u := i % n; if pula.has([Vector2i(u, 0), Vector2i(n - 1, u), Vector2i(n - 1 - u, n - 1), Vector2i(0, n - 1 - u)][i / n]): continue
		ix.append_array([b[i], ini + i, b[j], b[j], ini + i, ini + j])
static func _toca_cava(l: Array, x: float, z: float, t: float) -> bool:
	for c in l: var rx: float = c[3] if c[4] <= 0.0 else c[3] * 0.5; var rz: float = c[3] if c[4] <= 0.0 else c[4] * 0.5; var g := 0.75 if c[4] <= 0.0 else 0.0; if x < c[0] + rx + g and x + t > c[0] - rx - g and z < c[1] + rz + g and z + t > c[1] - rz - g: return true
	return false
# Sala redonda: o canto do quadradinho que fica na beira vai para cima do círculo, e a parede sai lisa. Devolve x, z e a sala (null = não mexeu).
static func _no_circulo(redondas: Array, x: float, z: float, t: float) -> Array:
	for c in redondas:
		var d := Vector2(x - c[0], z - c[1]); var r := d.length(); if absf(r - c[3]) > t * 0.75 or r < 0.01: continue
		var dentro := 0; for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: if _fora_cava(c, x + q[0] * t / 2, z + q[1] * t / 2) <= 0.0: dentro += 1
		if dentro > 0 and dentro < 4: d *= c[3] / r; return [c[0] + d.x, c[1] + d.y, c]
	return [x, z, null]
# Boca da caverna: onde o morro corta o teto, o canto vai para cima da linha do corte.
static func _na_boca(tetos: Array, x: float, z: float, t: float, alt: Callable) -> Array:
	for c in tetos:
		var lim: float = c[2] + TETO + 0.05; var h := []; for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: if _fora_cava(c, x + q[0] * t / 2, z + q[1] * t / 2) > 0.0: break
		else: h.append(float(alt.call(x + q[0] * t / 2, z + q[1] * t / 2)) - lim)
		if h.size() < 4 or h.min() >= 0.0 or h.max() < 0.0: continue
		var g := Vector2(h[1] + h[2] - h[0] - h[3], h[2] + h[3] - h[0] - h[1]) / (2.0 * t); var f := float(alt.call(x, z)) - lim; if g.length() < 0.02: continue
		var d := -g * f / g.length_squared(); if d.length() < t * 0.75: return [x + d.x, z + d.y, c]
	return [x, z, null]
# Recorta o chão em quadradinhos de meio metro onde há sala, e levanta o piso, as paredes de rocha e o teto dela.
func _escavar(k: Vector2i, v: PackedVector3Array, no: PackedVector3Array, c: PackedColorArray, c0: PackedByteArray, ix: PackedInt32Array, n: int, l: float, pula: Dictionary) -> Obra:
	var o := Obra.new(); var ox := k.x * LADO; var oz := k.y * LADO; var m := roundi(l / 0.5); var t := l / m; var roc := Color(0.78, 0.75, 0.72); var vz := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]; var red: Array = (_cav.get(k, []) as Array).filter(func(x): return x[4] <= 0.0); var tet: Array = (_cav.get(k, []) as Array).filter(func(x): return int(x[5]) == 1)
	var hg := func(x: float, z: float) -> float: var i := clampi(floori(x / l), 0, n - 1); var j := clampi(floori(z / l), 0, n - 1); var q := j * (n + 1) + i; return lerpf(lerpf(v[q].y, v[q + 1].y, x / l - i), lerpf(v[q + n + 1].y, v[q + n + 2].y, x / l - i), z / l - j)
	for ce in pula:
		var i0: int = ce.y * (n + 1) + ce.x; var i1 := i0 + 1; var i2 := i0 + n + 1; var i3 := i2 + 1; var ha := v[i0].y; var hb := v[i1].y; var hc := v[i2].y; var hd := v[i3].y
		var hh := func(u: float, w: float) -> float: return lerpf(lerpf(ha, hb, u), lerpf(hc, hd, u), w)
		for b in m:
			for a in m:
				var x0: float = ce.x * l + a * t; var z0: float = ce.y * l + b * t; var hm: float = hh.call((a + 0.5) / m, (b + 0.5) / m); var cv := _cava_em(ox + x0 + t / 2, oz + z0 + t / 2); var sala := not cv.is_empty(); var teto := sala and int(cv[5]) == 1; var y: float = cv[2] if sala else 0.0; var hs := [hh.call(float(a) / m, float(b) / m), hh.call((a + 1.0) / m, float(b) / m), hh.call((a + 1.0) / m, (b + 1.0) / m), hh.call(float(a) / m, (b + 1.0) / m)]
				var cn := [null, null, null, null]; if not red.is_empty(): for e in 4: var w := _no_circulo(red, ox + x0 + (t if e in [1, 2] else 0.0), oz + z0 + (t if e > 1 else 0.0), t); if w[2] != null: cn[e] = w; hs[e] = hg.call(w[0] - ox, w[1] - oz)
				if not tet.is_empty(): for e in 4: if cn[e] == null: var w := _na_boca(tet, ox + x0 + (t if e in [1, 2] else 0.0), oz + z0 + (t if e > 1 else 0.0), t, func(a_: float, b_: float): return hg.call(a_ - ox, b_ - oz)); if w[2] != null: cn[e] = [w[0], w[1], null]; hs[e] = hg.call(w[0] - ox, w[1] - oz)
				if teto and hm <= y - 0.1: sala = false
				var boca := teto and sala and hm < y + TETO + 0.05; var fura := sala and (not teto or boca)
				if not fura:      # o chão continua aqui
					var q := v.size()
					var qc := 0
					for e in [[a, b], [a + 1, b], [a + 1, b + 1], [a, b + 1]]:
						var u := float(e[0]) / m; var w := float(e[1]) / m; var cc = cn[qc]; v.append(Vector3(ce.x * l + e[0] * t, hs[qc], ce.y * l + e[1] * t) if cc == null else Vector3(cc[0] - ox, hs[qc], cc[1] - oz)); qc += 1; no.append((no[i0].lerp(no[i1], u)).lerp(no[i2].lerp(no[i3], u), w).normalized()); c.append((c[i0].lerp(c[i1], u)).lerp(c[i2].lerp(c[i3], u), w)); for j in 4: c0.append(int(lerpf(lerpf(c0[i0 * 4 + j], c0[i1 * 4 + j], u), lerpf(c0[i2 * 4 + j], c0[i3 * 4 + j], u), w)))
					ix.append_array([q, q + 1, q + 2, q, q + 2, q + 3])
				if not sala: continue
				var px := ox + x0; var pz := oz + z0; var tom := 0.90 + 0.10 * fposmod(sin(floorf(px / 1.5) * 12.9 + floorf(pz / 1.5) * 78.2) * 43758.5, 1.0); var p := [Vector3(px, y, pz), Vector3(px + t, y, pz), Vector3(px + t, y, pz + t), Vector3(px, y, pz + t)]; for e in 4: if cn[e] != null: p[e].x = cn[e][0]; p[e].z = cn[e][1]
				o.quad(p[3], p[2], p[1], p[0], Obra.LAJE, Color(tom, tom, tom), 1.0); for e in 4: o.u[-1 - e] = Vector2(p[e].x, p[e].z)
				var cima := Vector3(0, TETO, 0)
				if teto and not boca: o.quad(p[0] + cima, p[1] + cima, p[2] + cima, p[3] + cima, Obra.ROCHA, roc * 0.7, 0.0, Vector2(px, pz), Vector2(t, t))
				for g in 4:      # as quatro beiradas: parede onde não há sala do outro lado
					var n0 := o.v.size()
					if not teto and is_same(_cava_em(px + t / 2 + vz[g].x * t, pz + t / 2 + vz[g].y * t), cv): continue
					var mx: float = px + t / 2 + vz[g].x * t; var mz: float = pz + t / 2 + vz[g].y * t; var ot := _cava_em(mx, mz); var j := (g + 1) % 4; var e0: float = hs[g]; var e1: float = hs[j]; var ho := _altura(mx, mz, quadra(mx, mz), false); var oteto := not ot.is_empty() and int(ot[5]) == 1; var osala = not ot.is_empty() and not (oteto and ho <= ot[2] - 0.1); var oboca = oteto and osala and ho < ot[2] + TETO + 0.05; var t0 := e0; var t1 := e1
					if teto: t0 = minf(e0, y + TETO) if boca else y + TETO; t1 = minf(e1, y + TETO) if boca else y + TETO
					if osala:
						if boca and oteto and not oboca: _pano(o, p[g], p[j], ot[2] + TETO, ot[2] + TETO, maxf(e0, ot[2] + TETO), maxf(e1, ot[2] + TETO), roc, true)      # a testa da entrada, entre o teto e o morro
						if ot[2] > y + 0.01: _pano(o, p[g], p[j], y, y, ot[2], ot[2], roc, true)
						_arredonda(o, n0, cn[g], cn[j]); continue
					if maxf(t0, t1) > y + 0.02: _pano(o, p[g], p[j], y, y, maxf(t0, y), maxf(t1, y), roc, true)
					else: _pano(o, p[g], p[j], minf(t0, y) - 0.3, minf(t1, y) - 0.3, y, y, roc, false)
					_arredonda(o, n0, cn[g], cn[j])
	return o
# A parede da sala redonda recebe a luz como um tubo liso, e a pintura corre pela volta dela.
static func _arredonda(o: Obra, de: int, a, b) -> void:
	if a == null or b == null or a[2] == null or not is_same(a[2], b[2]): return
	var c: Array = a[2]; var an := atan2(a[1] - c[1], a[0] - c[0])
	for i in range(de, o.v.size()): var q := Vector2(o.v[i].x - c[0], o.v[i].z - c[1]); var nn := Vector3(q.x, 0, q.y).normalized(); o.n[i] = nn if o.n[i].dot(nn) > 0.0 else -nn; o.u[i].x = (an + angle_difference(an, q.angle())) * c[3]
# Um pano de rocha entre dois pontos do piso, virado para dentro da sala (ou para fora).
static func _pano(o: Obra, a: Vector3, b: Vector3, a0: float, b0: float, a1: float, b1: float, cor: Color, dentro: bool) -> void:
	if maxf(a1 - a0, b1 - b0) < 0.01: return
	var p0 := Vector3(a.x, a0, a.z); var p1 := Vector3(b.x, b0, b.z); var p2 := Vector3(b.x, b1, b.z); var p3 := Vector3(a.x, a1, a.z); var u := a.x + a.z; var w := b.x + b.z
	if dentro: o.quad(p0, p1, p2, p3, Obra.ROCHA, cor, 0.0, Vector2(u, -a1), Vector2(w - u, a1 - a0))
	else: o.quad(p1, p0, p3, p2, Obra.ROCHA, cor, 0.0, Vector2(w, -b1), Vector2(u - w, b1 - b0))
const VERDES := ["ffffff", "f2ffe0", "e4f4d0", "fff4d8", "e8ffe8"]
func _plantar(k: Vector2i, s: Dictionary, q: Dictionary, alt: Callable) -> void:
	var ox := k.x * LADO; var oz := k.y * LADO; var obj: Dictionary = s.obj; var mc := Vector2(ox + 24, oz + 24); var mt: float = Dados.cfg.get("mato", 0.6); var dn := densidade(); var bios := {}
	for v in [Vector2(6, 6), Vector2(42, 6), Vector2(6, 42), Vector2(42, 42), Vector2(24, 24)]: bios[bioma(ox + v.x, oz + v.y, _base(ox + v.x, oz + v.y))] = true
	var livre := func(x: float, z: float, mato: bool) -> bool:
		if not q.l.is_empty(): var b := _beira(q, x, z); if b[0] < (0.3 if mato else 1.6) or b[1] < 0.5: return false
		for w in q.s: if Vector2(x - w.x, z - w.z).length() < w.r * 1.04 + (0.0 if mato else 2.0): return false
		return true
	for bn in bios:
		var b: Dictionary = Bioma.BIOMAS[bn]; var io := 0
		for o in b.obj:
			io += 1; var mato: bool = o[3] == "m"; if s.so and (mato or o[0] in ["moita", "moita_seca", "rocha1", "cogumelo"]): continue
			var r := RandomNumberGenerator.new(); r.seed = hash([k.x, k.y, d.semente, bn, io]); var qn: float = o[1] * (_cabe(d.plantas, dn) if o[3] == "p" else _cabe(d.pedras, dn) if o[3] == "r" else _cabe(d.mato, mt)); var ma := 1.0
			if carta and o[3] == "p": ma = carta.matas(mc.x, mc.y); qn *= ma
			var qt := int(qn) + int(r.randf() < qn - int(qn))
			for j in qt:
				var x := ox + r.randf() * LADO; var z := oz + r.randf() * LADO; var t: float = o[2] * r.randf_range(0.75, 1.3); var g := r.randf() * TAU; var ic := r.randi(); var rl := Vector2(x, z).length()
				if rl < (2.0 if mato else 15.0) or trilha(x, z) > 0.05: continue
				if bios.size() > 1 and bioma(x, z, _base(x, z)) != bn: continue
				var cl := _n4.get_noise_2d(x * 0.35, z * 0.35); if o[3] == "p" and cl < -0.12 and d.plantas < 1.8 and ma < 2.0: continue
				if o[0] == "flor" and cl < 0.12: continue
				if not livre.call(x, z, mato): continue
				var y: float = alt.call(x, z); if tipo.agua != null and y < nivel() + (0.5 if not (mato and bn == "pantano") else -0.5): continue
				var ic2 := absf(alt.call(x + 1.5, z) - y) + absf(alt.call(x, z + 1.5) - y); if ic2 > (1.7 if o[3] != "r" else 2.8): continue
				if forma() == "caverna" and y > 2.0: continue
				if y > float(tipo.get("topo", [999])[0]) + 40.0 and o[3] == "p" and tipo.get("frio", 0.0) < 0.5: continue
				var nm: String = o[0]; if nm == "pinheiro" and y > float(tipo.get("topo", [999, 999])[0]): nm = "pinheiro_neve"
				var tr := Transform3D(Basis(Vector3.UP, g).scaled(Vector3(t, t * (0.9 + 0.2 * fposmod(g * 7.0, 1.0)), t)), Vector3(x, y - (0.04 if mato else 0.10 * t) - ic2 * 0.18, z)); obj.get_or_add(nm, []).append(tr); if o.size() > 4: s.get_or_add("cores", {})[nm] = o[4]
	var r := RandomNumberGenerator.new(); r.seed = hash([k.x, k.y, d.semente, "ruina"])
	if r.randf() < tipo.ruina * d.ruinas and mc.length() > 70.0:
		var px := ox + r.randf_range(12, 36); var pz := oz + r.randf_range(12, 36); var y: float = alt.call(px, pz); var ok: bool = livre.call(px, pz, false) and (tipo.agua == null or y > nivel() + 0.6) and absf(alt.call(px + 4, pz) - y) + absf(alt.call(px, pz + 4) - y) < 2.4 and not (forma() == "caverna" and y > 2.0)
		if ok:
			for o in obj: if not o in MATO: obj[o] = obj[o].filter(func(x): return Vector2(x.origin.x - px, x.origin.z - pz).length() > 7.0)
			obj.get_or_add(["ruina1", "ruina2", "ruina3", "menir", "arco"][r.randi() % 5], []).append(Transform3D(Basis(Vector3.UP, r.randi() % 4 * PI / 2), Vector3(px, y - 0.12, pz)))
			if r.randf() < 0.6: var q2 := px + 8.0; obj.get_or_add("ruina2", []).append(Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(q2, alt.call(q2, pz + 5) - 0.15, pz + 5)))
	if tipo.agua == 1 and d.tipo in ["mar", "faerun", "oceano"] and r.randf() < 0.022 * d.ruinas and alt.call(mc.x, mc.y) < -1.5: obj.barco = [Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(mc.x, nivel() + 0.15, mc.y))]
	if forma() == "astral":
		for j in range(int((r.randf() * 2.4 * d.pedras_ar + 0.2) * lerpf(0.4, 1.0, dn))): var t := r.randf_range(1.5, 7.0); var y := r.randf_range(7, 46) * (1.0 if r.randf() < 0.75 else -1.0); obj.get_or_add(["ilha", "ilha2", "ilha3", "rocha3"][r.randi() % 4], []).append(Transform3D(Basis.from_euler(Vector3(r.randf_range(-0.3, 0.3), r.randf() * TAU, r.randf_range(-0.3, 0.3))).scaled(Vector3.ONE * t), Vector3(ox + r.randf() * LADO, y if y > 0 else y - 10.0, oz + r.randf() * LADO)))
# Casas, muros e enfeites dos lugares que caem neste pedaço.
func _levantar(k: Vector2i, s: Dictionary, q: Dictionary) -> void:
	var ox := k.x * LADO; var oz := k.y * LADO; var ob := Obra.new(); var leve := int(Dados.cfg.get("nivel", 1)) == 0; var aq := Rect2(ox, oz, LADO, LADO); var ot := Obra.new()
	for w in q.s:
		if absf(ox + 24 - w.x) > w.r * 1.1 + 24 or absf(oz + 24 - w.z) > w.r * 1.1 + 24: continue
		var pl := planta(w); var y: float = w.h
		for c in pl.casas:
			var x: float = c.x + w.x; var z: float = c.z + w.z; if not aq.has_point(Vector2(x, z)): continue
			var h: Dictionary = c.duplicate(); h.x = x; h.z = z; h.y = y if w.t != "burgo" else _piso_de(x, z, c.w, c.l, c.g, q); h.r = Vector2(c.w, c.l).length() * 0.4; h.ch = chave(h); h.corte = corte_de(h.ch); h.pl = Predio.planta_de(h); if d.portas.has(h.ch): h.sem = d.portas[h.ch]
			var p: Dictionary = h.pl; h.an = p.an; h.corte = mini(h.corte, p.an); h.fechado = h.corte == 0; h.h = Predio.alto_de(p); if w.t == "burgo": var v := _sob(h, q); h.fundo = v.x; h.desce = v.y
			ob.casa(h, h.y, h.fechado, leve); s.casas.append(h); if not h.fechado: _mobilia(h, s)
		for m in pl.muros:
			var p: Vector2 = m.torre if m.has("torre") else m.arco if m.has("arco") else (m.a + m.b) / 2
			if aq.has_point(p + Vector2(w.x, w.z)) and m.has("arco"): s.get_or_add("portoes", []).append({"ch": "%.1f,%.1f,p" % [p.x + w.x, p.y + w.z], "tr": Transform3D(Basis(Vector3.UP, -m.ang + PI / 2), Vector3(p.x + w.x, y if not w.has("chao") else maxf(nivel(), _altura(p.x + w.x, p.y + w.z, q)), p.y + w.z)), "x": Portas._v("0", Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.6)), -m.larg / 2.0, m.larg / 2.0, 0.02, 3.98, 0.3, true, true)})
			if aq.has_point(p + Vector2(w.x, w.z)): _um_muro(ob, m, w, y if not w.has("chao") else maxf(nivel(), _altura(p.x + w.x, p.y + w.z, q)))
		for c in pl.get("cais", []): var a := Vector2(c[0] + w.x, c[1] + w.z); if aq.has_point(a): ob.cais(a, Vector2(c[2] + w.x, c[3] + w.z), c[4], nivel() + 0.9)
		for c in pl.coisas:
			var x: float = c[1] + w.x; var z: float = c[2] + w.z; if not aq.has_point(Vector2(x, z)): continue
			var yy: float = y if w.t != "burgo" else _altura(x, z, q); var tr := Transform3D(Basis(Vector3.UP, deg_to_rad(c[3])).scaled(Vector3.ONE * c[4]), Vector3(x, yy, z))
			if c[0] == "banca": ob.banca(Transform3D(Basis(Vector3.UP, deg_to_rad(c[3])), Vector3(x, yy, z)), Color(["b23a30", "2f6b9a", "4f8a4a", "b8862a", "7a4a9a"][hash(x) % 5]).srgb_to_linear() * 1.3)
			elif c[0] == "poste": ob.poste(Vector3(x, yy, z)); s.luzes.append(Vector3(x + 0.42, yy + 2.3, z))
			else: s.obj.get_or_add(c[0], []).append(tr)
		if pl.has("cova"):
			if _aberta(w): var cv: Plantas.Cova = pl.cova; var m := int(w.r / 1.5); ob.masmorra(cv, maxi(-m, floori((ox - w.x) / 1.5)), maxi(-m, floori((oz - w.z) / 1.5)), mini(m, floori((ox + LADO - w.x) / 1.5)), mini(m, floori((oz + LADO - w.z) / 1.5)), Vector3(w.x, y + 0.05, w.z), leve)
			if aq.has_point(Vector2(w.x, w.z)): s.casas.append({"x": w.x, "z": w.z, "r": w.r, "ch": chave(w), "fechado": not _aberta(w), "y": y, "w": w.r * 1.6, "l": w.r * 1.6, "g": 0.0, "uso": "masmorra", "h": w.r * 0.26})
			var e := Vector2(w.x, w.z + w.r * 0.98); if aq.has_point(e): s.obj.get_or_add("arco", []).append(Transform3D(Basis.IDENTITY, Vector3(e.x, _altura(e.x, e.y, q) - 0.1, e.y)))
	if not ob.vazia(): s.ob = ob
static func _um_muro(ob: Obra, m: Dictionary, w: Dictionary, y: float) -> void:
	var q: Dictionary = m.duplicate(); var o := Vector2(w.x, w.z)
	for c in ["a", "b", "torre", "arco"]: if q.has(c): q[c] = q[c] + o
	ob.muro(q, y)
func _mobilia(h: Dictionary, s: Dictionary) -> void:      # aberta, dá para ver o que há em cada andar
	var p: Dictionary = h.pl; Predio.mobiliar(h, p); var b := Predio.lugar_de(h, h.y)
	for k in int(h.corte):
		for m in p.andares[k].moveis: s.obj.get_or_add("pronto:" + m[0], []).append(b * Predio.lugar_movel(m, p.ys[k]))
		for v in p.andares[k].luzes: s.luzes.append(b * ((v as Vector3) + Vector3(0, p.ys[k], 0)))
func _fazer_cova(k: Vector2i, s: Dictionary) -> void:
	var ob := Obra.new(); var x0 := k.x * 32; var y0 := k.y * 32; ob.masmorra(cova, x0, y0, x0 + 32, y0 + 32, Vector3.ZERO, int(Dados.cfg.get("nivel", 1)) == 0); if not ob.vazia(): s.ob = ob
	var aq := Rect2(k.x * LADO, k.y * LADO, LADO, LADO); var C := cova.C; var poe := func(n: String, x: float, z: float, g := 0.0, t := 1.0): if aq.has_point(Vector2(x, z)): s.obj.get_or_add(n, []).append(Transform3D(Basis(Vector3.UP, deg_to_rad(g)).scaled(Vector3.ONE * t), Vector3(x, 0, z)))
	for a in range(floori(float(x0) / C), floori(float(x0 + 31) / C) + 1):
		for b in range(floori(float(y0) / C), floori(float(y0 + 31) / C) + 1):
			var q := cova.sala(Vector2i(a, b)); if not q.ok: continue
			var r := Plantas._rng([q.sem, a, b]); var cx: float = (q.x + q.w / 2.0) * 1.5; var cz: float = (q.y + q.h / 2.0) * 1.5; var lw: float = q.w * 0.75; var lh: float = q.h * 0.75; var bd := func(u: float, v: float) -> Vector2: return Vector2(cx + u * (lw - 0.9), cz + v * (lh - 0.9)) if q.f == "reta" else Vector2(cx + u * lw * 0.52, cz + v * lh * 0.52)
			if Vector2i(a, b) == Vector2i.ZERO: pass
			elif q.uso == "tumba": for i in int(q.w / 3): for m in [-1, 1]: var v: Vector2 = bd.call((i + 0.5) / int(q.w / 3) * 1.5 - 0.75, m * 0.7); poe.call("pronto:tumulo", v.x, v.y, 0.0 if m < 0 else 180.0)
			elif q.uso == "deposito": for i in 7: var v: Vector2 = bd.call([-1, 1][i % 2] * r.randf_range(0.75, 1), r.randf_range(-1, 1)); poe.call(["pronto:barril", "pronto:caixa"][r.randi() % 2], v.x, v.y, r.randf() * 90, 0.9)
			elif q.uso == "altar": poe.call("pronto:altar", cx, cz); for m in [[-1, -1], [1, -1], [-1, 1], [1, 1]]: var v: Vector2 = bd.call(m[0] * 0.8, m[1] * 0.8); poe.call("pronto:coluna", v.x, v.y)
			elif q.uso == "biblioteca": for i in int(q.w / 2): var v: Vector2 = bd.call((i + 0.5) / int(q.w / 2) * 2 - 1, -1.0); poe.call("pronto:estante", v.x, v.y)
			elif q.uso == "tesouro": for i in 4: var v: Vector2 = bd.call(r.randf_range(-0.4, 0.4), r.randf_range(-0.4, 0.4)); poe.call(["pronto:bau", "pronto:moeda", "pronto:moeda", "pronto:moeda"][i], v.x, v.y, r.randf() * 360)
			elif q.uso == "prisao": for i in 3: var v: Vector2 = bd.call(r.randf_range(-0.9, 0.9), [-1, 1][i % 2]); poe.call(["pronto:teia", "pronto:barril", "pronto:caixa"][i], v.x, v.y)
			elif q.uso == "fogueira":
				poe.call("pronto:fogueira", cx, cz)
				if aq.has_point(Vector2(cx, cz)): s.luzes.append(Vector3(cx, 0.9, cz))
			if r.randf() < 0.7: for m in [-1, 1]: var v: Vector2 = bd.call(m * 0.98, -0.98); poe.call("pronto:braseiro", v.x, v.y); if aq.has_point(v): s.luzes.append(Vector3(v.x, 1.3, v.y))
func _fazer_ilha(k: Vector2i, s: Dictionary) -> void:
	var i := ilha(k.x, k.y); if not i.tem: return
	var seg := 44; var an := 11; var v := PackedVector3Array(); var no := PackedVector3Array(); var c := PackedColorArray(); var c0 := PackedByteArray(); var ix := PackedInt32Array(); var b: Dictionary = Bioma.BIOMAS[i.bio]; var o := Vector3(i.x, 0, i.z)
	for a in an + 1:
		for g in seg:
			var an_ := TAU * g / seg; var r := _borda_ilha(i, an_) * pow(float(a) / an, 0.8); var x: float = i.x + cos(an_) * r; var z: float = i.z + sin(an_) * r; var h := _topo(i, x, z); v.append(Vector3(x, h, z) - o); no.append(Vector3(h - _topo(i, x + 1, z), 1.0, h - _topo(i, x, z + 1)).normalized() if a < an else Vector3.UP)
			var w := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0]); var lm: float = 0.82 - b.mix * 0.62; var mn := smoothstep(lm - 0.13, lm + 0.13, 0.5 + _n1.get_noise_2d(x * 2.3, z * 2.3) * 0.5); w[b.a] += 1.0 - mn; w[b.b] += mn; if a == an: _so(w, 6, 0.8)
			c.append(Color(w[0], w[1], w[2], w[3])); for j in 4: c0.append(int(clampf(w[4 + j], 0, 1) * 255))
	for a in an: for g in seg: var p := a * seg + g; var q := a * seg + (g + 1) % seg; ix.append_array([p, p + seg, q, q, p + seg, q + seg])
	s.merge({"v": v, "n": no, "c": c, "c0": c0, "ix": ix, "mi": 0.0, "ma": 20.0, "o": o})
	# o lado de baixo: pedra que afina até a ponta
	var bv := PackedVector3Array(); var bn := PackedVector3Array(); var bc := PackedColorArray(); var bi := PackedInt32Array(); var nb := 9
	for a in nb + 1:
		for g in seg: var an_ := TAU * g / seg; var u := float(a) / nb; var rr := _borda_ilha(i, an_) * pow(1.0 - u, 0.62) * (1.0 + 0.16 * sin(an_ * 5.0 + i.s + u * 7.0) * sin(u * PI) + 0.10 * sin(an_ * 9.0 - u * 9.0 + i.a) * sin(u * PI)); var y: float = -i.fundo * pow(u, 1.25) * (1.0 + 0.16 * sin(an_ * 3.0 + i.b) + 0.1 * sin(an_ * 8.0 + i.a)); var h: float = _topo(i, i.x + cos(an_) * rr, i.z + sin(an_) * rr) if a == 0 else float(i.y); bv.append(Vector3(cos(an_) * rr, h + y, sin(an_) * rr)); var f := 1.0 - 0.45 * u; bc.append(Color(f, f * 0.95, f * 0.9))
	bn.resize(bv.size())
	for a in nb: for g in seg: var p := a * seg + g; var q := a * seg + (g + 1) % seg; bi.append_array([p, p + seg, q, q, p + seg, q + seg])
	for t in range(0, bi.size(), 3): var nn := (bv[bi[t + 2]] - bv[bi[t]]).cross(bv[bi[t + 1]] - bv[bi[t]]); for j in 3: bn[bi[t + j]] += nn
	for t in bn.size(): bn[t] = bn[t].normalized()
	s.baixo = [bv, bn, bc, bi]; var ar: float = PI * i.r * i.r / (LADO * LADO); var io := 0; var mt: float = Dados.cfg.get("mato", 0.6)
	for ob in b.obj:
		io += 1; var mato: bool = ob[3] == "m"; var r := RandomNumberGenerator.new(); r.seed = hash([i.s, io]); var qn: float = ob[1] * ar * (_cabe(d.plantas, densidade()) if ob[3] == "p" else _cabe(d.pedras, densidade()) if ob[3] == "r" else _cabe(d.mato, mt)); var qt := int(qn) + int(r.randf() < qn - int(qn))
		for j in mini(qt, 900):
			var an_ := r.randf() * TAU; var rr := _borda_ilha(i, an_) * sqrt(r.randf()) * 0.93; var x: float = i.x + cos(an_) * rr; var z: float = i.z + sin(an_) * rr; var t: float = ob[2] * r.randf_range(0.75, 1.3); var g := r.randf() * TAU; if Vector2(x, z).length() < (2.0 if mato else 14.0): continue
			s.obj.get_or_add(ob[0], []).append(Transform3D(Basis(Vector3.UP, g).scaled(Vector3.ONE * t), Vector3(x, _topo(i, x, z) - 0.08, z)))
	var r2 := Plantas._rng([i.s, "r"]); if r2.randf() < 0.28 * d.ruinas and i.r > 20.0 and (i.x != 0.0 or i.z != 0.0): s.obj.get_or_add(["ruina1", "ruina3", "menir", "arco"][r2.randi() % 4], []).append(Transform3D(Basis(Vector3.UP, r2.randf() * TAU), Vector3(i.x, _topo(i, i.x, i.z) - 0.15, i.z)))

static func _malha_chao(x: Dictionary) -> ArrayMesh:
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = x.v; ar[Mesh.ARRAY_NORMAL] = x.n; ar[Mesh.ARRAY_COLOR] = x.c; ar[Mesh.ARRAY_CUSTOM0] = x.c0; ar[Mesh.ARRAY_INDEX] = x.ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); return m
func _mostrar(x: Dictionary) -> void:
	if _ped.has(x.k): _tirar(x.k)
	if Vector2(x.k - _centro).length() > raio() + int(Dados.cfg.get("arvores_longe", 0)) + 2.0 and forma() != "ilhas": return
	var g := Node3D.new(); var o: Vector3 = x.get("o", Vector3(x.k.x * LADO, 0, x.k.y * LADO)); g.position = o; g.set_meta("so_obj", x.so); g.set_meta("ps", x.ps); add_child(g); _ped[x.k] = g; _obj[x.k] = x.obj; _casas[x.k] = x.casas; _portoes[x.k] = x.get("portoes", []); _portas_suja = true; for c in x.casas: if c.has("pl"): _anota_casa(c)
	_luzes[x.k] = x.luzes
	if x.has("v"):
		var n := MeshInstance3D.new(); n.mesh = _malha_chao(x); n.material_override = chao; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if x.ma - x.mi > 8.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.add_child(n); if forma() != "ilhas": _marca(x.k, true)
	if x.has("baixo"): var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = x.baixo[0]; ar[Mesh.ARRAY_NORMAL] = x.baixo[1]; ar[Mesh.ARRAY_COLOR] = x.baixo[2]; ar[Mesh.ARRAY_INDEX] = x.baixo[3]; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); var n := MeshInstance3D.new(); n.mesh = m; n.material_override = Recursos.mat("penhasco_ilha"); g.add_child(n)
	if x.get("cv") != null and not x.cv.vazia(): var n := MeshInstance3D.new(); n.mesh = x.cv.malha(); n.material_override = obra; n.position = -o; g.add_child(n)
	if x.has("ob"): var n := MeshInstance3D.new(); n.mesh = x.ob.malha(); n.material_override = obra; n.position = -o; g.add_child(n); if cova: _marca(x.k, true)
	for nm in x.obj:
		var l: Array = x.obj[nm]; var me := Recursos.malha(nm); if me == null or l.is_empty(): continue
		var mato: bool = nm in MATO; var perto := 78.0 if mato else 74.0; var aj := Recursos.ajuste(nm); var cs: Array = x.get("cores", {}).get(nm, VERDES if nm.begins_with("arvore") or nm == "moita" or mato else ["ffffff"]); var mm := _multi(me, l, o, aj, cs)
		var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if mato or Cenario.leve() else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if mato: i.visibility_range_end = perto; i.visibility_range_end_margin = 10.0
		elif nm.begins_with("pronto:"): i.visibility_range_end = 60.0 if Cenario.leve() else 110.0
		elif LONGE.has(nm) and forma() != "ilhas":      # de longe a mesma árvore com poucas folhas
			var i2 := MultiMeshInstance3D.new(); i2.multimesh = _multi(Recursos.malha(LONGE[nm]), l, o, aj, cs); i2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if x.so else i.cast_shadow; var lim := 46.0 if Cenario.leve() else 80.0 if int(Dados.cfg.nivel) < 2 else 130.0; i2.visibility_range_begin = lim; i.visibility_range_end = lim; g.add_child(i2)
		if not (x.so and LONGE.has(nm)): g.add_child(i)
		else: i.queue_free()
		if x.so and LONGE.has(nm): g.get_child(-1).visibility_range_begin = 0.0
	if not x.casas.is_empty(): chao_mudou.emit(Rect2(o.x, o.z, LADO, LADO))
	cresceu.emit()
static func _multi(me: Mesh, l: Array, o: Vector3, aj: Transform3D, cs: Array) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = me; mm.instance_count = l.size(); var n := cs.size()
	for i in l.size(): var t: Transform3D = l[i]; t.origin -= o; mm.set_instance_transform(i, t * aj); var f := 0.84 + 0.30 * fposmod(l[i].origin.x * 7.3, 1.0); var c := Color(cs[int(absf(l[i].origin.z * 3.7)) % n]).srgb_to_linear(); mm.set_instance_color(i, Color(c.r * f, c.g * f, c.b * f))
	return mm

# ---------------------------------------------------------------- Horizonte: uma malha que fica mais larga quanto mais longe
var _hz_t := -1; var _hz_de := Vector2.INF; var _hz_novo := {}
func _horizonte() -> void:
	if forma() != "" and forma() != "caverna" or tipo.bio == "mar" or alcance() <= raio() * LADO + 20.0: return
	if forma() == "caverna" and alcance() > 900.0: pass
	var v := Vector2(_onde.x, _onde.z); if _hz_t >= 0 or _hz_de != Vector2.INF and v.distance_to(_hz_de) < maxf(60.0, raio() * LADO * 0.45): return
	_hz_de = v; _hz_t = WorkerThreadPool.add_task(_fazer_hz.bind(v, alcance() * 1.12, clampi(int(Dados.cfg.get("nivel", 1)) * 32 + 64, 64, 128) if float(Dados.cfg.get("visao", 400.0)) > 200.0 else 40), false, "horizonte")
func _fazer_hz(c: Vector2, al: float, n: int) -> void:
	var p := PackedFloat32Array(); for i in n + 1: var u := float(i) / n * 2.0 - 1.0; p.append(signf(u) * (absf(u) * 0.22 + 0.78 * pow(absf(u), 2.3)) * al)
	var v := PackedVector3Array(); var no := PackedVector3Array(); var co := PackedColorArray(); var c0 := PackedByteArray(); var ix := PackedInt32Array(); var h := PackedFloat32Array(); var qs := []
	for b in n + 1: for a in n + 1: var x := c.x + p[a]; var z := c.y + p[b]; var q := quadra(x, z); qs.append(q); h.append(_altura(x, z, q))
	for b in n + 1:
		for a in n + 1:
			var i := b * (n + 1) + a; var x := c.x + p[a]; var z := c.y + p[b]; v.append(Vector3(x, h[i] - 0.35, z)); var a0 := maxi(a - 1, 0); var a1 := mini(a + 1, n); var b0 := maxi(b - 1, 0); var b1 := mini(b + 1, n); var nn := Vector3(-(h[b * (n + 1) + a1] - h[b * (n + 1) + a0]) / (p[a1] - p[a0]), 1.0, -(h[b1 * (n + 1) + a] - h[b0 * (n + 1) + a]) / (p[b1] - p[b0])).normalized(); no.append(nn)
			var w := _pesos(x, z, h[i], nn.y, qs[i], []); co.append(Color(w[0], w[1], w[2], w[3])); for j in 4: c0.append(int(clampf(w[4 + j], 0, 1) * 255.0))
	for b in n: for a in n: var i := b * (n + 1) + a; ix.append_array([i, i + 1, i + n + 2, i, i + n + 2, i + n + 1])
	var casas := []; if int(Dados.cfg.get("nivel", 1)) > 0 or carta:
		for s in lugares_perto(c, al): for k in planta(s).casas: casas.append([s.x + k.x, s.h if s.t != "burgo" else _altura0(s.x + k.x, s.z + k.z, quadra(s.x + k.x, s.z + k.z)) - 0.2, s.z + k.z, k.g, k.w, k.l, 3.0 * k.an, k.teto])
		if carta: for s in lugares_perto(c, al): for m in planta(s).muros: if m.has("a"): var me: Vector2 = (m.a + m.b) / 2.0 + Vector2(s.x, s.z); var dr: Vector2 = m.b - m.a; casas.append([me.x, maxf(nivel(), _altura(me.x, me.y, quadra(me.x, me.y))), me.y, rad_to_deg(-dr.angle()) + 90.0, m.e, dr.length(), m.h / 1.25, "8a8884"])
	_trava.lock(); _hz_novo = {"v": v, "n": no, "c": co, "c0": c0, "ix": ix, "casas": casas, "vez": _vez}; _trava.unlock()
func lugares_perto(c: Vector2, al: float) -> Array:
	var s := []
	if carta:
		for x in carta.lugares: if Vector2(x.x, x.z).distance_to(c / carta.esc) < al / carta.esc: s.append(_da_carta(x))
	elif _cid() > 0.05 or tipo.has("origem"): var l := _malha_cid(); var i0 := roundi(c.x / l); var j0 := roundi(c.y / l); var r := clampi(ceili(al / l), 1, 3); for i in range(i0 - r, i0 + r + 1): for j in range(j0 - r, j0 + r + 1): var y := _lugar(i, j); if not y.is_empty() and Vector2(y.x, y.z).distance_to(c) < al: s.append(y)
	return s
func _mostrar_hz() -> void:
	if _hz_novo.is_empty() or _hz_novo.vez != _vez: return
	_hz.mesh = _malha_chao(_hz_novo); var l: Array = _hz_novo.casas; _hz_novo = {}; if l.is_empty(): _cl.multimesh = null; return
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = _casinha(); mm.instance_count = l.size()
	for i in l.size(): var c: Array = l[i]; mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, deg_to_rad(c[3])) * Basis.from_scale(Vector3(c[4], c[6], c[5])), Vector3(c[0], c[1], c[2]))); mm.set_instance_color(i, Color(c[7]).srgb_to_linear() * 1.5)
	_cl.multimesh = mm
static var _cs: ArrayMesh
static func _casinha() -> ArrayMesh:
	if _cs: return _cs
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); var f := func(ps: Array, u: float): var n: Vector3 = (ps[1] - ps[0]).cross(ps[2] - ps[0]).normalized(); for i in ([0, 2, 1, 0, 3, 2] if ps.size() == 4 else [0, 2, 1]): t.set_normal(n); t.set_uv(Vector2(u, 0)); t.add_vertex(ps[i])
	var a := 0.5; for k in 4: var b := Basis(Vector3.UP, PI / 2 * k); f.call([b * Vector3(-a, -0.3, a), b * Vector3(a, -0.3, a), b * Vector3(a, 1, a), b * Vector3(-a, 1, a)], 0.0)
	f.call([Vector3(0.58, 0.9, 0.56), Vector3(0.58, 0.9, -0.56), Vector3(0, 1.8, -0.56), Vector3(0, 1.8, 0.56)], 1.0); f.call([Vector3(-0.58, 0.9, -0.56), Vector3(-0.58, 0.9, 0.56), Vector3(0, 1.8, 0.56), Vector3(0, 1.8, -0.56)], 1.0); f.call([Vector3(-a, 1, a), Vector3(a, 1, a), Vector3(0, 1.8, a)], 0.0); f.call([Vector3(a, 1, -a), Vector3(-a, 1, -a), Vector3(0, 1.8, -a)], 0.0)
	_cs = t.commit(); return _cs

# ---------------------------------------------------------------- Postes e fogueiras: só as luzes mais perto existem de verdade
var _tl := 0.0
func _lampadas(dt: float) -> void:
	_tl -= dt; if _tl > 0.0: return
	_tl = 0.4; var n := int(Dados.cfg.get("lampadas", 6)); var l := []
	if noite > 0.05 or cova or forma() == "caverna": for k in _luzes: for v in _luzes[k]: var q := Vector2(v.x - _onde.x, v.z - _onde.z).length_squared(); if q < 3600.0: l.append([q, v])
	l.sort_custom(func(a, b): return a[0] < b[0]); n = mini(n, l.size())
	while _lamp.size() < n: var o := OmniLight3D.new(); o.omni_range = 11.0; o.omni_attenuation = 1.3; o.light_color = Color("ffb45e"); o.light_specular = 0.2; add_child(o); _lamp.append(o)
	for i in _lamp.size(): _lamp[i].visible = i < n; if i < n: _lamp[i].position = l[i][1]; _lamp[i].light_energy = 2.6 * (1.0 if cova else noite)

# ---------------------------------------------------------------- O que está debaixo do mouse
# Procura árvore, pedra, ruína ou casa no caminho do raio. {t: "obj"|"casa", nome, x, z, r, y, h, ...} ou {}.
func acha(de: Vector3, dir: Vector3, ate: float) -> Dictionary:
	var m := {}; var md := ate; var base := de + dir * ate; var ls := _lado_k()
	for k in _obj:
		var cc := Vector2((k.x + 0.5) * ls, (k.y + 0.5) * ls); if forma() == "ilhas": cc -= Vector2.ONE * ls / 2
		if Geometry2D.get_closest_point_to_segment(cc, Vector2(de.x, de.z), Vector2(base.x, base.z)).distance_to(cc) > ls: continue
		for nm in _obj[k]:
			if nm in MATO: continue
			var me := Recursos.malha(nm); if me == null: continue
			var cx := me.get_aabb(); var aj := Recursos.ajuste(nm); var b2 := aj * cx; var fino = nm.begins_with("arvore") or nm.begins_with("pinheiro") or nm in ["seca", "palmeira"]
			if fino: b2 = AABB(Vector3(-0.9, 0, -0.9), Vector3(1.8, b2.end.y, 1.8))
			for t in _obj[k][nm]:
				if t.origin.distance_squared_to(de) > (md + 20.0) * (md + 20.0): continue
				var iv: Transform3D = t.affine_inverse(); var a: Vector3 = iv * de; var h = b2.intersects_segment(a, iv * (de + dir * md)); if h: var dd: float = (t * (h as Vector3)).distance_to(de); if dd < md: md = dd; m = {"t": "obj", "nome": nm, "x": t.origin.x, "z": t.origin.z, "y": t.origin.y, "r": clampf(maxf(b2.size.x, b2.size.z) * t.basis.get_scale().x * 0.5, 0.5, 6.0), "h": b2.end.y * t.basis.get_scale().y, "tr": t}
		for c in _casas.get(k, []):
			var t := Transform3D(Basis(Vector3.UP, deg_to_rad(c.g)), Vector3(c.x, c.y, c.z)); var hh: float = c.get("h", 3.2 * c.an + minf(c.w, c.l) * 0.5) if c.fechado else float(c.pl.ys[int(c.corte)]) if c.has("pl") else 3.0; var b := AABB(Vector3(-c.w / 2, -0.2, -c.l / 2), Vector3(c.w, hh, c.l)); var iv := t.affine_inverse(); var h = b.intersects_segment(iv * de, iv * (de + dir * md))
			if h: var dd: float = (t * (h as Vector3)).distance_to(de); if dd < md: md = dd; m = {"t": "casa", "nome": c.uso, "x": c.x, "z": c.z, "y": c.y, "r": Vector2(c.w, c.l).length() * 0.5, "h": hh, "ch": c.ch, "fechado": c.fechado, "w": c.w, "l": c.l, "g": c.g, "an": c.get("an", 1), "corte": c.get("corte", 0 if c.fechado else 1)}
	return m
# ---------------------------------------------------------------- O mapa visto de cima, em telhas que se guardam: nível n = 2^n metros por ponto.
# A cor da telha é o chão; a transparência traz a luz do relevo e as curvas de nível (metade = plano). Quem junta as duas é o shader de Mapa: assim o relevo liga e desliga sem refazer nada.
const TEL := 64
const VAZIA := {"s": [], "l": []}
const PISOS := ["86a253", "aba265", "5f7642", "eef3f9", "e0c890", "4e4647", "8f7452", "a39d92"]
const MATAS := {"floresta": 0.85, "taiga": 0.75, "pantano": 0.5, "montanha": 0.34, "faeria": 0.5, "campo": 0.10, "ilhas": 0.22, "tundra": 0.05, "sombras": 0.22, "ermo": 0.05, "avernus": 0.0}
var _tel := {}                   # telha -> [textura, velha?, quadro em que foi usada]
var _tel_fila := []; var _tel_t := []; var _tel_pronta := []; var _tel_lixo := []; signal telha_nova
var _tel_dono := {}; var _tel_quer := {}; var _tel_uso := {}; var _tel_vem := {}; var _tel_vez := -1      # o que cada mapa aberto espera, o que ele está mostrando, e o que já está sendo feito
func telha_de(n: int, i: int, j: int) -> Texture2D: var q = _tel.get(Vector3i(n, i, j)); return q[0] if q is Array else null      # só se já existe
func telha_boa(k: Vector3i) -> bool: var q = _tel.get(k); return q is Array and not q[1]
# Um mapa diz o que quer, do mais ao menos urgente, e o que pôs na tela. O pedido novo substitui o anterior: ninguém espera por telha que já saiu da vista.
func mapa_pede(quem: String, dono: int, quer: Array, uso: Dictionary) -> void:
	_tel_dono[quem] = dono; _tel_quer[quem] = quer; _tel_uso[quem] = uso; var t := Engine.get_process_frames()
	for k in uso: if _tel.has(k): _tel[k][2] = t
func mapa_larga(quem: String, dono: int) -> void: if _tel_dono.get(quem, 0) == dono: _tel_quer.erase(quem); _tel_uso.erase(quem)
func cor_agua() -> Color: return {1: Color("4b93bd"), 2: Color("ff7a24"), 3: Color("b4d2e4")}.get(int(tipo.agua) if tipo.get("agua") != null else 1, Color("4b93bd"))
# Estradas e rios que passam pela área: [pontos, largura em metros, tipo, caixa, versões já enxutas para cada zoom].
var _ln := {}; var _ln_c := []; var _ln_ch := ""
static func _volta(q: PackedVector2Array) -> Rect2:
	var r := Rect2(q[0], Vector2(0.1, 0.1))
	for v in q: r = r.expand(v)
	return r
func linhas_mapa(a: Rect2) -> Array:
	var r := []
	if carta:
		var ch := "%d|%d|%d|%s" % [_vez, carta.get_instance_id(), carta.linhas.size(), carta.esc]
		if ch != _ln_ch:
			_ln_ch = ch; _ln_c = []
			for l in carta.linhas:
				var q := PackedVector2Array(); for k in range(0, l.p.size() - 1, 2): q.append(Vector2(l.p[k], l.p[k + 1]) * carta.esc)
				if q.size() > 1: _ln_c.append([q, float(l.l), l.t, _volta(q).grow(l.l), {}])
		for x in _ln_c: if x[3].intersects(a): r.append(x)
	elif ligado and forma() == "" and d.trilhas and (_cid() > 0.05 or tipo.has("origem")):
		var l := _malha_cid(); if a.size.x / l > 24.0: return r
		if _ln.size() > 3000: _ln = {}
		for i in range(floori(a.position.x / l) - 1, ceili(a.end.x / l) + 1):
			for j in range(floori(a.position.y / l) - 1, ceili(a.end.y / l) + 1):
				var k := Vector3i(i, j, _vez); if not _ln.has(k): _ln[k] = _ln_quadra(i, j)
				for x in _ln[k]: if x[3].intersects(a): r.append(x)
	return r
func _ln_quadra(i: int, j: int) -> Array:
	var r := []; var s := _lugar(i, j); if s.is_empty(): return r
	for o in [Vector2i(1, 0), Vector2i(0, 1)]:
		var v := _lugar(i + o.x, j + o.y); if v.is_empty(): continue
		var q := PackedVector2Array(); var e := _estrada(s, v); for m in range(0, e.size() - 1, 2): q.append(Vector2(e[m], e[m + 1]))
		r.append([q, 2.6, "estrada", _volta(q), {}])
	return r
# A linha só com os pontos que fazem diferença neste zoom.
static func enxuta(x: Array, zo: float) -> PackedVector2Array:
	var b := floori(log(zo) / log(2.0)); var c: Dictionary = x[4]
	if not c.has(b):
		var de: PackedVector2Array = x[0]; var q := PackedVector2Array([de[0]]); var mi := 1.6 / pow(2.0, b + 1)
		for k in range(1, de.size()): if k == de.size() - 1 or de[k].distance_to(q[q.size() - 1]) > mi: q.append(de[k])
		c[b] = q
	return c[b]
func _tel_suja(a: Rect2) -> void:
	_ln_ch = ""; for k in _tel: var l := TEL * pow(2.0, k.x); if a.intersects(Rect2(k.y * l, k.z * l, l, l)): _tel[k][1] = true
	_trava.lock(); var ps := _tel_pronta; _tel_pronta = []; _trava.unlock()      # o que ficou pronto com o chão de antes não vale mais
	for x in ps: _tel_vem.erase(x[0])
	telha_nova.emit()
func _tel_passo() -> void:
	if _tel_vez != _vez: _tel_vez = _vez; _tel_vem = {}      # o mundo é outro
	for t in _tel_t.duplicate(): if WorkerThreadPool.is_task_completed(t): WorkerThreadPool.wait_for_task_completion(t); _tel_t.erase(t)
	var nc := OS.get_processor_count(); var lim := 4 if nc <= 4 else 12
	_trava.lock(); var ps := _tel_pronta.slice(0, lim); _tel_pronta = _tel_pronta.slice(lim); _trava.unlock()
	for x in ps:      # a mesma textura se atualiza: trocar por outra deixaria um quadrado branco até o mapa se redesenhar
		_tel_vem.erase(x[0])
		if _tel.has(x[0]): _tel[x[0]][0].update(x[1]); _tel[x[0]][1] = false
		else: _tel[x[0]] = [ImageTexture.create_from_image(x[1]), false, Engine.get_process_frames()]
	if not ps.is_empty(): telha_nova.emit()
	var teto := 500 if nc <= 4 or Cenario.leve() else 1400      # 16 KB cada uma
	if _tel.size() > teto: _tel_poda(teto)
	var ocupado := not _faz.is_empty() or not _fila.is_empty(); var mx := clampi(nc - 2, 1, 6)      # o chão de verdade vem antes do desenho dele
	if ocupado: mx = 1 if nc <= 6 else 2
	while _tel_t.size() < mx:
		var l := []
		for volta in 2:
			var k = _tel_proxima(); if k == null: break
			l.append(k); _tel_vem[k] = true
		if l.is_empty(): return
		_estampa()
		_tel_t.append(WorkerThreadPool.add_task(_tel_faz.bind(l), false, "mapa"))
func _tel_proxima():
	for quem in ["mapa", "mini"]:
		var l: Array = _tel_quer.get(quem, [])
		while not l.is_empty():
			var k: Vector3i = l.pop_front(); if not _tel_vem.has(k) and not telha_boa(k): return k
	return null
# As que ninguém usa há mais tempo saem primeiro; as que estão na tela ficam.
func _tel_poda(teto: int) -> void:
	var us := {}; for q in _tel_uso.values(): us.merge(q)
	var l := _tel.keys().filter(func(k): return not us.has(k)); l.sort_custom(func(a, b): return _tel[a][2] < _tel[b][2])
	for k in l.slice(0, _tel.size() - teto * 3 / 4): _tel.erase(k)
func _tel_faz(l: Array) -> void:
	for k in l: var i := _tel_imagem(k); _trava.lock(); _tel_pronta.append([k, i]); _trava.unlock()

# ---- O desenho de uma telha. Roda fora da tela principal: só faz contas.
# Copas de árvore e grão do papel, 128 por 128 que se repetem sem emenda: [claridade da copa, a partir de quanta mata ela aparece (0 = nada), grão].
static var _est := PackedByteArray()
static func _estampa() -> void:
	if not _est.is_empty(): return
	var b := PackedByteArray(); b.resize(128 * 128 * 3); b.fill(0); var r := RandomNumberGenerator.new(); r.seed = 77
	for i in 128 * 128: b[i * 3 + 2] = 112 + r.randi() % 33
	for k in 2500:
		var x := r.randi() % 128; var y := r.randi() % 128; var t := 4 + r.randi() % 246; var q := r.randf_range(1.3, 2.6)
		for j in range(-3, 4):
			for i in range(-3, 4):
				if Vector2(i, j).length() > q: continue
				var o := (posmod(y + j, 128) * 128 + posmod(x + i, 128)) * 3; b[o] = int(clampf(0.5 - float(i + j) / q * 0.34, 0.0, 1.0) * 255.0); b[o + 1] = t
	_est = b
# Alturas e cores são lidas em poucos pontos e esticadas pelo próprio Image, que é rápido; só a luz é feita ponto a ponto.
func _tel_imagem(k: Vector3i) -> Image:
	var m := pow(2.0, k.x); var x0 := k.y * TEL * m; var z0 := k.z * TEL * m; var fo := forma()
	if cova: return _tel_cova(k, m, x0, z0)
	if fo == "ilhas": return _tel_ilhas(k, m, x0, z0)
	if fo == "astral": return _tel_astral(k, m, x0, z0)
	var es := _est; var usa := m < 24.0; var ps := 4 if m <= 0.5 else 2 if m <= 2.0 else 1; var gn := TEL / ps + 2; var n := TEL + 2 * ps; var hs := PackedFloat32Array(); hs.resize(gn * gn); var o := 0
	for j in gn:
		var z := z0 + (j - 0.5) * ps * m
		for i in gn: var x := x0 + (i - 0.5) * ps * m; hs[o] = _altura(x, z, quadra(x, z) if usa else VAZIA); o += 1
	if ps > 1: hs = _esticada(Image.create_from_data(gn, gn, false, Image.FORMAT_RF, hs.to_byte_array()), n).to_float32_array()
	var pis := []; var tons: Dictionary = tipo.get("tons", {})
	for t in 8: var c := Color(PISOS[t]); pis.append(c * Color(tons[t]) if tons.has(t) else c)
	if tipo.has("cam"): pis[0] = Color("5cae94")
	var cp := 4 if m < 8.0 else 2; var gc := TEL / cp + 2; var nc := TEL + 2 * cp; var cs := PackedByteArray(); cs.resize(gc * gc * 4); o = 0
	for j in gc:
		var z := z0 + (j - 0.5) * cp * m; var lh := clampi(int((j - 0.5) * cp) + ps, 0, n - 1) * n
		for i in gc:
			var x := x0 + (i - 0.5) * cp * m; var c := _cor_chao(x, z, hs[lh + clampi(int((i - 0.5) * cp) + ps, 0, n - 1)], m, quadra(x, z) if usa else VAZIA, pis)
			cs[o] = c.r8; cs[o + 1] = c.g8; cs[o + 2] = c.b8; cs[o + 3] = c.a8; o += 4
	cs = _esticada(Image.create_from_data(gc, gc, false, Image.FORMAT_RGBA8, cs), nc)
	var ag := int(tipo.agua) if tipo.agua != null else 0; var nv := nivel(); var rasa: Color = [Color.BLACK, Color("86c6d2"), Color("ffb548"), Color("d4e8f2")][ag]; var funda: Color = [Color.BLACK, Color("1f5a86"), Color("d8481a"), Color("8fb8d2")][ag]; var beira: Color = [Color.BLACK, Color("eef8fa"), Color("ffe08a"), Color("f6fbff")][ag]; var praia: Color = [Color.BLACK, Color("e6d3a0"), Color("2c2224"), Color("eef4f8")][ag]
	var ro := Color(tipo.get("rocha", "ffffff")) * Color("978f84"); var cav := fo == "caverna"; var d2 := maxi(1, ps / 2); var inv := 1.0 / (2.0 * d2 * m); var ex := 1.5 * pow(maxf(1.0, m), 0.28); var eq := 2.0 if m < 1.0 else 5.0 if m < 4.0 else 10.0 if m < 10.0 else 25.0 if m < 40.0 else 50.0 if m < 150.0 else 100.0
	var b := PackedByteArray(); b.resize(TEL * TEL * 4); o = 0; var fora := carta != null and not carta.area().grow(-m).encloses(Rect2(x0, z0, TEL * m, TEL * m))
	for j in TEL:
		var lh := (j + ps) * n + ps; var lc := (j + cp) * nc + cp; var le := ((j + (k.z & 1) * TEL) * 128 + (k.y & 1) * TEL) * 3
		for i in TEL:
			if fora and not carta.dentro(x0 + (i + 0.5) * m, z0 + (j + 0.5) * m): b[o] = 27; b[o + 1] = 30; b[o + 2] = 38; b[o + 3] = 127; o += 4; continue
			var q := lh + i; var h := hs[q]; var gx := (hs[q + d2] - hs[q - d2]) * inv; var gz := (hs[q + d2 * n] - hs[q - d2 * n]) * inv; var sl := sqrt(gx * gx + gz * gz); var sm := sl * m; var f := 1.0
			q = (lc + i) * 4; var r := float(cs[q]); var g := float(cs[q + 1]); var v := float(cs[q + 2]); var t := 0.0
			if ag != 0 and h < nv:
				t = 1.0 - exp((h - nv) * 0.17); r = lerpf(rasa.r, funda.r, t) * 255.0; g = lerpf(rasa.g, funda.g, t) * 255.0; v = lerpf(rasa.b, funda.b, t) * 255.0
				if sm > 0.0001: t = 1.7 - (nv - h) / sm; if t > 0.0: t = minf(t, 1.0) * 0.55; r = lerpf(r, beira.r8, t); g = lerpf(g, beira.g8, t); v = lerpf(v, beira.b8, t)
				t = (es[le + i * 3 + 2] - 128) * 0.12; r += t; g += t; v += t
			else:
				if sl > 0.42: t = minf((sl - 0.42) * 1.5, 0.78); r = lerpf(r, ro.r8, t); g = lerpf(g, ro.g8, t); v = lerpf(v, ro.b8, t)
				if ag != 0 and h < nv + 7.0: t = 3.0 - (h - nv) / maxf(sm, 0.02); if t > 0.0: t = minf(t * 0.5, 0.88); r = lerpf(r, praia.r8, t); g = lerpf(g, praia.g8, t); v = lerpf(v, praia.b8, t)
				q = le + i * 3; var co := es[q + 1]
				if co > 0 and cs[(lc + i) * 4 + 3] >= co and sl < 0.85: t = 0.60 + es[q] * 0.0024; r *= 0.60 * t; g *= 0.72 * t; v *= 0.58 * t
				else: t = 1.0 + (es[q + 2] - 128) * 0.0022; r *= t; g *= t; v *= t
				if cav and h > 2.0: t = lerpf(1.0, 0.34, clampf((h - 2.0) * 0.25, 0.0, 1.0)); r *= t; g *= t; v *= t
				var sx := gx * ex; var sz := gz * ex; f = maxf(0.30, 0.36 + 0.64 * (1.0 + 0.7071 * (sx + sz)) / sqrt(1.0 + sx * sx + sz * sz))      # luz de noroeste
				if sl > 0.003 and eq > 3.5 * sm:
					var u := h / eq; var ui := roundf(u); t = 1.3 - absf(u - ui) * eq / sm
					if t > 0.0: f *= 1.0 - minf(t, 1.0) * minf((eq / sm - 3.5) * 0.25, 1.0) * (0.40 if int(ui) % 5 == 0 else 0.20)
			b[o] = clampi(int(r), 0, 255); b[o + 1] = clampi(int(g), 0, 255); b[o + 2] = clampi(int(v), 0, 255); b[o + 3] = clampi(int(f * 127.0), 1, 255); o += 4
	if usa: b = _tel_lugares(b, m, x0, z0)
	return Image.create_from_data(TEL, TEL, false, Image.FORMAT_RGBA8, b)
static func _esticada(i: Image, n: int) -> PackedByteArray: i.resize(n, n, Image.INTERPOLATE_BILINEAR); return i.get_data()
# A cor do chão num ponto; a transparência é quanta mata há ali.
func _cor_chao(x: float, z: float, h: float, m: float, q: Dictionary, pis: Array) -> Color:
	var nb := bioma(x, z, h); var bi: Dictionary = Bioma.BIOMAS[nb]; var me: Color = pis[bi.a].lerp(pis[bi.b], 0.3 * bi.mix + 0.05); var c := me; var ma: float = MATAS.get(nb, 0.0)
	if m < 8.0:
		var w := _pesos(x, z, h, 1.0, q, []); c = Color(0, 0, 0)
		for t in 8: if w[t] > 0.0: c += pis[t] * w[t]
		c = c.lerp(me, clampf(m / 12.0, 0.1, 0.6)); ma *= clampf(1.0 - w[7] * 2.0 - (w[4] if bi.a != 4 else 0.0), 0.0, 1.0)
	else: var tp: Array = tipo.get("topo", [900.0, 999.0]); c = c.lerp(pis[3], smoothstep(tp[0], tp[1], h)); ma *= 1.0 - 0.8 * smoothstep(tp[0], tp[1], h) if tp[0] > 0.0 else 1.0
	if carta: ma = clampf(maxf(ma, 0.12) * carta.matas(x, z) * 1.1, 0.0, 1.0)
	if ma > 0.0:
		ma *= clampf(0.75 + _n1.get_noise_2d(x * 0.7, z * 0.7) * 1.6, 0.15, 1.35) * clampf(float(d.plantas), 0.0, 1.4)
		for s in q.s: if absf(x - s.x) < s.r * 1.08 and absf(z - s.z) < s.r * 1.08: ma = 0.0; break
		if ma > 0.0 and not q.l.is_empty() and m < 4.0: ma *= smoothstep(0.0, 5.0, float(_beira(q, x, z)[0]))
	c.a = clampf(ma, 0.0, 1.0); return c
# Cidades, castelos e estradas de dentro delas, vistos do alto.
func _tel_lugares(b: PackedByteArray, m: float, x0: float, z0: float) -> PackedByteArray:
	var l := TEL * m; var vi := {}; var cx := Rect2(x0, z0, l, l)
	for a in range(floori(x0 / MACRO), floori((x0 + l) / MACRO) + 1): for c in range(floori(z0 / MACRO), floori((z0 + l) / MACRO) + 1): for s in quadra((a + 0.5) * MACRO, (c + 0.5) * MACRO).s: vi[Vector2(s.x, s.z)] = s
	for s in vi.values():
		var r: float = s.r * 1.06 + 4.0; if not cx.intersects(Rect2(s.x - r, s.z - r, r * 2.0, r * 2.0)): continue
		var ox: float = (s.x - x0) / m; var oz: float = (s.z - z0) / m
		if s.t == "masmorra": b = _tel_bola(b, ox, oz, s.r * 0.5 / m, Color("5c544e"), 0.55, 0.5); continue
		if m >= 6.0: b = _tel_bola(b, ox, oz, s.r * 0.94 / m, Color("b58d72") if s.t != "castelo" else Color("a7a29a"), 0.7, 0.0); continue
		var pl := planta(s); var ch := Color("b9ad98") if pl.piso == 7 else Color("b09873")
		if m < 3.5:
			for u in pl.ruas:
				var pt: PackedVector2Array = u.p
				for w in pt.size() - 1: b = _tel_trecho(b, Vector2(ox, oz) + pt[w] / m, Vector2(ox, oz) + pt[w + 1] / m, maxf(u.l / m, 0.6), ch, 0.85, false)
		var so := Vector2.ONE * clampf(1.6 / m, 0.5, 3.0)
		for c in pl.casas:
			var v := Vector2(ox + c.x / m, oz + c.z / m); var hw: float = c.w * 0.5 / m; var hl: float = c.l * 0.5 / m; var al := hw + hl + 4.0; if v.x < -al or v.y < -al or v.x > TEL + al or v.y > TEL + al: continue
			var e := Plantas._eixos(c); b = _tel_ret(b, v + so, e[0], e[1], hw, hl, Color.BLACK, 0.34, 0); b = _tel_ret(b, v, e[0], e[1], hw, hl, Color(c.teto).lightened(0.10), 1.0, 2 if minf(hw, hl) > 1.4 else 1)
		for w in pl.muros:
			if w.has("a"): b = _tel_trecho(b, Vector2(ox, oz) + w.a / m + so, Vector2(ox, oz) + w.b / m + so, maxf(w.e * 0.5 / m, 0.6), Color.BLACK, 0.34, false); b = _tel_trecho(b, Vector2(ox, oz) + w.a / m, Vector2(ox, oz) + w.b / m, maxf(w.e * 0.5 / m, 0.6), Color("a9a59c"), 1.0, true)
			elif w.has("torre"): b = _tel_bola(b, ox + w.torre.x / m, oz + w.torre.y / m, maxf(w.raio / m, 0.8), Color("bdb8ae"), 1.0, 0.5)
	return b
static func _tel_poe(b: PackedByteArray, o: int, r: float, g: float, v: float, a: float) -> void:
	b[o] = clampi(int(lerpf(b[o], r, a)), 0, 255); b[o + 1] = clampi(int(lerpf(b[o + 1], g, a)), 0, 255); b[o + 2] = clampi(int(lerpf(b[o + 2], v, a)), 0, 255); b[o + 3] = int(lerpf(b[o + 3], 127.0, a))
# Retângulo girado. jeito: 0 chapado, 1 com beirada escura, 2 telhado de duas águas.
static func _tel_ret(b: PackedByteArray, c: Vector2, e0: Vector2, e1: Vector2, hw: float, hl: float, cor: Color, forca: float, jeito: int) -> PackedByteArray:
	var rx := absf(e0.x) * hw + absf(e1.x) * hl + 1.0; var ry := absf(e0.y) * hw + absf(e1.y) * hl + 1.0; var ao := hw > hl; var no := e1 if ao else e0; var lu := -(no.x + no.y) * 0.7071 * 0.24; var r := cor.r * 255.0; var g := cor.g * 255.0; var v := cor.b * 255.0
	for j in range(maxi(0, floori(c.y - ry)), mini(TEL, ceili(c.y + ry) + 1)):
		for i in range(maxi(0, floori(c.x - rx)), mini(TEL, ceili(c.x + rx) + 1)):
			var p := Vector2(i + 0.5, j + 0.5) - c; var s := p.dot(e0); var t := p.dot(e1); var be := minf(hw - absf(s), hl - absf(t)); if be <= -0.5: continue
			var l := 1.0
			if jeito == 2: var w := t if ao else s; l = 1.26 if absf(w) < 0.5 else 1.0 + signf(w) * lu
			if jeito > 0 and be < 0.6 and hw > 1.6: l *= 0.66
			_tel_poe(b, (j * TEL + i) * 4, r * l, g * l, v * l, minf(be + 0.5, 1.0) * forca)
	return b
static func _tel_trecho(b: PackedByteArray, p0: Vector2, p1: Vector2, e: float, cor: Color, forca: float, risco: bool) -> PackedByteArray:
	var x0 := maxi(0, floori(minf(p0.x, p1.x) - e - 1.0)); var x1 := mini(TEL, ceili(maxf(p0.x, p1.x) + e) + 1); var y0 := maxi(0, floori(minf(p0.y, p1.y) - e - 1.0)); var y1 := mini(TEL, ceili(maxf(p0.y, p1.y) + e) + 1); if x0 >= x1 or y0 >= y1: return b
	for j in range(y0, y1):
		for i in range(x0, x1):
			var p := Vector2(i + 0.5, j + 0.5); var be := e - Geometry2D.get_closest_point_to_segment(p, p0, p1).distance_to(p); if be <= -0.5: continue
			var l := 0.66 if risco and be < 0.6 and e > 1.2 else 1.0; _tel_poe(b, (j * TEL + i) * 4, cor.r * 255.0 * l, cor.g * 255.0 * l, cor.b * 255.0 * l, minf(be + 0.5, 1.0) * forca)
	return b
static func _tel_bola(b: PackedByteArray, x: float, y: float, r: float, cor: Color, forca: float, luz: float) -> PackedByteArray:
	for j in range(maxi(0, floori(y - r - 1.0)), mini(TEL, ceili(y + r) + 1)):
		for i in range(maxi(0, floori(x - r - 1.0)), mini(TEL, ceili(x + r) + 1)):
			var p := Vector2(i + 0.5 - x, j + 0.5 - y); var be := r - p.length(); if be <= -0.5: continue
			var l := 1.0 - (p.x + p.y) / maxf(r, 0.5) * 0.3 * luz; if be < 0.8 and r > 2.0: l *= 0.7
			_tel_poe(b, (j * TEL + i) * 4, cor.r * 255.0 * l, cor.g * 255.0 * l, cor.b * 255.0 * l, minf(be + 0.5, 1.0) * forca)
	return b
# Masmorra: rocha, salas e corredores, com a parede fazendo sombra no piso.
func _tel_cova(k: Vector3i, m: float, x0: float, z0: float) -> Image:
	var es := _est; var la := maxf(1.5, m); var a0 := floori(x0 / la) - 1; var b0 := floori(z0 / la) - 1; var n := int(TEL * m / la) + 4; var ce := PackedByteArray(); ce.resize(n * n); var b := PackedByteArray(); b.resize(TEL * TEL * 4); var o := 0
	for j in n: for i in n: ce[j * n + i] = cova.em(floori((a0 + i + 0.5) * la / 1.5), floori((b0 + j + 0.5) * la / 1.5))
	for j in TEL:
		var w := (z0 + (j + 0.5) * m) / la - b0; var cj := clampi(int(w), 1, n - 2); var fv := w - cj
		for i in TEL:
			var u := (x0 + (i + 0.5) * m) / la - a0; var ci := clampi(int(u), 1, n - 2); var fu := u - ci; var q := cj * n + ci; var t: int = ce[q]; var c := Color("24212a"); var l := 1.0 + (es[((j + (k.z & 1) * TEL) * 128 + i + (k.y & 1) * TEL) * 3 + 2] - 128) * 0.005
			if t > 0:
				c = Color("cabfa8") if t == 1 else Color("a89e8c")
				if ce[q - 1] == 0 and fu < 0.34 or ce[q - n] == 0 and fv < 0.34: l *= 0.66
			elif ce[q - 1] > 0 and fu < 0.2 or ce[q + 1] > 0 and fu > 0.8 or ce[q - n] > 0 and fv < 0.2 or ce[q + n] > 0 and fv > 0.8: c = Color("6a6270")
			b[o] = clampi(int(c.r8 * l), 0, 255); b[o + 1] = clampi(int(c.g8 * l), 0, 255); b[o + 2] = clampi(int(c.b8 * l), 0, 255); b[o + 3] = 127; o += 4
	return Image.create_from_data(TEL, TEL, false, Image.FORMAT_RGBA8, b)
func _tel_ilhas(k: Vector3i, m: float, x0: float, z0: float) -> Image:
	var es := _est; var l := _passo_ilha(); var li := []; var t := TEL * m
	if t / l < 40.0:
		for i in range(roundi(x0 / l) - 1, roundi((x0 + t) / l) + 2): for j in range(roundi(z0 / l) - 1, roundi((z0 + t) / l) + 2): var s := ilha(i, j); if s.tem and Rect2(x0, z0, t, t).grow(s.r * 1.7 + 4.0 * m).has_point(Vector2(s.x, s.z)): li.append(s)
	var n := TEL / 2 + 2; var de := PackedFloat32Array(); de.resize(n * n); de.fill(-999.0); var al := PackedFloat32Array(); al.resize(n * n); var cs := PackedByteArray(); cs.resize(n * n * 4); var o := 0
	for j in n:
		for i in n:
			var x := x0 + (i - 0.5) * 2.0 * m; var z := z0 + (j - 0.5) * 2.0 * m; var me := -999.0; var s := {}
			for q in li: var v := Vector2(x - q.x, z - q.z); var e: float = _borda_ilha(q, v.angle()) - v.length(); if e > me: me = e; s = q
			de[o] = maxf(me, -999.0); if not s.is_empty(): al[o] = _topo(s, x, z) if me > 0.0 else float(s.y); var c := Color(Bioma.BIOMAS[s.bio].cor); cs[o * 4] = c.r8; cs[o * 4 + 1] = c.g8; cs[o * 4 + 2] = c.b8; cs[o * 4 + 3] = int(float(MATAS.get(s.bio, 0.1)) * 255.0)
			o += 1
	var g := TEL + 4; de = _esticada(Image.create_from_data(n, n, false, Image.FORMAT_RF, de.to_byte_array()), g).to_float32_array(); al = _esticada(Image.create_from_data(n, n, false, Image.FORMAT_RF, al.to_byte_array()), g).to_float32_array(); cs = _esticada(Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, cs), g)
	var b := PackedByteArray(); b.resize(TEL * TEL * 4); o = 0; var inv := 1.0 / (2.0 * m)
	for j in TEL:
		for i in TEL:
			var q := (j + 2) * g + i + 2; var e := ((j + (k.z & 1) * TEL) * 128 + i + (k.y & 1) * TEL) * 3; var w := (es[e + 2] - 128) * 0.15; var r := 158.0 + w; var v := 198.0 + w; var u := 232.0 + w; var a := clampf(de[q] / m + 0.5, 0.0, 1.0); var f := 1.0
			if a > 0.0:
				var gx := (al[q + 1] - al[q - 1]) * inv * 2.2; var gz := (al[q + g] - al[q - g]) * inv * 2.2; f = clampf((1.0 + 0.7071 * (gx + gz)) / sqrt(1.0 + gx * gx + gz * gz), 0.45, 1.3); var y := 0.60 + es[e] * 0.0024; var cr := float(cs[q * 4]); var cg := float(cs[q * 4 + 1]); var cb := float(cs[q * 4 + 2])
				if es[e + 1] > 0 and cs[q * 4 + 3] >= es[e + 1] and de[q] > 2.5: cr *= 0.62 * y; cg *= 0.74 * y; cb *= 0.6 * y
				y = 1.0 - clampf(de[q] / maxf(2.2, m * 1.6), 0.0, 1.0); cr = lerpf(cr, 128.0, y); cg = lerpf(cg, 112.0, y); cb = lerpf(cb, 94.0, y); r = lerpf(r, cr, a); v = lerpf(v, cg, a); u = lerpf(u, cb, a); f = lerpf(1.0, f, a)
			b[o] = clampi(int(r), 0, 255); b[o + 1] = clampi(int(v), 0, 255); b[o + 2] = clampi(int(u), 0, 255); b[o + 3] = clampi(int(f * 127.0), 1, 255); o += 4
	return Image.create_from_data(TEL, TEL, false, Image.FORMAT_RGBA8, b)
func _tel_astral(k: Vector3i, m: float, x0: float, z0: float) -> Image:
	var es := _est; var n := TEL / 4 + 2; var cs := PackedByteArray(); cs.resize(n * n * 4); var o := 0
	for j in n: for i in n: var x := x0 + (i - 0.5) * 4.0 * m; var z := z0 + (j - 0.5) * 4.0 * m; var c := Color("1d1646").lerp(Color("45379a"), clampf(_n2.get_noise_2d(x, z) * 0.9 + 0.45, 0.0, 1.0)).lerp(Color("7a4aa8"), clampf(_n3.get_noise_2d(x, z) * 1.2 - 0.2, 0.0, 0.6)); cs[o] = c.r8; cs[o + 1] = c.g8; cs[o + 2] = c.b8; cs[o + 3] = 127; o += 4
	var g := TEL + 8; cs = _esticada(Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, cs), g); var b := PackedByteArray(); b.resize(TEL * TEL * 4); o = 0
	for j in TEL:
		for i in TEL:
			var q := ((j + 4) * g + i + 4) * 4; var e := ((j + (k.z & 1) * TEL) * 128 + i + (k.y & 1) * TEL) * 3; var l := 1.0 + (es[e + 2] - 128) * 0.004; var a := 90 if es[e + 1] > 243 and es[e] > 110 and es[e] < 145 else 0      # estrelas
			b[o] = clampi(int(cs[q] * l) + a, 0, 255); b[o + 1] = clampi(int(cs[q + 1] * l) + a, 0, 255); b[o + 2] = clampi(int(cs[q + 2] * l) + a, 0, 255); b[o + 3] = 127; o += 4
	return Image.create_from_data(TEL, TEL, false, Image.FORMAT_RGBA8, b)
