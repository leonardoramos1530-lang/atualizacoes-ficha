class_name Prontos
# Peças que já vêm no programa: formas, cenário e tokens. Moram em res://prontos, feitas em arte_fontes. O id começa com "pronto:" e nunca entra na biblioteca do Mestre.

const CATS := [["tudo", "Tudo"], ["forma", "Formas"], ["cena", "Objetos"], ["luz", "Luzes"], ["token", "Tokens"], ["natureza", "Natureza"], ["obra", "Prédios"], ["efeito", "Efeitos"], ["mesa", "Mesa"], ["construir", "Construir"], ["movel", "Móveis"], ["barco", "Barcos"]]
const CORES := ["c0392f", "e0862a", "e8c440", "4f9d4a", "3a78c2", "8350b0", "e9e6df", "2a2a30"]
static var _l := []; static var _d := {}
static func e(id: String) -> bool: return id.begins_with("pronto:")
static func pasta() -> String: return ProjectSettings.globalize_path("res://prontos")
static func lista() -> Array:
	if _l.is_empty():
		_l = Dados.ler(pasta() + "/lista.json", []) + Dados.ler(pasta() + "/mundo.json", []) + Efeito.itens() + Dados.ler(pasta() + "/tokens.json", [])
		for i in _l: if i.id.begins_with("pronto:o_"): Predio.acertar(i)
		for i in _l: if i.id.trim_prefix("pronto:") in ["o_parede", "o_parede_porta", "o_parede_janela", "o_tabique", "o_tabique_porta", "o_grade", "o_fonte", "o_banca", "m_ruina1", "m_ruina2", "m_ruina3", "muro", "ruina", "porta", "coluna", "altar", "estatua", "o_obelisco", "o_forja", "o_lareira", "v_fonte", "v_poco", "poco"]: i.saia = true; i.red = i.id in ["pronto:o_fonte", "pronto:v_fonte", "pronto:poco", "pronto:v_poco"]
		_l += Tabuleiro.itens() + Predio.itens() + Montar.itens() + Moveis.itens() + Barco.itens()
		_l = _l.filter(func(x): return Tabuleiro.e(x.id)) + _l.filter(func(x): return not Tabuleiro.e(x.id))
	return _l
# A foto de um item. Se ela não veio no programa, é onde a miniatura feita neste PC fica guardada.
static func foto(id: String) -> String:
	var i := info(id); if i.get("codigo", false): var a := pasta() + "/fotos/%s.png" % id.trim_prefix("pronto:"); return a if FileAccess.file_exists(a) else Dados.raiz + "/fotos/pronto_%s.png" % id.trim_prefix("pronto:")
	return pasta() + ("/tokens/%s.png" % i.arq if i.has("arq") else "/fotos/%s.png" % id.trim_prefix("pronto:")) if not i.is_empty() else ""
static func info(id: String) -> Dictionary:
	if _d.is_empty():
		for i in lista(): _d[i.id] = i; if i.tipo == "modelo": i.ajuste = {"escala": i.escala}
	return _d.get(id, {})
# A imagem de um token pronto entra na memória na primeira vez que alguém o usa.
static func token(id: String) -> Dictionary:
	var i := info(id)
	if i.is_empty() or i.has("med") or not i.has("arq"): return i
	var im := Recorte.abrir(pasta() + "/tokens/%s.png" % i.arq)
	if im == null: return {}
	var r := Recorte.preparar(im, false, 0.0) if i.formato == "figura" else {"imagem": im}; Recorte.na_memoria(id, r, null); i.merge(Recorte.medidas(r, null)); i.merge({"contorno": "2a211a", "borda": 0.02, "base": "2c2c33", "base_forma": "redonda", "tamanho": 1.0}); return i
# A altura, em metros, com que ela aparece na mesa.
static func alto(i: Dictionary) -> float: var c: Array = i.caixa; var al: float = i.tamanho * 1.5; return minf(al * 0.9 / maxf(c[3], c[5]), al * 1.25 / c[4]) * i.escala * c[4]
# id pode terminar em "#n": só os n primeiros andares à vista (prédios e navios).
static func cena(id: String) -> PackedScene:
	if PecaCena.cenas.has(id): return PecaCena.cenas[id]
	var corte := 0; var so := id; if "#" in id: so = id.get_slice("#", 0); corte = id.get_slice("#", 1).to_int()
	if Montar.e(so) or so.begins_with("pronto:p_"): return _empacota(id, Montar.malha(so, corte) if Montar.e(so) else Predio.malha(so.trim_prefix("pronto:p_"), corte))
	if corte > 0 and so.begins_with("pronto:o_"): return _empacota(id, Modelos.malha(so.trim_prefix("pronto:o_"), corte))
	if id == "pronto:porta": return _empacota(id, Portas.solta())
	if id.begins_with("pronto:m_") or id.begins_with("pronto:o_"):
		var me: Mesh = Recursos.malha(id.trim_prefix("pronto:m_")) if id.begins_with("pronto:m_") else Modelos.malha(id.trim_prefix("pronto:o_")); return _empacota(id, me)
	var g := GLTFDocument.new(); var st := GLTFState.new()
	if g.append_from_file(pasta() + "/modelos/%s.glb" % id.trim_prefix("pronto:"), st) != OK: return null
	var n := g.generate_scene(st); var c := PackedScene.new(); c.pack(n); n.free(); PecaCena.cenas[id] = c; return c
static func _empacota(id: String, me: Mesh) -> PackedScene:
	var po := Portas.da_peca(id.get_slice("#", 0).trim_prefix("pronto:"), id.get_slice("#", 1).to_int() if "#" in id else 0); if me == null and po.is_empty(): return null
	var no := Node3D.new(); if me: var mi := MeshInstance3D.new(); mi.mesh = me; no.add_child(mi); mi.owner = no
	for x in po: var n := Portas.no(x, 1.0 if x.aberta else 0.0); no.add_child(n); n.owner = no; for f in n.get_children(): f.owner = no
	var pc := PackedScene.new(); pc.pack(no); no.free(); PecaCena.cenas[id] = pc; return pc
# Quantos andares dá para abrir numa peça (0 = não abre).
static func andares(id: String) -> int: var a: Array = info(id).get("andares", []); return a.size() if a.size() > 1 or id.begins_with("pronto:p_") or id in ["pronto:o_casa", "pronto:o_sobrado", "pronto:o_templo"] else 0
