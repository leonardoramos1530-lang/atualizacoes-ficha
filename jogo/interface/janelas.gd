class_name Janelas
extends Node
# As janelas do tabuleiro: mesas e versões, mesa nova, configurações, atalhos, escolha de ficha, criador de tokens e ajuste de modelo.

var ui: Interface; var p
var ativo = null                 # o criador ou o ajustador aberto
var _cat := "visual"; var _ordem := "data"; var _proc := ""

func _rol(v: Node, alto: float) -> VBoxContainer:
	var r := ScrollContainer.new(); r.custom_minimum_size.y = alto; r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; r.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_child(r); var m := MarginContainer.new(); m.size_flags_horizontal = Control.SIZE_EXPAND_FILL; m.add_theme_constant_override("margin_right", 8); r.add_child(m); var l := VBoxContainer.new(); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; m.add_child(l); return l
func criador(item := {}, arq := "", nome := "") -> void:
	var v = ui.abrir_janela("Editar o token" if not item.is_empty() else "Criar token", 1000); var c := Criador.new(); c.p = p; c.ui = ui; v.add_child(c); ativo = c; c.comecar(item, arq, nome)
func ajustar(i: Dictionary) -> void:
	var v = ui.abrir_janela("Ajustar \"%s\"" % i.nome, 940, Callable(), "Vale para todas as peças com este modelo."); var c := Ajustador.new(); c.p = p; c.ui = ui; c.item = i; v.add_child(c); ativo = c

# ---------------------------------------------------------------- Mesas
func mesas() -> void:
	var ms := Dados.mesas(); var v = ui.abrir_janela("Minhas mesas", 1060, Callable(), "%d mesa%s salva%s" % [ms.size(), "" if ms.size() == 1 else "s", "" if ms.size() == 1 else "s"])
	var h := HBoxContainer.new(); v.add_child(h); var b := LineEdit.new(); b.placeholder_text = "Procurar"; b.text = _proc; b.clear_button_enabled = true; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b)
	var g := GridContainer.new(); var larg := minf(1060, ui.size.x - 24) - 44 - 8; g.columns = maxi(2, int((larg + 10) / 250)); g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10); var lc := (larg - 10 * (g.columns - 1)) / g.columns
	var enche := func(): _mesas(g, ms, lc)
	h.add_child(Tema.pilula([["data", "Mais novas"], ["nome", "Por nome"]], _ordem, func(k): _ordem = k; enche.call(), 14)); h.add_child(Tema.botao("Salvar como", func(): ui.janela_salvar_como(), false, "Guarda a mesa aberta com outro nome", "copiar")); h.add_child(Tema.botao("Nova mesa", func(): ui.fechar(); p.fazer("nova"), true, "", "mais"))
	b.text_changed.connect(func(t): _proc = t; enche.call()); _rol(v, minf(500, ui.size.y - 240)).add_child(g); enche.call()
func _mesas(g: GridContainer, ms: Array, lc: float) -> void:
	for x in g.get_children(): g.remove_child(x); x.queue_free()
	var l := ms.filter(func(m): return _proc == "" or UICombate.normal(_proc) in UICombate.normal(m.nome))
	if _ordem == "nome": l.sort_custom(func(a, b): return a.nome.naturalnocasecmp_to(b.nome) < 0)
	g.get_parent().get_children().filter(func(x): return x != g).map(func(x): x.queue_free())
	if l.is_empty(): g.get_parent().add_child(ui.vazia("mesas", "Nenhuma mesa salva ainda" if ms.is_empty() else "Nada encontrado", "Monte a mesa e clique em Salvar." if ms.is_empty() else ""))
	for m in l:
		var aberta: bool = m.id == p.doc.id; var c := Button.new(); c.focus_mode = Control.FOCUS_NONE; var ih := lc * 9 / 16; c.custom_minimum_size = Vector2(lc, ih + 58); c.tooltip_text = m.nome; g.add_child(c); c.disabled = m.has("defeito")
		for e in ["normal", "hover", "pressed", "disabled"]: c.add_theme_stylebox_override(e, Tema.caixa(Tema.SOBRE if e == "hover" else Tema.CARTAO, 12, Tema.OURO if aberta else (Tema.DESTAQUE2 if e == "hover" else Tema.LINHA), 0, 0))
		c.pressed.connect(func(): ui.fechar(); p.antes_de_sair(func(): p.abrir(m.id)))
		var v := VBoxContainer.new(); v.set_anchors_preset(Control.PRESET_FULL_RECT); v.offset_left = 5; v.offset_right = -5; v.offset_top = 5; v.offset_bottom = -5; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(v)
		var cp := Dados.pasta_mesa(m.id) + "/capa.jpg"; var tx: Texture2D = ImageTexture.create_from_image(Image.load_from_file(cp)) if FileAccess.file_exists(cp) else null
		if tx: var im := TextureRect.new(); im.custom_minimum_size.y = ih - 6; im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; im.clip_contents = true; im.texture = tx; im.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(im)
		else: var q := Tema.quadro("mesa", 60); q.custom_minimum_size.y = ih - 6; q.size_flags_vertical = Control.SIZE_FILL; v.add_child(q)
		var h := HBoxContainer.new(); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.offset_left = 4; v.add_child(h); var t := VBoxContainer.new(); t.mouse_filter = Control.MOUSE_FILTER_IGNORE; t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; t.add_theme_constant_override("separation", -1); h.add_child(t)
		for x in [Tema.rotulo(m.nome, 16, Tema.TINTA, "b"), Tema.rotulo("Aberta agora" if aberta else _quando(m.quando), 13, Tema.OURO if aberta else Tema.SUAVE)]: x.clip_text = true; x.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; x.tooltip_text = m.nome; x.mouse_filter = Control.MOUSE_FILTER_IGNORE; t.add_child(x)
		var op := Tema.bt_icone("opcoes", "Mais opções", func(): _menu_mesa(m), 32); op.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(op)
func _menu_mesa(m: Dictionary) -> void:
	ui._abrir_menu([["Trazer as peças para esta mesa", func(): ui.fechar(); p.trazer_pecas(m.id), "colar"], ["Versões anteriores", func(): versoes(m), "relogio"], [], ["Renomear", func(): ui.pedir_texto("Renomear a mesa", m.nome, func(t): _renomear(m.id, t); mesas()), "desenhar"], ["Duplicar", func(): Dados.duplicar_mesa(m.id); mesas(), "duplicar"], ["Abrir a pasta", func(): OS.shell_open(Dados.pasta_mesa(m.id)), "pasta"], [], ["Excluir", func(): _excluir_mesa(m), "lixo"]], ui.get_global_mouse_position())
func _excluir_mesa(m: Dictionary) -> void:
	if m.id == p.doc.id: ui.aviso("Esta mesa está aberta. Abra outra antes de excluir."); return
	ui.perguntar("Excluir a mesa?", "\"%s\" vai para a lixeira do tabuleiro." % m.nome, [["Excluir", func(): Dados.excluir_mesa(m.id); mesas()], ["Cancelar", func(): mesas()]])
# ---------------------------------------------------------------- Voltar ao padrão: o Mestre marca o que volta; o resto fica. Tudo se desfaz com Ctrl+Z.
const VOLTA := [["mesa", "A mesa", "Tampo, borda, pés, tamanho e foto", "mesa"], ["cena", "Cenário", "Volta para a taverna e sai do mundo", "imagem"], ["luz", "Luz e efeitos", "A luz e o clima do cenário", "sol"], ["terreno", "Terreno do mundo", "Montes, buracos, salas e o que foi tirado do chão", "pincel"], ["portas", "Portas da cidade", "Todas do jeito que nasceram", "trancar"], ["malha", "Malha", "Quadrados de 1,5 m", "malha"], ["lugares", "Lugares e área do Mestre", "Os jogadores continuam", "grupo"], ["nevoa", "Névoa", "Desligada e sem pintura", "nevoa"], ["riscos", "Desenhos", "Apaga os riscos da mesa", "desenhar"], ["liquido", "Líquidos pintados", "Lava, água, gelo e outros", "liquido"], ["pecas", "Todas as peças", "Deixa a mesa vazia", "lixo"]]
var _vol := {}
func voltar_mesa() -> void:
	_vol = {}; var v = ui.abrir_janela("Voltar ao padrão", 640, Callable(), "Marque o que volta a ser como numa mesa nova. Dá para desfazer."); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); v.add_child(g); var vai: Button = Tema.botao("Voltar o que marquei", func(): ui.fechar(); voltar(_vol.keys()), true, "", "desfazer"); vai.disabled = true
	for x in VOLTA: var b: Button = Tema.botao(x[1], func(): pass, false, x[2], x[3]); b.toggle_mode = true; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.add_theme_stylebox_override("pressed", Tema.caixa(Tema.SOBRE, 9, Tema.OURO, 10, 7)); b.toggled.connect(_marca_volta.bind(x[0], vai)); g.add_child(b)
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_END; v.add_child(h)
	if DirAccess.dir_exists_absolute(Dados.pasta_mesa(p.doc.id)) and Dados.abrir_mesa(p.doc.id) != null: h.add_child(Tema.botao("Como estava quando salvei", func(): ui.fechar(); Dados.descartar_recuperacao(p.doc.id); p.abrir(p.doc.id), false, "Abre de novo a mesa salva e larga o que mudou depois", "relogio"))
	h.add_child(vai)
func _marca_volta(on: bool, k: String, vai: Button) -> void:
	if on: _vol[k] = true
	else: _vol.erase(k)
	vai.disabled = _vol.is_empty()
func voltar(l: Array) -> void:
	if l.is_empty(): return
	var m: Dictionary = p.doc.mesa; var n: Dictionary = Documento.MESA.duplicate(true); var saiu: bool = "cena" in l and p.cena.mundo.ligado
	p.editar("Voltar ao padrão", func():
		for k in l: _volta_uma(k, m, n))
	if "pecas" in l: p.escolher([])
	if "nevoa" in l: p.cena.nevoa.aplicar(m.nevoa, Rect2(0, 0, 1, 1), false); p.cena.atualizar()
	if saiu: p.ver_tudo(); p.cam.pular()
	ui.remontar(); ui.aviso("Pronto, voltou ao padrão. Ctrl+Z desfaz.")
func _volta_uma(k: String, m: Dictionary, n: Dictionary) -> void:
	match k:
		"mesa": for c in ["modelo", "cor1", "cor2", "imagem", "borda", "borda_cor", "largura", "comprimento", "forma", "borda_tema", "borda_larg", "metal_cor", "brilho_cor", "pes", "imagem_modo", "imagem_zoom", "imagem_x", "imagem_y", "imagem_gira"]: m[c] = n[c]
		"cena": for c in ["ambiente", "mundo", "cena_giro"]: m[c] = n[c]
		"luz": for c in ["luz", "luzes", "efeitos", "particulas"]: m[c] = n[c]
		"malha": m.malha = Malha.PADRAO.duplicate(true)
		"lugares": m.lugares = n.lugares.merged({"lista": m.lugares.lista}, true)
		"nevoa": m.nevoa = n.nevoa
		"riscos": m.tracos = []
		"terreno", "portas":
			var w: Dictionary = m.mundo.duplicate(true); for c in (["tirados", "barro", "cavas", "lotes"] if k == "terreno" else ["portas"]): w.erase(c)
			m.mundo = w
		"liquido": for id in p.doc.pecas.keys(): if not p.doc.pecas[id].mancha.is_empty(): p.doc.pecas.erase(id)
		"pecas": p.doc.pecas.clear()
func _renomear(id: String, t: String) -> void:
	if id == p.doc.id: p.editar("Renomear a mesa", func(): p.doc.mesa.nome = t); p.salvar(); return
	var d = Dados.abrir_mesa(id)
	if d != null: d.mesa.nome = t; Dados.salvar_mesa(id, d)
func versoes(m: Dictionary) -> void:
	var vs := Dados.versoes(m.id); var v = ui.abrir_janela("Versões de \"%s\"" % m.nome, 560, mesas, "Cada vez que você salva, a anterior fica guardada aqui."); var l := _rol(v, minf(360, ui.size.y - 260))
	if vs.is_empty(): l.add_child(ui.vazia("relogio", "Ainda não há versões anteriores", ""))
	for x in vs: var n: String = x; l.add_child(ui.cartao("relogio", "%s/%s/%s às %s:%s:%s" % [n.substr(6, 2), n.substr(4, 2), n.substr(0, 4), n.substr(9, 2), n.substr(11, 2), n.substr(13, 2)], "Clique para abrir", func(): ui.fechar(); p.antes_de_sair(func(): p.abrir(m.id, "versoes/" + n))))
	v.add_child(Tema.botao("Voltar", func(): mesas(), false, "", "voltar"))
static func _quando(t: int) -> String: var d := Time.get_datetime_dict_from_unix_time(t + int(Time.get_time_zone_from_system().bias) * 60); return "%02d/%02d/%d às %02d:%02d" % [d.day, d.month, d.year, d.hour, d.minute]

func nova() -> void:
	var v = ui.abrir_janela("Nova mesa", 860); var e := LineEdit.new(); e.placeholder_text = "Nome da mesa"; e.max_length = 60; v.add_child(e); var est := {"m": 0, "t": Vector2i(24, 16)}; var bs := {}
	v.add_child(Tema.rotulo("Mesa", 16, Tema.OURO, "b")); var g := GridContainer.new(); g.columns = 5; g.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); _rol(v, minf(330, ui.size.y - 360)).add_child(g); var l := []
	for i in MesaFeita.CONJUNTOS.size(): l.append([i, MesaFeita.CONJUNTOS[i][0], Paineis.foto("mesas/conj_%d.jpg" % i)])
	for k in Mundo.TIPOS: l.append([k, Mundo.TIPOS[k].nome, Paineis.foto("mundos/%s.jpg" % k)])
	for x in l:
		if x[0] is String and not bs.has("sep"): bs.sep = null; while g.get_child_count() % 5 != 0: g.add_child(Control.new())
		var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.custom_minimum_size = Vector2(0, 104); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.clip_contents = true; b.tooltip_text = x[1]; g.add_child(b); bs[x[0]] = b; ui.pn._borda(b, x[0] is int and x[0] == 0); var q := VBoxContainer.new(); q.set_anchors_preset(Control.PRESET_FULL_RECT); q.offset_left = 5; q.offset_right = -5; q.offset_top = 5; q.offset_bottom = -4; q.mouse_filter = Control.MOUSE_FILTER_IGNORE; q.add_theme_constant_override("separation", 1); b.add_child(q)
		var im := TextureRect.new(); im.texture = x[2]; im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; im.size_flags_vertical = Control.SIZE_EXPAND_FILL; im.mouse_filter = Control.MOUSE_FILTER_IGNORE; im.clip_contents = true; q.add_child(im); var t := Tema.rotulo(x[1], 14, Tema.TINTA, "b"); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; t.add_theme_constant_override("line_spacing", -3); q.add_child(t)
		b.pressed.connect(func(): est.m = x[0]; for z in bs: if bs[z] != null: ui.pn._borda(bs[z], typeof(z) == typeof(x[0]) and z == x[0]))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); v.add_child(h); var r := Tema.rotulo("Tamanho em quadrados", 16, Tema.OURO, "b"); r.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(r); var sp := []
	for k in 2:
		var s := SpinBox.new(); s.min_value = 1; s.max_value = 500; s.value = est.t[k]; s.custom_minimum_size.x = 96; s.value_changed.connect(func(z): est.t[k] = int(z)); sp.append(s)
	h.add_child(Tema.pilula([[Vector2i(16, 10), "Pequena"], [Vector2i(24, 16), "Média"], [Vector2i(40, 26), "Grande"], [Vector2i(100, 70), "Gigante"]], est.t, func(k): est.t = k; sp[0].set_value_no_signal(k.x); sp[1].set_value_no_signal(k.y); sp[0].get_line_edit().text = str(k.x); sp[1].get_line_edit().text = str(k.y), 14)); h.add_child(sp[0]); h.add_child(Tema.rotulo("por", 16, Tema.SUAVE)); h.add_child(sp[1])
	v.add_child(Tema.botao("Criar mesa", func(): var n := e.text.strip_edges(); ui.fechar(); p.nova(n if n != "" else "Mesa nova", est.m, est.t.x, est.t.y), true)); e.edit()

# ---------------------------------------------------------------- Escolher ficha
func fichas(titulo: String, f: Callable, volta := Callable()) -> void:
	var v = ui.abrir_janela(titulo, 720, volta); var b := LineEdit.new(); b.placeholder_text = "Nome do personagem ou da criatura"; b.clear_button_enabled = true; v.add_child(b); var l := _rol(v, minf(440, ui.size.y - 260))
	var pega := func(vi, n, t, ft): ui.fechar(); f.call(vi, n, t, ft)
	var enche := func():
		for x in l.get_children(): l.remove_child(x); x.queue_free()
		var t = UICombate.normal(b.text.strip_edges()); var camp: Dictionary = p.liga.parte("camp"); var pjs: Array = camp.get("pj", []).filter(func(x): return t == "" or t in UICombate.normal(x.n)); var g := GridContainer.new(); g.columns = 2
		if not pjs.is_empty(): l.add_child(Tema.rotulo("Personagens", 16, Tema.OURO, "b")); l.add_child(g)
		for x in pjs: var c = ui.cartao("grupo", x.n, str(x.r), func(): pega.call({"k": "pj", "id": x.a}, x.n, 1.0, x.ft), Combate.foto_de(x.ft)); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.add_child(c)
		l.add_child(Tema.rotulo("Criaturas", 16, Tema.OURO, "b")); var g2 := GridContainer.new(); g2.columns = 2; var n := 0
		if t.length() < 2: l.add_child(Tema.quebra("Escreva o nome para procurar.")); return
		l.add_child(g2)
		for passo in 2:
			for x in camp.get("best", []):
				var i = UICombate.normal(x[0]).find(t)
				if i < 0 or (i == 0) != (passo == 0) or n >= 40: continue
				n += 1; var c = ui.cartao("espada", x[0], "%s, ND %s" % [x[3], x[2]], func(): pega.call({"k": "mon", "id": x[0], "u": ""}, x[0], float(x[1]), "")); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g2.add_child(c)
		if n == 0: l.add_child(Tema.quebra("Nenhuma criatura com esse nome."))
		elif n >= 40: l.add_child(Tema.quebra("Escreva mais letras para ver as outras."))
	b.text_changed.connect(func(_t): enche.call()); enche.call(); b.edit()
	if volta.is_valid(): v.add_child(Tema.botao("Voltar", func(): ui.fechar(); volta.call(), false, "", "voltar"))

# A escolha da ficha abre no lugar do criador e volta para ele com tudo o que já estava feito.
func ficha_do_token(est: Array) -> void:
	var volta := func():
		criador(); var n: Criador = ativo; n.d = est[0]; n.orig = est[1]; n.verso = est[2]; n.id = est[3]; n._montar(); n._mudou(0.0)
	var escolheu := func(v, n, t, ft):
		var d: Dictionary = est[0]; d.vinculo = v; d.nome = n; d.tamanho = t
		if est[1] == null and ft != "" and FileAccess.file_exists(ft): est[1] = Recorte.abrir(ft); d.tirar = est[1] != null and not Recorte.recortada(est[1])
		volta.call()
	fichas("Ficha do token", escolheu, volta)

# ---------------------------------------------------------------- Atalhos
func atalhos() -> void:
	var v = ui.abrir_janela("Atalhos", 900, Callable(), "Clique num deles e aperte a tecla nova."); var l := _rol(v, minf(500, ui.size.y - 240)); var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 12); g.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.add_child(g)
	for a in Atalhos.PADRAO:
		var r := Tema.rotulo(Atalhos.PADRAO[a][0], 16); r.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.add_child(r); var b := Tema.botao(Atalhos.texto(Atalhos.tecla(a)), func(): pass); b.custom_minimum_size = Vector2(136, 32); b.add_theme_font_size_override("font_size", 15); g.add_child(b); b.pressed.connect(func(): b.text = "Aperte a tecla"; ui.captar = a)
	l.add_child(HSeparator.new()); l.add_child(Tema.rotulo("Com o mouse", 16, Tema.OURO, "b"))
	for x in ["Arrastar uma peça: pega e solta. Alt solta da malha. A roda do mouse gira a peça na mão.", "Arrastar no vazio: escolhe várias peças. Shift soma.", "Botão direito arrastando: gira a câmera. Um clique: menu.", "Botão do meio, ou Shift com o direito: arrasta a mesa. Roda: aproxima de onde está o mouse.", "W, A, S e D andam. Q e E giram a peça escolhida ou, sem nenhuma, a câmera. Espaço mostra a mesa inteira. Dois cliques numa peça chegam perto dela.", "Ctrl + Shift + número guarda a câmera da mesa. Shift + número volta para ela."]: l.add_child(Tema.quebra(x, 15))
	v.add_child(Tema.botao("Voltar ao padrão", func(): Dados.cfg.atalhos = {}; Dados.salvar_cfg(); atalhos(), false, "", "desfazer"))

# ---------------------------------------------------------------- Janelas soltas
var flut := {}
func flutua(id: String, titulo: String, tam: Vector2, minimo: Vector2) -> Flutuante:
	if flut.has(id) and is_instance_valid(flut[id]):
		var f: Flutuante = flut[id]; for x in f.corpo.get_children(): f.corpo.remove_child(x); x.queue_free()
		return f
	flut[id] = Flutuante.new().montar(ui, id, titulo, tam, minimo); return flut[id]
func fecha_solta() -> bool:      # a da frente
	var l := flut.values().filter(func(x): return is_instance_valid(x)); if l.is_empty(): return false
	l.sort_custom(func(a, b): return a.get_index() > b.get_index()); l[0].fechar(); return true
func reabrir(ids: Array) -> void:
	for i in ids:
		if i == "mapa": mapa()
		elif i == "opcoes": config()
func mapa() -> void:
	var nova: bool = not flut.has("mapa"); if not nova: flut.mapa.fechar(); return
	var f = flutua("mapa", "Mapa", Vector2(1040, 700), Vector2(760, 440)); Mapa.new().montar(p, ui, f.corpo)

# ---------------------------------------------------------------- Opções
const CATS := [["visual", "Visual", "cor"], ["graficos", "Gráficos", "monitor"], ["mundo", "Mundo", "pinheiro"], ["luz", "Luz e cor", "sol"], ["mao", "Mão", "mao"], ["interface", "Tela", "partes"], ["controles", "Câmera", "camera"], ["sons", "Sons", "som"], ["salvar", "Salvamento", "salvar"]]
# O que cada categoria guarda. "Voltar ao padrão" mexe só nisto. O que é do nível de gráficos volta ao nível, não a um valor fixo.
const CHAVES := {"visual": ["visual", "cores_minhas", "vidro_forca", "vidro"], "graficos": ["fps", "manter", "mostra_fps", "vsync", "tela_cheia", "token_nitidez", "token_lado"], "mundo": ["pedacos", "visao", "densidade", "mato", "arvores_longe", "particulas", "lampadas", "luzes", "vento", "pisa_mato", "longe_leve"],
	"luz": ["sombras", "oclusao", "hdri", "volume", "gi", "reflexo", "ssr", "brilho", "brilho_forca", "borrao", "filme", "satura", "contraste", "claro"], "mao": ["mao", "mao_estilo", "mao_cor", "mao_punho", "mao_tam", "ergue", "ergue_alt", "leva_junto", "apoia", "passo", "gruda", "continua", "pega_presas", "rede_mao"], "controles": ["olhar", "andar", "zoom", "campo", "cam_suave", "inverter", "cam_solta"],
	"interface": ["letra", "parado", "vida", "marcas_tela", "travar", "painel_peca", "hud", "min", "janelas", "mapa_forma", "mapa_tam", "mapa_gira", "mapa_zoom", "mapa_camadas"], "sons": ["som", "som_clima"], "salvar": ["salvar_cada", "versoes"]}
func padrao(cat: String) -> void:
	var ni: Dictionary = Dados.QUALIDADES.get(Dados.sugerida_aqui() if cat == "graficos" else Dados.cfg.qualidade, {})
	for k in CHAVES[cat]: Dados.cfg[k] = ni[k] if ni.has(k) and cat != "graficos" else Dados.de_fabrica(k)
	match cat:
		"visual": Dados.salvar_cfg(); p.cores_novas.call_deferred()
		"graficos": p.qualidade(Dados.sugerida_aqui()); _muda("token_nitidez", 1.0)
		"mundo", "luz": p.cfg_mudou("qualidade")
		"mao": p.cfg_mudou("mao")
		"controles": p.cfg_mudou("cam_solta")
		"interface": p.cfg_mudou("parado"); ui._arrumar(); ui.comb.mudou("tudo")
		"sons": p.cfg_mudou("som")
		_: p.cfg_mudou(CHAVES[cat][0])
	if cat != "visual": config()
	ui.aviso("%s: voltou ao padrão." % CATS.filter(func(x): return x[0] == cat)[0][1])
var _lc: VBoxContainer; var _rola: ScrollContainer; var _cat_v := ""
func config(cat := "") -> void:
	if cat != "": _cat = cat
	var fica := _rola.scroll_vertical if _cat_v == _cat and is_instance_valid(_rola) else 0; _cat_v = _cat
	var f = flutua("opcoes", "Opções", Vector2(900, 620), Vector2(640, 400)); var h := HBoxContainer.new(); h.size_flags_vertical = Control.SIZE_EXPAND_FILL; h.add_theme_constant_override("separation", 14); f.corpo.add_child(h)
	var r0 := ScrollContainer.new(); r0.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; r0.custom_minimum_size.x = 172; h.add_child(r0); var cs := VBoxContainer.new(); cs.size_flags_horizontal = Control.SIZE_EXPAND_FILL; cs.add_theme_constant_override("separation", 5); r0.add_child(cs)
	for c in CATS: var b := Tema.chave(c[1], func(): config(c[0]), "", c[2]); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size.y = 38; b.set_pressed_no_signal(_cat == c[0]); cs.add_child(b)
	cs.add_child(HSeparator.new()); cs.add_child(Tema.botao("Atalhos", func(): ui.janela_atalhos(), false, "", "teclas")); cs.add_child(Tema.botao("Tudo ao padrão", func(): ui.perguntar("Voltar tudo ao padrão?", "Todas as opções voltam a ser como no primeiro dia. As mesas, os objetos e os atalhos ficam.", [["Voltar tudo", func(): p.cfg_padrao(); config()], ["Cancelar", func(): pass]]), false, "", "desfazer"))
	h.add_child(VSeparator.new()); _lc = _rol(h, 0); _lc.add_theme_constant_override("separation", 12); _rola = _lc.get_parent().get_parent(); _rola.size_flags_vertical = Control.SIZE_EXPAND_FILL; var pc := func(x): return "%d%%" % roundi(x * 100)
	var hc := HBoxContainer.new(); _lc.add_child(hc); var tc := Tema.rotulo(CATS.filter(func(x): return x[0] == _cat)[0][1], 20, Tema.TINTA, "b"); tc.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hc.add_child(tc); hc.add_child(Tema.botao("Voltar ao padrão", func(): padrao(_cat), false, "Só o que está nesta página" if _cat != "graficos" else "Volta ao nível que este PC aguenta", "desfazer"))
	match _cat:
		"visual":
			var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); _lc.add_child(g)
			for k in Tema.VISUAIS: g.add_child(_amostra(k))
			_lc.add_child(HSeparator.new()); _base("Cores", "").add_child(_meio_v(Tema.pilula([["guia", "Iguais ao Guia" if not Tema.visual().has("d") else "As deste visual"], ["minhas", "As minhas"]], "guia" if Dados.cfg.cores_minhas.is_empty() else "minhas", func(k): Dados.cfg.cores_minhas = {} if k == "guia" else {"d": Tema.DESTAQUE.to_html(false), "p": Tema.PAINEL.to_html(false)}; p.cores_novas.call_deferred(), 14, 12)))
			_paleta("Cor principal", ["a3271e", "c2571a", "b8860b", "2f7d4f", "1f6f8b", "2d5bb5", "6b3fa0", "b03a7a"], Tema.DESTAQUE.to_html(false), func(x): _minha("d", x))
			_paleta("Cor dos painéis", ["18181b", "262629", "141c2b", "12231d", "2a1518", "221933", "2b2119", "ece6d8"], Tema.PAINEL.to_html(false), func(x): _minha("p", x))
			_num("Painéis mais cheios", "vidro_forca", 0.55, 1.0, 0.05, pc, "Quanto menos, mais a mesa aparece atrás"); _sim("Desfocar a mesa atrás dos painéis", "vidro", "Desligado: painéis lisos, mais leves")
		"mao":
			var pv := PanelContainer.new(); pv.add_theme_stylebox_override("panel", Tema.caixa(Tema.CAMPO, 12, Tema.LINHA, 12, 12)); _lc.add_child(pv); var ph := HBoxContainer.new(); ph.alignment = BoxContainer.ALIGNMENT_CENTER; ph.add_theme_constant_override("separation", 40); pv.add_child(ph)
			for n in Mao.POSES: var im := TextureRect.new(); im.texture = Mao.textura(n, Mao.cor(), Mao.estilo() if Mao.estilo() != "seta" else "ponteiro", float(Dados.cfg.mao_tam) / 21.0); im.custom_minimum_size = Vector2(150, 126); im.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED; im.modulate.a = 1.0 if Mao.estilo() != "seta" else 0.25; ph.add_child(im)
			var fl := HFlowContainer.new(); _lc.add_child(fl); fl.add_child(Tema.pilula(Mao.ESTILOS, Mao.estilo(), func(k): Dados.cfg.mao = k != "seta"; Dados.cfg.mao_cor = ""; _muda("mao_estilo", k if k != "seta" else Dados.cfg.mao_estilo); config(), 14, 11))
			_paleta("Cor", ["e0ab4a", "b0bacc", "966038", "f0c8a4", "8a5a3c", "3a3a42", "c0392f", "3a78c2", "4f9d4a"], Mao.cor().to_html(false), func(x): _muda("mao_cor", x); config()); _paleta("Pedra e punho", ["a3271e", "e0862a", "e8c440", "2f7d4f", "2d5bb5", "6b3fa0", "f4f4f6", "1c1c20"], Mao.punho().to_html(false), func(x): _muda("mao_punho", x); config())
			_op("Tamanho", "mao_tam", [[32, "Pequena"], [44, "Média"], [58, "Grande"], [74, "Enorme"]], "", func(_k): pass); _sim("Peça sobe quando você pega", "ergue"); _op("Quanto ela sobe", "ergue_alt", [[0.35, "Pouco"], [0.9, "Normal"], [1.8, "Alto"], [3.5, "Bem alto"]], "", func(_k): pass); _sim("Tabuleiro leva o que está em cima", "leva_junto"); _sim("Peças pousam em cima dos mapas e pisos", "apoia", "Desligado: a altura não muda ao arrastar"); _sim("Peças de construir grudam nas vizinhas", "gruda", "Parede no piso, telhado na parede, andar sobre andar. Alt solta"); _sim("Continuar com a peça na mão depois de soltar", "continua", "Para pôr várias. O botão direito larga"); _sim("Escolher também as peças bloqueadas", "pega_presas", "Elas aparecem na seleção, mas não saem do lugar"); _sim("Mostrar a minha mão aos jogadores", "rede_mao", "Na mesa online"); _op("Passo do giro", "passo", [[15, "15°"], [30, "30°"], [45, "45°"], [90, "90°"]], "Quanto a peça gira a cada toque")
		"graficos":
			_so_aqui(); var hq := HBoxContainer.new(); _lc.add_child(hq); var tq := Tema.rotulo("Qualidade", 17, Tema.TINTA, "b"); tq.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hq.add_child(tq)
			hq.add_child(Tema.botao("Mais leve", func(): p.graficos(-1), false, "Um passo para baixo (%s)" % Atalhos.texto(Atalhos.tecla("grafico_menos")), "menos")); hq.add_child(Tema.botao("Mais bonito", func(): p.graficos(1), false, "Um passo para cima (%s)" % Atalhos.texto(Atalhos.tecla("grafico_mais")), "mais"))
			var fq := HFlowContainer.new(); _lc.add_child(fq); fq.add_child(Tema.pilula(Dados.NIVEIS.map(func(k): return [k, Dados.NOME_NIVEL[k]]), Dados.cfg.qualidade if not _mexida() else "", func(k): p.qualidade(k), 14, 9))
			_lc.add_child(Tema.quebra("Uma escolha muda todo o resto. Depois dá para acertar item por item." if not _mexida() else "Você ajustou itens à mão. Clique numa qualidade para voltar a ela.", 14)); _lc.add_child(Tema.botao("Descobrir a melhor para este PC", func(): ui.jan.flut.opcoes.fechar(); p.medir_pc(), false, "Testa cada qualidade por um instante e fica com a maior que roda lisa", "relogio"))
			_titulo("Velocidade"); _op("Máximo de quadros por segundo", "fps", [[30, "30"], [60, "60"], [90, "90"], [120, "120"], [144, "144"], [0, "Sem limite"]]); _sim("Segurar os quadros", "manter", "Baixa a nitidez sozinho quando a cena pesa"); _sim("Mostrar os quadros na tela", "mostra_fps"); _sim("Sincronizar com o monitor", "vsync", "Evita a imagem rasgada"); _sim("Modo econômico", "economico", "Para PC fraco. O tabuleiro abre de novo")
			_titulo("Imagem"); _num("Nitidez", "render", 0.4, 2.0, 0.05, pc, "Abaixo de 100% fica mais leve"); _op("Suavizar bordas", "msaa", [[0, "Não"], [2, "2x"], [4, "4x"], [8, "8x"]], "Tira o serrilhado dos modelos e dos tokens"); _op("Imagens das peças", "textura", [[256, "Pequenas"], [512, "Médias"], [1024, "Grandes"], [2048, "Muito grandes"], [0, "Inteiras"]], "Menores gastam menos memória"); _num("Nitidez das imagens dos tokens", "token_nitidez", 0.0, 1.0, 0.05, pc, "Realça os detalhes, de perto e de longe"); _op("Tamanho dos tokens novos", "token_lado", [[1024, "1024"], [2048, "2048"], [4096, "4096"]], "Pontos de lado da imagem guardada ao criar um token"); _op("Detalhe dos modelos", "detalhe", [[8.0, "Mínimo"], [4.0, "Baixo"], [2.0, "Médio"], [1.0, "Alto"], [0.3, "Máximo"]]); _sim("Tela cheia", "tela_cheia")
			_titulo("Materiais"); _op("Riqueza dos materiais", "nivel", [[0, "Simples"], [1, "Normal"], [2, "Rica"], [3, "Ultra"]]); _sim("Manchas naturais", "ruido", "Variações que quebram a repetição"); _sim("Relevo fino", "normal", "Pedra, madeira e tecido ganham detalhe"); _sim("Aspereza", "aspereza", "O molhado brilha, a pedra não")
		"mundo":
			_so_aqui(); _num("Distância do chão detalhado", "pedacos", 1, 10, 1, func(x): return "%d m" % (x * Mundo.LADO)); _num("Distância de visão", "visao", 120, 9000, 20, func(x): return "%d m" % x if x < 1000 else ("%.1f km" % (x / 1000.0)).replace(".", ",")); _num("Árvores e pedras", "densidade", 0.1, 1.0, 0.05, pc, "Quantas das que existem no mundo aparecem aqui"); _num("Capim e flores", "mato", 0.0, 3.0, 0.1, pc); _num("Árvores ao longe", "arvores_longe", 0, 6, 1, func(x): return ["Nenhuma", "Poucas", "Normal", "Muitas", "Mais", "Bem mais", "Todas"][int(x)])
			_num("Partículas", "particulas", 0.0, 2.0, 0.05, pc, "Chuva, neve, fogo, folhas e poeira"); _num("Luzes das janelas e postes", "lampadas", 0, 32, 1, func(x): return str(int(x))); _num("Luzes das peças", "luzes", 0, 64, 1, func(x): return str(int(x)), "As mais perto de você ficam acesas"); _sim("Vento nas folhas", "vento"); _sim("Capim amassa embaixo das peças", "pisa_mato", "E levanta devagar quando elas saem")
			_sim("Poupar o que está longe", "longe_leve", "Peça que não daria nem dois pontos na tela não é desenhada, e as distantes param de se mexer")
		"luz":
			_op("Sombras", "sombras", [[0, "Não"], [1, "Leves"], [2, "Médias"], [3, "Altas"], [4, "Máximas"]]); _sim("Sombra nos cantos", "oclusao", "Escurece onde as coisas se encostam"); _sim("Céu ilumina e reflete", "hdri", "O metal e a água espelham o céu"); _sim("Raios de luz no ar", "volume", "Pesa"); _sim("Luz que rebate", "gi", "Uma parede vermelha avermelha o chão. Pesa")
			_titulo("Reflexos"); _sim("Reflexo na água", "reflexo", "Espelha a cidade e as árvores. Pesa"); _sim("Reflexo nas coisas molhadas", "ssr", "Pesa")
			_titulo("Câmera de cinema"); _sim("Brilho em volta das luzes", "brilho", "Tochas, magias e janelas acesas"); _num("Força do brilho", "brilho_forca", 0.0, 2.0, 0.05, pc); _num("Borrão de movimento", "borrao", 0.0, 1.0, 0.05, pc, "A imagem borra quando a câmera anda rápido")
			_titulo("Cores da imagem"); var fc := HFlowContainer.new(); _lc.add_child(fc); fc.add_child(_lista(MesaCena.FILMES.keys().map(func(k): return [k, MesaCena.FILMES[k][0]]), Dados.cfg.filme, func(k): _muda("filme", k))); _num("Cor", "satura", 0.0, 2.0, 0.05, pc); _num("Contraste", "contraste", 0.6, 1.6, 0.05, pc); _num("Claridade", "claro", 0.5, 1.8, 0.05, pc)
			if Mundo.ECO: _lc.add_child(Tema.quebra("No modo econômico, parte disto fica desligada.", 14))
		"sons":
			_num("Sons da mesa", "som", 0.0, 1.0, 0.05, pc, "Peças, raios e avisos"); _num("Sons do lugar", "som_clima", 0.0, 1.0, 0.05, pc, "Chuva, vento, fogo, mar e noite")
			_lc.add_child(Tema.rotulo("Ouvir", 16, Tema.OURO, "b")); var fs := HFlowContainer.new(); _lc.add_child(fs)
			for x in Mao.OUVIR: fs.add_child(Tema.botao(x[1], func(): p.mao.som(x[0])))
		"controles":
			_num("Velocidade ao girar a câmera", "olhar", 0.25, 3, 0.05, pc); _num("Velocidade ao andar pela mesa", "andar", 0.25, 3, 0.05, pc); _num("Velocidade ao aproximar", "zoom", 0.25, 3, 0.05, pc); _num("Câmera macia", "cam_suave", 0.0, 1.0, 0.05, pc, "Em 0% ela para na hora; em 100% desliza"); _num("Campo de visão", "campo", 25, 90, 1, func(x): return "%d°" % x); _sim("Inverter para cima e para baixo", "inverter"); _sim("Câmera pode sair do cenário", "cam_solta", "Desligado: ela para nas paredes e no horizonte")
		"interface":
			_op("Tamanho da letra", "letra", [[0.9, "Pequena"], [1.0, "Normal"], [1.15, "Grande"]]); _sim("Menos movimento", "parado", "Câmera e peças mudam de lugar sem deslizar"); _sim("Mostrar a vida sobre as peças", "vida"); _sim("Mostrar as marcas do mapa na mesa", "marcas_tela"); _sim("Travar no deslocamento", "travar", "Quem passa do deslocamento volta para o lugar")
			_titulo("Minimapa"); _op("Forma", "mapa_forma", [["quadrado", "Quadrado"], ["redondo", "Redondo"]]); _num("Tamanho", "mapa_tam", 150, 320, 10, func(x): return str(int(x))); _op("Quando a câmera gira", "mapa_gira", [[false, "Norte em cima"], [true, "O mapa gira"]]); _titulo("Peças")
			_op("Abrir o painel da peça ao escolher", "painel_peca", [["nunca", "Nunca"], ["combate", "No combate"], ["sempre", "Sempre"]]); _titulo("O que aparece na tela")
			for x in [["nome", "Nome da mesa"], ["ferramentas", "Ferramentas, à esquerda"], ["abas", "Botões dos painéis, à direita"], ["cameras", "Câmeras, embaixo"], ["pessoas", "Pessoas e cores"], ["iniciativa", "Ordem do combate"]]: var o := Tema.liga(Dados.cfg.hud.get(x[0], true), func(k): Dados.cfg.hud[x[0]] = k; Dados.salvar_cfg(); ui._arrumar(); ui.comb.mudou("tudo")); o.size_flags_vertical = Control.SIZE_SHRINK_CENTER; _base(x[1], "").add_child(o)
			_lc.add_child(Tema.quebra("A tecla %s esconde e traz tudo de volta." % Atalhos.texto(Atalhos.tecla("paineis"))))
		"salvar":
			_op("Salvar sozinho", "salvar_cada", [[0, "Nunca"], [5, "5 minutos"], [10, "10 minutos"], [20, "20 minutos"]], "Só mesas que você já salvou uma vez"); _op("Versões guardadas de cada mesa", "versoes", [[5, "5"], [15, "15"], [30, "30"], [60, "60"]])
			_lc.add_child(Tema.quebra("Se o programa fechar de repente, a mesa volta de até 45 segundos antes.")); _lc.add_child(Tema.botao("Abrir a pasta das mesas", func(): OS.shell_open(Dados.raiz + "/mesas"), false, "", "pasta")); _lc.add_child(Tema.botao("Abrir a lixeira do tabuleiro", func(): OS.shell_open(Dados.raiz + "/lixeira"), false, "", "lixo"))
	if fica > 0: await ui.get_tree().process_frame; if is_instance_valid(_rola): _rola.scroll_vertical = fica
func _so_aqui() -> void: _lc.add_child(Tema.quebra("Vale só neste PC. Cada pessoa escolhe a sua, e nada disto muda a tela dos outros.", 14, Tema.OURO))
func _titulo(t: String) -> void: _lc.add_child(HSeparator.new()); _lc.add_child(Tema.rotulo(t, 16, Tema.OURO, "b"))
static func _meio_v(c: Control) -> Control: c.size_flags_vertical = Control.SIZE_SHRINK_CENTER; return c
func _mexida() -> bool: var q: Dictionary = Dados.QUALIDADES.get(Dados.cfg.qualidade, {}); return q.keys().any(func(k): return typeof(q[k]) == TYPE_BOOL and q[k] != Dados.cfg[k] or typeof(q[k]) != TYPE_BOOL and absf(float(q[k]) - float(Dados.cfg[k])) > 0.001)
func _lista(ops: Array, at, g: Callable) -> OptionButton:
	var o := OptionButton.new(); o.focus_mode = Control.FOCUS_NONE; o.custom_minimum_size = Vector2(190, 36); for x in ops: o.add_item(x[1])
	o.selected = ops.map(func(x): return x[0]).find(at); o.item_selected.connect(func(i): g.call(ops[i][0])); return o
# Um cartão de cada visual, já com a cara dele.
func _amostra(k: String) -> Button:
	var atual: String = Dados.cfg.visual; var on := k == atual; Dados.cfg.visual = k; var vi: Dictionary = Tema.VISUAIS[k]; var pa := Color(vi.get("p", Tema.PADRAO.p if Dados.cfg.cores.is_empty() else Dados.cfg.cores.get("p", Tema.PADRAO.p))); var de := Color(vi.get("d", Dados.cfg.cores.get("d", Tema.PADRAO.d))); var ou := Color(vi.get("o", "f0c060")); var esc := Tema.contraste(Color.WHITE, pa) > 4.0
	var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.custom_minimum_size = Vector2(0, 84); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for e in ["normal", "hover", "pressed"]: var cx := Tema.caixa(pa if e != "hover" else pa.lightened(0.06), 14, ou if on else Color(ou, 0.45)); cx.set_border_width_all(3 if on else maxi(1, int(vi.get("borda", 1)))); b.add_theme_stylebox_override(e, cx)
	var v := VBoxContainer.new(); v.set_anchors_preset(Control.PRESET_FULL_RECT); v.offset_left = 13; v.offset_right = -13; v.offset_top = 10; v.offset_bottom = -12; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(v)
	var f := Tema._outfit("b"); if vi.has("n"): var sf := SystemFont.new(); sf.font_names = PackedStringArray([vi.n]); sf.font_weight = 700; sf.fallbacks = [f]; f = sf
	var t := Tema.rotulo(vi.nome, 17, Color("f4f4f6") if esc else Color("17171a")); t.add_theme_font_override("font", f); t.size_flags_vertical = Control.SIZE_EXPAND_FILL; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(t); var h := HBoxContainer.new(); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(h)
	for x in [[de, 46], [pa.lerp(Color.WHITE if esc else Color.BLACK, 0.16), 34], [ou, 18]]: var q := Panel.new(); q.custom_minimum_size = Vector2(x[1], 17); q.mouse_filter = Control.MOUSE_FILTER_IGNORE; q.add_theme_stylebox_override("panel", Tema.caixa(x[0], 9)); h.add_child(q)
	Dados.cfg.visual = atual; b.pressed.connect(func(): Dados.cfg.visual = k; Dados.cfg.cores_minhas = {}; p.cores_novas.call_deferred()); return b
func _minha(k: String, x: String) -> void: Dados.cfg.cores_minhas = {"d": Tema.DESTAQUE.to_html(false), "p": Tema.PAINEL.to_html(false)}.merged({k: x}, true); p.cores_novas.call_deferred()
# Oito cores prontas e mais uma para escolher qualquer outra.
func _paleta(r: String, cs: Array, atual: String, f: Callable) -> void:
	var h := _base(r, ""); h.add_theme_constant_override("separation", 7)
	for c in cs: h.add_child(ui.bolinha(c, c == atual, f.bind(c), 32))
	var b := BotaoCor.new(); b.custom_minimum_size = Vector2(54, 32); b.edit_alpha = false; b.focus_mode = Control.FOCUS_NONE; b.color = Color(atual); b.tooltip_text = "Outra cor"; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.popup_closed.connect(func(): if b.color.to_html(false) != atual: f.call(b.color.to_html(false))); h.add_child(b)
func _muda(ch: String, x) -> void: Dados.cfg[ch] = x; p.cfg_mudou(ch); if ch == "economico" and not p.testando: p.reabrir()
func _base(r: String, dica: String) -> HBoxContainer:
	var h := HBoxContainer.new(); h.custom_minimum_size.y = 36; _lc.add_child(h); var t := VBoxContainer.new(); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; t.alignment = BoxContainer.ALIGNMENT_CENTER; t.add_theme_constant_override("separation", -1); h.add_child(t); t.add_child(Tema.quebra(r, 16, Tema.TINTA))
	if dica != "": t.add_child(Tema.quebra(dica, 13))
	return h
func _op(r: String, ch: String, ops: Array, dica := "", antes := Callable()) -> void:
	var f := func(k):
		if antes.is_valid(): antes.call(k)
		_muda(ch, k)
		if antes.is_valid(): config()
	var o := Tema.pilula(ops, Dados.cfg[ch], f, 14, 11); o.size_flags_vertical = Control.SIZE_SHRINK_CENTER; _base(r, dica).add_child(o)
func _sim(r: String, ch: String, dica := "") -> void: var o := Tema.liga(Dados.cfg[ch], func(k): _muda(ch, k)); o.size_flags_vertical = Control.SIZE_SHRINK_CENTER; _base(r, dica).add_child(o)
func _num(r: String, ch: String, mi: float, ma: float, ps: float, txt: Callable, dica := "") -> void:
	var h := _base(r, dica); var n := Tema.rotulo(txt.call(Dados.cfg[ch]), 16, Tema.TINTA, "b"); var s := HSlider.new(); s.min_value = mi; s.max_value = ma; s.step = ps; s.value = Dados.cfg[ch]; s.custom_minimum_size = Vector2(190, 24); s.focus_mode = Control.FOCUS_NONE; s.scrollable = false; s.size_flags_vertical = Control.SIZE_SHRINK_CENTER; n.custom_minimum_size.x = 52; n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; h.add_child(s); h.add_child(n)
	s.value_changed.connect(func(x): n.text = txt.call(x); Dados.cfg[ch] = x; p.aplicar_cfg()); s.drag_ended.connect(func(_m): _muda(ch, s.value))
func _cor_cfg(r: String, ch: String) -> Control:
	var h := HBoxContainer.new(); h.custom_minimum_size.y = 36; var t := Tema.quebra(r, 16, Tema.TINTA); h.add_child(t); var c := BotaoCor.new(); c.custom_minimum_size = Vector2(84, 32); c.edit_alpha = false; c.focus_mode = Control.FOCUS_NONE; c.color = Color(Dados.cfg[ch]); c.size_flags_vertical = Control.SIZE_SHRINK_CENTER; c.popup_closed.connect(func(): _muda(ch, c.color.to_html(false))); h.add_child(c); return h
