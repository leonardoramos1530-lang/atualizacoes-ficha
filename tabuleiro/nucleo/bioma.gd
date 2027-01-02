class_name Bioma
# O que existe em cada mundo: pisos, plantas, pedras, céu e o que já vem ligado. Aqui só há dados; quem monta é Mundo.
# Pisos do chão (peso em cada ponto): 0 grama, 1 capim seco, 2 mata, 3 neve, 4 areia, 5 basalto, 6 terra, 7 calçada. A rocha aparece sozinha nas encostas.

# a e b: os dois pisos que se misturam em manchas; t: o da trilha. obj: [peça, quantas por pedaço de 48 m, tamanho, tipo] (tipo: p planta, r pedra, m mato rasteiro). cor: a cor no mapa.
const BIOMAS := {
	"campo": {"a": 0, "b": 1, "mix": 0.30, "t": 6, "cor": "7f9c4e", "obj": [["arvore1", 2.2, 1.0, "p"], ["arvore2", 1.2, 1.0, "p"], ["moita", 4, 1.0, "p"], ["rocha1", 1.6, 1.0, "r"], ["rocha3", 0.12, 1.0, "r"], ["capim", 416, 1.0, "m"], ["flor", 108.8, 1.0, "m"]]},
	"floresta": {"a": 2, "b": 0, "mix": 0.42, "t": 6, "cor": "4c6a36", "obj": [["pinheiro", 8, 1.0, "p"], ["pinheiro2", 4, 1.0, "p"], ["arvore1", 6, 1.0, "p"], ["arvore3", 2.5, 1.0, "p"], ["arvore2", 1.5, 1.1, "p"], ["moita", 8, 1.0, "p"], ["samambaia", 76.8, 1.0, "m"], ["cogumelo", 2, 0.5, "m"], ["rocha1", 2, 1.0, "r"], ["capim", 192, 0.9, "m"]]},
	"montanha": {"a": 0, "b": 6, "mix": 0.22, "t": 6, "cor": "7c8a58", "obj": [["pinheiro", 6, 1.0, "p"], ["pinheiro2", 2, 1.0, "p"], ["rocha1", 4, 1.2, "r"], ["rocha2", 1.6, 1.2, "r"], ["rocha3", 0.7, 1.1, "r"], ["penhasco", 0.16, 1.2, "r"], ["moita", 2, 1.0, "p"], ["capim", 224, 0.9, "m"]]},
	"tundra": {"a": 3, "b": 3, "mix": 0.5, "t": 3, "pt": 6, "cor": "e6edf6", "obj": [["pinheiro_neve", 2.0, 1.0, "p"], ["rocha1", 2.0, 1.0, "r"], ["rocha2", 0.6, 1.1, "r"], ["seca", 0.5, 0.9, "p"], ["capim_seco", 32, 0.7, "m"]]},
	"taiga": {"a": 3, "b": 2, "mix": 0.16, "t": 3, "pt": 6, "cor": "8fa79c", "obj": [["pinheiro_neve", 7, 1.0, "p"], ["pinheiro", 12, 1.0, "p"], ["pinheiro2", 5, 1.0, "p"], ["rocha1", 1.6, 1.0, "r"], ["seca", 0.8, 1.0, "p"]]},
	"deserto": {"a": 4, "b": 4, "mix": 0.5, "t": 6, "cor": "dcb878", "obj": [["cacto", 1.6, 1.0, "p"], ["rocha2", 0.7, 1.3, "r"], ["rocha1", 1.4, 1.1, "r"], ["rocha3", 0.18, 1.2, "r"], ["ossos", 0.06, 1.0, "r"], ["moita_seca", 1.6, 0.8, "p"], ["capim_seco", 64, 0.8, "m"]]},
	"ermo": {"a": 1, "b": 6, "mix": 0.3, "t": 6, "cor": "958a5a", "obj": [["seca", 2.2, 1.0, "p"], ["rocha1", 3.2, 1.0, "r"], ["rocha2", 0.7, 1.0, "r"], ["capim_seco", 384, 1.1, "m"], ["ossos", 0.05, 0.8, "r"], ["moita_seca", 3, 1.0, "p"]]},
	"ilhas": {"a": 0, "b": 4, "mix": 0.15, "t": 4, "cor": "8caa5a", "obj": [["palmeira", 5, 1.0, "p"], ["rocha1", 2, 1.0, "r"], ["rocha3", 0.3, 1.0, "r"], ["moita", 4, 1.0, "p"], ["capim", 192, 1.0, "m"], ["flor", 38.4, 1.0, "m"]]},
	"lava": {"a": 5, "b": 5, "mix": 0.5, "t": 6, "cor": "463c3c", "obj": [["basalto", 2.2, 1.0, "r"], ["rocha2", 1.5, 1.2, "r"], ["penhasco", 0.2, 1.0, "r"], ["seca", 0.7, 0.9, "p"]]},
	"avernus": {"a": 6, "b": 5, "mix": 0.42, "t": 5, "cor": "7a4636", "obj": [["penhasco", 0.5, 1.2, "r"], ["rocha2", 2.2, 1.2, "r"], ["basalto", 0.9, 1.1, "r"], ["ossos", 0.35, 1.3, "r"], ["seca", 1.2, 1.1, "p"], ["rocha1", 3, 1.1, "r"]]},
	"faeria": {"a": 0, "b": 0, "mix": 0.5, "t": 6, "cor": "4fa088", "obj": [["arvore2", 3.2, 1.25, "p", ["f0a0e8", "b890ff", "80e0d0", "ffb0c8"]], ["arvore1", 3, 1.1, "p", ["ffb0e0", "a0c0ff", "90f0c0"]], ["cogumelo_gigante", 0.8, 0.8, "r"], ["cogumelo", 8, 0.8, "m"], ["cristal", 0.35, 0.8, "r"], ["moita", 4, 1.0, "p", ["c8a0ff", "90e8c8", "ff98c8"]], ["flor", 288, 1.1, "m"], ["capim", 224, 1.1, "m", ["80e8c8", "a8b0ff"]], ["samambaia", 44.8, 1.2, "m", ["90f0d0"]]]},
	"sombras": {"a": 1, "b": 6, "mix": 0.5, "t": 6, "cor": "5c5a60", "obj": [["seca", 7, 1.1, "p", ["8a8890"]], ["rocha1", 3, 1.0, "r"], ["rocha2", 1.0, 1.2, "r"], ["capim_seco", 288, 1.1, "m", ["9a98a4"]], ["moita_seca", 3, 1.0, "p", ["8c8a96"]], ["menir", 0.05, 0.9, "r"]]},
	"pantano": {"a": 2, "b": 0, "mix": 0.45, "t": 6, "cor": "56623c", "obj": [["arvore2", 1.6, 1.0, "p", ["b8c090"]], ["seca", 3, 1.0, "p"], ["junco", 192, 1.0, "m"], ["samambaia", 70.4, 1.0, "m"], ["moita", 5, 1.0, "p", ["b0c088"]], ["cogumelo", 3, 0.7, "m"], ["rocha1", 1, 1.0, "r"]]},
	"fungos": {"a": 6, "b": 5, "mix": 0.5, "t": 6, "cor": "6a6478", "obj": [["cogumelo_gigante", 1.4, 0.75, "r"], ["estalagmite", 5, 1.0, "r"], ["cristal", 0.8, 0.7, "r"], ["cogumelo", 10, 0.9, "m"], ["rocha1", 3, 1.0, "r"]]},
	"astral": {"a": 5, "b": 5, "mix": 0.5, "t": 5, "cor": "2c2460", "obj": [["cristal", 0.25, 1.2, "r"]]},
	"mar": {"a": 4, "b": 4, "mix": 0.5, "t": 4, "cor": "2f78a8", "obj": []},
	"vale": {"a": 3, "b": 3, "mix": 0.5, "t": 3, "pt": 6, "cor": "dfe8f2", "obj": [["pinheiro_neve", 0.5, 0.9, "p"], ["rocha1", 1.4, 1.0, "r"], ["rocha2", 0.4, 1.0, "r"], ["capim_seco", 25.6, 0.7, "m"]]}}

# relevo: ondas do chão em metros; serra: altura das montanhas; agua: null, 1 água, 2 lava, 3 gelo. ceu: cor do alto, do pé e o tipo (1 com dia e noite, 2 estrelas sempre, 3 sem sol).
# tons: muda a cor de um piso. cid: quantas cidades já vêm. vem: o que já nasce ligado.
const TIPOS := {
	"campo": {"nome": "Campo", "grupo": "terra", "bio": "campo", "relevo": 1.8, "serra": 0.0, "agua": null, "ceu": ["3f7fc8", "c6dcee", 1], "ruina": 0.05, "cid": 0.0},
	"floresta": {"nome": "Floresta", "grupo": "terra", "bio": "floresta", "relevo": 2.6, "serra": 0.0, "agua": null, "ceu": ["4a86bc", "c2d8de", 1], "ruina": 0.05, "cid": 0.0},
	"montanhas": {"nome": "Montanhas", "grupo": "terra", "bio": "montanha", "relevo": 3.0, "serra": 150.0, "agua": null, "ceu": ["3a78c0", "c8dcf0", 1], "ruina": 0.04, "cid": 0.0, "topo": [52.0, 84.0]},
	"neve": {"nome": "Ermos gelados", "grupo": "terra", "bio": "tundra", "relevo": 2.6, "serra": 105.0, "agua": null, "ceu": ["5f8cc0", "dbe6f2", 1], "ruina": 0.04, "cid": 0.0, "ar": {"neve": 0.4}, "topo": [-5.0, 0.0], "frio": 1.0},
	"deserto": {"nome": "Deserto", "grupo": "terra", "bio": "deserto", "relevo": 6.0, "serra": 0.0, "agua": null, "ceu": ["4a90d4", "f0dcb8", 1], "ruina": 0.05, "cid": 0.0, "ar": {"poeira": 0.3}, "rocha": "d8a078"},
	"ermos": {"nome": "Ermos", "grupo": "terra", "bio": "ermo", "relevo": 2.4, "serra": 0.0, "agua": null, "ceu": ["6f86a4", "c8ccc8", 1], "ruina": 0.08, "cid": 0.0},
	"pantano": {"nome": "Pântano", "grupo": "terra", "bio": "pantano", "relevo": 1.1, "serra": 0.0, "agua": 1, "nivel": -0.35, "ceu": ["7a8c84", "b4beaa", 1], "ruina": 0.05, "cid": 0.0, "ar": {"bruma": 0.35, "vagalume": 0.3}, "agua_cor": ["18241a", "34442c"]},
	"mar": {"nome": "Arquipélago", "grupo": "agua", "bio": "ilhas", "relevo": 1.4, "serra": 0.0, "agua": 1, "ceu": ["3a86d0", "cfe6f2", 1], "ruina": 0.04, "cid": 0.0},
	"oceano": {"nome": "Mar sem fim", "grupo": "agua", "bio": "mar", "relevo": 0.0, "serra": 0.0, "agua": 1, "ceu": ["3a80cc", "c8e0f0", 1], "ruina": 0.0, "cid": 0.0},
	"vulcao": {"nome": "Lava", "grupo": "terra", "bio": "lava", "relevo": 3.4, "serra": 120.0, "agua": 2, "ceu": ["2a1418", "8a3c22", 3], "ruina": 0.03, "cid": 0.0, "ar": {"brasa": 0.5, "cinza": 0.3}, "rocha": "5a4c4c", "topo": [900.0, 999.0]},
	"faerun": {"nome": "Faerûn", "grupo": "dnd", "bio": "misto", "relevo": 3.0, "serra": 130.0, "agua": 1, "ceu": ["3f7fc8", "c6dcee", 1], "ruina": 0.06, "cid": 1.0, "topo": [50.0, 82.0]},
	"vale": {"nome": "Vale do Vento Gélido", "grupo": "dnd", "bio": "carta", "relevo": 2.4, "serra": 0.0, "agua": 3, "ceu": ["5c82b0", "cfdcea", 1], "ruina": 0.02, "cid": 0.0, "ar": {"neve": 0.12}, "topo": [-50.0, -40.0], "frio": 1.0, "carta": "vale"},
	"avernus": {"nome": "Avernus", "grupo": "dnd", "bio": "avernus", "relevo": 4.0, "serra": 130.0, "agua": 2, "nivel": -2.2, "ceu": ["2c0c0c", "a43a1c", 3], "ruina": 0.06, "cid": 0.0, "ar": {"brasa": 0.35, "cinza": 0.35}, "tons": {6: "b48a78", 5: "a88078"}, "rocha": "b87a68", "topo": [900.0, 999.0]},
	"faeria": {"nome": "Agrestia das Fadas", "grupo": "dnd", "bio": "faeria", "relevo": 3.4, "serra": 0.0, "agua": null, "ceu": ["4a48b8", "f0b8d8", 1], "ruina": 0.06, "cid": 0.0, "ar": {"vagalume": 0.6, "centelha": 0.3}, "cam": {0: 15}, "rocha": "b0a0d0"},
	"sombras": {"nome": "Pendor das Sombras", "grupo": "dnd", "bio": "sombras", "relevo": 3.0, "serra": 90.0, "agua": null, "ceu": ["1c1e28", "585c68", 3], "ruina": 0.12, "cid": 0.0, "ar": {"cinza": 0.3, "bruma": 0.3}, "tons": {1: "7e7c88", 6: "84808a"}, "rocha": "8a8894", "topo": [900.0, 999.0]},
	"subterraneo": {"nome": "Subterrâneo", "grupo": "dnd", "bio": "fungos", "relevo": 1.2, "serra": 0.0, "agua": null, "ceu": ["020206", "0e0e1a", 4], "ruina": 0.04, "cid": 0.0, "forma": "caverna", "tons": {6: "8c86a0", 5: "9a98b4"}, "rocha": "9490a8", "ar": {"centelha": 0.15}, "topo": [900.0, 999.0]},
	"ar": {"nome": "Plano do Ar", "grupo": "dnd", "bio": "campo", "relevo": 1.0, "serra": 0.0, "agua": null, "ceu": ["3c84d8", "dcecf8", 1], "ruina": 0.10, "cid": 0.0, "forma": "ilhas", "ar": {"nuvem": 0.0}},
	"astral": {"nome": "Plano Astral", "grupo": "dnd", "bio": "astral", "relevo": 0.0, "serra": 0.0, "agua": null, "ceu": ["0a0620", "35256e", 2], "ruina": 0.0, "cid": 0.0, "forma": "astral", "ar": {"centelha": 0.35}},
	"cidade": {"nome": "Cidades medievais", "grupo": "feito", "bio": "campo", "relevo": 1.6, "serra": 0.0, "agua": null, "ceu": ["3f7fc8", "c6dcee", 1], "ruina": 0.03, "cid": 3.0, "origem": "cidade"},
	"metropole": {"nome": "Cidade sem fim", "grupo": "feito", "bio": "campo", "relevo": 0.0, "serra": 0.0, "agua": null, "ceu": ["3f7fc8", "c6dcee", 1], "ruina": 0.0, "cid": 0.0, "forma": "metropole"},
	"castelo": {"nome": "Castelo", "grupo": "feito", "bio": "campo", "relevo": 2.2, "serra": 0.0, "agua": null, "ceu": ["3f7fc8", "c6dcee", 1], "ruina": 0.03, "cid": 0.0, "origem": "castelo"},
	"masmorra": {"nome": "Masmorra", "grupo": "feito", "bio": "fungos", "relevo": 0.0, "serra": 0.0, "agua": null, "ceu": ["020203", "0a090c", 4], "ruina": 0.0, "cid": 0.0, "forma": "masmorra", "topo": [900.0, 999.0]},
	"meu": {"nome": "Construir do zero", "grupo": "feito", "bio": "carta", "relevo": 1.6, "serra": 0.0, "agua": 1, "ceu": ["3f7fc8", "c6dcee", 1], "ruina": 0.0, "cid": 0.0, "topo": [60.0, 95.0], "carta": "minha"}}
const GRUPOS := [["terra", "Terras"], ["agua", "Águas"], ["dnd", "Mundos de D&D"], ["feito", "Cidades e masmorras"]]

const PADRAO := {"tipo": "", "semente": 7, "relevo": 1.0, "serra": 1.0, "plantas": 1.0, "pedras": 1.0, "mato": 1.0, "ruinas": 1.0, "trilhas": true, "plano": false, "cidades": -1.0,
	"ilhas": 1.0, "ilha_tam": 1.0, "ilha_forma": "solta", "ilha_alt": 1.0, "ilha_longe": 1.0, "planetas": 1.0, "deuses": 1.0, "pedras_ar": 1.0,
	"sala": 1.0, "corredor": 2, "voltas": 0.35, "limite": 0, "castelo": 1.0, "alinha": true, "distancia": 1.0,
	"tirados": [], "sem_teto": [], "tetos": true, "carta": {},
	"barro": {}, "portas": {},      # barro: o relevo feito à mão (Barro). portas: chave da casa -> {porta: aberta?}
	"corte": {}, "cavas": []}      # corte: chave da casa -> andares à vista (0 = inteira). cavas: [x, z, altura do piso, largura, comprimento (0 = redonda, e a largura vira raio), 1 = com teto]
static func de(t: String) -> Dictionary: return TIPOS.get(t, {})
