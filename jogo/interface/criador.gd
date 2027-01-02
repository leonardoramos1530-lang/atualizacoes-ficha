class_name Criador
extends HBoxContainer
# Criador de tokens: imagem, recorte, contorno, base, tamanho e a ficha com que o token vai agir. O que se vê à esquerda é o que vai para a mesa.

var p; var ui: Interface
var d := {"nome": "", "formato": "figura", "contorno": "ffffff", "borda": 0.025, "base": "2c2c33", "base_forma": "redonda", "tamanho": 1.0, "vinculo": {}, "tirar": true, "tol": 0.2, "favorito": false,
	"nitidez": 1.0, "brilho": 1.0, "gira": 0, "espelha": false, "zoom": 1.0, "px": 0.0, "py": 0.0, "anel": "", "anel_cor": "d8a33c"}
var orig: Image; var verso: Image; var id := ""
var prev := Previa.new(); var _op := VBoxContainer.new(); var _nome := LineEdit.new(); var _pronta := {}; var _tarefa := -1; var _de_novo := false; var _t := -1.0; var _vazio: Control; var _pe := HBoxContainer.new(); var _rolo: ScrollContainer
signal calculou

func _ready() -> void:
	add_theme_constant_override("separation", 18); var e := VBoxContainer.new(); e.size_flags_horizontal = SIZE_EXPAND_FILL; add_child(e); var q := PanelContainer.new(); q.size_flags_vertical = SIZE_EXPAND_FILL; q.add_theme_stylebox_override("panel", Tema.caixa(Tema.CAMPO, 14, Tema.SUTIL, 4, 4)); e.add_child(q); prev.custom_minimum_size = Vector2(300, 280); q.add_child(prev)
	_vazio = ui.vazia("imagem", "Escolha uma imagem", "Pode arrastar o arquivo para cá ou colar com Ctrl+V."); _vazio.mouse_filter = MOUSE_FILTER_IGNORE; _vazio.alignment = BoxContainer.ALIGNMENT_CENTER; q.add_child(_vazio)
	var h := HBoxContainer.new(); e.add_child(h)
	for b in [Tema.botao("Escolher imagem", func(): _escolher(false), true, "", "imagem"), Tema.botao("Colar", func(): colar(), false, "Usa a imagem copiada", "colar")]: b.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(b)
	var v := VBoxContainer.new(); v.custom_minimum_size.x = 440; add_child(v); _rolo = ScrollContainer.new(); _rolo.custom_minimum_size.y = minf(486, ui.size.y - 220); _rolo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(_rolo); var m := MarginContainer.new(); m.size_flags_horizontal = SIZE_EXPAND_FILL; m.add_theme_constant_override("margin_right", 10); _rolo.add_child(m); m.add_child(_op); _op.add_theme_constant_override("separation", 11); v.add_child(_pe)
func comecar(item: Dictionary, arq: String, nome: String) -> void:
	if not item.is_empty():
		for k in d: if item.has(k): d[k] = int(item[k]) if k == "gira" else item[k]
		id = item.id; var pa := Dados.pasta_item(id); orig = Recorte.abrir(pa + "/original.webp"); verso = Recorte.abrir(pa + "/verso.webp", Recorte.lado_max()) if item.get("verso", false) else null
		if orig == null: orig = Recorte.abrir(pa + ("/imagem.png" if FileAccess.file_exists(pa + "/imagem.png") else "/imagem.webp")); d.tirar = false
	elif arq != "": usar(arq, nome)
	_montar(); _mudou(0.0)

func usar(arq: String, nome := "") -> bool:
	var i := Recorte.abrir(arq)
	if i == null: ui.aviso("Esta imagem não abriu.", true); return false
	_nova(i, nome if nome != "" else arq.get_file().get_basename().replace("_", " ").replace("-", " ").strip_edges().left(60)); return true
func _nova(i: Image, nome: String) -> void:
	orig = i; d.tirar = not Recorte.recortada(i)
	if d.nome == "": d.nome = nome.left(1).to_upper() + nome.substr(1)
	_montar(); _mudou(0.0)
func soltou(arqs: PackedStringArray) -> void:
	for a in arqs: if Importador.e_imagem(a): usar(a); return
	ui.aviso("Solte aqui uma imagem.")
func colar() -> void:
	if not DisplayServer.clipboard_has_image(): ui.aviso("Não há imagem copiada."); return
	var i := DisplayServer.clipboard_get_image()
	if i: _nova(Recorte._caber(i, Recorte.ORIGEM), "Token")
func _escolher(tras: bool) -> void:
	DisplayServer.file_dialog_show("Escolher imagem", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, PackedStringArray(["*." + ",*.".join(PackedStringArray(Importador.IMAGENS)) + ";Imagens"]), func(ok, arqs, _f):
		if not ok or arqs.is_empty() or not is_instance_valid(self): return
		if tras: verso = Recorte.abrir(arqs[0], Recorte.lado_max()); _montar(); _mudou(0.0)
		else: usar(arqs[0]))

# ---------------------------------------------------------------- Opções
func _secao(t: String) -> void: _op.add_child(Tema.rotulo(t, 16, Tema.OURO, "b"))
func _lado(r: String, c: Control) -> void: var h := HBoxContainer.new(); h.add_child(Tema.quebra(r, 15)); c.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(c); _op.add_child(h)
func _num(r: String, ch: String, mi: float, ma: float, ps: float, txt: Callable) -> void:
	var s := HSlider.new(); var h := HBoxContainer.new(); var n := Tema.rotulo(txt.call(d[ch]), 15, Tema.TINTA, "b"); n.custom_minimum_size.x = 44; n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; s.min_value = mi; s.max_value = ma; s.step = ps; s.value = d[ch]; s.focus_mode = FOCUS_NONE; s.scrollable = false; s.custom_minimum_size = Vector2(190, 24); h.add_child(s); h.add_child(n); s.value_changed.connect(func(x): d[ch] = x; n.text = txt.call(x); _mudou(0.12 if ch in ["tol", "zoom", "px", "py", "brilho"] else 0.0)); _lado(r, h)
func _cor(r: String, ch: String) -> void: var c := ColorPickerButton.new(); c.custom_minimum_size = Vector2(84, 32); c.edit_alpha = false; c.focus_mode = FOCUS_NONE; c.color = Color(d[ch]); c.color_changed.connect(func(x): d[ch] = x.to_html(false); _mudou(0.0)); _lado(r, c)
func _sim(r: String, ch: String) -> void: _lado(r, Tema.liga(d[ch], func(x): d[ch] = x; _montar(); _mudou(0.0)))
func _escolhe(ch: String, x) -> void: d[ch] = x; _montar(); _mudou(0.0)
func _montar() -> void:
	var r := _rolo.scroll_vertical; _nome = LineEdit.new()
	for x in _op.get_children(): _op.remove_child(x); x.queue_free()
	for x in _pe.get_children(): _pe.remove_child(x); x.queue_free()
	_nome.placeholder_text = "Nome do token"; _nome.max_length = 60; _nome.text = d.nome; _nome.text_changed.connect(func(t): d.nome = t); _op.add_child(_nome)
	_op.add_child(Tema.pilula(Recorte.FORMAS, d.formato, func(k): _escolhe("formato", k), 14, 8)); var rec: bool = d.formato in ["figura", "recorte"]; var pc := func(x): return "%d%%" % roundi(x * 100)
	_secao("Imagem"); var hi := HBoxContainer.new(); hi.add_theme_constant_override("separation", 6); hi.add_child(Tema.bt_icone("girar_esq", "Girar a imagem para a esquerda", func(): _escolhe("gira", posmod(int(d.gira) - 1, 4)))); hi.add_child(Tema.bt_icone("girar_dir", "Girar a imagem para a direita", func(): _escolhe("gira", posmod(int(d.gira) + 1, 4))))
	var be := Tema.chave("", func(): _escolhe("espelha", not d.espelha), "Espelhar: olha para o outro lado", "virar"); be.custom_minimum_size = Vector2(36, 36); be.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; be.set_pressed_no_signal(d.espelha); hi.add_child(be); _lado("Girar e espelhar", hi)
	_num("Brilho", "brilho", 0.5, 1.6, 0.05, pc); _num("Nitidez", "nitidez", 0.0, 1.0, 0.05, pc)
	if not rec:
		_num("Aproximar", "zoom", 1.0, 5.0, 0.05, pc); _num("Para os lados", "px", -1.0, 1.0, 0.02, pc); _num("Para cima e para baixo", "py", -1.0, 1.0, 0.02, pc)
		_secao("Anel"); _op.add_child(Tema.pilula(Recorte.ANEIS, d.anel, func(k): _escolhe("anel", k), 14, 9))
		if d.anel != "": _cor("Cor do anel", "anel_cor")
	if rec:
		_secao("Recorte"); _sim("Tirar o fundo da imagem", "tirar")
		if d.tirar: _num("Quanto tirar", "tol", 0.02, 0.8, 0.01, pc)
		_num("Contorno", "borda", 0.0, 0.08, 0.005, func(x): return "%d" % roundi(x * 200) if x > 0 else "Sem")
		if d.borda > 0: _cor("Cor do contorno", "contorno")
	if d.formato != "recorte":
		_secao("Base")
		if d.formato == "figura": _op.add_child(Tema.pilula([["redonda", "Redonda"], ["quadrada", "Quadrada"], ["sem", "Sem base"]], d.base_forma, func(k): _escolhe("base_forma", k), 14))
		if d.formato != "figura" or d.base_forma != "sem": _cor("Cor da base", "base")
	if d.formato == "figura":
		var h := HBoxContainer.new(); h.add_child(Tema.botao("Trocar" if verso else "Escolher", func(): _escolher(true), false, "", "imagem"))
		if verso: h.add_child(Tema.bt_icone("lixo", "Tirar a imagem de trás", func(): verso = null; _montar(); _mudou(0.0)))
		_lado("Imagem de trás", h)
	_secao("Na mesa"); var o := OptionButton.new(); o.focus_mode = FOCUS_NONE; o.add_theme_font_size_override("font_size", 15); o.custom_minimum_size.y = 34
	for x in Interface.TAMANHOS: o.add_item("%s: %s" % [x[1], Malha.texto(x[0])])
	o.selected = Interface.TAMANHOS.map(func(x): return x[0]).find(d.tamanho); o.item_selected.connect(func(i): d.tamanho = Interface.TAMANHOS[i][0]); _op.add_child(o)
	var v: Dictionary = d.vinculo
	if v.is_empty():
		if p.liga.on: _op.add_child(ui.cartao("link", "Ligar a uma ficha", "O token age com a ficha escolhida", _fichas))
		else: _op.add_child(Tema.quebra("Com o Guia aberto dá para ligar o token a uma ficha.", 15))
	else:
		var h := HBoxContainer.new(); var pj: Dictionary = p.combate.pj(v.id) if v.k == "pj" else {}; var c = ui.cartao("link", "Ligado a " + str(pj.get("n", v.id)), "Personagem" if v.k == "pj" else "Criatura", _fichas, Combate.foto_de(pj.get("ft", ""))); c.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(c); var b := Tema.bt_icone("fechar", "Desligar da ficha", func(): d.vinculo = {}; _montar()); b.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(b); _op.add_child(h)
	var g := Tema.botao("Só guardar", func(): guardar(false), false, "Guarda na biblioteca", "guardar"); var f := Tema.botao("Salvar" if id != "" else "Pôr na mesa", func(): guardar(id == ""), true, "", "certo")
	for b in ([f] if id != "" else [g, f]): b.size_flags_horizontal = SIZE_EXPAND_FILL; b.custom_minimum_size.y = 42; b.disabled = orig == null; _pe.add_child(b)
	_vazio.visible = orig == null; prev.visible = orig != null; _rolar.call_deferred(r)
func _rolar(r: int) -> void:
	await get_tree().process_frame
	if is_instance_valid(_rolo): _rolo.scroll_vertical = r
# A escolha da ficha abre no lugar desta janela e volta para ela com tudo o que já estava feito.
func _fichas() -> void: ui.jan.ficha_do_token([d, orig, verso, id])

# ---------------------------------------------------------------- Prévia: só trocar a imagem ou o quanto tirar faz conta, fora da tela. O resto muda na hora.
func _mudou(espera: float) -> void: _t = espera
var _ch := ""; var _ch_indo := ""; var _verso_ant: Image
func _chave() -> String:
	var rec: bool = d.formato in ["figura", "recorte"]; return str([orig.get_instance_id(), Recorte.lado_max(), d.gira, d.espelha, d.brilho, (d.tol if d.tirar else -1.0) if rec else [d.formato == "quadrada" and d.anel != "", d.zoom, d.px, d.py, d.anel, d.anel_cor if d.anel != "" else ""]])
func _process(dt: float) -> void:
	if _tarefa >= 0 and WorkerThreadPool.is_task_completed(_tarefa): WorkerThreadPool.wait_for_task_completion(_tarefa); _tarefa = -1; _pronta = _saiu; _ch = _ch_indo; Recorte.na_memoria("previa", _pronta, verso) if not _pronta.is_empty() else null; _verso_ant = verso; _mostrar(); calculou.emit()
	if _t < 0.0: return
	_t -= dt
	if _t > 0.0 or _tarefa >= 0 or orig == null: return
	_t = -1.0; var c := _chave()
	if c == _ch:
		if verso != _verso_ant: Recorte.na_memoria("previa", _pronta, verso); _verso_ant = verso
		_mostrar(); calculou.emit(); return
	_ch_indo = c; var e := d.duplicate(true); var o := orig; var aro: Image = Recorte.anel(d.anel, d.anel_cor, d.formato == "quadrada", clampi(Recorte.lado_max(), 1024, 2048)) if not d.formato in ["figura", "recorte"] else null
	_tarefa = WorkerThreadPool.add_task(func(): _saiu = _conta(o, e, aro), true)
var _saiu := {}
func _exit_tree() -> void: if _tarefa >= 0: WorkerThreadPool.wait_for_task_completion(_tarefa); _tarefa = -1
static func _conta(o: Image, e: Dictionary, aro: Image) -> Dictionary:
	o = Recorte.virada(o, e); var r := Recorte.preparar(o, e.tirar, e.tol, e.brilho) if e.formato in ["figura", "recorte"] else Recorte.enquadrar(o, e, aro)
	if not r.is_empty(): r.mip = Recorte.com_mip(r.imagem)
	return r
func ocupado() -> bool: return _tarefa >= 0 or _t >= 0.0
func _mostrar() -> void:
	for x in prev.palco.get_children(): prev.palco.remove_child(x); x.queue_free()
	if _pronta.is_empty(): ui.aviso("O recorte apagou a imagem inteira. Diminua \"Quanto tirar\"."); return
	var i := d.merged(Recorte.medidas(_pronta, verso), true); i.id = "previa"; var a := TokenMalha.montar(prev.palco, i, 1.0, 1.0, Color(d.base)); prev.medir(maxf(a[0], 0.9))
	if d.formato != "figura" and prev._incl > -30: prev._incl = -48; prev._por()
	elif d.formato == "figura" and prev._incl == -48.0: prev._incl = -14; prev._por()

func guardar(na_mesa: bool) -> void:
	if orig == null: return
	while ocupado(): await get_tree().process_frame
	if _pronta.is_empty(): return
	d.nome = d.nome.strip_edges() if d.nome.strip_edges() != "" else "Token"; var e := d.duplicate(true)
	if id != "": e.criado = PecaCena.info(id).get("criado", "")
	var it := Recorte.guardar(_pronta, orig, verso, e, id); ui.fechar(); p.cena.refazer(it.id); p.mini.pedir(it.id); ui.biblioteca()
	if na_mesa: p.por_token(it, p.cam.alvo)
	else: ui.aviso("Token guardado na biblioteca.")
