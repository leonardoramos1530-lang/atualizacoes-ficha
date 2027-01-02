class_name Miniaturas
extends SubViewport
# Fotografa os modelos da biblioteca, um de cada vez, fora da mesa.
signal pronta(id: String)
var fila := []
var _oc := false
var _cam := Camera3D.new()

func _ready() -> void:
	size = Vector2i(256, 256); own_world_3d = true; transparent_bg = true; render_target_update_mode = SubViewport.UPDATE_DISABLED; msaa_3d = Viewport.MSAA_4X
	_cam.fov = 30; add_child(_cam); var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, 35, 0); l.light_energy = 1.6; add_child(l)
	var w := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.8, 0.85, 1); e.ambient_light_energy = 0.6; w.environment = e; add_child(w)

func aquecer(mt: Array, m: Mesh) -> void:
	if _oc: return
	_oc = true; var n := Node3D.new(); add_child(n); for s in mt: var a := MeshInstance3D.new(); a.mesh = m; a.material_override = s; n.add_child(a)
	_cam.position = Vector3(0, 1, 6); _cam.look_at(Vector3.ZERO); render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for k in 2: await get_tree().process_frame
	render_target_update_mode = SubViewport.UPDATE_DISABLED; n.queue_free(); _oc = false
	if not fila.is_empty(): _andar()
func pedir(id: String) -> void:
	if not id in fila: fila.append(id)
	if not _oc: _andar()

func _andar() -> void:
	_oc = true
	while not fila.is_empty():
		var id: String = fila.pop_front(); var pc := PecaCena.new(); var i := PecaCena.info(id)
		if i.is_empty(): continue
		add_child(pc); pc.aplicar(Documento.PECA.merged({"id": "mini", "item": id, "tipo": i.tipo, "cor": i.get("base", "2c2c33"), "virar": i.get("virar", 0)}, true), 0)
		var t := 0
		while i.tipo == "modelo" and not PecaCena.cenas.has(id) and t < 1800: t += 1; await get_tree().process_frame
		await get_tree().process_frame
		var h := pc.altura; var raio := maxf(h * 0.62, 0.62); _cam.position = Vector3(0.45, h * 0.5 + raio * 0.75, 1.0).normalized() * raio * 4.6 + Vector3(0, h * 0.35, 0); _cam.look_at(Vector3(0, h * 0.48, 0))
		render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for k in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_texture().get_image(); render_target_update_mode = SubViewport.UPDATE_DISABLED
		if im:
			var ur := im.get_used_rect()
			if ur.size.x > 4 and ur.size.y > 4:
				var ld := mini(256, maxi(ur.size.x, ur.size.y) + 12); var ct := ur.position + ur.size / 2
				im = im.get_region(Rect2i((ct - Vector2i.ONE * (ld / 2)).clamp(Vector2i.ZERO, Vector2i.ONE * (256 - ld)), Vector2i.ONE * ld))
		if im and FileAccess.file_exists(Dados.pasta_item(id) + "/info.json"): im.save_png(Dados.pasta_item(id) + "/miniatura.png"); pronta.emit(id)
		pc.queue_free()
	_oc = false
