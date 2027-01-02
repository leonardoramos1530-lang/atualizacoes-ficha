class_name Plantas
# Desenha no papel o que vai ser construído: cidades, castelos, quarteirões e masmorras. Só faz listas; quem levanta as paredes é Obra.
# Casa: {x, z, g (graus), w (frente), l (fundo), an (andares), cor, teto, uso}. Sempre a mesma semente dá sempre o mesmo lugar.

const Q := 1.5
const PAREDES := ["e8dcc0", "dccbaa", "f0e8d8", "d2b892", "c8bda8", "e2d0b4", "b8a890"]
const TELHAS := ["a8553a", "8c4630", "b8683f", "6e4a3c", "7a5a44", "5c5f6c", "9a5038"]
const TELHAS_FRIO := ["6c7886", "5a6674", "76808c", "4e5866", "808a94"]
const NOMES_A := ["Ponte", "Porto", "Vila", "Monte", "Forte", "Campo", "Vale", "Passo", "Torre", "Fonte", "Pedra", "Bosque"]
const NOMES_B := ["da Névoa", "do Corvo", "do Trigo", "da Prata", "do Carvalho", "da Lanterna", "dos Lobos", "do Ferreiro", "da Aurora", "do Javali", "da Coroa", "do Moinho", "das Cinzas", "do Falcão", "da Lua", "do Rio Frio"]
static func nome(r: RandomNumberGenerator) -> String: return "%s %s" % [NOMES_A[r.randi() % NOMES_A.size()], NOMES_B[r.randi() % NOMES_B.size()]]

static func _rng(s) -> RandomNumberGenerator: var r := RandomNumberGenerator.new(); r.seed = hash(s); return r
# ---- Encaixe sem sobrepor: cada casa é um retângulo girado.
static func _eixos(c: Dictionary) -> Array: var a := deg_to_rad(c.g); return [Vector2(cos(a), -sin(a)), Vector2(sin(a), cos(a))]
static func bate(a: Dictionary, b: Dictionary, folga := 0.0) -> bool:
	var d := Vector2(b.x - a.x, b.z - a.z); var ra: float = Vector2(a.w, a.l).length() * 0.5; var rb: float = Vector2(b.w, b.l).length() * 0.5
	if d.length() > ra + rb + folga: return false
	var ea := _eixos(a); var eb := _eixos(b)
	for e in ea + eb:
		var pa: float = absf(ea[0].dot(e)) * a.w * 0.5 + absf(ea[1].dot(e)) * a.l * 0.5; var pb: float = absf(eb[0].dot(e)) * b.w * 0.5 + absf(eb[1].dot(e)) * b.l * 0.5
		if absf(d.dot(e)) > pa + pb + folga: return false
	return true
class Grade:      # procura rápida de vizinhos
	var g := {}; const L := 16.0
	func perto(x: float, z: float) -> Array:
		var s := []; var c := Vector2i(floori(x / L), floori(z / L))
		for a in range(-1, 2): for b in range(-1, 2): s.append_array(g.get(c + Vector2i(a, b), []))
		return s
	func poe(c: Dictionary) -> void: g.get_or_add(Vector2i(floori(c.x / L), floori(c.z / L)), []).append(c)
static func _snap(v: float) -> float: return roundf(v / Q) * Q
# No quadriculado: o canto da casa cai numa linha da malha.
static func _encaixa(c: Dictionary) -> void:
	c.g = roundf(c.g / 90.0) * 90.0; c.w = maxf(4.5, _snap(c.w)); c.l = maxf(4.5, _snap(c.l)); var gira := int(absf(roundf(c.g / 90.0))) % 2 == 1; var wx: float = c.l if gira else c.w; var wz: float = c.w if gira else c.l
	c.x = _snap(c.x - wx / 2.0) + wx / 2.0; c.z = _snap(c.z - wz / 2.0) + wz / 2.0
static func dist_ruas(ruas: Array, v: Vector2) -> float:
	var m := 1e9
	for r in ruas:
		var pt: PackedVector2Array = r.p
		for k in pt.size() - 1: m = minf(m, Geometry2D.get_closest_point_to_segment(v, pt[k], pt[k + 1]).distance_to(v) - r.l)
		if m < 0.0: return m
	return m

# ---------------------------------------------------------------- Cidade
static func cidade(raio: float, semente, op := {}) -> Dictionary:
	var r := _rng([semente, "cidade"]); var frio: bool = op.get("frio", false); var alinha: bool = op.get("alinha", true); var muro: bool = op.get("muro", raio > 75.0); var ruas := []; var casas := []; var g := Grade.new(); var coisas := []; var ini := r.randf() * TAU
	var praca := clampf(raio * 0.16, 9.0, 24.0); var np := 3 + int(raio > 90) + r.randi() % 2; var portas := []
	for k in np:      # as ruas grandes saem da praça até os portões, fazendo curva
		var a := ini + TAU * k / np + r.randf_range(-0.22, 0.22); var pt := PackedVector2Array([Vector2.ZERO]); var b := a + r.randf_range(-0.5, 0.5); var n := 7
		for i in range(1, n + 1): var u := float(i) / n; pt.append(Vector2.from_angle(lerp_angle(b, a, smoothstep(0.0, 0.9, u))) * raio * (1.12 if i == n else u) + (Vector2(r.randf_range(-3, 3), r.randf_range(-3, 3)) if i < n - 1 else Vector2.ZERO))
		ruas.append({"p": pt, "l": 3.4 if raio > 60 else 2.6}); portas.append(a)
	var aneis := maxi(1, int((raio - praca) / 27.0))
	for k in aneis:      # ruas que dão a volta, tortas
		var ra := praca + 9.0 + (raio - praca - 12.0) * (k + 0.35) / aneis; var pt := PackedVector2Array(); var n := maxi(10, int(ra / 4.0)); var f := r.randf() * TAU
		for i in n + 1: var a := TAU * i / n; pt.append(Vector2.from_angle(a) * ra * (1.0 + 0.09 * sin(a * 3.0 + f) + 0.05 * sin(a * 5.0 - f * 2.0)))
		ruas.append({"p": pt, "l": 2.2})
	for k in int(raio / 11.0):      # vielas
		var a := r.randf() * TAU; var r0 := r.randf_range(praca, raio * 0.75); var v0 := Vector2.from_angle(a) * r0; var v1 := Vector2.from_angle(a + r.randf_range(-0.35, 0.35)) * minf(raio * 0.94, r0 + r.randf_range(18, 40)); ruas.append({"p": PackedVector2Array([v0, (v0 + v1) / 2 + Vector2(r.randf_range(-4, 4), r.randf_range(-4, 4)), v1]), "l": 1.5})
	# prédios que toda cidade tem, em volta da praça
	var usos := ["templo", "taverna", "salao", "ferraria", "loja", "estalagem"]; var lim := raio - (4.5 if muro else 1.0); var tt: Array = TELHAS_FRIO if frio else TELHAS
	var tenta := func(x: float, z: float, ang: float, w: float, l: float, an: int, uso: String) -> bool:
		var c := {"x": x, "z": z, "g": ang, "w": w, "l": l, "an": an, "cor": PAREDES[r.randi() % PAREDES.size()], "teto": tt[r.randi() % tt.size()], "uso": uso}
		if alinha: _encaixa(c)
		if Vector2(c.x, c.z).length() + maxf(c.w, c.l) * 0.5 > lim: return false
		for v in g.perto(c.x, c.z): if bate(c, v, 0.9 if alinha else 0.6): return false
		var ex := _eixos(c)
		for s in [Vector2(0, 0), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1), Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0)]:
			var q: Vector2 = Vector2(c.x, c.z) + ex[0] * s.x * c.w * 0.5 + ex[1] * s.y * c.l * 0.5
			if q.length() < praca - 1.0 or dist_ruas(ruas, q) < 0.25: return false
		casas.append(c); g.poe(c); return true
	for k in usos.size():
		if raio < 45.0 and k > 2: break
		for t in 30:
			var a := ini + TAU * (k + r.randf()) / usos.size(); var w := r.randf_range(10, 14) * (1.25 if usos[k] == "templo" else 1.0); var l := r.randf_range(12, 17) * (1.3 if usos[k] == "templo" else 1.0); var ra := praca + l * 0.5 + r.randf_range(0.5, 7.0); if tenta.call(cos(a) * ra, sin(a) * ra, rad_to_deg(-a) - 90.0, w, l, 2, usos[k]): break
	for rua in ruas:
		var pt: PackedVector2Array = rua.p
		for k in pt.size() - 1:
			var a: Vector2 = pt[k]; var b: Vector2 = pt[k + 1]; var t := (b - a).normalized(); var n := t.orthogonal(); var comp := a.distance_to(b); var s := 0.0
			while s < comp:
				for lado in [-1.0, 1.0]:
					var an_ := 1 + int(r.randf() < 0.55)
					for v in [[r.randf_range(7.0, 10.5), r.randf_range(7.5, 11.5), 0.9], [r.randf_range(6.0, 8.0), r.randf_range(6.5, 9.0), 1.6], [6.0, 6.5, 2.6], [5.0, 6.0, 0.8]]:
						var c = a + t * (s + v[0] * 0.3) + n * lado * (rua.l + v[1] * 0.5 + v[2])
						if tenta.call(c.x, c.y, rad_to_deg(-(n * lado).angle()) - 90.0, v[0], v[1], an_, "casa"): break
				s += r.randf_range(2.0, 4.0)
	# o miolo que sobrou: hortas, árvores, caixas
	for k in int(raio * 0.55):
		var v := Vector2.from_angle(r.randf() * TAU) * sqrt(r.randf()) * lim; if v.length() < praca: continue
		var livre := dist_ruas(ruas, v) > 0.6; if livre: for c in g.perto(v.x, v.y): if bate({"x": v.x, "z": v.y, "g": 0.0, "w": 2.4, "l": 2.4}, c, 0.2): livre = false; break
		if livre: coisas.append([["arvore1", "moita", "moita", "pronto:barril", "pronto:caixa", "pronto:caixa", "pronto:cerca"][r.randi() % 7] if not frio else ["pinheiro_neve", "pronto:barril", "pronto:caixa", "pronto:caixa", "pronto:cerca"][r.randi() % 5], v.x, v.y, r.randf() * 360.0, r.randf_range(0.7, 1.0)])
	coisas.append(["pronto:poco" if r.randf() < 0.6 else "pronto:estatua", 0.75, 0.75, 0.0, 1.3])
	for k in mini(7, int(praca / 2.4)): var a := ini + TAU * k / 7.0 + 0.3; coisas.append(["banca", cos(a) * praca * 0.62, sin(a) * praca * 0.62, rad_to_deg(-a) + 90.0, 1.0])
	for rua in ruas:
		if rua.l < 2.0: continue
		var pt: PackedVector2Array = rua.p; var ult := Vector2(999, 0)
		for k in range(1, pt.size() - 1): if pt[k].distance_to(ult) > 15.0 and pt[k].length() < lim: ult = pt[k]; var n := (pt[k + 1] - pt[k - 1]).normalized().orthogonal(); coisas.append(["poste", pt[k].x + n.x * (rua.l - 0.3), pt[k].y + n.y * (rua.l - 0.3), 0.0, 1.0])
	var m := []
	if muro: m = _muralha(raio, portas, r)
	return {"r": raio * (1.06 if muro else 1.0), "casas": casas, "muros": m, "ruas": ruas, "coisas": coisas, "piso": 7 if raio > 55.0 else 6, "portas": portas}
static func _muralha(raio: float, portas: Array, r: RandomNumberGenerator) -> Array:
	var n := maxi(9, int(raio / 9.0)); var pts := []; var f := r.randf() * TAU
	for i in n: var a := TAU * i / n; pts.append(a)
	for p in portas:      # a muralha abre exatamente onde a rua sai
		var a := fposmod(p, TAU); pts = pts.filter(func(x): return absf(angle_difference(x, a)) > 0.13); pts.append(a)
	pts.sort(); var s := []; var lim := pts.size()
	for i in lim:
		var a: float = pts[i]; var b: float = pts[(i + 1) % lim]; var pa := Vector2.from_angle(a) * raio; var pb := Vector2.from_angle(b) * raio; var t := (pb - pa).normalized(); var ea := portas.any(func(x): return absf(angle_difference(x, a)) < 0.001); var eb := portas.any(func(x): return absf(angle_difference(x, b)) < 0.001)
		s.append({"a": pa + t * (5.6 if ea else 0.0), "b": pb - t * (5.6 if eb else 0.0), "h": 6.0, "e": 1.9})
		if ea: var o := t.orthogonal(); var rd := Vector2.from_angle(a); var tg := rd.orthogonal(); s.append({"torre": pa + tg * 5.4, "raio": 2.6, "h": 9.0}); s.append({"torre": pa - tg * 5.4, "raio": 2.6, "h": 9.0}); s.append({"arco": pa, "ang": a, "larg": 6.0, "h": 6.6})
		elif i % 2 == 0: s.append({"torre": pa, "raio": 2.7, "h": 8.0})
	return s

# ---------------------------------------------------------------- Burgo copiado de um mapa: as casas vêm medidas, só falta cor.
static func medida(d: Dictionary, semente) -> Dictionary:
	var r := _rng([semente, "burgo"]); var casas := []
	for c in d.casas: casas.append({"x": c[0], "z": c[1], "g": c[2], "w": c[3], "l": c[4], "an": 1 + int(c[3] * c[4] > 80.0 or r.randf() < 0.3), "cor": PAREDES[r.randi() % PAREDES.size()], "teto": TELHAS_FRIO[r.randi() % TELHAS_FRIO.size()], "uso": c[5] if c.size() > 5 else "casa"})
	var ms := []
	for m in d.get("muros", []):
		if m.has("torre"): ms.append({"torre": Vector2(m.torre[0], m.torre[1]), "raio": m.raio, "h": m.h})
		elif m.has("arco"): ms.append({"arco": Vector2(m.arco[0], m.arco[1]), "ang": m.ang, "larg": m.larg, "h": m.h})
		else: ms.append({"a": Vector2(m.a[0], m.a[1]), "b": Vector2(m.b[0], m.b[1]), "h": m.h, "e": m.e})
	var ruas := []
	for q in d.get("ruas", []): var pt := PackedVector2Array(); for k in range(0, q.p.size(), 2): pt.append(Vector2(q.p[k], q.p[k + 1]))
	return {"r": d.r, "casas": casas, "muros": ms, "ruas": ruas, "coisas": d.get("coisas", []), "piso": 6, "portas": [], "cais": d.get("cais", [])}

# ---------------------------------------------------------------- Quarteirão da cidade sem fim
static func quarteirao(k: Vector2i, lado: float, semente) -> Dictionary:
	var r := _rng([semente, k.x, k.y, "quadra"]); var casas := []; var coisas := []; var tipo := r.randf(); var m := lado / 2.0 - 3.75
	if tipo < 0.10:      # praça
		coisas.append(["pronto:estatua" if r.randf() < 0.5 else "pronto:poco", 0.75, 0.75, 0.0, 1.5])
		for i in 8: var a := TAU * i / 8 + 0.2; coisas.append(["banca" if r.randf() < 0.5 else "arvore1", cos(a) * 11.0, sin(a) * 11.0, rad_to_deg(-a) + 90.0, 0.8 if i % 2 else 1.0])
		return {"r": lado, "casas": casas, "muros": [], "ruas": [], "coisas": coisas, "piso": 7, "portas": []}
	if tipo < 0.16:
		var c := {"x": 0.0, "z": 0.0, "g": 90.0 * (r.randi() % 4), "w": 18.0, "l": 27.0, "an": 2, "cor": "d8d0c0", "teto": "5c5f6c", "uso": "templo"}; _encaixa(c); casas.append(c)
	else:
		for s in 4:      # uma fileira de frente para cada rua
			var p := -m + (0.0 if s % 2 == 0 else 10.5)
			while p < m - 4.5:
				var w := _snap(r.randf_range(6.0, 10.6)); var l := _snap(r.randf_range(7.5, 10.6)); if p + w > m - (0.0 if s % 2 == 0 else 10.5): w = _snap(m - (0.0 if s % 2 == 0 else 10.5) - p - 0.5)
				if w < 4.5: break
				if r.randf() > 0.07:
					var v := Vector2(p + w / 2, m - l / 2).rotated(PI / 2 * s); var c := {"x": v.x, "z": v.y, "g": -90.0 * s, "w": w, "l": l, "an": 1 + int(r.randf() < 0.65), "cor": PAREDES[r.randi() % PAREDES.size()], "teto": TELHAS[r.randi() % TELHAS.size()], "uso": "casa"}; _encaixa(c)
					if not casas.any(func(o): return bate(c, o, 0.0)): casas.append(c)
				p += w + (0.0 if r.randf() < 0.6 else 1.5)
		for i in 5: var v := Vector2(r.randf_range(-m + 12, m - 12), r.randf_range(-m + 12, m - 12)); if not casas.any(func(o): return bate({"x": v.x, "z": v.y, "g": 0.0, "w": 3.0, "l": 3.0}, o, 0.0)): coisas.append([["arvore1", "moita", "pronto:caixa", "pronto:barril", "pronto:poco"][r.randi() % 5], v.x, v.y, r.randf() * 360, 0.9])
	coisas.append(["poste", m + 1.2, m + 1.2, 0.0, 1.0]); return {"r": lado, "casas": casas, "muros": [], "ruas": [], "coisas": coisas, "piso": 7, "portas": []}

# ---------------------------------------------------------------- Castelo
static func castelo(t: float, semente, op := {}) -> Dictionary:
	var r := _rng([semente, "castelo"]); var frio: bool = op.get("frio", false); var w := _snap(33.0 * t + 6.0); var l := _snap(39.0 * t + 6.0); var m := []; var casas := []; var coisas := []; var h := 7.5; var e := 2.4
	var cs := [Vector2(-w, -l), Vector2(w, -l), Vector2(w, l), Vector2(-w, l)]; var larg := 6.0
	for k in 4:
		var a: Vector2 = cs[k]; var b: Vector2 = cs[(k + 1) % 4]
		if k == 2: m.append({"a": a, "b": Vector2(larg / 2 + 2.4, l), "h": h, "e": e}); m.append({"b": b, "a": Vector2(-larg / 2 - 2.4, l), "h": h, "e": e})
		else: m.append({"a": a, "b": b, "h": h, "e": e})
		m.append({"torre": a, "raio": 4.2, "h": 12.0}); if t > 1.3: m.append({"torre": (a + b) / 2 if k != 2 else Vector2(w * 0.55, l), "raio": 3.3, "h": 10.5})
	m.append({"torre": Vector2(larg / 2 + 2.6, l + 0.6), "raio": 3.2, "h": 11.0}); m.append({"torre": Vector2(-larg / 2 - 2.6, l + 0.6), "raio": 3.2, "h": 11.0}); m.append({"arco": Vector2(0, l), "ang": PI / 2, "larg": larg, "h": 8.0})
	var tt: Array = TELHAS_FRIO if frio else ["5c5f6c", "50586a", "6a4a40"]
	var kw := _snap(w * 1.05); var kl := _snap(l * 0.78); casas.append({"x": 0.0, "z": _snap(-l + kl / 2 + 7.5), "g": 0.0, "w": kw, "l": kl, "an": 2, "cor": "c8c2b6", "teto": tt[0], "uso": "castelo", "salas": true})
	for s in [[-1, 0.28, "estabulo"], [1, 0.28, "capela"], [-1, 0.68, "ferraria"], [1, 0.68, "quartel"]]:
		var bw := _snap(minf(12.0, w * 0.36)); var bl := _snap(minf(15.0, l * 0.34)); var c := {"x": s[0] * (w - bl / 2 - 3.0), "z": l * s[1], "g": -90.0 * s[0], "w": bw, "l": bl, "an": 1, "cor": "d2c6b0", "teto": tt[1], "uso": s[2]}; _encaixa(c); if not casas.any(func(o): return bate(c, o, 1.0)): casas.append(c)
	coisas.append(["pronto:poco", _snap(w * 0.3) + 0.75, _snap(l * 0.45) + 0.75, 0.0, 1.3])
	for k in 6: coisas.append([["pronto:barril", "pronto:caixa", "poste"][k % 3], (w - 6.0) * (1 if k % 2 else -1) * r.randf_range(0.25, 0.5), l * r.randf_range(0.2, 0.8), r.randf() * 360, 1.0])
	return {"r": Vector2(w, l).length() + 6.0, "casas": casas, "muros": m, "ruas": [{"p": PackedVector2Array([Vector2(0, l * 0.15), Vector2(0, l + 26.0)]), "l": 3.0}], "coisas": coisas, "piso": 6, "portas": [PI / 2], "quadra": Vector2(w, l)}

# ---------------------------------------------------------------- Masmorra sem fim: uma sala por célula, ligada às vizinhas
# Devolve o que há num quadrado: 0 rocha, 1 sala, 2 corredor, 3 porta.
class Cova:
	var s; var tam := 1.0; var corr := 2; var voltas := 0.35; var lim := 0; var C := 16; var _c := {}; var _m := Mutex.new()
	func _init(semente, t := 1.0, c := 2, v := 0.35, l := 0) -> void: s = semente; tam = t; corr = c; voltas = v; lim = l; C = clampi(roundi(16 * t), 10, 90)
	func dentro(k: Vector2i) -> bool: return lim <= 0 or maxi(absi(k.x), absi(k.y)) * 2 < lim
	func sala(k: Vector2i) -> Dictionary:
		_m.lock(); var d = _c.get(k); _m.unlock()
		if d != null: return d
		var r := Plantas._rng([s, k.x, k.y, "sala"]); var mx := C - 3; var w := clampi(roundi(r.randf_range(0.46, 1.0) * mx), 4, mx); var h := clampi(roundi(r.randf_range(0.46, 1.0) * mx), 4, mx); var f := r.randf(); d = {"ok": dentro(k) and (r.randf() > 0.12 or k == Vector2i.ZERO), "x": k.x * C + 1 + r.randi() % maxi(1, mx - w + 1), "y": k.y * C + 1 + r.randi() % maxi(1, mx - h + 1), "w": w, "h": h, "f": "redonda" if f < 0.16 and mini(w, h) > 5 else "caverna" if f < 0.36 else "cruz" if f < 0.5 and mini(w, h) > 6 else "reta", "uso": ["vazia", "tumba", "deposito", "altar", "prisao", "biblioteca", "tesouro", "fogueira"][r.randi() % 8], "sem": r.randi() % 9999}
		var x0 := r.randf() < 0.5; d.dir = x0 or r.randf() < voltas; d.baixo = not x0 or r.randf() < voltas; if not dentro(k + Vector2i(1, 0)): d.dir = false; d.baixo = true      # ninguém fica sem saída
		if not dentro(k + Vector2i(0, 1)): d.baixo = false; d.dir = true
		d.cx = d.x + w / 2; d.cy = d.y + h / 2; _m.lock(); _c[k] = d; _m.unlock(); return d
	func _na_sala(d: Dictionary, x: int, y: int) -> bool:
		if not d.ok or x < d.x or y < d.y or x >= d.x + d.w or y >= d.y + d.h: return false
		var u: float = (x + 0.5 - d.x) / d.w * 2.0 - 1.0; var v: float = (y + 0.5 - d.y) / d.h * 2.0 - 1.0
		match d.f:
			"redonda": return u * u + v * v < 1.03
			"cruz": return absf(u) < 0.5 or absf(v) < 0.5
			"caverna": var a := atan2(v, u); return sqrt(u * u + v * v) < 0.86 + 0.16 * sin(a * 3.0 + d.sem) + 0.10 * sin(a * 7.0 + d.sem * 2.0)
		return true
	func em(x: int, y: int) -> int:
		var k := Vector2i(floori(float(x) / C), floori(float(y) / C))
		if _na_sala(sala(k), x, y): return 1
		for o in [Vector2i.ZERO, Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(1, -1)]:
			var a := sala(k + o); if not a.ok and not dentro(k + o): continue
			if a.dir and dentro(k + o + Vector2i(1, 0)):
				var b := sala(k + o + Vector2i(1, 0)); if _corre(x, y, a.cx, a.cy, b.cx, b.cy, a.sem % 2 == 0): return 2
			if a.baixo and dentro(k + o + Vector2i(0, 1)):
				var b := sala(k + o + Vector2i(0, 1)); if _corre(x, y, a.cx, a.cy, b.cx, b.cy, a.sem % 3 == 0): return 2
		return 0
	func _corre(x: int, y: int, x0: int, y0: int, x1: int, y1: int, antes: bool) -> bool:      # em "L"
		var e := corr - 1; var qx := x1 if antes else x0; var qy := y0 if antes else y1
		return (y >= qy and y <= qy + e and x >= mini(x0, x1) and x <= maxi(x0, x1) + e) or (x >= qx and x <= qx + e and y >= mini(y0, y1) and y <= maxi(y0, y1) + e)
