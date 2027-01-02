class_name Ar
extends Node3D
# O que flutua sobre a mesa: neve, chuva, brasas, cinzas, poeira, vaga-lumes, centelhas, folhas, nuvens e bruma. Cada um com a sua força, de 0 a 1.

const EFEITOS := [["neve", "Neve"], ["chuva", "Chuva"], ["brasa", "Brasas"], ["cinza", "Cinzas"], ["poeira", "Poeira"], ["folha", "Folhas"], ["vagalume", "Vaga-lumes"], ["centelha", "Centelhas"], ["nuvem", "Nuvens"], ["bruma", "Bruma"]]
# quantos, quanto vive, para onde vai, quanto rodopia, tamanho, cor, opacidade, soma luz
const J := {"neve": [1400, 9.0, Vector3(0.5, -3.2, 0.3), 0.9, 0.10, "eef5ff", 0.9, false], "chuva": [1800, 1.3, Vector3(1.0, -26.0, 0.6), 0.0, 0.05, "b8d0ea", 0.45, false], "brasa": [380, 6.0, Vector3(0.5, 2.6, 0.2), 1.3, 0.09, "ff8a2a", 1.0, true], "cinza": [700, 10.0, Vector3(0.6, -1.5, 0.3), 1.2, 0.08, "8a8480", 0.8, false],
	"poeira": [420, 12.0, Vector3(0.15, 0.1, 0.05), 0.6, 0.045, "ffe2b0", 0.55, true], "folha": [160, 11.0, Vector3(1.6, -1.6, 0.7), 2.2, 0.16, "a8702a", 1.0, false], "vagalume": [120, 7.0, Vector3.ZERO, 0.9, 0.13, "d8ff6a", 1.0, true], "bolha": [90, 3.2, Vector3(0.05, 1.5, 0.05), 0.5, 0.07, "e6faff", 0.75, false], "centelha": [260, 9.0, Vector3(0, 0.5, 0), 0.5, 0.1, "a8c8ff", 0.9, true]}
const _SO_PECA := "bolha"      # só nas peças: não aparece na lista de efeitos da mesa
var _nos := {}; var _ch := ""

func aplicar(e: Dictionary, area: Vector3, k: float, cor_nuvem := Color("e6ebf4")) -> void:
	var fr: float = Dados.cfg.particulas; var ch := "%s%s%s%s%s%s" % [e, area, k, fr, Dados.cfg.parado, cor_nuvem]
	if ch == _ch: return
	_ch = ch
	for x in _nos.values(): x.queue_free()
	_nos = {}
	for x in e:
		var f: float = clampf(float(e[x]), 0, 1)
		if f <= 0.01 or Dados.cfg.parado and J.has(x): continue
		if J.has(x): _nos[x] = _solta(x, maxi(4, int(J[x][0] * f * f * fr * 1.6)), area, k)
		elif x == "nuvem": _nos[x] = _nuvens(f, area, cor_nuvem, fr)
		elif x == "bruma": var n := Especial.flocos(int((20 + 50 * f) * lerpf(0.5, 1.0, fr)), Vector3(area.x * 1.15, area.y * 0.05, area.z * 1.15), maxf(area.x, area.z) * 0.26, cor_nuvem, 0.16 + 0.34 * f, 5); n.position.y = area.y * 0.05; _nos[x] = n
	for x in _nos.values(): add_child(x)
func _nuvens(f: float, area: Vector3, cor: Color, fr: float) -> Node3D:
	var g := Node3D.new(); var r := RandomNumberGenerator.new(); r.seed = 8; var n := int(4 + f * 9)
	for i in n: var a := TAU * i / n + r.randf() * 0.4; var t := maxf(area.x, area.z) * r.randf_range(0.14, 0.24); var c := Especial.flocos(int(18 * lerpf(0.5, 1.0, fr)), Vector3(t * 2.0, t * 0.55, t * 1.1), t * 0.9, cor, 0.55 + 0.35 * f, i + 3); c.position = Vector3(cos(a) * area.x * r.randf_range(0.62, 0.9), area.y * r.randf_range(0.35, 0.8), sin(a) * area.z * r.randf_range(0.62, 0.9)); g.add_child(c)
	return g
func _process(dt: float) -> void: if _nos.has("nuvem") and not Dados.cfg.parado: _nos.nuvem.rotation.y += dt * 0.008
func vivo() -> bool: return not _nos.is_empty()

static var _bola: Texture2D
# Uma bolinha macia, usada por todas as partículas.
static func bola() -> Texture2D:
	if _bola == null: var g2 := Gradient.new(); g2.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)]); var tx := GradientTexture2D.new(); tx.gradient = g2; tx.fill = GradientTexture2D.FILL_RADIAL; tx.fill_from = Vector2(0.5, 0.5); tx.fill_to = Vector2(1, 0.5); tx.width = 32; tx.height = 32; _bola = tx
	return _bola
func _solta(t: String, n: int, area: Vector3, k: float) -> GPUParticles3D:
	var q: Array = J[t]; var a := GPUParticles3D.new(); a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(area.x * 0.6, area.y * 0.5, area.z * 0.6); pm.gravity = Vector3.ZERO; var v: Vector3 = q[2] * k
	pm.direction = v.normalized() if v != Vector3.ZERO else Vector3.UP; pm.spread = (4.0 if t == "chuva" else 20.0) if v != Vector3.ZERO else 180.0; pm.initial_velocity_min = maxf(v.length() * 0.7, 0.3 * k); pm.initial_velocity_max = maxf(v.length() * 1.2, 0.8 * k); pm.scale_min = 0.5; pm.scale_max = 1.3
	if q[3] > 0 and not Cenario.leve(): pm.turbulence_enabled = true; pm.turbulence_noise_strength = q[3] * k; pm.turbulence_noise_scale = 3.0; pm.turbulence_influence_min = 0.02; pm.turbulence_influence_max = 0.08
	var gr := Gradient.new(); gr.offsets = PackedFloat32Array([0.0, 0.15, 0.8, 1.0]); gr.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)]); var gt := GradientTexture1D.new(); gt.gradient = gr; pm.color_ramp = gt
	var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.vertex_color_use_as_albedo = true; mt.albedo_color = Color(Color(q[5]), q[6]); mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if q[7] else BaseMaterial3D.BLEND_MODE_MIX
	bola()
	var qm := QuadMesh.new(); var s: float = q[4] * 2.0 * sqrt(k); qm.size = Vector2.ONE * s
	if t == "chuva": qm.size = Vector2(s * 0.35, s * 16.0); a.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.albedo_texture = _bola
	elif t == "folha": qm.size = Vector2(s, s * 0.6); pm.angle_min = -180; pm.angle_max = 180; pm.angular_velocity_min = -140; pm.angular_velocity_max = 140; pm.particle_flag_rotate_y = true; pm.hue_variation_min = -0.06; pm.hue_variation_max = 0.08; mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	else: mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; mt.albedo_texture = _bola
	mt.render_priority = 14; qm.material = mt; a.draw_pass_1 = qm; a.process_material = pm; a.amount = n; a.lifetime = q[1]; a.preprocess = q[1]; if Cenario.leve(): a.preprocess = q[1] * 0.4; a.fixed_fps = 20      # no PC fraco a conta das partículas roda menos vezes
	a.position.y = area.y * 0.45; a.visibility_aabb = AABB(-area, area * 2.0); a.local_coords = false; return a
