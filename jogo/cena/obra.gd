class_name Obra
# Levanta paredes, telhados, muralhas, torres e masmorras numa malha só por pedaço. UV em metros; UV2.x = qual textura, UV2.y = 1 piso com malha, 2 janela que acende, 3 pano.

const TABUA := 10; const TELHA := 11; const REBOCO := 12; const MURO := 13; const LAJE := 9; const ROCHA := 8; const PEDRAS := 7; const TERRA := 6
const ALTO := 3.0
var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var w := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
var t := Transform3D.IDENTITY
func vazia() -> bool: return v.is_empty()
func malha() -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = w; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
# Junta outra obra a esta, em outro lugar.
func soma(q: Obra, tr: Transform3D) -> void:
	var k := v.size(); for p in q.v: v.append(tr * p)
	for p in q.n: n.append((tr.basis * p).normalized())
	u.append_array(q.u); w.append_array(q.w); c.append_array(q.c); for i in q.ix: ix.append(i + k)
# Quatro cantos em volta, vistos de fora no sentido do relógio.
func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, cam: int, cor: Color, fl := 0.0, ua := Vector2.INF, ub := Vector2.INF) -> void:
	var nn := (b - a).cross(e - a).normalized(); var k := v.size(); var q := [a, b, d, e]; var lx := a.distance_to(b); var ly := a.distance_to(e); var o := Vector2(0, 0) if ua == Vector2.INF else ua; var f := Vector2(lx, ly) if ub == Vector2.INF else ub
	nn = (t.basis * nn).normalized()
	for p in q: v.append(t * p); n.append(nn); c.append(cor); w.append(Vector2(cam, fl))
	u.append(Vector2(o.x, o.y + f.y)); u.append(Vector2(o.x + f.x, o.y + f.y)); u.append(Vector2(o.x + f.x, o.y)); u.append(o); ix.append_array([k, k + 2, k + 1, k, k + 3, k + 2])
func tri(a: Vector3, b: Vector3, d: Vector3, cam: int, cor: Color) -> void:
	var nn := (t.basis * (b - a).cross(d - a)).normalized(); var k := v.size()
	var deitado := absf(nn.y) > 0.75      # tampo: a textura corre pelo chão, senão sai uma linha só (e cai no rejunte, preta)
	for p in [a, b, d]: v.append(t * p); n.append(nn); c.append(cor); w.append(Vector2(cam, 0)); u.append(Vector2(p.x, p.z) if deitado else Vector2(p.x + p.z, -p.y))
	ix.append_array([k, k + 2, k + 1])
# Relevo em anéis fechados g[anel][gomo], de fora (ou de baixo) para dentro, com a luz lisa. quem(centro, normal) devolve [material, cor, bandeira].
func aneis(g: Array, quem: Callable) -> void:
	var na := g.size(); var nn: int = (g[0] as Array).size(); var ns := []
	for a in na:
		var l := []; for i in nn: var di: Vector3 = g[a][(i + 1) % nn] - g[a][(i + nn - 1) % nn]; var da: Vector3 = g[mini(a + 1, na - 1)][i] - g[maxi(a - 1, 0)][i]; var z := da.cross(di); l.append(z.normalized() if z.length() > 1e-6 else Vector3.UP)
		ns.append(l)
	for a in na - 1:
		for i in nn:
			var j := (i + 1) % nn; var q := [[a, i], [a + 1, i], [a + 1, j], [a, j]]; var m := Vector3.ZERO; var no := Vector3.ZERO; for x in q: m += (g[x[0]][x[1]] as Vector3) / 4.0; no += ns[x[0]][x[1]]
			no = no.normalized(); var r: Array = quem.call(m, no); var k := v.size(); var an := atan2(m.z, m.x); var rr := Vector2(m.x, m.z).length()
			for x in q: var p: Vector3 = g[x[0]][x[1]]; v.append(t * p); n.append((t.basis * (ns[x[0]][x[1]] as Vector3)).normalized()); c.append(r[1]); w.append(Vector2(r[0], r[2])); u.append(Vector2(p.x, p.z) if absf(no.y) > 0.6 else Vector2((an + angle_difference(an, atan2(p.z, p.x))) * rr, -p.y))
			ix.append_array([k, k + 2, k + 1, k, k + 3, k + 2])
# Pano esticado numa grade de pontos g[coluna][linha], dos dois lados, com a luz lisa de um ponto ao outro. frente: o lado que se vê com as colunas indo para a direita.
func pano(g: Array, cam: int, frente: Color, tras: Color, gomo := 1.0) -> void:
	var nx := g.size() - 1; var ny: int = (g[0] as Array).size() - 1; var ns := []
	for i in nx + 1:
		var l := []
		for j in ny + 1:
			var dx: Vector3 = g[mini(i + 1, nx)][j] - g[maxi(i - 1, 0)][j]; var dy: Vector3 = g[i][mini(j + 1, ny)] - g[i][maxi(j - 1, 0)]; var z := t.basis * dx.cross(dy); l.append(z.normalized() if z.length() > 1e-5 else l[-1] if not l.is_empty() else Vector3.BACK)      # onde as colunas se juntam numa ponta só, vale a luz da linha de antes
		ns.append(l)
	for i in nx:
		for j in ny:
			for s in [1, -1]:
				var k := v.size(); var cor := (frente if s > 0 else tras) * (1.0 if i % 2 == 0 else gomo)
				for q in ([[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]] if s > 0 else [[i + 1, j], [i, j], [i, j + 1], [i + 1, j + 1]]): v.append(t * (g[q[0]][q[1]] as Vector3)); n.append(ns[q[0]][q[1]] * s); c.append(cor); w.append(Vector2(cam, 3.0)); u.append(Vector2(q[0], -q[1]))
				ix.append_array([k, k + 2, k + 1, k, k + 3, k + 2])
# Caixa de canto a canto. lados: letras das faces que aparecem (f frente +z, t trás, e esquerda, d direita, c cima, b baixo).
func caixa(a: Vector3, b: Vector3, cam: int, cor: Color, lados := "ftedc", escuro := 1.0) -> void:
	var cc := Color(cor.r * escuro, cor.g * escuro, cor.b * escuro)
	for l in lados:
		match l:
			"f": quad(Vector3(a.x, a.y, b.z), Vector3(b.x, a.y, b.z), b, Vector3(a.x, b.y, b.z), cam, cc, 0.0, Vector2(a.x, -b.y), Vector2(b.x - a.x, b.y - a.y))
			"t": quad(Vector3(b.x, a.y, a.z), a, Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), cam, cc, 0.0, Vector2(-b.x, -b.y), Vector2(b.x - a.x, b.y - a.y))
			"e": quad(a, Vector3(a.x, a.y, b.z), Vector3(a.x, b.y, b.z), Vector3(a.x, b.y, a.z), cam, cc, 0.0, Vector2(a.z, -b.y), Vector2(b.z - a.z, b.y - a.y))
			"d": quad(Vector3(b.x, a.y, b.z), Vector3(b.x, a.y, a.z), Vector3(b.x, b.y, a.z), b, cam, cc, 0.0, Vector2(-b.z, -b.y), Vector2(b.z - a.z, b.y - a.y))
			"c": quad(Vector3(a.x, b.y, b.z), b, Vector3(b.x, b.y, a.z), Vector3(a.x, b.y, a.z), cam, cor, 0.0, Vector2(a.x, a.z), Vector2(b.x - a.x, b.z - a.z))
			"b": quad(a, Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), Vector3(a.x, a.y, b.z), cam, cc)
func cilindro(p: Vector3, r0: float, r1: float, h: float, cam: int, cor: Color, lad := 14, tampa := true, cam2 := -1) -> void:
	for k in lad:
		var a := TAU * k / lad; var b := TAU * (k + 1) / lad; var d0 := Vector3(cos(a), 0, sin(a)); var d1 := Vector3(cos(b), 0, sin(b)); var i := v.size(); var per := TAU * maxf(r0, r1) / lad; var lc := Vector2(r0 - r1, h).length(); var ny := (r0 - r1) / maxf(h, 0.01)
		for q in [[d1, r0, 0.0, k + 1], [d0, r0, 0.0, k], [d0, r1, h, k], [d1, r1, h, k + 1]]: v.append(t * (p + q[0] * q[1] + Vector3(0, q[2], 0))); n.append((t.basis * (q[0] + Vector3(0, ny, 0))).normalized()); c.append(cor); w.append(Vector2(cam, 0)); u.append(Vector2(-q[3] * per, -q[2] / maxf(h, 0.01) * lc))
		ix.append_array([i, i + 2, i + 1, i, i + 3, i + 2])
		if tampa and r1 > 0.02: tri(p + d1 * r1 + Vector3(0, h, 0), p + d0 * r1 + Vector3(0, h, 0), p + Vector3(0, h, 0), cam if cam2 < 0 else cam2, cor)

# Um disco em pé, virado para +z: cubo de roda, rosácea, escudo.
func cilindro_z(p: Vector3, r: float, h: float, cam: int, cor: Color, lad := 16) -> void: var g := t; t = g * Transform3D(Basis(Vector3.RIGHT, PI / 2), p); cilindro(Vector3.ZERO, r, r, h, cam, cor, lad, true); t = g
# A parede de dentro de um cesto ou de uma bacia.
func cilindro_dentro(p: Vector3, r: float, h: float, cam: int, cor: Color, lad := 8) -> void:
	for k in lad: var a := TAU * k / lad; var b := TAU * (k + 1) / lad; var q := p + Vector3(cos(a), 0, sin(a)) * r; var z := p + Vector3(cos(b), 0, sin(b)) * r; var s := Vector3(0, h, 0); quad(q, z, z + s, q + s, cam, cor)
# Uma janela com caixilho pregada num costado: p é o meio, d a direção para a direita de quem olha de fora.
func _janela_casco(p: Vector3, d: Vector3, lg: float, al: float) -> void:
	var g := t; var ez := d.cross(Vector3.UP).normalized(); t = g * Transform3D(Basis(d, Vector3.UP, ez), p); _vidro(-lg / 2, lg / 2, -al / 2, al / 2, 0.03, Color(0.95, 0.72, 0.36, 1.0), false)
	for q in [[-lg / 2 - 0.07, -al / 2 - 0.07, -lg / 2, al / 2 + 0.07], [lg / 2, -al / 2 - 0.07, lg / 2 + 0.07, al / 2 + 0.07], [-lg / 2, al / 2, lg / 2, al / 2 + 0.07], [-lg / 2, -al / 2 - 0.07, lg / 2, -al / 2]]: caixa(Vector3(q[0], q[1], -0.05), Vector3(q[2], q[3], 0.07), TABUA, MAD, "fedcb")
	t = g
func chama(a: Vector3, b: Vector3, d: Vector3) -> void:      # dos dois lados, acesa (UV2.y = 4)
	for l in [[a, b, d], [b, a, d]]: var k := v.size(); tri(l[0], l[1], l[2], REBOCO, Color(1.0, 0.45, 0.09)); for i in 3: w[k + i] = Vector2(REBOCO, 4.0)
	c[v.size() - 1] = Color(1.0, 0.82, 0.25); c[v.size() - 4] = Color(1.0, 0.82, 0.25)
func vitral_tri(a: Vector3, b: Vector3, d: Vector3, cor: Color) -> void:
	var k := v.size(); tri(a, b, d, TABUA, cor); for i in 3: w[k + i] = Vector2(TABUA, 2.0); u[k + i] = Vector2(0.25, 0.25)

# ---------------------------------------------------------------- Casa
const MAD := Color(0.42, 0.30, 0.20)
# Parede ao longo de x, de x0 a x1, com a face de fora em z = 0 e a grossura para dentro (-z). furos: [x0, x1, y0, y1, tipo].
# tipo: "p" porta, "j" janela, "o" janela ogival, "v" ogival com vitral, "a" passagem em arco, "r" janela de arco redondo, "g" portão do celeiro.
# rec: quanto a face de dentro encolhe em cada ponta (canto cortado em esquadro). miolo: desenha o lado de dentro e o topo. folha: 0 sem porta, 1 fechada, 2 aberta para dentro.
const VITRAL := ["b03a2e", "2e5fa8", "c89a2e", "2f7f4f", "6a3a8c"]
func parede(x0: float, x1: float, y0: float, y1: float, gr: float, furos: Array, cam: int, cor: Color, dentro: Color, topo: Color, fora := true, acesa := 1.0, rec := 0.0, miolo := true, folha := 0, mz := Color(0.50, 0.37, 0.25)) -> void:
	var x := x0; var tiras := []
	for f in furos: tiras.append([x, f[0], y0, y1]); tiras.append([f[0], f[1], y0, f[2]]); tiras.append([f[0], f[1], f[3], y1]); x = f[1]
	tiras.append([x, x1, y0, y1])
	for s in tiras:
		var a: float = s[0]; var b: float = s[1]; var c0: float = s[2]; var c1: float = s[3]; if b - a < 0.005 or c1 - c0 < 0.005: continue
		quad(Vector3(a, c0, 0), Vector3(b, c0, 0), Vector3(b, c1, 0), Vector3(a, c1, 0), cam, cor, 0.0, Vector2(a, -c1), Vector2(b - a, c1 - c0))
		if not miolo: continue
		var a2 := maxf(a, x0 + rec); var b2 := minf(b, x1 - rec)
		if b2 - a2 > 0.005: quad(Vector3(b2, c0, -gr), Vector3(a2, c0, -gr), Vector3(a2, c1, -gr), Vector3(b2, c1, -gr), cam, dentro, 0.0, Vector2(-b2, -c1), Vector2(b2 - a2, c1 - c0))
		if c1 >= y1 - 0.01 and topo.a > 0.0: quad(Vector3(a, c1, 0), Vector3(b, c1, 0), Vector3(maxf(b2, a2), c1, -gr), Vector3(minf(a2, b2), c1, -gr), MURO if cam == MURO else TABUA, topo)
	var pd := cor * 0.92; var batente := MURO if cam == MURO else TABUA; var cb := pd if cam == MURO else mz
	for f in furos:
		var a: float = f[0]; var b: float = f[1]; var p0: float = f[2]; var p1: float = f[3]; var tp: String = f[4]; var v4 := Vector2(gr, p1 - p0); var porta := tp in ["p", "a", "g"]; var lg := b - a
		quad(Vector3(a, p0, 0), Vector3(a, p0, -gr), Vector3(a, p1, -gr), Vector3(a, p1, 0), batente, cb, 0.0, Vector2.ZERO, v4); quad(Vector3(b, p0, -gr), Vector3(b, p0, 0), Vector3(b, p1, 0), Vector3(b, p1, -gr), batente, cb, 0.0, Vector2.ZERO, v4)
		quad(Vector3(a, p0, 0), Vector3(b, p0, 0), Vector3(b, p0, -gr), Vector3(a, p0, -gr), MURO if porta or cam == MURO else TABUA, Color(0.82, 0.80, 0.78) if porta else cb); quad(Vector3(a, p1, -gr), Vector3(b, p1, -gr), Vector3(b, p1, 0), Vector3(a, p1, 0), batente, cb)
		if tp in ["o", "v", "a", "r"]: _ogiva(a, b, p1, gr, cam, cor, dentro, cb, tp in ["o", "v"], 4 if fora else 2)
		if not porta:      # um vidro só, no meio da grossura: fecha o vão inteiro, sem fresta
			var zv := -gr * 0.5
			if tp == "v":
				var nl := maxi(2, int((p1 - p0) / 0.7)); var ph := (p1 - p0) / nl
				for i in nl: for j in 2: var vc := Color(VITRAL[(i * 2 + j * 3) % 5]).srgb_to_linear() * 1.6; vc.a = acesa; _vidro(a + lg * 0.5 * j, a + lg * 0.5 * (j + 1), p0 + ph * i, p0 + ph * (i + 1), zv, vc, miolo)
			else: _vidro(a, b, p0, p1, zv, Color(0.95, 0.72, 0.36, acesa), miolo)
		elif folha > 0 and tp != "a" and f.size() < 6: _folha(a, b, p0, p1, gr, folha, tp == "g")
		if not fora: continue
		var q := 0.10
		for lado in ([[-0.02, 0.06], [-gr - 0.05, -gr + 0.02]] if miolo else [[-0.02, 0.06]]):      # moldura dos dois lados
			var z0: float = lado[0]; var z1: float = lado[1]; var mc := Color(0.84, 0.76, 0.62) if cam == TABUA else MAD; var mm := TABUA; if tp in ["o", "v", "a", "r"]: continue
			caixa(Vector3(a - q, p0 if porta else p0 - q, z0), Vector3(a, p1 + q, z1), mm, mc, "fted"); caixa(Vector3(b, p0 if porta else p0 - q, z0), Vector3(b + q, p1 + q, z1), mm, mc, "fted"); caixa(Vector3(a - q, p1, z0), Vector3(b + q, p1 + q, z1), mm, mc, "ftcb")
			if not porta: caixa(Vector3(a - q - 0.05, p0 - q, z0 - (0.04 if z1 < 0.0 else 0.0)), Vector3(b + q + 0.05, p0 + 0.02, z1 + (0.08 if z1 > 0.0 else 0.0)), mm, mc * 1.08, "ftedcb")
func _vidro(a: float, b: float, p0: float, p1: float, z: float, c0: Color, dois: bool) -> void:
	quad(Vector3(a, p0, z), Vector3(b, p0, z), Vector3(b, p1, z), Vector3(a, p1, z), TABUA, c0, 2.0, Vector2.ZERO, Vector2.ONE)
	if dois: quad(Vector3(b, p0, z), Vector3(a, p0, z), Vector3(a, p1, z), Vector3(b, p1, z), TABUA, c0, 2.0, Vector2.ZERO, Vector2.ONE)
# Os dois cantos que transformam um vão reto em ogiva (ponta = true) ou em arco redondo.
func _ogiva(a: float, b: float, p1: float, gr: float, cam: int, cor: Color, dentro: Color, cb: Color, ponta: bool, n_ := 4) -> void:
	var m := (a + b) / 2.0; var r := (b - a) / 2.0; var alt := r * (1.55 if ponta else 1.0)
	for s in [-1.0, 1.0]:
		var ant := Vector2(s * r, 0.0)
		for k in range(1, n_ + 1):
			var g := float(k) / n_; var px := r - 2.0 * r * (1.0 - cos(g * PI / 3.0)) if ponta else r * cos(g * PI / 2.0); var py := alt * (sin(g * PI / 3.0) / 0.8660254 if ponta else sin(g * PI / 2.0)); var v1 := Vector2(s * px, py); var canto := Vector3(m + s * r, p1, 0.0)
			var p := Vector3(m + ant.x, p1 - alt + ant.y, 0.0); var q := Vector3(m + v1.x, p1 - alt + v1.y, 0.0); var fd := Vector3(0, 0, -gr)
			if s > 0.0: tri(p, canto, q, cam, cor); tri(canto + fd, p + fd, q + fd, cam, dentro); quad(p + fd, p, q, q + fd, MURO if cam == MURO else TABUA, cb)
			else: tri(canto, p, q, cam, cor); tri(p + fd, canto + fd, q + fd, cam, dentro); quad(p, p + fd, q + fd, q, MURO if cam == MURO else TABUA, cb)
			ant = v1
func _disco_luz(p: Vector3, r: float, cor: Color) -> void: for g in 16: var a := Vector3(cos(TAU * g / 16), sin(TAU * g / 16), 0) * r; var b := Vector3(cos(TAU * (g + 1) / 16), sin(TAU * (g + 1) / 16), 0) * r; vitral_tri(p, p + a, p + b, cor)
# Folha da porta: tábuas com duas cintas de ferro. Aberta, ela gira para dentro em volta do batente.
func _folha(a: float, b: float, p0: float, p1: float, gr: float, jeito: int, dupla: bool) -> void:
	var g := t; var n_ := 2 if dupla else 1; var lg := (b - a) / n_
	for k in n_:
		var esq := k == 0; var abre := 0.0 if jeito == 1 else 1.50 if esq else -1.50; t = g * Transform3D(Basis(Vector3.UP, abre), Vector3(a if esq else b, 0, -gr * 0.5 if jeito == 1 else -gr)); tabuas(0.0 if esq else -lg, lg if esq else 0.0, p0, p1, esq)
	t = g
func tabuas(l0: float, l1: float, p0: float, p1: float, esq: bool) -> void:
	var fe := Color(0.13, 0.13, 0.15); var mad := Color(0.58, 0.40, 0.26)
	if true:
		caixa(Vector3(l0 + 0.01, p0 + 0.01, -0.035), Vector3(l1 - 0.01, p1 - 0.01, 0.035), TABUA, mad, "ftedc")
		for yy in [p0 + 0.35, p1 - 0.45]: caixa(Vector3(l0 + 0.02, yy, -0.05), Vector3(l1 - 0.12 if esq else l1 - 0.02, yy + 0.09, 0.05), REBOCO, fe, "ftcb")
		var mx := l1 - 0.14 if esq else l0 + 0.14; caixa(Vector3(mx - 0.03, p0 + 1.02, -0.09), Vector3(mx + 0.03, p0 + 1.14, 0.09), REBOCO, Color(0.55, 0.42, 0.16), "ftedcb")
		for yy in [p0 + 0.35, p1 - 0.45]: caixa(Vector3(l0 if esq else l1 - 0.05, yy - 0.03, -0.055), Vector3(l0 + 0.05 if esq else l1, yy + 0.12, 0.055), REBOCO, fe * 1.4, "ftedcb")      # dobradiças
# Um leque de triângulos no plano, visto de cima (ou de baixo). pts em volta, no sentido horário visto de cima em (x, z).
func leque(pts: Array, y: float, cam: int, cor: Color, fl: float, cima: bool, desl := Vector2.ZERO) -> void:
	if pts.size() < 3: return
	var k := v.size(); var nn := (t.basis * (Vector3.UP if cima else Vector3.DOWN)).normalized()
	for p in pts: v.append(t * Vector3(p.x, y, p.y)); n.append(nn); c.append(cor); w.append(Vector2(cam, fl)); u.append(p + desl)
	for i in range(1, pts.size() - 1): ix.append_array([k, k + i, k + i + 1] if cima else [k, k + i + 1, k + i])
# Corta um polígono convexo por uma reta: fica o lado em que nn.dot(p) <= lim.
static func corta(pts: Array, nn: Vector2, lim: float) -> Array:
	var r := []; var m := pts.size()
	for i in m:
		var a: Vector2 = pts[i]; var b: Vector2 = pts[(i + 1) % m]; var da := nn.dot(a) - lim; var db := nn.dot(b) - lim
		if da <= 0.0: r.append(a)
		if da < 0.0 and db > 0.0 or da > 0.0 and db < 0.0: r.append(a.lerp(b, da / (da - db)))
	return r
# Um piso com a malha, com um vão (Rect2 sem tamanho = sem vão).
func piso(pts: Array, y: float, vao: Rect2, cam: int, cor: Color, fl := 1.0, cima := true, desl := Vector2.ZERO) -> void:
	if vao.size.x < 0.01: leque(pts, y, cam, cor, fl, cima, desl); return
	var a := vao.position; var b := vao.end; leque(corta(pts, Vector2(1, 0), a.x), y, cam, cor, fl, cima, desl); leque(corta(pts, Vector2(-1, 0), -b.x), y, cam, cor, fl, cima, desl)
	var meio := corta(corta(pts, Vector2(-1, 0), -a.x), Vector2(1, 0), b.x); leque(corta(meio, Vector2(0, 1), a.y), y, cam, cor, fl, cima, desl); leque(corta(meio, Vector2(0, -1), -b.y), y, cam, cor, fl, cima, desl)
# Uma viga de um ponto a outro, com largura e altura.
func viga(a: Vector3, b: Vector3, lg: float, al: float, cam: int, cor: Color, lados := "ftedcb") -> void:
	var d := b - a; var comp := d.length(); if comp < 0.01: return
	var ez := d / comp; var ex := (Vector3.UP if absf(ez.y) < 0.98 else Vector3.RIGHT).cross(ez).normalized(); var g := t; t = g * Transform3D(Basis(ex, ez.cross(ex), ez), a); caixa(Vector3(-lg / 2, -al / 2, 0), Vector3(lg / 2, al / 2, comp), cam, cor, lados); t = g
func casa(h: Dictionary, y: float, telhado: bool, leve := false) -> void:
	var q := h.duplicate(); if not q.has("corte"): q.corte = 0 if telhado else 1
	Predio.erguer(self, q, y, leve)
# Uma placa grossa: a água do telhado, com forro e testeira. pts em volta, vistos de cima no sentido contrário ao do relógio.
func placa(pts: Array, sobe: Vector3, cam: int, cor: Color, cam2: int, cor2: Color, bordas := true) -> void:
	var m := pts.size(); var a: Vector3 = pts[0]; var b: Vector3 = pts[1]; var d: Vector3 = pts[2]
	if m == 4: var e: Vector3 = pts[3]; quad(a + sobe, b + sobe, d + sobe, e + sobe, cam, cor); quad(b, a, e, d, cam2, cor2)
	else: _tri_agua(a + sobe, b + sobe, d + sobe, cam, cor); tri(b, a, d, cam2, cor2)
	if bordas: for i in m: var p: Vector3 = pts[i]; var q: Vector3 = pts[(i + 1) % m]; quad(p, q, q + sobe, p + sobe, cam2, cor2)
# Triângulo de telhas com as fiadas na horizontal: a e b são a beirada, d é a ponta.
func _tri_agua(a: Vector3, b: Vector3, d: Vector3, cam: int, cor: Color) -> void:
	var nn := (b - a).cross(d - a).normalized(); var ex := (b - a).normalized(); var ey := nn.cross(ex); var k := v.size(); var n2 := (t.basis * nn).normalized()
	for p in [a, b, d]: v.append(t * p); n.append(n2); c.append(cor); w.append(Vector2(cam, 0)); u.append(Vector2(ex.dot(p - a), -ey.dot(p - a)))
	ix.append_array([k, k + 2, k + 1])
func ameias(x0: float, x1: float, gr: float, cam: int, cor: Color) -> void:      # fileira de dentes ao longo de x, rente a z = 0 para dentro
	caixa(Vector3(x0, 0, -gr), Vector3(x1, 0.55, 0), cam, cor, "ftedc"); var n_ := maxi(1, int((x1 - x0) / 1.5)); var p := (x1 - x0) / n_
	for k in n_: caixa(Vector3(x0 + (k + 0.2) * p, 0.55, -gr), Vector3(x0 + (k + 0.8) * p, 1.25, 0), cam, cor)
func torre(p: Vector3, r: float, h: float, cor: Color, tc: Color, ponta := false) -> void:
	var lad := 14; cilindro(p, r * 1.1, r, h * 0.16, MURO, cor, lad, false); cilindro(p + Vector3(0, h * 0.16, 0), r, r * 0.97, h * 0.84 - 0.7, MURO, cor, lad, false); cilindro(p + Vector3(0, h - 0.7, 0), r, r * 1.16, 0.5, MURO, cor, lad, false); cilindro(p + Vector3(0, h - 0.2, 0), r * 1.16, r * 1.16, 0.3, MURO, cor, lad, true, LAJE)
	if ponta: cilindro(p + Vector3(0, h + 0.1, 0), r * 1.35, 0.02, r * 2.5, TELHA, tc, lad, false); return
	var g := t
	for k in lad / 2: t = g * Transform3D(Basis(Vector3.UP, TAU * k / (lad / 2)), p + Vector3(0, h + 0.1, 0)); caixa(Vector3(-r * 0.24, 0, r * 0.86), Vector3(r * 0.24, 0.95, r * 1.14), MURO, cor)
	t = g
func muro(m: Dictionary, y: float) -> void:
	var cor := Color(0.95, 0.94, 0.92); t = Transform3D(Basis.IDENTITY, Vector3(0, y, 0))
	if m.has("torre"): torre(Vector3(m.torre.x, -1.5, m.torre.y), m.raio, m.h + 1.5, cor, Color(1.1, 0.7, 0.55)); return
	if m.has("arco"):
		t = Transform3D(Basis(Vector3.UP, -m.ang + PI / 2), Vector3(m.arco.x, y, m.arco.y)); var l: float = m.larg / 2 + 1.0; caixa(Vector3(-l, 4.0, -1.1), Vector3(l, m.h, 1.1), MURO, cor, "ftedcb")
		for k in 7: var a := PI * (k + 0.5) / 7; var q := Transform3D(Basis(Vector3.BACK, a - PI / 2), Vector3(cos(a) * (m.larg / 2), 2.2 + sin(a) * 1.9, 0)); var g := t; t = g * q; caixa(Vector3(-0.55, -0.35, -1.15), Vector3(0.55, 0.45, 1.15), MURO, cor * 0.92, "ftedcb"); t = g
		for z in [1.1, -1.1]: var g2 := t; t = t * Transform3D(Basis(Vector3.UP, 0.0 if z > 0 else PI), Vector3(0, m.h, 0)).translated_local(Vector3(0, 0, 1.1)); ameias(-l, l, 0.45, MURO, cor); t = g2
		return
	var d: Vector2 = m.b - m.a; var comp := d.length(); if comp < 0.5: return
	t = Transform3D(Basis(Vector3.UP, -d.angle()), Vector3(m.a.x, y, m.a.y)); var e: float = m.e / 2; caixa(Vector3(0, -2.5, -e), Vector3(comp, m.h, e), MURO, cor, "fted"); quad(Vector3(0, m.h, e), Vector3(comp, m.h, e), Vector3(comp, m.h, -e), Vector3(0, m.h, -e), LAJE, cor, 1.0); caixa(Vector3(0, -2.5, -e - 0.25), Vector3(comp, 0.7, e + 0.25), MURO, cor * 0.9, "ftc")
	var g3 := t
	for s in [0.0, PI]: t = g3 * Transform3D(Basis(Vector3.UP, s), Vector3(comp / 2, m.h, 0)).translated_local(Vector3(0, 0, e)); ameias(-comp / 2, comp / 2, 0.42, MURO, cor)
func banca(p: Transform3D, cor: Color) -> void:
	t = p; for q in [[-1, -1, 2.0], [1, -1, 2.0], [-1, 1, 2.6], [1, 1, 2.6]]: caixa(Vector3(q[0] * 1.3 - 0.05, 0, q[1] * -0.9 - 0.05), Vector3(q[0] * 1.3 + 0.05, q[2], q[1] * -0.9 + 0.05), TABUA, MAD, "fted")
	caixa(Vector3(-1.25, 0.75, 0.15), Vector3(1.25, 0.85, 0.95), TABUA, Color(0.8, 0.62, 0.42), "ftedcb"); caixa(Vector3(-1.2, 0, 0.25), Vector3(1.2, 0.75, 0.3), TABUA, Color(0.6, 0.45, 0.3), "ft")
	for k in 6: var x := -1.5 + k * 0.5; var cc := cor if k % 2 == 0 else Color(0.9, 0.87, 0.8); var a := Vector3(x, 2.0, 1.15); var b := Vector3(x + 0.5, 2.0, 1.15); var e := Vector3(x + 0.5, 2.65, -1.1); var f := Vector3(x, 2.65, -1.1); quad(a, b, e, f, REBOCO, cc, 3.0); quad(f, e, b, a, REBOCO, cc * 0.6, 3.0); quad(a + Vector3(0, -0.22, 0.02), b + Vector3(0, -0.22, 0.02), b + Vector3(0, 0, 0.02), a + Vector3(0, 0, 0.02), REBOCO, cc, 3.0)
func poste(p: Vector3) -> void:
	t = Transform3D(Basis.IDENTITY, p); cilindro(Vector3(0, -0.3, 0), 0.16, 0.10, 0.7, MURO, Color(0.7, 0.7, 0.7), 8); cilindro(Vector3(0, 0.3, 0), 0.06, 0.045, 2.5, TABUA, Color(0.20, 0.18, 0.18), 6); caixa(Vector3(-0.05, 2.66, -0.05), Vector3(0.5, 2.74, 0.05), TABUA, Color(0.20, 0.18, 0.18), "ftedcb")
	for k in 4: var a := PI / 2 * k; var g := t; t = t * Transform3D(Basis(Vector3.UP, a), Vector3(0.42, 2.2, 0)); quad(Vector3(-0.13, 0, 0.13), Vector3(0.13, 0, 0.13), Vector3(0.13, 0.36, 0.13), Vector3(-0.13, 0.36, 0.13), TABUA, Color(1.0, 0.78, 0.42, 1.0), 2.0, Vector2.ZERO, Vector2.ONE); t = g
	cilindro(Vector3(0.42, 2.56, 0), 0.24, 0.02, 0.18, TABUA, Color(0.20, 0.18, 0.18), 6, false)
func cais(a: Vector2, b: Vector2, larg: float, y: float) -> void:
	var d := b - a; t = Transform3D(Basis(Vector3.UP, -d.angle()), Vector3(a.x, y, a.y)); var l := d.length(); var e := larg / 2; quad(Vector3(0, 0, e), Vector3(l, 0, e), Vector3(l, 0, -e), Vector3(0, 0, -e), TABUA, Color(0.82, 0.76, 0.70), 1.0, Vector2.ZERO, Vector2(l, larg)); caixa(Vector3(0, -0.25, -e), Vector3(l, -0.01, e), TABUA, MAD, "ftedb")
	for k in int(l / 3.0) + 1: for s in [-1, 1]: var p := Vector3(k * 3.0 + 0.2, -3.0, s * e); cilindro(p, 0.14, 0.12, 3.5, TABUA, MAD, 6)

# ---------------------------------------------------------------- Masmorra: de um quadrado a outro. o: onde fica o (0, 0) em metros.
func masmorra(cv: Plantas.Cova, x0: int, y0: int, x1: int, y1: int, o: Vector3, leve := false) -> void:
	var q := 1.5; var h := ALTO; t = Transform3D(Basis.IDENTITY, o); var m := {}
	for y in range(y0 - 1, y1 + 1): for x in range(x0 - 1, x1 + 1): m[Vector2i(x, y)] = cv.em(x, y)
	var tira := func(a: int, b: int, y: int) -> void:      # o topo da rocha, em tiras compridas
		if b > a: quad(Vector3(a * q, h, (y + 1) * q), Vector3(b * q, h, (y + 1) * q), Vector3(b * q, h, y * q), Vector3(a * q, h, y * q), ROCHA, Color(0.16, 0.155, 0.17), 0.0, Vector2(a * q, y * q), Vector2((b - a) * q, q))
	for y in range(y0, y1):
		var ini := x0
		for x in range(x0, x1):
			var e: int = m[Vector2i(x, y)]; if e == 0: continue
			tira.call(ini, x, y); ini = x + 1; var k := Vector2i(floori(float(x) / cv.C), floori(float(y) / cv.C)); var sl := cv.sala(k); var cav: bool = e == 1 and sl.f == "caverna"; var tom := 0.86 + 0.14 * fposmod(sin(x * 12.9 + y * 78.2) * 43758.5, 1.0); var cf := (TERRA if cav else LAJE) if e == 1 else PEDRAS
			quad(Vector3(x * q, 0, (y + 1) * q), Vector3((x + 1) * q, 0, (y + 1) * q), Vector3((x + 1) * q, 0, y * q), Vector3(x * q, 0, y * q), cf, Color(tom, tom, tom), 1.0, Vector2(x * q, y * q), Vector2(q, q)); var cp := ROCHA if cav else MURO
			for s in [[0, -1, Vector3(x, 0, y), Vector3(x + 1, 0, y)], [0, 1, Vector3(x + 1, 0, y + 1), Vector3(x, 0, y + 1)], [-1, 0, Vector3(x, 0, y + 1), Vector3(x, 0, y)], [1, 0, Vector3(x + 1, 0, y), Vector3(x + 1, 0, y + 1)]]:
				if m[Vector2i(x + s[0], y + s[1])] != 0: continue
				var a: Vector3 = s[2] * q; var b: Vector3 = s[3] * q; var fora := Vector3(s[0], 0, s[1]); var pu := (a.x if s[0] == 0 else a.z)
				if leve or not cav: quad(a, b, b + Vector3(0, h, 0), a + Vector3(0, h, 0), cp, Color(0.95, 0.93, 0.90), 0.0, Vector2(pu, 0), Vector2(q, h)); caixa_rodape(a, b, fora)
				else:
					for j in 2: for i in 3:      # parede de gruta: torta, mas sem frestas
						var pt := []; for z in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]: var w0 := a.lerp(b, z[0] / 3.0) + Vector3(0, z[1] * h / 2.0, 0); var f := 0.24 * sin(w0.x * 2.3 + w0.z * 1.7 + w0.y) * sin(w0.y * 1.9 + w0.x * 0.9 - w0.z * 1.3); pt.append(w0 + fora * (absf(f) if z[1] < 2 and z[0] in [1, 2] else 0.0))
						quad(pt[0], pt[1], pt[2], pt[3], cp, Color(0.9, 0.88, 0.9), 0.0, Vector2(pu + i * 0.5, -j * 1.5), Vector2(0.5, 1.5))
		tira.call(ini, x1, y)
func caixa_rodape(a: Vector3, b: Vector3, fora: Vector3) -> void: var d := -fora * 0.10; var h := Vector3(0, 0.28, 0); quad(a + d, b + d, b + d + h, a + d + h, MURO, Color(0.7, 0.69, 0.68)); quad(a + d + h, b + d + h, b + h, a + h, MURO, Color(0.8, 0.79, 0.78))
