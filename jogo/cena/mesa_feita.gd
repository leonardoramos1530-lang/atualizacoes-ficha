class_name MesaFeita
extends Node3D
# O corpo da mesa: tampo na forma escolhida, borda de perfil varrido, enfeites, saia e pés. Também faz a moldura dos quadros.
# Medidas em "larguras de borda". Enfeites e pés vêm de prontos/mesa.glb (arte_fontes/mesa_pecas.py).

# nome, perfil, superfície do corpo, canto, enfeite do meio, distância entre enfeites, cor do corpo, metal, brilho
const BORDAS := {"lisa": ["Lisa", "boleada", 1, "", "", 0.0, "3a2a20", "b08a3a", "ffb050"], "moldura": ["Moldura", "degraus", 1, "", "", 0.0, "4a2f1e", "b08a3a", "ffb050"], "entalhada": ["Entalhada", "degraus", 1, "c_ouro", "m_flor", 2.2, "5a2f1f", "9a7038", "7a3020"], "medieval": ["Medieval", "viga", 1, "c_ferro", "m_cinta", 5.0, "53351f", "5c5f68", "ffb050"], "lanternas": ["Taverna", "viga", 1, "c_lanterna", "m_cinta", 6.0, "4a2c19", "8a6a35", "ffb45a"],
	"real": ["Real", "degraus", 1, "c_ouro", "m_ouro", 2.6, "4a1717", "d8a83c", "c22a2a"], "castelo": ["Castelo", "viga", 2, "c_torre", "m_ameia", 1.25, "7c7a75", "4a5f86", "ffc36a"], "ossos": ["Ossos", "viga", 4, "c_caveira", "m_osso", 1.5, "cfc3a4", "5a4a38", "ff5a2a"], "gelo": ["Gelo", "facetas", 5, "c_cristal", "m_cristal", 2.2, "7fb2d8", "c8e6f8", "8fdcff"], "infernal": ["Infernal", "facetas", 2, "c_chifre", "m_espinho", 1.5, "2b2022", "6d1f1a", "ff5a1e"],
	"raizes": ["Raízes", "boleada", 6, "c_raiz", "m_raiz", 1.0, "5a432c", "4f8a3a", "7af0c0"], "draconica": ["Dracônica", "boleada", 7, "c_garra", "m_escama", 1.0, "7a2420", "c99a3a", "ffb43a"], "nautica": ["Náutica", "viga", 1, "c_leme", "m_corda", 1.0, "4d3a2a", "c8a45a", "ffd88a"], "engrenagens": ["Engrenagens", "degraus", 3, "c_engre", "m_engre", 2.0, "6b4a2c", "b9853c", "ffb050"], "arcana": ["Arcana", "facetas", 2, "c_runa", "m_runa", 2.0, "3a3550", "8a7ac8", "7ab0ff"], "futurista": ["Futurista", "facetas", 3, "c_placa", "m_placa", 2.0, "2a323d", "8fa3b8", "3fd8ff"], "sem": ["Sem borda", "", 0, "", "", 0.0, "3a2a20", "b08a3a", "ffb050"]}
const PES := {"reto": ["Retos", 0], "torneado": ["Torneados", 0], "garra": ["Garras", 0], "coluna": ["Colunas", 2], "osso": ["Ossos", 4], "raiz": ["Raízes", 6], "cristal": ["Cristais", 5], "ferro": ["Ferro", 3], "barril": ["Barris", 1], "dragao": ["Dragão", 7], "engre": ["Engrenagens", 3], "placa": ["Futuristas", 3], "torre": ["Torres", 2], "corda": ["Mastros", 1], "sem": ["Flutua", 0]}
const COMBINA := {"lisa": "reto", "moldura": "torneado", "entalhada": "garra", "medieval": "barril", "lanternas": "barril", "real": "garra", "castelo": "torre", "ossos": "osso", "gelo": "cristal", "infernal": "ferro", "raizes": "raiz", "draconica": "dragao", "nautica": "corda", "engrenagens": "engre", "arcana": "coluna", "futurista": "placa", "sem": "reto"}
# mesas prontas: nome, tampo, borda, forma
const CONJUNTOS := [["Taverna", "madeira", "lanternas"], ["Salão do rei", "feltro_vinho", "real"], ["Castelo", "pedra", "castelo"], ["Mesa de guerra", "pergaminho", "medieval"], ["Ermos gelados", "gelo", "gelo"], ["Avernus", "brasa", "infernal"], ["Cripta", "pedra_escura", "ossos"], ["Bosque feérico", "grama", "raizes"], ["Covil do dragão", "ouro_velho", "draconica"], ["Convés", "escura", "nautica"], ["Oficina", "metal", "engrenagens"], ["Torre do mago", "estrelas", "arcana"], ["Futurista", "futurista", "futurista"], ["Biblioteca", "couro", "entalhada"], ["Mármore", "marmore", "moldura"], ["Simples", "minimalista", "lisa"]]
const PERFIS := {"boleada": [[0, -.06], [0, .1], [.05, .18], [.14, .22], [.5, .24], [.84, .22], [.95, .16], [1, .05], [1, -.72], [.95, -.86], [.84, -.94]], "degraus": [[0, -.06], [0, .07], [.07, .07], [.12, .15], [.2, .2], [.25, .23], [.75, .23], [.8, .2], [.88, .13], [.93, .05], [1, .03], [1, -.1], [.94, -.14], [.94, -.24], [.98, -.3], [.98, -.66], [.92, -.74], [.9, -.82], [.8, -.94]], "viga": [[0, -.06], [0, .17], [.05, .22], [.95, .22], [1, .17], [1, -.86], [.95, -.92]], "facetas": [[0, -.06], [0, .05], [.16, .22], [.84, .22], [1, .0], [1, -.5], [.72, -.94]]}
static var _pecas := {}
static func peca(n: String) -> Mesh:
	if _pecas.is_empty():
		var g := GLTFDocument.new(); var st := GLTFState.new()
		if g.append_from_file(Prontos.pasta() + "/mesa.glb", st) == OK:
			var r := g.generate_scene(st)
			for m in r.find_children("*", "MeshInstance3D", true, false): _pecas[str(m.name)] = m.mesh
			r.free()
	return _pecas.get(n)
static var _sh: Shader
static func material(tipo: int, cor: Color, esc: float, luz := 1.0) -> ShaderMaterial:
	if _sh == null: _sh = load("res://cena/mesa_corpo.gdshader")
	var m := ShaderMaterial.new(); m.shader = _sh; m.set_shader_parameter("tipo", tipo); m.set_shader_parameter("cor", cor); m.set_shader_parameter("esc", esc); m.set_shader_parameter("luz", luz); return m
# O contorno da área de jogo: pontos e, em cada um, para onde a borda cresce.
static func contorno(forma: String, w: float, d: float) -> Array:
	var p := PackedVector2Array()
	if forma == "redonda": for k in 72: p.append(Vector2(cos(TAU * k / 72) * w / 2, sin(TAU * k / 72) * d / 2))
	elif forma == "oitavada": var c := minf(w, d) * 0.27; p = PackedVector2Array([Vector2(w / 2, -d / 2 + c), Vector2(w / 2, d / 2 - c), Vector2(w / 2 - c, d / 2), Vector2(-w / 2 + c, d / 2), Vector2(-w / 2, d / 2 - c), Vector2(-w / 2, -d / 2 + c), Vector2(-w / 2 + c, -d / 2), Vector2(w / 2 - c, -d / 2)])
	else: p = PackedVector2Array([Vector2(w / 2, -d / 2), Vector2(w / 2, d / 2), Vector2(-w / 2, d / 2), Vector2(-w / 2, -d / 2)])
	var m := PackedVector2Array(); var n := p.size()
	for k in n: var a := (p[k] - p[k - 1]).normalized(); var b := (p[(k + 1) % n] - p[k]).normalized(); var na := Vector2(a.y, -a.x); var nb := Vector2(b.y, -b.x); var s := na + nb; m.append(s / maxf(0.2, s.dot(na)))
	return [p, m]
static func dentro(forma: String, w: float, d: float, v: Vector2) -> bool:
	if forma == "redonda": return Vector2(v.x / maxf(w / 2, 0.01), v.y / maxf(d / 2, 0.01)).length() <= 1.0
	return Geometry2D.is_point_in_polygon(v, contorno(forma, w, d)[0]) if forma == "oitavada" else absf(v.x) <= w / 2 and absf(v.y) <= d / 2
static func chapa(forma: String, w: float, d: float) -> ArrayMesh:
	var p: PackedVector2Array = contorno(forma, w, d)[0]; var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var me := Vector2(0.5, 0.5); var ta := Vector2(maxf(w, 0.001), maxf(d, 0.001))
	for k in p.size(): var a := p[k]; var b := p[(k + 1) % p.size()]; v.append_array([Vector3.ZERO, Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y)]); uv.append_array([me, a / ta + me, b / ta + me])
	n.resize(v.size()); n.fill(Vector3.UP); var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_NORMAL] = n; ar[Mesh.ARRAY_TEX_UV] = uv; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); return m
# O perfil anda pelo contorno, com quina viva nos cantos.
static func varrer(ct: Array, perfil: Array, l: float) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var p: PackedVector2Array = ct[0]; var m: PackedVector2Array = ct[1]; var n := p.size(); var anda := 0.0; var liso := n > 20
	var arco := [0.0]; for k in range(1, perfil.size()): arco.append(arco[-1] + Vector2(perfil[k][0], perfil[k][1]).distance_to(Vector2(perfil[k - 1][0], perfil[k - 1][1])))
	for k in n:
		var q := (k + 1) % n; var comp := p[k].distance_to(p[q]); var t := (p[q] - p[k]).normalized(); var fora := Vector2(t.y, -t.x)
		for j in perfil.size() - 1:
			var e := Vector2(perfil[j + 1][0] - perfil[j][0], perfil[j + 1][1] - perfil[j][1]).normalized(); var c: Array = []
			for x in [[k, j], [q, j], [q, j + 1], [k, j + 1]]: var o: Vector2 = p[x[0]] + m[x[0]] * perfil[x[1]][0] * l; var f: Vector2 = m[x[0]].normalized() if liso else fora; c.append([Vector3(o.x, perfil[x[1]][1] * l, o.y), Vector3(-e.y * f.x, e.x, -e.y * f.y).normalized(), Vector2((anda + (comp if x[0] == q else 0.0) + (o - p[x[0]]).dot(t)) / l + 0.001, arco[x[1]] + 0.37 + k * 0.0), clampf(0.75 + perfil[x[1]][1] * 0.9, 0.42, 1.0) if perfil[x[1]][0] > 0.02 else 0.6])
			for i in [0, 1, 2, 0, 2, 3]: st.set_normal(c[i][1]); st.set_uv(c[i][2]); st.set_color(Color(c[i][3], c[i][3], c[i][3])); st.add_vertex(c[i][0])
		anda += comp
	return st.commit()

var _mats := {}
static func largura(w: float, d: float, k := 1.0) -> float: return (0.24 + 0.022 * maxf(w, d)) * k
func limpar() -> void: for x in get_children(): remove_child(x); x.queue_free()
func _vestir(n: GeometryInstance3D, me: Mesh) -> void:
	for s in me.get_surface_count(): var mt := me.surface_get_material(s); var q: String = mt.resource_name if mt else "corpo"; (me as ArrayMesh).surface_set_material(s, _mats.get(q, _mats.corpo))
	n.material_override = null
func _varios(nome: String, l: Array) -> void:
	var base := peca(nome)
	if base == null or l.is_empty(): return
	var me: ArrayMesh = base.duplicate(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = me; mm.instance_count = l.size(); var n := MultiMeshInstance3D.new(); _vestir(n, me)
	for k in l.size(): mm.set_instance_transform(k, l[k])
	n.multimesh = mm; add_child(n)
# ct: contorno; tema: chave de BORDAS; l: largura da borda.
func borda(ct: Array, tema: String, l: float, cores: Array, quadro := false) -> void:
	var t: Array = BORDAS.get(tema, BORDAS.lisa); _mats = {"corpo": material(t[2], Color(cores[0]), l), "metal": material(3, Color(cores[1]), l), "brilho": material(8, Color(cores[2]), l, 2.0), "corpo2": material(0, Color(cores[0]).darkened(0.75), l)}
	if t[1] == "": return
	var pf: Array = PERFIS[t[1]]; if quadro: pf = pf.map(func(x): return [x[0], maxf(x[1], -0.06)])
	var b := MeshInstance3D.new(); b.mesh = varrer(ct, pf, l); b.material_override = _mats.corpo; add_child(b); var p: PackedVector2Array = ct[0]; var m: PackedVector2Array = ct[1]; var n := p.size(); var liso := n > 20
	var cantos := []; var meios := []; var qn: Array = range(0, n, 9) if liso else range(n)
	for k in qn: var di := m[k].normalized(); var o := p[k] + m[k] * 0.5 * l - di * 0.5 * l; cantos.append(_em(o, di, l, 1.0))
	if t[3] != "": _varios(t[3], cantos)
	if t[4] == "": return
	if liso:
		var per := 0.0; for k in n: per += p[k].distance_to(p[(k + 1) % n])
		var q := maxi(8, roundi(per / (t[5] * l))); var passo := per / q; var falta := passo * 0.5; var sx: float = passo / (t[5] * l) if t[5] == 1.0 else 1.0
		for k in n:
			var a := p[k]; var b2 := p[(k + 1) % n]; var c := a.distance_to(b2); var x := falta
			while x < c:
				var v := a.lerp(b2, x / c); var di := m[k].lerp(m[(k + 1) % n], x / c).normalized()
				if t[3] == "" or cantos.all(func(z): return Vector2(z.origin.x, z.origin.z).distance_to(v) > l * 1.15): meios.append(_em(v, di, l, sx))
				x += passo
			falta = x - c
	else:
		for k in n:
			var a := p[k]; var b2 := p[(k + 1) % n]; var tg := (b2 - a).normalized(); var di := Vector2(tg.y, -tg.x); var c := a.distance_to(b2); var fo := l * 0.15 if t[5] == 1.0 else l * 0.4; var q := maxi(1 if c > l * 1.5 else 0, roundi((c - fo * 2) / (t[5] * l)))
			for x in q: meios.append(_em(a + tg * (fo + (x + 0.5) * (c - fo * 2) / q), di, l, (c - fo * 2) / q / l if t[5] == 1.0 else 1.0))
	_varios(t[4], meios)
static func _em(v: Vector2, fora: Vector2, l: float, sx: float) -> Transform3D: var z := Vector3(-fora.x, 0, -fora.y); var x := Vector3.UP.cross(z); return Transform3D(Basis(x * l * sx, Vector3.UP * l, z * l), Vector3(v.x, 0, v.y))

func montar(m: Dictionary, w: float, d: float, chao: float) -> void:
	limpar(); var l := largura(w, d, float(m.borda_larg)); var ct := contorno(m.forma, w, d); var tem: bool = m.borda and m.borda_tema != "sem"; borda(ct, m.borda_tema if tem else "sem", l, [m.borda_cor, m.metal_cor, m.brilho_cor])
	var fundo := MeshInstance3D.new(); var bo := 0.5 if tem else 0.0; fundo.mesh = varrer(ct, [[0, -0.01], [0, -0.35], [-0.3, -0.36], [-0.3 - minf(w, d) * 0.1 / l, -0.36]], l) if not tem else varrer(ct, [[0.0, -.3], [0.85, -.9], [-minf(w, d) * 0.1 / l, -.9]], l); fundo.material_override = _mats.corpo; add_child(fundo)
	var tp := MeshInstance3D.new(); tp.mesh = chapa(m.forma, w * 0.999, d * 0.999); tp.material_override = _mats.corpo2; tp.position.y = -0.3 * l if not tem else -0.88 * l; tp.rotation.x = PI; add_child(tp)
	var cm := MeshInstance3D.new(); cm.mesh = chapa(m.forma, w, d); cm.material_override = _mats.corpo2; cm.position.y = -0.02; cm.name = "forro"; add_child(cm)
	if m.pes == "sem" or chao > -0.01: return
	var y := -0.9 * l if tem else -0.34 * l; var g := l * 1.3; var lugares := []; var x := w / 2 + l * (bo - 0.25); var z := d / 2 + l * (bo - 0.25)
	if m.forma == "redonda": for k in (4 if maxf(w, d) / minf(w, d) < 2 else 6): var a := PI / 4 + TAU * k / (4 if maxf(w, d) / minf(w, d) < 2 else 6); lugares.append(Vector2(cos(a) * w * 0.42, sin(a) * d * 0.42))
	elif m.forma == "oitavada": var c := minf(w, d) * 0.135; lugares = [Vector2(x - c, z - c), Vector2(-x + c, z - c), Vector2(x - c, -z + c), Vector2(-x + c, -z + c)]
	else:
		var nx := clampi(roundi(w / d / 1.9), 1, 8); var nz := clampi(roundi(d / w / 1.9), 1, 8)
		for i in nx + 1: lugares.append(Vector2(lerpf(-x, x, float(i) / nx), -z)); lugares.append(Vector2(lerpf(-x, x, float(i) / nx), z))
		for i in range(1, nz): lugares.append(Vector2(-x, lerpf(-z, z, float(i) / nz))); lugares.append(Vector2(x, lerpf(-z, z, float(i) / nz)))
	var tr := []; for v in lugares: var f := Vector2(signf(v.x), signf(v.y)).normalized() if v != Vector2.ZERO else Vector2(0, 1); var zz := Vector3(-f.x, 0, -f.y) * g; tr.append(Transform3D(Basis(Vector3.UP.cross(zz), Vector3.UP * (y - chao), zz), Vector3(v.x, chao, v.y)))
	var velho: ShaderMaterial = _mats.corpo; _mats.corpo = material(PES.get(m.pes, PES.reto)[1] if PES.get(m.pes, PES.reto)[1] > 0 else BORDAS.get(m.borda_tema, BORDAS.lisa)[2], Color(m.borda_cor), g); _varios("pe_" + m.pes, tr); _mats.corpo = velho
