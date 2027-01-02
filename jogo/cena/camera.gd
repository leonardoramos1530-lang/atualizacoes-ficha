class_name CameraMesa
extends Node3D
# Câmeras: de cima, isométrica, livre e acompanhar uma peça. Movimento macio, zoom no ponto do mouse e limites que param em vez de empurrar.

var cam := Camera3D.new()
var alvo := Vector3.ZERO
var giro := 0.0
var inclina := -50.0
var dist := 34.0
var modo := "livre"
var plana := false               # sem perspectiva
var seguir := ""                 # id da peça acompanhada
var longe := 260.0               # até onde o zoom afasta; muda com a mesa
var anda := AABB(Vector3(-160, 0, -160), Vector3(320, 60, 320))      # até onde o ponto olhado pode ir
var sala := {}                   # {"caixa": AABB} ou {"raio": r, "chao": y, "alto": h}: a câmera não atravessa o cenário
var chao := Callable()           # altura do chão num ponto, nos mundos sem fim
var alcance := 2000.0            # até onde se enxerga
var _ch := 0.0; var _sobe := 1.0; var _mexe := false      # a altura do chão que a câmera segue, e quanto da distância cabe sem entrar na montanha
var _a := Vector3.ZERO; var _g := 0.0; var _i := -50.0; var _d := 34.0; var _f := 1.0

func _ready() -> void: cam.fov = 40; cam.far = 2000; cam.near = 0.1; add_child(cam); pular()

# Ultralivre: voa para onde olha, sem chão, sem parede e sem limite. Serve até para ver o cenário por baixo.
signal trocou
var ultra: bool: get = _e_ultra, set = _por_ultra
func _e_ultra() -> bool: return modo == "ultra"
func _por_ultra(v: bool) -> void: definir("ultra" if v else "livre")
func definir(m: String) -> void:
	var antes := modo; modo = m
	if (m == "ultra") != (antes == "ultra"):
		if chao.is_valid() and m == "ultra": var h: float = chao.call(alvo.x, alvo.z); alvo.y += h; _a.y += _ch; _ch = 0.0; _sobe = 1.0
		trocou.emit()
		if m != "ultra": if chao.is_valid(): _ch = _solo_macio(alvo); _a.y -= _ch
		if m != "ultra": alvo.y = 0.0; inclina = clampf(inclina, -89.9, -3.0); dist = minf(dist, longe); _prender()
	match m:
		"cima": inclina = -89.9; giro = roundf(giro / 90.0) * 90.0; plana = true
		"isometrica": inclina = -35.264; giro = 45.0; plana = true
		"ultra": plana = false
		"livre":
			plana = false
			if inclina < -80: inclina = -50

static func _base(g: float, i: float) -> Basis: return Basis(Vector3.UP, deg_to_rad(g)) * Basis(Vector3.RIGHT, deg_to_rad(i))
var _gi := 0.0
func orbitar(v: Vector2) -> void:
	var k: float = Dados.cfg.get("olhar", 1.0); _gi = giro; giro = giro - v.x * 0.3 * k
	if modo == "ultra":      # a câmera fica no lugar e só a cabeça vira
		var olho := alvo + _base(_gi, inclina) * Vector3(0, 0, dist); inclina = clampf(inclina - v.y * 0.25 * k * (-1.0 if Dados.cfg.get("inverter", false) else 1.0), -89.9, 89.9); alvo = olho - _base(giro, inclina) * Vector3(0, 0, dist); _gi = giro; return
	if modo != "cima": inclina = clampf(inclina - v.y * 0.25 * k * (-1.0 if Dados.cfg.get("inverter", false) else 1.0), -89.9, -3.0)

# O ponto da mesa que você segurou fica debaixo do mouse.
func puxar(de: Vector2, para: Vector2) -> void:
	seguir = ""; var pl := Plane(Vector3.UP, alvo.y); var a = pl.intersects_ray(cam.project_ray_origin(de), cam.project_ray_normal(de)); var b = pl.intersects_ray(cam.project_ray_origin(para), cam.project_ray_normal(para)); var v := Vector3.ZERO
	if a != null and b != null and a.distance_to(_a) < _d * 3.0 and b.distance_to(_a) < _d * 3.0: v = a - b
	else:
		var k := 2.0 * _d * tan(deg_to_rad(cam.fov / 2)) / get_viewport().get_visible_rect().size.y; v = Basis(Vector3.UP, deg_to_rad(_g)) * Vector3(de.x - para.x, 0, (de.y - para.y) * 2.0) * k
	v = v.limit_length(_d); var antes := alvo; alvo += Vector3(v.x, 0, v.z); _prender(); _a += alvo - antes; _por()

func subir(v: float, dt: float) -> void: if v != 0.0: seguir = ""; alvo.y += v * maxf(dist, 4.0) * 0.6 * dt * float(Dados.cfg.get("andar", 1.0))
func andar(v: Vector2, dt: float) -> void:
	if modo == "ultra": seguir = ""; alvo += _base(giro, inclina) * Vector3(v.x, 0, v.y) * maxf(dist, 4.0) * 0.75 * dt * float(Dados.cfg.get("andar", 1.0)); _prender(); return
	seguir = ""; alvo += Basis(Vector3.UP, deg_to_rad(giro)) * Vector3(v.x, 0, v.y) * dist * 0.75 * dt * float(Dados.cfg.get("andar", 1.0)); _prender()
func perto() -> float: return 0.35
func maximo() -> float: return minf(longe, longe if plana else maxf(perto(), _cabe(alvo, giro, inclina)))
# Chegou no limite, fica no limite: nem a distância nem o ponto olhado mudam.
func zoom(p: float, em := Vector3.INF) -> void:
	var antes := minf(dist, maximo()); var novo := clampf(antes * pow(p, float(Dados.cfg.get("zoom", 1.0))), perto(), maximo())
	if absf(novo - antes) < 0.0001: dist = antes; return
	dist = novo
	if modo == "ultra" and novo < 0.6: alvo += _base(giro, inclina) * Vector3(0, 0, -2.0)      # não para: passa através
	if em.is_finite() and seguir == "" and novo < antes: alvo += (Vector3(em.x, alvo.y, em.z) - alvo) * (1.0 - novo / antes); _prender()
func _prender() -> void: alvo = alvo.clamp(anda.position, anda.end)

# Distância até bater na parede, no teto ou no chão do cenário.
func _cabe(o: Vector3, g: float, i: float) -> float:
	var v := Basis(Vector3.UP, deg_to_rad(g)) * Basis(Vector3.RIGHT, deg_to_rad(i)) * Vector3(0, 0, 1); var t := 1e9
	if sala.has("caixa"):
		var c: AABB = sala.caixa; var f := c.end
		for k in 3: if absf(v[k]) > 0.0001: t = minf(t, maxf(0.0, ((f[k] if v[k] > 0 else c.position[k]) - o[k]) / v[k]))
	elif sala.has("raio"):
		var r: float = sala.raio; var a := v.x * v.x + v.z * v.z; var b := o.x * v.x + o.z * v.z; var q := o.x * o.x + o.z * o.z - r * r
		if a > 0.0001: t = minf(t, maxf(0.0, (-b + sqrt(maxf(0.0, b * b - a * q))) / a))
		if v.y > 0.0001: t = minf(t, maxf(0.0, (sala.chao + sala.alto - o.y) / v.y))
	return t

var _tl := 0.0; var _deve := false; var _sm := 0.0; var _smv := Vector4.INF      # o chão em volta é olhado umas 15 vezes por segundo: no meio tempo a câmera só desliza
var _falta := 1.0; var _ergue := 0.0; var _quer := 0.0      # _ergue: quantos graus a câmera olhou mais de cima para ver por sobre o morro
var _tr := 0.0; var _trt := 0.0; var _trd := 1.0
func tremer(f: float, dura: float) -> void: _tr = f; _trt = dura; _trd = dura
func pular() -> void: _a = alvo; _g = giro; _i = inclina; _d = dist; _f = 1e9; _sobe = 1.0; _ergue = 0.0; _smv = Vector4.INF; _tl = 0.0; _ch = _solo_macio(_a) if chao.is_valid() else 0.0; _por(); _sobe = _falta; _ergue = _quer; _tl = 0.0; _por()

func _process(dt: float) -> void:
	if _trt > 0.0: _trt -= dt; var q := maxf(0.0, _trt / _trd) * _tr * 0.10; cam.h_offset = randf_range(-q, q) * sqrt(_d) * 0.3; cam.v_offset = randf_range(-q, q) * sqrt(_d) * 0.3
	elif cam.h_offset != 0.0: cam.h_offset = 0.0; cam.v_offset = 0.0
	var parado: bool = Dados.cfg.get("parado", false); var k := 1.0 - exp(-lerpf(60.0, 7.0, pow(clampf(float(Dados.cfg.get("cam_suave", 0.7)), 0.0, 1.0), 0.4)) * dt) if not parado else 1.0
	_mexe = false
	if not chao.is_valid(): _sobe = 1.0; _falta = 1.0; _ergue = 0.0; _quer = 0.0
	if chao.is_valid():      # subindo uma montanha o chão muda a cada passo: a câmera acompanha sem pular
		_tl -= dt; if _deve and _tl <= 0.0: _mexe = true
		var h := _solo_macio(alvo); var nh := lerpf(_ch, h, 1.0 - exp(-7.0 * dt) if not parado else 1.0); if absf(h - nh) < 0.002: nh = h
		if nh != _ch: _ch = nh; _mexe = true
		var ns := lerpf(_sobe, _falta, 1.0 - exp(-(14.0 if _falta < _sobe else 2.5) * dt) if not parado else 1.0); if absf(ns - _falta) < 0.001: ns = _falta      # chega perto depressa, afasta devagar
		if ns != _sobe: _sobe = ns; _mexe = true
		var ne := lerpf(_ergue, _quer, 1.0 - exp(-(6.0 if _quer > _ergue else 1.6) * dt) if not parado else 1.0); if absf(ne - _quer) < 0.02: ne = _quer
		if ne != _ergue: _ergue = ne; _mexe = true
	if not _mexe and _a.distance_to(alvo) + absf(_g - giro) + absf(_i - inclina) + absf(_d - dist) < 0.0005 and cam.projection == (Camera3D.PROJECTION_ORTHOGONAL if plana else Camera3D.PROJECTION_PERSPECTIVE): return
	_a = _a.lerp(alvo, k); _g = lerpf(_g, giro, k); _i = lerpf(_i, inclina, k); _d = lerpf(_d, dist, k); _por()

# A altura que a câmera acompanha: um penhasco vira uma rampa, porque ela já conta o que está em volta.
func _solo_macio(v: Vector3) -> float:
	var onde := Vector4(v.x, v.z, snappedf(_d, 0.01), Engine.get_process_frames() / 20); if onde == _smv: return _sm
	_smv = onde; _sm = _medio(v); return _sm
func _medio(v: Vector3) -> float:
	var h: float = chao.call(v.x, v.z); var r := clampf(_d * 0.3, 1.5, 16.0); var s := h * 2.0
	for k in [Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]: s += float(chao.call(v.x + k.x, v.z + k.y))
	return lerpf(h, maxf(h, s / 6.0), 0.5) if _d < 6.0 else maxf(h - r * 0.3, s / 6.0)
# Quanto da distância está livre, do ponto olhado até a câmera, sem entrar no terreno. Nunca encosta no nariz: fica a uns metros.
func _livre(o: Vector3, v: Vector3, d: float) -> float:
	if v.y > 0.97 or d < 2.0: return 1.0
	var n := 9 if Cenario.leve() else 14; var t0 := 0.0; var folga := 0.0
	for k in range(1, n + 1):
		var t := pow(float(k) / n, 1.35); var w := o + v * d * t; var f: float = w.y - chao.call(w.x, w.z) - minf(0.9, d * t * 0.12)
		if f < 0.0:
			if t * d < 2.5: t0 = t; continue      # o chão ali mesmo sobe um pouco: não é um morro na frente
			return clampf(maxf(t0 + (t - t0) * (folga / maxf(folga - f, 0.001)) - 0.02, minf(3.0, d) / d), 0.02, 1.0)
		t0 = t; folga = f
	return 1.0
func _por() -> void:
	var b := Basis(Vector3.UP, deg_to_rad(_g)) * Basis(Vector3.RIGHT, deg_to_rad(_i)); var o := _a
	if chao.is_valid(): o.y += _ch
	if plana:
		var rec := maxf(200.0, _d * 3.0); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 2.0 * _d * tan(deg_to_rad(cam.fov / 2)); cam.near = 1.0; cam.far = rec * 2.0 + alcance; cam.transform = Transform3D(b, o + b * Vector3(0, 0, rec))
	else:
		var d := minf(_d, _cabe(o, _g, _i)) if not sala.is_empty() else _d
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE; cam.near = clampf(d * 0.02, 0.05 if d > 1.2 else 0.02, 4.0); cam.far = maxf(alcance, _d * 4.0); var v := o + b * Vector3(0, 0, d)
		if chao.is_valid():      # o morro entre a câmera e o que ela olha: ela chega mais perto, não pula para o topo
			var olha := _tl <= 0.0; _deve = not olha; if olha: _tl = 0.065; _falta = _livre(o, b.z, d); _quer = 0.0
			if olha and _falta < 0.97:
				for e in [8.0, 16.0, 26.0, 38.0, 50.0, 62.0]:      # primeiro tenta olhar um pouco mais de cima
					if _i - e < -86.0: break
					var f := _livre(o, _base(_g, _i - e).z, d); if f > _falta + 0.04: _falta = f; _quer = e
					if _falta > 0.8: break
			if _ergue > 0.0: b = _base(_g, _i - _ergue)
			d *= _sobe; v = o + b.z * d
			var h: float = chao.call(v.x, v.z) + 0.5
			if v.y < h: v.y = h; if v.distance_to(o) > 0.3: b = Basis.looking_at(o - v, Vector3.UP if absf((o - v).normalized().y) < 0.995 else b.y)
			cam.near = clampf(d * 0.02, 0.05 if d > 1.2 else 0.02, 4.0)
		cam.transform = Transform3D(b, v)

func guardar() -> Dictionary: return {"x": alvo.x, "y": alvo.y, "z": alvo.z, "giro": giro, "inclina": inclina, "dist": dist, "modo": modo, "plana": plana}
func abrir(d: Dictionary) -> void:
	seguir = ""
	if d.is_empty(): return
	alvo = Vector3(d.x, d.y, d.z); giro = d.giro; inclina = d.inclina; dist = d.dist; modo = d.modo; plana = d.plana; pular()
func ir(d: Dictionary) -> void: seguir = ""; alvo = Vector3(d.x, d.y, d.z); giro = d.giro; inclina = d.inclina; dist = d.dist; modo = d.modo; plana = d.plana
func enquadrar(w: float, c: float) -> void: seguir = ""; alvo = Vector3(0, 0, 0); dist = minf(maxf(c * 1.75, w * 1.12), longe)
func focar(v: Vector3, d := -1.0) -> void:
	seguir = ""; alvo = v; _prender()
	if d > 0: dist = d
