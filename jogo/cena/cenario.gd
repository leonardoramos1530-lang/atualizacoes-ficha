class_name Cenario
extends Node3D
# O lugar em volta da mesa, em 3D de verdade: paredes, móveis, árvores e chão com a luz já pintada. O que está longe é uma esfera em volta de tudo.
# Os arquivos saem de arte_fontes/assar.py e cenarios_res.gd. Medidas do lugar em metros, com a mesa de 2,7 por 2 no meio; tudo cresce junto com a mesa.

# sala: [largura, fundo, altura]; raio: até onde a câmera vai num lugar aberto; alto: altura livre; borda: onde o chão acaba. luz: cor e força das luzes de apoio. ar: efeitos do lugar.
const LUGAR := {"taverna": {"sala": [11.0, 9.0, 3.6], "luz": ["ffa050", 1.9], "tom": Vector3(0.80, 0.80, 1.05), "ar": {"poeira": 0.4}}, "masmorra": {"sala": [13.0, 13.0, 5.2], "luz": ["ff9a50", 1.5], "tom": Vector3(0.74, 0.9, 1.15), "ar": {"poeira": 0.3}}, "dia": {"raio": 7.2, "alto": 14.0, "borda": 34.0, "tom": Vector3(0.84, 0.82, 1.08), "luz": ["fff0c8", 0.0], "ar": {}}, "noite": {"raio": 7.2, "alto": 14.0, "borda": 34.0, "tom": Vector3(0.66, 0.8, 1.3), "luz": ["ffb050", 1.8], "ar": {"vagalume": 0.5}},
	"entardecer": {"raio": 7.6, "alto": 14.0, "borda": 0.0, "tom": Vector3(0.84, 0.85, 1.05), "luz": ["ffa050", 1.0], "ar": {}}, "neve": {"raio": 7.8, "alto": 14.0, "tom": Vector3(0.85, 0.95, 1.05), "borda": 38.0, "luz": ["6ab8ff", 1.0], "ar": {"neve": 0.5}}, "vulcao": {"raio": 7.8, "alto": 14.0, "tom": Vector3(0.78, 0.9, 1.1), "borda": 38.0, "luz": ["ff6a28", 1.3], "ar": {"brasa": 0.5}}, "astral": {"raio": 8.5, "alto": 14.0, "borda": 0.0, "tom": Vector3(0.85, 1.0, 1.05), "luz": ["6a8cff", 2.0], "ar": {"centelha": 0.5}}}
const TAMPO := 0.8               # altura da mesa
const PARTES := ["liso", "chao", "miudo"]
var _nos := {}; var _mats := {}; var _sombra := MeshInstance3D.new(); var _l1 := OmniLight3D.new(); var _l2 := OmniLight3D.new()
var ceu: ShaderMaterial
var _fogo := MultiMeshInstance3D.new()      # as chamas do lugar, todas num desenho só
static var _chamas := {}
var _usa := ""; var _falta := []; var _feito := ""; var _lugar := ""
var chao := -11.0                # onde fica o piso, para quem precisar
var limite := {}                 # até onde a câmera vai
static func _sh(k: String) -> Shader: var s := Shader.new(); s.code = FileAccess.get_file_as_string("res://cena/lugar.gdshader").replace("CORTE", "cull_disabled" if k == "miudo" else "cull_back").replace("CORPO", {"liso": "0", "miudo": "1", "chao": "2"}[k]); return s

func _ready() -> void:
	for k in PARTES: var n := MeshInstance3D.new(); var m := ShaderMaterial.new(); m.shader = _sh(k); m.render_priority = -20 if k == "chao" else 0; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); _nos[k] = n; _mats[k] = m
	var ss := Shader.new(); ss.code = "shader_type spatial;\nrender_mode unshaded,shadows_disabled;\nuniform vec2 meio;uniform float solto;\nvarying vec2 p;\nvoid vertex(){p=VERTEX.xz;}\nvoid fragment(){vec2 q=max(abs(p)-meio+solto*0.5,0.0);ALBEDO=vec3(0.0);ALPHA=0.72*pow(1.0-clamp(length(q)/(solto*1.5),0.0,1.0),1.6);}"
	var ms := ShaderMaterial.new(); ms.shader = ss; ms.render_priority = -5; _sombra.material_override = ms; _sombra.mesh = PlaneMesh.new(); _sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_sombra)
	for l in [_l1, _l2]: l.shadow_enabled = false; l.omni_attenuation = 0.9; add_child(l)
	var mf := ShaderMaterial.new(); mf.shader = load("res://cena/chama.gdshader"); var qd := QuadMesh.new(); qd.size = Vector2(1.15, 1.25); qd.center_offset = Vector3(0, 0.625, 0); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = qd; _fogo.multimesh = mm; _fogo.material_override = mf; _fogo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _fogo.custom_aabb = AABB(Vector3(-40, -2, -40), Vector3(80, 30, 80)); add_child(_fogo)
	if _chamas.is_empty(): _chamas = JSON.parse_string(FileAccess.get_file_as_string("res://prontos/cenarios/chamas.json"))
	var sc := Shader.new(); sc.code = FileAccess.get_file_as_string("res://cena/ceu.gdshader")
	ceu = ShaderMaterial.new(); ceu.shader = sc; visible = false

static func leve() -> bool: return Dados.cfg.economico or RenderingServer.get_current_rendering_method() == "gl_compatibility" or int(Dados.cfg.nivel) == 0
static func arquivo(k: String, parte: String, img := false) -> String:
	if not img: return "res://prontos/cenarios/%s_%s.res" % [k, parte]
	var cheio := "res://prontos/cenarios/%s_%s_img.res" % [k, parte]; var lv := "res://prontos/cenarios/%s_%s_leve_img.res" % [k, parte]      # a cópia enxuta só traz os leves
	return lv if (leve() or not FileAccess.file_exists(cheio)) and FileAccess.file_exists(lv) else cheio
static func efeitos(k: String) -> Dictionary: return LUGAR.get(k, {}).get("ar", {})
# forca: cor e brilho do cenário, já com o jeito da luz escolhido.
func aplicar(m: Dictionary, forca: Color, tem_mundo: bool) -> void:
	var k: String = m.ambiente if LUGAR.has(m.ambiente) and not tem_mundo else ""; var w: float = m.largura * 1.5; var d: float = m.comprimento * 1.5; var f := Vector3(forca.r, forca.g, forca.b); var g := deg_to_rad(m.cena_giro)
	for x in PARTES: _mats[x].set_shader_parameter("forca", f); _nos[x].rotation.y = -g
	_fogo.rotation.y = -g; _fogo.material_override.set_shader_parameter("forca", maxf(f.x, 0.5))
	ceu.set_shader_parameter("forca", f); ceu.set_shader_parameter("giro", g)
	for l in [_l1, _l2]: l.visible = k != ""
	if k != "": _l1.light_energy = LUGAR[k].luz[1] * m.luz * f.length() * 0.577; _l2.light_energy = _l1.light_energy; _l1.light_color = Color(LUGAR[k].luz[0]); _l2.light_color = _l1.light_color
	var ch := "%s|%s|%s|%s|%s|%s" % [k, w, d, m.borda, m.borda_larg, m.borda_tema]
	if ch == _feito: return
	_feito = ch; visible = k != ""; limite = {}; chao = -TAMPO * maxf(w / 2.7, d / 2.0)
	if k == "": _usa = ""; ceu.set_shader_parameter("tem", 0.0); return
	var esc := maxf(w / 2.7, d / 2.0); var bd := MesaFeita.largura(w, d, m.borda_larg) if m.borda and m.borda_tema != "sem" else 0.0; var L: Dictionary = LUGAR[k]
	for x in PARTES: _nos[x].scale = Vector3.ONE * esc; _nos[x].position.y = chao
	for x in PARTES: _mats[x].set_shader_parameter("jeito", L.tom); _mats[x].set_shader_parameter("mesa", Vector4(position.x, position.z, w / 2 + bd, d / 2 + bd))
	_fogo.scale = Vector3.ONE * esc; _fogo.position.y = chao; _fogo.material_override.set_shader_parameter("mesa", Vector4(position.x, position.z, w / 2 + bd, d / 2 + bd))
	_mats.chao.set_shader_parameter("borda", L.get("borda", 0.0) if L.get("borda", 0.0) > 0 else 9999.0)
	if L.has("sala"): var s: Array = L.sala; var fo := 0.22; limite = {"caixa": AABB(Vector3(-s[0] / 2 + fo, 0.12, -s[1] / 2 + fo) * esc + Vector3(0, chao, 0), Vector3(s[0] - fo * 2, s[2] - 0.3, s[1] - fo * 2) * esc)}
	else: limite = {"raio": L.raio * esc, "chao": chao, "alto": L.alto * esc}
	var ps := 0.55 * esc; (_sombra.mesh as PlaneMesh).size = Vector2(w + ps * 3, d + ps * 3); _sombra.position.y = chao + 0.004 * esc; var sm: ShaderMaterial = _sombra.material_override; sm.set_shader_parameter("meio", Vector2(w / 2 + bd, d / 2 + bd)); sm.set_shader_parameter("solto", ps)
	_l1.position = Vector3(-w * 0.62, 0.55 * esc, -d * 0.55); _l2.position = Vector3(w * 0.62, 0.55 * esc, d * 0.4); _l1.omni_range = esc * 3.4; _l2.omni_range = esc * 3.4
	if _usa != k: _usa = k; _carregar()

# ---------------------------------------------------------------- Os arquivos são lidos fora da tela principal
func _carregar() -> void:
	for a in _falta: if ResourceLoader.load_threaded_get_status(a[0]) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE: ResourceLoader.load_threaded_get(a[0])
	_falta = []; _lugar = ""; _fogo.multimesh.instance_count = 0
	for x in PARTES + ["ceu"]:
		if x != "ceu": _nos[x].visible = false
		for im in ([true] if x == "ceu" else [false] if x == "miudo" else [false, true]):
			var a := arquivo(_usa, x, im)
			if FileAccess.file_exists(a): ResourceLoader.load_threaded_request(a); _falta.append([a, x, im])
			elif x == "ceu": ceu.set_shader_parameter("tem", 0.0)
	set_process(true)
func _process(_dt: float) -> void:
	if _falta.is_empty(): set_process(false); return
	if _falta.any(func(a): return ResourceLoader.load_threaded_get_status(a[0]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS): return
	for a in _falta:
		var r = ResourceLoader.load_threaded_get(a[0])
		if r == null: continue
		if a[1] == "ceu": ceu.set_shader_parameter("foto", r); ceu.set_shader_parameter("tem", 1.0)
		elif a[2]: _mats[a[1]].set_shader_parameter("pintura", r)
		else: _nos[a[1]].mesh = r; _nos[a[1]].visible = true
	var fs: Array = _chamas.get(_usa, []); _fogo.multimesh.instance_count = fs.size()
	for i in fs.size(): _fogo.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * fs[i][3]), Vector3(fs[i][0], fs[i][1], fs[i][2])))
	_falta = []; _lugar = _usa; set_process(false)
func olhar(dist: float) -> void: var p := minf(4.0 * _nos.liso.scale.x, dist * 0.5); _mats.liso.set_shader_parameter("perto", p); _mats.miudo.set_shader_parameter("perto", p)
func pronto() -> bool: return _falta.is_empty()
func _exit_tree() -> void: for a in _falta: if ResourceLoader.load_threaded_get_status(a[0]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: ResourceLoader.load_threaded_get(a[0])
