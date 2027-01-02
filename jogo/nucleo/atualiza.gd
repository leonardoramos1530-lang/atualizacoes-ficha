class_name Atualiza
extends Node
# Procura uma versão mais nova na página do projeto e baixa só os arquivos que mudaram. Eles ficam em "novo", ao lado do jogo, e o JOGAR troca na próxima vez que abrir.
# Só existe na cópia dos amigos (a que tem JOGAR.bat do lado). O PC de quem faz o jogo nunca é mexido.

const NOME := "6.6 BETA"; const NUMERO := "6.6.0.0"
const PAGINA := "https://raw.githubusercontent.com/leonardoramos1530-lang/atualizacoes-ficha/main/tabuleiro/"
var p; var url := PAGINA; var casa := ""; var novo := ""; var man := {}; var falta := []; var total := 0; var feito := 0; var estado := ""      # "", "olhando", "tem", "baixando", "pronto", "erro"
signal andou

func iniciar(principal, pasta := "", endereco := "") -> void:
	p = principal; casa = pasta if pasta != "" else ProjectSettings.globalize_path("res://").simplify_path().trim_suffix("/"); novo = casa.get_base_dir() + "/novo"; if endereco != "": url = endereco
	if not FileAccess.file_exists(casa.get_base_dir() + "/JOGAR.bat"): return
	if FileAccess.file_exists(novo + "/pronto.txt"): estado = "pronto"; return
	olhar()
static func maior(a: String, b: String) -> bool:      # a é mais nova que b?
	var x := a.split("."); var y := b.split(".")
	for k in maxi(x.size(), y.size()): var i := int(x[k]) if k < x.size() else 0; var j := int(y[k]) if k < y.size() else 0; if i != j: return i > j
	return false
static func caminho_ok(a) -> bool: return a is String and a.length() < 200 and a != "" and not a.begins_with("/") and not ".." in a and not ":" in a and not "\\" in a and a.get_extension().to_lower() in ["gd", "uid", "gdshader", "gdshaderinc", "godot", "res", "scn", "tscn", "tres", "json", "glb", "png", "webp", "jpg", "ogg", "wav", "mp3", "ttf", "import", "ctex", "cfg", "sample", "fontdata", "oggvorbisstr", "cache", "svg", "ico", "bin", "txt"]
func _pede(a: String) -> Array:      # [deu certo, bytes]
	var h := HTTPRequest.new(); h.timeout = 40.0; h.use_threads = true; h.body_size_limit = 64 * 1024 * 1024; add_child(h); if h.request(url + a) != OK: h.queue_free(); return [false, PackedByteArray()]
	var r: Array = await h.request_completed; h.queue_free(); return [r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200, r[3]]
func olhar() -> void:
	estado = "olhando"; var r: Array = await _pede("versao.json"); estado = ""; if not r[0]: return      # sem internet ou sem nada publicado: segue a vida
	var d = JSON.parse_string((r[1] as PackedByteArray).get_string_from_utf8()); if not d is Dictionary or not d.get("versao") is String or not d.get("arquivos") is Array or not maior(d.versao, NUMERO): return
	man = d; falta = []; total = 0
	for x in d.arquivos:
		if not x is Dictionary or not caminho_ok(x.get("a")) or not x.get("h") is String: continue
		if FileAccess.get_sha256(casa + "/" + x.a) != x.h: falta.append(x); total += int(x.get("t", 0))
	if falta.is_empty(): return
	estado = "tem"; andou.emit()
	if p: p.ui.perguntar("Há uma versão nova: %s" % str(d.get("nome", d.versao)), "%s\n\nSão %s MB. As suas mesas e a sua biblioteca não mudam." % [str(d.get("notas", "")).left(400), str(snappedf(total / 1048576.0, 0.1)).replace(".", ",")], [["Atualizar agora", func(): baixar()], ["Depois", func(): pass]])
func baixar() -> void:
	estado = "baixando"; feito = 0; _apaga(novo); if p: p.ui.aviso("Baixando a versão nova. Pode continuar jogando.")
	for x in falta:
		var bom := false
		for vez in 3:
			var r: Array = await _pede(str(x.get("u", x.a)).uri_encode().replace("%2F", "/")); if not r[0]: await get_tree().create_timer(1.5).timeout; continue
			var h := HashingContext.new(); h.start(HashingContext.HASH_SHA256); var b: PackedByteArray = r[1]; if not b.is_empty(): h.update(b)
			if h.finish().hex_encode() != x.h: continue
			var c: String = novo + "/" + x.a; DirAccess.make_dir_recursive_absolute(c.get_base_dir()); var f := FileAccess.open(c, FileAccess.WRITE); if f == null: continue
			f.store_buffer(b); f.close(); bom = true; break
		if not bom: estado = "erro"; _apaga(novo); andou.emit(); if p: p.ui.aviso("Não consegui baixar a versão nova. Tento de novo quando você abrir o jogo outra vez.", true)
		if not bom: return
		feito += int(x.get("t", 0)); andou.emit()
	var fi := FileAccess.open(novo + "/pronto.txt", FileAccess.WRITE); fi.store_string(str(man.versao)); fi.close(); estado = "pronto"; andou.emit()      # só agora o JOGAR pode trocar
	if p: p.ui.perguntar("Versão nova pronta", "Feche o tabuleiro e abra JOGAR de novo. A troca leva alguns segundos.", [["Fechar agora", func(): p.sair() if p.has_method("sair") else p.get_tree().quit()], ["Depois", func(): pass]])
static func _apaga(d: String) -> void:
	if not DirAccess.dir_exists_absolute(d) or not d.ends_with("/novo"): return
	_limpa(d)
static func _limpa(d: String) -> void:
	for a in DirAccess.get_files_at(d): DirAccess.remove_absolute(d + "/" + a)
	for s in DirAccess.get_directories_at(d): _limpa(d + "/" + s)
	DirAccess.remove_absolute(d)
