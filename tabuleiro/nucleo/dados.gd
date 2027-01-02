class_name Dados
# Pastas, configuração e gravação segura. Tudo fica em Modo_Tabuleiro/dados; os testes usam dados_teste.

static var raiz := ""
static var cfg := {}
const CFG_PADRAO := {"cores_usadas": [], "cores_salvas": [], "dados": {"est": {"todos": {"id": "ouro"}}, "tam": 1.0, "fica": 3.5, "som": true}, "qualidade": "alta", "nivel": 1, "sombras": 3, "msaa": 4, "oclusao": true, "brilho": false, "detalhe": 1.0, "render": 1.0, "normal": true, "aspereza": true, "hdri": true, "reflexo": false, "volume": false, "borrao": 0.0, "ruido": true, "particulas": 1.0, "pedacos": 5, "visao": 1400.0, "mato": 1.0, "arvores_longe": 2, "lampadas": 10, "densidade": 1.0, "luzes": 24, "textura": 0, "vento": true, "ssr": false, "gi": false, "brilho_forca": 0.5, "janelas": {}, "visual": "requintado", "marcas_tela": true, "som_clima": 0.5, "filme": "", "satura": 1.0, "contraste": 1.0, "claro": 1.0, "manter": false, "mostra_fps": false, "fps": 60, "vsync": true, "tela_cheia": false, "economico": false,
	"mao": true, "mao_tam": 44, "mao_cor": "", "ergue": true, "ergue_alt": 0.9, "leva_junto": true, "estil_forca": 1.0, "estil_alto": 0.25, "passo": 45, "som": 0.5, "olhar": 1.0, "andar": 1.0, "zoom": 1.0, "campo": 40, "inverter": false, "apoia": true, "cam_solta": false, "mao_estilo": "ponteiro", "mapa_lado": 0,
	"letra": 1.0, "vidro": true, "parado": false, "vida": true, "travar": false, "gaveta": false, "hud": {}, "min": {}, "painel_peca": "combate", "cor_objeto": "c0392f", "cores_minhas": {}, "vidro_forca": 0.8, "mao_punho": "", "salvar_cada": 0, "versoes": 15, "cores": {}, "ultima_mesa": "", "atalhos": {}, "guia_senha": "", "modelos": {},
	"mapa_forma": "quadrado", "mapa_tam": 200, "mapa_gira": false, "mapa_zoom": 1.0, "mapa_camadas": {}, "token_nitidez": 1.0, "token_lado": 2048, "cam_suave": 0.7,
	"rede_nome": "", "rede_id": "", "rede_codigo": "", "rede_ultimo": "", "rede_riscar": true, "rede_mao": true, "rede_guardar": true,
	"gruda": true, "continua": true, "pega_presas": true, "pisa_mato": true, "longe_leve": true}
const NIVEIS := ["fraca", "minima", "baixa", "media", "alta", "maxima", "ultra"]
const NOME_NIVEL := {"fraca": "PC fraco", "minima": "Mínima", "baixa": "Baixa", "media": "Média", "alta": "Alta", "maxima": "Máxima", "ultra": "Ultra"}
# Tudo aqui é de quem está neste PC: nunca vai para a mesa nem para os outros.
# nivel: 0 leve, 1 normal, 2 alto, 3 ultra. pedacos: raio do chão detalhado, em pedaços de 48 m. visao: até onde o horizonte vai, em metros. densidade: parte das árvores e pedras que se desenha. luzes: quantas das peças ficam acesas. textura: lado máximo das imagens das peças, 0 = inteiras.
const QUALIDADES := {"fraca": {"densidade": 0.3, "luzes": 2, "textura": 256, "nivel": 0, "sombras": 0, "msaa": 0, "oclusao": false, "brilho": false, "manter": true, "detalhe": 8.0, "render": 0.75, "vidro": false, "normal": false, "aspereza": false, "hdri": false, "reflexo": false, "volume": false, "borrao": 0.0, "ruido": false, "particulas": 0.1, "pedacos": 1, "visao": 120.0, "mato": 0.0, "arvores_longe": 0, "lampadas": 1, "vento": false, "ssr": false, "gi": false},
	"minima": {"densidade": 0.5, "luzes": 4, "textura": 512, "nivel": 0, "sombras": 0, "msaa": 0, "oclusao": false, "brilho": false, "manter": true, "detalhe": 6.0, "render": 0.8, "vidro": false, "normal": false, "aspereza": false, "hdri": false, "reflexo": false, "volume": false, "borrao": 0.0, "ruido": false, "particulas": 0.25, "pedacos": 2, "visao": 180.0, "mato": 0.0, "arvores_longe": 0, "lampadas": 2, "vento": false, "ssr": false, "gi": false},
	"baixa": {"densidade": 0.7, "luzes": 6, "textura": 512, "nivel": 0, "sombras": 0, "msaa": 0, "oclusao": false, "brilho": false, "manter": true, "detalhe": 4.0, "render": 0.9, "vidro": false, "normal": false, "aspereza": false, "hdri": false, "reflexo": false, "volume": false, "borrao": 0.0, "ruido": true, "particulas": 0.4, "pedacos": 3, "visao": 320.0, "mato": 0.2, "arvores_longe": 0, "lampadas": 4, "vento": false, "ssr": false, "gi": false},
	"media": {"manter": false, "densidade": 1.0, "luzes": 10, "textura": 2048, "nivel": 1, "sombras": 2, "msaa": 2, "oclusao": false, "brilho": false, "detalhe": 2.0, "render": 1.0, "vidro": true, "normal": true, "aspereza": true, "hdri": false, "reflexo": false, "volume": false, "borrao": 0.0, "ruido": true, "particulas": 0.7, "pedacos": 4, "visao": 700.0, "mato": 0.5, "arvores_longe": 1, "lampadas": 6, "vento": true, "ssr": false, "gi": false},
	"alta": {"manter": false, "densidade": 1.0, "luzes": 24, "textura": 0, "nivel": 1, "sombras": 3, "msaa": 4, "oclusao": true, "brilho": false, "detalhe": 1.0, "render": 1.0, "vidro": true, "normal": true, "aspereza": true, "hdri": true, "reflexo": false, "volume": false, "borrao": 0.0, "ruido": true, "particulas": 1.0, "pedacos": 5, "visao": 1400.0, "mato": 1.0, "arvores_longe": 2, "lampadas": 10, "vento": true, "ssr": false, "gi": false},
	"maxima": {"manter": false, "densidade": 1.0, "luzes": 64, "textura": 0, "nivel": 2, "sombras": 4, "msaa": 4, "oclusao": true, "brilho": true, "detalhe": 0.6, "render": 1.0, "vidro": true, "normal": true, "aspereza": true, "hdri": true, "reflexo": true, "volume": false, "borrao": 0.0, "ruido": true, "particulas": 1.3, "pedacos": 6, "visao": 3000.0, "mato": 1.6, "arvores_longe": 3, "lampadas": 16, "vento": true, "ssr": false, "gi": false},
	"ultra": {"manter": false, "densidade": 1.0, "luzes": 64, "textura": 0, "nivel": 3, "sombras": 4, "msaa": 8, "oclusao": true, "brilho": true, "detalhe": 0.3, "render": 1.25, "vidro": true, "normal": true, "aspereza": true, "hdri": true, "reflexo": true, "volume": true, "borrao": 0.0, "ruido": true, "particulas": 1.8, "pedacos": 7, "visao": 6000.0, "mato": 2.4, "arvores_longe": 5, "lampadas": 24, "vento": true, "ssr": true, "gi": true}}

static func iniciar(pasta := "") -> void:
	raiz = pasta if pasta != "" else ProjectSettings.globalize_path("res://").path_join("../dados").simplify_path()
	for p in ["mesas", "biblioteca", "lixeira", "importando", "fotos"]: DirAccess.make_dir_recursive_absolute(raiz + "/" + p)
	cfg = CFG_PADRAO.duplicate(true); var meu: Dictionary = ler(raiz + "/config.json", {})
	if not meu.has("sombras") and QUALIDADES.has(meu.get("qualidade", "")): cfg.merge(QUALIDADES[meu.qualidade], true)      # veio da 6.0
	if meu.has("sombras") and not meu.has("nivel") and QUALIDADES.has(meu.get("qualidade", "")): meu.merge(QUALIDADES[meu.qualidade])      # veio da 6.3: só o que é novo
	elif not meu.has("densidade") and QUALIDADES.has(meu.get("qualidade", "")): meu.merge(QUALIDADES[meu.qualidade])      # veio da 6.4
	cfg.merge(meu, true)

# A qualidade com que um PC novo começa. "" = a normal.
static func sugerida(ram: int, nucleos: int, placa_junto: bool) -> String:
	if ram > 0 and ram < 5.5e9 or nucleos <= 2: return "fraca"
	if placa_junto: return "baixa" if ram > 0 and ram < 9.0e9 or nucleos <= 4 else "media"
	return "media" if ram > 0 and ram < 9.0e9 else ""
# A qualidade que este PC aguenta, já medida aqui mesmo.
static func sugerida_aqui() -> String:
	var q := sugerida(int(OS.get_memory_info().physical), OS.get_processor_count(), RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU); return q if q != "" else "alta"
# O valor de fábrica de uma opção, numa cópia que se pode mexer.
static func de_fabrica(ch: String): var v = CFG_PADRAO[ch]; return v.duplicate(true) if v is Dictionary or v is Array else v
static func ler(arq: String, padrao = null):
	if not FileAccess.file_exists(arq): return padrao
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(arq)) != OK: return padrao
	return j.data

# Escreve ao lado, confere lendo de volta e só então troca. Uma queda de luz no meio não estraga o arquivo bom.
static func gravar(arq: String, d) -> bool:
	var txt := JSON.stringify(d, " "); var tmp := arq + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null: return false
	f.store_string(txt); f.flush(); var ok := f.get_error() == OK; f.close()
	if not ok or FileAccess.get_file_as_string(tmp) != txt: DirAccess.remove_absolute(tmp); return false
	return DirAccess.rename_absolute(tmp, arq) == OK

static func salvar_cfg() -> void: gravar(raiz + "/config.json", cfg)
static func novo_id() -> String: return "%x%05x" % [int(Time.get_unix_time_from_system() * 1000.0), randi() % 0xFFFFF]

# ---------------------------------------------------------------- Mesas
static func pasta_mesa(id: String) -> String: return raiz + "/mesas/" + id

static func mesas() -> Array:
	var l := []
	for id in DirAccess.get_directories_at(raiz + "/mesas"):
		var arq := pasta_mesa(id) + "/mesa.json"
		var d = ler(arq)
		if d is Dictionary and d.has("mesa"): l.append({"id": id, "nome": d.mesa.nome, "quando": FileAccess.get_modified_time(arq), "pecas": d.pecas.size()})
		elif FileAccess.file_exists(arq): l.append({"id": id, "nome": "Mesa com defeito", "quando": FileAccess.get_modified_time(arq), "pecas": 0, "defeito": true})
	l.sort_custom(func(a, b): return a.quando > b.quando)
	return l

static func salvar_mesa(id: String, d: Dictionary) -> bool:
	var p := pasta_mesa(id); DirAccess.make_dir_recursive_absolute(p + "/versoes")
	var arq := p + "/mesa.json"
	if FileAccess.file_exists(arq):
		var nome := Time.get_datetime_string_from_system().replace("-", "").replace(":", "").replace("T", "-")
		var alvo := p + "/versoes/" + nome + ".json"; var n := 1
		while FileAccess.file_exists(alvo): n += 1; alvo = p + "/versoes/%s-%02d.json" % [nome, n]
		DirAccess.copy_absolute(arq, alvo)
		var v := versoes(id)
		while v.size() > int(cfg.get("versoes", 15)): DirAccess.remove_absolute(p + "/versoes/" + v.pop_back())
	if not gravar(arq, d): return false
	DirAccess.remove_absolute(p + "/recuperacao.json")
	return true

# Da mais nova para a mais antiga.
static func versoes(id: String) -> Array:
	var v := Array(DirAccess.get_files_at(pasta_mesa(id) + "/versoes")); v.sort(); v.reverse(); return v

static func abrir_mesa(id: String, arquivo := "mesa.json"):
	var d = ler(pasta_mesa(id) + "/" + arquivo)
	return d if d is Dictionary and d.has("mesa") and d.has("pecas") else null

static func duplicar_mesa(id: String) -> String:
	var d = abrir_mesa(id)
	if d == null: return ""
	var novo := novo_id(); d.mesa.nome = str(d.mesa.nome) + " (cópia)"
	if not salvar_mesa(novo, d): return ""
	if FileAccess.file_exists(pasta_mesa(id) + "/capa.jpg"): DirAccess.copy_absolute(pasta_mesa(id) + "/capa.jpg", pasta_mesa(novo) + "/capa.jpg")
	return novo

static func excluir_mesa(id: String) -> bool:   # vai para a lixeira do tabuleiro, nunca some de vez
	return DirAccess.rename_absolute(pasta_mesa(id), raiz + "/lixeira/" + id + "-" + novo_id()) == OK

# ---------------------------------------------------------------- Biblioteca
static func itens() -> Array:
	var l := []
	for id in DirAccess.get_directories_at(raiz + "/biblioteca"):
		var d = ler(raiz + "/biblioteca/" + id + "/info.json")
		if d is Dictionary: l.append(d)
	l.sort_custom(func(a, b): return a.criado > b.criado if a.criado != b.criado else a.nome.naturalnocasecmp_to(b.nome) < 0)
	return l
static func pasta_item(id: String) -> String: return raiz + "/biblioteca/" + id
static func salvar_item(d: Dictionary) -> void: gravar(pasta_item(d.id) + "/info.json", d)
static func excluir_item(id: String) -> bool: Recorte.esperar(pasta_item(id)); return DirAccess.rename_absolute(pasta_item(id), raiz + "/lixeira/" + id + "-" + novo_id()) == OK

# ---------------------------------------------------------------- Recuperação (a mesa salva nunca é tocada)
static func recuperacoes() -> Array:
	var l := []
	for id in DirAccess.get_directories_at(raiz + "/mesas"):
		var r := pasta_mesa(id) + "/recuperacao.json"; var m := pasta_mesa(id) + "/mesa.json"
		if not FileAccess.file_exists(r): continue
		var d = ler(r)
		if d is Dictionary and d.has("mesa") and (not FileAccess.file_exists(m) or FileAccess.get_modified_time(r) >= FileAccess.get_modified_time(m)): l.append({"id": id, "nome": d.mesa.nome, "quando": FileAccess.get_modified_time(r)})
	l.sort_custom(func(a, b): return a.quando > b.quando); return l
static func descartar_recuperacao(id: String) -> void:
	DirAccess.remove_absolute(pasta_mesa(id) + "/recuperacao.json")
	if not FileAccess.file_exists(pasta_mesa(id) + "/mesa.json"): DirAccess.remove_absolute(pasta_mesa(id))   # só apaga se estiver vazia
