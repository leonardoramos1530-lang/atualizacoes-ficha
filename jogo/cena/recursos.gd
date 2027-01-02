class_name Recursos
# As pinturas e os materiais que o mundo todo divide. Carregados uma vez só.
static var cor: TextureLayered; static var rel: TextureLayered; static var ruido: Texture2D; static var folhas: Texture2D
static var mats := {}
static func abrir() -> void:
	if cor: return
	cor = load("res://texturas/piso_cor.png"); rel = load("res://texturas/piso_rel.png"); ruido = load("res://texturas/ruido.png"); folhas = load("res://texturas/folhas.png")
static func _novo(sh: String) -> ShaderMaterial: abrir(); var m := ShaderMaterial.new(); m.shader = load("res://cena/%s.gdshader" % sh); m.set_shader_parameter("piso_cor", cor); m.set_shader_parameter("piso_rel", rel); m.set_shader_parameter("ruido", ruido); return m
# Material pelo nome que a peça traz do arquivo.
static func mat(n: String) -> Material:
	if mats.has(n): return mats[n]
	var m: ShaderMaterial
	match n:
		"veg", "mato": m = _novo("folhagem"); m.set_shader_parameter("folhas", folhas); m.set_shader_parameter("mato", 1.0 if n == "mato" else 0.0)
		"terreno", "longe": m = _novo("terreno"); m.set_shader_parameter("longe", n == "longe")
		"obra", "casa_longe", "astral": m = _novo(n)
		_:
			m = _novo("pedra"); m.set_shader_parameter("camada", float({"muro": 8, "basalto": 5, "cristal": 12, "brilha": 12, "topo": 0, "gelo": 14, "pedra": 8}.get(n, 8))); m.set_shader_parameter("brilho", {"cristal": 0.55, "brilha": 0.45}.get(n, 0.0)); m.set_shader_parameter("neva", not n in ["cristal", "brilha"]); m.set_shader_parameter("escala", {"muro": 0.5, "cristal": 0.6, "topo": 0.3, "gelo": 0.2, "penhasco_ilha": 0.085}.get(n, 0.28))
	mats[n] = m; return m
static var _malhas := {}
static func malha(n: String) -> Mesh:
	if _malhas.is_empty():
		var g := GLTFDocument.new(); var st := GLTFState.new()
		if g.append_from_file(Prontos.pasta() + "/mundo.glb", st) == OK:
			var r := g.generate_scene(st)
			for x in r.find_children("*", "MeshInstance3D", true, false):
				var me: Mesh = x.mesh; var nm := str(x.name)
				for k in me.get_surface_count(): var q: Material = me.surface_get_material(k); var mn: String = q.resource_name if q else "veg"; me.surface_set_material(k, mat("mato" if mn == "veg" and nm in ["capim", "capim_seco", "flor", "junco", "samambaia"] else mn))
				_malhas[nm] = me
			r.free()
	if _malhas.has(n): return _malhas[n]
	if Montar.e(n): _malhas[n] = Montar.malha(n); return _malhas[n]
	if n.begins_with("pronto:"): var c = Prontos.cena(n); if c: _malhas[n] = _solta(c)
	return _malhas.get(n)
static func _solta(c: PackedScene) -> Mesh:
	var q := c.instantiate(); var m: Mesh = null
	for x in q.find_children("*", "MeshInstance3D", true, false): m = aliviar(x.mesh); break
	q.free(); return m
# Versões com menos triângulos para quando a peça está longe.
static func aliviar(me: Mesh) -> Mesh:
	if not me is ArrayMesh: return me
	var im := ImporterMesh.new(); for k in me.get_surface_count(): im.add_surface(me.surface_get_primitive_type(k), me.surface_get_arrays(k), [], {}, me.surface_get_material(k))
	im.generate_lods(40.0, 60.0, []); return im.get_mesh()
# A peça pronta no tamanho em que ela aparece na mesa.
static var _pt := {}
static func ajuste(n: String) -> Transform3D:
	if not n.begins_with("pronto:"): return Transform3D.IDENTITY
	if not _pt.has(n): var i = Prontos.info(n); var c: Array = i.caixa; var al: float = i.tamanho * 1.5; var k: float = minf(al * 0.9 / maxf(c[3], c[5]), al * 1.25 / c[4]) * i.escala; _pt[n] = Transform3D(Basis.from_scale(Vector3.ONE * k), -Vector3(c[0] + c[3] / 2, c[1], c[2] + c[5] / 2) * k)
	return _pt[n]
