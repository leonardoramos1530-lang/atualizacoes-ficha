class_name Previa
extends SubViewportContainer
# Vitrine 3D das janelas: gira sozinha devagar; arrastar vira, a roda aproxima.
var vp := SubViewport.new(); var palco := Node3D.new(); var cam := Camera3D.new(); var _pega := false; var _incl := -14.0; var _dist := 4.2; var alto := 1.5; var solto := true
func _init() -> void:
	stretch = true; vp.own_world_3d = true; vp.transparent_bg = true; vp.msaa_3d = Viewport.MSAA_4X; add_child(vp); vp.add_child(palco); vp.add_child(cam); cam.fov = 34
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-42, 35, 0); l.light_energy = 1.5; l.shadow_enabled = true; vp.add_child(l); var w := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.86, 0.9, 1); e.ambient_light_energy = 0.7; w.environment = e; vp.add_child(w)
	var ch := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(1.5, 1.5); ch.mesh = pl; ch.material_override = PecaCena.marca_de(); ch.position.y = -0.003; ch.set_instance_shader_parameter("quadro", 1.0); ch.set_instance_shader_parameter("cor", Color(1, 1, 1, 0.35)); vp.add_child(ch); _por()
func _por() -> void: cam.position = Vector3(0, alto * 0.5, 0) + Basis(Vector3.RIGHT, deg_to_rad(_incl)) * Vector3(0, 0, _dist * maxf(alto, 1.3) / 1.5); cam.look_at_from_position(cam.position, Vector3(0, alto * 0.48, 0))
func medir(a: float) -> void: alto = maxf(a, 0.4); _por()
func _process(dt: float) -> void: if solto and not _pega and not Dados.cfg.parado: palco.rotation.y += dt * 0.5
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT: _pega = e.pressed; solto = false
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: _dist = clampf(_dist * (0.9 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.11), 1.6, 9); _por(); accept_event()
	elif e is InputEventMouseMotion and _pega: palco.rotation.y += e.relative.x * 0.01; _incl = clampf(_incl - e.relative.y * 0.4, -85, 10); _por()
