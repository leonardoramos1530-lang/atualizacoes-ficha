class_name Pacote
# Os arquivos do Mestre viajam por aqui: saem do PC dele na hora em que alguém precisa, e no PC de quem joga ficam só na memória.
# Nada é gravado em disco do outro lado: fechou a mesa, sumiu.

const MAIOR := 24 * 1024 * 1024  # o que passa disto não viaja
const TRI := 60000               # modelo mais pesado que isto vai numa versão mais leve
const TEX := 1536; const FOTO := 2048
static var negados := {}         # o que o Mestre não pôde mandar: vira um bloco
static var remotos := {}         # o que veio da rede: nada daqui existe em disco
static var _id := RegEx.create_from_string("^(pronto:[a-z0-9_]{1,40}|[0-9a-f]{8,24})$")
static var _ft := RegEx.create_from_string("^r[0-9a-f]{24}$")
static func item_ok(s) -> bool: return s is String and _id.search(s) != null
static func foto_ok(s) -> bool: return s is String and _ft.search(s) != null

# Peças tiradas de jogos pagos são de uso pessoal: nunca saem deste PC.
static func pode(i: Dictionary) -> bool:
	if i.get("so_aqui", false): return false
	var t := (str(i.get("nome", "")) + " " + str(i.get("origem", ""))).to_lower().replace("_", " ").replace("-", " ").replace("'", "")
	for x in ["bg3", "baldurs gate", "baldur s gate", "larian"]: if x in t: return false
	return true

# ---------------------------------------------------------------- No PC do Mestre: junta tudo num pacote. Roda fora da tela principal.
# saida recebe {"d": bytes} ou {"pq": motivo}.
static func fazer(k: String, saida: Dictionary) -> void:
	var r := {}
	if k.begins_with("foto:"): r = _foto(saida.foto)
	else:
		var i: Dictionary = saida.info
		if i.is_empty(): r = {"pq": "sumiu"}
		elif not pode(i): r = {"pq": "pessoal"}
		elif i.tipo == "token": r = _token(k, i)
		elif i.tipo == "imagem": r = _imagem(k, i)
		elif i.tipo == "modelo": r = _modelo(k, i)
		else: r = {"pq": "tipo"}
	if not r.has("pq"):
		var b := var_to_bytes(r)
		if b.size() > MAIOR: r = {"pq": "grande"}
		else: saida["d"] = b
	if r.has("pq"): saida["pq"] = r.pq
	saida["pronto"] = true
static func _abre(a: String) -> Image:
	for e in [".png", ".webp"]: if FileAccess.file_exists(a + e): return Image.load_from_file(a + e)
	return null
static func _menor(i: Image, mx: int) -> Image:
	if i.is_compressed(): i.decompress()
	i.clear_mipmaps(); var g := maxi(i.get_width(), i.get_height())
	if g > mx: i.resize(maxi(1, i.get_width() * mx / g), maxi(1, i.get_height() * mx / g), Image.INTERPOLATE_LANCZOS)
	return i
static func _so(i: Dictionary, ch: Array) -> Dictionary:
	var r := {}
	for c in ch: if i.has(c): r[c] = i[c]
	return r
static func _foto(a: String) -> Dictionary: var i := Image.load_from_file(a) if FileAccess.file_exists(a) else null; return {"tipo": "foto", "imagem": _menor(i, 512).save_webp_to_buffer(true, 0.85)} if i != null else {"pq": "sumiu"}
static func _imagem(id: String, i: Dictionary) -> Dictionary:
	var m := _abre(Dados.pasta_item(id) + "/imagem"); if m == null: return {"pq": "sumiu"}
	return {"tipo": "imagem", "info": _so(i, ["tipo", "largura", "altura"]), "imagem": _menor(m, FOTO).save_webp_to_buffer(true, 0.82)}
static func _token(id: String, i: Dictionary) -> Dictionary:
	var a := Dados.pasta_item(id); var m := _abre(a + "/imagem"); if m == null: return {"pq": "sumiu"}
	var r := {"tipo": "token", "info": _so(i, ["tipo", "largura", "altura", "med", "masc", "verso", "formato", "contorno", "borda", "base", "base_forma", "tamanho", "v", "nitidez"]), "imagem": _menor(m, 2048).save_webp_to_buffer(true, 0.9)}
	for x in ["campo", "masc", "verso"]:
		var im := _abre(a + "/" + x); if im == null: continue
		r[x] = im.save_png_to_buffer() if x != "verso" else _menor(im, TEX).save_webp_to_buffer(true, 0.85)
	return r
static func _modelo(id: String, i: Dictionary) -> Dictionary:
	var ce = ResourceLoader.load(Dados.pasta_item(id) + "/modelo.scn") if FileAccess.file_exists(Dados.pasta_item(id) + "/modelo.scn") else null
	if not ce is PackedScene: return {"pq": "sumiu"}
	var n: Node = ce.instantiate(); var nf := _so(i, ["tipo", "caixa", "casco", "virar", "tamanho", "piso", "animacoes", "cor"]); var aj: Dictionary = i.get("ajuste", {}).duplicate(true); var fora: Array = aj.get("fora", [])
	if not fora.is_empty():      # as partes escondidas ficam aqui, e a medida vira a do que sobrou
		var cx := AABB(); var prim := true
		for x in i.get("partes", []):
			if x.no in fora: var no := n.get_node_or_null(NodePath(x.no)); if no and no != n: no.get_parent().remove_child(no); no.free()
			if x.no in fora: continue
			var b := AABB(Vector3(x.caixa[0], x.caixa[1], x.caixa[2]), Vector3(x.caixa[3], x.caixa[4], x.caixa[5])); cx = b if prim else cx.merge(b); prim = false
		if not prim: nf.caixa = [cx.position.x, cx.position.y, cx.position.z, cx.size.x, cx.size.y, cx.size.z]
		nf.casco = []; aj.erase("fora")
	nf.ajuste = aj; var total := 0
	for m in n.find_children("*", "MeshInstance3D", true, false): if m.mesh: for s in m.mesh.get_surface_count(): total += _tri(m.mesh, s)
	var corta := float(TRI) / maxf(total, 1.0); var tx := {}; var mts := {}; var feitas := {}
	for m in n.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null: continue
		for s in m.mesh.get_surface_count():
			var mt: Material = m.get_active_material(s)
			if mt is BaseMaterial3D and not mts.has(mt): mts[mt] = _material(mt, tx)
		var ch: Mesh = m.mesh
		if not feitas.has(ch): feitas[ch] = _malha(ch, corta)
		var nova: Mesh = feitas[ch]
		for s in nova.get_surface_count(): var mt: Material = m.get_active_material(s); nova.surface_set_material(s, mts.get(mt, mt)); m.set_surface_override_material(s, null)
		m.material_override = null; m.mesh = nova
	var g := GLTFDocument.new(); var st := GLTFState.new(); g.image_format = "Lossy WebP"; g.lossy_quality = 0.8; g.root_node_mode = GLTFDocument.ROOT_NODE_MODE_SINGLE_ROOT
	var ok := g.append_from_scene(n, st); var b := g.generate_buffer(st) if ok == OK else PackedByteArray(); n.free()
	return {"tipo": "modelo", "info": nf, "glb": b} if b.size() > 100 else {"pq": "falhou"}
static func _tri(m: Mesh, s: int) -> int: var n: int = m.surface_get_array_index_len(s) if m is ArrayMesh else 0; return (n if n > 0 else m.surface_get_array_len(s) if m is ArrayMesh else 3000) / 3
static func _material(m: BaseMaterial3D, tx: Dictionary) -> BaseMaterial3D:
	var r: BaseMaterial3D = m.duplicate()
	for p in [BaseMaterial3D.TEXTURE_ALBEDO, BaseMaterial3D.TEXTURE_METALLIC, BaseMaterial3D.TEXTURE_ROUGHNESS, BaseMaterial3D.TEXTURE_NORMAL, BaseMaterial3D.TEXTURE_EMISSION, BaseMaterial3D.TEXTURE_AMBIENT_OCCLUSION]:
		var t := r.get_texture(p); if t == null: continue
		if not tx.has(t): var i := t.get_image(); tx[t] = ImageTexture.create_from_image(_menor(i, TEX if p == BaseMaterial3D.TEXTURE_ALBEDO else TEX / 2)) if i != null and not i.is_empty() else null
		r.set_texture(p, tx[t])
	return r
# Malha sem as versões de longe e, se for pesada demais, já na versão mais leve, só com os pontos que sobraram.
static func _malha(m: Mesh, corta: float) -> Mesh:
	var im: ImporterMesh = null
	if corta < 1.0: im = ImporterMesh.from_mesh(m); im.generate_lods(25, 60, [])
	var r := ArrayMesh.new(); for k in (m.get_blend_shape_count() if m is ArrayMesh else 0): r.add_blend_shape(m.get_blend_shape_name(k))
	if m is ArrayMesh: r.blend_shape_mode = m.blend_shape_mode
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s); var bs: Array = m.surface_get_blend_shape_arrays(s) if m is ArrayMesh else []; var alvo := _tri(m, s) * corta
		if im != null and bs.is_empty() and _tri(m, s) > 400:
			var ix = null
			for k in im.get_surface_lod_count(s): var q := im.get_surface_lod_indices(s, k); ix = q; if q.size() / 3 <= alvo * 1.15: break
			if ix != null and ix.size() >= 60: a = _enxuta(im.get_surface_arrays(s), ix)
		r.add_surface_from_arrays(m.surface_get_primitive_type(s) if m is ArrayMesh else Mesh.PRIMITIVE_TRIANGLES, a, bs, {}, m.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if m is ArrayMesh else 0)
	return r
static func _enxuta(a: Array, ix: PackedInt32Array) -> Array:
	var n: int = a[Mesh.ARRAY_VERTEX].size(); var de := PackedInt32Array(); var novo := PackedInt32Array(); novo.resize(n); novo.fill(-1); var ni := PackedInt32Array(); ni.resize(ix.size())
	for k in ix.size():
		var v := ix[k]
		if novo[v] < 0: novo[v] = de.size(); de.append(v)
		ni[k] = novo[v]
	var r := []; r.resize(Mesh.ARRAY_MAX); r[Mesh.ARRAY_INDEX] = ni
	for c in Mesh.ARRAY_MAX:
		if c == Mesh.ARRAY_INDEX or a[c] == null or a[c].size() == 0: continue
		var t = a[c]; var p: int = t.size() / n; var x = t.duplicate(); x.resize(de.size() * p)
		for k in de.size(): for j in p: x[k * p + j] = t[de[k] * p + j]
		r[c] = x
	return r

# ---------------------------------------------------------------- No PC de quem joga: dos bytes para a memória
# A parte demorada, fora da tela principal. saida: {"d": bytes} entra, {"x": o que entregar} sai.
static func abrir(saida: Dictionary) -> void:
	var v = bytes_to_var(saida.d); saida.erase("d"); var x := {}
	if v is Dictionary and v.get("tipo") in ["foto", "imagem", "token", "modelo"] and (v.tipo == "foto" or v.get("info") is Dictionary):
		x = {"tipo": v.tipo, "info": _confere(v.get("info", {}), v.tipo)}
		for c in ["imagem", "campo", "masc", "verso"]: if v.get(c) is PackedByteArray: var i := _le(v[c]); if i != null: x[c] = i
		if v.tipo == "modelo":
			x.erase("imagem"); var b: PackedByteArray = v.glb if v.get("glb") is PackedByteArray else PackedByteArray()
			if _fechado(b): var g := GLTFDocument.new(); var st := GLTFState.new(); if g.append_from_buffer(b, "", st) == OK: x.g = g; x.st = st; _marcar(st)
			if not x.has("g"): x = {}
		elif not x.has("imagem") or v.tipo == "token" and not x.info.has("med"): x = {}
	saida["x"] = x; saida["pronto"] = true
static func _marcar(st: GLTFState) -> void:      # a mesma textura em dois modelos vira uma só (PecaCena.dividir)
	var l: Array = st.json.get("images", []); var bv: Array = st.json.get("bufferViews", []); var im := st.get_images()
	if l.size() != im.size() or st.buffers.is_empty(): return
	for k in l.size():
		var q := int(l[k].get("bufferView", -1)); if im[k] == null or q < 0 or q >= bv.size(): continue
		var o := int(bv[q].get("byteOffset", 0)); im[k].set_meta("marca", PecaCena.digital(st.buffers[0].slice(o, o + int(bv[q].get("byteLength", 0)))))
static func _le(b: PackedByteArray) -> Image:
	var i := Image.new(); var e := i.load_png_from_buffer(b) if b.size() > 8 and b[0] == 0x89 else i.load_webp_from_buffer(b)
	return i if e == OK and not i.is_empty() and i.get_width() <= 4096 and i.get_height() <= 4096 else null
# O modelo tem de trazer tudo dentro dele: nenhum caminho para arquivo de fora.
static func _fechado(b: PackedByteArray) -> bool:
	if b.size() < 28 or b.decode_u32(0) != 0x46546C67: return false
	var n := b.decode_u32(12); if n > b.size() - 20: return false
	return not b.slice(20, 20 + n).get_string_from_utf8().contains("\"uri\"")
static func _nums(v, n: int) -> bool: return v is Array and (n < 0 and v.size() <= 6000 or v.size() == n) and v.all(func(q): return (q is float or q is int) and is_finite(q))
static func _confere(i: Dictionary, tipo: String) -> Dictionary:
	var r := {"tipo": tipo, "nome": "", "favorito": false, "criado": "", "origem": ""}
	for c in {"largura": 1, "altura": 1, "virar": 0, "tamanho": 1, "borda": 0, "animacoes": 0, "v": 0, "nitidez": 1}: if i.get(c) is float or i.get(c) is int: r[c] = clampf(float(i[c]), 0.0, 20000.0)
	for c in ["masc", "verso", "piso", "cor"]: if i.get(c) is bool: r[c] = i[c]
	for c in ["formato", "contorno", "base", "base_forma"]: if i.get(c) is String: r[c] = i[c].left(20)
	if _nums(i.get("med"), 4): r.med = i.med
	if tipo == "modelo":
		r.caixa = i.caixa if _nums(i.get("caixa"), 6) else [0, 0, 0, 1, 1, 1]; r.casco = i.casco if _nums(i.get("casco"), -1) and i.casco.size() % 3 == 0 else []
		if i.get("ajuste") is Dictionary: r.ajuste = {}; if i.ajuste.get("escala") is float or i.ajuste.get("escala") is int: r.ajuste.escala = clampf(float(i.ajuste.escala), 0.001, 1000.0)
		if i.get("ajuste") is Dictionary and _nums(i.ajuste.get("q"), 3): r.ajuste.q = i.ajuste.q
	return r
# Na tela principal: entrega para as peças usarem.
static func entregar(k: String, x: Dictionary) -> void:
	remotos[k] = true
	if x.tipo == "foto": PecaCena.texs[k] = _tx(x.imagem); return
	var i: Dictionary = x.info; i.id = k; PecaCena.infos[k] = i; PecaCena._faces.erase(k)
	if x.tipo == "modelo":
		var n: Node = x.g.generate_scene(x.st); if n == null: PecaCena.infos.erase(k); return
		_donos(n, n); var c := PackedScene.new(); c.pack(n); n.free(); PecaCena.alisar(c); PecaCena.cenas[k] = c; return
	PecaCena.texs[k] = _tx(x.imagem)
	if x.has("campo"): TokenMalha.campos[k] = x.campo; PecaCena.texs[k + "/campo"] = ImageTexture.create_from_image(x.campo)
	for c in ["masc", "verso"]: if x.has(c): PecaCena.texs[k + "/" + c] = _tx(x[c])
static func _donos(n: Node, r: Node) -> void: for c in n.get_children(): c.owner = r; _donos(c, r)
static func _tx(i: Image) -> ImageTexture: PecaCena.encolher(i); i.generate_mipmaps(); return ImageTexture.create_from_image(i)
# O que um jogador trouxe fica num arquivo pequeno, só no PC do Mestre, para a mesa dele abrir igual amanhã. Passou do limite, sai o mais antigo.
const GUARDA := 400 * 1024 * 1024
static func _cofre() -> String: return Dados.raiz + "/recebidos"
static func guardar(k: String, b: PackedByteArray) -> void:
	if not item_ok(k) or k.begins_with("pronto:"): return
	DirAccess.make_dir_recursive_absolute(_cofre()); var f := FileAccess.open(_cofre() + "/" + k + ".pac", FileAccess.WRITE); if f: f.store_buffer(b); f.close()
	var l := []; var soma := 0
	for a in DirAccess.get_files_at(_cofre()): var c: String = _cofre() + "/" + a; var n: int = FileAccess.get_size(c); soma += n; l.append([FileAccess.get_modified_time(c), c, n])
	l.sort(); while soma > GUARDA and l.size() > 1: var v: Array = l.pop_front(); soma -= int(v[2]); DirAccess.remove_absolute(v[1])
static func guardado(k: String) -> bool: return item_ok(k) and not k.begins_with("pronto:") and FileAccess.file_exists(_cofre() + "/" + k + ".pac")
static func ler_guardado(k: String) -> PackedByteArray: return FileAccess.get_file_as_bytes(_cofre() + "/" + k + ".pac")
static func tamanho_guardado() -> int:
	if not DirAccess.dir_exists_absolute(_cofre()): return 0
	var s := 0; for a in DirAccess.get_files_at(_cofre()): s += FileAccess.get_size(_cofre() + "/" + a)
	return s
# Ao abrir uma mesa: devolve à memória o que os jogadores tinham trazido.
static func relembrar(itens: Array) -> Array:
	var r := []
	for k in itens:
		if not guardado(k) or remotos.has(k): continue
		var s := {"d": ler_guardado(k)}; abrir(s); if not s.x.is_empty(): entregar(k, s.x); r.append(k)
	return r
static func esquecer() -> void:
	for k in remotos:
		PecaCena.infos.erase(k); PecaCena.cenas.erase(k); PecaCena._faces.erase(k); TokenMalha.esquecer(k)
		for s in ["", "/campo", "/masc", "/verso"]: PecaCena.texs.erase(k + s)
	remotos.clear()
