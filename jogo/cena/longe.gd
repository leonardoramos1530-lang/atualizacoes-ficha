class_name Longe
extends Node3D
# O que enfeita o horizonte do Plano Astral: planetas, anéis e corpos de deuses mortos. Andam quase junto com a câmera, então nunca se chega neles.
const CORES := [["c8865a", "7a4a3a"], ["6a9ac8", "e0e8f0"], ["b06ac0", "5a3080"], ["d8c090", "a07850"], ["5ab0a0", "2a5a6a"], ["c84a4a", "6a2030"], ["e0e0e8", "8a90a8"]]
static var _bola: SphereMesh; static var _disco: PlaneMesh
var _ch := ""; var _gira := []
func aplicar(d: Dictionary, ceu: Color) -> void:
	var ch := "%s|%s|%s|%s|%s" % [d.get("tipo", ""), d.get("semente", 0), d.get("planetas", 1.0), d.get("deuses", 1.0), ceu] if d.get("tipo", "") == "astral" else ""
	if ch == _ch: return
	_ch = ch; _gira = []; for n in get_children(): remove_child(n); n.queue_free()
	visible = ch != ""; if ch == "": return
	if _bola == null: _bola = SphereMesh.new(); _bola.radial_segments = 48; _bola.rings = 24; _bola.radius = 1.0; _bola.height = 2.0; _disco = PlaneMesh.new(); _disco.size = Vector2(4.4, 4.4)
	var r := RandomNumberGenerator.new(); r.seed = int(d.semente) * 31 + 5; var n := int(roundf(6.0 * d.planetas))
	for i in n:      # alguns grandes, outros miúdos
		var a := TAU * (i + r.randf() * 0.7) / maxi(1, n); var t := 52.0 if i == 0 else r.randf_range(7, 26); var c: Array = CORES[r.randi() % CORES.size()]; var al := r.randf_range(0.12, 0.75) if i > 0 else 0.24; var p := Vector3(cos(a) * cos(al), sin(al), sin(a) * cos(al)) * 400.0; var m := _mat(r.randi() % 2, c, ceu, 0.18 + 0.2 * r.randf(), r.randf() * 9.0); var g := _poe(_bola, m, p, t); g.rotation = Vector3(r.randf_range(-0.5, 0.5), r.randf() * TAU, 0); _gira.append(g)
		if i == 0 or r.randf() < 0.25: var an := _poe(_disco, _mat(2, c, ceu, 0.25, r.randf()), p, t); an.rotation = Vector3(r.randf_range(0.25, 0.6), r.randf() * TAU, r.randf_range(-0.3, 0.3))
	var nd := int(roundf(4.0 * d.deuses)); var ini := r.randf() * TAU
	for i in nd:
		var k: String = ["deus1", "deus_mao", "deus2", "deus_cranio"][i % 4]; var me := Recursos.malha(k); if me == null: continue
		var a := ini + TAU * (i + r.randf_range(0.2, 0.6)) / nd; var di := r.randf_range(230, 330); var al := r.randf_range(0.05, 0.22); var cx := me.get_aabb(); var t := r.randf_range(75, 150) / maxf(cx.size.x, maxf(cx.size.y, cx.size.z)) * (1.5 if k in ["deus1", "deus2"] else 0.8); var g := _poe(me, _mat(3, ["a8a0c4", "5a5078"], ceu, 0.20, 0.0), Vector3(cos(a) * cos(al), sin(al), sin(a) * cos(al)) * di, t); g.material_override.set_shader_parameter("escala", 1.6 / maxf(cx.size.x, maxf(cx.size.y, cx.size.z))); g.rotation = Vector3(r.randf_range(-0.25, 0.25), -a - PI / 2 + r.randf_range(-0.5, 0.5), r.randf_range(-0.3, 0.3))
func _mat(t: int, c: Array, ceu: Color, some: float, s: float) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://cena/%s.gdshader" % ("anel" if t == 2 else "astro")); m.set_shader_parameter("ruido", Recursos.ruido); m.set_shader_parameter("tipo", t); m.set_shader_parameter("cor1", Color(c[0])); m.set_shader_parameter("cor2", Color(c[1])); m.set_shader_parameter("ceu", ceu); m.set_shader_parameter("some", some); m.set_shader_parameter("s", s); return m
func _poe(me: Mesh, m: Material, p: Vector3, t: float) -> MeshInstance3D: var n := MeshInstance3D.new(); n.mesh = me; n.material_override = m; n.position = p; n.scale = Vector3.ONE * t; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); return n
# Fica sempre à mesma distância; um pouco de desvio dá a sensação de andar.
func seguir(c: Vector3, alc: float) -> void: if visible: var k := alc / 560.0; scale = Vector3.ONE * k; position = Vector3(c.x - 60.0 * k * tanh(c.x / 1500.0), c.y * 0.9 - 6.0, c.z - 60.0 * k * tanh(c.z / 1500.0))
func _process(dt: float) -> void: if visible and not Dados.cfg.parado: for g in _gira: g.rotate_object_local(Vector3.UP, dt * 0.006)
