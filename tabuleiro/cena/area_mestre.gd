class_name AreaMestre
extends Node3D
# A área do Mestre na mesa: um muro em volta, na altura e no tema que ele quiser. Para os jogadores ela fica tampada, e o que está dentro nem sai do PC do Mestre.
const PADRAO := {"fundo": 0.0, "muro": "castelo", "alto": 2.4, "volta": true, "cor": "", "metal": "", "esconde": true, "tampa": "1a2136"}
static func de(m: Dictionary) -> Dictionary: return PADRAO.merged(m.lugares.get("area", {}), true)
static func onde(m: Dictionary) -> Rect2:
	var k := MesaCena.medidas(m); return Rect2(-k.W / 2, k.d / 2, k.W, k.frente) if k.frente > 0.0 else Rect2()
static func cobre(m: Dictionary, x: float, z: float) -> bool: return m.lugares.on and m.lugares.mestre and de(m).esconde and onde(m).has_point(Vector2(x, z))
# Os pegadores ficam na beira da mesa: um estica a área do Mestre, o outro a dos jogadores.
static func pegadores(m: Dictionary) -> Dictionary:
	var k := MesaCena.medidas(m); var l := MesaFeita.largura(k.W, k.D, float(m.borda_larg)); var r := {}
	if k.frente > 0.0: r.mestre = Vector3(0, l * 0.3, k.d / 2 + k.frente + l * 0.5)
	if k.tras > 0.0: r.jogadores = Vector3(0, l * 0.3, -k.d / 2 - k.tras - l * 0.5)
	return r
static func pegador(l: float, compr: float) -> MeshInstance3D:
	var n := MeshInstance3D.new(); var c := CapsuleMesh.new(); c.radius = l * 0.16; c.height = compr; c.radial_segments = 12; c.rings = 4; n.mesh = c; n.rotation.z = PI / 2; var mt := StandardMaterial3D.new(); mt.albedo_color = Color("e2b04a"); mt.metallic = 0.5; mt.roughness = 0.35; mt.emission_enabled = true; mt.emission = Color("7a5412"); mt.emission_energy_multiplier = 0.5; n.material_override = mt; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return n
static var _sh: Shader
# De pé o muro pega menos luz que a borda deitada: as cores escuras sobem um pouco.
static func _claro(c: Color) -> Color: c.v = maxf(c.v, 0.34) * 1.15; return c.lightened(0.10)
# r: o retângulo; fora: com os olhos de um jogador.
func montar(r: Rect2, c: Dictionary, cor: Color, fora: bool) -> void:
	for x in get_children(): remove_child(x); x.queue_free()
	var h: float = c.alto; var l := clampf(minf(r.size.x, r.size.y) * 0.035, 0.22, 0.9); var ce := Vector3(r.get_center().x, 0, r.get_center().y); var tem: bool = c.muro != "sem"
	if tem:
		var t: Array = MesaFeita.BORDAS.get(c.muro, MesaFeita.BORDAS.castelo); var cs := [c.cor if c.cor != "" else t[6], c.metal if c.metal != "" else t[7], cor.to_html(false)]; var w := r.size.x - l * 2.6; var d := r.size.y - l * 2.6 if c.volta else 0.02
		var no := Node3D.new(); no.position = ce if c.volta else Vector3(ce.x, 0, r.position.y + l * 1.3); add_child(no); var ct := MesaFeita.contorno("retangular", w, d); var mat := MesaFeita.material(maxi(1, t[2]), _claro(Color(cs[0])), l * 1.6)
		var mu := MeshInstance3D.new(); mu.mesh = MesaFeita.varrer(ct, [[0, 0], [0, h / l], [1, h / l], [1, 0.5], [1.18, 0.35], [1.18, 0]], l); mu.material_override = mat; no.add_child(mu)
		var cp := MesaFeita.new(); cp.position.y = h; no.add_child(cp); cp.borda(MesaFeita.contorno("retangular", w - l * 0.24, maxf(0.02, d - l * 0.24)), c.muro if c.muro != "lisa" else "moldura", l * 1.24, [_claro(Color(cs[0])).to_html(false), cs[1], cs[2]], true)
		var nx := maxi(1, roundi(w / maxf(h * 2.4, 4.0))); var ps := []      # pilares
		for i in nx + 1: for s in ([-1, 1] if c.volta else [-1]): ps.append(Vector2(lerpf(-w / 2, w / 2, float(i) / nx), s * d / 2))
		if c.volta: var nz := maxi(1, roundi(d / maxf(h * 2.4, 4.0))); for i in range(1, nz): for s in [-1, 1]: ps.append(Vector2(s * w / 2, lerpf(-d / 2, d / 2, float(i) / nz)))
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = MesaFeita.varrer(MesaFeita.contorno("retangular", 0.02, 0.02), [[0, h / l + 0.02], [0.84, h / l + 0.02], [0.84, 0.7], [1.0, 0.55], [1.0, 0]], l); mm.instance_count = ps.size()
		for i in ps.size(): var v: Vector2 = ps[i]; var f := Vector2(signf(v.x) if absf(absf(v.x) - w / 2) < 0.01 else 0.0, signf(v.y) if absf(absf(v.y) - d / 2) < 0.01 else 0.0) * l * 0.5; mm.set_instance_transform(i, Transform3D(Basis(), Vector3(v.x + f.x, 0, v.y + f.y)))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat; no.add_child(mi)
	if not fora or not c.esconde: return
	# a tampa que os jogadores veem
	if _sh == null: _sh = Shader.new(); _sh.code = "shader_type spatial;render_mode cull_back;uniform vec3 cor:source_color;uniform vec3 dono:source_color;uniform sampler2D ruido:repeat_enable,filter_linear_mipmap;uniform vec2 tam;varying vec3 o;varying vec3 nn;void vertex(){o=VERTEX;nn=NORMAL;}void fragment(){vec2 u=nn.y>0.5?o.xz:(abs(nn.x)>0.5?o.zy:o.xy);float a=texture(ruido,u*0.021+vec2(TIME*0.004,TIME*0.0026)).r;float b=texture(ruido,u*0.047-vec2(TIME*0.006,-TIME*0.003)).r;float n=smoothstep(0.25,0.8,a*0.6+b*0.4);vec2 q=tam*0.5-abs(o.xz);float e=nn.y>0.5?exp(-min(q.x,q.y)*1.4):0.0;ALBEDO=cor*(0.55+0.9*n);EMISSION=dono*(0.02+0.05*n*n+0.16*e);ROUGHNESS=0.85;SPECULAR=0.15;}"
	var b := MeshInstance3D.new(); var bx := BoxMesh.new(); var q := Vector2(r.size.x - l * 2.0, r.size.y - l * 2.0) if tem and c.volta else r.size - Vector2.ONE * l * 0.5; var at := h * 0.96 if tem else h; bx.size = Vector3(q.x, at, q.y); b.mesh = bx; b.position = ce + Vector3(0, at / 2 + 0.02, 0); var ms := ShaderMaterial.new(); ms.shader = _sh; ms.set_shader_parameter("cor", Color(c.tampa)); ms.set_shader_parameter("dono", cor); ms.set_shader_parameter("ruido", Recursos.ruido); ms.set_shader_parameter("tam", q); b.material_override = ms; add_child(b)
	var lb := Label3D.new(); lb.text = "Mestre"; lb.font = load("res://fontes/Outfit-Bold.ttf"); lb.font_size = 96; lb.outline_size = 0; lb.modulate = cor.lightened(0.25); lb.rotation.x = -PI / 2; lb.render_priority = 3; lb.pixel_size = minf(q.y * 0.2, 2.2) / 96.0; lb.position = b.position + Vector3(0, at / 2 + 0.03, 0); add_child(lb)
