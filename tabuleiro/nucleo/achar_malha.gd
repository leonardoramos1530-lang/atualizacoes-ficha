class_name AcharMalha
# Acha a malha desenhada numa imagem de mapa: o lado do quadrado e onde ela começa, com precisão menor que um ponto.
# Soma, coluna por coluna e linha por linha, o quanto cada uma parece um risco fino; depois procura o espaçamento que se repete nas duas direções.
# Roda fora da tela principal. Devolve {} quando não há malha: melhor dizer que não achou do que inventar.

const MINIMO := 7.0      # abaixo disto é coincidência do desenho (os mapas sem malha ficam em 4 ou 5, os com malha passam de 9)

# Quanto cada coluna (em_x) ou linha parece um risco fino: positivo = mais escura que as vizinhas.
static func perfil(b: PackedByteArray, w: int, h: int, em_x: bool) -> PackedFloat32Array:
	var n := w if em_x else h; var m := h if em_x else w; var pa := 1 if em_x else w; var pb := w if em_x else 1; var r := PackedFloat32Array(); r.resize(n); var salto := maxi(1, m / 420); var vez := 0
	for j in range(salto / 2, m, salto):
		var o := j * pb; vez += 1
		for i in range(2, n - 2):
			var k := o + i * pa; var e := b[k - 2 * pa]; var d := b[k + 2 * pa]; var v := (e + d) * 0.5 - b[k]
			if v == 0.0: continue
			var bo := absi(e - d) * 0.5      # na beira de um desenho os dois lados são diferentes: não conta
			if v > bo: r[i] += minf(v - bo, 6.0)
			elif v < -bo: r[i] -= minf(-v - bo, 6.0)
	for i in n: r[i] /= maxi(1, vez)
	return _limpa(r)
static func _largura(p: PackedFloat32Array) -> Vector2:      # o meio e a variação de costume, sem se impressionar com os picos
	var z := Array(p); z.sort(); var n := z.size(); var med: float = z[n / 2]; z = z.map(func(v): return absf(v - med)); z.sort(); return Vector2(med, 1.4826 * float(z[n / 2]) + 0.001)
static func _limpa(p: PackedFloat32Array) -> PackedFloat32Array:
	var n := p.size(); var r := PackedFloat32Array(); r.resize(n); var c := PackedFloat32Array(); c.resize(n); var l := _largura(p); var so := 0.0; var q := 0
	for i in n: c[i] = clampf(p[i], l.x - l.y * 1.5, l.x + l.y * 1.5)      # a média em volta não pode subir por causa da própria linha
	for i in mini(8, n): so += c[i]; q += 1
	for i in n:
		r[i] = p[i] - so / q
		if i + 8 < n: so += c[i + 8]; q += 1
		if i - 7 >= 0: so -= c[i - 7]; q -= 1
	var s := _largura(r).y
	for i in n: r[i] = clampf(r[i] / s, -8.0, 8.0)
	return r
# Dobra o perfil a cada t pontos: [melhor soma, onde, a dobra inteira].
static func _dobra(p: PackedFloat32Array, t: float, sg: float) -> Array:
	var m := maxi(4, roundi(t)); var s := PackedFloat32Array(); s.resize(m); var q := PackedFloat32Array(); q.resize(m); var k := m / t; var x := 0.0; var fm := float(m)
	for v in p:
		var i := int(x); var f := x - i; var j := i + 1 if i + 1 < m else 0
		s[i] += v * (1.0 - f); q[i] += 1.0 - f; s[j] += v * f; q[j] += f; x += k
		while x >= fm: x -= fm
	var me := -INF; var on := 0
	for i in m:
		s[i] = s[i] * sg / maxf(q[i], 0.001)
		if s[i] > me: me = s[i]; on = i
	var a := s[(on + m - 1) % m]; var c := s[(on + 1) % m]; var d := a - 2.0 * me + c; var fi := clampf(0.5 * (a - c) / d, -0.5, 0.5) if absf(d) > 0.0001 else 0.0      # entre um ponto e outro
	return [me, fposmod((on + fi) / m * t, t), s, on]
static func _nota(px: PackedFloat32Array, py: PackedFloat32Array, t: float, sg: float) -> Array:
	var a := _dobra(px, t, sg); var b := _dobra(py, t, sg); var x: float = a[0] * sqrt(px.size() / t); var y: float = b[0] * sqrt(py.size() / t); return [minf(x, y) + 0.15 * maxf(x, y), t, a, b, sg]
# Aperta o lado até bater nas duas pontas da imagem.
static func _aperta(px: PackedFloat32Array, py: PackedFloat32Array, me: Array, g: int) -> Array:
	for passo in [0.1, 0.025, 0.006]:
		var c: float = 1.0 / me[1]; var l: float = passo / g
		for k in range(-5, 6): var z := _nota(px, py, 1.0 / (c + l * k), me[4]); if z[0] > me[0]: me = z
	return me
# img: qualquer imagem. perto: lado aproximado em pontos dela (0 = procura tudo). Devolve {n, fx, fy, nota, escura}: n = quadrados na largura; fx e fy = onde cai a primeira linha, em quadrados.
static func achar(img: Image, perto := 0.0) -> Dictionary:
	if img == null or img.is_empty() or mini(img.get_width(), img.get_height()) < 60: return {}
	var i: Image = img.duplicate(); if i.is_compressed(): i.decompress()
	i.clear_mipmaps(); var ow := i.get_width(); i.convert(Image.FORMAT_L8)
	while maxi(i.get_width(), i.get_height()) > 3000: i.shrink_x2()
	var w := i.get_width(); var h := i.get_height(); var b := i.get_data(); var px := perfil(b, w, h, true); var py := perfil(b, w, h, false); var g := maxi(w, h)
	var f0 := 3.0 / mini(w, h); var f1 := 1.0 / 9.0; var pf := 1.0 / (4.0 * g); if perto > 0.0: perto *= float(w) / ow; f0 = 1.0 / (perto * 1.12); f1 = 1.0 / (perto * 0.88); pf *= 0.5
	var me := [0.0]; var f := f0
	while f <= f1:
		for sg in [1.0, -1.0]: var z := _nota(px, py, 1.0 / f, sg); if z[0] > me[0]: me = z
		f += pf
	# a procura grossa pode cair num múltiplo: aperta cada um e fica com o melhor
	var me0: float = me[1] if me.size() > 1 else 0.0
	if me0 > 0.0: for mu in [1.0, 2.0, 3.0, 0.5] if perto <= 0.0 else [1.0]: var z := _aperta(px, py, _nota(px, py, me0 * mu, me[4]), g) if me0 * mu >= 8.5 and me0 * mu < mini(w, h) / 2.5 else [0.0]; if z[0] > me[0]: me = z
	if me[0] < (MINIMO if perto <= 0.0 else MINIMO * 0.6): return {}
	# a linha do meio também existe? então o quadrado é a metade (ou um terço)
	if perto <= 0.0:
		for dv in [2, 3]:
			if me[1] / dv < 9.0: continue
			var todas := true
			for d in [me[2], me[3]]:
				var s: PackedFloat32Array = d[2]; var m := s.size()
				for k in range(1, dv): var c: int = d[3] + roundi(float(m * k) / dv); if maxf(maxf(s[posmod(c - 1, m)], s[posmod(c, m)]), s[posmod(c + 1, m)]) < d[0] * 0.5: todas = false
			if todas: var t: float = me[1] / dv; me = _nota(px, py, t, me[4]); break
	me = _aperta(px, py, me, g)
	var t: float = me[1]; var n := w / t; var ny := h / t; var fx := fposmod((me[2][1] + 0.5) / t, 1.0); var fy := fposmod((me[3][1] + 0.5) / t, 1.0); var nota: float = me[0]; var esc: bool = me[4] > 0.0
	if absf(n - roundf(n)) < 0.07 and absf(fx - roundf(fx)) < 0.06: n = roundf(n); fx = 0.0      # o mapa foi feito com quadrados inteiros: fica exato
	if absf(ny - roundf(ny)) < 0.12 and absf(fy - roundf(fy)) < 0.06: fy = 0.0
	return {"n": n, "fx": fx, "fy": fy, "nota": nota, "escura": esc}
# O arquivo inteiro, sem o limite de tamanho das texturas.
static func do_item(id: String, perto := 0.0) -> Dictionary:
	var a := Dados.pasta_item(id) + "/imagem"; a += ".png" if FileAccess.file_exists(a + ".png") else ".webp"; return achar(Image.load_from_file(a), perto) if FileAccess.file_exists(a) else {}
