class_name Pisado
extends RefCounted
# O capim embaixo do que está na mesa. Uma foto pequena do chão em volta da câmera: vermelho = pisado (deita e levanta devagar), verde = coberto por um piso ou objeto (some e volta quando ele sai).

const LADO := 128.0; const N := 256
var _img: Image; var _tx: ImageTexture; var _meio := Vector2(INF, INF); var _t := 0.0; var _rastro := []; var _onde := {}; var _ch := 0; var _fixos := []      # [[contorno]]; rastro: [x, z, raio, força]
var ligado := false

func passo(dt: float, cena) -> void:
	_t -= dt; if _t > 0.0 or cena.doc == null: return
	_t = 0.08; var quer: bool = cena.mundo.ligado
	if not quer:
		if ligado: ligado = false; RenderingServer.global_shader_parameter_set("pisado_onde", Vector4.ZERO); _rastro = []; _onde = {}; _ch = 0
		return
	if _img == null: _img = Image.create_empty(N, N, false, Image.FORMAT_RG8); _tx = ImageTexture.create_from_image(_img); RenderingServer.global_shader_parameter_set("pisado_mapa", _tx)
	var c: Vector3 = cena.get_parent().cam.alvo; var m := Vector2(snappedf(c.x, 8.0), snappedf(c.z, 8.0)); var muda := not ligado or m != _meio; ligado = true; _meio = m; var pisa: bool = Dados.cfg.pisa_mato; var novo := {}; var ch := 0
	# quem anda deixa o rastro
	for id in cena.nos:
		if not cena.doc.pecas.has(id): continue
		var q: Dictionary = cena.doc.pecas[id]; var n: PecaCena = cena.nos[id]; if q.oculta or n.longe: continue
		var v: Vector3 = n.visto() if n.has_method("visto") else n.position; if absf(v.x - m.x) > LADO * 0.5 + n.lado or absf(v.z - m.y) > LADO * 0.5 + n.lado: continue
		if solido(q, n): ch = hash([ch, id, q.x, q.y, q.z, q.giro, n.lado, n.forma.get_child_count()]); continue
		if not pisa or q.y > 0.8 or n.ergue > 0.1 or q.tipo == "mapa": continue
		var r := clampf(n.lado * 0.42, 0.25, 8.0); var w := Vector2(v.x, v.z); novo[id] = [w, r]
		if _onde.has(id) and _onde[id][0].distance_to(w) > 0.02: var a: Vector2 = _onde[id][0]; var passos := mini(12, ceili(a.distance_to(w) / maxf(0.3, r * 0.7))); for k in passos: var z := a.lerp(w, float(k) / passos); if a.distance_to(w) < 40.0: _rastro.append([z.x, z.y, r, 1.0])
	if novo != _onde: _onde = novo; muda = true
	if ch != _ch or muda and _fixos.is_empty() and ch != 0: _ch = ch; muda = true; _refaz(cena)
	if not _rastro.is_empty():
		muda = true; for x in _rastro: x[3] -= 0.08 / 3.0
		_rastro = _rastro.filter(func(x): return x[3] > 0.0); if _rastro.size() > 400: _rastro = _rastro.slice(_rastro.size() - 400)
	if not muda: return
	_img.fill(Color(0, 0, 0)); for x in _rastro: var s: float = x[3]; _roda(Vector2(x[0], x[1]), x[2], s * s * (3.0 - 2.0 * s))
	for id in _onde: _roda(_onde[id][0], _onde[id][1], 1.0)
	for x in _fixos: _contorno(x)
	_tx.update(_img); RenderingServer.global_shader_parameter_set("pisado_onde", Vector4(_meio.x - LADO * 0.5, _meio.y - LADO * 0.5, 1.0 / LADO, 1.0))
# Cobre o chão de verdade: pisos, móveis e construções pousados nele. Fichas e tokens só amassam.
static func solido(q: Dictionary, n: PecaCena) -> bool:
	if q.tipo == "mapa": return q.y < 1.2
	if q.tipo != "modelo" or q.base != "" or q.y > 0.8 or q.item == "": return false
	return Prontos.e(q.item) and not Especial.e(q.item) and not q.item.begins_with("pronto:t_") or n.serve_de_piso()
func _refaz(cena) -> void:
	_fixos = []
	for id in cena.nos:
		if not cena.doc.pecas.has(id): continue
		var q: Dictionary = cena.doc.pecas[id]; var n: PecaCena = cena.nos[id]; if q.oculta or n.longe or not solido(q, n): continue
		if absf(q.x - _meio.x) > LADO + n.lado or absf(q.z - _meio.y) > LADO + n.lado: continue
		var cs: Array = cena._cantos(q, n); if cs.size() < 4: continue
		var p := PackedVector2Array(); for s in cs: p.append(s[0])
		_fixos.append(p)
func _px(v: Vector2) -> Vector2: return (v - _meio) * (N / LADO) + Vector2.ONE * N * 0.5
func _roda(v: Vector2, r: float, f: float) -> void:
	var c := _px(v); var k := maxf(r * N / LADO, 0.8)
	for y in range(maxi(0, int(c.y - k - 1)), mini(N, int(c.y + k) + 2)):
		for x in range(maxi(0, int(c.x - k - 1)), mini(N, int(c.x + k) + 2)):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c); var s := f * clampf((k + 0.6 - d) / 1.1, 0.0, 1.0); if s <= 0.0: continue
			var a := _img.get_pixel(x, y); if s > a.r: _img.set_pixel(x, y, Color(s, a.g, 0))
func _contorno(p: PackedVector2Array) -> void:
	var pt := PackedVector2Array(); var y0 := INF; var y1 := -INF; var n := p.size(); for v in p: var q := _px(v); pt.append(q); y0 = minf(y0, q.y); y1 = maxf(y1, q.y)
	for y in range(maxi(0, int(floor(y0))), mini(N, int(ceil(y1)) + 1)):
		var fy := clampf(y + 0.5, y0 + 0.001, y1 - 0.001); var xa := INF; var xb := -INF
		for k in n: var a := pt[k]; var b := pt[(k + 1) % n]; if (a.y <= fy) != (b.y <= fy): var x := a.x + (fy - a.y) / (b.y - a.y) * (b.x - a.x); xa = minf(xa, x); xb = maxf(xb, x)
		if xb < xa: continue
		var i := clampi(int(floor(xa)), 0, N); var f := clampi(int(ceil(xb)), 0, N); if f > i: _img.fill_rect(Rect2i(i, y, f - i, 1), Color(1, 1, 0))
