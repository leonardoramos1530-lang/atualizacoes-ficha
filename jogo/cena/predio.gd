class_name Predio
# Casas, tavernas, templos, torres e moinhos: primeiro a planta (cômodos, portas, janelas, escada, chaminé e móveis), depois as paredes. Vale para o mundo e para as peças prontas.
# Casa: a mesma de Plantas, mais: estilo (opcional), corte (0 inteira, n = quantos andares à vista), fundo (até onde o alicerce desce), desce (quanto o chão cai na frente da porta).

const Q := 1.5
const PISO := 0.15               # o piso fica um degrau acima do chão
const GR := 0.30
const MAD := Obra.MAD
const T := Obra.TABUA; const M := Obra.MURO; const R := Obra.REBOCO; const L := Obra.LAJE; const TE := Obra.TELHA

static func _dado(h: Dictionary, k := 0) -> int: return absi(hash("%d,%d,%d" % [roundi(h.x * 4.0), roundi(h.z * 4.0), k]))
# O jeito de construir. As casas comuns variam com o lugar, e a mesma casa é sempre igual.
static func estilo(h: Dictionary) -> String:
	if h.has("estilo"): return h.estilo
	match h.uso:
		"castelo": return "castelo"
		"templo": return "templo" if _dado(h) % 2 == 0 and h.w >= 9.0 and h.l >= 12.0 else "gotica"
		"capela": return "gotica"
		"estabulo": return "celeiro"
		"salao": return "nobre"
		"quartel", "ferraria": return "pedra"
		"casa": pass
		_: return "enxaimel"
	var d := _dado(h); var largo: bool = h.w >= 6.0 and h.l >= 6.0
	if largo and absf(h.w - h.l) < 1.6 and d % 19 == 0: return "torre"
	if largo and d % 23 == 1: return "moinho"
	if h.l >= 9.0 and d % 17 == 2: return "celeiro"
	if h.an > 1 and h.w >= 9.0 and d % 7 == 3: return "nobre"
	return ["enxaimel", "enxaimel", "pedra", "enxaimel", "tabua"][d % 5]

# ---------------------------------------------------------------- A planta
static func _uso2(k: String) -> String: return {"torre": "torre", "moinho": "moinho", "celeiro": "estabulo"}.get(k, "")
static func planta_de(h: Dictionary) -> Dictionary:
	var e := estilo(h); var w: float = h.w; var l: float = h.l; var an := clampi(int(h.an), 1, 6); var uso: String = h.uso
	if _uso2(e) != "" and uso == "casa": uso = _uso2(e)
	if e in ["templo", "gotica", "barroca", "celeiro"] or uso in ["estabulo", "ferraria"]: an = 1
	elif e == "torre": an = maxi(an, 4)
	elif e == "moinho": an = 3
	var alt: float = {"castelo": 4.5, "templo": 4.5, "gotica": 6.0, "barroca": 7.5, "renasc": 3.9, "celeiro": 3.6}.get(e, 3.0); var ret := Rect2(-w / 2, -l / 2, w, l)
	if e == "templo": var ld := 1.5 if w >= 9.0 else 0.0; ret = Rect2(-w / 2 + ld, -l / 2 + ld, w - ld * 2, l - 3.0 - ld)
	elif e in ["gotica", "barroca"]: ret = Rect2(-w / 2 + 0.8, -l / 2, w - 1.6, l)
	var ys := []; for k in an + 1: ys.append(PISO + alt * k)
	var red := e in ["torre", "moinho"]; if red: var m := minf(w, l); ret = Rect2(-m / 2, -m / 2, m, m)
	var p := {"e": e, "uso": uso, "an": an, "alt": alt, "ys": ys, "ret": ret, "red": red, "sai": 0.32 if e == "enxaimel" else 0.0, "andares": [], "esc": Rect2(), "cham": {}, "topo": ys[an]}
	if red: _planta_redonda(h, p)
	else: _planta_reta(h, p)
	return p
# Quadrados inteiros que cabem num lado: [onde começam, quantos].
static func _vagas(a: float, t: float) -> Array: var n := maxi(1, int((t + 0.02) / Q)); return [a + (t - n * Q) / 2.0, n]
static func _planta_reta(h: Dictionary, p: Dictionary) -> void:
	var ret: Rect2 = p.ret; var vx := _vagas(ret.position.x, ret.size.x); var vz := _vagas(ret.position.y, ret.size.y); var x0: float = vx[0]; var nx: int = vx[1]; var z0: float = vz[0]; var nz: int = vz[1]; var an: int = p.an; var uso: String = p.uso; var e: String = p.e
	var r := Plantas._rng([roundi(h.x * 4.0), roundi(h.z * 4.0), "planta"]); var px := nx / 2; var evita := {}; var zona := Rect2i()      # evita: quadrados sem porta nem chaminé
	if an > 1:      # a escada encosta numa parede do lado e sobe para o fundo; sobra um quadrado em cada ponta
		var corre := 3 if nz >= 6 else 2 if nz >= 4 else 1; var ci := 0 if px != 0 and (r.randf() < 0.5 or px == nx - 1) else nx - 1; zona = Rect2i(ci, 0, 1, mini(nz, corre + 2)); var iz := 1 if nz > corre else 0
		for j in corre: evita[Vector2i(ci, iz + j)] = true
		var ex0 := ret.position.x + GR if ci == 0 else x0 + ci * Q + 0.05; var ex1 := x0 + Q - 0.05 if ci == 0 else ret.end.x - GR; p.esc = Rect2(ex0, z0 + iz * Q, ex1 - ex0, corre * Q)
	var so_um: bool = e in ["templo", "gotica", "barroca", "celeiro"] or uso in ["ferraria", "estabulo"]; var lim := 1e9 if so_um else 130.0 if uso == "castelo" else 75.0 if uso in ["taverna", "estalagem", "salao", "quartel"] else 26.0
	var terreo := _dividir(r, nx, nz, zona, evita, lim); var salas: Array = terreo[0]; var entrada := -1; for i in salas.size(): if (salas[i] as Rect2i).has_point(Vector2i(px, nz - 1)): entrada = i
	if not e in ["templo", "gotica", "barroca", "celeiro"]:      # a cozinha é o cômodo mais longe da porta que tem parede de fora
		var ops := []
		for i in salas.size():
			var q: Rect2i = salas[i]; var longe := 0 if i == entrada else 100
			for a in range(q.position.x, q.end.x):
				for b in range(q.position.y, q.end.y):
					var ld := 2 if b == 0 else 1 if a == nx - 1 else 3 if a == 0 else -1; if ld < 0 or zona.has_area() and zona.has_point(Vector2i(a, b)) or b == nz - 1 and ld != 2: continue
					if terreo[2].has(Vector2i(a, b)): continue
					ops.append([longe + (3 if ld == 2 else 0) + r.randf() * 2.0, i, a, b, ld])
		if not ops.is_empty():
			var me: Array = ops[0]; for o in ops: if o[0] > me[0]: me = o
			p.cham = {"sala": me[1], "i": me[2], "j": me[3], "lado": me[4]}; evita[Vector2i(me[2], me[3])] = true
	for k in an:
		var dv: Array = terreo if k == 0 else _dividir(r, nx, nz, zona, evita, 20.0 if uso == "estalagem" else 100.0 if uso == "castelo" else 30.0); var ad := {"salas": [], "paredes": [], "furos": [], "moveis": [], "luzes": [], "solidos": [], "frente": []}; var qs: Array = dv[0]
		var fx := func(i: int) -> float: return ret.position.x if i == 0 else ret.end.x if i == nx else x0 + i * Q
		var fz := func(j: int) -> float: return ret.position.y if j == 0 else ret.end.y if j == nz else z0 + j * Q
		for q in qs: var a := Vector2(fx.call(q.position.x), fz.call(q.position.y)); ad.salas.append({"r": Rect2(a, Vector2(fx.call(q.end.x), fz.call(q.end.y)) - a), "uso": "", "q": q})
		for c in dv[1]:      # [na vertical?, linha, de, até, quadrado da porta]
			var d: float = (x0 if not c[0] else z0) + (c[4] + 0.5) * Q
			ad.paredes.append([x0 + c[1] * Q, fz.call(c[2]), x0 + c[1] * Q, fz.call(c[3]), d] if c[0] else [fx.call(c[2]), z0 + c[1] * Q, fx.call(c[3]), z0 + c[1] * Q, d])
		_janelas(p, ad, k, nx, nz, px, zona); _usar(h, p, ad, k, entrada if k == 0 else -1, r); p.andares.append(ad)
# Corta a planta em cômodos, sempre nas linhas da malha. Devolve [cômodos, paredes, quadrados ao lado de porta].
static func _dividir(r: RandomNumberGenerator, nx: int, nz: int, zona: Rect2i, evita: Dictionary, lim: float) -> Array:
	var ss := []; var ps := []; var junto := {}; var pilha := [Rect2i(0, 0, nx, nz)]
	while not pilha.is_empty():
		var q: Rect2i = pilha.pop_back(); var feito := false
		if q.size.x * q.size.y * 2.25 > lim and ss.size() < 60:
			for volta in 2:
				var em_x := (q.size.x >= q.size.y) != (volta == 1); var d := q.size.x if em_x else q.size.y; var ops := []
				for c in range(2, d - 1):
					if not em_x and zona.has_area() and zona.position.x >= q.position.x and zona.position.x < q.end.x and q.position.y + c > zona.position.y and q.position.y + c < zona.end.y: continue
					var lin := (q.position.x if em_x else q.position.y) + c; var de := q.position.y if em_x else q.position.x; var ate := q.end.y if em_x else q.end.x; var pt := []
					for s in range(de, ate):
						var a := Vector2i(lin - 1, s) if em_x else Vector2i(s, lin - 1); var b := Vector2i(lin, s) if em_x else Vector2i(s, lin)
						if not evita.has(a) and not evita.has(b): pt.append(s)
					if not pt.is_empty(): ops.append([em_x, lin, de, ate, pt[r.randi() % pt.size()], c])
				if ops.is_empty(): continue
				ops.sort_custom(func(a, b): return absf(a[5] - d * 0.5) < absf(b[5] - d * 0.5)); var o: Array = ops[r.randi() % mini(3, ops.size())]; ps.append(o.slice(0, 5)); var c2: int = o[5]; var s2: int = o[4]; var ln2: int = o[1]
				if em_x: junto[Vector2i(ln2 - 1, s2)] = true; junto[Vector2i(ln2, s2)] = true; pilha.append(Rect2i(q.position.x, q.position.y, c2, q.size.y)); pilha.append(Rect2i(q.position.x + c2, q.position.y, q.size.x - c2, q.size.y))
				else: junto[Vector2i(s2, ln2 - 1)] = true; junto[Vector2i(s2, ln2)] = true; pilha.append(Rect2i(q.position.x, q.position.y, q.size.x, c2)); pilha.append(Rect2i(q.position.x, q.position.y + c2, q.size.x, q.size.y - c2))
				feito = true; break
		if not feito: ss.append(q)
	return [ss, ps, junto]
# Os vãos de cada lado (0 frente, 1 direita, 2 fundo, 3 esquerda), medidos a partir do meio dele. Nenhuma janela cai numa parede de dentro, na escada ou na chaminé.
static func _janelas(p: Dictionary, ad: Dictionary, k: int, nx: int, nz: int, px: int, zona: Rect2i) -> void:
	var e: String = p.e; var y: float = p.ys[k]; var cham: Dictionary = p.cham
	for ld in 4:
		var n := nx if ld % 2 == 0 else nz; var dono := []; var f := []; var usa := {}
		for m in n:
			var c := [Vector2i(m, nz - 1), Vector2i(nx - 1, nz - 1 - m), Vector2i(nx - 1 - m, 0), Vector2i(0, m)][ld] as Vector2i; var s := 0
			for i in ad.salas.size(): if (ad.salas[i].q as Rect2i).has_point(c): s = i
			if not cham.is_empty() and cham.lado == ld and cham.i == c.x and cham.j == c.y: s = -1 - s
			elif zona.has_area() and ld % 2 == 1 and zona.has_point(c): s = -1 - s
			elif k == 0 and ld == 0 and (m == px or e == "celeiro" and absi(m - px) <= 1): s = -1 - s
			dono.append(s)
		if k == 0:
			if ld == 0: var cx := (px + 0.5 - n / 2.0) * Q; var mg := 1.2 if e in ["celeiro", "castelo"] else 0.9 if e in ["templo", "gotica", "barroca", "renasc"] else 0.68; f.append([cx - mg, cx + mg, PISO, PISO + (3.0 if e in ["gotica", "barroca", "renasc"] else 2.7 if mg > 1.0 else 2.25), "a" if e in ["gotica", "barroca", "renasc"] else "g" if mg > 0.8 else "p"]); usa[px] = true
			elif ld % 2 == 1 and e == "castelo": var mm := n / 2; var cx := (mm + 0.5 - n / 2.0) * Q; f.append([cx - 0.68, cx + 0.68, PISO, PISO + 2.25, "p"]); usa[mm] = true
		var m0 := 0
		while m0 < n:      # um trecho da fachada por cômodo
			var m1 := m0; var s0: int = dono[m0]; s0 = s0 if s0 >= 0 else -1 - s0
			while m1 < n: var s1: int = dono[m1]; if (s1 if s1 >= 0 else -1 - s1) != s0: break
			else: m1 += 1
			var q := maxi(1, (m1 - m0) / 2)
			for i in q:
				var m := m0 + int((i + 0.5) * (m1 - m0) / q)
				if dono[m] < 0 or usa.has(m): m = m + 1 if m + 1 < m1 and dono[m + 1] >= 0 and not usa.has(m + 1) else m - 1 if m - 1 >= m0 and dono[m - 1] >= 0 and not usa.has(m - 1) else -1
				if m < 0 or usa.has(m): continue
				usa[m] = true; var c := (m + 0.5 - n / 2.0) * Q
				if e in ["gotica", "barroca", "templo"] and ld % 2 == 0: continue
				if e == "gotica": f.append([c - 0.5, c + 0.5, y + 1.3, y + 4.9, "v"])
				elif e == "barroca": f.append([c - 0.55, c + 0.55, y + 2.0, y + 5.4, "r"])
				elif e == "renasc": f.append([c - 0.5, c + 0.5, y + 0.85, y + 2.75, "r"])
				elif e == "templo": f.append([c - 0.35, c + 0.35, y + 2.5, y + 3.6, "j"])
				elif e == "celeiro": f.append([c - 0.4, c + 0.4, y + 1.6, y + 2.3, "j"])
				elif e == "castelo": f.append([c - 0.38, c + 0.38, y + 1.1, y + 2.9, "o"])
				else: f.append([c - 0.5, c + 0.5, y + 0.85, y + 1.95, "j"])
			m0 = m1
		f.sort_custom(func(a, b): return a[0] < b[0]); ad.furos.append(f)
# Torre e moinho: um cômodo redondo por andar, de doze lados.
const GOMOS := 12
static func _planta_redonda(h: Dictionary, p: Dictionary) -> void:
	var m: float = p.ret.size.x / 2.0; var an: int = p.an; var e: String = p.e; var ri := m - GR - 0.05; p.esc = Rect2(-sqrt(maxf(0.5, ri * ri - 2.4)), -1.5, 1.2, 3.0); var r := Plantas._rng([roundi(h.x * 4.0), roundi(h.z * 4.0), "torre"]); var us: Array = ["sala_mago", "laboratorio", "biblioteca", "quarto_mago", "quarto_mago", "quarto_mago"] if e == "torre" else ["moagem", "graos", "quarto"]
	for k in an:
		var ad := {"salas": [{"r": Rect2(-ri * 0.74, -ri * 0.74, ri * 1.48, ri * 1.48), "uso": us[k], "q": Rect2i()}], "paredes": [], "furos": [], "moveis": [], "luzes": [], "solidos": [], "frente": []}; var y: float = p.ys[k]; var giro := r.randi() % 3
		for g in GOMOS:
			if k == 0 and g == 0: ad.furos.append([[-0.62, 0.62, PISO, PISO + 2.25, "p"]])
			elif (g + giro + k) % 3 == 0 and not g in [8, 9, 10] and not (k == 0 and g in [1, 11]): ad.furos.append([[-0.36, 0.36, y + 0.9, y + 2.2, "o" if e == "torre" else "j"]])
			else: ad.furos.append([])
		p.andares.append(ad)
static func mobiliar(h: Dictionary, p: Dictionary) -> void:      # só quem está aberta precisa de móveis
	if p.has("mobiliada"): return
	p.mobiliada = true; var ret: Rect2 = p.ret
	if not p.red: var vx := _vagas(ret.position.x, ret.size.x); var vz := _vagas(ret.position.y, ret.size.y); for k in p.an: _mobiliar(h, p, p.andares[k], k, vx[0], vz[0])
	if not p.red: return
	var r := Plantas._rng([roundi(h.x * 4.0), roundi(h.z * 4.0), "moveis"]); var ri := ret.size.x / 2.0 - GR - 0.05
	for k in p.an:
		var ad: Dictionary = p.andares[k]; var oc := [p.esc.grow(0.1), Rect2(p.esc.position.x - 0.5, p.esc.position.y - 1.2, 1.9, 1.2), Rect2(p.esc.position.x - 0.5, p.esc.end.y, 1.9, 1.0)]; if k == 0: oc.append(Rect2(-0.7, ri - 1.5, 1.4, 1.6))
		_encher(ad, 0, oc, r, [])

# ---------------------------------------------------------------- O uso de cada cômodo
static func _usar(_h: Dictionary, p: Dictionary, ad: Dictionary, k: int, entrada: int, r: RandomNumberGenerator) -> void:
	var uso: String = p.uso; var n: int = ad.salas.size(); var fila: Array
	match uso:
		"templo", "capela": ad.salas[0].uso = "nave"; return
		"estabulo": ad.salas[0].uso = "celeiro"; return
		"ferraria": ad.salas[0].uso = "forja"; return
	if p.e in ["templo", "gotica", "barroca"]: ad.salas[0].uso = "nave"; return
	if k == 0:
		var prim: String = {"loja": "loja", "taverna": "salao", "estalagem": "salao", "salao": "nobre", "quartel": "refeitorio", "castelo": "trono"}.get(uso, "sala")
		fila = {"castelo": ["biblioteca", "arsenal", "capela", "deposito", "refeitorio", "quarto"], "quartel": ["arsenal", "alojamento", "deposito"], "loja": ["deposito", "oficina"], "salao": ["biblioteca", "deposito", "quarto"], "taverna": ["deposito", "quarto"], "estalagem": ["deposito", "quarto"]}.get(uso, ["quarto", "deposito", "oficina"] if p.an == 1 else ["oficina", "deposito", "quarto"])
		if uso == "castelo": for i in n: if ad.salas[i].r.get_area() > ad.salas[entrada].r.get_area() * 1.05: entrada = i      # o trono fica na maior sala
		var co: int = p.cham.get("sala", -1); var j := 0
		for i in n:
			if i == entrada: ad.salas[i].uso = prim
			elif i == co: ad.salas[i].uso = "cozinha"
			else: ad.salas[i].uso = fila[j % fila.size()]; j += 1
		if n == 1 and p.an == 1 and prim == "sala": ad.salas[0].uso = "unica"
	else:
		fila = {"castelo": ["nobre", "quarto", "quarto", "biblioteca", "quarto", "oficina"], "quartel": ["alojamento"], "estalagem": ["quarto"], "salao": ["quarto_nobre", "biblioteca", "quarto"]}.get(uso, ["quarto", "quarto", "deposito", "oficina"]); var ini := 0 if uso != "castelo" else r.randi() % 3
		for i in n: ad.salas[i].uso = fila[(i + ini) % fila.size()]
# nome: [largura encostada na parede, fundura, alto demais para ficar na frente de janela]
const TAM := {"v_cama": [1.05, 2.1, 0], "v_cama_casal": [1.8, 2.15, 0], "v_bau": [0.95, 0.6, 0], "v_armario": [1.2, 0.6, 1], "v_prateleira": [1.5, 0.42, 1], "v_livros": [1.5, 0.45, 1], "v_balcao": [2.25, 0.7, 0], "v_banco": [1.35, 0.42, 0], "v_mesa": [1.5, 0.95, 0], "v_mesa_redonda": [1.2, 1.2, 0], "v_mesa_longa": [3.0, 0.95, 0], "v_cadeira": [0.5, 0.52, 0], "v_tapete": [2.4, 1.5, 0], "v_tonel": [0.95, 0.95, 0], "v_barris": [1.3, 1.1, 0], "v_caixas": [1.3, 1.1, 0], "v_forja": [1.8, 1.25, 1], "v_bigorna": [0.9, 0.6, 0], "v_armas": [1.35, 0.5, 1], "v_tear": [1.35, 1.1, 1], "v_biombo": [1.5, 0.45, 1], "v_trono": [1.05, 0.95, 1], "v_caldeirao": [1.0, 1.0, 0], "v_feno": [1.35, 0.95, 0], "v_altar": [1.8, 0.8, 0], "v_banco_igreja": [2.4, 0.6, 0], "v_mo": [1.7, 1.7, 0], "v_sacos": [1.2, 0.8, 0], "v_cocho": [1.5, 0.6, 0], "v_carroca": [1.8, 2.7, 0]}
# Por uso: o que encosta na parede ("p"), o que fica no meio ("m"), e mesa com cadeiras em volta ("c").
const MOBILIA := {
	"sala": [["v_tapete", "t"], ["v_mesa", "c"], ["v_armario", "p"], ["v_bau", "p"], ["v_banco", "p"]], "unica": [["v_cama", "p"], ["v_bau", "p"], ["v_mesa_redonda", "c"], ["v_prateleira", "p"], ["v_barris", "p"]],
	"cozinha": [["v_balcao", "p"], ["v_prateleira", "p"], ["v_mesa", "c"], ["v_tonel", "p"], ["v_sacos", "p"]], "quarto": [["v_cama", "p"], ["v_bau", "p"], ["v_armario", "p"], ["v_tapete", "t"], ["v_mesa_redonda", "c"]],
	"quarto_nobre": [["v_cama_casal", "p"], ["v_tapete", "t"], ["v_armario", "p"], ["v_bau", "p"], ["v_biombo", "p"], ["v_livros", "p"]], "deposito": [["v_barris", "p"], ["v_caixas", "p"], ["v_prateleira", "p"], ["v_tonel", "p"], ["v_sacos", "p"], ["v_caixas", "p"]],
	"oficina": [["v_tear", "p"], ["v_mesa", "c"], ["v_prateleira", "p"], ["v_caixas", "p"]], "loja": [["v_balcao", "m"], ["v_prateleira", "p"], ["v_prateleira", "p"], ["v_prateleira", "p"], ["v_caixas", "p"], ["v_bau", "p"]],
	"salao": [["v_balcao", "p"], ["v_tonel", "p"], ["v_tonel", "p"], ["v_mesa_redonda", "c", 9], ["v_banco", "p"]], "nobre": [["v_tapete", "t"], ["v_mesa_longa", "c"], ["v_armario", "p"], ["v_armas", "p"], ["v_livros", "p"], ["v_banco", "p"]],
	"refeitorio": [["v_mesa_longa", "c", 6], ["v_barris", "p"], ["v_armas", "p"]], "alojamento": [["v_cama", "p", 4], ["v_bau", "p", 2], ["v_armas", "p"]], "arsenal": [["v_armas", "p", 5], ["v_caixas", "p"], ["v_bau", "p"], ["v_mesa", "c"]], "biblioteca": [["v_livros", "p", 8], ["v_mesa", "c"], ["v_tapete", "t"]],
	"trono": [["v_trono", "f"], ["v_tapete", "t"], ["v_mesa_longa", "c", 4], ["v_armas", "p", 3], ["v_banco", "p", 4]], "capela": [["v_altar", "f"], ["v_banco_igreja", "n"]], "nave": [["v_altar", "f"], ["v_banco_igreja", "n"]],
	"celeiro": [["v_feno", "p", 7], ["v_cocho", "p", 3], ["v_carroca", "m"], ["v_sacos", "p", 2], ["v_barris", "p"]], "forja": [["v_forja", "p"], ["v_bigorna", "m"], ["v_armas", "p"], ["v_caixas", "p"], ["v_barris", "p"], ["v_mesa", "p"]],
	"sala_mago": [["v_mesa_redonda", "c"], ["v_armario", "p"]], "laboratorio": [["v_caldeirao", "m"], ["v_prateleira", "p"], ["v_mesa", "p"]], "quarto_mago": [["v_cama", "p"], ["v_bau", "p"], ["v_tapete", "t"]], "moagem": [["v_mo", "m"], ["v_sacos", "p"]], "graos": [["v_sacos", "p", 3], ["v_barris", "p"]]}
static func _mobiliar(h: Dictionary, p: Dictionary, ad: Dictionary, k: int, x0: float, z0: float) -> void:
	var r := Plantas._rng([roundi(h.x * 4.0), roundi(h.z * 4.0), k, "moveis"]); var oc := []; var esc: Rect2 = p.esc; var ret: Rect2 = p.ret; ad.esc = esc
	if esc.size.x > 0.1: var esq := esc.get_center().x < ret.get_center().x; oc.append(Rect2(esc.position.x - (0.0 if esq else 0.9), esc.position.y - 1.3, esc.size.x + 0.9, esc.size.y + 2.5))      # a escada, as duas pontas e a passagem ao lado
	for q in ad.paredes: oc.append(Rect2(q[0] - 1.15, q[4] - 0.7, 2.3, 1.4) if is_equal_approx(q[0], q[2]) else Rect2(q[4] - 0.7, q[1] - 1.15, 1.4, 2.3))      # a frente das portas fica livre
	var tras := []; for ld in 4:      # portas de fora; e onde há janela, para nada alto tapar
		for f in ad.furos[ld]:
			var a: float = f[0]; var b: float = f[1]; var c := ret.get_center(); var fundo := 1.9 if f[4] in ["p", "g", "a"] else 0.5; var q := [Rect2(c.x + a, ret.end.y - fundo, b - a, fundo), Rect2(ret.end.x - fundo, c.y - b, fundo, b - a), Rect2(c.x - b, ret.position.y, b - a, fundo), Rect2(ret.position.x, c.y + a, fundo, b - a)][ld] as Rect2
			if f[4] in ["p", "g", "a"]: oc.append(q)
			else: tras.append(q)
	if not p.cham.is_empty():
		var cx: float = x0 + (p.cham.i + 0.5) * Q; var cz: float = z0 + (p.cham.j + 0.5) * Q; oc.append([Rect2(), Rect2(ret.end.x - 1.9, cz - 0.75, 1.9, 1.5), Rect2(cx - 0.75, ret.position.y, 1.5, 1.9), Rect2(ret.position.x, cz - 0.75, 1.9, 1.5)][int(p.cham.lado)])
		if k == 0: var d: Vector2 = [Vector2(), Vector2(ret.end.x - 0.9, cz), Vector2(cx, ret.position.y + 0.9), Vector2(ret.position.x + 0.9, cz)][int(p.cham.lado)]; ad.luzes.append(Vector3(d.x, 0.7, d.y))
	var fr := ret.grow(p.sai if k > 0 else 0.0)
	for i in ad.salas.size():      # o que sobra por dentro das paredes: as de fora são mais grossas
		var q: Rect2 = ad.salas[i].r; var a := q.position; var b := q.end; a.x = fr.position.x + GR + 0.03 if a.x < ret.position.x + 0.01 else a.x + 0.13; a.y = fr.position.y + GR + 0.03 if a.y < ret.position.y + 0.01 else a.y + 0.13; b.x = fr.end.x - GR - 0.03 if b.x > ret.end.x - 0.01 else b.x - 0.13; b.y = fr.end.y - GR - 0.03 if b.y > ret.end.y - 0.01 else b.y - 0.13
		ad.salas[i].r = Rect2(a, b - a); _encher(ad, i, oc, r, tras)
# Põe os móveis de um cômodo. oc: o que já está ocupado. tras: janelas.
static func _encher(ad: Dictionary, qual: int, oc: Array, r: RandomNumberGenerator, tras: Array) -> void:
	var s: Dictionary = ad.salas[qual]; var q: Rect2 = s.r; var ri := q
	var moveis: Array = ad.moveis
	for it in MOBILIA.get(s.uso, []):
		var n: String = it[0]; var t: Array = TAM[n]; var vezes: int = it[2] if it.size() > 2 else 1; var w: float = t[0]; var d: float = t[1]
		match it[1]:
			"t":      # tapete: não atrapalha ninguém
				if q.size.x > 3.4 and q.size.y > 3.4: var v := q.get_center(); var vr := q.size.y > q.size.x; var q2 := Rect2(v - Vector2(d, w) / 2.0, Vector2(d, w)) if vr else Rect2(v - Vector2(w, d) / 2.0, Vector2(w, d)); if not q2.intersects(ad.get("esc", Rect2())): moveis.append([n, v.x, v.y, 90.0 if vr else 0.0])
			"f":      # no fundo, olhando para a porta
				var v := Vector2(q.get_center().x, ri.position.y + d * 0.5 + 0.45); var q2 := Rect2(v.x - w / 2, ri.position.y, w, d + 1.2); if not _bate(q2, oc): oc.append(q2); moveis.append([n, v.x, v.y, 0.0])
			"n":      # fileiras de bancos com corredor no meio
				var z := ri.position.y + 3.4
				while z < ri.end.y - 1.9:
					for m in [-1.0, 1.0]: var lg := minf(w, ri.size.x / 2.0 - 1.0); var q2 := Rect2(q.get_center().x + m * (0.7 + lg / 2) - lg / 2, z - d / 2, lg, d); if lg > 1.1 and not _bate(q2, oc): oc.append(q2); moveis.append([n, q2.get_center().x, z, 180.0, lg / w])
					z += 1.25
			"m", "c":
				var folga := 0.75 if it[1] == "c" else 0.45; var ok := 0; var nx := maxi(1, int(ri.size.x / (w + folga * 2.0 + 0.3))); var nz := maxi(1, int(ri.size.y / (d + folga * 2.0 + 0.3))); if vezes == 1: nx = 1; nz = 1
				for a in nx:
					for b in nz:
						if ok >= vezes: break
						for desl in ([Vector2.ZERO, Vector2(0.75, 0), Vector2(-0.75, 0), Vector2(0, 0.75), Vector2(0, -0.75), Vector2(0.75, 0.75), Vector2(-0.75, -0.75), Vector2(0.75, -0.75), Vector2(-0.75, 0.75)] if vezes == 1 else [Vector2.ZERO]):
							var v := ri.position + Vector2((a + 0.5) * ri.size.x / nx, (b + 0.5) * ri.size.y / nz) + (desl as Vector2); var vira := vezes == 1 and ri.size.y > ri.size.x + 0.5; var ww := d if vira else w; var dd := w if vira else d; var q2 := Rect2(v.x - ww / 2, v.y - dd / 2, ww, dd).grow(folga - 0.15)
							if not ri.grow(0.05).encloses(q2) or _bate(q2, oc): continue
							oc.append(q2); ad.solidos.append(q2); moveis.append([n, v.x, v.y, 90.0 if vira else 0.0]); ok += 1; if it[1] == "c": _cadeiras(moveis, v, w, d, vira, r)
							break
			"p":
				for z in vezes:
					var g := _encosta(ri, w, d, t[2] == 1, oc, tras, ad, r); if g.is_empty(): break
					moveis.append([n, g[0], g[1], g[2]])
static func _bate(q: Rect2, oc: Array) -> bool:
	for o in oc: if q.intersects(o): return true
	return false
static func _cadeiras(moveis: Array, v: Vector2, w: float, d: float, vira: bool, r: RandomNumberGenerator) -> void:
	var l := []; if w > 2.0: for k in 4: var x := -w / 2 + (k + 0.5) * w / 4; l.append([x, d / 2 + 0.22, 180.0]); l.append([x, -d / 2 - 0.22, 0.0])
	else: l = [[0.0, d / 2 + 0.22, 180.0], [0.0, -d / 2 - 0.22, 0.0]]; if r.randf() < 0.6: l.append([w / 2 + 0.22, 0.0, -90.0])
	for c in l:
		var q := Vector2(c[0], c[1]); var g: float = c[2]
		if vira: q = Vector2(q.y, -q.x); g += 90.0
		moveis.append(["v_cadeira", v.x + q.x, v.y + q.y, g + r.randf_range(-12.0, 12.0)])
# Procura um lugar junto da parede: [x, z, giro] ou [].
static func _encosta(ri: Rect2, w: float, d: float, alto: bool, oc: Array, tras: Array, ad: Dictionary, r: RandomNumberGenerator) -> Array:      # fica um passo livre na frente de cada um
	var ini := r.randi() % 4
	for volta in 4:
		var ld := (ini + volta) % 4; var deitado := ld % 2 == 1; var comp := ri.size.y if deitado else ri.size.x; var fd := ri.size.x if deitado else ri.size.y; if comp < w or fd < d + 0.7: continue
		var n := int((comp - w) / 0.25) + 1; var lado := r.randf() < 0.5
		for k in n:
			var u := (k if lado else n - 1 - k) * 0.25; if k == n - 1 and not lado: u = 0.0
			var q := [Rect2(ri.position.x + u, ri.end.y - d, w, d), Rect2(ri.end.x - d, ri.position.y + u, d, w), Rect2(ri.position.x + u, ri.position.y, w, d), Rect2(ri.position.x, ri.position.y + u, d, w)][ld] as Rect2
			if _bate(q, oc) or _bate(q, ad.frente) or alto and _bate(q, tras): continue
			var f := [Rect2(q.position - Vector2(0, 0.85), Vector2(w, 0.85)), Rect2(q.position - Vector2(0.85, 0), Vector2(0.85, w)), Rect2(q.position + Vector2(0, d), Vector2(w, 0.85)), Rect2(q.position + Vector2(d, 0), Vector2(0.85, w))][ld] as Rect2; if _bate(f, ad.solidos): continue
			ad.solidos.append(q); ad.frente.append(f); oc.append(q); var c := q.get_center(); return [c.x, c.y, [180.0, -90.0, 0.0, 90.0][ld]]
	return []

# ---------------------------------------------------------------- Os lados de um andar: [onde fica, comprimento, encolhe por dentro]
static func lados(p: Dictionary, k: int) -> Array:
	var ret: Rect2 = p.ret; var c := Vector3(ret.get_center().x, 0, ret.get_center().y); var s: float = p.sai if k > 0 else 0.0; var l := []
	if p.red: var r := ret.size.x / 2.0; var tg := tan(PI / GOMOS); for g in GOMOS: l.append([Transform3D(Basis(Vector3.UP, TAU * g / GOMOS), c).translated_local(Vector3(0, 0, r)), 2.0 * r * tg, GR * tg])
	else: for g in 4: var comp := (ret.size.x if g % 2 == 0 else ret.size.y) + s * 2.0; var fd := (ret.size.y if g % 2 == 0 else ret.size.x) + s * 2.0; l.append([Transform3D(Basis(Vector3.UP, PI / 2 * g), c).translated_local(Vector3(0, 0, fd / 2)), comp, GR])
	return l
# O contorno do piso de um andar, encolhido de `enc`, no sentido horário visto de cima.
static func contorno(p: Dictionary, k: int, enc: float) -> Array:
	var ret: Rect2 = p.ret; var c := ret.get_center(); var s: float = p.sai if k > 0 else 0.0
	if p.red: var r := (ret.size.x / 2.0 - enc) / cos(PI / GOMOS); return range(GOMOS).map(func(g): return c + Vector2.from_angle(TAU * (g + 0.5) / GOMOS) * r)
	var q := ret.grow(s - enc); return [q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y)]

# ---------------------------------------------------------------- De pé
static func lugar_de(h: Dictionary, y: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, deg_to_rad(h.g)), Vector3(h.x, y, h.z))
static func erguer(o: Obra, h: Dictionary, y: float, leve := false) -> void:
	var p: Dictionary = h.pl if h.has("pl") else planta_de(h); var b0 := lugar_de(h, y); var e: String = p.e; var an: int = p.an; var corte: int = h.get("corte", 0); var inteira := corte <= 0; var vis := an if inteira else mini(corte, an); var ret: Rect2 = p.ret
	var cor := Color(h.cor).srgb_to_linear() * 1.12; var tc := Color(h.teto).srgb_to_linear() * 1.7; var pedra := Color(0.92, 0.90, 0.87); var ac := 1.0 if _dado(h, 5) % 5 > 0 else 0.0; var em_pedra := e in ["castelo", "templo", "gotica", "pedra", "torre"]; var topo := Color(0.62, 0.60, 0.57) if em_pedra else Color(0.30, 0.24, 0.19)
	match e:
		"pedra": cor = Color(0.98, 0.93, 0.86)
		"tabua": cor = Color(0.66, 0.49, 0.34)
		"celeiro": cor = Color(0.56, 0.27, 0.19)
		"templo": cor = Color(1.16, 1.13, 1.06)
		"torre": cor = Color(0.80, 0.82, 0.90)
		"moinho": cor = Color(1.02, 0.97, 0.88)
	var sem = h.get("sem", {})      # portas que são peças à parte: true = todas
	_base(o, h, p, b0, pedra, cor, leve)
	for k in vis:
		var alto: float = p.alt; var y0: float = 0.0 if k == 0 else p.ys[k]; var y1: float = p.ys[k + 1]; var ad: Dictionary = p.andares[k]; var cam := R if e == "templo" else M if em_pedra or e in ["nobre", "moinho", "renasc"] and k == 0 else T if e in ["tabua", "celeiro"] else R; var ck := cor if cam != M or em_pedra else pedra; var dentro := ck * (0.95 if cam == M else 0.9); if cam == T: dentro = ck * 0.85
		var i := 0
		for ld in lados(p, k): o.t = b0 * (ld[0] as Transform3D); o.parede(-ld[1] / 2, ld[1] / 2, y0, y1, GR, _sem_folha(ad.furos[i], sem, k, i), cam, ck, dentro, topo if k == vis - 1 else Color(0, 0, 0, 0), not leve, ac, ld[2], not inteira, (1 if inteira else 2)); _enfeita(o, p, k, i, ld[1], y0, y1, ad.furos[i], ck, leve); i += 1
		o.t = b0; var desl := Vector2(h.x, h.z); var cpi := L if em_pedra and e != "pedra" else T; var vao: Rect2 = p.esc if k > 0 and not inteira else Rect2()
		if k == 0 or not inteira: o.piso(contorno(p, k, GR if k > 0 or ret.size.x < h.w - 0.1 else GR - 0.02), p.ys[k], vao, cpi, Color(1, 1, 1), 1.0, true, desl)
		if k > 0 and not inteira:      # o forro do andar de baixo e a beirada do vão da escada
			o.piso(contorno(p, k - 1, GR), p.ys[k] - 0.2, vao, T, Color(0.62, 0.48, 0.36), 0.0, false); _borda_vao(o, vao, p.ys[k] - 0.2, p.ys[k])
		if inteira: continue
		for iq in ad.paredes.size(): var q: Array = ad.paredes[iq]; _divisoria(o, b0, q, p.ys[k], y1 - (0.2 if k < vis - 1 else 0.012), dentro if cam == R else cor * 0.9 if cam != M else dentro, R if cam != T else T, topo, 0 if leve or sem is bool or sem.has("d%d_%d" % [k, iq]) else 2)
		o.t = b0
		if k < an - 1: _escada(o, p.esc, p.ys[k], y1)
		if k > 0: _corrimao(o, p.esc, p.ys[k], p.red or p.esc.get_center().x < ret.get_center().x)
	if not p.cham.is_empty(): _chamine(o, b0, p, vis, inteira, leve)
	o.t = b0
	if inteira: _telhado(o, h, p, b0, cor, tc, ac, leve)
	elif e == "templo": _colunas(o, h, p, cor, leve)
# Alicerce que desce até o chão, pé de pedra, soleira e degraus.
static func _base(o: Obra, h: Dictionary, p: Dictionary, b0: Transform3D, pedra: Color, cor: Color, leve: bool) -> void:
	var fundo: float = clampf(h.get("fundo", 1.2), 0.0, 40.0); var desce: float = clampf(h.get("desce", 0.0), 0.0, 6.0); var e: String = p.e; var ps := Color(0.80, 0.79, 0.77) if e != "templo" else cor * 0.9; var i := 0; var ret: Rect2 = p.ret
	if e == "templo":      # a plataforma com três degraus em toda a volta
		var w: float = h.w / 2; var l: float = h.l / 2; o.t = b0; o.caixa(Vector3(-w, -fundo, -l), Vector3(w, PISO - 0.01, l), M, ps, "fted"); o.leque([Vector2(-w, -l), Vector2(w, -l), Vector2(w, l), Vector2(-w, l)], PISO - 0.012, L, Color(0.95, 0.95, 0.93), 1.0, true, Vector2(h.x, h.z))
	for ld in lados(p, 0):
		var comp: float = ld[1]; o.t = b0 * (ld[0] as Transform3D); var x := -comp / 2 - (0.08 if not p.red else 0.02); var ate := -x; var alto_pe := 0.55 if not e in ["castelo", "templo", "tabua"] else 0.30; var portas: Array = p.andares[0].furos[i].filter(func(f): return f[4] in ["p", "g", "a"])
		o.caixa(Vector3(x, -fundo, -0.06), Vector3(ate, PISO - 0.02, 0.10), M, ps, "fedc")      # contínuo, sem parar na porta
		for f in portas + [[ate, 0.0]]: if f[0] - x > 0.02: o.caixa(Vector3(x, PISO - 0.02, -0.04), Vector3(f[0], alto_pe, 0.08), M, ps * 1.08, "fedc")
		else: pass
		x = ate
		for f in portas: _degraus(o, f, desce if i == 0 else minf(desce, 0.6), fundo, e, pedra)
		i += 1
	if not leve and ret.size.x > 1.0 and fundo > 2.6 and not p.red:      # alicerce alto ganha esteios nos cantos
		o.t = b0; for sx in [-1.0, 1.0]: for sz in [-1.0, 1.0]: var c := Vector3(ret.get_center().x + sx * ret.size.x / 2, 0, ret.get_center().y + sz * ret.size.y / 2); o.caixa(c + Vector3(-0.35, -fundo, -0.35), c + Vector3(0.35, -0.5, 0.35), M, ps * 0.94, "ftedc")
static func _degraus(o: Obra, f: Array, desce: float, fundo: float, e: String, pedra: Color) -> void:
	var a: float = f[0] - 0.14; var b: float = f[1] + 0.14; var n := 1 if desce < 0.06 else clampi(ceili((desce + PISO) / 0.19), 1, 34); var pat := 0.42 if desce < 0.06 else 1.0; var alt := (desce + PISO) / maxf(n, 1.0)
	o.caixa(Vector3(a, -fundo if n > 1 else -minf(fundo, 0.3), 0.0), Vector3(b, PISO - 0.004, pat), M, pedra, "fedc")      # a soleira
	if n < 2 or e == "templo": return
	for i in range(1, n): var top := PISO - i * alt; o.caixa(Vector3(a, maxf(-fundo, top - 1.4), pat + (i - 1) * 0.30), Vector3(b, top, pat + i * 0.30), M, pedra * (0.96 if i % 2 else 1.0), "fedc")
# Cantoneiras, vigas e travessas de madeira; cantos de pedra na casa nobre; contrafortes na capela.
static func _enfeita(o: Obra, p: Dictionary, k: int, i: int, comp: float, y0: float, y1: float, furos: Array, cor: Color, leve: bool) -> void:
	var e: String = p.e; var m := comp / 2
	match e:
		"enxaimel", "tabua":
			var mad := MAD if e == "enxaimel" else MAD * 1.15
			o.caixa(Vector3(-m - 0.08, y1 - 0.22, -0.06), Vector3(m + 0.08, y1 + (0.05 if k == p.an - 1 else 0.02), 0.09), T, mad, "fbcd" if i % 2 == 0 else "fbc")
			if k > 0: o.caixa(Vector3(-m - 0.04, y0 - 0.24, -p.sai - 0.02), Vector3(m + 0.04, y0 + 0.05, 0.08), T, mad, "fbced")
			if leve: return
			for x in [-m, m]: o.caixa(Vector3(x - 0.13, maxf(y0, 0.3) if k == 0 else y0, -0.12), Vector3(x + 0.13, y1, 0.105), T, mad, "fed")
			if e == "tabua": return
			var ant := -m; var l := []
			for f in furos: l.append([ant, f[0] - 0.10]); ant = f[1] + 0.10
			l.append([ant, m])
			for q in l:      # entre um vão e outro: um pé-direito, e escoras em xis onde cabe
				var lg: float = q[1] - q[0]; if lg < 0.9: continue
				var b0 := 0.55 if k == 0 else y0 + 0.05; var c0 := y1 - 0.2; var a: float = q[0] + 0.05; var b: float = q[1] - 0.05
				if lg > 2.0: var c := (a + b) / 2; o.caixa(Vector3(c - 0.08, b0, -0.02), Vector3(c + 0.08, c0, 0.055), T, mad, "fed"); _escora(o, a, c - 0.08, b0, c0, mad, true); _escora(o, c + 0.08, b, b0, c0, mad, false)
				elif k > 0 or i % 2 == 1: _escora(o, a, b, b0, c0, mad, i % 2 == 0)
		"nobre":
			o.caixa(Vector3(-m - 0.06, y1 - 0.16, -0.05), Vector3(m + 0.06, y1 + 0.02, 0.12), M, Color(0.90, 0.88, 0.84), "fbced"); if leve: return
			var n := int((y1 - y0) / 0.38)
			for x in [-m, m]: for j in n: var q := 0.34 if (j + i) % 2 == 0 else 0.22; var yy := y0 + j * (y1 - y0) / n; o.caixa(Vector3(x - (q if x > 0 else 0.055), yy + 0.02, -0.05), Vector3(x + (0.055 if x > 0 else q), yy + (y1 - y0) / n - 0.02, 0.055), M, Color(0.95, 0.93, 0.88), "ftedcb")
		"pedra", "torre", "castelo":
			if k < p.an - 1 or e != "pedra": o.caixa(Vector3(-m - 0.05, y1 - 0.14, -0.05), Vector3(m + 0.05, y1 + 0.03, 0.10), M, cor * 0.9, "fbced" if not p.red else "fbc")
			else: o.caixa(Vector3(-m - 0.05, y1 - 0.2, -0.06), Vector3(m + 0.05, y1 + 0.02, 0.07), T, MAD, "fbced")
		"celeiro":
			o.caixa(Vector3(-m - 0.05, y1 - 0.18, -0.05), Vector3(m + 0.05, y1 + 0.02, 0.07), T, Color(0.80, 0.76, 0.68), "fbced"); if leve: return
			for x in [-m, m]: o.caixa(Vector3(x - 0.11, 0.3, -0.10), Vector3(x + 0.11, y1 - 0.18, 0.07), T, Color(0.80, 0.76, 0.68), "fed")
		"moinho":
			if k < p.an - 1: o.caixa(Vector3(-m - 0.03, y1 - 0.12, -0.05), Vector3(m + 0.03, y1 + 0.06, 0.09), T, MAD, "fbc")
		"renasc": _renasc(o, p, k, i, m, y0, y1, furos, cor, leve)
		"barroca": _barroca(o, p, i, m, y1, furos, cor, leve)
		"gotica":
			o.caixa(Vector3(-m, y1 - 0.25, -0.05), Vector3(m, y1 + 0.02, 0.14), M, cor * 0.9, "fbced"); if i % 2 == 0: return
			var n: int = _vagas(-m, comp)[1]
			for j in range(0, n + 1, 2 if n % 2 == 0 else 1):      # contrafortes em degraus, entre uma janela e outra
				var x := clampf((j - n / 2.0) * Q, -m + 0.3, m - 0.3); if furos.any(func(f): return x > f[0] - 0.35 and x < f[1] + 0.35): continue
				o.caixa(Vector3(x - 0.3, 0.0, -0.02), Vector3(x + 0.3, y1 * 0.45, 0.78), M, cor * 0.95, "fed"); o.quad(Vector3(x - 0.3, y1 * 0.45, 0.78), Vector3(x + 0.3, y1 * 0.45, 0.78), Vector3(x + 0.3, y1 * 0.45 + 0.35, 0.46), Vector3(x - 0.3, y1 * 0.45 + 0.35, 0.46), M, cor)
				o.caixa(Vector3(x - 0.3, y1 * 0.45, -0.02), Vector3(x + 0.3, y1 * 0.82, 0.46), M, cor * 0.95, "fed"); o.quad(Vector3(x - 0.3, y1 * 0.82, 0.46), Vector3(x + 0.3, y1 * 0.82, 0.46), Vector3(x + 0.3, y1 * 0.82 + 0.5, 0.0), Vector3(x - 0.3, y1 * 0.82 + 0.5, 0.0), M, cor)
				for s in [-1.0, 1.0]: var q := [Vector3(x + s * 0.3, y1 * 0.82, 0.0), Vector3(x + s * 0.3, y1 * 0.82, 0.46), Vector3(x + s * 0.3, y1 * 0.82 + 0.5, 0.0)]; var q2 := [Vector3(x + s * 0.3, y1 * 0.45, 0.46), Vector3(x + s * 0.3, y1 * 0.45, 0.78), Vector3(x + s * 0.3, y1 * 0.45 + 0.35, 0.46)]; _lado_tri(o, q, s > 0, cor); _lado_tri(o, q2, s > 0, cor)
				if not leve: o.caixa(Vector3(x - 0.16, y1 * 0.82 + 0.1, 0.05), Vector3(x + 0.16, y1 + 0.5, 0.37), M, cor, "fted"); o.cilindro(Vector3(x, y1 + 0.5, 0.21), 0.24, 0.01, 0.8, M, cor * 1.05, 4, false)
static func _lado_tri(o: Obra, q: Array, dir: bool, cor: Color) -> void:
	if dir: o.tri(q[1], q[0], q[2], M, cor)
	else: o.tri(q[0], q[1], q[2], M, cor)
static func _escora(o: Obra, a: float, b: float, y0: float, y1: float, cor: Color, sobe: bool) -> void:
	if b - a < 0.5: return
	var l := minf(b - a, 1.1); var x0 := a if sobe else b - l; o.viga(Vector3(x0 + (0.0 if sobe else l), y0 + 0.05, 0.015), Vector3(x0 + (l if sobe else 0.0), y1 - 0.05, 0.015), 0.07, 0.15, T, cor, "ftedcb")
static func _sem_folha(f: Array, sem, k: int, i: int) -> Array:
	if sem is Dictionary and sem.is_empty(): return f
	return range(f.size()).map(func(j): return f[j] + [true] if sem is bool or sem.has("%d_%d_%d" % [k, i, j]) else f[j])
# Onde fica a parede de dentro, e em que ponto dela está a porta.
static func vao_de(q: Array) -> Array:
	var em_z := is_equal_approx(q[0], q[2]); var a: float = (q[1] if em_z else q[0]) + 0.08; var b: float = (q[3] if em_z else q[2]) - 0.08; var meio := (a + b) / 2
	return [Transform3D(Basis(Vector3.UP, -PI / 2 if em_z else 0.0), Vector3(q[0], 0, meio) if em_z else Vector3(meio, 0, q[1])).translated_local(Vector3(0, 0, 0.1)), float(q[4]) - meio]
static func _divisoria(o: Obra, b0: Transform3D, q: Array, y0: float, y1: float, cor: Color, cam: int, topo: Color, folha := 0) -> void:
	var em_z := is_equal_approx(q[0], q[2]); var a: float = (q[1] if em_z else q[0]) + 0.08; var b: float = (q[3] if em_z else q[2]) - 0.08; var meio := (a + b) / 2; var dx: float = q[4] - meio
	o.t = b0 * Transform3D(Basis(Vector3.UP, -PI / 2 if em_z else 0.0), Vector3(q[0], 0, meio) if em_z else Vector3(meio, 0, q[1])).translated_local(Vector3(0, 0, 0.1))
	o.parede(a - meio, b - meio, y0, y1, 0.2, [[dx - 0.6, dx + 0.6, y0 + 0.012, minf(y0 + 2.2, y1 - 0.3), "p"]], cam, cor, cor, topo, true, 1.0, 0.0, true, folha)
static func _borda_vao(o: Obra, v: Rect2, y0: float, y1: float) -> void:
	var a := v.position; var b := v.end; var c := Color(0.55, 0.42, 0.30); o.quad(Vector3(a.x, y0, a.y), Vector3(b.x, y0, a.y), Vector3(b.x, y1, a.y), Vector3(a.x, y1, a.y), T, c); o.quad(Vector3(b.x, y0, b.y), Vector3(a.x, y0, b.y), Vector3(a.x, y1, b.y), Vector3(b.x, y1, b.y), T, c)
	o.quad(Vector3(a.x, y0, b.y), Vector3(a.x, y0, a.y), Vector3(a.x, y1, a.y), Vector3(a.x, y1, b.y), T, c); o.quad(Vector3(b.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(b.x, y1, a.y), T, c)
# Sobe do lado da frente (z maior) para o fundo.
static func _escada(o: Obra, v: Rect2, y0: float, y1: float) -> void:
	var n := ceili((y1 - y0) / 0.25); var dz := v.size.y / n; var dy := (y1 - y0) / n; var a := v.position; var b := v.end
	for i in n: var z := b.y - i * dz; var yy := y0 + (i + 1) * dy; o.caixa(Vector3(a.x + 0.06, yy - 0.06, z - dz - 0.03), Vector3(b.x - 0.06, yy, z), T, Color(0.86, 0.66, 0.46), "ftcb"); o.caixa(Vector3(a.x + 0.06, yy - dy, z - 0.05), Vector3(b.x - 0.06, yy - 0.06, z - 0.02), T, Color(0.60, 0.45, 0.31), "ft")
	for x in [a.x + 0.03, b.x - 0.03]: o.viga(Vector3(x, y0 + 0.05, b.y), Vector3(x, y1 - 0.1, a.y), 0.07, 0.30, T, MAD)
static func _corrimao(o: Obra, v: Rect2, y: float, esq: bool) -> void:
	var x := v.end.x + 0.04 if esq else v.position.x - 0.04; var z0 := v.position.y; var z1 := v.end.y + 0.04; var n := maxi(1, int(v.size.y / 0.9))
	for i in n + 1: var z := lerpf(z0, z1, float(i) / n); o.caixa(Vector3(x - 0.035, y, z - 0.035), Vector3(x + 0.035, y + 0.9, z + 0.035), T, MAD, "ftedc")
	o.caixa(Vector3(x - 0.05, y + 0.86, z0 - 0.05), Vector3(x + 0.05, y + 0.94, z1 + 0.05), T, MAD * 1.2, "ftedcb"); o.caixa(Vector3(v.position.x, y + 0.86, z1 - 0.05), Vector3(v.end.x, y + 0.94, z1 + 0.05), T, MAD * 1.2, "ftedcb"); o.caixa(Vector3(v.get_center().x - 0.035, y, z1 - 0.035), Vector3(v.get_center().x + 0.035, y + 0.86, z1 + 0.035), T, MAD, "fted")
# A lareira no térreo, o peito da chaminé em cada andar e o topo acima do telhado, tudo na mesma prumada.
static func _chamine(o: Obra, b0: Transform3D, p: Dictionary, vis: int, inteira: bool, leve: bool) -> void:
	var c: Dictionary = p.cham; var ld: Array = lados(p, 0)[c.lado]; var ret: Rect2 = p.ret; var vx := _vagas(ret.position.x, ret.size.x); var vz := _vagas(ret.position.y, ret.size.y); var nx: int = vx[1]; var nz: int = vz[1]; var m: int = [c.i, nz - 1 - int(c.j), nx - 1 - int(c.i), c.j][c.lado]; var x: float = (m + 0.5 - (nx if int(c.lado) % 2 == 0 else nz) / 2.0) * Q
	var fr: Transform3D = b0 * (ld[0] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)); o.t = fr; var pe := Color(0.84, 0.80, 0.77); var esc := Color(0.10, 0.09, 0.085); var f0 := -GR - 0.55; var tp: float = p.ys[vis]
	if not inteira:
		o.caixa(Vector3(-0.68, PISO, f0), Vector3(-0.42, PISO + 1.05, -GR), M, pe, "ted"); o.caixa(Vector3(0.42, PISO, f0), Vector3(0.68, PISO + 1.05, -GR), M, pe, "ted"); o.caixa(Vector3(-0.42, PISO, -GR - 0.06), Vector3(0.42, PISO + 1.05, -GR), M, esc, "t"); o.caixa(Vector3(-0.78, PISO + 1.05, f0 - 0.10), Vector3(0.78, PISO + 1.22, -GR), T, MAD * 1.2, "tedcb")
		o.caixa(Vector3(-0.78, PISO, f0 - 0.42), Vector3(0.78, PISO + 0.05, -GR), M, pe * 0.8, "tedc"); o.caixa(Vector3(-0.64, PISO + 1.22, f0), Vector3(0.64, tp, -GR + 0.02), M, pe, "tedc"); _brasa(o, Vector3(0, PISO + 0.05, -GR - 0.32), 0.9, leve); return
	var rt := _altura_telhado(p, (ld[0] as Transform3D) * Vector3(x, 0, -GR - 0.28)); var alto: float = maxf(rt[0] + 1.1, rt[1] + 0.45)
	o.caixa(Vector3(-0.46, tp - 0.05, f0 - 0.06), Vector3(0.46, alto, -GR + 0.08), M, pe, "fted"); o.caixa(Vector3(-0.56, alto, f0 - 0.16), Vector3(0.56, alto + 0.2, -GR + 0.18), M, pe * 0.92, "ftedcb")
	for s in [-0.22, 0.22]: o.cilindro(Vector3(s, alto + 0.2, -GR - 0.24), 0.15, 0.13, 0.36, R, Color(0.62, 0.32, 0.22), 8, true, -1); o.cilindro(Vector3(s, alto + 0.565, -GR - 0.24), 0.10, 0.10, 0.002, R, Color(0.01, 0.01, 0.01), 8)
static func _brasa(o: Obra, c: Vector3, t: float, leve: bool) -> void:      # lenha e labaredas que brilham (UV2.y = 4)
	for s in [-0.15, 0.13]: o.viga(c + Vector3(-0.28, 0.07, s) * t, c + Vector3(0.28, 0.09, -s * 0.5) * t, 0.11 * t, 0.11 * t, T, Color(0.25, 0.16, 0.10))
	for i in (2 if leve else 5): var a := i * 1.256; var q := c + Vector3(cos(a) * 0.14, 0.08, sin(a) * 0.07) * t; var hh := (0.34 + 0.16 * sin(i * 2.3)) * t; for g in 2: var d := Vector3(0.11, 0, 0).rotated(Vector3.UP, a + g * PI / 2) * t; o.chama(q - d, q + d, q + Vector3(0, hh, 0))
# [altura do telhado neste ponto, altura da cumeeira]
static func _agua_de(p: Dictionary) -> Array:      # [meia largura, altura, meio comprimento, a cumeeira corre em x?]
	var ret: Rect2 = p.ret; var s: float = p.sai if p.an > 1 else 0.0; var w := ret.size.x + s * 2; var l := ret.size.y + s * 2; var vira = w > l * 1.15 and not p.e in ["gotica", "barroca", "templo"]; var a := (l if vira else w) / 2; var hp := (a if a < 5.0 else 5.0 + (a - 5.0) * 0.5) * ({"gotica": 1.35, "templo": 0.42, "barroca": 0.72, "renasc": 0.46, "nobre": 0.85, "celeiro": 1.05}.get(p.e, 0.98) as float); return [a, hp, (w if vira else l) / 2, vira]
static func _altura_telhado(p: Dictionary, v: Vector3) -> Array:
	var q := _agua_de(p); var y: float = p.topo; if p.e == "castelo" or p.red: return [y + 1.0, y + 1.0]
	var c: Vector2 = p.ret.get_center(); var u := absf(v.z - c.y) if q[3] else absf(v.x - c.x); var d := absf(v.x - c.x) if q[3] else absf(v.z - c.y); var hh: float = q[1] * (1.0 - u / q[0]); if p.e in ["nobre", "renasc"]: hh = minf(hh, q[1] * (q[2] - d) / q[0])
	return [y + maxf(0.0, hh), y + q[1]]

# ---------------------------------------------------------------- Telhados
static func _telhado(o: Obra, h: Dictionary, p: Dictionary, b0: Transform3D, cor: Color, tc: Color, ac: float, leve: bool) -> void:
	var e: String = p.e; var y: float = p.topo; var ret: Rect2 = p.ret; var c := Vector3(ret.get_center().x, 0, ret.get_center().y); o.t = b0
	if e == "castelo": _castelo(o, h, p, b0, cor, tc, leve); return
	if p.red: _cone(o, h, p, b0, cor, tc, leve); return
	var q := _agua_de(p); var a: float = q[0]; var hp: float = q[1]; var cp: float = q[2]; var b1 := b0 * Transform3D(Basis(Vector3.UP, PI / 2 if q[3] else 0.0), c); o.t = b1; var bo := 0.5; var inc := hp / a; var up := Vector3(0, 0.16, 0); var cam := M if e in ["gotica", "templo", "pedra"] else T if e in ["tabua", "celeiro"] else R; var mad := MAD
	match e:
		"nobre", "renasc":      # quatro águas: beirais retos em toda a volta
			var ye := y - bo * inc; var cm := maxf(0.05, cp - a); var q0 := [Vector3(-a - bo, ye, cp + bo), Vector3(a + bo, ye, cp + bo), Vector3(a + bo, ye, -cp - bo), Vector3(-a - bo, ye, -cp - bo)]; var c0 := Vector3(0, y + hp, cm); var c1 := Vector3(0, y + hp, -cm)
			o.placa([q0[0], q0[1], c0], up, TE, tc, T, mad); o.placa([q0[2], q0[3], c1], up, TE, tc, T, mad); o.placa([q0[1], q0[2], c1, c0], up, TE, tc, T, mad); o.placa([q0[3], q0[0], c0, c1], up, TE, tc, T, mad)
			o.caixa(Vector3(-0.13, y + hp + 0.02, -cm - 0.1), Vector3(0.13, y + hp + 0.28, cm + 0.1), TE, tc * 0.8); if leve or e == "renasc": return
			for s in [-1.0, 1.0]: for k in maxi(1, int(cm * 2.0 / 4.0)): _lucarna(o, b1, s, (k - (maxi(1, int(cm * 2.0 / 4.0)) - 1) / 2.0) * 3.6, a, y, inc, tc, cor, ac)
			return
		"celeiro":      # quebrado ao meio: cabe o feno em cima
			var q1 := Vector2(a * 0.66, hp * 0.66)
			for s in [1.0, -1.0]:
				var b2 := b1 * Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3.ZERO); o.t = b2; var i2 := q1.y / (a - q1.x); o.placa([Vector3(a + bo * 0.6, y - bo * 0.6 * i2, cp + bo), Vector3(a + bo * 0.6, y - bo * 0.6 * i2, -cp - bo), Vector3(q1.x, y + q1.y, -cp - bo), Vector3(q1.x, y + q1.y, cp + bo)], Vector3(0.10, 0.13, 0), TE, tc, T, mad); o.placa([Vector3(q1.x, y + q1.y, cp + bo), Vector3(q1.x, y + q1.y, -cp - bo), Vector3(0, y + hp, -cp - bo), Vector3(0, y + hp, cp + bo)], up, TE, tc, T, mad)
				o.quad(Vector3(-a, y, cp), Vector3(a, y, cp), Vector3(q1.x, y + q1.y, cp), Vector3(-q1.x, y + q1.y, cp), T, cor, 0.0, Vector2(-a, -y - q1.y), Vector2(a * 2, q1.y)); o.tri(Vector3(-q1.x, y + q1.y, cp), Vector3(q1.x, y + q1.y, cp), Vector3(0, y + hp, cp), T, cor)
				o.caixa(Vector3(-0.7, y + 0.35, cp - 0.05), Vector3(0.7, y + 1.75, cp + 0.06), T, cor * 1.25, "fedcb"); o.viga(Vector3(-0.6, y + 0.45, cp + 0.06), Vector3(0.6, y + 1.65, cp + 0.06), 0.12, 0.06, T, Color(0.8, 0.76, 0.68)); o.viga(Vector3(0, y + hp - 0.25, cp - 0.1), Vector3(0, y + hp - 0.25, cp + 1.3), 0.14, 0.18, T, mad)
			o.t = b1; o.caixa(Vector3(-0.13, y + hp + 0.02, -cp - bo), Vector3(0.13, y + hp + 0.25, cp + bo), TE, tc * 0.8); return
	# duas águas. No templo o telhado cobre também as colunas
	var ce := cp; var dz := 0.0; if e == "templo": a = h.w / 2; hp = a * 0.42; inc = hp / a; ce = h.l / 2; dz = -c.z; o.t = b0; b1 = b0; y += 0.55; bo = 0.35
	for s in [1.0, -1.0]:
		o.t = b1 * Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3.ZERO); var be := 0.12 if e == "gotica" else -0.1 if e == "barroca" else bo; o.placa([Vector3(a + bo, y - bo * inc, ce + be), Vector3(a + bo, y - bo * inc, -ce - be), Vector3(0, y + hp, -ce - be), Vector3(0, y + hp, ce + be)], up, TE, tc, T if e != "templo" else R, mad if e != "templo" else cor)
		if e == "templo": o.tri(Vector3(-a, y, ce - 0.1), Vector3(a, y, ce - 0.1), Vector3(0, y + hp, ce - 0.1), R, cor); o.viga(Vector3(-a - bo, y - bo * inc + 0.05, ce + 0.05), Vector3(0.05, y + hp + 0.05, ce + 0.05), 0.5, 0.24, R, cor * 1.05); o.viga(Vector3(a + bo, y - bo * inc + 0.05, ce + 0.05), Vector3(-0.05, y + hp + 0.05, ce + 0.05), 0.5, 0.24, R, cor * 1.05); o.cilindro_z(Vector3(0, y + hp * 0.38, ce - 0.1), 0.42, 0.14, R, cor * 0.9, 16); continue
		o.tri(Vector3(-a, y, cp), Vector3(a, y, cp), Vector3(0, y + hp, cp), cam, cor)
		if e == "gotica":      # rosácea
			if s > 0 or q[3]: o.cilindro_z(Vector3(0, y + 0.2, cp - 0.02), 1.15, 0.16, M, cor * 1.05, 20); for g in 10: var r0 := TAU * g / 10; var r1 := TAU * (g + 1) / 10; var vc := Color(Obra.VITRAL[g % 5]).srgb_to_linear() * 1.7; vc.a = ac; o.vitral_tri(Vector3(0, y + 0.2, cp + 0.15), Vector3(cos(r0) * 0.92, y + 0.2 + sin(r0) * 0.92, cp + 0.15), Vector3(cos(r1) * 0.92, y + 0.2 + sin(r1) * 0.92, cp + 0.15), vc)
			o.viga(Vector3(-a - 0.1, y - 0.1, cp + 0.02), Vector3(0, y + hp + 0.14, cp + 0.02), 0.3, 0.3, M, cor * 1.02); o.viga(Vector3(a + 0.1, y - 0.1, cp + 0.02), Vector3(0, y + hp + 0.14, cp + 0.02), 0.3, 0.3, M, cor * 1.02); continue
		if a > 2.6 and e != "barroca": o._vidro(-0.42, 0.42, y + 0.55, y + 1.5, cp + 0.02, Color(0.95, 0.72, 0.36, ac), false); for f in [[-0.52, 0.45, -0.42, 1.6], [0.42, 0.45, 0.52, 1.6], [-0.42, 1.5, 0.42, 1.6], [-0.42, 0.45, 0.42, 0.55]]: o.caixa(Vector3(f[0], y + f[1], cp - 0.02), Vector3(f[2], y + f[3], cp + 0.07), T, mad, "ftedcb")
		if leve or e == "barroca": continue
		if cam != M:      # empena com pendural e pernas
			o.caixa(Vector3(-0.09, y + (1.6 if a > 2.6 else 0.05), cp - 0.06), Vector3(0.09, y + hp - 0.12, cp + 0.06), T, mad, "fed")
			if e == "enxaimel" and a > 2.9: for m in [-1.0, 1.0]: o.viga(Vector3(m * a * 0.72, y + 0.04, cp + 0.015), Vector3(m * a * 0.28, y + hp * 0.66, cp + 0.015), 0.07, 0.15, T, mad)
		for m in [-1.0, 1.0]: o.viga(Vector3(m * (a + bo), y - bo * inc + 0.05, cp + bo + 0.02), Vector3(0, y + hp + 0.05, cp + bo + 0.02), 0.05, 0.26, T, mad * 1.1)      # testeira
	o.t = b1; var be2 := ce + (0.12 if e == "gotica" else -0.1 if e == "barroca" else bo); o.caixa(Vector3(-0.14, y + hp + 0.02, -be2), Vector3(0.14, y + hp + 0.28, be2), TE if e != "templo" else R, tc * 0.8 if e != "templo" else cor)
	if e == "templo": o.t = b0; _colunas(o, h, p, cor, leve)
	elif e == "barroca": _frente_barroca(o, h, p, b0, cor, tc, ac, leve)
	elif e == "gotica": _campanario(o, h, p, b0, cor, tc, ac)
# Janela no telhado, com telhadinho próprio.
static func _lucarna(o: Obra, b1: Transform3D, s: float, z: float, a: float, y: float, inc: float, tc: Color, cor: Color, ac: float) -> void:
	o.t = b1 * Transform3D(Basis(Vector3.UP, PI / 2 if s > 0 else -PI / 2), Vector3(0, 0, z)); var f := a - 0.9; var yb := y + 0.9 * inc; var yt := yb + 1.15; var fd := maxf(0.0, a - (yt + 0.62 - y) / inc)
	o.caixa(Vector3(-0.62, yb - 0.1, fd), Vector3(0.62, yt, f), R, cor, "fed"); o.tri(Vector3(-0.62, yt, f), Vector3(0.62, yt, f), Vector3(0, yt + 0.62, f), R, cor); o._vidro(-0.36, 0.36, yb + 0.25, yt - 0.02, f + 0.02, Color(0.95, 0.72, 0.36, ac), false)
	for q in [[-0.46, yb + 0.16, -0.36, yt + 0.06], [0.36, yb + 0.16, 0.46, yt + 0.06], [-0.36, yt - 0.02, 0.36, yt + 0.06], [-0.36, yb + 0.16, 0.36, yb + 0.25]]: o.caixa(Vector3(q[0], q[1], f - 0.02), Vector3(q[2], q[3], f + 0.07), T, MAD, "ftedcb")
	o.placa([Vector3(0.8, yt - 0.18, f + 0.22), Vector3(0.8, yt - 0.18, fd), Vector3(0, yt + 0.62, fd), Vector3(0, yt + 0.62, f + 0.22)], Vector3(0, 0.10, 0), TE, tc, T, MAD); o.placa([Vector3(-0.8, yt - 0.18, fd), Vector3(-0.8, yt - 0.18, f + 0.22), Vector3(0, yt + 0.62, f + 0.22), Vector3(0, yt + 0.62, fd)], Vector3(0, 0.10, 0), TE, tc, T, MAD)
static func _colunas(o: Obra, h: Dictionary, p: Dictionary, cor: Color, leve: bool) -> void:
	var w: float = h.w / 2 - 0.5; var l: float = h.l / 2 - 0.5; var alto: float = p.topo; var lad := 8 if leve else 12; var ps := []; var nf := maxi(3, roundi(w * 2 / 2.2)); var nl := maxi(3, roundi(l * 2 / 2.4)); var volta: bool = h.w >= 9.0
	for i in nf + 1: var x := lerpf(-w, w, float(i) / nf); if nf % 2 == 0 and i == nf / 2: continue
	else: ps.append(Vector3(x, 0, l)); if volta: ps.append(Vector3(x, 0, -l))
	for i in range(1, nl): var z := lerpf(-l, l, float(i) / nl); if volta: ps.append(Vector3(w, 0, z)); ps.append(Vector3(-w, 0, z))
	for c in ps: o.caixa(c + Vector3(-0.42, PISO - 0.02, -0.42), c + Vector3(0.42, PISO + 0.14, 0.42), R, cor * 0.95); o.cilindro(c + Vector3(0, PISO + 0.14, 0), 0.38, 0.33, 0.14, R, cor, lad, false); o.cilindro(c + Vector3(0, PISO + 0.26, 0), 0.31, 0.26, alto - PISO - 0.66, R, cor, lad, false); o.cilindro(c + Vector3(0, alto - 0.42, 0), 0.26, 0.42, 0.24, R, cor, lad, false); o.caixa(c + Vector3(-0.45, alto - 0.18, -0.45), c + Vector3(0.45, alto, 0.45), R, cor, "ftedcb")
	if h.get("corte", 0) > 0: return
	var w2: float = h.w / 2; var l2: float = h.l / 2; for q in [[Vector3(-w2, alto, l2 - 1.0), Vector3(w2, alto + 0.55, l2)], [Vector3(-w2, alto, -l2), Vector3(w2, alto + 0.55, -l2 + 1.0)], [Vector3(-w2, alto, -l2 + 1.0), Vector3(-w2 + 1.0, alto + 0.55, l2 - 1.0)], [Vector3(w2 - 1.0, alto, -l2 + 1.0), Vector3(w2, alto + 0.55, l2 - 1.0)]]: o.caixa(q[0], q[1], R, cor * 0.97, "ftedb")      # o entablamento
	o.leque([Vector2(-w2 + 0.9, -l2 + 0.9), Vector2(w2 - 0.9, -l2 + 0.9), Vector2(w2 - 0.9, l2 - 0.9), Vector2(-w2 + 0.9, l2 - 0.9)], alto + 0.1, R, cor * 0.7, 0.0, false)
# Palácio renascentista: pedra embaixo, pilastras em cada andar, frontão em cima das janelas e cornija larga com dentes.
static func _renasc(o: Obra, p: Dictionary, k: int, i: int, m: float, y0: float, y1: float, furos: Array, cor: Color, leve: bool) -> void:
	var pe := Color(0.96, 0.91, 0.80); var fim: bool = k == p.an - 1; var s := 0.42 if fim else 0.14
	o.caixa(Vector3(-m - s * 0.5, y1 - (0.55 if fim else 0.30), -0.05), Vector3(m + s * 0.5, y1 - 0.14, s * 0.5), R, pe, "fbced"); o.caixa(Vector3(-m - s, y1 - 0.16, -0.05), Vector3(m + s, y1 + 0.03, s), R, pe * 1.05, "fbced"); if leve: return
	if fim: for j in int(m * 2.0 / 0.45): var x := -m + 0.22 + j * 0.45; o.caixa(Vector3(x - 0.09, y1 - 0.34, 0.20), Vector3(x + 0.09, y1 - 0.15, 0.37), R, pe, "fedb")
	if k == 0:      # as fiadas de pedra do térreo, com cantos reforçados
		for x in [-m, m]: for j in 7: var q := 0.46 if (j + i) % 2 == 0 else 0.30; o.caixa(Vector3(x - (q if x > 0 else 0.07), 0.2 + j * 0.47, -0.05), Vector3(x + (0.07 if x > 0 else q), 0.2 + j * 0.47 + 0.43, 0.07), M, Color(0.98, 0.95, 0.90), "ftedcb")
	else:
		var n: int = _vagas(-m, m * 2.0)[1]
		for j in n + 1:
			var x := clampf((j - n / 2.0) * Q, -m + 0.16, m - 0.16); if furos.any(func(f): return x > f[0] - 0.24 and x < f[1] + 0.24): continue
			o.caixa(Vector3(x - 0.15, y0 + 0.28, -0.02), Vector3(x + 0.15, y1 - 0.55, 0.07), R, pe, "fed"); o.caixa(Vector3(x - 0.20, y0 + 0.03, -0.02), Vector3(x + 0.20, y0 + 0.28, 0.10), R, pe, "fedc"); o.caixa(Vector3(x - 0.20, y1 - 0.72, -0.02), Vector3(x + 0.20, y1 - 0.52, 0.11), R, pe, "fedb")
	for f in furos:
		var a: float = f[0]; var b: float = f[1]; var t0: float = f[3]; var pr := pe if k > 0 else Color(1.0, 0.97, 0.92)
		for x in [a - 0.12, b]: o.caixa(Vector3(x, f[2], -0.02), Vector3(x + 0.12, t0 + 0.06, 0.06), R, pr, "fed")
		o.caixa(Vector3(a - 0.2, t0 + 0.04, -0.02), Vector3(b + 0.2, t0 + 0.16, 0.13), R, pr, "fedcb"); if f[4] == "r": o.caixa(Vector3(a - 0.2, f[2] - 0.14, -0.02), Vector3(b + 0.2, f[2], 0.16), R, pr, "fedcb")
		if k > 0: _frontao(o, (a + b) / 2, t0 + 0.16, (b - a) / 2 + 0.22, 0.30, 0.13, pr, (i + int(a * 2.0)) % 2 == 0)
# Frontão: o triângulo (ou o arco) de pedra em cima de janela e de porta.
static func _frontao(o: Obra, x: float, y: float, l: float, h: float, z: float, cor: Color, curvo: bool) -> void:
	var ps := [Vector2(-l, 0.0)]; if curvo: for g in range(1, 8): var a := PI * g / 8.0; ps.append(Vector2(-cos(a) * l, sin(a) * h))
	else: ps.append(Vector2(0, h))
	ps.append(Vector2(l, 0.0))
	for g in ps.size() - 1: var p0 := Vector3(x + ps[g].x, y + ps[g].y, 0); var p1 := Vector3(x + ps[g + 1].x, y + ps[g + 1].y, 0); var d := Vector3(0, 0, z); o.tri(p0 + d * 0.55, Vector3(x, y, z * 0.55), p1 + d * 0.55, R, cor * 0.92); o.quad(p0 + d, p1 + d, p1 - Vector3(0, 0, 0.02), p0 - Vector3(0, 0, 0.02), R, cor); var de := (p1 - p0).normalized().cross(Vector3(0, 0, 1)) * 0.07; o.quad(p0 + d + de, p1 + d + de, p1 + d, p0 + d, R, cor * 1.05)
# Igreja barroca: pilastras altas, janelas redondas em cima, fachada de curvas entre duas torres de cúpula.
static func _barroca(o: Obra, p: Dictionary, i: int, m: float, y1: float, furos: Array, cor: Color, leve: bool) -> void:
	var pe := Color(1.02, 0.98, 0.90); o.caixa(Vector3(-m - 0.16, y1 - 0.75, -0.05), Vector3(m + 0.16, y1 - 0.25, 0.14), R, pe, "fbced"); o.caixa(Vector3(-m - 0.34, y1 - 0.27, -0.05), Vector3(m + 0.34, y1 + 0.03, 0.34), R, pe * 1.04, "fbced"); if leve: return
	var n: int = _vagas(-m, m * 2.0)[1]
	for j in n + 1:
		var x := clampf((j - n / 2.0) * Q, -m + 0.25, m - 0.25); if furos.any(func(f): return x > f[0] - 0.32 and x < f[1] + 0.32): continue
		o.caixa(Vector3(x - 0.20, 0.9, -0.02), Vector3(x + 0.20, y1 - 1.1, 0.12), R, pe, "fed"); o.caixa(Vector3(x - 0.27, 0.0, -0.02), Vector3(x + 0.27, 0.9, 0.18), R, pe * 0.97, "fedc"); o.caixa(Vector3(x - 0.26, y1 - 1.1, -0.02), Vector3(x + 0.26, y1 - 0.9, 0.17), R, pe, "fedb"); o.caixa(Vector3(x - 0.31, y1 - 0.9, -0.02), Vector3(x + 0.31, y1 - 0.75, 0.21), R, OURO, "fedb")
	for f in furos:
		for x in [f[0] - 0.14, f[1]]: o.caixa(Vector3(x, f[2], -0.02), Vector3(x + 0.14, f[3] + 0.06, 0.09), R, pe, "fed")
		_frontao(o, (f[0] + f[1]) / 2, f[3] + 0.06, (f[1] - f[0]) / 2 + 0.3, 0.42, 0.18, pe, i % 2 == 1 or f[4] == "r")
const OURO := Color(0.82, 0.60, 0.22)
static func _alto_barroca(p: Dictionary) -> Array: var q := clampf(p.ret.size.x * 0.25, 1.8, 3.2); return [q, p.topo + _agua_de(p)[1] * 0.75]
static func _frente_barroca(o: Obra, h: Dictionary, p: Dictionary, b0: Transform3D, cor: Color, tc: Color, ac: float, leve: bool) -> void:
	var ret: Rect2 = p.ret; var pe := Color(1.02, 0.98, 0.90); var y: float = p.topo; var hp: float = _agua_de(p)[1]; var q: float = _alto_barroca(p)[0]; var alto: float = _alto_barroca(p)[1]; var c := Vector3(ret.get_center().x, 0, ret.end.y); var e := q / 2; var fundo: float = h.get("fundo", 1.2)
	o.t = b0 * Transform3D(Basis.IDENTITY, c); var meia := ret.size.x / 2 - q * 0.62; var hf := hp + 1.1; var nn := 8 if leve else 18; var ps := []      # o contorno da fachada: uma onda que entra e depois fecha em arco
	for g in nn + 1: var u := float(g) / nn; var lx: float = meia * (lerpf(1.0, 0.56, smoothstep(0.0, 1.0, u / 0.55)) if u < 0.55 else 0.56 * sqrt(maxf(0.0, 1.0 - pow((u - 0.55) / 0.45, 2.0)))); ps.append(Vector2(lx, y + hf * u))
	for g in nn:
		var a: Vector2 = ps[g]; var b: Vector2 = ps[g + 1]; var z := 0.16; var tr := -0.35
		o.quad(Vector3(-a.x, a.y, z), Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(-b.x, b.y, z), R, cor, 0.0, Vector2(-a.x, -b.y), Vector2(a.x * 2.0, b.y - a.y)); o.quad(Vector3(a.x, a.y, tr), Vector3(-a.x, a.y, tr), Vector3(-b.x, b.y, tr), Vector3(b.x, b.y, tr), R, cor * 0.9)
		for s in [1.0, -1.0]:      # o friso claro que acompanha a curva
			var l0 := Vector3(s * a.x, a.y, 0); var l1 := Vector3(s * b.x, b.y, 0); var fz := Vector3(0, 0, z + 0.14); var tz := Vector3(0, 0, tr - 0.05); var de := Vector3(-s * 0.16 * minf(1.0, a.x), -0.05, 0)
			if s > 0.0: o.quad(l0 + fz, l0 + tz, l1 + tz, l1 + fz, R, pe); o.quad(l0 + fz + de, l0 + fz, l1 + fz, l1 + fz + de, R, pe)
			else: o.quad(l0 + tz, l0 + fz, l1 + fz, l1 + tz, R, pe); o.quad(l0 + fz, l0 + fz + de, l1 + fz + de, l1 + fz, R, pe)
	o.cilindro_z(Vector3(0, y + hf * 0.42, 0.12), 0.95, 0.16, R, pe, 20); o._disco_luz(Vector3(0, y + hf * 0.42, 0.285), 0.74, Color(0.95, 0.72, 0.36, ac)); o.caixa(Vector3(-0.07, y + hf, -0.07), Vector3(0.07, y + hf + 1.3, 0.07), R, OURO, "ftedc"); o.caixa(Vector3(-0.38, y + hf + 0.75, -0.06), Vector3(0.38, y + hf + 0.89, 0.06), R, OURO, "ftedcb")
	for s in [-1.0, 1.0]:
		var ct := b0 * Transform3D(Basis.IDENTITY, c + Vector3(s * (ret.size.x / 2 - q * 0.30), 0, -e + 0.5)); var sino := 2.9; o.t = ct
		o.caixa(Vector3(-e - 0.15, -fundo, -e - 0.15), Vector3(e + 0.15, 0.9, e + 0.15), M, pe * 0.85, "ftedc"); o.caixa(Vector3(-e, 0.9, -e), Vector3(e, alto - sino, e), R, cor, "fted")
		for k in 4:
			o.t = ct * Transform3D(Basis(Vector3.UP, PI / 2 * k), Vector3.ZERO).translated_local(Vector3(0, 0, e)); o.parede(-e, e, alto - sino, alto, 0.25, [[-e * 0.5, e * 0.5, alto - sino + 0.4, alto - 0.45, "a"]], R, cor, cor * 0.8, cor, false, 1.0, 0.25)
			for x in [-e + 0.16, e - 0.16]: o.caixa(Vector3(x - 0.16, 0.9, -0.02), Vector3(x + 0.16, alto - 0.3, 0.09), R, pe, "fed")
			for yy in [[y - 0.27, 0.30, 0.24], [alto - sino, 0.24, 0.16], [alto - 0.14, 0.28, 0.30]]: o.caixa(Vector3(-e - yy[2], yy[0], -0.1), Vector3(e + yy[2], yy[0] + yy[1], yy[2]), R, pe, "ftbcd")
			if not leve: o._vidro(-0.3, 0.3, y * 0.42, y * 0.42 + 1.7, 0.02, Color(0.95, 0.72, 0.36, ac), false); _frontao(o, 0.0, y * 0.42 + 1.75, 0.5, 0.3, 0.14, pe, true)
		o.t = ct; o.leque([Vector2(-e, -e), Vector2(e, -e), Vector2(e, e), Vector2(-e, e)], alto - sino + 0.02, L, cor, 0.0, true); o.cilindro(Vector3(0, alto - 1.7, 0), 0.5, 0.28, 0.6, R, Color(0.72, 0.50, 0.16), 10)
		o.leque([Vector2(-e - 0.3, -e - 0.3), Vector2(e + 0.3, -e - 0.3), Vector2(e + 0.3, e + 0.3), Vector2(-e - 0.3, e + 0.3)], alto + 0.14, R, pe, 0.0, true)
		_cupula(o, Vector3(0, alto + 0.14, 0), e * 1.12, tc, leve)
# Cúpula em bulbo, girada em volta do eixo, com lanternim e cruz. O perfil vai em raio e altura, contados no raio da base.
static func _cupula(o: Obra, p: Vector3, r: float, tc: Color, leve: bool) -> void:
	var pf := [[0.86, 0.0], [1.0, 0.18], [1.04, 0.40], [0.96, 0.68], [0.76, 0.94], [0.50, 1.14], [0.32, 1.30], [0.26, 1.44]]; var n := 10 if leve else 20; var g := []
	for x in pf: g.append(range(n).map(func(i): var a: float = TAU * i / n; return p + Vector3(cos(a) * x[0] * r, x[1] * r, sin(a) * x[0] * r)))
	o.aneis(g, func(_m, _n): return [TE, tc, 0.0]); var t := p + Vector3(0, 1.42 * r, 0); o.cilindro(t, 0.30 * r, 0.26 * r, 0.42 * r, R, Color(1.0, 0.96, 0.88), n, false); o.cilindro(t + Vector3(0, 0.42 * r, 0), 0.38 * r, 0.02, 0.42 * r, TE, tc, n, false)
	o.cilindro(t + Vector3(0, 0.80 * r, 0), 0.04, 0.03, 0.85, R, OURO, 6); o.caixa(t + Vector3(-0.26, 0.80 * r + 0.48, -0.04), t + Vector3(0.26, 0.80 * r + 0.58, 0.04), R, OURO, "ftedcb")
static func _campanario(o: Obra, h: Dictionary, p: Dictionary, b0: Transform3D, cor: Color, tc: Color, ac: float) -> void:      # torre do sino, quadrada, ao lado da fachada
	var ret: Rect2 = p.ret; var q := clampf(ret.size.x * 0.24, 1.5, 2.6); var s := 1.0 if _dado(h, 2) % 2 == 0 else -1.0; var cz := ret.end.y - q * 0.55; var c := Vector3(ret.get_center().x + s * (ret.size.x / 2 - q * 0.25), 0, cz); var alto: float = p.topo + _agua_de(p)[1] + 1.2; var e := q / 2; o.t = b0 * Transform3D(Basis.IDENTITY, c)
	var fundo: float = h.get("fundo", 1.2); o.caixa(Vector3(-e - 0.15, -fundo, -e - 0.15), Vector3(e + 0.15, 0.7, e + 0.15), M, cor * 0.88, "ftedc"); o.caixa(Vector3(-e, 0.7, -e), Vector3(e, alto - 2.6, e), M, cor, "fted")
	for k in 4:      # o sino fica atrás de quatro arcos
		o.t = b0 * Transform3D(Basis.IDENTITY, c) * Transform3D(Basis(Vector3.UP, PI / 2 * k), Vector3.ZERO).translated_local(Vector3(0, 0, e)); o.parede(-e, e, alto - 2.6, alto, 0.25, [[-e * 0.52, e * 0.52, alto - 2.2, alto - 0.4, "a"]], M, cor, cor * 0.8, cor, false, 1.0, 0.25)
		o.caixa(Vector3(-e - 0.12, alto - 0.12, -0.1), Vector3(e + 0.12, alto + 0.12, 0.12), M, cor * 0.95, "ftbcd"); o.caixa(Vector3(-e - 0.05, alto - 2.75, -0.1), Vector3(e + 0.05, alto - 2.55, 0.08), M, cor * 0.95, "fbcd"); o._vidro(-0.28, 0.28, alto * 0.45, alto * 0.45 + 1.4, 0.02, Color(0.5, 0.6, 1.0, ac), false)
	o.t = b0 * Transform3D(Basis.IDENTITY, c); o.leque([Vector2(-e, -e), Vector2(e, -e), Vector2(e, e), Vector2(-e, e)], alto - 2.58, L, cor, 0.0, true); o.cilindro(Vector3(0, alto - 1.5, 0), 0.42, 0.24, 0.5, R, Color(0.72, 0.50, 0.16), 10); o.cilindro(Vector3(0, alto - 1.02, 0), 0.05, 0.05, 1.1, T, MAD, 6)
	var ag := Vector3(0, alto + q * 2.1, 0); var bb := e + 0.25; var q4 := [Vector3(-bb, alto + 0.1, bb), Vector3(bb, alto + 0.1, bb), Vector3(bb, alto + 0.1, -bb), Vector3(-bb, alto + 0.1, -bb)]
	for k in 4: o.placa([q4[k], q4[(k + 1) % 4], ag], Vector3(0, 0.1, 0), TE, tc, T, MAD)
	o.caixa(ag + Vector3(-0.05, 0.05, -0.05), ag + Vector3(0.05, 0.9, 0.05), R, Color(0.75, 0.56, 0.2)); o.caixa(ag + Vector3(-0.28, 0.5, -0.05), ag + Vector3(0.28, 0.6, 0.05), R, Color(0.75, 0.56, 0.2), "ftedcb")
static func _castelo(o: Obra, h: Dictionary, p: Dictionary, b0: Transform3D, cor: Color, tc: Color, leve: bool) -> void:      # terraço com ameias, torres nos cantos e a torre do meio
	var w: float = p.ret.size.x; var l: float = p.ret.size.y; var y: float = p.topo; var fundo: float = h.get("fundo", 1.2); o.t = b0; o.leque([Vector2(-w / 2, -l / 2), Vector2(w / 2, -l / 2), Vector2(w / 2, l / 2), Vector2(-w / 2, l / 2)], y, L, Color(0.9, 0.9, 0.9), 1.0, true, Vector2(h.x, h.z))
	for k in 4: var comp := w if k % 2 == 0 else l; var fd := l if k % 2 == 0 else w; o.t = b0 * Transform3D(Basis(Vector3.UP, PI / 2 * k), Vector3(0, y, 0)).translated_local(Vector3(0, 0, fd / 2)); o.ameias(-comp / 2, comp / 2, 0.5, M, cor)
	o.t = b0; var tem_ponta := _dado(h, 3) % 2 == 0
	for q in [[-1, -1], [1, -1], [-1, 1], [1, 1]]: o.torre(Vector3(q[0] * w / 2, -maxf(1.0, fundo), q[1] * l / 2), 2.9, y + 5.0 + maxf(1.0, fundo), cor, tc, tem_ponta and q[1] < 0)
	o.torre(Vector3(0, y - 1.0, -l * 0.2), minf(w, l) * 0.2, 9.0, cor, tc); if leve: return
	for s in [-1.0, 1.0]:      # estandartes na fachada
		var x: float = s * w * 0.22; o.t = b0 * Transform3D(Basis.IDENTITY, Vector3(x, 0, l / 2)); o.viga(Vector3(-0.8, y - 1.2, 0.22), Vector3(0.8, y - 1.2, 0.22), 0.08, 0.08, T, MAD); o.quad(Vector3(-0.65, y - 5.0, 0.2), Vector3(0.65, y - 5.0, 0.2), Vector3(0.65, y - 1.2, 0.2), Vector3(-0.65, y - 1.2, 0.2), R, tc * 0.5, 3.0); o.quad(Vector3(-0.22, y - 3.6, 0.215), Vector3(0.22, y - 3.6, 0.215), Vector3(0.22, y - 2.2, 0.215), Vector3(-0.22, y - 2.2, 0.215), R, Color(0.85, 0.66, 0.25), 3.0)
static func _cone(o: Obra, h: Dictionary, p: Dictionary, b0: Transform3D, cor: Color, tc: Color, leve: bool) -> void:
	var r: float = p.ret.size.x / 2 / cos(PI / GOMOS); var y: float = p.topo; var c := Vector3(p.ret.get_center().x, 0, p.ret.get_center().y); var gira := Basis(Vector3.UP, PI / GOMOS); o.t = b0 * Transform3D(gira, c)
	if p.e == "torre":
		o.cilindro(Vector3(0, y - 0.7, 0), r, r + 0.45, 0.6, M, cor * 0.92, GOMOS, false); o.cilindro(Vector3(0, y - 0.1, 0), r + 0.45, r + 0.45, 1.5, M, cor, GOMOS, false); o.cilindro(Vector3(0, y + 1.25, 0), r + 0.5, r + 0.5, 0.2, M, cor * 0.9, GOMOS, true)
		for g in (4 if leve else 8): o.t = b0 * Transform3D(Basis(Vector3.UP, TAU * g / 8.0 if not leve else TAU * g / 4.0), c).translated_local(Vector3(0, 0, r + 0.455)); o._vidro(-0.22, 0.22, y + 0.15, y + 1.0, 0.0, Color(0.62, 0.42, 1.0, 1.0), false)
		o.t = b0 * Transform3D(gira, c); var q := r + 1.0; o.leque(range(GOMOS).map(func(g): return Vector2.from_angle(TAU * g / GOMOS) * q), y + 1.42, T, MAD, 0.0, false); o.cilindro(Vector3(0, y + 1.42, 0), q, r * 0.62, r * 1.0, TE, tc, GOMOS, false); o.cilindro(Vector3(0, y + 1.42 + r, 0), r * 0.62, 0.02, r * 2.1, TE, tc, GOMOS, false); o.cilindro(Vector3(0, y + 1.3 + r * 3.1, 0), 0.05, 0.03, 0.9, R, Color(0.8, 0.6, 0.2), 6); o.cilindro(Vector3(0, y + 1.9 + r * 3.1, 0), 0.02, 0.17, 0.17, R, Color(0.5, 0.4, 1.0), 8); o.cilindro(Vector3(0, y + 2.07 + r * 3.1, 0), 0.17, 0.02, 0.17, R, Color(0.5, 0.4, 1.0), 8); return
	# moinho: chapéu que gira e quatro pás de grade com pano
	var q2 := r + 0.45; o.leque(range(GOMOS).map(func(g): return Vector2.from_angle(TAU * g / GOMOS) * q2), y - 0.05, T, MAD, 0.0, false); o.cilindro(Vector3(0, y - 0.05, 0), q2, q2, 0.18, T, MAD, GOMOS, false); o.cilindro(Vector3(0, y + 0.12, 0), q2, r * 0.55, r * 0.5, TE, tc, GOMOS, false); o.cilindro(Vector3(0, y + 0.12 + r * 0.5, 0), r * 0.55, 0.02, r * 0.3, TE, tc, GOMOS, false)
	o.t = b0 * Transform3D(Basis.IDENTITY, c); var cubo := Vector3(0, y + 0.45, r + 0.75); o.viga(Vector3(0, y + 0.45, 0), cubo + Vector3(0, 0, 0.35), 0.28, 0.28, T, MAD); var pa := minf(r + 3.4, y - 2.2); var b2 := o.t
	for k in 4:
		o.t = b2 * Transform3D(Basis(Vector3.BACK, PI / 2 * k + 0.4), cubo); o.viga(Vector3.ZERO, Vector3(0, pa, 0), 0.13, 0.13, T, MAD * 1.2); var n := 4 if leve else 9
		for i in n: var yy := lerpf(pa * 0.24, pa - 0.1, float(i) / (n - 1)); o.caixa(Vector3(0.0, yy - 0.03, -0.03), Vector3(1.0, yy + 0.03, 0.03), T, MAD * 1.3, "ftcbd")
		for x in [0.5, 1.0]: o.caixa(Vector3(x - 0.03, pa * 0.22, -0.035), Vector3(x + 0.03, pa, 0.035), T, MAD * 1.3, "fted")
		var a := Vector3(0.05, pa * 0.26, 0.045); var d := Vector3(0.95, pa - 0.15, 0.045); var pn := Color(0.88, 0.84, 0.74); o.quad(a, Vector3(d.x, a.y, a.z), d, Vector3(a.x, d.y, a.z), R, pn, 3.0); o.quad(Vector3(d.x, a.y, -a.z), Vector3(a.x, a.y, -a.z), Vector3(a.x, d.y, -a.z), Vector3(d.x, d.y, -a.z), R, pn * 0.85, 3.0)
	o.t = b2; o.cilindro_z(cubo + Vector3(0, 0, 0.1), 0.26, 0.3, T, MAD, 10)

# ---------------------------------------------------------------- Prédios prontos, como peças ("pronto:p_*")
# nome, frente, fundo, andares, uso, estilo, cor, telhado, corte
const PRONTAS := {"enxaimel": ["Casa de enxaimel", 9.0, 10.5, 2, "casa", "enxaimel", "e8dcc0", "a8553a", 0], "pedra": ["Casa de pedra", 7.5, 9.0, 1, "casa", "pedra", "d8d4cc", "5c5f6c", 0], "tabuas": ["Cabana de tábuas", 7.5, 7.5, 1, "casa", "tabua", "b89060", "6e4a3c", 0], "nobre": ["Casa nobre", 13.5, 10.5, 2, "salao", "nobre", "f0e8d8", "5c5f6c", 0], "estalagem": ["Estalagem", 13.5, 12.0, 2, "estalagem", "enxaimel", "dccbaa", "8c4630", 0], "celeiro": ["Celeiro", 9.0, 12.0, 1, "estabulo", "celeiro", "b8a890", "6e4a3c", 0],
	"moinho": ["Moinho", 7.5, 7.5, 3, "casa", "moinho", "f0e8d8", "7a5a44", 0], "torre_mago": ["Torre de mago", 7.5, 7.5, 4, "casa", "torre", "c8c2d6", "4e4a7a", 0], "capela": ["Capela gótica", 9.0, 15.0, 1, "capela", "gotica", "d8d4cc", "46566a", 0], "templo2": ["Templo de colunas", 12.0, 16.5, 1, "templo", "templo", "f0ece4", "a8553a", 0], "ferraria": ["Ferraria", 9.0, 9.0, 1, "ferraria", "pedra", "c8bda8", "5a4a40", 0], "castelo": ["Castelo", 24.0, 27.0, 2, "castelo", "castelo", "c8c2b6", "5c5f6c", 0],
	"palacio": ["Palácio renascentista", 18.0, 15.0, 3, "salao", "renasc", "ead6b0", "a8553a", 0], "barroca": ["Igreja barroca", 13.5, 21.0, 1, "capela", "barroca", "ecd9a8", "5f9a86", 0]}
const ANTIGAS := {"casa": [7.5, 9.0, 1, "casa", "d8c8a8", "8a4a30", 0], "casa_aberta": [7.5, 9.0, 1, "casa", "d8c8a8", "8a4a30", 1], "sobrado": [9.0, 10.5, 2, "loja", "c8b898", "5a4a40", 0], "taverna": [13.5, 10.5, 1, "taverna", "d0b890", "70402a", 1], "templo": [9.0, 13.5, 1, "templo", "d8d4cc", "46566a", 0]}
static func ficha(n: String) -> Dictionary:
	var x: Array = PRONTAS.get(n, []); var q := 1 if not x.is_empty() else 0; if x.is_empty(): x = ANTIGAS.get(n, []); if x.is_empty(): return {}
	var h := {"x": 0.0, "z": 0.0, "g": 0.0, "w": x[q], "l": x[q + 1], "an": x[q + 2], "uso": x[q + 3], "fundo": 0.12, "desce": 0.0}
	if q == 1: h.estilo = x[5]; h.cor = x[6]; h.teto = x[7]; h.corte = x[8]
	else: h.estilo = "gotica" if n == "templo" else "enxaimel"; h.cor = x[4]; h.teto = x[5]; h.corte = x[6]
	return h
static func alto_de(p: Dictionary) -> float:
	match p.e:
		"castelo": return p.topo + 8.0
		"torre": return p.topo + 1.3 + p.ret.size.x * 1.6
		"moinho": return p.topo + 0.12 + p.ret.size.x * 0.42
		"barroca": return _alto_barroca(p)[1] + 0.14 + _alto_barroca(p)[0] * 0.56 * 2.22 + 0.85
		"gotica": return p.topo + _agua_de(p)[1] + 6.0
	return p.topo + _agua_de(p)[1] + 0.9
static func itens() -> Array:
	var l := []
	for n in PRONTAS: var h := ficha(n); var p := planta_de(h); var i := Montar.item("pronto:p_" + n, PRONTAS[n][0], "obra", [-h.w / 2, 0.0, -h.l / 2, h.w, alto_de(p), h.l], true, {"tipo": "predio", "w": h.w / Q, "l": h.l / Q, "h": p.topo}); i.assenta = true; i.barra = true; i.andares = p.ys.slice(0, p.an); i.porta = _porta_de(p); l.append(i)
	return l
static func _porta_de(p: Dictionary) -> Array:
	var c: Vector2 = p.ret.get_center()
	for f in p.andares[0].furos[0]: if f[4] in ["p", "g", "a"]: return [f[0] + c.x, f[1] + c.x, p.ret.end.y]
	return []
# As casas que já existiam: o alicerce não conta mais na altura, então elas param de flutuar. O tamanho na mesa não muda.
static func acertar(i: Dictionary) -> void:
	var n: String = i.id.trim_prefix("pronto:o_"); var c: Array = i.caixa; var al: float = i.tamanho * Q; var k: float = minf(al * 0.9 / maxf(c[3], c[5]), al * 1.25 / c[4]) * i.escala
	if ANTIGAS.has(n): var h := ficha(n); var p := planta_de(h); i.caixa = [-h.w / 2, 0.0, -h.l / 2, h.w, alto_de(p) if h.corte == 0 else float(p.ys[1]), h.l]; i.andares = p.ys.slice(0, p.an); i.porta = _porta_de(p); i.assenta = true; i.piso = true; i.codigo = true
	elif c[1] < -0.5 and n in ["muro_alto", "portao"]: i.caixa = [c[0], 0.0, c[2], c[3], c[4] + c[1], c[5]]; i.assenta = true
	elif n in ["piso_pedra", "piso_tabua", "plataforma", "escadaria", "torre", "torre_ponta"]: i.assenta = true; return
	else: return
	c = i.caixa; i.escala = k / minf(al * 0.9 / maxf(c[3], c[5]), al * 1.25 / c[4])
static func malha(n: String, corte := 0) -> ArrayMesh:
	var h := ficha(n); if h.is_empty(): return null
	if corte > 0: h.corte = corte
	var lv := int(Dados.cfg.get("nivel", 1)) == 0; var o := Obra.new(); var p := planta_de(h); h.pl = p; h.sem = true; erguer(o, h, 0.0, lv)
	if h.corte > 0: mobiliar(h, p); for k in mini(h.corte, p.an): for m in p.andares[k].moveis: o.soma(_movel(m[0], lv), lugar_movel(m, p.ys[k]))
	return Montar._fim(o)
static var _mv := {}
static func _movel(n: String, lv: bool) -> Obra:
	var k := n + str(lv); if not _mv.has(k): _mv[k] = Moveis.obra_de(n.trim_prefix("v_"), lv)
	return _mv[k]
# Onde fica um móvel dentro da casa: m = [nome, x, z, giro, (encolhe de lado)].
static func lugar_movel(m: Array, y: float) -> Transform3D: var b := Basis(Vector3.UP, deg_to_rad(m[3])); return Transform3D(b * Basis.from_scale(Vector3(m[4], 1, 1)) if m.size() > 4 else b, Vector3(m[1], y + 0.005, m[2]))
# O alicerce de uma peça no mundo: uma saia de pedra que desce até o chão, com degraus na frente da porta. a: {w, l, fundo, desce, porta}.
static var _pes := {}
static func pe(a: Dictionary) -> Mesh:
	var fu := ceilf(float(a.fundo) * 2.0) / 2.0; var ds := snappedf(a.get("desce", 0.0), 0.19); var k := "%.2f|%.2f|%.1f|%.2f|%s%s" % [a.w, a.l, fu, ds, a.get("porta", []), [a.get("red", false), a.get("cantos", 0.0)]]; if _pes.has(k): return _pes[k]
	if _pes.size() > 200: _pes = {}
	var o := Obra.new(); var w: float = a.w / 2 - 0.02; var l: float = a.l / 2 - 0.02; var c := Color(0.80, 0.79, 0.77); if fu > 0.1 and a.get("red", false): o.cilindro(Vector3(0, -fu, 0), w, w, fu, M, c, 20, false)
	elif fu > 0.1: o.caixa(Vector3(-w, -fu, -l), Vector3(w, 0.0, l), M, c, "fted")
	var ct: float = a.get("cantos", 0.0); if fu > 0.1 and ct > 0.0: for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: o.cilindro(Vector3(s.x * w, -fu, s.y * l), ct, ct * 0.97, fu, M, c, 20, false)
	var p: Array = a.get("porta", []); if p.size() == 3 and ds > 0.15: o.t = Transform3D(Basis.IDENTITY, Vector3(0, 0, p[2])); _degraus(o, [p[0], p[1]], ds, fu, "", Color(0.92, 0.90, 0.87))
	_pes[k] = Montar._fim(o); return _pes[k]
static func por_pe(no: Node3D, a: Dictionary) -> void:      # a vazio: tira
	var n := no.get_node_or_null("pe") as MeshInstance3D
	if a.is_empty() or float(a.get("fundo", 0.0)) < 0.1:
		if n: n.queue_free(); n.name = "pe_velho"
		return
	if n == null: n = MeshInstance3D.new(); n.name = "pe"; no.add_child(n)
	n.mesh = pe(a)
