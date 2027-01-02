extends SceneTree
# Roda sem janela, chamado por ferramentas/conversor/importar.py.
# temp.glb -> modelo.scn: sem luzes e câmeras, texturas compactadas, versões leves, forma de clique e medidas.

const LADO_MAXIMO := 2048

func _init() -> void:
	var pasta: String = OS.get_cmdline_user_args()[0]
	var erro := preparar(pasta)
	if erro != "": printerr(erro)
	quit(0 if erro == "" else 1)

func preparar(pasta: String) -> String:
	var doc := GLTFDocument.new(); var est := GLTFState.new()
	if doc.append_from_file(pasta + "/temp.glb", est) != OK: return "o Godot não leu o arquivo convertido"
	var raiz: Node = doc.generate_scene(est)
	if raiz == null: return "arquivo sem cena"
	for x in raiz.find_children("*", "Light3D", true, false) + raiz.find_children("*", "Camera3D", true, false):
		x.get_parent().remove_child(x); x.free()
	var malhas: Array[MeshInstance3D] = []
	juntar(raiz, malhas)
	if malhas.is_empty(): return "arquivo sem malha"
	for a in raiz.find_children("*", "AnimationPlayer", true, false):      # a medida é a da pose que aparece, não a do esqueleto parado
		var nomes := Array(a.get_animation_list()).filter(func(x): return x != "RESET")
		if not nomes.is_empty(): primeira_pose(a.get_animation(nomes[0]), a.get_node(a.root_node) if a.has_node(a.root_node) else raiz)
		break
	var feitas := {}; var texturas := {}; var pontos := PackedVector3Array(); var caixa := AABB(); var primeiro := true; var partes := []
	for m in malhas:
		if not feitas.has(m.mesh): feitas[m.mesh] = leve(m.mesh, texturas, m.skin != null)
		var meus := PackedVector3Array(); amostrar(m, raiz, meus)
		m.mesh = feitas[m.mesh]
		for i in m.get_surface_override_material_count():
			var o := m.get_surface_override_material(i)
			if o is BaseMaterial3D: material(o, texturas)
		if meus.is_empty(): continue
		var b := AABB(meus[0], Vector3.ZERO)
		for q in meus: b = b.expand(q)
		caixa = b if primeiro else caixa.merge(b); primeiro = false; pontos.append_array(meus)
		partes.append({"no": str(raiz.get_path_to(m)), "nome": str(m.name), "caixa": [b.position.x, b.position.y, b.position.z, b.size.x, b.size.y, b.size.z]})
	if caixa.size.length() < 0.0000001 or not caixa.size.is_finite(): return "modelo sem tamanho"
	for a in raiz.find_children("*", "AnimationPlayer", true, false):
		for n in a.get_animation_list(): a.get_animation(n).loop_mode = Animation.LOOP_LINEAR; PecaCena.alisar_ani(a.get_animation(n))
	donos(raiz, raiz)
	var cena := PackedScene.new()
	if cena.pack(raiz) != OK or ResourceSaver.save(cena, pasta + "/modelo.scn", ResourceSaver.FLAG_COMPRESS) != OK: return "não consegui gravar o modelo"
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(pasta + "/info.tmp"))
	info.caixa = [caixa.position.x, caixa.position.y, caixa.position.z, caixa.size.x, caixa.size.y, caixa.size.z]
	info.casco = casco(pontos, caixa); info.partes = partes
	var f := FileAccess.open(pasta + "/info.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(info)); f.close()
	DirAccess.remove_absolute(pasta + "/info.tmp")
	raiz.free()
	return ""

func juntar(n: Node, l: Array[MeshInstance3D]) -> void:
	if n is MeshInstance3D and n.mesh and n.mesh.get_surface_count() > 0: l.append(n)
	for c in n.get_children(): juntar(c, l)

func donos(n: Node, raiz: Node) -> void:
	for c in n.get_children(): c.owner = raiz; donos(c, raiz)

func transformar(n: Node, raiz: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	while n != null:
		if n is Node3D: t = n.transform * t
		if n == raiz: break
		n = n.get_parent()
	return t

func leve(m: Mesh, tx: Dictionary, esq := false) -> Mesh:
	for s in m.get_surface_count():
		var mt := m.surface_get_material(s)
		if mt == null:
			mt = StandardMaterial3D.new(); mt.albedo_color = Color(1, 1, 1); mt.roughness = 0.8
			m.surface_set_material(s, mt)
		if mt is BaseMaterial3D: material(mt, tx)
	if not (m is ArrayMesh) or m.get_blend_shape_count() > 0: return m
	# versão leve só em malha pesada e sem esqueleto: em modelo simples ela come perna e rosto, e com esqueleto o motor erra a distância de troca
	var tri := 0
	for s in m.get_surface_count(): var ix = m.surface_get_arrays(s)[Mesh.ARRAY_INDEX]; tri += (ix.size() if ix != null else m.surface_get_array_len(s)) / 3
	if esq or tri < 8000: return m
	var im := ImporterMesh.from_mesh(m)
	im.generate_lods(25, 60, [])
	var n := im.get_mesh()
	return n if n else m

func material(m: BaseMaterial3D, tx: Dictionary) -> void:
	if m.has_meta("pronto"): return
	m.set_meta("pronto", true)
	# escultura sem pintura nenhuma: cor de resina, para o relevo aparecer
	if m.albedo_texture == null and not m.vertex_color_use_as_albedo and m.albedo_color.get_luminance() > 0.88:
		m.albedo_color = Color(0.62, 0.60, 0.57, m.albedo_color.a); m.metallic = 0.0; m.roughness = 0.75
	for p in [BaseMaterial3D.TEXTURE_ALBEDO, BaseMaterial3D.TEXTURE_METALLIC, BaseMaterial3D.TEXTURE_ROUGHNESS, BaseMaterial3D.TEXTURE_NORMAL, BaseMaterial3D.TEXTURE_EMISSION, BaseMaterial3D.TEXTURE_AMBIENT_OCCLUSION]:
		var t := m.get_texture(p)
		if t == null: continue
		var ch := [t, p == BaseMaterial3D.TEXTURE_NORMAL]
		if not tx.has(ch): tx[ch] = compactar(t, ch[1])
		m.set_texture(p, tx[ch])

func compactar(t: Texture2D, normal: bool) -> Texture2D:
	var i := t.get_image()
	if i == null or i.is_empty(): return t
	if i.is_compressed(): return t
	var maior := maxi(i.get_width(), i.get_height()); var e := minf(1.0, float(LADO_MAXIMO) / maior)
	# a compactação trabalha em blocos de 4x4
	var w := maxi(4, int(round(i.get_width() * e / 4.0)) * 4); var h := maxi(4, int(round(i.get_height() * e / 4.0)) * 4)
	i.clear_mipmaps()
	if w != i.get_width() or h != i.get_height(): i.resize(w, h, Image.INTERPOLATE_LANCZOS)
	i.generate_mipmaps(normal)
	i.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_NORMAL if normal else Image.COMPRESS_SOURCE_GENERIC)
	var r := ImageTexture.create_from_image(i); r.set_meta("marca", PecaCena.digital(i.get_data()) + str(i.get_size())); return r

func primeira_pose(an: Animation, base: Node) -> void:
	for k in an.get_track_count():
		if an.track_get_key_count(k) == 0: continue
		var cam := an.track_get_path(k); var n := base.get_node_or_null(NodePath(cam.get_concatenated_names())); var tp := an.track_get_type(k)
		if n is Skeleton3D and cam.get_subname_count() > 0:
			var o: int = n.find_bone(cam.get_subname(0))
			if o < 0: continue
			if tp == Animation.TYPE_POSITION_3D: n.set_bone_pose_position(o, an.track_get_key_value(k, 0))
			elif tp == Animation.TYPE_ROTATION_3D: n.set_bone_pose_rotation(o, an.track_get_key_value(k, 0))
			elif tp == Animation.TYPE_SCALE_3D: n.set_bone_pose_scale(o, an.track_get_key_value(k, 0))
		elif n is Node3D:
			if tp == Animation.TYPE_POSITION_3D: n.position = an.track_get_key_value(k, 0)
			elif tp == Animation.TYPE_ROTATION_3D: n.quaternion = an.track_get_key_value(k, 0)
			elif tp == Animation.TYPE_SCALE_3D: n.scale = an.track_get_key_value(k, 0)

# Pontos da malha onde eles aparecem de verdade: com esqueleto, cada ponto acompanha os ossos.
func amostrar(m: MeshInstance3D, raiz: Node, pts: PackedVector3Array) -> void:
	var esq: Skeleton3D = m.get_node_or_null(m.skeleton) as Skeleton3D if m.skin else null; var tr := transformar(esq if esq else m, raiz); var mats: Array[Transform3D] = []
	if esq:
		var g: Array[Transform3D] = []; g.resize(esq.get_bone_count()); var pronto := {}
		for o in esq.get_bone_count():
			var linha := [o]; var pai := esq.get_bone_parent(o)
			while pai >= 0 and not pronto.has(pai): linha.append(pai); pai = esq.get_bone_parent(pai)
			while not linha.is_empty(): var x: int = linha.pop_back(); var q := esq.get_bone_parent(x); g[x] = g[q] * esq.get_bone_pose(x) if q >= 0 else esq.get_bone_pose(x); pronto[x] = true
		for i in m.skin.get_bind_count():
			var o := m.skin.get_bind_bone(i)
			if o < 0: o = esq.find_bone(m.skin.get_bind_name(i))
			mats.append((g[o] if o >= 0 else Transform3D.IDENTITY) * m.skin.get_bind_pose(i))
	for s in m.mesh.get_surface_count():
		var ar := m.mesh.surface_get_arrays(s); var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]; var passo := maxi(1, v.size() / 20000)
		if not esq or ar[Mesh.ARRAY_BONES] == null:
			for i in range(0, v.size(), passo): pts.append(tr * v[i])
			continue
		var os: PackedInt32Array = ar[Mesh.ARRAY_BONES]; var ps: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]; var n := os.size() / v.size()
		for i in range(0, v.size(), passo):
			var q := Vector3.ZERO; var tot := 0.0
			for k in n:
				var w := ps[i * n + k]
				if w > 0.0: q += (mats[os[i * n + k]] * v[i]) * w; tot += w
			pts.append(tr * (q / tot if tot > 0.0 else v[i]))

# Forma simples para o clique: os pontos mais afastados em 96 direções, medidos de 0 a 1 dentro da caixa.
func casco(pts: PackedVector3Array, cx: AABB) -> Array:
	var usados := {}
	for k in 96:
		var y := 1.0 - 2.0 * (k + 0.5) / 96.0; var r := sqrt(1.0 - y * y); var a := k * 2.399963
		var d := Vector3(cos(a) * r, y, sin(a) * r); var melhor := -INF; var qual := 0
		for i in pts.size():
			var q := pts[i].dot(d)
			if q > melhor: melhor = q; qual = i
		usados[qual] = true
	var s := []
	for i in usados: s.append_array([snappedf(pts[i].x, 0.0001), snappedf(pts[i].y, 0.0001), snappedf(pts[i].z, 0.0001)])
	return s
