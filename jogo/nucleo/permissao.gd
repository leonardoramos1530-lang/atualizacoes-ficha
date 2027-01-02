class_name Permissao
# O que cada jogador pode fazer na mesa online. Mora no lugar dele (mesa.lugares.lista), e quem confere é sempre o PC do Mestre.

const TODAS := [["mover", "Mover as peças dele"], ["mover_todas", "Mover qualquer peça"], ["portas", "Abrir e fechar portas"], ["dados", "Rolar dados"], ["por", "Pôr peças, tokens e imagens"], ["editar", "Mudar as peças dele"], ["editar_todas", "Mudar qualquer peça"], ["excluir", "Excluir as peças dele"], ["desenhar", "Desenhar na mesa"], ["efeitos", "Soltar magias e raios"], ["mesa", "Mudar a mesa e a malha"], ["cenario", "Mudar cenário, luz e clima"], ["construir", "Construir o mapa"], ["nevoa", "Mexer na névoa"], ["mestre", "Tudo, como o Mestre"]]
const PADRAO := {"mover": true, "portas": true, "dados": true, "mover_todas": false, "por": true, "editar": true, "editar_todas": false, "excluir": true, "desenhar": true, "efeitos": false, "mesa": false, "cenario": false, "construir": false, "nevoa": false, "mestre": false}
const JEITOS := [["ver", "Só olhar", []], ["jogador", "Jogador", ["mover", "portas", "dados", "por", "editar", "excluir", "desenhar"]], ["ajudante", "Ajudante", ["mover", "mover_todas", "portas", "dados", "por", "editar", "editar_todas", "excluir", "desenhar", "efeitos", "mesa", "cenario", "construir"]], ["mestre", "Como o Mestre", ["mestre"]]]
# Que permissão cada parte da mesa pede. O que não está aqui só o Mestre muda.
const PARTES := {"mesa": ["modelo", "cor1", "cor2", "imagem", "borda", "borda_cor", "largura", "comprimento", "malha", "fisica", "forma", "borda_tema", "borda_larg", "metal_cor", "brilho_cor", "pes", "imagem_modo", "imagem_zoom", "imagem_x", "imagem_y", "imagem_gira"], "cenario": ["ambiente", "luz", "cena_giro", "particulas", "luzes", "efeitos"], "construir": ["mundo"], "nevoa": ["nevoa"]}
# Que permissão cada comando pede.
const COMANDOS := {"copiar": "por", "recortar": "por", "colar": "por", "duplicar": "por", "token": "por", "biblioteca": "por", "excluir": "excluir", "levantar": "editar", "maior": "editar", "menor": "editar", "subir": "editar", "descer": "editar", "apoiar": "editar", "agrupar": "editar", "estilingue": "mover", "voar": "editar", "liquido": "por", "andar_mais": "mover", "andar_menos": "mover", "em_pe": "mover", "desagrupar": "editar", "raio": "efeitos", "malha": "mesa", "encaixe": "mesa", "tirar": "construir", "construir": "construir", "nevoa": "nevoa", "tudo": "mover", "bloquear": "editar_todas"}
static func de(x: Dictionary) -> Dictionary:
	var d = x.get("pode", {}); if d is Dictionary and d.has("mover") and not d.has("portas"): d = d.merged({"portas": d.mover})
	if d is Dictionary and d.has("mover") and not d.has("dados"): d = d.merged({"dados": d.mover})
	return PADRAO.merged(d if d is Dictionary else {}, true)
static func lugar(m: Dictionary, id: String) -> Dictionary:
	for x in m.lugares.lista: if x.id == id: return x
	return {}
static func tem(m: Dictionary, id: String, k: String) -> bool:
	var x := lugar(m, id); if x.is_empty() or x.get("cinza", false): return false
	var d := de(x); return d.mestre == true or d.get(k, false) == true
static func jeito(x: Dictionary) -> String:
	var d := de(x); var l := TODAS.map(func(t): return t[0]).filter(func(k): return d[k] == true)
	for j in JEITOS: if l == j[2] or j[0] == "mestre" and d.mestre == true: return j[0]
	return ""
static func do_jeito(k: String) -> Dictionary:
	var r := {}; for j in JEITOS: if j[0] == k: for t in TODAS: r[t[0]] = t[0] in j[2]
	return r
# A parte da mesa que mudou pode ser mudada por esta pessoa?
static func parte(m: Dictionary, id: String, chave: String) -> bool:
	for k in PARTES: if chave in PARTES[k]: return tem(m, id, k)
	return tem(m, id, "mestre") and not chave in ["lugares", "camera", "cameras", "tracos", "nome"]
