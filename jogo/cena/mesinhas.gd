class_name Mesinhas
extends Node3D
# Nos mundos sem fim, a mesa de cada pessoa flutua no alto: uma do Mestre e uma de cada jogador. Só aparece para quem vai até ela, a não ser que o Mestre peça para ver de longe.

const PADRAO := {"on": true, "x": 0.0, "z": 0.0, "alto": 60.0, "w": 14, "d": 8, "longe": false, "mestre_a_vista": false, "jogadores_a_vista": true, "forma": "retangular", "borda_tema": "moldura", "borda_larg": 1.0, "borda_cor": "7a5232", "metal_cor": "c89a48", "modelo": "", "cor1": "", "cor2": "", "malha": true, "malha_cor": "ffffff", "malha_forca": 0.16, "pedra": true}
const CINZA := "9a9da8"
var cena                         # MesaCena
var em := ""                     # em qual eu estou
var eu := "mestre"               # com os olhos de quem: "mestre", o id de um jogador ou "cinza" (espectador)
var lista := []                  # [{id, nome, cor, c: meio do tampo, r: retângulo no chão, no}]
var d := PADRAO; var _ch := ""

static func de(m: Dictionary) -> Dictionary: return PADRAO.merged(m.lugares.get("mesas", {}), true)
static func jogam(m: Dictionary) -> Array: return m.lugares.lista.filter(func(x): return not x.get("cinza", false))
static func donos(m: Dictionary) -> Array: return [{"id": "mestre", "nome": "Mestre", "cor": m.lugares.get("cor_mestre", "f0c060")}] + jogam(m)
# O Mestre na frente; os jogadores em fileiras de quatro, atrás.
static func _onde(k: int, w: float, z: float) -> Vector2: return Vector2.ZERO if k == 0 else Vector2(snappedf(((k - 1) % 4 - 1.5) * (w + 4.5), 3.0), -(z + 4.5) * (1 + (k - 1) / 4))

func aplicar(m: Dictionary) -> void:
	d = de(m); var liga: bool = cena.mundo.ligado and d.on; var ds := donos(m) if liga else []; var ch := str([liga, d, ds.map(func(x): return [x.id, x.nome, x.cor]), m.mundo if liga else {}, m.malha if liga else {}])
	if ch == _ch: return
	_ch = ch; for x in lista: x.no.queue_free()
	lista = []; if not liga: em = ""; return
	var w: float = int(d.w) * 1.5; var z: float = int(d.d) * 1.5; var o := Vector2(snappedf(d.x, 3.0), snappedf(d.z, 3.0)); var topo := -INF
	for k in ds.size(): var v := o + _onde(k, w, z); topo = maxf(topo, cena.solo(v.x, v.y, maxf(w, z) * 0.5))
	for k in ds.size():
		var v := o + _onde(k, w, z); var c := Vector3(v.x, topo + float(d.alto), v.y); var no := _faz(ds[k], w, z, m); no.position = c; add_child(no)
		lista.append({"id": ds[k].id, "nome": ds[k].nome, "cor": ds[k].cor, "c": c, "r": Rect2(v.x - w / 2, v.y - z / 2, w, z), "no": no})
	if em != "" and qual_id(em).is_empty(): em = ""
	mostrar()
func _faz(x: Dictionary, w: float, z: float, m: Dictionary) -> Node3D:
	var no := Node3D.new(); var cor := Color(x.cor); var l := MesaFeita.largura(w, z); var mf := MesaFeita.new(); no.add_child(mf)
	mf.montar({"forma": d.forma, "borda": d.borda_tema != "sem", "borda_tema": d.borda_tema, "borda_larg": d.borda_larg, "borda_cor": d.borda_cor, "metal_cor": d.metal_cor, "brilho_cor": x.cor, "pes": "sem"}, w, z, 0.0)
	var t := MeshInstance3D.new(); t.mesh = MesaFeita.chapa(d.forma, w, z); var mt := ShaderMaterial.new(); mt.shader = load("res://cena/superficie.gdshader"); var s := cor; s.s = minf(s.s, 0.62); s.v = clampf(s.v, 0.18, 0.5); mt.set_shader_parameter("tipo", 3); mt.set_shader_parameter("tem_imagem", false); mt.set_shader_parameter("cor1", s); mt.set_shader_parameter("cor2", s.darkened(0.45)); mt.set_shader_parameter("medida", Vector2(w, z))
	if MesaCena.MODELOS.has(d.modelo): var mo: Array = MesaCena.MODELOS[d.modelo]; mt.set_shader_parameter("tipo", mo[1]); mt.set_shader_parameter("cor1", Color(d.cor1 if d.cor1 != "" else mo[2])); mt.set_shader_parameter("cor2", Color(d.cor2 if d.cor2 != "" else mo[3]))
	t.material_override = mt; no.add_child(t)
	var g := MeshInstance3D.new(); g.mesh = t.mesh; var mg := ShaderMaterial.new(); mg.shader = load("res://cena/malha.gdshader"); mg.render_priority = 10; var ma: Malha = cena.doc.malha()
	for q in [["hexagonal", ma.hexagonal if "hexagonal" in ma else false], ["lado", m.malha.lado], ["origem", Vector2(ma.ox + m.malha.dx, ma.oz + m.malha.dz)], ["giro", deg_to_rad(m.malha.giro)], ["cor_malha", Color(d.malha_cor)], ["opacidade", float(d.malha_forca)], ["espessura", m.malha.espessura], ["com_malha", m.malha.visivel and d.malha]]: mg.set_shader_parameter(q[0], q[1])
	g.visible = d.malha and m.malha.visivel; g.material_override = mg; g.position.y = 0.025; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; no.add_child(g)
	# a pedra que segura a mesa no ar
	var me: Mesh = Recursos.malha("ilha")
	if me != null and d.pedra: var b := me.get_aabb(); var p := MeshInstance3D.new(); p.mesh = me; p.scale = Vector3(w * 0.72 / b.size.x, minf(w, z) * 0.5 / b.size.y, z * 0.72 / b.size.z); p.position = -b.get_center() * p.scale - Vector3(0, b.size.y * p.scale.y * 0.5 + l * 1.0, 0); no.add_child(p)
	var lb := Label3D.new(); lb.text = x.nome; lb.font = load("res://fontes/Outfit-Bold.ttf"); lb.font_size = 96; lb.outline_size = 14; lb.outline_modulate = Color(0, 0, 0, 0.5); lb.modulate = cor.lightened(0.45); lb.rotation.x = -PI / 2; lb.pixel_size = minf(1.05 / 96.0, w * 0.6 / maxf(lb.font.get_string_size(lb.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x, 1.0)); lb.position = Vector3(0, 0.03, z / 2 - 0.75); lb.render_priority = 11; lb.outline_render_priority = 10; no.add_child(lb)
	for g2 in no.find_children("*", "GeometryInstance3D", true, false): g2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # não fazem sombra no mundo
	return no

func qual_id(id: String) -> Dictionary:
	for x in lista: if x.id == id: return x
	return {}
# Quem pode ver a mesa de quem: o Mestre vê todas.
func ve(id: String) -> bool: return eu == "mestre" or id == eu or (d.mestre_a_vista if id == "mestre" else d.jogadores_a_vista)
func a_vista(id: String) -> bool: return (d.longe or em != "") and ve(id)
func mostrar() -> void: for x in lista: x.no.visible = a_vista(x.id)
# A mesa em que esta altura cai. y conta a partir do zero do mundo.
func sob(x: float, y: float, z: float) -> Dictionary:
	for t in lista: if y > t.c.y - 0.6 and y < t.c.y + 40.0 and t.r.grow(0.4).has_point(Vector2(x, z)): return t
	return {}
func de_peca(q: Dictionary) -> String: return "" if lista.is_empty() else sob(q.x, q.y + cena.solo(q.x, q.z), q.z).get("id", "")
# Onde a linha do mouse toca um tampo à vista.
func toca(o: Vector3, v: Vector3):
	var me = null; var di := INF
	for t in lista:
		if not t.no.visible: continue
		var h = Plane(Vector3.UP, t.c.y).intersects_ray(o, v)
		if h != null and t.r.has_point(Vector2(h.x, h.z)) and h.distance_to(o) < di: di = h.distance_to(o); me = h
	return me
