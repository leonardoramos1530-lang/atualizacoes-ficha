class_name Recorte
# Transforma uma imagem em token: tira o fundo, acha o contorno e guarda os dois prontos na biblioteca.

const LADO := 2048               # tamanho da imagem guardada, para quem nunca mexeu nas opções
const ORIGEM := 4096             # a imagem do Mestre é guardada até este tamanho: dá para refazer o token sem perder nada
const CAMPO := 256               # mapa de distância até a figura: o contorno sai dele, na placa de vídeo
const LONGE := 0.12              # distância máxima guardada no mapa, em partes do lado maior
const FORMAS := [["figura", "Em pé", "token"], ["recorte", "Deitado", "partes"], ["redonda", "Redondo", "area"], ["quadrada", "Quadrado", "imagem"]]

static func lado_max() -> int: return clampi(int(Dados.cfg.get("token_lado", LADO)), 512, ORIGEM)
# Onde o fundo é procurado: quanto mais pontos, mais fina a beirada. PC de poucos núcleos usa menos.
static func mascara() -> int: return 768 if OS.get_processor_count() > 4 else 512
static func abrir(arq: String, mx := ORIGEM) -> Image:
	var i := Image.load_from_file(arq)
	if i == null or i.is_empty(): return null
	return _caber(i, mx)
static func _caber(i: Image, lado: int) -> Image:
	if i.is_compressed(): i.decompress()
	if i.has_mipmaps(): i.clear_mipmaps()
	i.convert(Image.FORMAT_RGBA8); var k := float(lado) / maxi(i.get_width(), i.get_height())
	if k < 1.0: i.resize(maxi(1, int(i.get_width() * k)), maxi(1, int(i.get_height() * k)), Image.INTERPOLATE_LANCZOS)
	return i
# A imagem já vem recortada?
static func recortada(i: Image) -> bool:
	var m: Image = i.duplicate(); m.resize(48, 48, Image.INTERPOLATE_BILINEAR); var n := 0
	for a in 48:
		for q in [Vector2i(a, 0), Vector2i(a, 47), Vector2i(0, a), Vector2i(47, a)]: n += int(m.get_pixelv(q).a < 0.3)
	return n > 40
# Some com o fundo: parte das bordas e apaga tudo o que for parecido com elas. tol de 0 a 1. Devolve [máscara, largura, altura], 255 = fica.
static func _fundo(i: Image, tol: float) -> Array:
	var m: Image = i.duplicate(); var k := minf(1.0, float(mascara()) / maxi(m.get_width(), m.get_height())); var w := maxi(2, int(m.get_width() * k)); var h := maxi(2, int(m.get_height() * k)); m.resize(w, h, Image.INTERPOLATE_LANCZOS if k < 0.5 else Image.INTERPOLATE_BILINEAR)
	var d := m.get_data(); var lim := int(pow(tol, 1.3) * 60000.0) + 60; var ma := PackedByteArray(); ma.resize(w * h); ma.fill(255); var pilha := PackedInt32Array(); var origem := PackedInt32Array(); origem.resize(w * h)
	for x in w: pilha.append(x); pilha.append((h - 1) * w + x)
	for y in h: pilha.append(y * w); pilha.append(y * w + w - 1)
	for q in pilha: ma[q] = 0; origem[q] = q
	var solto := int(lim * 0.22 * clampf(384.0 / maxi(w, h), 0.5, 1.0)); var fim := w * h      # de um ponto para o vizinho a cor muda pouco: acompanha fundo em degradê
	while not pilha.is_empty():
		var q := pilha[pilha.size() - 1]; pilha.remove_at(pilha.size() - 1); var x := q % w; var og := origem[q]; var o := og * 4; var a := q * 4
		for v: int in [q - 1 if x > 0 else -1, q + 1 if x < w - 1 else -1, q - w, q + w]:
			if v < 0 or v >= fim or ma[v] == 0: continue
			var b := v * 4
			if d[b + 3] > 40:
				if d[o + 3] <= 40: continue      # já era transparente daqui para fora: a figura não é fundo
				var r := d[b] - d[o]; var g := d[b + 1] - d[o + 1]; var z := d[b + 2] - d[o + 2]
				if r * r + g * g + z * z > lim: continue
				r = d[b] - d[a]; g = d[b + 1] - d[a + 1]; z = d[b + 2] - d[a + 2]
				if r * r + g * g + z * z > solto: continue
			ma[v] = 0; origem[v] = og; pilha.append(v)
	# sobras soltas pelo fundo (sujeira, marca d'água) somem junto
	var visto := PackedByteArray(); visto.resize(fim); var ilhas := []; var maior := 0
	for q0 in fim:
		if ma[q0] == 0 or visto[q0]: continue
		var l := PackedInt32Array([q0]); visto[q0] = 1; var n := 0
		while n < l.size():
			var q := l[n]; n += 1; var x := q % w
			for v: int in [q - 1 if x > 0 else -1, q + 1 if x < w - 1 else -1, q - w, q + w]:
				if v >= 0 and v < fim and ma[v] and not visto[v]: visto[v] = 1; l.append(v)
		ilhas.append(l); maior = maxi(maior, l.size())
	for l in ilhas:
		if l.size() < maior * 0.02: for q in l: ma[q] = 0
	return [ma, w, h]

# A parte pesada, feita uma vez por imagem: corta as sobras, abre margem e calcula o mapa de distância. Contorno, cores e base não passam por aqui.
# Devolve {imagem, masc (ou null), campo, med: [x, y, largura, altura] da figura dentro da imagem} ou {} se não sobrou nada.
# O fundo é tirado na imagem inteira; só a figura que sobrou é reduzida para caber em lado_max(). Assim quem ocupa pouco da foto não perde definição.
static func preparar(orig: Image, tirar: bool, tol: float, brilho := 1.0) -> Dictionary:
	var i: Image = orig.duplicate(); i.clear_mipmaps(); i.convert(Image.FORMAT_RGBA8); var ur := i.get_used_rect(); var masc: Image = null
	if tirar and not recortada(i):      # se já veio recortada, não há fundo a tirar
		var f := _fundo(i, tol); var ma: PackedByteArray = f[0]; var w: int = f[1]; var h: int = f[2]; var x0 := w; var y0 := h; var x1 := -1; var y1 := -1
		for y in h:
			var a := ma.find(255, y * w)
			if a < 0 or a >= (y + 1) * w: continue
			y0 = mini(y0, y); y1 = y; x0 = mini(x0, a - y * w); x1 = maxi(x1, ma.rfind(255, (y + 1) * w - 1) - y * w)
		if x1 - x0 < 3 or y1 - y0 < 3: return {}
		masc = Image.create_from_data(w, h, false, Image.FORMAT_L8, ma); masc.resize(maxi(1, w * 2 / 3), maxi(1, h * 2 / 3), Image.INTERPOLATE_BILINEAR); masc.resize(i.get_width(), i.get_height(), Image.INTERPOLATE_CUBIC)      # borda macia
		var k := Vector2(float(i.get_width()) / w, float(i.get_height()) / h); ur = Rect2i(Vector2i(int(x0 * k.x), int(y0 * k.y)), Vector2i(ceili((x1 - x0 + 1) * k.x), ceili((y1 - y0 + 1) * k.y))).intersection(Rect2i(Vector2i.ZERO, i.get_size()))
	if ur.size.x < 4 or ur.size.y < 4: return {}
	var re := float(lado_max()) / (maxi(ur.size.x, ur.size.y) * 1.2 + 4.0)
	if re < 1.0:      # corta com folga, reduz e acerta o retângulo
		var fo := ur.grow(8).intersection(Rect2i(Vector2i.ZERO, i.get_size())); var nv := Vector2i(maxi(4, roundi(fo.size.x * re)), maxi(4, roundi(fo.size.y * re))); var kr := Vector2(nv) / Vector2(fo.size)
		i = i.get_region(fo); i.fix_alpha_edges(); i.resize(nv.x, nv.y, Image.INTERPOLATE_LANCZOS)
		if masc: masc = masc.get_region(fo); masc.resize(nv.x, nv.y, Image.INTERPOLATE_LANCZOS)
		ur = Rect2i(Vector2i((Vector2(ur.position - fo.position) * kr).floor()), Vector2i((Vector2(ur.size) * kr).ceil())).intersection(Rect2i(Vector2i.ZERO, nv))
	if not is_equal_approx(brilho, 1.0): i.adjust_bcs(brilho, 1.0, 1.0)
	var mg := ceili(0.1 * maxi(ur.size.x, ur.size.y)) + 2; var tam := ur.size + Vector2i.ONE * mg * 2; var c := Image.create(tam.x, tam.y, false, Image.FORMAT_RGBA8); c.blit_rect(i, ur, Vector2i(mg, mg)); c.fix_alpha_edges()
	if masc: var mc := Image.create(tam.x, tam.y, false, Image.FORMAT_L8); mc.blit_rect(masc, ur, Vector2i(mg, mg)); masc = mc
	return {"imagem": c, "masc": masc, "campo": _campo(c, masc), "med": [mg, mg, ur.size.x, ur.size.y]}

# Gira (em quartos de volta) e espelha a imagem do Mestre. A original nunca é mudada.
static func virada(o: Image, e: Dictionary) -> Image:
	var g := posmod(int(e.get("gira", 0)), 4); var esp: bool = e.get("espelha", false)
	if g == 0 and not esp: return o
	var i: Image = o.duplicate(); i.clear_mipmaps()
	if g == 1: i.rotate_90(CLOCKWISE)
	elif g == 2: i.rotate_180()
	elif g == 3: i.rotate_90(COUNTERCLOCKWISE)
	if esp: i.flip_x()
	return i
# O token redondo ou quadrado: aproxima, move, clareia e põe o anel. Sem nada disso, a imagem vai inteira, como sempre foi.
static func enquadrar(o: Image, e: Dictionary, aro: Image) -> Dictionary:
	var zo := maxf(1.0, float(e.get("zoom", 1.0))); var px := clampf(float(e.get("px", 0.0)), -1.0, 1.0); var py := clampf(float(e.get("py", 0.0)), -1.0, 1.0); var br := float(e.get("brilho", 1.0)); var i: Image
	if aro == null and zo < 1.001 and absf(px) < 0.001 and absf(py) < 0.001: i = o.duplicate()
	else:
		var w := float(o.get_width()); var h := float(o.get_height()); var me := minf(w, h); var s := me / zo; var cy := me * 0.5 + maxf(0.0, h - w) * 0.18      # o rosto costuma ficar em cima
		var x := (w - s) * 0.5 * (1.0 + px); var y := lerpf(cy - s * 0.5, h - s if py > 0.0 else 0.0, absf(py)); i = o.get_region(Rect2i(Vector2i(clampi(int(x), 0, int(w - s)), clampi(int(y), 0, int(h - s))), Vector2i.ONE * maxi(4, int(s))))
	i = _caber(i, lado_max())
	if not is_equal_approx(br, 1.0): i.adjust_bcs(br, 1.0, 1.0)
	if aro:
		var l := maxi(i.get_width(), 1024); if i.get_width() < l: i.resize(l, l, Image.INTERPOLATE_CUBIC)      # foto pequena cresce para o anel sair nítido
		var a: Image = aro.duplicate(); if a.get_width() != i.get_width(): a.resize(i.get_width(), i.get_height(), Image.INTERPOLATE_LANCZOS)
		i.blend_rect(a, Rect2i(Vector2i.ZERO, a.get_size()), Vector2i.ZERO)
	return {"imagem": i}
# O anel, desenhado em SVG: sai nítido em qualquer tamanho. Redondo ou quadrado, na cor escolhida.
const ANEIS := [["", "Sem"], ["liso", "Liso"], ["duplo", "Duplo"], ["folhas", "Folhas"], ["runas", "Runas"]]
const RUNAS := ["M-1.500 2.600V-2.600L1.500 -0.800L-1.500 1", "M0 2.600V-2.600M-1.700 -1L0 -2.600L1.700 -1", "M-1.600 2.600V-2.600L1.600 2.600V-2.600", "M-1.500 -2.600L1.500 0L-1.500 2.600", "M0 2.600V-2.600M-1.700 -1.600L1.700 1.200", "M-1.600 2.600V-2.600M1.600 2.600V-2.600M-1.600 -0.900L1.600 0.900", "M0 -2.600L1.700 0L0 2.600L-1.700 0Z", "M0 2.600V0L-1.700 -2.600M0 0L1.700 -2.600"]
static var _aros := {}
static func anel(estilo: String, cor: String, quadrado: bool, pontos: int) -> Image:
	if estilo == "": return null
	var ch := "%s|%s|%s|%d" % [estilo, cor, quadrado, pontos]; if _aros.has(ch): return _aros[ch]
	var i := Image.new(); if i.load_svg_from_string(anel_svg(estilo, cor, quadrado), pontos / 100.0) != OK: return null
	i.convert(Image.FORMAT_RGBA8); if _aros.size() > 8: _aros.clear()
	_aros[ch] = i; return i
static func anel_svg(estilo: String, cor: String, quadrado: bool) -> String:
	var c := Color(cor); var cl := "#" + c.lightened(0.55).to_html(false); var me := "#" + c.to_html(false); var es := "#" + c.darkened(0.55).to_html(false); var s := "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 100 100' width='100' height='100'><defs><linearGradient id='g' gradientUnits='userSpaceOnUse' x1='8' y1='4' x2='92' y2='96'><stop offset='0' stop-color='%s'/><stop offset='.35' stop-color='%s'/><stop offset='.62' stop-color='%s'/><stop offset='.82' stop-color='%s'/><stop offset='1' stop-color='%s'/></linearGradient></defs>" % [cl, me, es, me, es]
	var tr := func(r: float, w: float, tinta: String, op: float) -> String:      # um traço em volta: r do centro até o meio dele
		if quadrado: return "<rect x='%.2f' y='%.2f' width='%.2f' height='%.2f' rx='1.5' fill='none' stroke='%s' stroke-width='%.2f' stroke-opacity='%.2f'/>" % [50.0 - r, 50.0 - r, r * 2.0, r * 2.0, tinta, w, op]
		return "<circle cx='50' cy='50' r='%.2f' fill='none' stroke='%s' stroke-width='%.2f' stroke-opacity='%.2f'/>" % [r, tinta, w, op]
	var g := "url(#g)"
	match estilo:
		"liso": s += tr.call(46.4, 7.4, "#000", 0.85) + tr.call(46.8, 5.6, g, 1.0) + tr.call(48.9, 0.5, "#fff", 0.45) + tr.call(44.4, 0.5, "#fff", 0.25)
		"duplo": s += tr.call(45.2, 9.8, "#0d0b0a", 0.9) + tr.call(48.0, 3.0, g, 1.0) + tr.call(42.6, 1.8, g, 1.0) + tr.call(49.1, 0.4, "#fff", 0.45)
		_:
			s += tr.call(45.2, 9.8, "#0d0b0a", 0.94) + tr.call(49.2, 1.4, g, 1.0) + tr.call(41.0, 1.4, g, 1.0)
			for x in _lugares_do_anel(quadrado, 9 if quadrado else 30):
				if estilo == "folhas": s += "<g transform='translate(%.2f %.2f) rotate(%.2f)'><path d='M-3.600 1.900C-2.400 -1.900 1.400 -2.700 4.300 -1.500C2.600 1.300 -0.600 2.900 -3.600 1.900Z' fill='url(#f)' stroke='#0d0b0a' stroke-width='.3'/><path d='M-3.200 1.600L3.200 -1.100' stroke='%s' stroke-width='.45' fill='none'/></g>" % [x[0], x[1], x[2], es]
				else: s += "<g transform='translate(%.2f %.2f) rotate(%.2f) scale(.95)'><path d='%s' fill='none' stroke='%s' stroke-width='.95' stroke-linecap='round' stroke-linejoin='round'/></g>" % [x[0], x[1], x[2], RUNAS[(x[3] * 5 + x[3] / 8) % RUNAS.size()], cl]
	return s.replace("url(#f)", me) + "</svg>"
# [x, y, giro, número] de cada enfeite em volta.
static func _lugares_do_anel(quadrado: bool, n: int) -> Array:
	var r := []
	if not quadrado:
		for k in n: var a := TAU * k / n; r.append([50.0 + sin(a) * 45.1, 50.0 - cos(a) * 45.1, rad_to_deg(a), k])
		return r
	for l in 4:
		for k in n: var v := Vector2((k + 0.5) / n * 84.0 - 42.0, -45.1).rotated(PI / 2 * l); r.append([50.0 + v.x, 50.0 + v.y, 90.0 * l, l * n + k])
	return r

static func _campo(c: Image, masc: Image) -> Image:
	var k := float(CAMPO) / maxi(c.get_width(), c.get_height()); var w := maxi(4, int(c.get_width() * k)); var h := maxi(4, int(c.get_height() * k)); var p: Image = c.duplicate(); p.resize(w, h, Image.INTERPOLATE_BILINEAR); var d := p.get_data(); var md := PackedByteArray()
	if masc: var q: Image = masc.duplicate(); q.resize(w, h, Image.INTERPOLATE_BILINEAR); md = q.get_data()
	var t := PackedFloat32Array(); t.resize(w * h)
	for q in w * h:
		var a := d[q * 4 + 3] / 255.0
		if masc: a = minf(a, md[q] / 255.0)
		t[q] = 1.0 - a if a > 0.2 else 999.0
	for y in h:
		for x in w:
			var q := y * w + x; var v := t[q]
			if v == 0.0: continue
			if x > 0: v = minf(v, t[q - 1] + 1.0)
			if y > 0:
				v = minf(v, t[q - w] + 1.0)
				if x > 0: v = minf(v, t[q - w - 1] + 1.4142)
				if x < w - 1: v = minf(v, t[q - w + 1] + 1.4142)
			t[q] = v
	var s := PackedByteArray(); s.resize(w * h * 4); s.fill(255); var esc := 255.0 / (LONGE * CAMPO)
	for y in range(h - 1, -1, -1):
		for x in range(w - 1, -1, -1):
			var q := y * w + x; var v := t[q]
			if v > 0.0:
				if x < w - 1: v = minf(v, t[q + 1] + 1.0)
				if y < h - 1:
					v = minf(v, t[q + w] + 1.0)
					if x > 0: v = minf(v, t[q + w - 1] + 1.4142)
					if x < w - 1: v = minf(v, t[q + w + 1] + 1.4142)
				t[q] = v
			s[q * 4 + 3] = maxi(0, 255 - int(v * esc))
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, s)

# A beirada do token, para a lateral ter espessura: poucos pontos, só no lugar certo.
static func beirada(campo: Image, dist: float) -> Array:
	var b := BitMap.new(); b.create_from_image_alpha(campo, clampf(1.0 - dist / LONGE, 0.02, 0.98)); var t := Vector2(campo.get_size()); var r := []
	for q in b.opaque_to_polygons(Rect2i(Vector2i.ZERO, campo.get_size()), 1.2):
		if absf(_area(q)) < 24.0: continue
		var s := PackedVector2Array(); var n: int = q.size()
		for j in n: var u: Vector2 = q[j]; var v: Vector2 = q[(j + 1) % n]; s.append(u.lerp(v, 0.25) / t); s.append(u.lerp(v, 0.75) / t)
		r.append(s)
	return r
static func _area(q: PackedVector2Array) -> float:
	var a := 0.0
	for j in q.size(): var u := q[j]; var v := q[(j + 1) % q.size()]; a += u.x * v.y - v.x * u.y
	return a / 2.0

# ---------------------------------------------------------------- Guardar: a peça já aparece; os arquivos são gravados por trás
static var _gravando := []       # [tarefa, pasta]
static func esperar(pasta := "") -> void:
	for t in _gravando.duplicate(): if pasta == "" or t[1] == pasta or WorkerThreadPool.is_task_completed(t[0]): WorkerThreadPool.wait_for_task_completion(t[0]); _gravando.erase(t)
static func com_mip(i: Image) -> Image: var c: Image = i.duplicate(); c.generate_mipmaps(); return c
# Põe as imagens de um token na memória, prontas para desenhar.
static func na_memoria(id: String, r: Dictionary, verso: Image) -> void:
	if not r.has("tx") and int(Dados.cfg.get("textura", 0)) > 0 and maxi(r.imagem.get_width(), r.imagem.get_height()) > int(Dados.cfg.textura): r.mip = com_mip(PecaCena.encolher(r.imagem.duplicate()))      # o limite deste PC vale também para o token que acabou de nascer
	if not r.has("tx"): r.tx = ImageTexture.create_from_image(r.mip if r.has("mip") else com_mip(r.imagem)); r.erase("mip"); r.tc = ImageTexture.create_from_image(r.campo) if r.get("campo") else null; r.tm = ImageTexture.create_from_image(com_mip(r.masc)) if r.get("masc") else null
	TokenMalha.esquecer(id); PecaCena.texs[id] = r.tx; PecaCena.texs[id + "/campo"] = r.tc; PecaCena.texs[id + "/masc"] = r.tm; PecaCena.texs.erase(id + "/verso")
	if r.get("campo"): TokenMalha.campos[id] = r.campo
	if verso: PecaCena.texs[id + "/verso"] = ImageTexture.create_from_image(com_mip(verso))
static func medidas(r: Dictionary, verso: Image) -> Dictionary:
	var w: int = r.imagem.get_width(); var h: int = r.imagem.get_height(); return {"v": 2, "largura": w, "altura": h, "verso": verso != null, "med": r.get("med", [0, 0, w, h]), "masc": r.get("masc") != null}
# d: nome, formato, contorno, borda, base, base_forma, tamanho, vinculo. r: o que preparar() devolveu (ou {imagem} nos formatos sem recorte).
static func guardar(r: Dictionary, orig: Image, verso: Image, d: Dictionary, id := "") -> Dictionary:
	var it := d.merged(medidas(r, verso), true); it.erase("poli"); it.id = id if id != "" else Dados.novo_id(); it.tipo = "token"
	it.favorito = d.get("favorito", false); it.criado = d.get("criado", Time.get_datetime_string_from_system(false, true).left(16)); it.origem = d.get("origem", "")
	var pasta := Dados.pasta_item(it.id); esperar(pasta); DirAccess.make_dir_recursive_absolute(pasta); DirAccess.remove_absolute(pasta + "/miniatura.png"); na_memoria(it.id, r, verso); PecaCena.infos[it.id] = it; Dados.salvar_item(it)
	_gravando.append([WorkerThreadPool.add_task(_gravar.bind(pasta, {"imagem": r.imagem, "campo": r.get("campo"), "masc": r.get("masc")}, orig, verso)), pasta]); return it
static func _gravar(pasta: String, r: Dictionary, orig: Image, verso: Image) -> void:
	if r.imagem.save_png(pasta + "/imagem.png") == OK: DirAccess.remove_absolute(pasta + "/imagem.webp")
	if r.campo: r.campo.save_png(pasta + "/campo.png")
	if r.masc: r.masc.save_png(pasta + "/masc.png")
	else: DirAccess.remove_absolute(pasta + "/masc.png")
	if orig: orig.save_webp(pasta + "/original.webp", maxi(orig.get_width(), orig.get_height()) > LADO, 0.96)      # as muito grandes perdem um quase nada, ou gravar levaria meio minuto
	if verso: verso.save_webp(pasta + "/verso.webp", false)
# Tokens feitos na 6.1 guardavam o contorno em milhares de pontos: passam para o jeito novo na primeira vez que são usados.
static func renovar(it: Dictionary) -> Dictionary:
	if it.get("tipo", "") != "token" or int(it.get("v", 1)) >= 2: return it
	var pasta := Dados.pasta_item(it.id); var rec: bool = it.formato in ["figura", "recorte"]; var o := abrir(pasta + "/original.webp"); var tirar: bool = it.get("tirar", false)
	if o == null: o = abrir(pasta + "/imagem.webp"); tirar = false
	if o == null: return it
	var r := preparar(o, tirar, it.get("tol", 0.2)) if rec else {"imagem": o}
	if r.is_empty(): r = preparar(o, false, 0.2)
	return guardar(r, o, abrir(pasta + "/verso.webp") if it.get("verso", false) else null, it, it.id) if not r.is_empty() else it
