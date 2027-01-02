class_name Andares
# Subir e descer de andar: acha a construção debaixo de uma peça, seja do mundo ou da mesa, e onde as escadas dela chegam.
static var _pl := {}
static func planta(n: String) -> Dictionary:      # de uma peça pronta ({} = não é construção com andares)
	if not _pl.has(n): var h := Predio.ficha(n.trim_prefix("pronto:p_").trim_prefix("pronto:o_")) if n.begins_with("pronto:p_") or n.begins_with("pronto:o_") else {}; _pl[n] = Predio.planta_de(h) if not h.is_empty() else {}
	return _pl[n]
# {casa ou peca, pl, tr: da planta ao mundo, corte, an}
static func aqui(p, v: Vector3) -> Dictionary:
	var c: Dictionary = p.cena.mundo.casa_em(v.x, v.z) if p.cena.mundo.ligado else {}
	if not c.is_empty() and c.has("pl"): return {"casa": c.ch, "pl": c.pl, "tr": Predio.lugar_de(c, c.y), "corte": int(c.get("corte", 0)), "an": int(c.pl.an)}
	for id in p.doc.pecas:
		var q: Dictionary = p.doc.pecas[id]; if q.tipo != "modelo" or int(q.virar) != 0 or not p.cena.nos.has(id): continue
		var pl := planta(q.item); if pl.is_empty(): continue
		var tr: Transform3D = p.cena.nos[id].da_figura(); var w := tr.affine_inverse() * v
		if (pl.ret as Rect2).has_point(Vector2(w.x, w.z)) and w.y > -1.0 and w.y < pl.topo + 1.0: var h := Predio.ficha(q.item.trim_prefix("pronto:p_").trim_prefix("pronto:o_")); return {"peca": id, "pl": pl, "tr": tr, "corte": int(q.corte) if int(q.corte) > 0 else int(h.get("corte", 0)), "an": int(pl.an)}
	return {}
static func em_que(c: Dictionary, v: Vector3) -> int:
	var w: Vector3 = (c.tr as Transform3D).affine_inverse() * v; var n := 0; for k in c.an: if w.y > c.pl.ys[k] - 0.6: n = k
	return n
# Para onde vai quem está em v e muda para o andar n: o pé ou o alto da escada.
static func chegada(c: Dictionary, v: Vector3, n: int, sobe: bool) -> Vector3:
	var e: Rect2 = c.pl.esc; var r: Rect2 = c.pl.ret; var x := e.get_center().x if e.size.x > 0.1 else r.get_center().x; var z := (e.position.y - 0.75 if sobe else e.end.y + 0.75) if e.size.x > 0.1 else r.get_center().y
	if z < r.position.y + 0.6 or z > r.end.y - 0.6: z = clampf(z, r.position.y + 0.7, r.end.y - 0.7); x += (1.2 if x < r.get_center().x else -1.2)
	return (c.tr as Transform3D) * Vector3(x, c.pl.ys[n] + 0.01, z)
