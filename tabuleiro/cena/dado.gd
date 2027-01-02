class_name Dado
# A forma de cada dado e o material de cada estilo. Os dois vêm da lista da Ficha Definitiva (prontos/dados3d.json).
const PADROES := {"manchas": 1, "amassado": 1, "furos": 1, "madeira": 2, "gravura": 3, "runas": 3, "estrelas": 4, "rachas": 5, "rachas_finas": 5, "gosma": 6, "bolhas": 6, "geada": 7, "facetas": 7, "acucar": 7, "veias": 8, "marmore": 8, "arcoiris": 9, "raios": 10, "listras": 11, "pelo": 12, "confeitos": 13, "milho": 13, "hexagonos": 14, "espiral": 15, "ondas": 16, "talhos": 17, "calda": 18}
const LETRA := {4: 0.42, 6: 0.98, 8: 0.86, 10: 0.74, 12: 0.90, 20: 0.84}
static var _db := {}; static var _ms := {}; static var _mt := {}; static var _fo := {}
static func db() -> Dictionary:
	if _db.is_empty():
		_db = JSON.parse_string(FileAccess.get_file_as_string("res://prontos/dados3d.json"))
		for k in _db.formas: for f in _db.formas[k].f: f.b = Basis(Vector3(f.m[0], f.m[1], f.m[2]), Vector3(f.m[3], f.m[4], f.m[5]), Vector3(f.m[6], f.m[7], f.m[8])).orthonormalized(); f.cc = _v(f.c)
		for k in _db.formas: _db.formas[k].p = _db.formas[k].v.map(_v)
	return _db
static func _v(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
static func estilos() -> Array: return db().estilos
static func estilo(id: String) -> Dictionary:
	for e in estilos(): if e.id == id: return e
	return estilos()[10]
static func forma_de(l: int) -> int:
	if absi(l) == 100: return 10
	if l == 2 or l == 3: return 6
	for k in [4, 6, 8, 10, 12, 20]: if l <= k: return k
	return 20
# O estilo escolhido para um dado de l lados, com as cores trocadas à mão. cf: {todos: {id, cores}, "20": {...}}
static func do_lado(cf: Dictionary, l: int) -> Dictionary:
	var x = cf.get(str(l), cf.get("todos", {})); if not x is Dictionary: x = {}
	var e := estilo(str(x.get("id", "ouro"))).duplicate(); var c = x.get("cores", {}); if c is Dictionary: for k in ["corpo", "corpo2", "aresta", "numero", "contorno", "cor_padrao"]: if c.get(k) is String and Color.html_is_valid(c[k]): e[k] = c[k]
	if x.get("fonte", "") is String and x.get("fonte", "") != "": e.fonte = x.fonte
	return e
static func fonte(n: String) -> Font:
	if not _fo.has(n): var f := SystemFont.new(); f.font_names = PackedStringArray([n, "Georgia", "Times New Roman"]); f.font_weight = 700 if not n in ["Old English Text MT", "Impact"] else 400; f.multichannel_signed_distance_field = false; _fo[n] = f
	return _fo[n]
static func rotulo(l: int, v: int) -> String:
	if l == -100: return "%d0" % (v % 10)      # a dezena do d100
	if l == -1: return str(v % 10)
	if l == 2 or l == 3: v = (v - 1) % l + 1
	return str(v)
# [malha, maior altura do meio até a ponta]. topo: o que a face de cima diz quando o dado tem mais lados que a forma.
static func malha(l: int, fo := "", topo := 0, halo := false) -> ArrayMesh:
	var k := "%d|%s|%d|%s%s" % [l, fo, topo, Cenario.leve(), halo]; if _ms.has(k): return _ms[k]
	var n := forma_de(l if l > 0 else 10); var fm: Dictionary = db().formas[str(n)]; var fa: Array = fm.f; var ps: Array = fm.p; var v := PackedVector3Array(); var nn := PackedVector3Array(); var u := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array(); var tam: float = fm.tam; var chan := 0.085
	var q := []; var dono := {}      # cantos recuados de cada face
	var tri := func(a: Array, b: Array, d: Array) -> void:
		var o := v.size(); var fora: Vector3 = (a[0] + b[0] + d[0]); var g: Vector3 = (b[0] - a[0]).cross(d[0] - a[0]); for x in ([a, b, d] if g.dot(fora) < 0.0 else [a, d, b]): v.append(x[0] * tam); nn.append(x[1]); u.append(x[2]); c.append(x[3])
		ix.append_array([o, o + 1, o + 2])
	for i in fa.size():
		var f: Dictionary = fa[i]; var b: Basis = f.b; var lp := []; var li := []
		for j in f.v: var pj: Vector3 = f.cc + (ps[int(j)] - f.cc) * (1.0 - chan); var d: Vector3 = pj - f.cc; lp.append([pj, b.z, Vector2(d.dot(b.x), d.dot(b.y)) / f.rin, Color(0, float(i) / fa.size(), 0)]); dono.get_or_add(int(j), []).append([i, lp.size() - 1])
		q.append(lp); var meio := [f.cc, b.z, Vector2.ZERO, Color(0, float(i) / fa.size(), 0)]
		for j in lp.size(): li = [lp[j], lp[(j + 1) % lp.size()]]; tri.call(meio, li[0], li[1])
	var ac := func(x: Array) -> Array: return [x[0], x[1], x[2], Color(1, x[3].g, 0)]
	for i in fa.size(): for h in range(i + 1, fa.size()):      # a quina entre duas faces
		var com := []; for j in fa[i].v.size(): for m in fa[h].v.size(): if int(fa[i].v[j]) == int(fa[h].v[m]): com.append([j, m])
		if com.size() == 2: var a: Array = ac.call(q[i][com[0][0]]); var b: Array = ac.call(q[i][com[1][0]]); var d: Array = ac.call(q[h][com[1][1]]); var e: Array = ac.call(q[h][com[0][1]]); tri.call(a, b, d); tri.call(a, d, e)
	for j in dono:      # as pontas
		var eixo: Vector3 = (ps[j] as Vector3).normalized(); var r := eixo.cross(Vector3.UP if absf(eixo.y) < 0.9 else Vector3.RIGHT).normalized(); var r2 := eixo.cross(r); var l2: Array = dono[j].map(func(x): return ac.call(q[x[0]][x[1]])); l2.sort_custom(func(a, b): return atan2(a[0].dot(r2), a[0].dot(r)) < atan2(b[0].dot(r2), b[0].dot(r)))
		for m in range(1, l2.size() - 1): tri.call(l2[0], l2[m], l2[m + 1])
	var me := ArrayMesh.new(); var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_NORMAL] = nn; ar[Mesh.ARRAY_TEX_UV] = u; ar[Mesh.ARRAY_COLOR] = c; ar[Mesh.ARRAY_INDEX] = ix; me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); _numeros(me, l, n, fm, fo, topo)
	if halo: _gordo = true; _numeros(me, l, n, fm, fo, topo); _gordo = false
	_ms[k] = me; return me
# Os números são desenho de verdade em cima da face: ficam nítidos de qualquer distância.
static func _numeros(me: ArrayMesh, l: int, n: int, fm: Dictionary, fo: String, topo: int) -> void:
	var v := PackedVector3Array(); var nn := PackedVector3Array(); var tam: float = fm.tam
	for f in fm.f:
		var b: Basis = f.b
		if n == 4:
			for j in f.v: var d: Vector3 = (fm.p[int(j)] - f.cc).normalized(); _texto(v, nn, str(int(j) + 1), fo, Basis(d.cross(b.z), d, b.z), (f.cc + d * f.rin * 0.98) * tam + b.z * 0.012, f.rin * LETRA[4] * 1.35 * tam)
			continue
		var t := rotulo(l, topo if topo > 0 and int(f.val) == n else int(f.val))
		if n == 6 and fo == "pontos": _pontos(v, nn, int(f.val), b, f.cc * tam + b.z * 0.012, f.rin * tam); continue
		_texto(v, nn, t, fo, b, f.cc * tam + b.z * 0.012, f.rin * LETRA[n] * tam * (1.0 if t.length() == 1 else 0.84 if t.length() == 2 else 0.6)); if t in ["6", "9"] and n >= 8: _barra(v, nn, b, f.cc * tam + b.z * 0.012 - b.y * f.rin * LETRA[n] * tam * 0.60, f.rin * tam * 0.20)
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_NORMAL] = nn; me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
static var _gordo := false      # o contorno: o mesmo número mais grosso, um tico abaixo
static func _texto(v: PackedVector3Array, nn: PackedVector3Array, t: String, fo: String, b: Basis, o: Vector3, h: float) -> void:
	var m := TextMesh.new(); m.text = t; m.font = fonte(fo if fo != "pontos" else ""); m.font_size = 48
	m.pixel_size = 0.01; m.depth = 0.0; m.curve_step = 1.2 if not Cenario.leve() else 3.0; var ar := m.get_mesh_arrays(); if ar.is_empty() or ar[0].is_empty(): return
	var c := m.get_aabb(); var k := h / maxf(c.size.y, 0.01); if t == "1": k *= 0.96
	var me := c.get_center(); var ps: PackedVector3Array = ar[0]; var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX]; var no: PackedVector3Array = ar[Mesh.ARRAY_NORMAL]
	var ds := [Vector3.ZERO]; if _gordo: ds = range(8).map(func(a): return b * Vector3(cos(TAU * a / 8.0) * h * 0.075, sin(TAU * a / 8.0) * h * 0.075, -0.006))
	for d in ds: for i in ix: if no[i].z > 0.1: v.append(o + d + b * ((ps[i] - Vector3(me.x, me.y, ps[i].z)) * k)); nn.append(b.z)
static func _barra(v: PackedVector3Array, nn: PackedVector3Array, b: Basis, o: Vector3, l: float) -> void:
	for p in [[-1, -1], [-1, 1], [1, 1], [-1, -1], [1, 1], [1, -1]]: v.append(o + b.x * l * p[0] + b.y * l * 0.16 * p[1]); nn.append(b.z)
static func _pontos(v: PackedVector3Array, nn: PackedVector3Array, n: int, b: Basis, o: Vector3, r: float) -> void:
	for p in {1: [[0, 0]], 2: [[-1, 1], [1, -1]], 3: [[-1, 1], [0, 0], [1, -1]], 4: [[-1, 1], [1, 1], [-1, -1], [1, -1]], 5: [[-1, 1], [1, 1], [-1, -1], [1, -1], [0, 0]], 6: [[-1, 1], [1, 1], [-1, -1], [1, -1], [-1, 0], [1, 0]]}[n]:
		for k in 14: for a in [-1.0, k + 1.0, float(k)]: var e := Vector2.ZERO if a < 0.0 else Vector2.from_angle(TAU * a / 14.0) * 0.17; v.append(o + b.x * (p[0] * 0.48 + e.x) * r + b.y * (p[1] * 0.48 + e.y) * r); nn.append(b.z)
static func materiais(e: Dictionary, apagado := false) -> Array:
	var k := str([e.id, e.corpo, e.corpo2, e.aresta, e.numero, e.cor_padrao, e.contorno, apagado]); if _mt.has(k): return _mt[k]
	var m := Recursos._novo("dado"); for x in ["corpo", "corpo2", "aresta"]: m.set_shader_parameter(x, Color(e[x]))
	m.set_shader_parameter("cor_p", Color(e.cor_padrao)); m.set_shader_parameter("aura", Color(e.aura) if e.aura != "" else Color.BLACK); m.set_shader_parameter("brilho", float(e.brilho)); m.set_shader_parameter("metal", float(e.metal)); m.set_shader_parameter("solido", float(e.alpha)); m.set_shader_parameter("padrao", PADROES.get(e.padrao, 0)); m.set_shader_parameter("some", 1.0 if apagado else 0.0)
	var t := StandardMaterial3D.new(); t.albedo_color = Color(e.numero).darkened(0.5 if apagado else 0.0); t.roughness = 0.45; t.metallic_specular = 0.3; t.emission_enabled = true; t.emission = Color(e.numero); t.emission_energy_multiplier = 0.0 if apagado else 0.9 if e.aura != "" else 0.22
	if _mt.size() > 80: _mt.clear()
	var h: StandardMaterial3D = null; if e.contorno != "": h = t.duplicate(); h.albedo_color = Color(e.contorno).darkened(0.5 if apagado else 0.0); h.emission = h.albedo_color
	_mt[k] = [m, t, h]; return _mt[k]
# Um dado pronto: o nó com a malha e os dois materiais.
static func no(l: int, e: Dictionary, r: float, topo := 0, apagado := false) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = malha(l, "pontos" if e.padrao == "pontos" else str(e.fonte), topo, e.contorno != "" and not Cenario.leve()); vestir(n, e, apagado); n.scale = Vector3.ONE * r; return n
static func vestir(n: MeshInstance3D, e: Dictionary, apagado := false) -> void: var m := materiais(e, apagado); for k in n.mesh.get_surface_count(): n.set_surface_override_material(k, m[k])
# Os cantos, para saber onde o dado encosta no chão.
static func cantos(l: int) -> Array: var fm: Dictionary = db().formas[str(forma_de(l if l > 0 else 10))]; return fm.p.map(func(x): return x * fm.tam * 0.955)
# Como o dado para: o valor para cima e o número de frente para quem olha. longe: direção da câmera para a mesa.
static func parado(l: int, valor: int, longe: Vector3) -> Basis:
	var n := forma_de(l if l > 0 else 10); var fm: Dictionary = db().formas[str(n)]; var w := Vector3(longe.x, 0, longe.z).normalized()
	if n == 4:
		var p: Vector3 = (fm.p[valor - 1] as Vector3).normalized(); var f: Dictionary = fm.f.filter(func(x): return x.v.any(func(j): return int(j) == valor - 1))[0]; var h: Vector3 = (f.b.z - p * f.b.z.dot(p)).normalized()
		return Basis((-w).cross(Vector3.UP).normalized() * -1.0, Vector3.UP, -w) * Basis(h.cross(p).normalized() * -1.0, p, h).inverse()
	var alvo := (valor + 9) % 10 + 1 if l < 0 else valor if valor <= n else n
	for f in fm.f: if int(f.val) == alvo: return Basis(w.cross(Vector3.UP), w, Vector3.UP) * (f.b as Basis).inverse()
	return Basis.IDENTITY
