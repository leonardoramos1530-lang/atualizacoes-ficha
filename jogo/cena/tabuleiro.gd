class_name Tabuleiro
# Os tabuleiros prontos que se põem na mesa ou no mundo: cada um com tampo, borda, forma e altura. Na mesa todos viram o mesmo objeto, e tudo pode ser trocado depois.
# chave: nome, tampo, borda, forma, pés, altura em metros, largura, comprimento (quadrados)
const PRONTOS := {"taverna": ["Tabuleiro de taverna", "madeira", "lanternas", "retangular", "sem", 0.4, 10, 8], "rei": ["Tabuleiro do rei", "feltro_vinho", "real", "retangular", "sem", 0.4, 10, 8], "castelo": ["Tabuleiro de castelo", "pedra", "castelo", "retangular", "sem", 0.5, 10, 10], "guerra": ["Mapa de guerra", "pergaminho", "medieval", "retangular", "barril", 1.3, 12, 8], "gelo": ["Tabuleiro de gelo", "gelo", "gelo", "oitavada", "sem", 0.5, 10, 10], "brasa": ["Tabuleiro infernal", "brasa", "infernal", "oitavada", "sem", 0.5, 10, 10],
	"cripta": ["Tabuleiro de cripta", "pedra_escura", "ossos", "retangular", "sem", 0.5, 10, 8], "bosque": ["Tabuleiro do bosque", "grama", "raizes", "redonda", "sem", 0.5, 10, 10], "arena": ["Arena de areia", "areia", "castelo", "redonda", "sem", 0.7, 14, 14], "arcano": ["Tabuleiro arcano", "estrelas", "arcana", "redonda", "sem", 0.5, 10, 10], "conves": ["Tabuleiro de convés", "escura", "nautica", "retangular", "sem", 0.4, 12, 8], "marmore": ["Tabuleiro de mármore", "marmore", "moldura", "retangular", "sem", 0.4, 8, 8], "dragao": ["Tesouro do dragão", "ouro_velho", "draconica", "oitavada", "dragao", 1.3, 10, 10], "neve": ["Tabuleiro de neve", "neve", "gelo", "retangular", "sem", 0.4, 10, 8]}
static func itens() -> Array:
	return PRONTOS.keys().map(func(k): return {"id": "pronto:tab_" + k, "nome": PRONTOS[k][0], "cat": "mesa", "tipo": "mapa", "cor": false, "tamanho": PRONTOS[k][6], "escala": 1, "caixa": [-0.5, 0, -0.5, 1, 1, 1], "piso": true, "largura": PRONTOS[k][6], "altura": PRONTOS[k][7]})
static func e(id: String) -> bool: return id == "pronto:tabuleiro" or id.begins_with("pronto:tab_")
static func novo(q: Dictionary, id: String) -> void:
	var t: Array = PRONTOS.get(id.trim_prefix("pronto:tab_"), ["Tabuleiro", "madeira", "moldura", "retangular", "sem", 0.35, 8, 8]); q.item = "pronto:tabuleiro"; q.nome = t[0]; q.bloqueada = false; q.cor = "ffffff"; q.tampo = t[1]; q.moldura = t[2]; q.molde = t[3]; q.pes = t[4]; q.grosso = t[5]; q.tamanho = float(t[6]); q.comprimento = float(t[7]); q.grade = {"on": true, "n": float(t[6])}
# O corpo: laje, borda e pés. Devolve a altura do tampo.
static func corpo(d: Dictionary, w: float, h: float, pai: Node3D) -> float:
	var bd: Array = MesaFeita.BORDAS.get(d.moldura, MesaFeita.BORDAS.sem); var tem: bool = d.moldura != "" and d.moldura != "sem"; var k := 0.72; var l := MesaFeita.largura(w, h, k); var g := maxf(float(d.grosso), l * (0.9 if tem else 0.35)); var mf := MesaFeita.new(); mf.position.y = g; pai.add_child(mf); var pes: String = d.pes if d.pes != "" else "sem"
	mf.montar({"forma": forma(d), "borda": tem, "borda_tema": d.moldura if tem else "sem", "borda_larg": k, "borda_cor": bd[6], "metal_cor": bd[7], "brilho_cor": bd[8], "pes": pes}, w, h, -g if pes != "sem" else 0.0)
	var fo := mf.get_node_or_null("forro"); if fo: fo.queue_free()      # aqui o tampo já cobre tudo
	if pes == "sem" and g > l * 0.95:      # mais alto que a borda: um rodapé segura o tampo
		var r := MeshInstance3D.new(); var a := -0.8 if tem else -0.3; var b := -g / l; r.mesh = MesaFeita.varrer(MesaFeita.contorno(forma(d), w, h), [[0.62 if tem else -0.02, a], [0.62 if tem else -0.02, minf(a, b + 0.3)], [0.95 if tem else 0.1, minf(a, b + 0.22)], [0.95 if tem else 0.1, b]], l); r.material_override = mf._mats.corpo; mf.add_child(r)
	return g
static func forma(d: Dictionary) -> String: return d.molde if d.molde != "" else "retangular"
static func material(d: Dictionary, w: float, h: float) -> ShaderMaterial:
	var t: Array = MesaCena.MODELOS.get(d.tampo, MesaCena.MODELOS.madeira); var m := ShaderMaterial.new(); m.shader = load("res://cena/superficie.gdshader"); var c := Color(d.cor); for x in [["tipo", t[1]], ["tem_imagem", false], ["cor1", Color(t[2]) * c], ["cor2", Color(t[3]) * c], ["medida", Vector2(w, h)], ["solta", true]]: m.set_shader_parameter(x[0], x[1])
	return m
