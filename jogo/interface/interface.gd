class_name Interface
extends Control
# Tudo o que fica por cima da mesa, no visual Requintado: trilho, cabeçalho, biblioteca, propriedades, câmeras, avisos e menus.
# As janelas ficam em Janelas; o combate em UICombate; o criador de tokens em Criador.

const TAMANHOS := [[0.5, "Miúdo"], [1.0, "Pequeno ou Médio"], [2.0, "Grande"], [3.0, "Enorme"], [4.0, "Imenso"]]
const TRI := 54; const LESQ := 300; const LDIR := 316; const TOPO := 74
const CORES_TRACO := ["ffffff", "ff5a4d", "ffb020", "5fcf7c", "4da3ff", "b07cff", "16161a"]
var p                            # principal
var sobre := Control.new()       # linhas de medida e caixa de seleção
var tri := PanelContainer.new(); var topo := PanelContainer.new(); var esq := PanelContainer.new(); var dir := PanelContainer.new(); var baixo := PanelContainer.new()
var meio := VBoxContainer.new(); var _vao := Control.new()      # entre os painéis: iniciativa, avisos, decisões e câmeras, empilhados sem se tocar
var b_nome: Label; var b_estado: Label; var b_salvar: Button; var b_desf: Button; var b_ref: Button; var l_guia: Button
var _sombra := TextureRect.new(); var marca := VBoxContainer.new(); var rail := PanelContainer.new(); var b_olho: Button; var tudo_oculto := false; var painel := false; var _auto := false; var bt_rail := {}; var _tit: Label; var _textos := []; var objetos := "prontos"; var cat := "tudo"; var _topo_cx := HBoxContainer.new()
var lista := GridContainer.new(); var busca := LineEdit.new(); var filtro := "tudo"; var so_fav := false; var vazio := VBoxContainer.new()
var prog := VBoxContainer.new(); var avisos := VBoxContainer.new()
var aba := "mesa"; var corpo := VBoxContainer.new(); var rol := ScrollContainer.new()
var _refaz: Array[Callable] = []; var _chave := ""; var _mexendo := false
var modal: Control
var online := Online.new(); var bt_topo := {}; var pessoas := Pessoas.new(); var rolagens := Rolagens.new(); var construir = Construir.new(); var jan := Janelas.new(); var comb = UICombate.new()
var bt_tri := {}; var bt_uso := {}; var barra_uso := PanelContainer.new()
var _ctx := PopupMenu.new(); var _ctx_ac := []; var _ctx_fica := []; var _sel_ant := []

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; theme = Tema.criar()
	sobre.set_anchors_preset(PRESET_FULL_RECT); sobre.mouse_filter = MOUSE_FILTER_IGNORE; sobre.draw.connect(_desenhar); add_child(sobre)
	online.p = p; online.ui = self; jan.ui = self; jan.p = p; add_child(jan); pn.u = self; pn.p = p
	construir.p = p; construir.ui = self; mapa.p = p; mapa.ui = self; Tema.placa(_cx_mapa, 5, 5); _cx_mapa.set_anchors_preset(PRESET_TOP_RIGHT); _cx_mapa.grow_horizontal = GROW_DIRECTION_BEGIN; _cx_mapa.offset_right = -10; _cx_mapa.offset_left = -10; _cx_mapa.offset_top = 10; _cx_mapa.add_child(mapa); add_child(_cx_mapa); mapa.ligar()
	pessoas.p = p; pessoas.ui = self; pessoas.set_anchors_preset(PRESET_TOP_RIGHT); pessoas.grow_horizontal = GROW_DIRECTION_BEGIN; pessoas.offset_left = -10; pessoas.offset_right = -10; add_child(pessoas)
	rolagens.p = p; rolagens.ui = self; rolagens.set_anchors_preset(PRESET_BOTTOM_LEFT); rolagens.grow_vertical = GROW_DIRECTION_BEGIN; rolagens.offset_top = -10; rolagens.offset_bottom = -10; rolagens.offset_left = 10; add_child(rolagens)
	_trilho(); _cabecalho(); _biblioteca(); _direita(); _meio()
	b_olho = Tema.bt_icone("olho", "Mostrar tudo (%s)" % Atalhos.texto(Atalhos.tecla("paineis")), func(): esconder(), 40); b_olho.set_anchors_preset(PRESET_TOP_RIGHT); b_olho.offset_left = -50; b_olho.offset_right = -10; b_olho.offset_top = 10; b_olho.offset_bottom = 50; b_olho.modulate.a = 0.75; add_child(b_olho)
	comb.p = p; comb.ui = self; comb.c = p.combate; comb.liga = p.liga; add_child(comb); comb.iniciar()
	add_child(_ctx); _ctx.hide_on_item_selection = false; _ctx.id_pressed.connect(_ctx_foi)
	biblioteca(); resized.connect(_arrumar); resized.connect(func(): comb.mudou("mesa"); comb.mudou("area")); _arrumar()

# O que aparece: cfg.hud diz o que existe na tela, cfg.min o que está recolhido, e a tecla de esconder tira tudo.
func esconder() -> void: tudo_oculto = not tudo_oculto; _arrumar(); atualizar(); comb.mudou("mesa")
func abrir_biblioteca() -> void: Dados.cfg.gaveta = tudo_oculto or not Dados.cfg.gaveta; tudo_oculto = false; Dados.salvar_cfg(); _arrumar(); atualizar()
func fechar_painel() -> void: painel = false; _auto = false; _arrumar(); atualizar()
# As abas que esta pessoa pode usar.
func _aba_ok(k: String) -> bool: return not p.rede.sou_jogador() or p.rede.tenho({"comb": "mestre", "peca": "editar", "mesa": "mesa", "cena": "cenario", "luz": "cenario", "lugares": "mestre", "nevoa": "nevoa", "malha": "mesa"}.get(k, "mestre"))
func _ver(k: String) -> bool: return not (k == "abas" and not ABAS.any(func(x): return _aba_ok(x[0]))) and not tudo_oculto and Dados.cfg.hud.get(k, true)
func recolhido(k: String) -> bool: return Dados.cfg.min.get(k, false)
# Botão que recolhe uma barra inteira num só ícone.
func _recolhe(cx: Container, k: String, ic: String, seta: String, nome: String) -> void:
	var b := leve(seta, "", func(): pass, 30 if k != "ferramentas" else 42); cx.add_child(b)
	var f := func():
		var m := recolhido(k); b.tooltip_text = ("Mostrar " if m else "Recolher ") + nome; Tema.por_icone(b, ic if m else seta, 20 if m else 16)
		for c in cx.get_children(): if c != b: c.visible = not m
	b.pressed.connect(func(): Dados.cfg.min[k] = not recolhido(k); Dados.salvar_cfg(); f.call(); _arrumar()); f.call()
# Botão só de ícone, sem caixa: some no painel e acende quando está em uso.
func leve(ic: String, dica: String, f: Callable, tam := 42) -> Button:
	var b := Tema.bt_icone(ic, dica, f, tam); Tema.por_icone(b, ic, 22 if tam >= 40 else 18); b.add_theme_stylebox_override("normal", Tema.caixa(Color.TRANSPARENT, 10, Color.TRANSPARENT, 4, 4)); b.add_theme_stylebox_override("hover", Tema.caixa(Tema.SOBRE, 10, Color.TRANSPARENT, 4, 4)); b.add_theme_stylebox_override("disabled", Tema.caixa(Color.TRANSPARENT, 10, Color.TRANSPARENT, 4, 4)); return b
func em_cima() -> bool: var c := get_viewport().gui_get_hovered_control(); return c != null and c != self and c != sobre
func em_cima_painel(m: Vector2) -> bool: return ([_cx_mapa, pessoas, _flut, rolagens._band, rolagens._barra, tri, topo, rail, esq, dir, baixo, barra_uso, b_olho] + comb.paineis() + jan.flut.values().filter(func(x): return is_instance_valid(x))).any(func(x): return x.is_visible_in_tree() and x.get_global_rect().has_point(m))
func aberta() -> bool: return modal != null

# ---------------------------------------------------------------- Ferramentas, à esquerda
func _trilho() -> void:
	Tema.placa(tri, 5, 6); tri.anchor_top = 0.5; tri.anchor_bottom = 0.5; tri.offset_left = 10; tri.offset_right = 10; tri.grow_vertical = GROW_DIRECTION_BOTH; add_child(tri)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 3); tri.add_child(v); var tc := func(a: String) -> String: return " (%s)" % Atalhos.texto(Atalhos.tecla(a))
	for x in [["mao", "Mão: pegar, mover e girar" + tc.call("mao"), func(): p.usar_ferramenta("mover")], ["estilingue", "Estilingue: puxe a peça para trás e solte" + tc.call("estilingue"), func(): p.fazer("estilingue")], ["medir", "Medir" + tc.call("medir"), func(): p.fazer("medir")], ["apontar", "Apontar" + tc.call("apontar"), func(): p.fazer("apontar")], ["desenhar", "Desenhar na mesa" + tc.call("desenhar"), func(): p.fazer("desenhar")], ["liquido", "Pintar lava, água, gelo, sangue" + tc.call("liquido"), func(): p.fazer("liquido")], ["tirar", "Tirar árvores, pedras e telhados" + tc.call("tirar"), func(): p.fazer("tirar")], ["nevoa", "Pincel da névoa" + tc.call("nevoa"), func(): p.fazer("nevoa") if p.doc.mesa.nevoa.on else ir("nevoa")], [],
		["malha", "Mostrar a malha" + tc.call("malha"), func(): p.fazer("malha")], ["ima", "Encaixar as peças na malha" + tc.call("encaixe"), func(): p.fazer("encaixe")]]:
		if x.is_empty(): v.add_child(HSeparator.new()); continue
		var b := leve(x[0], x[1], func(): x[2].call(); atualizar()); b.toggle_mode = true; v.add_child(b); bt_tri[x[0]] = b
		if x[0] in ["malha", "ima"]:      # ligados, mas não são a ferramenta: só o ícone dourado
			for e in ["pressed", "hover_pressed"]: b.add_theme_stylebox_override(e, Tema.caixa(Color.TRANSPARENT if e == "pressed" else Tema.SOBRE, 10, Color.TRANSPARENT, 4, 4)); b.add_theme_color_override("icon_%s_color" % e, Tema.OURO)
			b.add_theme_color_override("icon_normal_color", Tema.SUAVE)
	_recolhe(v, "ferramentas", "mao", "voltar", "as ferramentas")

# ---------------------------------------------------------------- Alto: nome da mesa e a barra do meio
func _cabecalho() -> void:
	var gr := Gradient.new(); gr.colors = PackedColorArray([Color(0, 0, 0, 0.62), Color(0, 0, 0, 0)]); var gt := GradientTexture2D.new(); gt.gradient = gr; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0, 0); gt.fill_to = Vector2(1, 0); gt.width = 128; gt.height = 64
	_sombra.texture = gt; _sombra.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _sombra.size = Vector2(460, 130); _sombra.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_sombra)
	marca.position = Vector2(16, 8); marca.add_theme_constant_override("separation", -3); marca.mouse_filter = MOUSE_FILTER_IGNORE; add_child(marca); var g := MarginContainer.new(); g.mouse_filter = MOUSE_FILTER_IGNORE; marca.add_child(g)
	var so := Tema.rotulo("Tabuleiro " + Atualiza.NOME, 30, Color(0, 0, 0, 0.55), "n"); so.add_theme_constant_override("outline_size", 9); so.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.45)); g.add_child(so); var ti := Tema.dourado("Tabuleiro " + Atualiza.NOME, 30); ti.material.set_shader_parameter("claro", 0.0); g.add_child(ti)
	var h := HBoxContainer.new(); h.mouse_filter = MOUSE_FILTER_IGNORE; h.add_theme_constant_override("separation", 7); marca.add_child(h); b_nome = Tema.rotulo("", 16, Color("f6f6f8"), "b"); b_estado = Tema.rotulo("", 14, Tema.OURO_M); h.add_child(b_nome); h.add_child(b_estado); b_nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for l in [b_nome, b_estado]: l.add_theme_constant_override("outline_size", 6); l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7)); l.mouse_filter = MOUSE_FILTER_IGNORE
	Tema.placa(topo, 7, 5); topo.anchor_left = 0.5; topo.anchor_right = 0.5; topo.offset_top = 10; topo.offset_bottom = 10; topo.grow_horizontal = GROW_DIRECTION_BOTH; add_child(topo); _topo_cx.add_theme_constant_override("separation", 3); topo.add_child(_topo_cx)
	for x in [["mesas", "Mesas", "Abrir, criar e organizar as mesas", func(): janela_mesas()], ["biblioteca", "Objetos", "Peças prontas e as suas (%s)" % Atalhos.texto(Atalhos.tecla("biblioteca")), func(): abrir_biblioteca()], ["token", "Criar token", "Token a partir de uma imagem (%s)" % Atalhos.texto(Atalhos.tecla("token")), func(): jan.criador()], ["grupo", "Online", "Jogar com amigos pela internet", func(): online.janela()], ["mapa", "Mapa", "Achar peças e lugares (%s)" % Atalhos.texto(Atalhos.tecla("mapa")), func(): jan.mapa()], ["engrenagem", "Opções", "Visual, gráficos, mão, câmera, sons e atalhos", func(): janela_config()], ["voltar", "Sair da mesa", "Deixar a mesa do Mestre e voltar para as suas", func(): sair_da_rede()]]:
		var b := leve(x[0], x[2], x[3]); b.add_theme_font_override("font", Tema.fonte("b")); b.add_theme_font_size_override("font_size", 15); b.add_theme_constant_override("h_separation", 8); _topo_cx.add_child(b); bt_topo[x[0]] = b; _textos.append([b, x[1]])
		for e in ["normal", "hover", "pressed", "hover_pressed"]: b.get_theme_stylebox(e).content_margin_left = 10; b.get_theme_stylebox(e).content_margin_right = 10
	_topo_cx.add_child(VSeparator.new()); b_desf = leve("desfazer", "Desfazer (%s)" % Atalhos.texto(Atalhos.tecla("desfazer")), func(): p.fazer("desfazer")); b_ref = leve("refazer", "Refazer (%s)" % Atalhos.texto(Atalhos.tecla("refazer")), func(): p.fazer("refazer")); b_salvar = leve("salvar", "Salvar a mesa (%s)" % Atalhos.texto(Atalhos.tecla("salvar")), func(): p.salvar())
	l_guia = leve("guia", "", func(): p.liga.mandar({"c": "frente"}) if p.liga.on else aviso("Abra o Guia do Mestre %s e clique em Tabuleiro 3D." % Atualiza.NOME))
	for b in [b_desf, b_ref, b_salvar, l_guia]: _topo_cx.add_child(b)
	for x in [["desfazer", b_desf], ["refazer", b_ref], ["salvar", b_salvar], ["guia", l_guia]]: bt_topo[x[0]] = x[1]
	_recolhe(_topo_cx, "topo", "engrenagem", "acima", "a barra")

# ---------------------------------------------------------------- Objetos: os prontos do programa e os do Mestre
func _biblioteca() -> void:
	Tema.placa(esq); esq.set_anchors_preset(PRESET_LEFT_WIDE); esq.offset_left = 18 + TRI; esq.offset_right = 18 + TRI + LESQ; esq.offset_top = TOPO; esq.offset_bottom = -10; add_child(esq)
	_gav.add_theme_constant_override("separation", 9); esq.add_child(_gav); _gaveta()
var _gav := VBoxContainer.new()
func _gaveta() -> void:
	for x in _gav.get_children(): _gav.remove_child(x); x.queue_free()
	lista = GridContainer.new(); vazio = VBoxContainer.new(); var txt := busca.text; busca = LineEdit.new(); busca.text = txt
	var c0 := HBoxContainer.new(); _gav.add_child(c0); var ab := Tema.pilula([["prontos", "Prontos"], ["meus", "Meus"]], objetos, func(k): objetos = k; filtro = "tudo"; cat = "tudo"; _gaveta(); biblioteca(), 15, 16); ab.size_flags_horizontal = SIZE_EXPAND_FILL; c0.add_child(ab); c0.add_child(Tema.bt_icone("fechar", "Fechar os objetos", func(): abrir_biblioteca(), 36))
	if objetos == "meus": _gav.add_child(Tema.botao("Importar modelo ou imagem", _escolher_arquivos, true, "Qualquer modelo 3D ou imagem. Também dá para arrastar os arquivos para a mesa", "importar"))
	var h2 := HBoxContainer.new(); _gav.add_child(h2); busca.placeholder_text = "Procurar"; busca.clear_button_enabled = true; busca.size_flags_horizontal = SIZE_EXPAND_FILL; busca.text_changed.connect(func(_t): biblioteca()); h2.add_child(busca)
	if objetos == "meus":
		var fv := Tema.bt_icone("estrela", "Só os favoritos", func(): so_fav = not so_fav; biblioteca()); fv.toggle_mode = true; fv.set_pressed_no_signal(so_fav); h2.add_child(fv); _gav.add_child(Tema.pilula([["tudo", "Tudo"], ["modelo", "Modelos"], ["token", "Tokens"], ["imagem", "Imagens"]], filtro, func(k): filtro = k; biblioteca(), 13, 5))
	else:
		for k in 3: _gav.add_child(Tema.pilula(Prontos.CATS.slice(k * 3, k * 3 + 3), cat, func(x): cat = x; _gaveta(); biblioteca(), 14, 4))
		var hc := HBoxContainer.new(); _gav.add_child(hc); var l := Tema.rotulo("Cor", 15, Tema.SUAVE); l.size_flags_horizontal = SIZE_EXPAND_FILL; hc.add_child(l)
		for c in Prontos.CORES: hc.add_child(bolinha(c, Dados.cfg.cor_objeto == c, func(): Dados.cfg.cor_objeto = c; Dados.salvar_cfg(); _gaveta(); biblioteca(), 26))
	var r := ScrollContainer.new(); r.size_flags_vertical = SIZE_EXPAND_FILL; r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; _gav.add_child(r)
	var c := VBoxContainer.new(); c.size_flags_horizontal = SIZE_EXPAND_FILL; r.add_child(c); lista.columns = 2 if objetos == "meus" else 3; c.add_child(lista); vazio.size_flags_horizontal = SIZE_EXPAND_FILL; c.add_child(vazio)
func bolinha(cor: String, on: bool, f: Callable, tam := 30) -> Button:
	var b := Button.new(); b.focus_mode = FOCUS_NONE; b.custom_minimum_size = Vector2(tam, tam); b.size_flags_vertical = SIZE_SHRINK_CENTER
	for e in ["normal", "hover", "pressed"]:
		var cx := Tema.caixa(Color(cor), tam / 2, Tema.OURO if on else Tema.BORDA, 0, 0); cx.set_border_width_all(3 if on else 1)
		if Tema.visual().get("folha", false): cx.set_corner_radius_all(tam / 2)
		b.add_theme_stylebox_override(e, cx)
	b.pressed.connect(f); return b

# A lista entra aos poucos: a tela não espera por centenas de peças.
var _bv := 0; var _bch := ""; var montando := false
func biblioteca() -> void:
	var t = UICombate.normal(busca.text.strip_edges()); var li := lista
	if objetos == "prontos":      # os prontos não mudam quando entra algo do Mestre
		var ch := "%s|%s|%s|%s" % [cat, t, Dados.cfg.cor_objeto, li.get_instance_id()]
		if ch == _bch: return
		_bch = ch
	else: _bch = ""
	for x in li.get_children(): li.remove_child(x); x.queue_free()
	for x in vazio.get_children(): vazio.remove_child(x); x.queue_free()
	var l: Array = (Prontos.lista() if objetos == "prontos" else Dados.itens()).filter(func(i):
		if t != "" and not t in UICombate.normal(str(i.nome)): return false
		if objetos == "prontos": return cat == "tudo" or i.cat == cat
		return (filtro == "tudo" or i.tipo == filtro or filtro == "modelo" and i.tipo == "conjunto") and (not so_fav or i.favorito))
	_bv += 1; var v := _bv; montando = true
	if l.is_empty():
		if t != "" or so_fav or objetos == "prontos": vazio.add_child(vazia("procurar", "Nada encontrado", ""))
		elif filtro == "token": vazio.add_child(vazia("token", "Nenhum token ainda", "Clique em Criar token e escolha uma imagem."))
		else: vazio.add_child(vazia("biblioteca", "Nada seu ainda", "Arraste para a mesa qualquer modelo 3D ou imagem."))
	for k in l.size():
		if k >= 21 and k % 6 == 0:
			await get_tree().process_frame
			if v != _bv or not is_instance_valid(li): return
		li.add_child(_item(l[k]))
	montando = false
# Estado vazio: ícone num círculo, título e uma linha.
func vazia(ic: String, t: String, s: String) -> VBoxContainer:
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); v.size_flags_horizontal = SIZE_EXPAND_FILL; var e := Control.new(); e.custom_minimum_size.y = 22; v.add_child(e); var q := Tema.quadro(ic, 56); q.add_theme_stylebox_override("panel", Tema.caixa(Tema.CARTAO, 28, Tema.SUTIL, 0, 0)); q.size_flags_horizontal = SIZE_SHRINK_CENTER; v.add_child(q)
	for l in [Tema.quebra(t, 17, Tema.TINTA, "b"), Tema.quebra(s, 15)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if l.text != "": v.add_child(l)
	return v

func _item(i: Dictionary) -> Control:
	var pr: bool = Prontos.e(i.id); var b := Button.new(); b.custom_minimum_size = Vector2(127, 152) if not pr else Vector2(88, 120); b.focus_mode = FOCUS_NONE; b.name = i.id.replace(":", "_"); b.tooltip_text = i.nome if pr else i.nome + ("\n%s triângulos" % _mil(i.triangulos) if i.tipo == "modelo" else ("\n%d peças" % i.pecas.size() if i.tipo == "conjunto" else "\n%d por %d pontos" % [i.largura, i.altura]))
	for e in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(e, Tema.caixa(Tema.CARTAO if e == "normal" else Tema.SOBRE, 11, Tema.LINHA if e == "normal" else Tema.DESTAQUE2))
	var v := VBoxContainer.new(); v.set_anchors_preset(PRESET_FULL_RECT); v.offset_left = 6; v.offset_right = -6; v.offset_top = 6; v.offset_bottom = -6; v.mouse_filter = MOUSE_FILTER_IGNORE; v.add_theme_constant_override("separation", 3); b.add_child(v)
	var im := TextureRect.new(); im.name = "foto"; im.custom_minimum_size.y = 98 if not pr else 66; im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; im.mouse_filter = MOUSE_FILTER_IGNORE; im.texture = _foto(i.id); v.add_child(im)
	var l := Tema.rotulo(i.nome, 14 if not pr else 13, Tema.TINTA); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.max_lines_visible = 2; l.add_theme_constant_override("line_spacing", -2); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.size_flags_vertical = SIZE_EXPAND_FILL; l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; l.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(l)
	if pr: v.offset_left = 2; v.offset_right = -2; b.size_flags_horizontal = SIZE_EXPAND_FILL
	if pr:
		if i.cor and not i.has("base_cor"): im.modulate = Color(Dados.cfg.cor_objeto).lightened(0.12)
	elif i.favorito: var es := TextureRect.new(); es.texture = Icones.textura("estrela", 16); es.modulate = Tema.OURO; es.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; es.size = Vector2(16, 16); es.position = Vector2(8, 8); es.mouse_filter = MOUSE_FILTER_IGNORE; b.add_child(es)
	if not pr: var op := Tema.bt_icone("opcoes", "Mais opções", func(): _menu_item(i), 26); op.position = Vector2(127 - 31, 5); b.add_child(op)
	var arrasta: bool = i.tipo in ["modelo", "token"] or Tabuleiro.e(i.id)
	b.button_down.connect(func(): if not _pega.is_valid() and arrasta and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT): p.colocar(i, i.tipo))
	b.gui_input.connect(func(e):
		if not arrasta or p.colocando.is_empty() or not e is InputEventMouse: return
		var m: Vector2 = b.get_global_transform() * e.position
		if e is InputEventMouseMotion: p._fantasma(m)
		elif not e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not em_cima_painel(m): p._fantasma(m); p._por(Dados.cfg.continua))
	b.pressed.connect(_clicou_item.bind(i, arrasta))
	b.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and not pr: _menu_item(i))
	return b
static func _mil(n) -> String:
	var s := str(int(n)); var r := ""
	while s.length() > 3: r = "." + s.right(3) + r; s = s.left(-3)
	return s + r
var _fotos := {}
func _foto(id: String) -> Texture2D:
	var a = Prontos.foto(id) if Prontos.e(id) else Dados.pasta_item(id) + "/miniatura.png"
	if not FileAccess.file_exists(a): return null
	var h := FileAccess.get_modified_time(a)      # só relê do disco quando a imagem mudou
	if not _fotos.has(id) or _fotos[id][0] != h:      # fica na memória só no tamanho em que aparece
		var i := Image.load_from_file(a); var mx := (200.0 if not Prontos.e(id) else 144.0) * (1.0 if int(Dados.cfg.get("nivel", 1)) > 0 else 0.67) * maxf(1.0, float(Dados.cfg.letra)); var g := float(maxi(i.get_width(), i.get_height())) if i else 0.0
		if g > mx * 1.2: i.resize(maxi(1, int(i.get_width() * mx / g)), maxi(1, int(i.get_height() * mx / g)), Image.INTERPOLATE_TRILINEAR if g < mx * 2.0 else Image.INTERPOLATE_LANCZOS)
		_fotos[id] = [h, ImageTexture.create_from_image(i) if i else null]
	return _fotos[id][1]
func miniatura(id: String) -> void:
	_fotos.erase(id)
	var b := lista.get_node_or_null(NodePath(id))
	if b: b.find_child("foto", true, false).texture = _foto(id)

# O próximo clique na biblioteca responde a uma pergunta, em vez de pôr a peça na mesa.
var _pega := Callable()
func pegar_da_biblioteca(txt: String, f: Callable) -> void:
	_pega = f; if not esq.visible: Dados.cfg.gaveta = true; tudo_oculto = false; _arrumar(); atualizar()
	aviso(txt, true)
func _clicou_item(i: Dictionary, arrasta: bool) -> void:
	if not _pega.is_valid():
		if not arrasta: _por_item(i)
		return
	if i.tipo == "conjunto": aviso("Escolha um objeto só."); return
	var f := _pega; _pega = Callable(); f.call(i, i.tipo if i.tipo in ["modelo", "token"] else "ficha")
func _por_item(i: Dictionary) -> void:
	match i.tipo:
		"imagem": escolher_uso(i, p.cam.alvo)
		"conjunto": p.por_conjunto(i, p.cam.alvo)
		_: p.colocar(i, i.tipo)
func _menu_item(i: Dictionary) -> void:
	p.parar_de_colocar(); var usos: int = p.doc.pecas.values().filter(func(q): return q.item == i.id).size(); var l := [["Colocar na mesa", func(): _por_item(i), "mais"]]
	if i.tipo == "modelo": l.append(["Ajustar o modelo", func(): jan.ajustar(i), "partes"])
	if i.tipo == "token": l.append(["Editar o token", func(): jan.criador(i), "token"])
	if i.tipo == "imagem": l.append(["Criar token com ela", func(): jan.criador({}, Dados.pasta_item(i.id) + "/imagem.webp", i.nome), "token"])
	l += [["Tirar dos favoritos" if i.favorito else "Favoritar", func(): i.favorito = not i.favorito; Dados.salvar_item(i); PecaCena.infos.erase(i.id); biblioteca(), "estrela"], ["Renomear", func(): pedir_texto("Renomear", i.nome, func(t): i.nome = t; Dados.salvar_item(i); PecaCena.infos.erase(i.id); biblioteca()), "desenhar"], [],
		["Excluir da biblioteca", func(): perguntar("Excluir da biblioteca?", ("\"%s\" está em %d peças desta mesa, que vão virar blocos. " % [i.nome, usos] if usos > 0 else "\"%s\" vai para a lixeira do tabuleiro. " % i.nome) + ("" if i.tipo == "conjunto" else "Outras mesas que usam também perdem a aparência."), [["Excluir", func(): Dados.excluir_item(i.id); PecaCena.infos.erase(i.id); PecaCena.cenas.erase(i.id); PecaCena.texs.erase(i.id); biblioteca()], ["Cancelar", func(): pass]]), "lixo"]]
	_abrir_menu(l, get_global_mouse_position())

func _escolher_arquivos() -> void:
	DisplayServer.file_dialog_show("Importar", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILES, PackedStringArray(["*." + ",*.".join(PackedStringArray(Importador.MODELOS + Importador.IMAGENS)) + ";Modelos e imagens"]), func(ok, arqs, _f): if ok: p.importar(Array(arqs)))
func _usar(i: Dictionary, uso: String, onde: Vector3) -> void:
	fechar()
	if uso == "ficha": p._acrescentar(p.nova_de(i, "ficha"), p.doc.malha_em(onde).encaixar(onde, 1.0))
	elif uso == "token": jan.criador({}, Dados.pasta_item(i.id) + "/imagem.webp", i.nome)
	else: p.colocar(i, uso)
func escolher_uso(i: Dictionary, onde: Vector3) -> void:
	var v := abrir_janela("Usar \"%s\" como" % i.nome, 480)
	for u in [["Token recortado", "Em pé numa base, com o fundo tirado", "token", "token"], ["Ficha redonda", "Um disco com a imagem", "ficha", "area"], ["Mapa ou quadro", "Deitado sobre a mesa, com moldura se quiser", "mapa", "malha"], ["Tampo da mesa", "Se ajusta ao tamanho da mesa", "tampo", "mesa"]]: v.add_child(cartao(u[3], u[0], u[1], func(): _usar(i, u[2], onde)))
# Cartão de escolha: quadro com ícone, título e uma linha.
func cartao(ic: String, t: String, s: String, f: Callable, foto: Texture2D = null) -> Button:
	var b := Button.new(); b.focus_mode = FOCUS_NONE; b.custom_minimum_size.y = 62; b.pressed.connect(f); var h := HBoxContainer.new(); h.set_anchors_preset(PRESET_FULL_RECT); h.offset_left = 10; h.offset_right = -10; h.mouse_filter = MOUSE_FILTER_IGNORE; h.add_theme_constant_override("separation", 12); b.add_child(h)
	if foto: h.add_child(retrato(foto, 42))
	else: h.add_child(Tema.quadro(ic, 42))
	var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.size_flags_horizontal = SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", -1); v.mouse_filter = MOUSE_FILTER_IGNORE; h.add_child(v)
	for l in [Tema.rotulo(t, 17, Tema.TINTA, "b"), Tema.rotulo(s, 14, Tema.SUAVE)]:
		l.clip_text = true; l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; l.mouse_filter = MOUSE_FILTER_IGNORE; l.tooltip_text = l.text
		if l.text != "": v.add_child(l)
	b.tooltip_text = t; return b
static var _sh_ret: Shader
# Foto cortada em quadrado de cantos redondos, com o rosto no lugar.
func retrato(tx: Texture2D, lado: int) -> TextureRect:
	if _sh_ret == null: _sh_ret = Shader.new(); _sh_ret.code = "shader_type canvas_item;\nuniform float asp=1.0;\nvoid fragment(){vec2 e=asp>1.0?vec2(1.0/asp,1.0):vec2(1.0,asp);vec4 c=texture(TEXTURE,vec2((1.0-e.x)*0.5,(1.0-e.y)*0.15)+UV*e);vec2 q=abs(UV-0.5)-vec2(0.28);float d=length(max(q,0.0))-0.22;COLOR=vec4(mix(vec3(0.16),c.rgb,c.a),1.0-smoothstep(-0.012,0.012,d));}"
	var t := TextureRect.new(); t.texture = tx; t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.custom_minimum_size = Vector2(lado, lado); t.size_flags_vertical = SIZE_SHRINK_CENTER; t.mouse_filter = MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = _sh_ret; m.set_shader_parameter("asp", float(tx.get_width()) / maxf(1, tx.get_height())); t.material = m; return t

# ---------------------------------------------------------------- Propriedades
const ABAS := [["comb", "espada", "Combate"], ["peca", "token", "Peça"], ["mesa", "mesa", "Mesa"], ["cena", "imagem", "Cenário"], ["luz", "sol", "Luz e efeitos"], ["lugares", "grupo", "Jogadores"], ["nevoa", "nevoa", "Névoa"], ["malha", "malha", "Malha"]]
var pn = Paineis.new(); var mapa := Minimapa.new(); var _cx_mapa := PanelContainer.new()
func _direita() -> void:
	Tema.placa(rail, 5, 6); rail.anchor_left = 1; rail.anchor_right = 1; rail.anchor_top = 0.5; rail.anchor_bottom = 0.5; rail.offset_left = -10; rail.offset_right = -10; rail.grow_horizontal = GROW_DIRECTION_BEGIN; rail.grow_vertical = GROW_DIRECTION_BOTH; add_child(rail); var rv := VBoxContainer.new(); rv.add_theme_constant_override("separation", 3); rail.add_child(rv)
	for x in ABAS: var b := leve(x[1], x[2], _alterna.bind(x[0])); b.toggle_mode = true; rv.add_child(b); bt_rail[x[0]] = b
	_recolhe(rv, "abas", "partes", "ir", "os botões dos painéis")
	Tema.placa(dir); dir.set_anchors_preset(PRESET_RIGHT_WIDE); dir.offset_left = -18 - TRI - LDIR; dir.offset_right = -18 - TRI; dir.offset_top = TOPO; dir.offset_bottom = -10; add_child(dir)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); dir.add_child(v); var h := HBoxContainer.new(); v.add_child(h); _tit = Tema.rotulo("", 19, Tema.TINTA, "b"); _tit.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(_tit); h.add_child(Tema.bt_icone("fechar", "Fechar o painel", fechar_painel, 30))
	rol.size_flags_vertical = SIZE_EXPAND_FILL; rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(rol); var mg := MarginContainer.new(); mg.size_flags_horizontal = SIZE_EXPAND_FILL; mg.add_theme_constant_override("margin_right", 6); rol.add_child(mg); mg.add_child(corpo); corpo.add_theme_constant_override("separation", 10)

func _alterna(a: String) -> void:
	if painel and aba == a: fechar_painel()
	else: ir(a)
func ir(a: String) -> void: pn._lugar = ""; aba = a; painel = true; _auto = false; tudo_oculto = false; _chave = ""; _arrumar(); atualizar()
# A peça escolhida só abre o painel quando o Mestre quer: nunca, só quem está no combate, ou sempre.
func _escolheu() -> void:
	_sel_ant = p.sel.duplicate(); var lut: bool = not p.sel.is_empty() and p.combate.uid_de(p.sel[0]) != ""
	if p.sel.is_empty():
		if _auto: painel = false; _auto = false; _arrumar()
		return
	var modo: String = Dados.cfg.painel_peca
	if not painel and (tudo_oculto or modo == "nunca" or (modo == "combate" and not lut)): return
	if not painel: painel = true; _auto = true; aba = ""; _arrumar()
	var alvo := "comb" if lut or aba == "comb" else "peca"
	if alvo != aba: aba = alvo; _chave = ""
func atualizar() -> void:
	if b_nome.text != p.doc.mesa.nome: b_nome.text = p.doc.mesa.nome; _arrumar.call_deferred()
	b_estado.text = "online" if p.rede.sou_jogador() else "não salva" if p.doc.sujo else ""; b_desf.disabled = not p.doc.pode_desfazer(); b_ref.disabled = not p.doc.pode_refazer()
	if p.sel != _sel_ant: _escolheu()
	for k in bt_tri: bt_tri[k].set_pressed_no_signal({"mao": p.ferramenta == "mover", "malha": p.doc.mesa.malha.visivel, "ima": p.doc.mesa.malha.encaixe}.get(k, p.ferramenta == k))
	for k in bt_rail: bt_rail[k].set_pressed_no_signal(dir.visible and aba == k)
	l_guia.modulate = Tema.VERDE if p.liga.on else Color(1, 1, 1, 0.55); l_guia.tooltip_text = "Ligado ao Guia do Mestre. Clique para mostrar o Guia" if p.liga.on else "Sem ligação com o Guia do Mestre"
	for k in ["cima", "isometrica", "livre", "ultra"]: bt_uso[k].set_pressed_no_signal(p.cam.modo == k)
	pessoas.refazer(); bt_uso.acompanhar.set_pressed_no_signal(p.cam.seguir != ""); _uso()
	if _cx_mapa.visible != (p.cena.mundo.ligado and not tudo_oculto): _arrumar()
	if _cx_mapa.visible: mapa.queue_redraw()
	if _mexendo or not dir.visible: return
	var ch := aba + "|" + ",".join(PackedStringArray(p.sel)) if aba in ["peca", "comb"] else aba
	if aba == "peca":
		for i in p.sel: ch += p.doc.pecas[i].item + p.doc.pecas[i].tipo + str(p.cena.nos[i].animacoes.size() if p.cena.nos.has(i) else 0) + p.doc.pecas[i].grupo + str(p.doc.pecas[i].vinculo) + str(p.doc.mesa.lugares.lista.map(func(x): return x.nome))
	if aba in ["mesa", "cena", "lugares"]: ch += p.doc.mesa.imagem + str(p.doc.mesa.borda) + str(p.doc.mesa.tracos.is_empty()) + str(p.cena.mundo.ligado) + p.doc.mesa.mundo.get("tipo", "") + str(p.doc.mesa.lugares.lista.map(func(x): return x.id)) + str(p.doc.pecas.values().map(func(x): return x.lugar) if aba == "lugares" else 0)
	if aba == "nevoa": ch += str(p.sel) + str(p.doc.mesa.nevoa.on)
	if _cx_mapa.visible != (p.cena.mundo.ligado and not tudo_oculto): _arrumar()
	if _cx_mapa.visible: mapa.queue_redraw()
	if ch != _chave: _chave = ch; _montar()
	for f in _refaz: f.call()

func _montar() -> void:
	for x in corpo.get_children(): corpo.remove_child(x); x.queue_free()
	_refaz.clear(); rol.scroll_vertical = 0
	if not dir.visible: _chave = ""; return
	_tit.text = ABAS.filter(func(x): return x[0] == aba)[0][2]
	match aba:
		"comb": comb.montar(corpo)
		"peca": pn.peca()
		"mesa": pn.mesa()
		"cena": pn.cena()
		"luz": pn.luz()
		"lugares": pn.jogadores()
		"nevoa": pn.nevoa()
		"malha": _m_malha()

func _secao(t: String) -> void: corpo.add_child(HSeparator.new()); corpo.add_child(Tema.rotulo(t, 16, Tema.OURO, "b"))
func _linha(r: String, c: Control) -> void: corpo.add_child(Tema.rotulo(r, 15, Tema.SUAVE)); c.size_flags_horizontal = SIZE_EXPAND_FILL; corpo.add_child(c)
func _lado(r: String, c: Control) -> void:
	var h := HBoxContainer.new(); var a := Tema.rotulo(r, 15, Tema.SUAVE); a.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(a); h.add_child(c); corpo.add_child(h)
func _duo(l: Array) -> void:
	var h := HBoxContainer.new(); corpo.add_child(h)
	for c in l: c.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(c)

func _desliza(r: String, mi: float, ma: float, ps: float, ler: Callable, por: Callable, txt: Callable, solta := false) -> void:
	var g := VBoxContainer.new(); g.add_theme_constant_override("separation", 0); corpo.add_child(g); var h := HBoxContainer.new(); var a := Tema.rotulo(r, 15, Tema.SUAVE); a.size_flags_horizontal = SIZE_EXPAND_FILL; var n := Tema.rotulo("", 15, Tema.TINTA, "b"); h.add_child(a); h.add_child(n); g.add_child(h)
	var s := HSlider.new(); s.min_value = mi; s.max_value = ma; s.step = ps; s.focus_mode = FOCUS_NONE; s.scrollable = false; s.custom_minimum_size.y = 24; g.add_child(s)
	s.drag_started.connect(func(): _mexendo = true; p.doc.comecar(r))
	s.value_changed.connect(func(v):
		if _mexendo and not solta: por.call(v); p.cena.atualizar()
		elif not _mexendo: p.editar(r, func(): por.call(v))
		n.text = txt.call(v))
	s.drag_ended.connect(func(_m):
		if solta: por.call(s.value); p.cena.atualizar()
		_mexendo = false; p.doc.fechar(); atualizar())
	_refaz.append(func(): var v: float = ler.call(); s.set_value_no_signal(v); n.text = txt.call(v))

func _escolhe(r: String, ops: Array, ler: Callable, por: Callable) -> void:
	var o := OptionButton.new(); o.focus_mode = FOCUS_NONE; o.fit_to_longest_item = false; o.add_theme_font_size_override("font_size", 15); o.custom_minimum_size.y = 36
	for x in ops: o.add_item(x[1])
	o.item_selected.connect(func(i): p.editar(r, func(): por.call(ops[i][0])))
	_refaz.append(func(): o.selected = ops.map(func(x): return x[0]).find(ler.call()))
	if r == "Tamanho": var n := Tema.rotulo("", 15, Tema.TINTA, "b"); _lado(r, n); corpo.add_child(o); _refaz.append(func(): n.text = Malha.texto(ler.call()))
	else: _linha(r, o)

func _cor(r: String, ler: Callable, por: Callable) -> Control:
	var c := BotaoCor.new(); c.custom_minimum_size = Vector2(84, 32); c.edit_alpha = false; c.focus_mode = FOCUS_NONE; c.tooltip_text = r
	c.abriu.connect(func(): _mexendo = true; p.doc.comecar(r)); c.color_changed.connect(func(v): por.call(v.to_html(false)); p.cena.atualizar()); c.popup_closed.connect(func(): _mexendo = false; p.doc.fechar(); atualizar())
	_refaz.append(func(): c.color = Color(ler.call())); return c

func _liga(r: String, ler: Callable, f: Callable) -> void: var b := Tema.liga(false, func(_v): f.call()); b.text = r; b.add_theme_font_size_override("font_size", 15); corpo.add_child(b); _refaz.append(func(): b.set_pressed_no_signal(ler.call()))
func _texto(ler: Callable, por: Callable, r: String) -> LineEdit:
	var l := LineEdit.new(); l.max_length = 60
	var ok := func():
		if l.text.strip_edges() != "" and l.text != ler.call(): p.editar(r, func(): por.call(l.text.strip_edges()))
	l.text_submitted.connect(func(_t): l.release_focus()); l.focus_exited.connect(func(): ok.call()); _refaz.append(func(): if not l.has_focus(): l.text = ler.call()); return l

# Régua com número para digitar. Anda em proporção: serve tanto para o minúsculo quanto para o gigante. inteiro > 0 arredonda.
func _medida(r: String, mi: float, ma: float, ler: Callable, por: Callable, sufixo := "", inteiro := 0.0) -> void:
	var g := VBoxContainer.new(); g.add_theme_constant_override("separation", 0); corpo.add_child(g); var h := HBoxContainer.new(); g.add_child(h); var a := Tema.rotulo(r, 15, Tema.SUAVE); a.size_flags_horizontal = SIZE_EXPAND_FILL; a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; a.add_theme_constant_override("line_spacing", -3); h.add_child(a)
	var e := LineEdit.new(); e.custom_minimum_size = Vector2(74, 28); e.alignment = HORIZONTAL_ALIGNMENT_RIGHT; e.max_length = 8; e.add_theme_font_size_override("font_size", 15); e.tooltip_text = "Digite o valor"; h.add_child(e); if sufixo != "": h.add_child(Tema.rotulo(sufixo, 15, Tema.SUAVE))
	var s := HSlider.new(); s.min_value = 0; s.max_value = 1; s.step = 0.001; s.focus_mode = FOCUS_NONE; s.scrollable = false; s.custom_minimum_size.y = 24; g.add_child(s); var raz := log(ma / mi)
	var arr := func(v: float) -> float: v = clampf(v, mi, ma); return roundf(v / inteiro) * inteiro if inteiro > 0 else snappedf(v, 0.1 if v >= 10 else 0.01 if v >= 0.1 else 0.001)
	var txt := func(v: float) -> String: return ("%.3f" % v).rstrip("0").trim_suffix(".").replace(".", ",")
	s.drag_started.connect(func(): _mexendo = true; p.doc.comecar(r))
	s.value_changed.connect(func(x):
		var v: float = arr.call(mi * exp(raz * x))
		if _mexendo: por.call(v); p.cena.atualizar()
		else: p.editar(r, func(): por.call(v))
		e.text = txt.call(v))
	s.drag_ended.connect(func(_m): _mexendo = false; p.doc.fechar(); atualizar())
	e.text_submitted.connect(func(_t): e.release_focus())
	e.focus_exited.connect(func(): var v := e.text.replace(",", ".").to_float(); if e.text.strip_edges() != "" and v > 0 and absf(v - ler.call()) > 0.0005: p.editar(r, func(): por.call(arr.call(v))); atualizar())
	_refaz.append(func(): var v: float = ler.call(); s.set_value_no_signal(log(clampf(v, mi, ma) / mi) / raz); if not e.has_focus(): e.text = txt.call(v))
# Escolha em pílula ligada ao documento; cols quebra em linhas quando não cabe numa só.
func _pilha(r: String, ops: Array, ler: Callable, por: Callable, cols := 99) -> void:
	if r != "": corpo.add_child(Tema.rotulo(r, 15, Tema.SUAVE))
	var ps := []; var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 4); corpo.add_child(v)
	for k in range(0, ops.size(), cols): var x := Tema.pilula(ops.slice(k, k + cols), ler.call(), func(z): p.editar(r if r != "" else "Hora do dia", func(): por.call(z)), 14, 5); v.add_child(x); ps.append(x)
	_refaz.append(func(): for x in ps: Tema.marcar(x, ler.call()))
# Cor que pode não existir ("" = a original).
func _tinta(ler: Callable, por: Callable, padrao := "ffffff") -> Control:
	var h := HBoxContainer.new(); var c := _cor("Cor", func(): return ler.call() if ler.call() != "" else padrao, por); var b := Tema.bt_icone("desfazer", "Voltar à cor original", func(): p.editar("Cor original", func(): por.call("")); atualizar(), 32); h.add_child(b); h.add_child(c); _refaz.append(func(): b.visible = ler.call() != ""); return h
func _duo_de(l: Array) -> HBoxContainer:
	var h := HBoxContainer.new(); for c in l: c.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(c)
	return h
func botao_foto(tx: Texture2D, dica: String, f: Callable, lado := 52) -> Button:
	var b := Tema.bt_icone("mais", dica, f, lado); b.icon = tx; b.expand_icon = true; b.add_theme_constant_override("icon_max_width", lado - 8); for q in ["icon_normal_color", "icon_hover_color", "icon_pressed_color"]: b.add_theme_color_override(q, Color.WHITE)
	for e in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(e, Tema.caixa(Tema.CARTAO if e == "normal" else Tema.SOBRE, 10, Tema.LINHA if e == "normal" else Tema.DESTAQUE2, 3, 3))
	return b
func remontar() -> void: _chave = ""; var r := rol.scroll_vertical; atualizar(); await get_tree().process_frame; rol.scroll_vertical = r

func _m_malha() -> void:
	var g := func() -> Dictionary: return p.doc.mesa.malha
	_escolhe("Forma", [["quadrada", "Quadrados"], ["hexagonal", "Hexágonos"]], func(): return g.call().forma, func(v): g.call().forma = v)
	_liga("Visível", func(): return g.call().visivel, func(): p.fazer("malha")); _liga("Encaixar as peças", func(): return g.call().encaixe, func(): p.fazer("encaixe"))
	_medida("Um quadrado vale", 0.1, 10000, func(): return g.call().valor, func(v): g.call().valor = v, "m"); _escolhe("Diagonal", [["padrao", "Vale 1 quadrado"], ["alternada", "Alterna 1 e 2 quadrados"], ["exata", "Medida exata"]], func(): return g.call().diagonal, func(v): g.call().diagonal = v)
	_secao("Aparência"); _lado("Cor", _cor("Cor da malha", func(): return g.call().cor, func(v): g.call().cor = v))
	_desliza("Opacidade", 0.05, 1, 0.05, func(): return g.call().opacidade, func(v): g.call().opacidade = v, func(v): return "%d%%" % roundi(v * 100))
	_desliza("Espessura", 0.5, 6, 0.5, func(): return g.call().espessura, func(v): g.call().espessura = v, func(v): return ("%.1f" % v).replace(".", ","))
	var met := func(v): return ("%.2f m" % v).replace(".", ",")
	var minha := func(k: String, v): g.call()[k] = v; g.call().usa = "minha"
	_secao("Acertar com o mapa"); if p.doc.mesa.imagem != "": pn.malha_do_desenho("")
	_medida("Lado do quadrado no desenho", 0.1, 100, func(): return g.call().lado, func(v): minha.call("lado", v), "m"); _desliza("Giro", -45, 45, 1, func(): return g.call().giro, func(v): minha.call("giro", v), func(v): return "%d°" % roundi(v))
	_desliza("Mover para o lado", -2.5, 2.5, 0.05, func(): return g.call().dx, func(v): minha.call("dx", v), met); _desliza("Mover para a frente", -2.5, 2.5, 0.05, func(): return g.call().dz, func(v): minha.call("dz", v), met); _desliza("Altura", 0, 15, 0.25, func(): return g.call().altura, func(v): g.call().altura = v, met)
	corpo.add_child(Tema.botao("Voltar ao padrão do D&D", func(): p.editar("Malha padrão", func(): p.doc.mesa.malha = Malha.PADRAO.duplicate()), false, "", "desfazer"))

# ---------------------------------------------------------------- No meio: avisos, ferramenta e câmeras
func _meio() -> void:
	meio.set_anchors_preset(PRESET_FULL_RECT); meio.offset_top = TOPO; meio.offset_bottom = -10; meio.mouse_filter = MOUSE_FILTER_IGNORE; add_child(meio)
	_vao.size_flags_vertical = SIZE_EXPAND_FILL; _vao.mouse_filter = MOUSE_FILTER_IGNORE; meio.add_child(_vao); avisos.set_anchors_preset(PRESET_CENTER_TOP); avisos.grow_horizontal = GROW_DIRECTION_BOTH; avisos.mouse_filter = MOUSE_FILTER_IGNORE; avisos.z_index = 5; _vao.add_child(avisos)
	prog.mouse_filter = MOUSE_FILTER_IGNORE; prog.size_flags_horizontal = SIZE_SHRINK_BEGIN; meio.add_child(prog)
	Tema.placa(barra_uso, 12, 7); barra_uso.size_flags_horizontal = SIZE_SHRINK_CENTER; barra_uso.visible = false; meio.add_child(barra_uso)
	Tema.placa(baixo, 6, 5); baixo.size_flags_horizontal = SIZE_SHRINK_CENTER; meio.add_child(baixo); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 3); baixo.add_child(h)
	for c in [["cima", "cima"], ["isometrica", "isometrica"], ["livre", "livre"], ["ultra", "ultra"], [], ["enquadrar", "escala"], ["acompanhar", "acompanhar"]]:
		if c.is_empty(): h.add_child(VSeparator.new()); continue
		var b := leve(c[1], "%s (%s)" % [Atalhos.PADRAO[c[0]][0], Atalhos.texto(Atalhos.tecla(c[0]))], func(): p.fazer(c[0]); atualizar(), 36); b.toggle_mode = c[0] != "enquadrar"; h.add_child(b); bt_uso[c[0]] = b
	_recolhe(h, "cameras", "camera", "abaixo", "as câmeras")
var _uso_ch := "?"
# A faixa da ferramenta em uso: diz o que fazer e traz as opções dela.
func _uso() -> void:
	var f: String = "colocar" if not p.colocando.is_empty() else p.ferramenta; var ch := "%s%s%s%s%s%s" % [f, p.traco, p.pincel, p.colocando.get("tipo", ""), "", str(p.golpe) + str(p.liquido)]; barra_uso.visible = f != "mover"
	if ch == _uso_ch: return
	_uso_ch = ch
	for x in barra_uso.get_children(): barra_uso.remove_child(x); x.queue_free()
	var h := HFlowContainer.new(); h.alignment = FlowContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("h_separation", 6); h.add_theme_constant_override("v_separation", 6); var fx := HBoxContainer.new(); fx.add_theme_constant_override("separation", 8); barra_uso.add_child(fx); fx.add_child(h); _fecha_uso(fx)
	if f == "nevoa":
		var es: bool = p.pincel.get("escura", false); var fo: String = p.pincel.get("forma", "ret") if p.pincel.area or p.pincel.get("forma", "") == "quad" else "pincel"
		h.add_child(Tema.pilula([[false, "Névoa", "nevoa"], [true, "Escuridão", "olho_nao"]], es, func(k): p.pincel.escura = k; _uso.call_deferred(), 14, 9))
		h.add_child(Tema.pilula([[false, "Escurecer" if es else "Cobrir", "nevoa"], [true, "Clarear" if es else "Revelar", "sol"]], p.pincel.limpa, func(k): p.pincel.limpa = k, 14, 9))
		h.add_child(Tema.pilula([["ret", "Retângulo"], ["circulo", "Círculo"], ["laco", "Contorno"], ["quad", "Quadrado"], ["pincel", "Pincel"]], fo, func(k): p.pincel.area = not k in ["pincel", "quad"]; p.pincel.forma = k; _uso.call_deferred(), 14, 9)); if fo == "pincel": h.add_child(Tema.pilula([[0.7, "Pequeno"], [1.5, "Médio"], [3.5, "Grande"], [8.0, "Enorme"]], p.pincel.raio, func(k): p.pincel.raio = k, 14, 9))
		h.add_child(Tema.bt_icone("sol", "Clarear tudo" if es else "Revelar tudo", func(): pn.tudo(true, es))); h.add_child(Tema.bt_icone("nevoa", "Escurecer tudo" if es else "Cobrir tudo", func(): pn.tudo(false, es))); _largura(h); return
	if f == "tirar": _uso_tirar(h); return
	if f == "construir": construir.barra(h); _largura(h); return
	if f == "estilingue":
		h.add_child(Tema.rotulo("Puxe a peça para trás e solte.", 15, Tema.TINTA)); h.add_child(Tema.pilula([[0.5, "Fraco"], [1.0, "Normal"], [1.7, "Forte"]], p.Dados_cfg("estil_forca"), func(k): Dados.cfg.estil_forca = k; Dados.salvar_cfg(), 14, 9)); h.add_child(Tema.pilula([[0.05, "Rasteiro"], [0.25, "Médio"], [0.8, "Por cima"]], p.Dados_cfg("estil_alto"), func(k): Dados.cfg.estil_alto = k; Dados.salvar_cfg(), 14, 9)); _largura(h); return
	if f == "liquido":
		h.add_child(Tema.pilula(Mancha.TIPOS, "" if p.liquido.apaga else p.liquido.k, func(k): p.liquido.k = k; p.liquido.apaga = false; _uso.call_deferred(), 14, 10)); h.add_child(Tema.pilula([[0.5, "Fino"], [1.0, "1 quadrado"], [2.0, "2"], [4.0, "4"], [8.0, "8"]], p.liquido.raio, func(k): p.liquido.raio = k; _uso.call_deferred(), 14, 9))
		var se := Tema.chave("Secar", func(): p.liquido.apaga = not p.liquido.apaga; _uso(), "Apaga o líquido por onde passar", "borracha"); se.set_pressed_no_signal(p.liquido.apaga); h.add_child(se); _largura(h); return
	if f == "raio":
		for k in range(0, Efeito.GOLPES.size(), 7): h.add_child(Tema.pilula(Efeito.GOLPES.slice(k, k + 7), p.golpe.k, func(z): p.golpe.k = z; _uso.call_deferred(), 14, 10))
		h.add_child(Tema.pilula([[0.5, "Menor"], [1.0, "Normal"], [1.8, "Maior"], [3.5, "Enorme"]], p.golpe.tam, func(k): p.golpe.tam = k, 14, 9)); h.add_child(Tema.rotulo("Clique onde cai.", 15, Tema.TINTA)); _largura(h); return
	if f != "desenhar": var l := Tema.rotulo({"colocar": "Clique para soltar quantas quiser. Q e E giram. Botão direito larga." if p.colocando.get("tipo", "") == "copia" else "Clique na mesa para colocar quantas quiser. Botão direito larga.", "medir": "Arraste na mesa para medir.", "apontar": "Clique na mesa para apontar.", "quadrado": "Arraste de canto a canto de um quadrado do desenho."}.get(f, ""), 16, Tema.TINTA, "b"); h.add_child(l); h.custom_minimum_size.x = l.get_combined_minimum_size().x; return
	for c in CORES_TRACO:
		var b := Button.new(); b.focus_mode = FOCUS_NONE; b.custom_minimum_size = Vector2(32, 32); var on: bool = not p.traco.apaga and p.traco.cor == c
		for e in ["normal", "hover", "pressed"]: var cx := Tema.caixa(Color(c), 16, Tema.OURO if on else Tema.BORDA, 0, 0); cx.set_border_width_all(3 if on else 1); b.add_theme_stylebox_override(e, cx)
		b.pressed.connect(func(): p.traco.cor = c; p.traco.apaga = false; _uso()); h.add_child(b)
	var cp := BotaoCor.new(); cp.custom_minimum_size = Vector2(44, 32); cp.edit_alpha = false; cp.focus_mode = FOCUS_NONE; cp.tooltip_text = "Outra cor"; cp.color = Color(p.traco.cor); cp.color_changed.connect(func(c): p.traco.cor = c.to_html(false); p.traco.apaga = false; _uso_ch = "%s%s%s%s%s%s" % [f, p.traco, p.pincel, "", "", str(p.golpe) + str(p.liquido)]); h.add_child(cp)
	h.add_child(Tema.pilula([["livre", "Livre"], ["linha", "Reta"], ["seta", "Seta"], ["ret", "Retângulo"], ["circulo", "Círculo"], ["contorno", "Fechado"], ["texto", "Texto"]], p.traco.forma, func(k): p.traco.forma = k; p.traco.apaga = false; _uso.call_deferred(), 14, 8))
	if p.traco.forma in ["ret", "circulo", "contorno"]: h.add_child(Tema.pilula([[0.0, "Vazio"], [0.25, "Claro"], [0.6, "Cheio"]], p.traco.cheio, func(k): p.traco.cheio = k, 14, 8))
	if p.traco.forma != "texto": var tj := Tema.chave("Tracejado", func(): p.traco.tr = not p.traco.tr; _uso(), "Linha em pedacinhos", "medir"); tj.set_pressed_no_signal(p.traco.tr); h.add_child(tj)
	h.add_child(Tema.pilula([[0.06, "Fino"], [0.14, "Médio"], [0.32, "Grosso"], [0.7, "Enorme"]], p.traco.larg, func(k): p.traco.larg = k; p.traco.apaga = false; _uso(), 14, 9))
	var ap := Tema.chave("Borracha", func(): p.traco.apaga = not p.traco.apaga; _uso(), "Apaga o risco em que passar", "borracha"); ap.set_pressed_no_signal(p.traco.apaga); h.add_child(ap); h.add_child(Tema.bt_icone("lixo", "Apagar os meus desenhos", func(): p.limpar_riscos())); _largura(h)
# O X de toda faixa de ferramenta: larga o que estiver na mão e volta para a mão.
func _fecha_uso(fx: HBoxContainer) -> void: var b := Tema.bt_icone("fechar", "Fechar (Esc)", largar_ferramenta, 32); b.name = "fechar_uso"; b.size_flags_vertical = SIZE_SHRINK_CENTER; fx.add_child(b)
func largar_ferramenta() -> void: p.usar_ferramenta("mover")
# Tirar coisas do mundo: uma por vez, ou tudo dentro de um círculo.
func _uso_tirar(h: HFlowContainer) -> void:
	h.add_child(Tema.pilula([[0.0, "Um por vez"], [3.0, "Pequeno"], [8.0, "Médio"], [20.0, "Grande"]], p.borracha, func(k): p.borracha = k; sobre.queue_redraw(), 14, 9)); h.add_child(Tema.rotulo("Clique para tirar. No telhado, clique de novo para devolver.", 15, Tema.TINTA)); _largura(h)
func _lados() -> Vector2: return Vector2(18 + TRI + (LESQ + 8 if esq.visible else 0), 18 + TRI + (LDIR + 8 if dir.visible else 0))
func _cabe() -> float: return size.x - _lados().x - _lados().y
func _largura(f: HFlowContainer) -> void:
	var t := 0.0; var s := f.get_theme_constant("h_separation")
	for c in f.get_children(): t += c.get_combined_minimum_size().x + s
	f.custom_minimum_size.x = minf(t, _cabe() - 66)
func _arrumar() -> void:
	marca.visible = _ver("nome"); _sombra.visible = marca.visible; topo.visible = not tudo_oculto; tri.visible = _ver("ferramentas"); rail.visible = _ver("abas"); baixo.visible = _ver("cameras"); var jg: bool = p.rede.sou_jogador(); rolagens.visible = _ver("dados") and (not jg or p.rede.tenho("dados") or p.cena.mesinhas.eu == "cinza"); esq.visible = not tudo_oculto and Dados.cfg.gaveta and p.rede.tenho("por"); dir.visible = not tudo_oculto and painel and _aba_ok(aba); b_olho.visible = tudo_oculto
	for k in ["mesas", "desfazer", "refazer", "salvar", "guia"]: bt_topo[k].visible = not jg and not recolhido("topo")
	for k in ["biblioteca", "token"]: bt_topo[k].visible = p.rede.tenho("por") and not recolhido("topo")
	bt_topo.voltar.visible = jg and not recolhido("topo")
	for k in {"liquido": "por", "tirar": "construir", "nevoa": "nevoa", "malha": "mesa", "ima": "mesa", "desenhar": "desenhar"}: bt_tri[k].visible = p.rede.tenho({"liquido": "por", "tirar": "construir", "nevoa": "nevoa", "malha": "mesa", "ima": "mesa", "desenhar": "desenhar"}[k]) and not recolhido("ferramentas")
	if not recolhido("abas"): for k in bt_rail: bt_rail[k].visible = _aba_ok(k)
	var largo: bool = size.x >= 1560 and not recolhido("topo")
	for x in _textos: x[0].text = x[1] if largo else ""; x[0].icon_alignment = HORIZONTAL_ALIGNMENT_LEFT if largo else HORIZONTAL_ALIGNMENT_CENTER
	b_nome.clip_text = true; b_nome.custom_minimum_size.x = minf(Tema.fonte("b").get_string_size(p.doc.mesa.nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 4, maxf(120, size.x / 2 - topo.get_combined_minimum_size().x / 2 - 130))
	var mp: bool = p.cena.mundo.ligado and not tudo_oculto; _cx_mapa.visible = mp; pessoas.visible = _ver("pessoas"); pessoas.offset_top = Minimapa.lado() + 28.0 if mp else 14.0; pessoas.reset_size(); var desce := float(Minimapa.lado() + 20) if mp else 0.0; if pessoas.visible: desce = pessoas.offset_top + pessoas.get_combined_minimum_size().y if mp or pessoas.get_combined_minimum_size().y > 56.0 else 0.0
	dir.offset_top = maxf(TOPO, desce + 10.0); rail.offset_top = desce * 0.5; rail.offset_bottom = desce * 0.5; b_olho.offset_top = 10; if mp: topo.offset_left = minf(0.0, size.x / 2 - 230 - topo.get_combined_minimum_size().x / 2 - 10) * 2.0; topo.offset_right = topo.offset_left
	if not mp: topo.offset_left = 0; topo.offset_right = 0
	meio.offset_left = _lados().x; meio.offset_right = -_lados().y; _uso_ch = "?"
	if p.ui == self: _uso()

func _desenhar() -> void:
	comb.desenhar(sobre); p.mao.desenhar(sobre)
	if Dados.cfg.marcas_tela:
		for m in p.doc.mesa.marcas:
			var w := Vector3(m.x, p.cena.solo(m.x, m.z) + 0.1, m.z); var k: Camera3D = p.cam.cam; if k.is_position_behind(w): continue
			var o := k.unproject_position(w); if Rect2(-40, -10, size.x + 80, size.y + 60).has_point(o): Mapa.marca(sobre, o, m, 13.0); Mapa.escrito(sobre, m.nome, o + Vector2(0, 17), 15, Color(m.cor).lightened(0.25))
	if Dados.cfg.mostra_fps: Mapa.escrito(sobre, "%d quadros por segundo, %s ms%s" % [p._qps, str(snappedf(p._custo, 0.1)).replace(".", ","), "" if p._escala > 0.99 else ", nitidez %d%%" % roundi(p._escala * 100)], Vector2(14, size.y - 12), 14, Color.WHITE, false)
	_desenhar_vista()
	if p.ferramenta == "nevoa" and p.pincel.area: _desenhar_faixa()
	elif p.ferramenta == "liquido" and not em_cima(): var pl = p.lugar(get_viewport().get_mouse_position(), []); if pl != null: _circulo(p.cena.no_chao(pl), p.liquido.raio * 0.75, Tema.OURO_M)
	elif p.ferramenta == "nevoa" and not em_cima(): var pt = p.no_plano(get_viewport().get_mouse_position()); if pt != null: _circulo(p.cena.no_chao(pt), p.pincel.raio * float(p.doc.mesa.malha.lado), Tema.OURO_M if p.pincel.limpa else Color("b8bccb"))
	if p.ferramenta == "tirar" and not em_cima(): _desenhar_tirar()
	if p.ferramenta == "construir": construir.desenhar(sobre)
	if p.gesto == "caixa" and p.g_andou: var r := Rect2(p.g_ini, get_viewport().get_mouse_position() - p.g_ini).abs(); sobre.draw_rect(r, Color(Tema.DESTAQUE2, 0.18)); sobre.draw_rect(r, Tema.OURO_M, false, 2)
	var a = null; var b = null; var t := ""
	if p.gesto == "mover" and p.g_andou and p.doc.pecas.has(p.g_lider): var q: Dictionary = p.doc.pecas[p.g_lider]; a = p.g_origem[p.g_lider]; b = Vector3(q.x, q.y, q.z)
	elif p.regua.size() == 2 and p.ferramenta == "estilingue": _mira(p.regua[0], p.regua[1]); return
	elif p.regua.size() == 2 and p.ferramenta == "quadrado": _quadrado(p.regua[0], p.regua[1]); return
	elif p.regua.size() == 2 and p.ferramenta == "medir": a = p.regua[0]; b = p.regua[1]
	if a == null or a.distance_to(b) < 0.05: return
	var mh: Malha = p.doc.malha_em(b); var mt := mh.metros(a, b); t = Malha.texto(mt / 1.5, mh.valor); var passou := false
	if p.gesto == "mover" and p.combate.na_vez(p.g_lider):
		var r: float = p.combate.resta(p.g_lider); passou = mt > r + 0.01; t += (". Passa do que resta: %s" if passou else ". Resta de %s") % Malha.texto(r / 1.5)
	var cor := Color("ff6a5c") if passou else Tema.OURO_M; var c: Camera3D = p.cam.cam
	a = p.cena.no_chao(a); b = p.cena.no_chao(b); if c.is_position_behind(a) or c.is_position_behind(b): return
	var pa := c.unproject_position(a + Vector3.UP * 0.05); var pb := c.unproject_position(b + Vector3.UP * 0.05)
	sobre.draw_line(pa, pb, Color(0, 0, 0, 0.7), 6, true); sobre.draw_line(pa, pb, cor, 3, true); sobre.draw_circle(pa, 6, cor); var f := Tema.fonte("b"); var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x; var o := pb + Vector2(-w / 2, 46)
	sobre.draw_style_box(Tema.caixa(Color("151518f2"), 10, cor), Rect2(o - Vector2(14, 24), Vector2(w + 28, 36))); sobre.draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("f3f3f5"))

# O estilingue: o elástico até o mouse, e a seta para onde a peça vai. Quanto mais puxa, mais forte.
func _mira(a: Vector3, b: Vector3) -> void:
	var c: Camera3D = p.cam.cam; var f := clampf((a - b).length() / 10.0, 0.0, 1.0); var o: Vector3 = p.cena.no_chao(a) + Vector3(0, 0.15, 0); var t: Vector3 = p.cena.no_chao(b) + Vector3(0, 0.15, 0); var v := Vector3(a.x - b.x, 0, a.z - b.z); if v.length() < 0.3: return
	var z := o + v.normalized() * (1.5 + f * 9.0); if c.is_position_behind(o) or c.is_position_behind(t) or c.is_position_behind(z): return
	var pa := c.unproject_position(o); var pb := c.unproject_position(t); var pz := c.unproject_position(z); var cor := Color("ffd25a").lerp(Color("ff5a3c"), f); sobre.draw_line(pa, pb, Color(0, 0, 0, 0.55), 6, true); sobre.draw_line(pa, pb, Color(1, 1, 1, 0.75), 2.5, true); sobre.draw_circle(pb, 7, Color(1, 1, 1, 0.9))
	var d := (pz - pa).normalized(); var n := d.orthogonal(); sobre.draw_line(pa, pz, Color(0, 0, 0, 0.6), 9, true); sobre.draw_line(pa, pz, cor, 5, true); sobre.draw_colored_polygon(PackedVector2Array([pz + d * 20, pz + n * 11, pz - n * 11]), cor); Mapa.escrito(sobre, "%d%%" % roundi(f * 100), pb + Vector2(0, 26), 15, cor)
func _quadrado(a: Vector3, b: Vector3) -> void:
	var c: Camera3D = p.cam.cam; var l := PackedVector2Array(); for v in [a, Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), Vector3(a.x, a.y, b.z), a]: var w: Vector3 = p.cena.no_chao(v); if c.is_position_behind(w): return
	else: l.append(c.unproject_position(w))
	sobre.draw_polyline(l, Color(0, 0, 0, 0.6), 5, true); sobre.draw_polyline(l, Tema.OURO_M, 2.5, true)
func _desenhar_faixa() -> void:
	var b = p.no_plano(get_viewport().get_mouse_position()); if b == null or p._canto_n == null: return
	var c: Camera3D = p.cam.cam; var l := PackedVector2Array(); var q: PackedVector2Array = p.forma_n(b); var cor: Color = Tema.OURO_M if p.pincel.limpa else Color("7a6cff") if p.pincel.get("escura", false) else Color("b8bccb"); var fim := q.size(); var ps := 8 if fim <= 4 else 1
	for k in fim: for t in ps: var v := q[k].lerp(q[(k + 1) % fim], float(t) / ps); var w: Vector3 = p.cena.no_chao(Vector3(v.x, 0, v.y)); if c.is_position_behind(w): return
	else: l.append(c.unproject_position(w))
	if l.size() < 3: return
	if Geometry2D.triangulate_polygon(l).size() > 0: sobre.draw_colored_polygon(l, Color(cor, 0.16))
	l.append(l[0]); sobre.draw_polyline(l, Color(0, 0, 0, 0.6), 5, true); sobre.draw_polyline(l, cor, 2.5, true)
	var tx: String = p.medida_n(b); var y := 30; for t in tx.split("\n", false): Mapa.escrito(sobre, t, get_viewport().get_mouse_position() + Vector2(0, y), 17, Color.WHITE); y += 22
# Até onde a peça escolhida revela a névoa, contando as paredes.
func _desenhar_vista() -> void:
	if not p.doc.mesa.nevoa.on or p.sel.size() > 6: return
	for id in p.sel:
		if not p.doc.pecas.has(id): continue
		var o: Array = p.cena.olho_de(id, p.doc.pecas[id], true); if o.is_empty(): continue
		var v: PackedVector2Array = p.cena.nevoa.vista(o, p.cena.muros_v); var l := PackedVector2Array(); var c: Camera3D = p.cam.cam; var ok := true; var ps := maxi(1, v.size() / 120)
		for k in range(0, v.size(), ps): var w: Vector3 = p.cena.no_chao(Vector3(v[k].x, 0, v[k].y)) + Vector3(0, 0.03, 0); ok = ok and not c.is_position_behind(w); if ok: l.append(c.unproject_position(w))
		if not ok or l.size() < 3: continue
		l.append(l[0]); sobre.draw_polyline(l, Color(0, 0, 0, 0.45), 4, true); sobre.draw_polyline(l, Color("8fd0ff"), 2, true)
func _desenhar_tirar() -> void:
	var m := get_viewport().get_mouse_position()
	if p.borracha > 0.0: var pt = p.no_plano(m); if pt != null: _circulo(p.cena.no_chao(pt), p.borracha, Color("ff6a5c")); return
	var a: Dictionary = p.alvo_mundo; if a.is_empty(): return
	_circulo(Vector3(a.x, a.y + 0.1, a.z), maxf(0.7, a.r), Color("ff6a5c")); _circulo(Vector3(a.x, a.y + a.h, a.z), maxf(0.7, a.r) * (0.5 if a.t == "obj" else 1.0), Color("ff6a5c"))
func _circulo(v: Vector3, r: float, cor: Color, deita := false) -> void:      # deita: acompanha o terreno
	var c: Camera3D = p.cam.cam; var l := PackedVector2Array()
	for k in 49:
		var w := v + Vector3(cos(TAU * k / 48), 0, sin(TAU * k / 48)) * r
		if deita: w.y = p.cena.solo(w.x, w.z) + 0.2
		if c.is_position_behind(w): return
		l.append(c.unproject_position(w))
	sobre.draw_polyline(l, Color(0, 0, 0, 0.6), 5, true); sobre.draw_polyline(l, cor, 2.5, true)
# A parte da tela sem nenhum painel por cima.
func livre_de_paineis() -> Rect2:
	var l := _lados(); var r := maxf(l.y, Minimapa.lado() + 24.0) if _cx_mapa.visible else l.y
	return Rect2(l.x, TOPO, maxf(200, size.x - l.x - r), size.y - TOPO - (70 if baixo.visible else 10) - (52 if barra_uso.visible else 0))

# ---------------------------------------------------------------- Cor da peça, ao lado do mouse
var _flut := PanelContainer.new(); var _flut_ids := []
func fechar_cor() -> bool:
	if not _flut.visible: return false
	_flut.visible = false; for x in _flut.get_children(): _flut.remove_child(x); x.queue_free()
	_mexendo = false; p.doc.fechar(); atualizar(); return true
func cor_da_peca(onde: Vector2, parte := "") -> void:
	fechar_cor(); _flut_ids = p.livres(); if _flut_ids.is_empty(): aviso("A peça está bloqueada."); return
	var q: Dictionary = p.doc.pecas[_flut_ids[0]]; var i := PecaCena.info(q.item) if q.item != "" else {}; var ops := []; var pin: bool = Prontos.e(q.item) and q.tipo == "modelo" and i.get("cor") is bool and i.cor and q.base == ""
	if pin: ops = [["cor", "Peça"]]
	else:
		if q.tipo == "ficha" or q.base != "" and q.base != "sem" or q.tipo == "token" and i.get("formato", "figura") == "figura" and q.base == "" and not i.get("base_forma", "redonda") in ["sem", "nenhuma"]: ops.append(["cor", "Base"])
		ops.append(["tinta", "Figura" if q.tipo != "mapa" else "Imagem"])
	if PecaCena.luz_de(q).on: ops.append(["luz", "Luz"])
	if parte == "": parte = ops[0][0]
	var ler := func() -> String: var z: Dictionary = p.doc.pecas.get(_flut_ids[0], q); return PecaCena.luz_de(z).cor if parte == "luz" else z[parte] if z[parte] != "" else "ffffff"
	var por := func(c: String):
		for id in _flut_ids:
			if not p.doc.pecas.has(id): continue
			var z: Dictionary = p.doc.pecas[id]
			if parte == "luz": z.luz = z.luz.merged({"cor": c}, true)
			else: z[parte] = c
	var usa := func(c: String): por.call(c); p.cena.atualizar()
	p.doc.comecar("Cor da peça"); _mexendo = true; if _flut.get_parent() == null: add_child(_flut)
	_flut.visible = true; Tema.placa(_flut, 12, 10); _flut.add_theme_stylebox_override("panel", Tema.caixa(Tema.JANELA, 14, Tema.BORDA, 12, 10)); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); _flut.add_child(v); var h := HBoxContainer.new(); v.add_child(h); var t := Tema.rotulo("Cor", 17, Tema.TINTA, "b"); t.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(t)
	if ops.size() > 1: h.add_child(Tema.pilula(ops, parte, func(k): cor_da_peca.call_deferred(onde, k), 14, 9))
	if parte == "tinta": h.add_child(Tema.bt_icone("desfazer", "Voltar à cor original", func(): usa.call(""); fechar_cor(), 30))
	h.add_child(Tema.bt_icone("fechar", "Fechar (Esc)", func(): fechar_cor(), 30)); var cp := Paleta.new(); cp.comecar(Color(ler.call())); cp.mudou.connect(func(c): usa.call(c.to_html(false))); cp.tree_exiting.connect(cp.guardar); v.add_child(cp)
	_flut.reset_size(); await get_tree().process_frame; _flut.reset_size(); _flut.position = (onde + Vector2(18, -60)).clamp(Vector2(TRI + 24, TOPO), (size - _flut.size - Vector2(TRI + 24, 12)).max(Vector2(TRI + 24, TOPO)))

# ---------------------------------------------------------------- Cortina: a entrada do tabuleiro, da mesma cor com que o Guia se apaga
func cortina() -> void:
	var c := ColorRect.new(); c.color = Color("0e0e11"); c.set_anchors_preset(PRESET_FULL_RECT); c.z_index = 100; c.mouse_filter = MOUSE_FILTER_STOP; add_child(c); var m := CenterContainer.new(); m.set_anchors_preset(PRESET_FULL_RECT); c.add_child(m); var t := Tema.dourado("Modo Tabuleiro", 54); t.material.set_shader_parameter("claro", 0.0); m.add_child(t); t.modulate.a = 0.0
	var w := create_tween(); w.tween_property(t, "modulate:a", 1.0, 0.25); var ini := Time.get_ticks_msec()
	while Time.get_ticks_msec() - ini < 500 or not p.cena.cenario.pronto() and Time.get_ticks_msec() - ini < 9000: await get_tree().process_frame
	for k in 3: await get_tree().process_frame
	if Dados.cfg.parado: c.queue_free(); return
	c.mouse_filter = MOUSE_FILTER_IGNORE; w = create_tween(); w.tween_property(c, "modulate:a", 0.0, 0.45); w.tween_callback(c.queue_free)

# ---------------------------------------------------------------- Avisos e andamento
func aviso(t: String, demora := false) -> void:
	for x in avisos.get_children():
		if x.get_meta("t") == t: avisos.remove_child(x); x.queue_free()
	var c := PanelContainer.new(); c.set_meta("t", t); c.add_theme_stylebox_override("panel", Tema.caixa(Tema.JANELA, 18, Tema.OURO if demora else Tema.BORDA, 16, 8)); c.mouse_filter = MOUSE_FILTER_IGNORE; c.size_flags_horizontal = SIZE_SHRINK_CENTER
	var l := Tema.rotulo(t, 16); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.mouse_filter = MOUSE_FILTER_IGNORE; var mx := maxf(260, minf(560, _cabe() - 40))
	if Tema.fonte("r").get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > mx: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = mx
	c.add_child(l); avisos.add_child(c)
	while avisos.get_child_count() > 4: var v := avisos.get_child(0); avisos.remove_child(v); v.queue_free()
	get_tree().create_timer(8.0 if demora else 2.6).timeout.connect(_tirar.bind(c.get_instance_id()))
func _tirar(id: int) -> void:
	if is_instance_id_valid(id): instance_from_id(id).queue_free()

const FASES := {"esperando": "esperando a vez", "lendo": "lendo o arquivo", "convertendo": "convertendo", "preparando": "criando as versões leves"}
func andamento() -> void:
	for x in prog.get_children(): prog.remove_child(x); x.queue_free()
	var l: Array = ([p.imp.atual] if not p.imp.atual.is_empty() else []) + p.imp.fila; var n := 0
	for i in l:
		if n == 3: break
		var c := Tema.placa(PanelContainer.new(), 12, 7, 10); c.mouse_filter = MOUSE_FILTER_IGNORE; c.add_child(Tema.rotulo("%s: %s" % [str(i.nome).replace("_", " ").left(34), FASES.get(i.fase, i.fase)], 15)); prog.add_child(c); n += 1
	if p.rede.sou_jogador() and p.rede.baixando() != "": var c := Tema.placa(PanelContainer.new(), 12, 7, 10); c.mouse_filter = MOUSE_FILTER_IGNORE; c.add_child(Tema.rotulo(p.rede.baixando(), 15)); prog.add_child(c)
	if l.size() > 3: prog.add_child(Tema.rotulo("Mais %d na fila" % (l.size() - 3), 15))

# O que se repete (aumentar, girar, subir) não fecha o menu: dá para clicar várias vezes seguidas.
const FICA := ["girar_esq", "girar_dir", "maior", "menor", "subir", "descer", "levantar"]
func _ctx_foi(i: int) -> void:
	if i < 0 or i >= _ctx_ac.size(): return
	var f: Callable = _ctx_ac[i]; if not _ctx_fica[i]: _ctx.hide()
	f.call()
# l: [texto, ação, ícone, atalho]. Com uma lista no lugar da ação, abre para o lado. Um "sim" ou "não" no quinto lugar mostra se está ligado.
func _abrir_menu(l: Array, onde: Vector2) -> void:
	_ctx.clear(true); _ctx_ac = []; _ctx_fica = []; _enche(_ctx, l)
	_ctx.reset_size(); _ctx.position = Vector2i(onde * get_window().content_scale_factor) + (Vector2i.ZERO if get_viewport().gui_embed_subwindows else get_window().position); _ctx.popup()
func _enche(pm: PopupMenu, l: Array) -> void:
	for x in l:
		_ctx_fica.append(x.size() > 3 and x[3] in FICA); if x.is_empty(): pm.add_separator("", 900); _ctx_ac.append(func(): pass); continue
		if x[1] == null: pm.add_separator(x[0], 900); _ctx_ac.append(func(): pass); continue
		var n := pm.item_count
		if x[1] is Array:
			_ctx_ac.append(func(): pass); var f := PopupMenu.new(); f.theme = theme; f.hide_on_item_selection = false; f.id_pressed.connect(_ctx_foi); _enche(f, x[1]); pm.add_submenu_node_item(x[0], f, 90000 + _ctx_ac.size())
		else: pm.add_item(x[0], _ctx_ac.size()); _ctx_ac.append(x[1])
		if x.size() > 2 and x[2] != "": pm.set_item_icon(n, Icones.textura(x[2])); pm.set_item_icon_modulate(n, Tema.le(Color("ff6a5c"), Tema.JANELA) if x[2] == "lixo" else Tema.TINTA)
		if x.size() > 3 and x[3] != "": pm.set_item_accelerator(n, OS.find_keycode_from_string(Atalhos.tecla(x[3])))
		if x.size() > 4: pm.set_item_as_checkable(n, true); pm.set_item_checked(n, x[4])

func menu(m: Vector2, id: String) -> void:
	var a := func(n: String, ic: String, t := "") -> Array: return [t if t != "" else Atalhos.PADRAO[n][0], func(): p.fazer(n), ic, n]
	if p.rede.sou_jogador(): _menu_joga(m, id, a); return
	var po: Dictionary = p.porta_em(m); var mp: Array = p.menu_da_porta(po) if not po.is_empty() else []
	if id == "" or p.sel.is_empty():
		var l := [a.call("tudo", "certo"), a.call("enquadrar", "escala"), [], ["Mudar a mesa", func(): ir("mesa"), "mesa"], ["Cenário", func(): ir("cena"), "imagem"], ["Luz e efeitos", func(): ir("luz"), "sol"], [], ["Importar arquivos", _escolher_arquivos, "importar"], ["Criar token", func(): jan.criador(), "token"]]; var pt = p.lugar(m, [])
		var am: Dictionary = p.no_mundo(m) if p.cena.mundo.ligado else {}; if not am.is_empty(): p._contornar(p.forma_do_mundo(am))      # a linha mostra em que coisa do cenário se clicou
		if am.get("t", "") == "casa": l = [["Construção", null], ["Fechar a construção" if not am.fechado else "Tirar o telhado", func(): p.telhado(am), "partes"]] + ([["Andares à vista", p.menu_dos_andares({"casa": am.ch, "an": int(am.an), "corte": int(am.corte)}), "partes"]] if int(am.get("an", 1)) > 1 else []) + [[]] + l
		elif not am.is_empty(): l.push_front([]); l.push_front(["Pegar: vira peça da mesa", func(): p.pegar_do_mundo(am), "mao"]); l.push_front(["Tirar daqui", func(): p.tirar_do_mundo([[am.x, am.z, 0.35]]), "lixo"])
		if p.cena.mundo.ligado and pt != null: l.push_front(["Limpar tudo em volta", func(): p.tirar_do_mundo([[pt.x, pt.z, 6.0]]), "borracha"])
		if p.cena.mundo.ligado and pt != null and p.ha_tirados(pt): l.push_front(["Devolver o que foi tirado aqui", func(): p.devolver_ao_mundo(pt), "desfazer"])
		if not p.copiadas.is_empty(): l.push_front(["Colar aqui", func(): p.colar(pt if pt != null else Vector3.INF), "colar"])
		if pt != null and construir.escava(): l.push_front(["Voltar a ver por fora" if p.cena.mundo.corte.z > 0.0 else "Ver o morro por dentro", func(): p.por_dentro(pt), "olho"])
		if pt != null: l.push_front(["Apontar aqui", func(): p.mao.apontar(p.cena.no_chao(pt)), "apontar"])
		_abrir_menu(mp + l, m); return
	var q: Dictionary = p.doc.pecas[id]; var um: bool = p.sel.size() == 1; var mapa: bool = q.tipo == "mapa"; var junto: bool = q.grupo != ""; var l := [[(q.nome.left(40) if q.nome != "" else "Peça") + (" (%d ligadas)" % p.sel.size() if junto and not um else "") if um or junto else "%d peças" % p.sel.size(), null]]
	if p.liga.on and not mapa and um:
		if q.vinculo.is_empty(): l.append(["Ligar a uma ficha", func(): jan.fichas("Ligar \"%s\" a uma ficha" % q.nome, func(v, n, t, _ft): p.combate.ligar([id], v, n, t)), "link"])
		elif p.combate.uid_de(id) == "": l.append(["Entrar no combate", func(): p.combate.entrar([id]), "espada"])
		else: l.append(["Ver no combate", func(): ir("comb"), "espada"])
	l += _menu_peca(m, id, a)
	if not mapa: l.append(["Jogador", p.doc.mesa.lugares.lista.map(func(x): return [x.nome, func(): p.cada("Dar a peça", func(z): z.lugar = x.id), "", "", q.lugar == x.id]) + [["Ninguém", func(): p.cada("Tirar do jogador", func(z): z.lugar = ""), "", "", q.lugar == ""]] if not p.doc.mesa.lugares.lista.is_empty() else [["Criar lugares de jogadores", func(): ir("jog"), "grupo"]], "grupo"])
	l += [["Ver", [["Mostrar o nome", func(): var v: bool = not q.mostra_nome; p.cada("Nome na mesa", func(x): x.mostra_nome = v), "", "", q.mostra_nome], ["Aparece mesmo na névoa", func(): var v: bool = not q.isenta; p.cada("Aparecer na névoa", func(x): x.isenta = v), "", "", q.isenta], ["Olho que revela a névoa", ([["Não revela", func(): p.cada("Olho da névoa", func(x): x.revela = 0.0), "", "", q.revela <= 0.0]] + [3, 6, 12, 18, 24].map(func(k): return [Malha.texto(float(k)), func(): p.cada("Olho da névoa", func(x): x.revela = float(k)), "", "", q.revela == k]) + [[], ["A névoa volta quando ele sai", func(): var v: bool = not q.olho_so; p.cada("Olho da névoa", func(x): x.olho_so = v), "", "", q.olho_so], ["Vê através das paredes", func(): var v: bool = not q.olho_passa; p.cada("Olho da névoa", func(x): x.olho_passa = v), "", "", q.olho_passa], ["Só para a frente", func(): var v: float = 0.0 if q.abre > 0.0 else 90.0; p.cada("Olho da névoa", func(x): x.abre = v), "", "", q.abre > 0.0]])], ["Tapa a visão", func(): var v: bool = not q.barra; p.cada("Tapar a visão", func(x): x.barra = v), "", "", q.barra], ["Acesa", func(): var v: bool = not PecaCena.luz_de(q).on; p.cada("Luz", func(x): x.luz = x.luz.merged({"on": v}, true)), "", "", PecaCena.luz_de(q).on], [], a.call("focar", "olho"), a.call("acompanhar", "acompanhar")], "olho"]]
	l += [[], a.call("duplicar", "duplicar"), a.call("copiar", "copiar"), ["Guardar na biblioteca", func(): pedir_texto("Guardar na biblioteca", q.nome, func(t): p.guardar_conjunto(t)), "guardar"], [], a.call("bloquear", "destrancar" if q.bloqueada else "trancar", "Soltar" if q.bloqueada else "Bloquear"), a.call("ocultar", "olho" if q.oculta else "olho_nao", "Mostrar" if q.oculta else "Ocultar"), ["Todas as propriedades", func(): ir("peca"), "partes"]]
	l += [[], [("Devolver ao cenário" if not q.do_mundo.is_empty() else Atalhos.PADRAO.excluir[0]), func(): p.fazer("excluir"), "lixo", "excluir"]]; _abrir_menu(mp + l, m)
# O que o Mestre e quem é dono da peça mudam ali mesmo, sem abrir outra janela.
func _menu_peca(m: Vector2, id: String, a: Callable) -> Array:
	var q: Dictionary = p.doc.pecas[id]; var mapa: bool = q.tipo == "mapa"; var um: bool = p.sel.size() == 1; var l := [["Renomear", func(): renomear(m, id), "nota"], ["Cor", func(): cor_da_peca(m), "cor"]]
	var tam := TAMANHOS.map(func(x): return [x[1], func(): p.cada_livre("Tamanho", func(z): z.tamanho = x[0]), "", "", absf(q.tamanho - x[0]) < 0.01]) if not mapa else []
	l.append(["Tamanho e giro", tam + ([[]] if not mapa else []) + [a.call("maior", "mais"), a.call("menor", "menos"), ["Escala normal", func(): p.cada_livre("Escala normal", func(z): z.escala = 1.0; z.figura = 1.0), "escala"], [], a.call("girar_esq", "girar_esq"), a.call("girar_dir", "girar_dir")] + ([a.call("levantar", "virar")] if q.tipo == "modelo" else []) + [[], a.call("subir", "acima"), a.call("descer", "abaixo"), ["Encostar no chão", func(): p.cada_livre("No chão", func(z): z.y = 0.0; z.voa = 0.0), "apoiar"]], "escala"])
	if not q.tomba.is_empty(): l.append(a.call("em_pe", "acima"))
	var tp: Array = Montar.trocas_de(q.item) if um else []; if not tp.is_empty(): l.append(["Tipo de parede", tp.map(func(x): return [x[1], func(): p.trocar_parede(x[0]), "", "", q.item == x[0]]), "partes"])
	var na: int = Prontos.andares(q.item) if um and q.tipo == "modelo" and Prontos.e(q.item) else 0
	if na > 0: l.append(["Andares à vista", p.menu_dos_andares({"peca": id, "an": na, "corte": int(q.corte)}), "partes"])
	elif not mapa and p.cena.nos.has(id): var ca := Andares.aqui(p, p.cena.nos[id].global_position); if not ca.is_empty() and ca.an > 1: l.append(["Andar: %dº de %d" % [Andares.em_que(ca, p.cena.nos[id].global_position) + 1, ca.an], [a.call("andar_mais", "acima"), a.call("andar_menos", "abaixo")] + ([[]] + p.menu_dos_andares(ca) if not p.rede.sou_jogador() else []), "partes"])
	if not mapa: l.append(["Voo", [["Voar" if q.voa <= 0.0 else "Pousar", func(): p.fazer("voar"), "", "voar", q.voa > 0.0], []] + [1, 2, 4, 6, 10, 20].map(func(k): return [Malha.texto(float(k)), func(): p.voar(k * 1.5), "", "", absf(q.voa - k * 1.5) < 0.1]), "acima"])
	l.append(["Movimento", [["Segue a malha", func(): var v: bool = not q.livre; p.cada("Seguir a malha", func(z): z.livre = v), "", "", not q.livre], ["Todas encaixam na malha", func(): p.fazer("encaixe"), "", "encaixe", p.doc.mesa.malha.encaixe], [], ["Lançar com o estilingue", func(): p.fazer("estilingue"), "", "estilingue"]], "ima"])
	if um or q.grupo != "":
		var e: Array = range(q.estados.size()).map(func(k): return [str(q.estados[k].get("n", "")).left(30) if str(q.estados[k].get("n", "")) != "" else "Aparência %d" % (k + 1), func(): p.trocar_estado(k), "", "", k == int(q.estado)])
		if not e.is_empty(): e.append([])
		e.append(["Nova aparência", func(): pegar_da_biblioteca("Clique no objeto que será a nova aparência.", func(i, t): p.novo_estado(id, i, t)), "mais"])
		if not q.estados.is_empty(): e += [["Efeito da troca", Estados.TROCAS.map(func(x): return [x[1], func(): p.cada("Efeito da troca", func(z): z.muda = x[0]), "", "", q.muda == x[0]]), "sol"], ["Tirar esta aparência", func(): p.editar("Tirar a aparência", func(): Estados.tirar(p.doc.pecas[id], int(p.doc.pecas[id].estado))), "lixo"], ["Separar em peças", func(): p.separar_estados(id), "partes"]]
		l.append(["Estados", e, "virar"])
	if p.sel.size() > 1 and q.grupo == "": l += [a.call("agrupar", "link"), ["Juntar como estados de uma só", func(): p.juntar_estados(), "virar"]]
	if q.grupo != "": l.append(a.call("desagrupar", "link"))
	return l
# O nome se muda num campo pequeno, ali onde está a peça.
func renomear(m: Vector2, id: String) -> void:
	fechar_cor(); var pp := PopupPanel.new(); pp.theme = theme; var e := LineEdit.new(); e.text = p.doc.pecas[id].nome; e.max_length = 60; e.custom_minimum_size.x = 260; e.placeholder_text = "Nome"; pp.add_child(e); add_child(pp)
	e.text_submitted.connect(func(t: String): var n := t.strip_edges(); pp.hide(); if n != "" and p.doc.pecas.has(id): p.editar("Renomear", func(): p.doc.pecas[id].nome = n))
	pp.popup_hide.connect(pp.queue_free); pp.position = Vector2i(m * get_window().content_scale_factor) + (Vector2i.ZERO if get_viewport().gui_embed_subwindows else get_window().position); pp.reset_size(); pp.popup(); e.grab_focus(); e.select_all()

func _menu_joga(m: Vector2, id: String, a: Callable) -> void:
	var pt = p.lugar(m, []); var meu: bool = id != "" and p.doc.pecas.has(id) and (p.doc.pecas[id].lugar == p.rede.lugar and p.rede.tenho("editar") or p.rede.tenho("editar_todas")); var l := [["Apontar aqui", func(): p.mao.apontar(p.cena.no_chao(pt)), "apontar"]] if pt != null else []; l.append(a.call("enquadrar", "escala"))
	if id != "" and p.doc.pecas.has(id): var q: Dictionary = p.doc.pecas[id]; l = [[q.nome.left(40) if q.nome != "" else "Peça", null], a.call("focar", "olho"), a.call("acompanhar", "acompanhar")] + ([a.call("girar_esq", "girar_esq"), a.call("girar_dir", "girar_dir")] if p.pode(id) else []) + [[]] + l
	if meu: l += [[]] + _menu_peca(m, id, a) + [["Todas as propriedades", func(): ir("peca"), "partes"]]
	if meu and p.rede.tenho("por"): l += [a.call("duplicar", "duplicar"), a.call("copiar", "copiar")]
	if meu and (p.rede.tenho("excluir") or p.rede.tenho("editar_todas")): l += [[], a.call("excluir", "lixo")]
	var po: Dictionary = p.porta_em(m) if p.rede.tenho("portas") else {}; if not po.is_empty(): l = p.menu_da_porta(po) + l
	if id == "" and p.rede.tenho("por"):
		if not p.copiadas.is_empty(): l.append(["Colar aqui", func(): p.colar(pt if pt != null else Vector3.INF), "colar"])
		l += [[], ["Objetos", func(): abrir_biblioteca(), "biblioteca"], ["Importar arquivos", _escolher_arquivos, "importar"], ["Criar token", func(): jan.criador(), "token"]]
	var la: Array = p.debaixo_da_terra(); if p.cena.mundo.ligado and (p.cena.mundo.corte.z > 0.0 or not la.is_empty()): l.append(["Voltar a ver por fora" if p.cena.mundo.corte.z > 0.0 else "Ver por dentro", func(): p.por_dentro(la[0] if not la.is_empty() else Vector3.ZERO), "olho"])
	l += [[], ["Sair da mesa", func(): sair_da_rede(), "voltar"]]; _abrir_menu(l, m)
func sair_da_rede() -> void: perguntar("Sair da mesa?", "O Mestre continua com ela aberta. Com o mesmo código você volta quando quiser.", [["Sair", func(): p.rede.fechar(); aviso("Você saiu da mesa.")], ["Cancelar", func(): pass]])
# A ligação mudou, ou passei de Mestre a jogador e de volta.
func rede_mudou() -> void:
	online.refazer(); var on: bool = p.rede.papel != ""; var b: Button = bt_topo.grupo; for q in ["icon_normal_color", "icon_hover_color", "font_color"]: if on: b.add_theme_color_override(q, Tema.VERDE if p.rede.online() else Color("f0c060"))
	else: b.remove_theme_color_override(q)
	b.tooltip_text = "Jogar com amigos pela internet" if not on else "Mesa online: " + p.rede.codigo; pessoas.refazer(); atualizar()
func papel() -> void: painel = false; _bch = ""; biblioteca(); _arrumar(); atualizar(); comb.mudou("tudo"); pessoas.refazer(); andamento()

# ---------------------------------------------------------------- Janelas
func fechar() -> void:
	captar = ""; _volta = Callable()
	if modal: modal.queue_free(); modal = null; jan.ativo = null
# Fechar sem escolher nada: o X, o Esc ou um clique fora. Se a janela veio de outra, volta para ela.
var _volta := Callable()
func dispensar() -> void: var f := _volta; fechar(); if f.is_valid(): f.call()
func abrir_janela(titulo: String, larg := 560, volta := Callable(), sub := "") -> VBoxContainer:
	fechar(); fechar_cor(); p.parar_de_colocar(); _volta = volta; modal = ColorRect.new(); modal.color = Color(0, 0, 0, 0.62); modal.set_anchors_preset(PRESET_FULL_RECT); add_child(modal)
	modal.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and jan.ativo == null and captar == "": dispensar())
	var c := CenterContainer.new(); c.set_anchors_preset(PRESET_FULL_RECT); modal.add_child(c); var pn := PanelContainer.new(); pn.custom_minimum_size.x = minf(larg, size.x - 24); pn.add_theme_stylebox_override("panel", Tema.caixa(Tema.JANELA, 14, Tema.SUTIL if not Tema.visual().has("borda") else Tema.BORDA, 22, 18)); c.add_child(pn)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); pn.add_child(v); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); v.add_child(h); var tv := VBoxContainer.new(); tv.add_theme_constant_override("separation", -1); tv.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(tv); tv.add_child(Tema.quebra(titulo, 24, Tema.TINTA, "b"))
	if sub != "": tv.add_child(Tema.quebra(sub, 15))
	var b := Tema.bt_icone("fechar", "Fechar (Esc)", dispensar); b.name = "fechar_janela"; b.size_flags_vertical = SIZE_SHRINK_BEGIN; h.add_child(b)
	return v
func perguntar(titulo: String, txt: String, ops: Array) -> void:
	var nao := Callable(); for o in ops: if o[0] == "Cancelar": nao = o[1]      # o X vale como Cancelar
	var v := abrir_janela(titulo, 520, nao); v.add_child(Tema.quebra(txt, 17)); var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_END; v.add_child(h); var n := 0
	for o in ops: h.add_child(Tema.botao(o[0], func(): fechar(); o[1].call(), n == 0)); n += 1
func pedir_texto(titulo: String, ini: String, f: Callable) -> void:
	var v := abrir_janela(titulo, 460); var e := LineEdit.new(); e.text = ini; e.max_length = 60; v.add_child(e)
	var ok := func():
		var t := e.text.strip_edges()
		if t != "": fechar(); f.call(t)
	e.text_submitted.connect(func(_t): ok.call()); v.add_child(Tema.botao("Confirmar", func(): ok.call(), true)); e.edit(); e.select_all()
func janela_salvar_como() -> void: pedir_texto("Salvar como", p.doc.mesa.nome + " 2", func(t): p.salvar_como(t))
func janela_nova() -> void: jan.nova()
func janela_mesas() -> void: jan.mesas()
func janela_atalhos() -> void: jan.atalhos()
func janela_config() -> void: jan.config()
func janela_token() -> void: jan.criador()

var captar := ""
func _input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed): return
	if captar != "":
		if e.keycode in [KEY_CTRL, KEY_SHIFT, KEY_ALT, KEY_META]: return
		if e.keycode != KEY_ESCAPE:
			var t := OS.get_keycode_string(e.get_keycode_with_modifiers()); var o := Atalhos.acao(t)
			if o != "" and o != captar: aviso("Essa tecla já é de \"%s\"." % Atalhos.PADRAO[o][0])
			else: Dados.cfg.atalhos[captar] = t; Dados.salvar_cfg()
		captar = ""; janela_atalhos(); get_viewport().set_input_as_handled()
	elif e.keycode == KEY_ESCAPE and modal: dispensar(); get_viewport().set_input_as_handled()
	elif jan.ativo is Criador and e.keycode == KEY_V and e.ctrl_pressed and not get_viewport().gui_get_focus_owner() is LineEdit: jan.ativo.colar(); get_viewport().set_input_as_handled()
