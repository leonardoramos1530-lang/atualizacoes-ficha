class_name Agua
# O mar que mexe: a altura da água em qualquer ponto (a mesma conta do desenho), a malha com mais pontos perto da câmera e a névoa de dentro d'água.
# A conta das ondas repete a cada 600 s sem emenda. Cada PC vê as suas: as ondas balançam, mas nunca tiram nada do lugar.

# nome, altura das ondas em metros, quanto do movimento sobra (sugestão para o Mestre)
const ESTADOS := [["Calmo", 0.05, 1.0], ["Normal", 0.16, 1.0], ["Agitado", 0.75, 0.75], ["Tormenta", 2.1, 0.5]]
# AS MESMAS CONTAS DE cena/agua.gdshaderinc. para onde e quão apertada (x, z), pressa, parte da altura
const OL: Array[Vector4] = [Vector4(0.09679, 0.03523, 0.858702, 0.30), Vector4(0.14225, -0.07564, 1.068142, 0.24), Vector4(0.14878, 0.19043, 1.308997, 0.18), Vector4(0.16779, -0.32932, 1.612684, 0.13), Vector4(0.54105, 0.07604, 1.968731, 0.09), Vector4(-0.29438, -0.80880, 2.471386, 0.06)]
static var centro := Vector2.ZERO      # o meio da malha da água; longe dele as ondas somem
static var fim := 180.0
static var ganho := 1.0                # menos que 1 onde há praia, para a onda não subir nas ilhas
static var agora := -1.0               # o estado do mar que se vê, de 0 a 3: muda aos poucos quando o Mestre troca

static func tempo() -> float: return 0.0 if Dados.cfg.get("parado", false) else fmod(Time.get_ticks_msec() / 1000.0, 600.0)
# Quanto as ondas sobem neste PC. No leve o mar é liso.
static func amplitude(mar: float) -> float:
	if Cenario.leve(): return 0.0
	mar = clampf(mar, 0.0, 3.0); var k := mini(int(mar), 2); var a: float = ESTADOS[k][1]; var b: float = ESTADOS[k + 1][1]; return lerpf(a, b, mar - k) * ganho
static func altura(x: float, z: float, t: float, mar: float) -> float:
	var a := amplitude(mar); if a <= 0.0: return 0.0
	var q := 1.0 - smoothstep(fim * 0.6, fim, Vector2(x, z).distance_to(centro)); if q <= 0.0: return 0.0
	var s := 0.0
	for o: Vector4 in OL: var f: float = x * o.x + z * o.y - t * o.z; s += o.w * (sin(f) - 0.2 * cos(2.0 * f))
	return s * (0.72 + 0.28 * sin(x * 0.0131 + z * 0.0087 + t * 0.062832)) * a * q
# Como uma coisa de raio r boia ali: quanto sobe e como se inclina (já no giro dela, em graus). O x e o z nunca mudam.
static func balanco(x: float, z: float, r: float, giro: float, t: float, mar: float) -> Dictionary:
	if amplitude(mar) <= 0.0: return {"y": 0.0, "base": Basis()}
	r = maxf(r, 0.4); var a := altura(x - r, z, t, mar); var b := altura(x + r, z, t, mar); var c := altura(x, z - r, t, mar); var d := altura(x, z + r, t, mar)
	var n := Vector3(a - b, 2.0 * r * 1.25, c - d).normalized().rotated(Vector3.UP, -deg_to_rad(giro)); return {"y": (a + b + c + d) * 0.25, "base": Basis(Quaternion(Vector3.UP, n)) if n.y < 0.99999 else Basis()}

# ---------------------------------------------------------------- O desenho
# Qual dos três serve: opaco quando não há chão embaixo (e para lava e gelo), com praia nos PCs normais, simples nos fracos.
static func desenho(tipo: int, sem_chao: bool) -> Shader:
	var k := "agua" if tipo == 4 else "agua_funda" if sem_chao or tipo in [2, 3] else "agua" if Cenario.leve() else "agua_margem"
	return load("res://cena/%s.gdshader" % k)
static var _ms := {}
# Um quadrado de lado metros com pontos de 2 em 2 m no meio e cada vez mais largos para fora.
static func malha(lado: float) -> Mesh:
	var nv := int(Dados.cfg.get("nivel", 1)); var ch := "%d|%d" % [int(lado), nv]
	if _ms.has(ch): return _ms[ch]
	var meio := 60.0 if nv < 2 else 90.0; var ps: Array[float] = []; var v := 0.0; var passo := 2.0; var me := lado * 0.5
	while v < meio: ps.append(v); v += 2.0
	while v < me: ps.append(v); passo *= 1.13; v += passo
	ps.append(me); var p := PackedFloat32Array()
	for k in range(ps.size() - 1, 0, -1): p.append(-ps[k])
	for x in ps: p.append(x)
	var n := p.size(); var vs := PackedVector3Array(); vs.resize(n * n); var no := PackedVector3Array(); no.resize(n * n); no.fill(Vector3.UP); var ix := PackedInt32Array(); ix.resize((n - 1) * (n - 1) * 6); var w := 0
	for b in n: for a in n: vs[b * n + a] = Vector3(p[a], 0.0, p[b])
	for b in n - 1:
		for a in n - 1: var i := b * n + a; ix[w] = i; ix[w + 1] = i + 1; ix[w + 2] = i + n + 1; ix[w + 3] = i; ix[w + 4] = i + n + 1; ix[w + 5] = i + n; w += 6
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = vs; ar[Mesh.ARRAY_NORMAL] = no; ar[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); _ms.clear(); _ms[ch] = m; return m
# A cada quadro: conta ao desenho que horas são e como está o mar. Devolve se a câmera está dentro d'água.
static func passo(mt: ShaderMaterial, no: Node3D, mar: float, olho: Vector3, dt: float) -> bool:
	agora = mar if agora < 0.0 else move_toward(agora, mar, dt * 0.6); centro = Vector2(no.global_position.x, no.global_position.z); fim = 130.0 if int(Dados.cfg.get("nivel", 1)) < 2 else 200.0
	var t := tempo(); var dentro := olho.y < no.global_position.y + altura(olho.x, olho.z, t, agora) - 0.02
	for q in [["tempo", t], ["alta", amplitude(agora)], ["agito", agora if not Cenario.leve() else 1.0], ["fim", fim], ["por_baixo", 1.0 if dentro else 0.0]]: mt.set_shader_parameter(q[0], q[1])
	return dentro

# ---------------------------------------------------------------- Debaixo d'água
const NEB := ["fog_enabled", "fog_mode", "fog_depth_begin", "fog_depth_end", "fog_depth_curve", "fog_density", "fog_light_color", "fog_light_energy", "fog_sky_affect", "fog_height_density", "fog_sun_scatter"]
# Liga ou desliga a névoa azul. Guarda a neblina de antes e devolve igual ao sair.
static func sob(e: Environment, sim: bool, cor: Color) -> void:
	if not sim:
		if e.has_meta("seco"):
			var g: Dictionary = e.get_meta("seco"); e.remove_meta("seco")
			for k in g: e.set(k, g[k])
		return
	if not e.has_meta("seco"):
		var s := {}; for k in NEB: s[k] = e.get(k)
		e.set_meta("seco", s)
	e.fog_enabled = true; e.fog_mode = Environment.FOG_MODE_DEPTH; e.fog_depth_begin = -6.0; e.fog_depth_end = 42.0; e.fog_depth_curve = 0.8; e.fog_density = 1.0; e.fog_light_color = cor; e.fog_light_energy = 1.0; e.fog_sky_affect = 1.0; e.fog_height_density = 0.0; e.fog_sun_scatter = 0.0
# Bolhinhas e poeira do mar em volta da câmera, para dar fundo ao mergulho.
static func bolhas() -> Node3D:
	var a := Ar.new(); a.name = "bolhas"; a.aplicar({"centelha": 0.45 if not Cenario.leve() else 0.25, "poeira": 0.5}, Vector3(22, 14, 22), 0.5); return a
