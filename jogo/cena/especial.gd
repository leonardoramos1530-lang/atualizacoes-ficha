class_name Especial
# Peças feitas por código: nuvem, bruma rente ao chão e foco de luz. Os flocos recebem a luz das velas, tochas e do sol.

static func e(id: String) -> bool: return id in ["pronto:nuvem", "pronto:bruma", "pronto:foco"] or Efeito.e(id)
static var _sh: Shader
static func flocos(n: int, area: Vector3, tam: float, cor: Color, denso: float, semente := 1) -> MultiMeshInstance3D:
	if _sh == null: _sh = load("res://cena/floco.gdshader")
	var r := RandomNumberGenerator.new(); r.seed = semente; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2.ONE; mm.mesh = q; mm.instance_count = n
	for k in n:
		var a := r.randf() * TAU; var raio := sqrt(r.randf()); var v := Vector3(cos(a) * raio * area.x / 2, r.randf_range(-0.5, 0.5) * area.y * (1.0 - raio * 0.7), sin(a) * raio * area.z / 2); var t := tam * r.randf_range(0.7, 1.25) * (1.15 - raio * 0.45)
		mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * t), v)); mm.set_instance_custom_data(k, Color(r.randf(), r.randf(), r.randf(), clampf(0.5 + v.y / maxf(area.y, 0.01), 0, 1)))
	var m := ShaderMaterial.new(); m.shader = _sh; m.set_shader_parameter("cor", cor); m.set_shader_parameter("denso", denso); m.render_priority = 13
	var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.custom_aabb = AABB(-area / 2 - Vector3.ONE * tam, area + Vector3.ONE * tam * 2); return i
# Devolve [altura, lado, caixa do clique, centro da caixa].
static func montar(pai: Node3D, d: Dictionary, t: float) -> Array:
	if Efeito.e(d.item): return Efeito.montar(pai, d, t)
	var c := Color(d.cor); var s := hash(d.get("id", "")) % 1000
	match d.item:
		"pronto:nuvem":
			var n := flocos(26, Vector3(t * 1.9, t * 0.7, t * 1.2), t * 0.85, c, 0.85, s); n.position.y = t * 0.75; pai.add_child(n); return [t * 1.3, t * 1.9, Vector3(t * 1.5, t * 0.6, t * 0.9), Vector3(0, t * 0.75, 0)]
		"pronto:bruma":
			var n := flocos(30, Vector3(t * 2.2, t * 0.12, t * 2.2), t * 0.7, c, 0.26, s); n.position.y = t * 0.2; pai.add_child(n); return [t * 0.35, t * 2.2, Vector3(t * 1.6, t * 0.14, t * 1.6), Vector3(0, t * 0.1, 0)]
	var b := MeshInstance3D.new(); var m := CylinderMesh.new(); m.top_radius = 0.09; m.bottom_radius = 0.2; m.height = 0.26; m.radial_segments = 20; b.mesh = m; b.position.y = 6.15; var mt := StandardMaterial3D.new(); mt.albedo_color = Color("2a2a30"); mt.metallic = 0.6; mt.roughness = 0.4; b.material_override = mt; pai.add_child(b)
	var f := MeshInstance3D.new(); var cn := CylinderMesh.new(); cn.top_radius = 0.16; cn.bottom_radius = maxf(0.5, t * 0.5); cn.height = 6.0; cn.cap_top = false; cn.cap_bottom = false; cn.radial_segments = 40; f.mesh = cn; f.position.y = 3.0; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var sh := Shader.new(); sh.code = "shader_type spatial;\nrender_mode unshaded,cull_disabled,blend_add,depth_draw_never,shadows_disabled;\nuniform vec3 cor:source_color;\nvoid fragment(){float b=abs(dot(normalize(NORMAL),normalize(VIEW)));ALBEDO=cor;ALPHA=0.10*pow(b,2.0)*(1.0-UV.y)*(1.0-UV.y)+0.012;}"; var ms := ShaderMaterial.new(); ms.shader = sh; ms.set_shader_parameter("cor", Color(PecaCena.luz_de(d).cor)); f.material_override = ms; pai.add_child(f)
	return [6.3, maxf(1.0, t), Vector3(0.5, 0.5, 0.5), Vector3(0, 6.15, 0)]
