class_name Efeito
# Os efeitos que o Mestre põe onde quiser: fogo, água, fumaça, raios, portais. Tudo feito na conta, sem peso: some quando a peça sai da vista.

# nome, tamanho em quadrados, cor de saída ("" = não muda), luz
const LISTA := {"fogo": ["Fogo", 1, "", {"cor": "ff9038", "forca": 1.8, "alcance": 8, "treme": true}], "incendio": ["Incêndio", 4, "", {"cor": "ff7a28", "forca": 3.0, "alcance": 18, "treme": true}], "muralha_fogo": ["Muralha de fogo", 8, "", {"cor": "ff8430", "forca": 2.4, "alcance": 14, "treme": true}], "fogo_azul": ["Fogo mágico", 1, "4a9aff", {"cor": "5aa8ff", "forca": 1.8, "alcance": 8, "treme": true}], "brasas": ["Chão em brasa", 3, "", {"cor": "ff6a24", "forca": 0.8, "alcance": 5, "treme": true}],
	"fumaca": ["Fumaça", 2, "6e6a68", {}], "vapor": ["Vapor", 2, "eef4fa", {}], "veneno": ["Nuvem venenosa", 5, "7fb83a", {}], "nevoa_alta": ["Neblina densa", 6, "cfd8e2", {}], "escuridao": ["Escuridão", 5, "", {}],
	"agua": ["Água", 4, "1e6a80", {}], "lava": ["Lava", 4, "", {"cor": "ff5a1c", "forca": 1.4, "alcance": 7}], "gelo": ["Gelo no chão", 4, "", {}], "acido": ["Ácido", 3, "6fd028", {"cor": "8aff3a", "forca": 0.7, "alcance": 5}], "sangue": ["Sangue", 1, "5a0808", {}], "lodo": ["Lodo", 3, "3a3018", {}], "queda": ["Queda d'água", 3, "5aa0b8", {}],
	"chuva": ["Chuva aqui", 6, "", {}], "nevasca": ["Neve aqui", 6, "", {}], "folhas": ["Folhas ao vento", 5, "", {}], "vagalumes": ["Vaga-lumes", 5, "", {}], "centelhas": ["Centelhas", 2, "", {}], "faiscas": ["Faíscas", 1, "", {"cor": "ffb060", "forca": 0.6, "alcance": 4, "treme": true}],
	"raios": ["Raios", 3, "8ab4ff", {"cor": "9ac0ff", "forca": 2.2, "alcance": 10, "treme": true}], "tornado": ["Tornado", 4, "b8b0a4", {}], "circulo": ["Círculo mágico", 4, "9a5cff", {"cor": "a070ff", "forca": 0.7, "alcance": 5}], "portal": ["Portal", 2, "6a5cff", {"cor": "8a7aff", "forca": 1.3, "alcance": 7}], "feixe": ["Feixe de luz", 2, "ffe9b0", {"cor": "ffe9b0", "forca": 1.4, "alcance": 7}],
	"nuvem_raios": ["Nuvem de tempestade", 10, "4a5260", {"cor": "a8c4ff", "forca": 1.0, "alcance": 14, "treme": true}], "temporal": ["Temporal", 18, "", {}], "areia": ["Tempestade de areia", 12, "c8a468", {}], "tromba": ["Tromba d'água", 6, "8fb0bc", {}], "redemoinho": ["Redemoinho", 8, "1e6a80", {}], "onda": ["Onda gigante", 12, "1e6a80", {}], "geiser": ["Gêiser", 2, "9accd8", {}],
	"arco_iris": ["Arco-íris", 24, "", {}], "aurora": ["Aurora baixa", 16, "28f08a", {"cor": "5affb0", "forca": 0.6, "alcance": 12}], "esporos": ["Esporos", 6, "9ad05a", {}], "linha_fogo": ["Linha de chamas", 6, "", {"cor": "ff8a38", "forca": 1.6, "alcance": 10, "treme": true}], "espinhos": ["Espinhos de gelo", 4, "9fdcff", {}], "tentaculos": ["Tentáculos", 4, "4a2a5c", {}],
	"bolsao": ["Bolsão de ar", 6, "bfeaff", {"cor": "bfeaff", "forca": 0.5, "alcance": 7}], "domo": ["Campo de força", 6, "5ab0ff", {"cor": "7ac0ff", "forca": 0.5, "alcance": 7}], "teia": ["Teia mágica", 4, "a890ff", {}], "olho": ["Olho arcano", 1, "8a50ff", {"cor": "9a6aff", "forca": 0.6, "alcance": 4}], "runa_sol": ["Runa do sol", 4, "ffb840", {"cor": "ffc060", "forca": 0.7, "alcance": 5}], "runa_guarda": ["Runa de guarda", 4, "40c0ff", {"cor": "60c8ff", "forca": 0.7, "alcance": 5}], "runa_invoca": ["Runa de invocação", 5, "ff4040", {"cor": "ff5a50", "forca": 0.7, "alcance": 6}]}
static func e(id: String) -> bool: return id.begins_with("pronto:e_")
static func itens() -> Array:
	var l := []
	for k in LISTA:
		var x: Array = LISTA[k]; var i := {"id": "pronto:e_" + k, "nome": x[0], "cat": "efeito", "tipo": "modelo", "cor": x[2] != "", "tamanho": x[1], "escala": 1, "caixa": [-0.5, 0, -0.5, 1, 1, 1]}
		if x[2] != "": i.base_cor = x[2]
		if not x[3].is_empty(): i.luz = x[3]
		l.append(i)
	return l
static func _som(k: String) -> ShaderMaterial: return Recursos._novo(k)
static var _ch: Shader
# Labaredas espalhadas: ps são [x, z, altura].
static func _chamas(ps: Array, cor := Color.WHITE) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; var q := QuadMesh.new(); q.size = Vector2(1.15, 1.25); q.center_offset = Vector3(0, 0.625, 0); mm.mesh = q; mm.instance_count = ps.size(); var alto := 0.0; var larg := 0.0
	for k in ps.size(): mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * ps[k][2]), Vector3(ps[k][0], 0.0, ps[k][1]))); alto = maxf(alto, ps[k][2] * 1.4); larg = maxf(larg, maxf(absf(ps[k][0]), absf(ps[k][1])) + ps[k][2])
	var m := ShaderMaterial.new(); m.shader = load("res://cena/chama.gdshader"); m.set_shader_parameter("mesa", Vector4(0, 0, 1e7, 1e7)); m.set_shader_parameter("troca", Vector4(cor.r, cor.g, cor.b, 0.0 if cor == Color.WHITE else 1.0)); m.render_priority = 13
	var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.custom_aabb = AABB(Vector3(-larg, -0.2, -larg), Vector3(larg * 2, alto + 0.4, larg * 2)); return i
static func _fumo(n: int, area: Vector3, tam: float, cor: Color, denso: float, sobe: float, rapido: float, leva: Vector2, s: int, acende := 0.0) -> MultiMeshInstance3D:
	var i := Especial.flocos(n, area, tam, cor, denso, s); var m: ShaderMaterial = i.material_override; m.render_priority = 13; m.set_shader_parameter("sobe", sobe); m.set_shader_parameter("rapido", rapido if not Dados.cfg.parado else 0.0); m.set_shader_parameter("leva", leva); m.set_shader_parameter("acende", acende); i.custom_aabb = AABB(Vector3(-area.x - leva.length(), -tam, -area.z - leva.length()), Vector3((area.x + leva.length()) * 2, sobe + tam * 3, (area.z + leva.length()) * 2)); return i
static func _chao(sh: String, t: float, y: float, ps: Array) -> MeshInstance3D:
	var n := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(t, t); n.mesh = p; n.position.y = y; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m := Recursos._novo(sh)
	for x in ps: m.set_shader_parameter(x[0], x[1])
	m.render_priority = 2 if sh == "poca" else 12; n.material_override = m; return n
static func _so(pai: Node3D, sim: bool, n: Node3D) -> void:
	if sim: pai.add_child(n)
	else: n.free()
static func _ar(pai: Node3D, e: Dictionary, area: Vector3, k: float) -> void: var a := Ar.new(); pai.add_child(a); a.aplicar(e, area, k)
# Menor que uns poucos pontos na tela, não precisa existir: some sozinho e as partículas param de ser contadas.
static func _de_longe(pai: Node3D, t: float) -> void:
	var k := 60.0 if Cenario.leve() else 120.0 if int(Dados.cfg.get("nivel", 1)) < 2 else 200.0
	for x in pai.find_children("*", "GeometryInstance3D", true, false): var m := maxf(60.0, t * k * (0.5 if x is GPUParticles3D else 1.0)); x.visibility_range_end = m; x.visibility_range_end_margin = m * 0.06
static func _arr(v: PackedVector3Array, n: PackedVector3Array, u: PackedVector2Array, ix: PackedInt32Array) -> ArrayMesh:
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_NORMAL] = n; ar[Mesh.ARRAY_TEX_UV] = u; ar[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); return m
# Casca que dá a volta no eixo: perfil(h) diz [raio, altura] para h de 0 a 1. UV.y vai de 1 no pé a 0 no alto; vira troca.
static func _casca(perfil: Callable, seg: int, an: int, vira := false) -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array()
	for j in an + 1:
		var h := float(j) / an; var q: Vector2 = perfil.call(h)
		for i in seg + 1: var a := TAU * i / seg; v.append(Vector3(cos(a) * q.x, q.y, sin(a) * q.x)); n.append(Vector3(cos(a), 0.1, sin(a)).normalized()); u.append(Vector2(float(i) / seg, h if vira else 1.0 - h))
	for j in an: for i in seg: var o := j * (seg + 1) + i; ix.append_array([o, o + 1, o + seg + 1, o + 1, o + seg + 2, o + seg + 1])
	return _arr(v, n, u, ix)
# O corte da onda: [z, y] das costas até o pé da frente, com a crista que se dobra.
const CORTE: Array[Vector2] = [Vector2(-0.62, 0.0), Vector2(-0.50, 0.08), Vector2(-0.36, 0.24), Vector2(-0.24, 0.46), Vector2(-0.13, 0.70), Vector2(-0.02, 0.89), Vector2(0.07, 0.98), Vector2(0.15, 0.97), Vector2(0.21, 0.90), Vector2(0.22, 0.82), Vector2(0.17, 0.74), Vector2(0.10, 0.62), Vector2(0.05, 0.46), Vector2(0.04, 0.30), Vector2(0.07, 0.14), Vector2(0.14, 0.04), Vector2(0.26, 0.0)]
static func _parede_agua(larg: float, alto: float, cor: Color, f: float, s: int) -> MeshInstance3D:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array(); var m := CORTE.size(); var l := 12 if Cenario.leve() else 28
	for j in m:
		var a: Vector2 = CORTE[maxi(j - 1, 0)]; var b: Vector2 = CORTE[mini(j + 1, m - 1)]; var d := (b - a).normalized()
		for i in l + 1: v.append(Vector3((float(i) / l - 0.5) * larg, CORTE[j].y * alto, CORTE[j].x * alto)); n.append(Vector3(0, d.x, -d.y)); u.append(Vector2(float(i) / l, float(j) / (m - 1)))
	for j in m - 1: for i in l: var o := j * (l + 1) + i; ix.append_array([o, o + 1, o + l + 1, o + 1, o + l + 2, o + l + 1])
	var mt := Recursos._novo("onda"); for x in [["cor", cor], ["denso", f], ["alto", alto], ["larg", maxf(1.0, larg / maxf(alto, 0.1) * 0.5)], ["semente", s * 0.013]]: mt.set_shader_parameter(x[0], x[1])
	mt.render_priority = 12; var no := _no(_arr(v, n, u, ix), mt); no.extra_cull_margin = alto * 0.2; return no
static func _no(me: Mesh, mt: Material) -> MeshInstance3D: var n := MeshInstance3D.new(); n.mesh = me; n.material_override = mt; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return n
# Uma magia desenhada em magia.gdshader: qual, e os ajustes.
static func _mag(me: Mesh, tipo: int, cor: Color, ps := []) -> MeshInstance3D:
	var mt := Recursos._novo("magia"); mt.set_shader_parameter("tipo", tipo); mt.set_shader_parameter("cor", cor); for x in ps: mt.set_shader_parameter(x[0], x[1])
	mt.render_priority = 14; return _no(me, mt)
static func _quadro(x: float, y: float, sobe := 0.0) -> QuadMesh: var q := QuadMesh.new(); q.size = Vector2(x, y); q.center_offset = Vector3(0, sobe, 0); return q
static func _plano(x: float) -> PlaneMesh: var q := PlaneMesh.new(); q.size = Vector2(x, x); return q
# O funil do tornado: três cascas que giram cada uma no seu passo, poeira no pé, nuvem na boca e destroços no ar.
static func _funil(pai: Node3D, t: float, al: float, c: Color, f: float, s: int, fr: float, agua: bool) -> void:
	var boca := t * (0.50 if not agua else 0.34); var pe := t * (0.085 if not agua else 0.06); var leve := Cenario.leve(); var nc := 1 if leve else 3
	for k in nc:
		var e: float = 1.0 if leve else [0.60, 0.80, 1.0][k]; var me := _casca(func(h: float) -> Vector2: return Vector2(lerpf(pe, boca, pow(h, 1.75)) * e, h * al), 20 if leve else 36, 10 if leve else 22)
		var m := Recursos._novo("turbilhao"); for x in [["tipo", 0], ["cor", c], ["denso", 0.97 * f], ["casca", float(k)], ["semente", s * 0.01], ["alto", al]]: m.set_shader_parameter(x[0], x[1])
		m.render_priority = 13 + k; var n := _no(me, m); n.extra_cull_margin = al * 0.15; pai.add_child(n)
	var topo := Especial.flocos(int(18 * fr), Vector3(t * 1.25, t * 0.20, t * 1.25), t * 0.50, c.darkened(0.25), 0.60 * f, s + 2); topo.position.y = al * 0.97; pai.add_child(topo)
	pai.add_child(_fumo(int(16 * fr), Vector3(t * 0.55, 0.1, t * 0.55), t * 0.42, c.lightened(0.5) if agua else c, 0.55 * f, t * 0.45, 0.32, Vector2.ZERO, s))
	if agua: return
	var bx := BoxMesh.new(); bx.size = Vector3(0.05, 0.012, 0.028) * t * 0.5; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = bx; mm.instance_count = int((14 if leve else 46) * fr); var r := RandomNumberGenerator.new(); r.seed = s
	for k in mm.instance_count: mm.set_instance_transform(k, Transform3D.IDENTITY); mm.set_instance_custom_data(k, Color(r.randf(), r.randf(), r.randf(), r.randf()))
	var md := Recursos._novo("destroco"); for x in [["cor", c.darkened(0.62)], ["alto", al], ["boca", boca], ["pe", pe * 2.2], ["semente", s * 0.01]]: md.set_shader_parameter(x[0], x[1])
	var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = md; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.custom_aabb = AABB(Vector3(-t, 0, -t), Vector3(t * 2, al, t * 2)); pai.add_child(i)
# Devolve [altura, lado, caixa do clique, centro da caixa].
static func montar(pai: Node3D, d: Dictionary, t: float) -> Array: var r := _montar(pai, d, t); _de_longe(pai, maxf(r[0], r[1])); return r
static func _montar(pai: Node3D, d: Dictionary, t: float) -> Array:
	var id: String = d.item.trim_prefix("pronto:e_"); var c := Color(d.cor); var s := hash(d.get("id", "")) % 1000; var r := RandomNumberGenerator.new(); r.seed = s; var fr := lerpf(0.45, 1.0, float(Dados.cfg.particulas)); var f: float = d.opacidade; var ch := [t * 0.5, t, Vector3(t * 0.8, 0.12, t * 0.8), Vector3(0, 0.06, 0)]; var h := 0.05
	var roda := func(n: int, raio: float, a: float, b: float) -> Array: return range(n).map(func(k): var q := sqrt((k + 0.5) / n) * raio; var an = k * 2.39996 + r.randf() * 0.4; return [cos(an) * q, sin(an) * q, lerpf(b, a, q / maxf(raio, 0.01)) * r.randf_range(0.8, 1.15)])
	match id:
		"agua", "lava", "gelo", "acido", "sangue", "lodo", "brasas" when not d.get("mancha", {}).is_empty():
			var n := _chao("poca", t, h, [["tipo", Mancha.TIPO[id]], ["cor", c], ["tam", t], ["semente", s * 0.01], ["forca", 0.35 + f * 0.65], ["pintada", true]]); n.name = "mancha"; n.extra_cull_margin = 4.0; pai.add_child(n)
			return [0.3, t, Vector3(t, 0.10, t), Vector3(0, 0.05, 0)]
		"fogo", "fogo_azul": pai.add_child(_chamas(roda.call(5, t * 0.24, t * 0.34, t * 0.72), c if id == "fogo_azul" else Color.WHITE)); _so(pai, id == "fogo", _fumo(int(7 * fr), Vector3(t * 0.3, 0.1, t * 0.3), t * 0.5, Color("57504c"), 0.30 * f, t * 2.0, 0.20, Vector2(t * 0.3, 0), s, 0.5)); return [t * 0.9, t, Vector3(t * 0.6, t * 0.8, t * 0.6), Vector3(0, t * 0.4, 0)]
		"incendio": var n := clampi(int(t * 4.0 * fr), 8, 46); pai.add_child(_chao("poca", t * 1.15, h, [["tipo", 3], ["tam", t], ["semente", s * 0.01]])); pai.add_child(_chamas(roda.call(n, t * 0.44, minf(t * 0.24, 1.5), minf(t * 0.5, 4.0)))); pai.add_child(_fumo(int(22 * fr), Vector3(t * 0.7, 0.3, t * 0.7), t * 0.5, Color("3c3836"), 0.55 * f, t * 1.7, 0.12, Vector2(t * 0.6, t * 0.1), s, 0.8)); _ar(pai, {"brasa": 0.35 * f}, Vector3(t, t * 0.9, t), 0.5); return [t * 0.55, t, Vector3(t * 0.8, t * 0.35, t * 0.8), Vector3(0, t * 0.18, 0)]
		"muralha_fogo":
			var n := clampi(int(t * 2.2), 6, 60); var l := []
			for k in n: l.append([(k + 0.5) / n * t - t / 2, r.randf_range(-0.2, 0.2), r.randf_range(2.0, 3.0)])
			pai.add_child(_chamas(l)); pai.add_child(_fumo(int(16 * fr), Vector3(t, 0.2, 0.5), 1.8, Color("3c3836"), 0.4 * f, 5.0, 0.14, Vector2(0.8, 0.8), s, 0.7)); return [3.0, t, Vector3(t, 2.2, 0.8), Vector3(0, 1.1, 0)]
		"brasas": pai.add_child(_chao("poca", t, h, [["tipo", 3], ["tam", t], ["semente", s * 0.01], ["forca", 0.5 + f]])); _ar(pai, {"brasa": 0.16 * f}, Vector3(t, t * 0.5, t), 0.35); return ch
		"fumaca", "vapor": pai.add_child(_fumo(int(16 * fr), Vector3(t * 0.4, 0.15, t * 0.4), t * 0.75, c, (0.55 if id == "fumaca" else 0.34) * f, t * 2.4, 0.10 if id == "fumaca" else 0.17, Vector2(t * 0.7, t * 0.15), s)); return [t * 1.6, t, Vector3(t * 0.7, t * 1.1, t * 0.7), Vector3(0, t * 0.55, 0)]
		"veneno", "nevoa_alta": var n := Especial.flocos(int(34 * fr), Vector3(t, t * 0.34, t), t * 0.42, c, 0.62 * f, s); n.position.y = t * 0.2; pai.add_child(n); return [t * 0.5, t, Vector3(t * 0.7, t * 0.3, t * 0.7), Vector3(0, t * 0.16, 0)]
		"escuridao":
			var n := MeshInstance3D.new(); var q := SphereMesh.new(); q.radius = t * 0.5; q.height = t; q.radial_segments = 40; q.rings = 20; n.mesh = q; n.position.y = t * 0.12; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var sh := Shader.new(); sh.code = "shader_type spatial;\nrender_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;\nuniform float f=1.0;\nvoid fragment(){float b=abs(dot(normalize(NORMAL),normalize(VIEW)));ALBEDO=vec3(0.0);ALPHA=smoothstep(0.0,0.45,b)*0.97*f;}"; var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("f", f); m.render_priority = 15; n.material_override = m; pai.add_child(n); return [t * 0.62, t, Vector3(t * 0.6, t * 0.4, t * 0.6), Vector3(0, t * 0.2, 0)]
		"agua", "lava", "gelo", "acido", "sangue", "lodo":
			pai.add_child(_chao("poca", t * 1.1, h, [["tipo", {"agua": 0, "lava": 1, "gelo": 2, "acido": 4, "sangue": 5, "lodo": 5}[id]], ["cor", c], ["tam", t], ["semente", s * 0.01], ["forca", 0.35 + f * 0.65]]))
			if id == "acido": pai.add_child(_fumo(int(8 * fr), Vector3(t * 0.7, 0.05, t * 0.7), t * 0.3, c, 0.2 * f, t * 0.5, 0.2, Vector2.ZERO, s))
			if id == "lava": _ar(pai, {"brasa": 0.14 * f}, Vector3(t, t * 0.4, t), 0.3)
		"queda":
			var al := t * 1.5; var v := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array()
			for k in 15:
				var a := k / 14.0; var z := t * 0.20 * (1.0 - pow(1.0 - minf(a * 1.5, 1.0), 2.2)); var la := t * lerpf(0.78, 1.0, smoothstep(0.0, 0.8, a))
				for j in 9: var x := j / 8.0 - 0.5; v.append(Vector3(x * la, al * (1.0 - a * a * 0.35 - a * 0.65), z - x * x * t * 0.42 + sin(j * 2.3 + s) * t * 0.022 * (0.3 + a))); u.append(Vector2(x + 0.5, a))
			for k in 14: for j in 8: var o := k * 9 + j; ix.append_array([o, o + 1, o + 9, o + 1, o + 10, o + 9])
			var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_TEX_UV] = u; ar[Mesh.ARRAY_INDEX] = ix; var nn := PackedVector3Array(); nn.resize(v.size()); nn.fill(Vector3(0, 0.2, 1).normalized()); ar[Mesh.ARRAY_NORMAL] = nn; var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); var n := MeshInstance3D.new(); n.mesh = me; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m := Recursos._novo("turbilhao"); m.set_shader_parameter("tipo", 1); m.set_shader_parameter("alto", al); m.set_shader_parameter("cor", c); m.set_shader_parameter("denso", f); m.set_shader_parameter("semente", s * 0.013); m.render_priority = 13; n.material_override = m; pai.add_child(n)
			var b := _fumo(int(12 * fr), Vector3(t * 0.9, 0.1, t * 0.25), t * 0.3, Color("eef6fa"), 0.34 * f, t * 0.35, 0.45, Vector2(0, t * 0.15), s); b.position.z = t * 0.2; pai.add_child(b); return [al, t, Vector3(t, al, t * 0.2), Vector3(0, al / 2, t * 0.1)]
		"chuva", "nevasca":
			var al := maxf(5.0, t * 0.7); _ar(pai, {"chuva" if id == "chuva" else "neve": (0.60 if id == "chuva" else 0.30) * f}, Vector3(t * 0.85, al, t * 0.85), 0.8)
			if id == "chuva":      # vista de cima e de longe a gota fina some: mais grossa, e com respingo no chão
				for x in pai.find_children("*", "GPUParticles3D", true, false): if x.draw_pass_1 is QuadMesh: x.draw_pass_1.size.x *= 2.4; x.draw_pass_1.material.albedo_color.a = 0.62
				pai.add_child(_fumo(int(8 * fr), Vector3(t * 0.85, 0.05, t * 0.85), t * 0.13, Color("c4d0d8"), 0.14 * f, 0.8, 0.4, Vector2(0.6, 0.3), s))
			var n := Especial.flocos(int(22 * fr), Vector3(t, t * 0.14, t), t * 0.38, Color("7c8490") if id == "chuva" else Color("dfe6f0"), 0.75 * f, s); n.position.y = al; pai.add_child(n); return [al, t, Vector3(t * 0.6, t * 0.16, t * 0.6), Vector3(0, al, 0)]
		"folhas": _ar(pai, {"folha": 0.55 * f}, Vector3(t, t * 0.6, t), 0.55); return ch
		"vagalumes": _ar(pai, {"vagalume": 0.55 * f}, Vector3(t, t * 0.4, t), 0.5); return ch
		"centelhas": _ar(pai, {"centelha": 0.5 * f}, Vector3(t, t, t), 0.5); return ch
		"faiscas": pai.add_child(_faisca(t, int(40 * fr * f) + 6, Color("ffc060"))); return ch
		"raios":
			for k in 5: var a := TAU * k / 5 + 0.4; var q := t * (0.10 if k == 0 else 0.33); pai.add_child(faixa(Vector3(cos(a) * q, 0, sin(a) * q), t * 0.55, t * r.randf_range(0.8, 1.2), c, 0.8 * f, 9.0 + k, 1.6))
			return [t, t, Vector3(t * 0.7, t * 0.8, t * 0.7), Vector3(0, t * 0.4, 0)]
		"tornado": _funil(pai, t, t * 2.2, c, f, s, fr, false); return [t * 2.2, t, Vector3(t * 0.6, t * 1.8, t * 0.6), Vector3(0, t * 0.9, 0)]
		"tromba": _funil(pai, t, t * 2.8, c, f, s, fr, true); var q := _chao("turbilhao", t * 0.9, 0.06, [["tipo", 2], ["cor", c.darkened(0.45)], ["denso", 0.8 * f]]); pai.add_child(q); return [t * 2.8, t, Vector3(t * 0.45, t * 2.2, t * 0.45), Vector3(0, t * 1.1, 0)]
		"redemoinho": var q := _chao("turbilhao", t, 0.07, [["tipo", 2], ["cor", c], ["denso", f], ["semente", s * 0.01]]); pai.add_child(q); pai.add_child(_fumo(int(8 * fr), Vector3(t * 0.25, 0.05, t * 0.25), t * 0.22, Color("e6f2f6"), 0.28 * f, t * 0.18, 0.4, Vector2.ZERO, s)); return ch
		"onda":
			var al := t * 0.34; pai.add_child(_parede_agua(t, al, c, f, s)); var b := _fumo(int(20 * fr), Vector3(t * 0.9, 0.1, al * 0.3), al * 0.5, Color("eef6fa"), 0.40 * f, al * 0.55, 0.45, Vector2(0, al * 0.3), s); b.position.z = al * 0.30; pai.add_child(b)
			if not Cenario.leve(): var b2 := _fumo(int(14 * fr), Vector3(t * 0.9, 0.05, al * 0.1), al * 0.32, Color("f4fafc"), 0.35 * f, al * 0.25, 0.6, Vector2(0, -al * 0.35), s + 1); b2.position = Vector3(0, al * 0.93, 0); pai.add_child(b2)
			return [al, t, Vector3(t, al, al * 0.5), Vector3(0, al * 0.5, 0)]
		"geiser":
			var al := t * 2.6; for k in (1 if Cenario.leve() else 2):
				var e: float = [1.0, 0.6][k]; var m := Recursos._novo("turbilhao"); for x in [["tipo", 4], ["cor", c], ["denso", 0.9 * f], ["casca", float(k)], ["semente", s * 0.1], ["alto", al]]: m.set_shader_parameter(x[0], x[1])
				m.render_priority = 13; pai.add_child(_no(_casca(func(w: float) -> Vector2: return Vector2(t * (0.10 + 0.24 * w * w) * e, w * al), 20, 8), m))
			pai.add_child(_fumo(int(18 * fr), Vector3(t * 0.3, 0.1, t * 0.3), t * 0.7, Color("f0f7fa"), 0.42 * f, al * 1.15, 0.42, Vector2(t * 0.3, 0), s)); pai.add_child(_chao("poca", t * 1.2, h, [["tipo", 0], ["cor", c.darkened(0.4)], ["tam", t], ["semente", s * 0.01]])); return [al, t, Vector3(t * 0.6, al * 0.8, t * 0.6), Vector3(0, al * 0.4, 0)]
		"nuvem_raios":
			var al := maxf(5.0, t * 0.55); var n := Especial.flocos(int(34 * fr), Vector3(t, t * 0.20, t * 0.9), t * 0.40, c, 0.88 * f, s); n.position.y = al; pai.add_child(n); var n2 := Especial.flocos(int(14 * fr), Vector3(t * 0.8, t * 0.10, t * 0.7), t * 0.32, c.darkened(0.45), 0.80 * f, s + 1); n2.position.y = al - t * 0.08; pai.add_child(n2)
			for k in (2 if Cenario.leve() else 4): var b := faixa(Vector3(r.randf_range(-0.32, 0.32) * t, 0, r.randf_range(-0.28, 0.28) * t), al * 0.55, al, Color("a8c4ff"), 1.1 * f, 10.0 + k * 3.0, 1.3); b.material_override.set_shader_parameter("pausa", 0.80); pai.add_child(b)
			return [al + t * 0.15, t, Vector3(t * 0.7, t * 0.22, t * 0.7), Vector3(0, al, 0)]
		"temporal": var al := 11.0; _ar(pai, {"chuva": 0.62 * f}, Vector3(t * 0.9, al, t * 0.9), 0.9); pai.add_child(_fumo(int(14 * fr), Vector3(t, 0.05, t), t * 0.16, Color("b8c4cc"), 0.16 * f, 1.0, 0.5, Vector2(1.2, 0.6), s)); var n := Especial.flocos(int(40 * fr), Vector3(t * 1.1, t * 0.10, t * 1.1), t * 0.30, Color("5c6470"), 0.80 * f, s); n.position.y = al + t * 0.04; pai.add_child(n); return [al, t, Vector3(t * 0.5, t * 0.12, t * 0.5), Vector3(0, al, 0)]
		"areia": pai.add_child(_fumo(int(46 * fr), Vector3(t * 0.9, t * 0.16, t * 0.9), t * 0.34, c, 0.62 * f, t * 0.16, 0.22, Vector2(t * 0.55, t * 0.12), s)); var n := Especial.flocos(int(22 * fr), Vector3(t, t * 0.22, t), t * 0.36, c.darkened(0.15), 0.50 * f, s + 1); n.position.y = t * 0.14; pai.add_child(n); _ar(pai, {"poeira": 0.8 * f, "cinza": 0.35 * f}, Vector3(t, t * 0.4, t), 1.6); return [t * 0.4, t, Vector3(t * 0.7, t * 0.25, t * 0.7), Vector3(0, t * 0.13, 0)]
		"arco_iris": var n := _mag(_quadro(t, t * 0.5, t * 0.25), 1, Color.WHITE, [["forca", 0.35 + 0.65 * f]]); n.position.y = -t * 0.01; pai.add_child(n); return [t * 0.5, t, Vector3(t * 0.9, 0.6, 0.6), Vector3(0, 0.3, 0)]
		"aurora":
			var al := t * 0.5; for k in (1 if Cenario.leve() else 3): var q := _quadro(t * (1.0 - k * 0.14), al, al * 0.5); q.subdivide_width = 24 if Cenario.leve() else 48; var n := _mag(q, 6, c, [["amp", t * 0.06], ["semente", k * 3.7 + s * 0.01], ["forca", f]]); n.position = Vector3((k - 1) * t * 0.05, 1.5 + al * 0.15, (k - 1) * t * 0.11 if k > 0 else 0.0); n.extra_cull_margin = t * 0.1; pai.add_child(n)
			return [al + 1.5, t, Vector3(t * 0.8, al * 0.6, t * 0.2), Vector3(0, al * 0.6, 0)]
		"esporos": _ar(pai, {"vagalume": 0.35 * f, "poeira": 0.5 * f}, Vector3(t, t * 0.55, t), 0.6); pai.add_child(_fumo(int(18 * fr), Vector3(t * 0.9, 0.1, t * 0.9), t * 0.28, c, 0.30 * f, t * 0.45, 0.10, Vector2(t * 0.1, 0), s)); return ch
		"linha_fogo":
			var n := clampi(int(t * 3.0), 6, 48); var l := []; for k in n: l.append([(k + 0.5) / n * t - t / 2, r.randf_range(-0.10, 0.10), r.randf_range(0.55, 1.05)])
			pai.add_child(_chamas(l)); var q := _chao("poca", 1.0, h, [["tipo", 3], ["tam", t], ["semente", s * 0.01]]); q.scale = Vector3(t * 1.06, 1, 0.9); pai.add_child(q); _so(pai, not Cenario.leve(), _fumo(int(10 * fr), Vector3(t, 0.1, 0.2), 0.8, Color("57504c"), 0.26 * f, 2.2, 0.2, Vector2(0.4, 0.2), s, 0.5)); return [1.2, t, Vector3(t, 0.9, 0.6), Vector3(0, 0.45, 0)]
		"espinhos":
			var co := CylinderMesh.new(); co.top_radius = 0.0; co.bottom_radius = 0.13; co.height = 1.0; co.radial_segments = 5; co.rings = 1; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = co; mm.instance_count = 9 if Cenario.leve() else 19; var mx := t * 0.55
			for k in mm.instance_count: var u := sqrt((k + 0.3) / mm.instance_count); var a := k * 2.39996 + r.randf() * 0.5; var al := mx * lerpf(1.0, 0.42, u) * r.randf_range(0.75, 1.15); var b := Basis(Vector3(sin(a), 0, -cos(a)), 0.16 + u * 0.62) * Basis(Vector3.UP, r.randf() * TAU); mm.set_instance_transform(k, Transform3D(b * Basis.from_scale(Vector3.ONE * al), Vector3(cos(a) * u * t * 0.34, 0, sin(a) * u * t * 0.34) + b.y * al * 0.42))
			var mt := StandardMaterial3D.new(); mt.albedo_color = c; mt.roughness = 0.08; mt.metallic_specular = 0.8; mt.emission_enabled = true; mt.emission = c.darkened(0.35); mt.emission_energy_multiplier = 0.35; mt.rim_enabled = not Cenario.leve(); mt.rim = 0.6; if f < 0.99: mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.albedo_color.a = f
			var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = mt; pai.add_child(i); pai.add_child(_chao("poca", t, h, [["tipo", 2], ["tam", t], ["semente", s * 0.01]])); pai.add_child(_fumo(int(8 * fr), Vector3(t * 0.7, 0.05, t * 0.7), t * 0.3, Color("dff2ff"), 0.22 * f, t * 0.3, 0.14, Vector2.ZERO, s)); return [mx, t, Vector3(t * 0.7, mx * 0.7, t * 0.7), Vector3(0, mx * 0.35, 0)]
		"tentaculos":
			var al := t * 0.62; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _casca(func(w: float) -> Vector2: return Vector2(al * (0.085 * pow(1.0 - w, 0.8) + 0.005), w * al), 7 if Cenario.leve() else 12, 9 if Cenario.leve() else 18, true); mm.instance_count = 5 if Cenario.leve() else 8
			for k in mm.instance_count: var a := TAU * k / mm.instance_count + r.randf() * 0.6; var q := t * (0.30 if k % 2 == 0 else 0.16); mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, -a + PI / 2).scaled(Vector3.ONE * r.randf_range(0.75, 1.15)), Vector3(cos(a) * q, -0.05, sin(a) * q)))
			var mt := Recursos._novo("tentaculo"); mt.set_shader_parameter("cor", c); mt.set_shader_parameter("tam", al); var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = mt; i.custom_aabb = AABB(Vector3(-t, -0.2, -t), Vector3(t * 2, al * 1.6, t * 2)); pai.add_child(i); pai.add_child(_chao("poca", t * 1.05, h, [["tipo", 5], ["cor", c.darkened(0.7)], ["tam", t], ["semente", s * 0.01]])); return [al, t, Vector3(t * 0.7, al * 0.8, t * 0.7), Vector3(0, al * 0.4, 0)]
		"bolsao":      # meia bolha de ar parada no fundo, com bolhas escapando em volta
			var q := SphereMesh.new(); q.is_hemisphere = true; q.radius = t * 0.5; q.height = t * 0.42; q.radial_segments = 28 if Cenario.leve() else 48; q.rings = 8 if Cenario.leve() else 14; pai.add_child(_mag(q, 9, c, [["forca", 0.5 + 0.5 * f]]))
			for k in (2 if Cenario.leve() else 5): var an := TAU * k / 5.0 + 0.6; var g := Node3D.new(); pai.add_child(g); _ar(g, {"bolha": 0.42 * f}, Vector3(t * 0.06, t * 0.55, t * 0.06), 0.8); g.position = Vector3(cos(an) * t * 0.5, 0, sin(an) * t * 0.5)
			return [t * 0.42, t, Vector3(t * 0.9, 0.3, t * 0.9), Vector3(0, 0.15, 0)]
		"domo": var q := SphereMesh.new(); q.radius = t * 0.5; q.height = t; q.radial_segments = 28 if Cenario.leve() else 48; q.rings = 14 if Cenario.leve() else 24; pai.add_child(_mag(q, 0, c, [["forca", 0.3 + 0.7 * f]])); return [t * 0.5, t, Vector3(t * 0.9, 0.3, t * 0.9), Vector3(0, 0.15, 0)]
		"teia": var n := _mag(_plano(t), 2, c, [["forca", f], ["semente", float(s % 37)]]); n.position.y = h; n.material_override.render_priority = 4; pai.add_child(n); return ch
		"olho": var n := _mag(_quadro(t, t), 3, c, [["forca", f], ["semente", s * 0.01]]); n.position.y = t * 1.05; pai.add_child(n); return [t * 1.5, t, Vector3(t * 0.8, t * 0.6, t * 0.8), Vector3(0, t * 1.05, 0)]
		"runa_sol", "runa_guarda", "runa_invoca": pai.add_child(_chao("runas", t, h, [["tipo", 0], ["desenho", {"runa_sol": 1, "runa_guarda": 2, "runa_invoca": 3}[id]], ["cor", c], ["forca", f]])); return ch
		"circulo": pai.add_child(_chao("runas", t, h, [["tipo", 0], ["cor", c], ["forca", f]])); return ch
		"portal": var n := _chao("runas", t, 0.0, [["tipo", 1], ["cor", c], ["forca", f]]); n.rotation.x = PI / 2; n.scale = Vector3(0.78, 1, 1.15); n.position.y = t * 0.58; pai.add_child(n); var fu := n.duplicate(); fu.material_override = StandardMaterial3D.new(); fu.material_override.albedo_color = Color(0.01, 0.005, 0.03); fu.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; var cm := CylinderMesh.new(); cm.top_radius = t * 0.41; cm.bottom_radius = t * 0.41; cm.height = 0.01; fu.mesh = cm; pai.add_child(fu); n.position.z = 0.04; var ve := n.duplicate(); ve.position.z = -0.04; pai.add_child(ve); _ar(pai, {"centelha": 0.22 * f}, Vector3(t * 0.9, t, 0.5), 0.4); return [t * 1.2, t, Vector3(t * 0.8, t * 1.15, 0.3), Vector3(0, t * 0.58, 0)]
		"feixe":
			for k in 2: var n := MeshInstance3D.new(); var q := CylinderMesh.new(); q.top_radius = t * (0.42 - k * 0.2); q.bottom_radius = t * (0.5 - k * 0.22); q.height = 14.0; q.cap_top = false; q.cap_bottom = false; q.radial_segments = 40; n.mesh = q; n.position.y = 7.0; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m := Recursos._novo("feixe"); m.set_shader_parameter("cor", c); m.set_shader_parameter("forca", f); m.render_priority = 14; n.material_override = m; pai.add_child(n)
			_ar(pai, {"poeira": 0.25 * f}, Vector3(t * 0.8, 6, t * 0.8), 0.5); return [7.0, t, Vector3(t * 0.8, 1.0, t * 0.8), Vector3(0, 0.5, 0)]
	return ch
static func faixa(onde: Vector3, larg: float, alto: float, cor: Color, vida: float, passo: float, fino := 1.0) -> MeshInstance3D:
	var n := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(larg, alto); q.center_offset = Vector3(0, alto / 2, 0); n.mesh = q; n.position = onde; n.extra_cull_margin = larg; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m := ShaderMaterial.new(); m.shader = load("res://cena/eletrico.gdshader")
	for x in [["cor", cor], ["vida", vida], ["passo", passo], ["fino", fino]]: m.set_shader_parameter(x[0], x[1])
	m.render_priority = 15; n.material_override = m; return n
static func _faisca(t: float, n: int, cor: Color, uma := false) -> GPUParticles3D:
	var a := GPUParticles3D.new(); a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var pm := ParticleProcessMaterial.new(); pm.direction = Vector3.UP; pm.spread = 50.0 if not uma else 80.0; pm.initial_velocity_min = t * 1.2; pm.initial_velocity_max = t * 3.0; pm.gravity = Vector3(0, -t * 4.0, 0); pm.scale_min = 0.4; pm.scale_max = 1.0; var g := Gradient.new(); g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)]); var gt := GradientTexture1D.new(); gt.gradient = g; pm.color_ramp = gt
	var q := QuadMesh.new(); q.size = Vector2(t * 0.010, t * 0.055); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.vertex_color_use_as_albedo = true; m.albedo_color = cor; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.render_priority = 14; q.material = m; a.draw_pass_1 = q; a.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY; a.process_material = pm; a.amount = n; a.lifetime = 0.9; a.explosiveness = 1.0 if uma else 0.35; a.one_shot = uma; a.position.y = 0.05; a.visibility_aabb = AABB(Vector3(-t * 3, -t, -t * 3), Vector3(t * 6, t * 5, t * 6)); return a

# ---------------------------------------------------------------- O que acontece de uma vez: raio, explosão, gelo, luz sagrada, tremor
const GOLPES := [["raio", "Raio"], ["fogo", "Explosão"], ["gelo", "Gelo"], ["sagrado", "Luz sagrada"], ["trevas", "Trevas"], ["tremor", "Tremor"],
	["meteoro", "Meteoro"], ["meteoros", "Chuva de meteoros"], ["cone_fogo", "Cone de fogo"], ["cone_frio", "Cone de frio"], ["acido", "Jato de ácido"], ["cadeia", "Relâmpago em cadeia"], ["arcano", "Explosão arcana"], ["missil", "Míssil mágico"], ["cura", "Cura"], ["necro", "Toque necrótico"], ["choque", "Onda de choque"], ["muralha", "Muralha de pedra"], ["tsunami", "Tsunami"]]
# O som que cada um usa: os que já existem na pasta sons.
const SOM_GOLPE := {"meteoro": "fogo", "meteoros": "fogo", "cone_fogo": "fogo", "cone_frio": "gelo", "acido": "gelo", "cadeia": "raio", "arcano": "trevas", "missil": "sagrado", "cura": "sagrado", "necro": "trevas", "choque": "tremor", "muralha": "tremor", "tsunami": "tremor"}
static func som_de(k: String) -> String: return SOM_GOLPE.get(k, k)
static func _pisca(a: float, ms: Array, l: Light3D) -> void:
	for m in ms: m.set_shader_parameter("vida", a)
	l.light_energy = a * 8.0
static func golpe(cena: Node3D, v: Vector3, k: String, tam: float, cam) -> void:
	var g := Node3D.new(); cena.add_child(g); g.position = v; g.add_to_group("golpes"); var par: bool = Dados.cfg.parado
	var vivos: Array = cena.get_tree().get_nodes_in_group("golpes").filter(func(x): return not x.is_queued_for_deletion()); if vivos.size() > (3 if Cenario.leve() else 12): vivos[0].queue_free()      # muitos ao mesmo tempo: o mais velho sai
	if SOM_GOLPE.has(k): _novos(g, v, k, tam, cam, par); return
	var l := OmniLight3D.new(); l.omni_range = 9.0 + tam * 7.0; l.position.y = 1.2 + tam * 0.6; l.shadow_enabled = false; l.omni_attenuation = 0.9; g.add_child(l); var tw := g.create_tween(); var dura := 1.5
	var cl: Color = {"raio": Color("bcd2ff"), "fogo": Color("ff9a3c"), "gelo": Color("9ad8ff"), "sagrado": Color("ffe7a0"), "trevas": Color("9a5cff"), "tremor": Color.BLACK}[k]; l.light_color = cl; l.light_energy = 0.0 if k == "tremor" else 9.0 if k == "raio" else 6.0
	if k == "raio":
		var al := maxf(26.0, cam._d * 1.3); var ms := []
		for q in 2: var n := faixa(Vector3.ZERO, al * 0.5, al, cl, 1.25, 13.0 + q * 5.0, 1.0 if q == 0 else 0.5); g.add_child(n); ms.append(n.material_override)
		g.add_child(_faisca(1.4 * sqrt(tam), 46, Color("d8e6ff"), true)); var ma := _chao("poca", 2.6 * tam, 0.05, [["tipo", 3], ["semente", randf()]]); g.add_child(ma)
		if par: tw.tween_interval(0.5)
		else:
			var ant := 1.3
			for z in [0.15, 1.1, 0.25, 0.8, 0.0]: tw.tween_method(_pisca.bind(ms, l), ant, z, 0.08 if z > 0.0 else 0.22); ant = z
		for m in ms: tw.tween_callback(m.set_shader_parameter.bind("vida", 0.0))
		tw.tween_callback(l.hide); tw.tween_interval(1.0); tw.tween_property(ma, "transparency", 1.0, 1.5); dura = 0.0
	elif k in ["fogo", "gelo", "trevas"]:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2(2, 2); mm.mesh = q; var nt := 9 if Cenario.leve() else 16; mm.instance_count = nt
		for z in nt: var dz := Vector3(randfn(0, 1), randfn(0.35, 0.8), randfn(0, 1)).normalized() * sqrt(randf()) * 0.9; dz.y = maxf(dz.y, -0.25); mm.set_instance_transform(z, Transform3D(Basis(), dz)); mm.set_instance_custom_data(z, Color(randf(), randf(), randf(), randf()))
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.custom_aabb = AABB(Vector3(-3, -1, -3) * tam, Vector3(6, 6, 6) * tam); var m := Recursos._novo("estouro"); var cs: Array = {"fogo": ["fff0a8", "f04a08", "1c1816"], "gelo": ["ffffff", "5ab8f0", "c8e4f4"], "trevas": ["c8a0ff", "4a1a90", "08040e"]}[k]; m.set_shader_parameter("quente", Color(cs[0])); m.set_shader_parameter("frio", Color(cs[1])); m.set_shader_parameter("fumo", Color(cs[2])); m.render_priority = 15; m.set_shader_parameter("tam", tam * 1.15); n.material_override = m; n.position.y = tam * 0.5; g.add_child(n); g.add_child(_faisca(2.2 * tam, 60, cl, true)); tw.set_parallel(); tw.tween_method(func(a: float): m.set_shader_parameter("vida", a), 1.0, 0.0, 2.2); tw.tween_property(l, "light_energy", 0.0, 0.9)
		if k == "fogo": var ma := _chao("poca", 3.4 * tam, 0.05, [["tipo", 3], ["semente", randf()]]); g.add_child(ma); tw.tween_property(ma, "transparency", 1.0, 1.0).set_delay(1.6)
		tw.set_parallel(false)
		g.add_child(_fumo(16, Vector3(tam * 1.6, 0.2, tam * 1.6), tam * 0.9, Color(cs[2]), 0.0, tam * 2.0, 0.25, Vector2.ZERO, 3))
	elif k == "sagrado":
		var f := Node3D.new(); g.add_child(f); _montar(f, {"item": "pronto:e_feixe", "cor": "ffe9b0", "opacidade": 1.0, "id": "g"}, tam * 2.0); var c := Node3D.new(); g.add_child(c); _montar(c, {"item": "pronto:e_circulo", "cor": "ffd878", "opacidade": 1.0, "id": "g"}, tam * 2.4); g.add_child(_faisca(1.6 * tam, 40, cl, true)); tw.set_parallel()
		for x in f.find_children("*", "MeshInstance3D", true, false) + c.find_children("*", "MeshInstance3D", true, false): tw.tween_method(func(a: float): x.material_override.set_shader_parameter("forca", a), 1.6, 0.0, 2.4).set_ease(Tween.EASE_IN)
		tw.tween_property(l, "light_energy", 0.0, 2.2); tw.set_parallel(false)
	if k in ["fogo", "tremor", "raio"] and not par: cam.tremer(0.25 * tam if k != "tremor" else 0.5 * tam, 0.5 if k != "tremor" else 1.6)
	if k == "tremor": g.add_child(_fumo(18, Vector3(tam * 4, 0.1, tam * 4), tam * 1.2, Color("8a7a66"), 0.45, tam * 1.2, 0.35, Vector2.ZERO, 4)); tw.tween_interval(1.4); tw.tween_property(g.get_child(g.get_child_count() - 1), "transparency", 1.0, 0.8)
	tw.tween_interval(maxf(0.1, dura * 0.2)); tw.tween_callback(g.queue_free)

# ---------------------------------------------------------------- Os golpes novos. Cada pedaço cuida da própria animação; no fim o grupo inteiro se apaga.
static func _rumo(d: Vector3) -> Basis: var y := d.cross(Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.UP).normalized(); return Basis(d, y, d.cross(y))      # o x aponta para d
static func _acende(g: Node3D, cor: Color, alcance: float, forca: float, espera: float, dura: float, onde := Vector3(0, 1.5, 0)) -> void:
	var l := OmniLight3D.new(); l.omni_range = alcance; l.light_color = cor; l.light_energy = 0.0; l.shadow_enabled = false; l.omni_attenuation = 0.9; l.position = onde; g.add_child(l)
	var tw := l.create_tween(); tw.tween_interval(maxf(espera, 0.01)); tw.tween_property(l, "light_energy", forca, 0.06); tw.tween_property(l, "light_energy", 0.0, dura)
# A vida do desenho vai de 1 a 0 (ou o que se pedir), depois da espera.
static func _gasta(n: GeometryInstance3D, k: String, de: float, ate: float, dura: float, espera := 0.0) -> void:
	var m: ShaderMaterial = n.material_override; m.set_shader_parameter(k, de); var tw := n.create_tween()
	if espera > 0.0: n.visible = false; tw.tween_interval(espera); tw.tween_callback(n.show)
	tw.tween_method(func(a: float): m.set_shader_parameter(k, a), de, ate, dura); tw.tween_callback(n.hide)
static func _estoura(g: Node3D, onde: Vector3, tam: float, cs: Array, dura: float, espera := 0.0) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2(2, 2); mm.mesh = q; var nt := 7 if Cenario.leve() else 14; mm.instance_count = nt
	for z in nt: var dz := Vector3(randfn(0, 1), randfn(0.35, 0.8), randfn(0, 1)).normalized() * sqrt(randf()) * 0.9; dz.y = maxf(dz.y, -0.25); mm.set_instance_transform(z, Transform3D(Basis(), dz)); mm.set_instance_custom_data(z, Color(randf(), randf(), randf(), randf()))
	var m := Recursos._novo("estouro"); m.set_shader_parameter("quente", Color(cs[0])); m.set_shader_parameter("frio", Color(cs[1])); m.set_shader_parameter("fumo", Color(cs[2])); m.set_shader_parameter("tam", tam); m.render_priority = 15
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.custom_aabb = AABB(Vector3(-3, -1, -3) * tam, Vector3(6, 6, 6) * tam); n.position = onde; g.add_child(n); _gasta(n, "vida", 1.0, 0.0, dura, espera)
static func _anel(g: Node3D, tam: float, cor: Color, cor2: Color, dura: float, espera := 0.0, y := 0.10) -> void: var n := _mag(_plano(tam), 4, cor, [["cor2", cor2]]); n.position.y = y; g.add_child(n); _gasta(n, "vida", 1.0, 0.0, dura, espera)
# Uma mancha no chão que se abre, fica e se fecha.
static func _mancha(g: Node3D, tam: float, ps: Array, espera: float, fica: float, onde := Vector3.ZERO) -> void:
	var n := _chao("poca", tam, 0.05, ps + [["tam", tam], ["semente", randf() * 7.0]]); n.position += onde; n.scale = Vector3(0.02, 1, 0.02); g.add_child(n); var tw := n.create_tween(); if espera > 0.0: tw.tween_interval(espera)
	tw.tween_property(n, "scale", Vector3.ONE, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); tw.tween_interval(fica); tw.tween_property(n, "scale", Vector3(0.02, 1, 0.02), 0.9).set_ease(Tween.EASE_IN); tw.tween_callback(n.hide)
static func _fagulhas(g: Node3D, t: float, n: int, cor: Color, espera := 0.0, onde := Vector3.ZERO) -> void:
	var a := _faisca(t, maxi(6, int(n * lerpf(0.4, 1.0, clampf(float(Dados.cfg.particulas), 0.0, 1.0)))), cor, true); a.position += onde; g.add_child(a); if espera > 0.0: a.emitting = false; var tw := a.create_tween(); tw.tween_interval(espera); tw.tween_callback(a.set.bind("emitting", true))
# Fumaça que se levanta e some.
static func _poeira(g: Node3D, n: int, area: Vector3, tam: float, cor: Color, denso: float, sobe: float, dura: float, espera := 0.0, acende := 0.0) -> void:
	var f := _fumo(maxi(4, int(n * lerpf(0.45, 1.0, clampf(float(Dados.cfg.particulas), 0.0, 1.0)))), area, tam, cor, denso, sobe, 0.32, Vector2.ZERO, randi() % 900, acende); g.add_child(f); _gasta(f, "some", 1.0, 0.0, dura, espera)
# Bolinhas que seguem uma curva de arremesso: ácido, estilhaços.
static func _jato(g: Node3D, de: Vector3, ate: Vector3, tempo: float, dura: float, cor: Color, tam: float, soma: bool) -> void:
	var a := GPUParticles3D.new(); a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var pm := ParticleProcessMaterial.new(); var gr := Vector3(0, -7.0, 0); var v0 := (ate - de) / tempo - gr * tempo * 0.5; pm.gravity = gr; pm.direction = v0.normalized(); pm.spread = 3.0; pm.initial_velocity_min = v0.length() * 0.95; pm.initial_velocity_max = v0.length() * 1.04; pm.scale_min = 0.5; pm.scale_max = 1.4
	var q := QuadMesh.new(); q.size = Vector2(tam * 0.55, tam * 1.5); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = cor; m.albedo_texture = Ar.bola(); m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.render_priority = 14; if soma: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = m; a.draw_pass_1 = q; a.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY; a.process_material = pm; a.amount = maxi(12, int(90 * lerpf(0.3, 1.0, clampf(float(Dados.cfg.particulas), 0.0, 1.0)))); a.lifetime = tempo; a.position = de; a.visibility_aabb = AABB(Vector3.ONE * -30.0, Vector3.ONE * 60.0); g.add_child(a)
	var tw := a.create_tween(); tw.tween_interval(dura); tw.tween_callback(a.set.bind("emitting", false))
# Coisa que voa: miolo brilhante e dois rastros cruzados, virados para onde ela vai. O x do nó é a frente.
static func _voador(g: Node3D, comp: float, larg: float, cor: Color, cor2: Color) -> Node3D:
	var n := Node3D.new(); g.add_child(n)
	for k in 2: var q := _quadro(comp, larg); q.center_offset = Vector3(-comp * 0.5 + larg * 0.35, 0, 0); var x := _mag(q, 7, cor, [["cor2", cor2], ["semente", randf() * 9.0]]); x.rotation.x = PI / 2 * k; n.add_child(x)
	return n
static func _cai(g: Node3D, onde: Vector3, tam: float, espera: float, cam, treme: bool) -> void:
	var de := onde + Vector3(randf_range(-9, 9), 34.0, randf_range(-9, 9) - 6.0); var d := (onde - de).normalized(); var n := _voador(g, 9.0 * tam, 1.7 * tam, Color("ff6a18"), Color("ffe08a")); n.basis = _rumo(d); n.position = de; n.visible = false; var voa := 0.85
	var pe := SphereMesh.new(); pe.radius = 0.42 * tam; pe.height = 0.84 * tam; pe.radial_segments = 8; pe.rings = 4; var mt := StandardMaterial3D.new(); mt.albedo_color = Color("2a1a14"); mt.emission_enabled = true; mt.emission = Color("ff5a14"); mt.emission_energy_multiplier = 1.4; mt.roughness = 1.0; n.add_child(_no(pe, mt))
	var tw := n.create_tween(); tw.tween_interval(maxf(espera, 0.01)); tw.tween_callback(n.show); tw.tween_property(n, "position", onde, voa).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); tw.tween_callback(n.hide); if treme: tw.tween_callback(cam.tremer.bind(0.35 * tam, 0.8))
	var q := espera + voa; _estoura(g, onde + Vector3(0, tam * 0.5, 0), tam * 1.25, ["fff0a8", "f04a08", "1c1816"], 2.0, q); _anel(g, 8.0 * tam, Color("ff8a3c"), Color("fff0c8"), 0.8, q); g.get_child(-1).position += onde; _mancha(g, 3.6 * tam, [["tipo", 3]], q, 1.1, onde); _fagulhas(g, 2.4 * tam, 54, Color("ffb060"), q, onde)
static func _novos(g: Node3D, v: Vector3, k: String, tam: float, cam, par: bool) -> void:
	var leve := Cenario.leve(); var vi: Camera3D = cam.cam; var f := v - vi.global_position; f.y = 0.0      # f: para longe de quem olha; é para lá que cones e ondas vão
	if f.length() < 0.1: f = -vi.global_basis.z; f.y = 0.0
	f = f.normalized() if f.length() > 0.01 else Vector3.FORWARD; var fim := 3.0; var vira := atan2(f.x, f.z)
	var cl: Color = {"meteoro": Color("ff8a3c"), "meteoros": Color("ff8a3c"), "cone_fogo": Color("ff8a3c"), "cone_frio": Color("9ad8ff"), "acido": Color("8aff3a"), "cadeia": Color("bcd2ff"), "arcano": Color("a060ff"), "missil": Color("b8a0ff"), "cura": Color("8affa8"), "necro": Color("7ad890"), "choque": Color("d8e4ff"), "muralha": Color("c8b8a0"), "tsunami": Color("a8d8e8")}[k]
	if par:      # quem desligou o movimento vê só a marca, parada, por um instante
		var q := _mag(_plano(5.0 * tam), 4, cl, [["vida", 0.45]]); q.position.y = 0.1; g.add_child(q); var tp := g.create_tween(); tp.tween_interval(1.2); tp.tween_callback(g.queue_free); return
	match k:
		"meteoro": _cai(g, Vector3.ZERO, tam * 1.35, 0.0, cam, true); _acende(g, cl, 14.0 + tam * 8.0, 9.0, 0.85, 1.1, Vector3(0, 2.0 * tam, 0)); _poeira(g, 16, Vector3(tam * 3.0, 0.2, tam * 3.0), tam * 1.6, Color("3a3430"), 0.5, tam * 3.0, 2.4, 0.95, 0.5); fim = 4.4
		"meteoros":
			var n := 5 if leve else 9; for i in n: var a := i * 2.39996 + randf(); var q := tam * (0.5 + 4.2 * sqrt((i + 0.5) / n)); _cai(g, Vector3(cos(a) * q, 0, sin(a) * q), tam * randf_range(0.5, 0.85), i * 0.18 + randf() * 0.10, cam, i % 3 == 0)
			_acende(g, cl, 20.0 + tam * 10.0, 6.0, 0.9, n * 0.18 + 0.8, Vector3(0, 4, 0)); fim = n * 0.18 + 3.2
		"cone_fogo", "cone_frio":
			var fogo := k == "cone_fogo"; var al := 6.0 * tam
			for i in (1 if leve else 2):
				var e: float = [1.0, 0.68][i]; var n := _mag(_casca(func(w: float) -> Vector2: return Vector2((0.05 + 0.5 * w * al) * e, w * al), 18 if leve else 32, 8, true), 8, Color("f04a08") if fogo else Color("3a90e0"), [["cor2", Color("ffe08a") if fogo else Color("f4fcff")]]); n.basis = Basis(Vector3.UP.cross(f), f, Vector3.UP.cross(f).cross(f)); n.position.y = 0.9; g.add_child(n); _gasta(n, "vida", 1.0, 0.0, 1.5, i * 0.06)
			_acende(g, cl, 8.0 + al, 6.0, 0.15, 1.1, f * al * 0.5 + Vector3(0, 1.6, 0)); for i in 3: _mancha(g, tam * (1.4 + i * 1.1), [["tipo", 3 if fogo else 2]], 0.25 + i * 0.16, 1.5, f * al * (0.28 + i * 0.28))
			_fagulhas(g, 1.6 * tam, 30, cl, 0.3, f * al * 0.5); fim = 4.4
		"acido":
			var de := -f * 5.0 * tam + Vector3(0, 1.5, 0); _jato(g, de, Vector3(0, 0.1, 0), 0.62, 0.95, Color("8ae83a"), 0.30 * sqrt(tam), false); _jato(g, de, Vector3(0, 0.1, 0), 0.62, 0.95, Color(0.5, 1.0, 0.2, 0.5), 0.5 * sqrt(tam), true)
			_mancha(g, 3.2 * tam, [["tipo", 4], ["cor", Color("6fd028")]], 0.5, 2.4); _mancha(g, 1.3 * tam, [["tipo", 4], ["cor", Color("6fd028")]], 0.7, 1.9, f * 1.9 * tam); _poeira(g, 12, Vector3(tam * 2.0, 0.1, tam * 2.0), tam * 0.9, Color("a8e070"), 0.34, tam * 1.5, 2.6, 0.6); _acende(g, cl, 6.0 + tam * 4.0, 3.0, 0.5, 2.2); fim = 4.7
		"cadeia":
			var ps := [-f * 6.0 * tam + Vector3(0, 1.6, 0), Vector3(0, 0.9, 0)]; var ant := Vector3(0, 0.9, 0); var g0 := vira
			for i in 4: g0 += randf_range(1.2, 2.4) * (1.0 if i % 2 == 0 else -1.0); ant = (ant + Vector3(sin(g0), 0, cos(g0)) * randf_range(2.2, 3.6) * tam).limit_length(6.5 * tam); ant.y = 0.9; ps.append(ant)
			for i in ps.size() - 1:
				var a: Vector3 = ps[i]; var b: Vector3 = ps[i + 1]; var co := a.distance_to(b); if co < 0.3: continue
				for j in (1 if leve else 2): var n := faixa(a, maxf(1.2, co * 0.42), co, cl, 0.0, 15.0 + j * 6.0, 1.9 if j == 0 else 1.0); n.basis = Basis(Quaternion(Vector3.UP, (b - a) / co)); g.add_child(n); _gasta(n, "vida", 1.3, 0.25, 0.75, 0.02 + i * 0.11)
				_fagulhas(g, 0.9, 14, Color("d8e6ff"), 0.05 + i * 0.11, b)
			_acende(g, cl, 10.0 + tam * 6.0, 8.0, 0.02, 1.0); cam.tremer(0.14 * tam, 0.5); fim = 2.2
		"arcano":
			_estoura(g, Vector3(0, tam * 0.7, 0), tam * 1.1, ["f4e0ff", "8a3cff", "140828"], 1.9, 0.28); _anel(g, 9.0 * tam, Color("9a5cff"), Color("f0e0ff"), 0.9, 0.3); _anel(g, 5.5 * tam, Color("4ac0ff"), Color("ffffff"), 0.7, 0.42, 0.14); _fagulhas(g, 2.2 * tam, 60, Color("d0a8ff"), 0.3)
			var n := _chao("runas", 4.6 * tam, 0.06, [["tipo", 0], ["desenho", 2], ["cor", Color("8a50ff")], ["forca", 1.0]]); n.scale = Vector3(0.1, 1, 0.1); g.add_child(n); var tr := n.create_tween(); tr.tween_property(n, "scale", Vector3.ONE, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK); _gasta(n, "forca", 1.6, 0.0, 2.4); _acende(g, cl, 9.0 + tam * 7.0, 8.0, 0.28, 1.0); fim = 3.0
		"missil":
			var nd := 3 if leve else 5; var de := -f * 8.0 + Vector3(0, 2.2, 0); var la := Vector3.UP.cross(f)
			for i in nd:
				var n := _voador(g, 1.9, 0.34, Color("9a70ff"), Color("ffffff")); n.visible = false; var ab := (i - (nd - 1) * 0.5) * 1.9; var mei := de * 0.5 + la * ab * 1.5 + Vector3(0, 1.6 + absf(ab) * 0.3, 0); var pf := Vector3(randf_range(-0.3, 0.3), 0.9, randf_range(-0.3, 0.3)) * tam; var es := 0.02 + i * 0.13; var tw := n.create_tween()
				tw.tween_interval(es); tw.tween_callback(n.show); tw.tween_method(func(u: float): var p1 := de.lerp(mei, u); var p2 := mei.lerp(pf, u); n.position = p1.lerp(p2, u); n.basis = _rumo((p2 - p1).normalized()), 0.0, 1.0, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE); tw.tween_callback(n.hide); _fagulhas(g, 1.1, 18, Color("d8c8ff"), es + 0.55, pf); _estoura(g, pf, 0.42 * tam, ["ffffff", "9a70ff", "1a1030"], 0.8, es + 0.55)
			_acende(g, cl, 6.0 + tam * 3.0, 5.0, 0.5, 1.0); fim = 2.4
		"cura":
			var co := _casca(func(w: float) -> Vector2: return Vector2(tam * (0.85 + 0.12 * w), w * 3.4 * tam), 20 if leve else 36, 4); var n := _mag(co, 5, Color("5aff8a")); g.add_child(n); _gasta(n, "vida", 1.15, 0.0, 2.6); var ru := _chao("runas", 2.8 * tam, 0.06, [["tipo", 0], ["desenho", 1], ["cor", Color("8affa0")], ["forca", 1.0]]); g.add_child(ru); _gasta(ru, "forca", 1.1, 0.0, 2.6)
			_ar(g, {"centelha": 0.4}, Vector3(tam * 2.0, tam * 3.0, tam * 2.0), 0.7); _acende(g, cl, 6.0 + tam * 4.0, 3.5, 0.05, 2.3, Vector3(0, 1.8 * tam, 0)); fim = 2.9
		"necro":
			_estoura(g, Vector3(0, 0.9 * tam, 0), tam * 0.7, ["d8ffc8", "2a7a42", "050a06"], 1.6, 0.18); _mancha(g, 2.6 * tam, [["tipo", 5], ["cor", Color("08140a")]], 0.1, 1.7); _poeira(g, 14, Vector3(tam * 1.5, 0.2, tam * 1.5), tam * 0.8, Color("101a12"), 0.72, tam * 3.0, 2.6, 0.1); var n := _mag(_casca(func(w: float) -> Vector2: return Vector2(tam * (0.95 - 0.6 * w), w * 2.6 * tam), 24, 4), 5, Color("38c060")); g.add_child(n); _gasta(n, "vida", 0.8, 0.0, 1.7); _acende(g, cl, 6.0 + tam * 4.0, 4.0, 0.15, 1.3); fim = 3.0
		"choque":
			_anel(g, 12.0 * tam, Color("a8c8ff"), Color("ffffff"), 0.9); _anel(g, 8.0 * tam, Color("d8c8a8"), Color("fff8e8"), 0.8, 0.16, 0.14); var n := _mag(SphereMesh.new(), 0, Color("bcd8ff"), [["forca", 0.8]]); n.scale = Vector3.ONE * 0.5; g.add_child(n); var tr := n.create_tween(); tr.tween_property(n, "scale", Vector3.ONE * 11.0 * tam, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); _gasta(n, "vida", 1.0, 0.0, 0.5)
			_poeira(g, 20, Vector3(tam * 7.0, 0.1, tam * 7.0), tam * 1.3, Color("a89878"), 0.42, tam * 1.2, 1.6, 0.1); _acende(g, cl, 8.0 + tam * 6.0, 5.0, 0.02, 0.5); cam.tremer(0.35 * tam, 0.7); fim = 2.2
		"muralha":
			var np := 6; var la := Vector3.UP.cross(f); var al := 2.7 * tam; var w := 1.15 * tam; var mu := Recursos.mat("muro")
			for i in np:
				var b := BoxMesh.new(); var h := al * randf_range(0.86, 1.08); b.size = Vector3(w * 1.02, h, 0.62 * tam); var n := MeshInstance3D.new(); n.mesh = b; n.material_override = mu; n.rotation = Vector3(randf_range(-0.03, 0.03), vira + randf_range(-0.05, 0.05), randf_range(-0.03, 0.03)); var em := la * (i - (np - 1) * 0.5) * w; n.position = em + Vector3(0, -h * 0.55, 0); g.add_child(n)
				var tw := n.create_tween(); tw.tween_interval(0.02 + absf(i - (np - 1) * 0.5) * 0.10); tw.tween_property(n, "position", em + Vector3(0, h * 0.46, 0), 0.42).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK); tw.tween_interval(3.0); tw.tween_property(n, "position", em + Vector3(0, -h * 0.6, 0), 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); tw.tween_callback(n.hide)
			for z in [0.05, 3.4]: _poeira(g, 16, Vector3(w * np, 0.1, w * np) * 0.9, tam * 0.9, Color("9a8a70"), 0.40, tam * 1.1, 1.4, z)
			cam.tremer(0.30 * tam, 0.8); fim = 4.8
		"tsunami":
			var al := 4.2 * tam; var n := Node3D.new(); n.rotation.y = vira; n.position = -f * 15.0 * tam - Vector3(0, al * 0.9, 0); g.add_child(n); var on := _parede_agua(17.0 * tam, al, Color("1e6a80"), 1.0, 3); n.add_child(on); var es := _fumo(8 if leve else 22, Vector3(16.0 * tam, 0.2, al * 0.3), al * 0.5, Color("eef6fa"), 0.5, al * 0.6, 0.6, Vector2(0, al * 0.3), 5); es.position.z = al * 0.35; n.add_child(es)
			var tw := n.create_tween(); tw.tween_property(n, "position", -f * 10.0 * tam, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE); tw.tween_property(n, "position", f * 7.0 * tam, 2.1); tw.tween_property(n, "position", f * 12.0 * tam - Vector3(0, al * 1.05, 0), 1.1).set_ease(Tween.EASE_IN); tw.tween_callback(n.hide)
			var te := g.create_tween(); te.tween_interval(1.6); te.tween_callback(cam.tremer.bind(0.4 * tam, 1.4)); _mancha(g, 11.0 * tam, [["tipo", 0], ["cor", Color("2a7a90")]], 2.0, 1.4); fim = 4.8
	var ft := g.create_tween(); ft.tween_interval(fim); ft.tween_callback(g.queue_free)
