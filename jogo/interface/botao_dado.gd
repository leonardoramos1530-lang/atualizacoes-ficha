class_name BotaoDado
extends Button
# Um botão com o desenho de um dado, nas cores do estilo escolhido, e quantos já foram juntados.
var lados := 20; var quantos := 0; var estilo := {}
func _init() -> void: focus_mode = Control.FOCUS_NONE; custom_minimum_size = Vector2(50, 54)
static func _pol(c: Vector2, r: float, n: int, g: float) -> PackedVector2Array:
	var v := PackedVector2Array(); for i in n: v.append(c + Vector2.from_angle(g + TAU * i / n) * r)
	return v
func _draw() -> void:
	var so := not estilo.is_empty(); var e: Dictionary = estilo if so else Dado.do_lado(Dados.cfg.dados.get("est", {}), lados); var c := Vector2(size.x / 2, size.y / 2 - (0 if so else 5)); var r := minf(size.x, size.y) * (0.40 if so else 0.36); var a := Color(e.corpo); var b := Color(e.corpo2); var l := Color(e.aresta); var f: PackedVector2Array; var den: PackedVector2Array; var n := 6; var g := -PI / 2
	match lados:
		4: n = 3; c.y += r * 0.18; r *= 1.08
		6: n = 4; g = PI / 4; r *= 1.05
		8: n = 4
		10, 100: n = 4
		12: n = 10
	f = _pol(c, r, n, g); if lados in [8, 10, 100]: for i in f.size(): f[i] = c + (f[i] - c) * Vector2(0.86 if lados == 8 else 0.98, 1.0)
	draw_colored_polygon(f, b.lerp(a, 0.45))      # fundo, e por cima as faces que pegam luz
	match lados:
		20: den = _pol(c, r * 0.60, 3, g); draw_colored_polygon(PackedVector2Array([f[0], den[0], den[2], f[5]]), a.lerp(b, 0.25)); draw_colored_polygon(den, a); for i in 3: draw_line(den[i], f[i * 2], Color(l, 0.8), 1.2, true); draw_line(den[i], f[(i * 2 + 1) % 6], Color(l, 0.5), 1.0, true); draw_line(den[i], f[(i * 2 + 5) % 6], Color(l, 0.5), 1.0, true)
		12: den = _pol(c, r * 0.62, 5, g); draw_colored_polygon(den, a); for i in 5: draw_line(den[i], f[i * 2], Color(l, 0.8), 1.2, true)
		8: den = PackedVector2Array([f[0], c + Vector2(r * 0.80, r * 0.34), c + Vector2(-r * 0.80, r * 0.34)]); draw_colored_polygon(den, a)
		10, 100: den = PackedVector2Array([f[0], c + Vector2(r * 0.56, r * 0.22), c + Vector2(0, r * 0.58), c + Vector2(-r * 0.56, r * 0.22)]); draw_colored_polygon(den, a); draw_line(den[1], f[1], Color(l, 0.7), 1.0, true); draw_line(den[3], f[3], Color(l, 0.7), 1.0, true); draw_line(den[2], f[2], Color(l, 0.7), 1.0, true)
		_: den = f; draw_colored_polygon(f, a.lerp(b, 0.12))
	if not den.is_empty(): var d := den.duplicate(); d.append(d[0]); draw_polyline(d, Color(l, 0.9), 1.2, true)
	var h := f.duplicate(); h.append(h[0]); draw_polyline(h, l, 1.8, true); var fo := Tema.fonte("b"); var t := "%" if lados == 100 else str(lados); var tm := 13 if so else 14; var w := fo.get_string_size(t, 0, -1, tm).x; var o := c + Vector2(-w / 2, tm * 0.36 + (r * 0.14 if lados in [4] else 0.0)); draw_string_outline(fo, o, t, 0, -1, tm, 3, Color(b, 0.7)); draw_string(fo, o, t, 0, -1, tm, Color(e.numero))
	if so: return
	var r2 := "d%d" % lados if lados != 100 else "d%"; w = Tema.fonte("r").get_string_size(r2, 0, -1, 12).x; draw_string(Tema.fonte("r"), Vector2(size.x / 2 - w / 2, size.y - 5), r2, 0, -1, 12, Tema.SUAVE)
	if quantos > 0: var k := Vector2(size.x - 11, 11); draw_circle(k, 9.5, Tema.DESTAQUE, true, -1, true); var s := str(quantos); w = fo.get_string_size(s, 0, -1, 13).x; draw_string(fo, k + Vector2(-w / 2, 4.6), s, 0, -1, 13, Tema.NO_DESTAQUE)
