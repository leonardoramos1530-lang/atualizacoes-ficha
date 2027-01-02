class_name Importador
extends Node
# Fila de importação. Modelos passam pelo conversor num processo separado; imagens entram direto.

signal andou(pedido: Dictionary)
signal pronto(pedido: Dictionary, item: Dictionary)
signal falhou(pedido: Dictionary, erro: String)

const MODELOS := ["3ds", "3mf", "abc", "ac", "amf", "ase", "b3d", "blend", "bvh", "cob", "dae", "dxf", "fbx", "glb", "gltf", "hmp", "ifc", "irr", "lwo", "lws", "md2", "md3", "md5mesh", "mdl", "ms3d", "nff", "obj", "off", "ogex", "pk3", "ply", "pmx", "q3o", "smd", "step", "stl", "stp", "usd", "usda", "usdc", "usdz", "vrm", "x", "x3d", "xgl", "zae"]
const IMAGENS := ["png", "jpg", "jpeg", "webp", "bmp", "tga", "svg"]
const SO_NO_PROGRAMA := {"max": "3ds Max", "ztl": "ZBrush", "zpr": "ZBrush", "c4d": "Cinema 4D", "ma": "Maya", "mb": "Maya", "skp": "SketchUp", "unity3d": "Unity", "uasset": "Unreal"}

var fila := []
var atual := {}
var _pid := -1
var _t := 0.0

static func e_modelo(a: String) -> bool: return a.get_extension().to_lower() in MODELOS
static func e_imagem(a: String) -> bool: return a.get_extension().to_lower() in IMAGENS

static func python() -> String:
	for v in ["313", "312", "311", "314", "310"]:
		var p = OS.get_environment("LOCALAPPDATA") + "/Programs/Python/Python" + v + "/pythonw.exe"
		if FileAccess.file_exists(p): return p
	return "pythonw.exe"

# Pastas viram os arquivos de dentro. Imagens que são a pintura de um modelo solto junto não entram como peça.
static func separar(arqs: Array) -> Dictionary:
	var tudo := []; var mod := []; var img := []; var ruim := []
	for a in arqs:
		if DirAccess.dir_exists_absolute(a): _varrer(a, tudo)
		else: tudo.append(a)
	for a in tudo:
		if e_modelo(a): mod.append(a)
	for a in tudo:
		if e_modelo(a): continue
		if e_imagem(a):
			var pintura := false
			for m in mod:
				if m.get_base_dir() == a.get_base_dir(): pintura = true; break
			if not pintura: img.append(a)
		elif not a.get_extension().to_lower() in ["mtl", "bin", "txt", "json", "md"]: ruim.append(a)
	return {"modelos": mod, "imagens": img, "ruins": ruim}

static func _varrer(p: String, l: Array, fundo := 0) -> void:
	for f in DirAccess.get_files_at(p): l.append(p + "/" + f)
	if fundo < 4:
		for d in DirAccess.get_directories_at(p): _varrer(p + "/" + d, l, fundo + 1)

func pedir(arq: String, extra := {}) -> void:
	var p := {"arquivo": arq, "nome": arq.get_file().get_basename(), "fase": "esperando", "n": Dados.novo_id()}
	p.merge(extra); fila.append(p); andou.emit(p)

func ocupado() -> bool: return not fila.is_empty() or not atual.is_empty()

func _process(dt: float) -> void:
	if atual.is_empty():
		if fila.is_empty(): return
		atual = fila.pop_front()
		if e_imagem(atual.arquivo): _imagem(); return
		var prog = Dados.raiz + "/importando/" + atual.n + ".json"; atual.prog = prog
		atual.fase = "lendo"; andou.emit(atual); _t = 0.0
		var ferr := ProjectSettings.globalize_path("res://").path_join("../ferramentas/conversor/importar.py").simplify_path()
		_pid = OS.create_process(python(), [ferr, atual.arquivo, Dados.raiz + "/biblioteca", prog])
		if _pid <= 0: _erro("Não encontrei o Python, que faz a conversão.")
		return
	_t += dt
	if _t < 0.15: return
	_t = 0.0
	var d = Dados.ler(atual.prog)
	if d is Dictionary:
		if d.fase == "pronto":
			var it = Dados.ler(Dados.pasta_item(d.id) + "/info.json"); var p := atual; _fim()
			if it is Dictionary: pronto.emit(p, it)
			else: falhou.emit(p, "O modelo convertido não abriu.")
			return
		if d.fase == "erro": _erro(d.erro); return
		if d.fase != atual.fase: atual.fase = d.fase; andou.emit(atual)
	if not OS.is_process_running(_pid):
		d = Dados.ler(atual.prog)
		if not (d is Dictionary and d.fase in ["pronto", "erro"]): _erro("O conversor fechou no meio.")

func _erro(t: String) -> void: var p := atual; _fim(); falhou.emit(p, t)
func _fim() -> void:
	if atual.has("prog"): DirAccess.remove_absolute(atual.prog)
	atual = {}; _pid = -1

func _imagem() -> void:
	var p := atual; var arq: String = p.arquivo; var ident := FileAccess.get_md5(arq).substr(0, 16); var pasta := Dados.pasta_item(ident)
	var it = Dados.ler(pasta + "/info.json")
	if not it is Dictionary:
		var i := Image.load_from_file(arq)
		if i == null or i.is_empty(): _erro("A imagem não abriu."); return
		DirAccess.make_dir_recursive_absolute(pasta); var e := minf(1.0, 8192.0 / maxi(i.get_width(), i.get_height()))
		if e < 1.0: i.resize(int(i.get_width() * e), int(i.get_height() * e), Image.INTERPOLATE_LANCZOS)
		i.save_webp(pasta + "/imagem.webp", false); var m := i.duplicate(); var k := 256.0 / maxi(m.get_width(), m.get_height())
		if k < 1.0: m.resize(maxi(1, int(m.get_width() * k)), maxi(1, int(m.get_height() * k)), Image.INTERPOLATE_LANCZOS)
		m.save_png(pasta + "/miniatura.png")
		var n: String = arq.get_file().get_basename().replace("_", " ").replace("-", " ").strip_edges()
		it = {"id": ident, "nome": n.left(1).to_upper() + n.substr(1, 59), "tipo": "imagem", "origem": arq.get_file(), "largura": i.get_width(), "altura": i.get_height(), "favorito": false, "criado": Time.get_datetime_string_from_system(false, true).left(16)}
		Dados.salvar_item(it)
	_fim(); pronto.emit(p, it)
