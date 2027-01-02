class_name Nevoa
extends MeshInstance3D
# A névoa de guerra. Uma foto pequena da mesa guarda o que já foi revelado, outra o que alguém vê agora; a placa de vídeo pinta o resto.
# A escuridão é outra foto igual: as áreas sem luz que o Mestre marcou, menos o que as tochas clareiam e o que a visão no escuro alcança.
# O Mestre vê tudo através dela; em "ver como os jogadores" ela fecha e some com o que está escondido. Só cobre o que foi marcado: o céu e o resto do mundo ficam.

var mapa: Image; var agora: Image; var base: Image; var _tx: ImageTexture; var _txa: ImageTexture; var por_m := 8.0      # pontos por metro. base: o que o Mestre pintou, sem contar o que os olhos descobriram
var canto := Vector2.ZERO; var lado := Vector2(36, 24); var ligada := false; var _ch := ""; var _txt := ""; var _visto := {}; var suja := false; var fora := false; var mundo := false
var treva: Image; var _txe: ImageTexture; var _escuro := ""; var _sombra := PackedByteArray(); var _luzes := {}; var tem_treva := false; var por_e := 4.0

var _sh := []
func _ready() -> void:
	var q := QuadMesh.new(); q.size = Vector2(2, 2); mesh = q; extra_cull_margin = 16384; cast_shadow = SHADOW_CASTING_SETTING_OFF; var m := ShaderMaterial.new(); m.shader = load("res://cena/nevoa.gdshader"); _sh = [m.shader, Shader.new()]; _sh[1].code = _sh[0].code.replace("// Cobre a tela", "stencil_mode read, compare_not_equal, 1;\n// Cobre a tela"); m.render_priority = 20; material_override = m; visible = false; for k in ["nevoa_modo", "escuro_modo", "nevoa_jeito"]: RenderingServer.global_shader_parameter_set(k, Vector4.ZERO)
static func finura() -> float: return 1024.0 if Cenario.leve() else 1536.0
# Nos mundos sem fim a foto cobre um quadrado em volta do meio; ele cresce se o Mestre cobrir mais longe.
static func area_do_mundo(n: Dictionary) -> Rect2: var v: float = clampf(float(n.get("vale", 192.0)), 96.0, 768.0); return Rect2(-v, -v, v * 2.0, v * 2.0)
# area: a parte da mesa que a névoa cobre, em metros.
func aplicar(n: Dictionary, area: Rect2, mu: bool) -> void:
	ligada = n.on; visible = n.on; mundo = mu; fora = mu and n.get("fora", false); var c := Color(n.cor).srgb_to_linear(); RenderingServer.global_shader_parameter_set("nevoa_modo", Vector4((1.0 if n.jogadores else float(n.forca)) if n.on else 0.0, c.r, c.g, c.b)); material_override.set_shader_parameter("mundo", mu); PecaCena.esconde = n.on and n.jogadores
	RenderingServer.global_shader_parameter_set("nevoa_jeito", Vector4(1.0 if n.on and n.jogadores and not n.get("vulto", false) else 0.0, 1.0 if fora else 0.0, 1.0 if n.on and n.jogadores and n.get("vulto", false) else 0.0, 0))
	var sh: Shader = _sh[1 if n.jogadores and not n.get("vulto", false) else 0]; if material_override.shader != sh: material_override.shader = sh; material_override.set_shader_parameter("mundo", mu)
	if not n.on: RenderingServer.global_shader_parameter_set("escuro_modo", Vector4.ZERO); return
	var k := minf(8.0, finura() / maxf(area.size.x, area.size.y)); var ch := "%s%s%s" % [area, k, n.get("aberta", true)]
	if ch != _ch or n.mapa != _txt or n.get("escuro", "") != _escuro: _ch = ch; canto = area.position; lado = area.size; por_m = k; por_e = k if k <= 4.0 else k * 0.5; _ler(n)
	RenderingServer.global_shader_parameter_set("escuro_modo", Vector4((0.97 if n.jogadores else 0.97 * float(n.forca)) if tem_treva else 0.0, 0.004, 0.005, 0.011))
# Cobrir longe do meio, num mundo: a foto cresce e o que já estava nela fica no lugar.
func alargar(n: Dictionary, ps: PackedVector2Array) -> void:
	if not mundo or mapa == null: return
	var l := 0.0; for v in ps: l = maxf(l, maxf(absf(v.x), absf(v.y)))
	var v: float = n.get("vale", 192.0); if l + 2.0 <= v or v >= 768.0: return
	while v < l + 2.0 and v < 768.0: v *= 2.0
	guardar(n); n.vale = minf(v, 768.0); aplicar(n, area_do_mundo(n), true)
# A foto guardada, no tamanho de agora. A mesa mudou de tamanho: o que já foi visto continua no mesmo lugar.
func _abrir(t: String, o: Array, w: int, h: int, k: float, claro: bool) -> Image:
	var i := Image.new(); if t == "" or i.load_png_from_buffer(Marshalls.base64_to_raw(t)) != OK: return null
	i.convert(Image.FORMAT_R8); if o.size() != 4: i.resize(w, h, Image.INTERPOLATE_BILINEAR); return i
	var r := Image.create_empty(w, h, false, Image.FORMAT_R8); if claro: r.fill(Color(1, 0, 0))
	var s := Vector2i(maxi(1, roundi(o[2] * k)), maxi(1, roundi(o[3] * k))); if s != i.get_size(): i.resize(s.x, s.y, Image.INTERPOLATE_BILINEAR)
	r.blit_rect(i, Rect2i(Vector2i.ZERO, s), Vector2i(((Vector2(o[0], o[1]) - canto) * k).round())); return r
func _ler(n: Dictionary) -> void:
	var w := maxi(4, int(lado.x * por_m)); var h := maxi(4, int(lado.y * por_m)); var o: Array = n.get("onde", []); var ab: bool = n.get("aberta", true) and not fora; _txt = n.mapa; _escuro = n.get("escuro", ""); mapa = _abrir(_txt, o, w, h, por_m, ab)
	if mapa == null: mapa = Image.create_empty(w, h, false, Image.FORMAT_R8); if _txt == "" and n.get("aberta", true): mapa.fill(Color(1, 0, 0))      # ligar a névoa não esconde nada: o Mestre cobre o que quiser
	base = _abrir(n.get("base", ""), o, w, h, por_m, ab); if base == null: base = mapa.duplicate()
	agora = Image.create_empty(w, h, false, Image.FORMAT_R8); var we := maxi(4, int(lado.x * por_e)); var he := maxi(4, int(lado.y * por_e))
	treva = _abrir(_escuro, o, we, he, por_e, false); if treva == null: treva = Image.create_empty(we, he, false, Image.FORMAT_R8)
	_visto = {}; _luzes = {}; suja = false; tem_treva = _escuro != ""; _tx = ImageTexture.create_from_image(mapa); _txa = ImageTexture.create_from_image(agora); _txe = ImageTexture.create_from_image(treva); _sombra = treva.get_data()
	for x in [["nevoa_mapa", _tx], ["nevoa_agora", _txa], ["escuro_mapa", _txe], ["nevoa_onde", Vector4(canto.x, canto.y, 1.0 / lado.x, 1.0 / lado.y)]]: RenderingServer.global_shader_parameter_set(x[0], x[1])
func reler(n: Dictionary) -> void: if ligada: _ler(n)
# O revelado vira texto para ir junto com a mesa. O que é visto só agora não se guarda.
func guardar(n: Dictionary) -> void:
	n.mapa = texto(); n.escuro = _texto_treva(); n.onde = [canto.x, canto.y, lado.x, lado.y]; n.base = "" if base == null or base.get_data() == mapa.get_data() else Marshalls.raw_to_base64(base.save_png_to_buffer())
func texto() -> String:
	if mapa == null: return ""
	_txt = Marshalls.raw_to_base64(mapa.save_png_to_buffer()); return _txt
func _texto_treva() -> String:
	if treva == null: return ""
	tem_treva = not _vazia(treva); _escuro = Marshalls.raw_to_base64(treva.save_png_to_buffer()) if tem_treva else ""; return _escuro
static func _vazia(i: Image) -> bool: return i.get_data().count(0) == i.get_width() * i.get_height()
func _ponto(v: Vector3, k: float) -> Vector2: return (Vector2(v.x, v.z) - canto) * k
static func _dentro(q: Vector2i, i: Image) -> bool: return q.x >= 0 and q.y >= 0 and q.x < i.get_width() and q.y < i.get_height()
func revelado(v: Vector3) -> bool:
	if not ligada or mapa == null: return true
	var q := Vector2i(_ponto(v, por_m).floor()); if not _dentro(q, mapa): return not fora
	return maxf(mapa.get_pixelv(q).r, agora.get_pixelv(q).r) > 0.5
# Nada daquele retângulo foi revelado? meia: metade do tamanho, em metros.
func todo_coberto(v: Vector3, meia: Vector2, giro := 0.0) -> bool:
	for x in 5: for z in 5: var k := Vector2((x - 2) * 0.46 * meia.x, (z - 2) * 0.46 * meia.y).rotated(-deg_to_rad(giro)); if revelado(v + Vector3(k.x, 0, k.y)): return false
	return true
# Está numa área sem luz, e ninguém ali enxerga no escuro?
func no_escuro(v: Vector3) -> bool:
	if not ligada or not tem_treva or treva == null: return false
	var q := Vector2i(_ponto(v, por_e).floor()); if not _dentro(q, treva): return false
	var i := q.y * treva.get_width() + q.x; return i < _sombra.size() and _sombra[i] > 165
# Enche um contorno fechado nas fotos pedidas, linha por linha: rápido até num PC fraco.
static func _encher(pt: PackedVector2Array, fotos: Array, cor: Color) -> void:
	var w: int = fotos[0].get_width(); var h: int = fotos[0].get_height(); var y0 := INF; var y1 := -INF; var n := pt.size()
	for q in pt: y0 = minf(y0, q.y); y1 = maxf(y1, q.y)
	var a := maxi(0, ceili(y0 - 0.5)); var b := mini(h - 1, ceili(y1 - 0.5) - 1); if b < a: return
	var ls := []; for k in b - a + 1: ls.append([])
	for k in n:
		var u := pt[k]; var v := pt[(k + 1) % n]; if u.y == v.y: continue
		if u.y > v.y: var tr := u; u = v; v = tr
		var i0 := maxi(a, ceili(u.y - 0.5)); var i1 := mini(b, ceili(v.y - 0.5) - 1); var inc := (v.x - u.x) / (v.y - u.y); var x := u.x + (i0 + 0.5 - u.y) * inc
		for y in range(i0, i1 + 1): ls[y - a].append(x); x += inc
	for y in ls.size():
		var xs: Array = ls[y]; if xs.size() > 2: xs.sort()
		elif xs.size() == 2 and xs[0] > xs[1]: xs.reverse()
		for k in range(0, xs.size() - 1, 2): var xa := clampi(roundi(xs[k]), 0, w); var xb := clampi(roundi(xs[k + 1]), 0, w); if xb > xa: for f in fotos: f.fill_rect(Rect2i(xa, y + a, xb - xa, 1), cor)
# Pinta um contorno fechado. escura: mexe na escuridão em vez da névoa; lá "limpa" quer dizer clarear.
func poligono(ps: PackedVector2Array, limpa: bool, escura := false) -> void:
	if mapa == null or ps.size() < 3: return
	var pt := PackedVector2Array(); var k := por_e if escura else por_m; for v in ps: pt.append((v - canto) * k)
	_encher(pt, [treva] if escura else [mapa, base], Color(0 if limpa == escura else 1, 0, 0)); _mexeu(escura)
func _mexeu(escura: bool) -> void:
	_visto = {}; if not escura: _tx.update(mapa); return
	_luzes = {}; tem_treva = true; _sombra = treva.get_data(); _txe.update(treva)
static func roda(c: Vector3, r: float) -> PackedVector2Array:
	var l := PackedVector2Array(); for k in 64: l.append(Vector2(c.x, c.z) + Vector2.from_angle(TAU * k / 64) * r)
	return l
# O pincel do Mestre: limpa ou cobre um círculo.
func pintar(v: Vector3, raio: float, limpa: bool, escura := false) -> void: poligono(roda(v, maxf(raio, 0.6 / por_m)), limpa, escura)
func tudo(limpa: bool, escura := false) -> void:
	if mapa == null: return
	for i in ([treva] if escura else [mapa, base]): i.fill(Color(0 if limpa == escura else 1, 0, 0))
	_mexeu(escura)
# Esquece o que os olhos descobriram: volta ao que o Mestre pintou.
func recomecar() -> void: if mapa != null: mapa = base.duplicate(); _mexeu(false)
# Até onde a vista vai em cada direção, com as paredes no caminho, em pontos da foto. cone: [giro, abertura] em graus.
func _alcances(o: Vector2, raio: float, muros: Array, cone: Array, k: float) -> PackedFloat32Array:
	var r := raio * k; var n := clampi(int(r * 4.0), 180, 720); var alc := PackedFloat32Array(); alc.resize(n); alc.fill(r)
	for s in muros:
		var p0: Vector2 = s[0] - o; var p1: Vector2 = s[1] - o; if Geometry2D.get_closest_point_to_segment(Vector2.ZERO, p0, p1).length() > raio: continue
		var a0 := p0.angle(); var dif := wrapf(p1.angle() - a0, -PI, PI); var i0 := floori(minf(a0, a0 + dif) / TAU * n); var i1 := ceili(maxf(a0, a0 + dif) / TAU * n); var e := p1 - p0
		for i in range(i0, i1 + 1):
			var dv := Vector2.from_angle(TAU * i / n); var den := dv.cross(e); if absf(den) < 1e-7: continue
			var t := p0.cross(e) / den; var u := p0.cross(dv) / den; if t > 0.0 and u >= -0.002 and u <= 1.002: var j := posmod(i, n); alc[j] = minf(alc[j], (t + 0.35) * k)
	if cone.size() == 2 and cone[1] > 0.0 and cone[1] < 359.0:
		var g := Vector2(sin(deg_to_rad(cone[0])), cos(deg_to_rad(cone[0]))); var mc := cos(deg_to_rad(cone[1] * 0.5)); for i in n: if Vector2.from_angle(TAU * i / n).dot(g) < mc: alc[i] = minf(alc[i], 0.9 * k)
	return alc
# O contorno do que se enxerga dali, em metros. Serve para mostrar o alcance de um olho.
func vista(q: Array, muros: Array) -> PackedVector2Array:
	var alc := _alcances(Vector2(q[0].x, q[0].z), q[1], [] if q.size() > 5 and q[5] else muros, q.slice(2, 4), 1.0); var l := PackedVector2Array(); var n := alc.size(); for i in n: l.append(Vector2(q[0].x, q[0].z) + Vector2.from_angle(TAU * i / n) * alc[i])
	return l
# quem: [[posição, raio, giro, abertura, só enquanto está ali, atravessa parede]]; muros: [[a, b]] em metros. Devolve se algo novo foi descoberto.
func ver(quem: Array, muros: Array, memoria: bool) -> bool:
	if not ligada or mapa == null: return false
	var ch := {"q": quem, "m": muros, "x": memoria}
	if ch == _visto: return false
	_visto = ch; agora.fill(Color(0, 0, 0)); var antes := mapa.get_data(); var lembra := false
	for q in quem:
		var c := _ponto(q[0], por_m); var alc := _alcances(Vector2(q[0].x, q[0].z), q[1], [] if q.size() > 5 and q[5] else muros, q.slice(2, 4), por_m); var n := alc.size(); var pt := PackedVector2Array(); pt.resize(n); for i in n: pt[i] = c + Vector2.from_angle(TAU * i / n) * alc[i]
		var m: bool = memoria and not (q.size() > 4 and q[4]); lembra = lembra or m; _encher(pt, [agora, mapa] if m else [agora], Color(1, 0, 0))
	_txa.update(agora); var novo := lembra and mapa.get_data() != antes
	if novo: _tx.update(mapa)
	suja = suja or novo; return novo
# luzes: [[posição, raio, giro, abertura, quanto clareia de 0 a 1]]: tochas clareiam tudo, a visão no escuro deixa um pouco cinzento.
func clarear(luzes: Array, muros: Array) -> void:
	if not ligada or not tem_treva or treva == null: return
	var ch := {"l": luzes, "m": muros}; if ch == _luzes: return
	_luzes = ch; var w := treva.get_width(); var h := treva.get_height(); var b := treva.get_data()
	for q in luzes:
		var c := _ponto(q[0], por_e); var r: float = q[1] * por_e; var area := Rect2i(Vector2i(int(c.x - r), int(c.y - r)), Vector2i.ONE * (int(r * 2.0) + 2)).intersection(Rect2i(0, 0, w, h)); if area.size.x <= 0 or area.size.y <= 0: continue
		var alc := _alcances(Vector2(q[0].x, q[0].z), q[1], muros, q.slice(2, 4), por_e); var n := alc.size(); var nt := n / TAU; var f: float = q[4]
		for y in range(area.position.y, area.end.y):
			for x in range(area.position.x, area.end.x):
				var i := y * w + x; if b[i] == 0: continue
				var v := Vector2(x + 0.5, y + 0.5) - c; var d := v.length(); if d > r or d > alc[posmod(roundi(v.angle() * nt), n)]: continue
				var t := clampf((1.0 - d / r) / 0.45, 0.0, 1.0); b[i] = mini(b[i], int(255.0 * (1.0 - f * t * t * (3.0 - 2.0 * t))))
	_sombra = b; _txe.update(Image.create_from_data(w, h, false, Image.FORMAT_R8, b))
