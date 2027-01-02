class_name Nevoa
extends MeshInstance3D
# A névoa de guerra. Uma foto pequena da mesa guarda o que já foi revelado (vermelho) e o que alguém vê agora (verde); a placa de vídeo pinta o resto.
# A escuridão é outra foto igual: as áreas sem luz que o Mestre marcou, menos o que as tochas clareiam e o que a visão no escuro alcança.
# O Mestre vê tudo através dela; em "ver como os jogadores" ela fecha e some com o que está escondido.

const MAX := 1024
var mapa: Image; var _tx: ImageTexture; var por_m := 2.667      # pontos por metro
var canto := Vector2.ZERO; var lado := Vector2(36, 24); var ligada := false; var _ch := ""; var _txt := ""; var _visto := {}; var suja := false
var treva: Image; var _txe: ImageTexture; var _escuro := ""; var _sombra := PackedByteArray(); var _luzes := {}; var tem_treva := false
var _vis_r: Array[Rect2i] = []      # onde o verde foi pintado da última vez: só ali precisa limpar

func _ready() -> void:
	var q := QuadMesh.new(); q.size = Vector2(2, 2); mesh = q; extra_cull_margin = 16384; cast_shadow = SHADOW_CASTING_SETTING_OFF; var m := ShaderMaterial.new(); m.shader = load("res://cena/nevoa.gdshader"); m.render_priority = 20; material_override = m; visible = false; RenderingServer.global_shader_parameter_set("nevoa_modo", Vector4.ZERO); RenderingServer.global_shader_parameter_set("escuro_modo", Vector4.ZERO)
# area: a parte da mesa que a névoa cobre, em metros.
func aplicar(n: Dictionary, area: Rect2, mundo: bool) -> void:
	ligada = n.on; visible = n.on; var c := Color(n.cor).srgb_to_linear(); RenderingServer.global_shader_parameter_set("nevoa_modo", Vector4((1.0 if n.jogadores else float(n.forca)) if n.on else 0.0, c.r, c.g, c.b)); material_override.set_shader_parameter("mundo", mundo); PecaCena.esconde = n.on and n.jogadores
	if not n.on: RenderingServer.global_shader_parameter_set("escuro_modo", Vector4.ZERO); return
	var k := minf(4.0, MAX / maxf(area.size.x, area.size.y)); var ch := "%s%s%s" % [area, k, n.get("aberta", true)]
	if ch != _ch or n.mapa != _txt or n.get("escuro", "") != _escuro: _ch = ch; canto = area.position; lado = area.size; por_m = k; _ler(n)
	RenderingServer.global_shader_parameter_set("escuro_modo", Vector4((0.97 if n.jogadores else 0.97 * float(n.forca)) if tem_treva else 0.0, 0.004, 0.005, 0.011))
# A foto guardada, no tamanho de agora. A mesa mudou de tamanho: o que já foi visto continua no mesmo lugar.
func _abrir(t: String, o: Array, w: int, h: int, f: int) -> Image:
	var i := Image.new(); if t == "" or i.load_png_from_buffer(Marshalls.base64_to_raw(t)) != OK: return null
	i.convert(f); if o.size() != 4: i.resize(w, h, Image.INTERPOLATE_BILINEAR); return i
	var r := Image.create_empty(w, h, false, f); var s := Vector2i(maxi(1, roundi(o[2] * por_m)), maxi(1, roundi(o[3] * por_m))); if s != i.get_size(): i.resize(s.x, s.y, Image.INTERPOLATE_BILINEAR)
	r.blit_rect(i, Rect2i(Vector2i.ZERO, s), Vector2i(((Vector2(o[0], o[1]) - canto) * por_m).round())); return r
func _ler(n: Dictionary) -> void:
	var w := maxi(4, int(lado.x * por_m)); var h := maxi(4, int(lado.y * por_m)); var o: Array = n.get("onde", []); _txt = n.mapa; _escuro = n.get("escuro", ""); mapa = _abrir(_txt, o, w, h, Image.FORMAT_RG8)
	if mapa == null: mapa = Image.create_empty(w, h, false, Image.FORMAT_RG8); if _txt == "" and n.get("aberta", true): mapa.fill(Color(1, 0, 0))      # ligar a névoa não esconde nada: o Mestre cobre o que quiser
	treva = _abrir(_escuro, o, w, h, Image.FORMAT_R8); if treva == null: treva = Image.create_empty(w, h, false, Image.FORMAT_R8)
	_visto = {}; _luzes = {}; _vis_r = []; suja = false; tem_treva = _escuro != ""; _tx = ImageTexture.create_from_image(mapa); _txe = ImageTexture.create_from_image(treva); _sombra = treva.get_data()
	for x in [["nevoa_mapa", _tx], ["escuro_mapa", _txe], ["nevoa_onde", Vector4(canto.x, canto.y, 1.0 / lado.x, 1.0 / lado.y)]]: RenderingServer.global_shader_parameter_set(x[0], x[1])
func reler(n: Dictionary) -> void: if ligada: _ler(n)
# O revelado vira texto para ir junto com a mesa. O que é visto só agora não se guarda.
func guardar(n: Dictionary) -> void: n.mapa = texto(); n.escuro = _texto_treva(); n.onde = [canto.x, canto.y, lado.x, lado.y]
func texto() -> String:
	if mapa == null: return ""
	var r := mapa.duplicate() as Image; r.convert(Image.FORMAT_R8); r.convert(Image.FORMAT_RG8); _txt = Marshalls.raw_to_base64(r.save_png_to_buffer()); return _txt
func _texto_treva() -> String:
	if treva == null: return ""
	tem_treva = treva.get_used_rect().size.x > 0 and not _vazia(treva); _escuro = Marshalls.raw_to_base64(treva.save_png_to_buffer()) if tem_treva else ""; return _escuro
static func _vazia(i: Image) -> bool: return i.get_data().count(0) == i.get_width() * i.get_height()
func _ponto(v: Vector3) -> Vector2: return (Vector2(v.x, v.z) - canto) * por_m
func _dentro(q: Vector2i) -> bool: return q.x >= 0 and q.y >= 0 and q.x < mapa.get_width() and q.y < mapa.get_height()
func revelado(v: Vector3) -> bool:
	if not ligada or mapa == null: return true
	var q := Vector2i(_ponto(v)); if not _dentro(q): return not material_override.get_shader_parameter("mundo")
	var c := mapa.get_pixelv(q); return maxf(c.r, c.g) > 0.5
# Está numa área sem luz, e ninguém ali enxerga no escuro?
func no_escuro(v: Vector3) -> bool:
	if not ligada or not tem_treva or mapa == null: return false
	var q := Vector2i(_ponto(v)); if not _dentro(q): return false
	var i := q.y * mapa.get_width() + q.x; return i < _sombra.size() and _sombra[i] > 165
# Pinta um contorno fechado. escura: mexe na escuridão em vez da névoa; lá "limpa" quer dizer clarear.
func poligono(ps: PackedVector2Array, limpa: bool, escura := false) -> void:
	if mapa == null or ps.size() < 3: return
	var w := mapa.get_width(); var h := mapa.get_height(); var pt := PackedVector2Array(); var y0 := INF; var y1 := -INF
	for v in ps: var q := (v - canto) * por_m; pt.append(q); y0 = minf(y0, q.y); y1 = maxf(y1, q.y)
	var alvo := treva if escura else mapa; var cor := Color(0 if limpa == escura else 1, 0, 0); var n := pt.size()
	for y in range(maxi(0, int(floor(y0))), mini(h, int(ceil(y1)) + 1)):
		var xs := PackedFloat32Array(); var fy := y + 0.5
		for k in n: var a := pt[k]; var b := pt[(k + 1) % n]; if (a.y <= fy) != (b.y <= fy): xs.append(a.x + (fy - a.y) / (b.y - a.y) * (b.x - a.x))
		xs.sort(); for k in range(0, xs.size() - 1, 2): var xa := clampi(roundi(xs[k]), 0, w); var xb := clampi(roundi(xs[k + 1]), 0, w); if xb > xa: alvo.fill_rect(Rect2i(xa, y, xb - xa, 1), cor)
	_mexeu(escura)
func _mexeu(escura: bool) -> void:
	_visto = {}; if not escura: _vis_r = []; _tx.update(mapa); return
	_luzes = {}; tem_treva = true; _sombra = treva.get_data(); _txe.update(treva)
static func roda(c: Vector3, r: float) -> PackedVector2Array:
	var l := PackedVector2Array(); for k in 40: l.append(Vector2(c.x, c.z) + Vector2.from_angle(TAU * k / 40) * r)
	return l
# O pincel do Mestre: limpa ou cobre um círculo.
func pintar(v: Vector3, raio: float, limpa: bool, escura := false) -> void: poligono(roda(v, maxf(raio, 0.6 / por_m)), limpa, escura)
# Uma área arrastada com o mouse, de canto a canto.
func faixa(a: Vector3, b: Vector3, limpa: bool, escura := false) -> void: poligono(PackedVector2Array([Vector2(a.x, a.z), Vector2(b.x, a.z), Vector2(b.x, b.z), Vector2(a.x, b.z)]), limpa, escura)
func tudo(limpa: bool, escura := false) -> void:
	if mapa == null: return
	(treva if escura else mapa).fill(Color(0 if limpa == escura else 1, 0, 0)); _mexeu(escura)
# Até onde a vista vai em cada direção, com as paredes no caminho. cone: [giro, abertura] em graus.
func _alcances(o: Vector2, raio: float, muros: Array, cone: Array) -> PackedFloat32Array:
	var r := raio * por_m; var n := clampi(int(r * 6.5), 96, 1080); var alc := PackedFloat32Array(); alc.resize(n); alc.fill(r)
	for s in muros:
		var p0: Vector2 = s[0] - o; var p1: Vector2 = s[1] - o; if Geometry2D.get_closest_point_to_segment(Vector2.ZERO, p0, p1).length() > raio: continue
		var a0 := p0.angle(); var dif := wrapf(p1.angle() - a0, -PI, PI); var i0 := floori(minf(a0, a0 + dif) / TAU * n); var i1 := ceili(maxf(a0, a0 + dif) / TAU * n); var e := p1 - p0
		for i in range(i0, i1 + 1):
			var dv := Vector2.from_angle(TAU * i / n); var den := dv.cross(e); if absf(den) < 1e-7: continue
			var t := p0.cross(e) / den; var u := p0.cross(dv) / den; if t > 0.0 and u >= -0.002 and u <= 1.002: var k := posmod(i, n); alc[k] = minf(alc[k], (t + 0.35) * por_m)
	if cone.size() == 2 and cone[1] > 0.0 and cone[1] < 359.0:
		var g := Vector2(sin(deg_to_rad(cone[0])), cos(deg_to_rad(cone[0]))); var mc := cos(deg_to_rad(cone[1] * 0.5)); for i in n: if Vector2.from_angle(TAU * i / n).dot(g) < mc: alc[i] = minf(alc[i], 0.9 * por_m)
	return alc
# quem: [[posição, raio, giro, abertura]]; muros: [[a, b]] em metros. Devolve se algo novo foi descoberto.
func ver(quem: Array, muros: Array, memoria: bool) -> bool:
	if not ligada or mapa == null: return false
	var ch := {"q": quem, "m": muros, "x": memoria}
	if ch == _visto: return false
	_visto = ch; var w := mapa.get_width(); var h := mapa.get_height(); var b := mapa.get_data(); var novo := false
	for r in _vis_r: for y in range(r.position.y, r.end.y): for i in range((y * w + r.position.x) * 2 + 1, (y * w + r.end.x) * 2, 2): b[i] = 0
	_vis_r = []
	for q in quem:
		var c := _ponto(q[0]); var r: float = q[1] * por_m; var alc := _alcances(Vector2(q[0].x, q[0].z), q[1], muros, q.slice(2, 4)); var n := alc.size(); var area := Rect2i(Vector2i(int(c.x - r), int(c.y - r)), Vector2i.ONE * (int(r * 2.0) + 2)).intersection(Rect2i(0, 0, w, h)); if area.size.x <= 0 or area.size.y <= 0: continue
		_vis_r.append(area); var nt := n / TAU
		for y in range(area.position.y, area.end.y):
			for x in range(area.position.x, area.end.x):
				var v := Vector2(x + 0.5, y + 0.5) - c; var d := v.length()
				if d <= r and d <= alc[posmod(roundi(v.angle() * nt), n)]:
					var i := (y * w + x) * 2; b[i + 1] = 255
					if memoria and b[i] < 255: b[i] = 255; novo = true
	mapa = Image.create_from_data(w, h, false, Image.FORMAT_RG8, b); _tx.update(mapa); suja = suja or novo; return novo
# luzes: [[posição, raio, giro, abertura, quanto clareia de 0 a 1]]: tochas clareiam tudo, a visão no escuro deixa um pouco cinzento.
func clarear(luzes: Array, muros: Array) -> void:
	if not ligada or not tem_treva or treva == null: return
	var ch := {"l": luzes, "m": muros}; if ch == _luzes: return
	_luzes = ch; var w := treva.get_width(); var h := treva.get_height(); var b := treva.get_data()
	for q in luzes:
		var c := _ponto(q[0]); var r: float = q[1] * por_m; var area := Rect2i(Vector2i(int(c.x - r), int(c.y - r)), Vector2i.ONE * (int(r * 2.0) + 2)).intersection(Rect2i(0, 0, w, h)); if area.size.x <= 0 or area.size.y <= 0: continue
		var alc := _alcances(Vector2(q[0].x, q[0].z), q[1], muros, q.slice(2, 4)); var n := alc.size(); var nt := n / TAU; var f: float = q[4]
		for y in range(area.position.y, area.end.y):
			for x in range(area.position.x, area.end.x):
				var i := y * w + x; if b[i] == 0: continue
				var v := Vector2(x + 0.5, y + 0.5) - c; var d := v.length(); if d > r or d > alc[posmod(roundi(v.angle() * nt), n)]: continue
				var t := clampf((1.0 - d / r) / 0.45, 0.0, 1.0); b[i] = mini(b[i], int(255.0 * (1.0 - f * t * t * (3.0 - 2.0 * t))))
	_sombra = b; _txe.update(Image.create_from_data(w, h, false, Image.FORMAT_R8, b))
