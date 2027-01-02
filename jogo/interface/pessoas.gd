class_name Pessoas
extends VBoxContainer
# Quem está na mesa, no canto de cima à direita: uma bolinha da cor de cada um, com a inicial. Clicar abre o que dá para fazer: ir até a mesa da pessoa, ver como ela, trocar a cor.

const LADO := 196; const BOLA := 36
# As cores de sentar à mesa. Dá para escolher qualquer outra também. As doze primeiras são as de sempre: não mude a ordem delas.
const CORES := [["f2f2f4", "Branco"], ["d83a34", "Vermelho"], ["e8782c", "Laranja"], ["ecc63c", "Amarelo"], ["3fae4c", "Verde"], ["2fb5a8", "Verde-água"], ["2f86e0", "Azul"], ["3a46b8", "Azul-escuro"], ["8e4fd0", "Roxo"], ["e86fb4", "Rosa"], ["86583a", "Marrom"], ["2a2a30", "Preto"],
	["8a1f34", "Vinho"], ["f0766a", "Coral"], ["b0482a", "Ferrugem"], ["f2a03a", "Âmbar"], ["b8892e", "Ouro velho"], ["a4cf46", "Lima"], ["24703f", "Floresta"], ["7cc8f2", "Celeste"], ["1f6272", "Petróleo"], ["bba4f0", "Lilás"], ["c22d86", "Magenta"], ["d2b48c", "Areia"]]
const MATIZES := [["Vermelhos", [1, 13, 14, 12]], ["Dourados", [3, 15, 2, 16]], ["Verdes", [17, 4, 5, 18]], ["Azuis", [19, 6, 7, 20]], ["Roxos e rosas", [21, 8, 9, 22]], ["Neutros", [0, 23, 10, 11]]]
var p; var ui: Interface
var _fila := HFlowContainer.new(); var _faixa := PanelContainer.new(); var _quem := Tema.rotulo("", 15, Color.WHITE, "b"); var _ch := ""

func _ready() -> void:
	custom_minimum_size.x = LADO; add_theme_constant_override("separation", 5); mouse_filter = MOUSE_FILTER_IGNORE; _fila.mouse_filter = MOUSE_FILTER_IGNORE; _fila.alignment = FlowContainer.ALIGNMENT_END; _fila.add_theme_constant_override("h_separation", 5); _fila.add_theme_constant_override("v_separation", 5); add_child(_fila); _fila.minimum_size_changed.connect(func(): ui._arrumar.call_deferred())
	Tema.placa(_faixa, 9, 4); _faixa.size_flags_horizontal = SIZE_SHRINK_END; var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 6); _faixa.add_child(h); _quem.clip_text = true; _quem.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; h.add_child(_quem); h.add_child(Tema.bt_icone("voltar", "Voltar a ser o Mestre, lá embaixo", volta, 28)); add_child(_faixa)
func volta() -> void:
	var mz: Mesinhas = p.cena.mesinhas
	if mz.em != "": p.sair_da_mesa()
	elif mz.eu != "mestre": p.ver_como("mestre")
func gente() -> Array: return [{"id": "mestre", "nome": "Mestre", "cor": p.cor_de("mestre")}] + p.doc.mesa.lugares.lista + [{"id": "cinza", "nome": "Só olhando", "cor": Mesinhas.CINZA}]
static func letra(c: Color) -> Color: return Color("17171b") if c.get_luminance() > 0.42 else Color.WHITE
func refazer() -> void:
	var mz: Mesinhas = p.cena.mesinhas; var l := gente(); var ch = str(l.map(func(x): return [x.id, x.nome, x.cor, x.get("cinza", false)])) + mz.eu + mz.em + Dados.cfg.visual + str(l.map(func(x): return p.rede.presente(x.id))) + p.rede.papel
	if ch == _ch: return
	_ch = ch; for c in _fila.get_children(): _fila.remove_child(c); c.queue_free()
	for x in l: _fila.add_child(_bola(x, mz.eu == x.id))
	if not p.rede.sou_jogador(): _fila.add_child(_mais())
	var nome := func(id: String) -> String: return l.filter(func(x): return x.id == id).map(func(x): return x.nome).reduce(func(a, b): return a + b, "")
	_faixa.visible = mz.em != "" or mz.eu != "mestre" and not p.rede.sou_jogador(); _quem.text = ("Mesa: " + nome.call(mz.em)) if mz.em != "" else ("Vendo como " + nome.call(mz.eu)) if mz.eu != "cinza" else "Só olhando"; _quem.custom_minimum_size.x = minf(LADO - 56, Tema.fonte("b").get_string_size(_quem.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 4)
	ui._arrumar.call_deferred()
func _bola(x: Dictionary, sou: bool) -> Button:
	var b := Button.new(); b.flat = true; b.focus_mode = FOCUS_NONE; b.custom_minimum_size = Vector2(BOLA, BOLA); b.tooltip_text = x.nome + (" (você)" if sou else ""); b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for e in ["normal", "hover", "pressed", "hover_pressed"]: b.add_theme_stylebox_override(e, StyleBoxEmpty.new())
	var c := Color(Mesinhas.CINZA if x.get("cinza", false) else x.cor)
	b.draw.connect(func():
		var o := Vector2(BOLA, BOLA) / 2; var r := BOLA / 2.0 - 3.0; bola(b, o, r, c, b.is_hovered(), sou)
		if x.id == "cinza": b.draw_texture_rect(Icones.textura("olho", 20), Rect2(o - Vector2(10, 10), Vector2(20, 20)), false, letra(c))
		elif x.id == "mestre": _coroa(b, o, letra(c))
		else: inicial(b, o, x.nome, c, 17)
		if p.rede.papel != "" and p.rede.presente(x.id): b.draw_circle(o + Vector2(11, 11), 5.8, Color(0, 0, 0, 0.85), true, -1, true); b.draw_circle(o + Vector2(11, 11), 4.2, Color("5fe07f"), true, -1, true))
	b.mouse_entered.connect(b.queue_redraw); b.mouse_exited.connect(b.queue_redraw); b.pressed.connect(func(): _menu(x, b)); return b
# Uma conta de vidro: beirada escura, a cor cheia e um brilho em cima. Acesa ganha o aro dourado.
static func bola(s: Control, o: Vector2, r: float, c: Color, perto := false, acesa := false) -> void:
	s.draw_circle(o + Vector2(0, 1.5), r + 2.2, Color(0, 0, 0, 0.45), true, -1, true); s.draw_circle(o, r + 1.6, Tema.OURO if acesa else Color(1, 1, 1, 0.85) if perto else c.darkened(0.55), true, -1, true)
	if acesa or perto: s.draw_circle(o, r + 0.2, Color(0.07, 0.07, 0.08), true, -1, true)
	s.draw_circle(o, r - (0.9 if acesa or perto else 0.0), c.darkened(0.22), true, -1, true); s.draw_circle(o - Vector2(0, r * 0.06), r * 0.88, c, true, -1, true); s.draw_circle(o - Vector2(0, r * 0.36), r * 0.50, Color(1, 1, 1, 0.13), true, -1, true)
static func inicial(s: Control, o: Vector2, nome: String, c: Color, tam: int) -> void:
	var t := nome.strip_edges().left(1).to_upper(); var f := Tema.fonte("b"); var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x; s.draw_string(f, o + Vector2(-w / 2, tam * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, letra(c))
static func _coroa(b: Control, o: Vector2, c: Color, k := 1.0) -> void: b.draw_colored_polygon(PackedVector2Array([Vector2(-8, 6), Vector2(-9, -4), Vector2(-4, 0), Vector2(0, -7), Vector2(4, 0), Vector2(9, -4), Vector2(8, 6)].map(func(v): return o + v * k)), c)
func _mais() -> Button: var b := Tema.bt_icone("mais", "Novo jogador", func(): novo(), BOLA); return b
func novo() -> void: p.editar("Novo jogador", func(): ui.pn.novo_lugar("Jogador %d" % (p.doc.mesa.lugares.lista.size() + 1))); refazer(); ui.atualizar(); cores(p.doc.mesa.lugares.lista[-1].id)
func _menu(x: Dictionary, b: Control) -> void:
	var mz: Mesinhas = p.cena.mesinhas; var l := [[x.nome, null]]; var joga: bool = x.id != "cinza" and not x.get("cinza", false)
	if joga: l.append(["Sair da mesa" if mz.em == x.id else "Ir para a mesa", func(): p.sair_da_mesa() if mz.em == x.id else p.ir_para_mesa(x.id), "mesa"])
	if p.rede.sou_jogador():
		var meus: Array = p.doc.pecas.values().filter(func(q): return q.lugar == x.id and x.id != "cinza")
		if not meus.is_empty(): l.append(["Ir até o token", func(): p.escolher([meus[0].id]); p.fazer("focar"), "acompanhar"])
		if x.id == p.rede.lugar: l.append(["Mudar de cor", func(): cores(x.id), "cor"])
		if l.size() > 1: ui._abrir_menu(l, b.global_position + Vector2(-80, BOLA + 4))
		return
	if mz.eu != x.id: l.append(["Voltar a ser o Mestre" if x.id == "mestre" else "Ver só olhando" if x.id == "cinza" else "Ver como esta pessoa", func(): p.ver_como(x.id), "olho"])
	if x.id != "cinza": l.append(["Mudar de cor", func(): cores(x.id), "cor"])
	if not x.id in ["cinza", "mestre"]:
		var ps: Array = p.doc.pecas.values().filter(func(q): return q.lugar == x.id)
		if not ps.is_empty(): l.append(["Ir até o token", func(): p.escolher([ps[0].id]); p.fazer("focar"), "acompanhar"])
		if not p.sel.is_empty(): l.append(["Dar a peça escolhida", func(): p.cada("Dar a peça", func(q): q.lugar = x.id); ui.atualizar(), "link"])
		l += [[], ["Mudar o nome", func(): ui.painel = true; ui.ir("lugares"), "nota"], ["Tirar da mesa", func(): tirar(x.id), "lixo"]]
	ui._abrir_menu(l, b.global_position + Vector2(-80, BOLA + 4))
func tirar(id: String) -> void:
	for g in p.rede.gente.values(): if g.lugar == id: p.rede.expulsar(g.id)
	if p.cena.mesinhas.em == id: p.sair_da_mesa()
	if p.cena.mesinhas.eu == id: p.ver_como("mestre")
	p.mudar_mesas("Tirar o jogador", func(): p.doc.mesa.lugares.lista = p.doc.mesa.lugares.lista.filter(func(y): return y.id != id); for q in p.doc.pecas.values(): if q.lugar == id: q.lugar = "")
	refazer(); ui.atualizar()

# ---------------------------------------------------------------- A escolha da cor
func por_cor(id: String, c: String) -> void:
	if p.rede.sou_jogador(): p.rede.pedir_cor(c); return
	p.editar("Cor de quem joga", func():
		var lg: Dictionary = p.doc.mesa.lugares
		if id == "mestre": lg.cor_mestre = c; return
		var eu: Dictionary = {}; for y in lg.lista: if y.id == id: eu = y
		if eu.is_empty(): return
		if c == "cinza": eu.cinza = true; return
		for y in lg.lista: if y.id != id and y.cor == c: y.cor = eu.cor      # a cor já era de alguém: trocam
		eu.cor = c; eu.cinza = false)
	if p.cena.mesinhas.eu == id: Mao.minha = p.cor_de(id); p.mao.refazer()
	refazer(); ui.atualizar()
static func nome_da_cor(c: String) -> String:
	for x in CORES: if x[0] == c: return x[1]
	return "Só olhando" if c in ["cinza", Mesinhas.CINZA] else "Cor livre"
# À esquerda as cores, por matiz; à direita como ficam o token e a mão. Passar o mouse mostra; clicar escolhe.
func cores(id: String) -> void:
	var l := gente().filter(func(y): return y.id == id); if l.is_empty(): return
	var x: Dictionary = l[0]; var v = ui.abrir_janela("Cor do Mestre" if x.id == "mestre" else "Cor de " + x.nome, 720, Callable(), "Pinta o aro dos tokens, a mãozinha e o nome."); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 20); v.add_child(h)
	var atual: String = p.cor_de(id); var e := {"c": Color(atual), "nome": nome_da_cor(atual), "de": ""}; var pv := PanelContainer.new(); pv.add_theme_stylebox_override("panel", Tema.caixa(Tema.CAMPO, 14, Tema.SUTIL, 6, 6)); var tela := Control.new(); tela.custom_minimum_size = Vector2(226, 300); pv.add_child(tela)
	var ts: Array = p.doc.pecas.values().filter(func(q): return q.lugar == id and q.tipo in ["token", "ficha"] and q.item != ""); var fig: Texture2D = PecaCena.textura(ts[0].item) if not ts.is_empty() else null
	tela.draw.connect(func(): _previa_cor(tela, x, e, fig))
	var mostra := func(c: Color, n: String, de: String): e.c = c; e.nome = n; e.de = de; tela.queue_redraw()
	var volta_ := func(): mostra.call(Color(atual), nome_da_cor(atual), "")
	var g := GridContainer.new(); g.columns = 2; g.size_flags_horizontal = SIZE_EXPAND_FILL; g.add_theme_constant_override("h_separation", 18); g.add_theme_constant_override("v_separation", 14); h.add_child(g); h.add_child(pv)
	for mt in MATIZES:
		var cx := VBoxContainer.new(); cx.add_theme_constant_override("separation", 4); g.add_child(cx); cx.add_child(Tema.rotulo(mt[0], 14, Tema.SUAVE, "b")); var fl := HBoxContainer.new(); fl.add_theme_constant_override("separation", 4); cx.add_child(fl)
		for k in mt[1]:
			var o: Array = CORES[k]; var dono := ""; for y in p.doc.mesa.lugares.lista: if y.cor == o[0] and y.id != id and not y.get("cinza", false): dono = y.nome
			if dono == "" and id != "mestre" and p.cor_de("mestre") == o[0]: dono = "Mestre"
			fl.add_child(_gota(o[0], o[1], dono, atual == o[0], mostra, volta_, func(): ui.fechar(); por_cor(id, o[0])))
	v.add_child(HSeparator.new()); var b := HBoxContainer.new(); b.add_theme_constant_override("separation", 10); v.add_child(b)
	if id != "mestre" and not p.rede.sou_jogador(): b.add_child(Tema.botao("Só olhando", func(): ui.fechar(); por_cor(id, "cinza"), false, "Fica cinza: vê a mesa, mas não mexe em nada", "olho"))
	var t2 := Tema.rotulo("Cor livre", 16, Tema.SUAVE); t2.size_flags_horizontal = SIZE_EXPAND_FILL; t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; b.add_child(t2)
	var cp := ColorPickerButton.new(); cp.custom_minimum_size = Vector2(90, 36); cp.color = Color(atual); cp.edit_alpha = false; cp.focus_mode = FOCUS_NONE; cp.color_changed.connect(func(c): mostra.call(c, "Cor livre", "")); b.add_child(cp); b.add_child(Tema.botao("Usar", func(): var c := cp.color.to_html(false); ui.fechar(); por_cor(id, c), true, "", "certo"))
func _gota(c: String, nome: String, dono: String, atual: bool, mostra: Callable, volta_: Callable, f: Callable) -> Button:
	var b := Button.new(); b.flat = true; b.focus_mode = FOCUS_NONE; b.custom_minimum_size = Vector2(44, 44); b.mouse_default_cursor_shape = CURSOR_POINTING_HAND; b.tooltip_text = nome + ("\n%s usa esta cor. Escolher troca as duas." % dono if dono != "" and dono != "Mestre" else "\nO Mestre usa esta cor" if dono != "" else "")
	for e in ["normal", "hover", "pressed", "hover_pressed"]: b.add_theme_stylebox_override(e, StyleBoxEmpty.new())
	b.draw.connect(func():
		var o := b.size / 2; var k := Color(c); bola(b, o, 18.0 if b.is_hovered() else 16.0, k, b.is_hovered(), atual)
		if atual: b.draw_texture_rect(Icones.textura("certo", 18), Rect2(o - Vector2(9, 9), Vector2(18, 18)), false, letra(k))
		elif dono != "": inicial(b, o, dono, k, 16))
	b.mouse_entered.connect(func(): mostra.call(Color(c), nome, dono); b.queue_redraw()); b.mouse_exited.connect(func(): volta_.call(); b.queue_redraw()); b.pressed.connect(f); return b
# O token em pé na base, com o aro da cor, a mão apontando para ele e o nome.
static func _previa_cor(s: Control, x: Dictionary, e: Dictionary, fig: Texture2D) -> void:
	var c: Color = e.c; var w := s.size.x; var o := Vector2(w * 0.5, 188)
	for k in 6: s.draw_circle(Vector2(w * 0.5, 120), 104.0 - k * 15.0, Color(c, 0.035), true, -1, true)
	for q in [[6.0, 66.0, Color(0, 0, 0, 0.45)], [0.0, 64.0, c.darkened(0.5)], [-5.0, 64.0, c], [-5.0, 55.0, Color("17171b")], [-5.0, 52.0, Color("34343c")]]: s.draw_set_transform(o + Vector2(0, q[0]), 0.0, Vector2(1.0, 0.36)); s.draw_circle(Vector2.ZERO, q[1], q[2], true, -1, true)
	s.draw_set_transform(Vector2.ZERO)
	if fig: var k := minf(112.0 / fig.get_width(), 132.0 / fig.get_height()); var t := Vector2(fig.get_width(), fig.get_height()) * k; s.draw_texture_rect(fig, Rect2(o + Vector2(-t.x / 2, -t.y - 2), t), false)
	else: s.draw_texture_rect(Icones.textura("pessoa", 110), Rect2(o + Vector2(-53, -118), Vector2(110, 110)), false, Color(0, 0, 0, 0.5)); s.draw_texture_rect(Icones.textura("pessoa", 110), Rect2(o + Vector2(-55, -120), Vector2(110, 110)), false, Color("d8d8de"))
	var m := Vector2(w - 62, 24); var ic := Icones.textura("mao", 44)      # a mãozinha: contorno escuro e a cor
	for d in [Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2), Vector2(1.5, 1.5), Vector2(-1.5, -1.5), Vector2(1.5, -1.5), Vector2(-1.5, 1.5)]: s.draw_texture_rect(ic, Rect2(m + d, Vector2(44, 44)), false, Color(0.05, 0.05, 0.06))
	s.draw_texture_rect(ic, Rect2(m, Vector2(44, 44)), false, c); var f := Tema.fonte("b"); var n: String = x.nome.left(18); var nw := f.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	s.draw_style_box(Tema.caixa(c, 15, Color.TRANSPARENT, 0, 0), Rect2(w / 2 - nw / 2 - 13, 220, nw + 26, 28)); s.draw_string(f, Vector2(w / 2 - nw / 2, 240), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, letra(c))
	var l: String = e.nome; var lw := f.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x; s.draw_string(f, Vector2(w / 2 - lw / 2, 274), l, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Tema.TINTA)
	if e.de != "": var r := Tema.fonte("r"); var d: String = "de " + str(e.de).left(22); var dw := r.get_string_size(d, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x; s.draw_string(r, Vector2(w / 2 - dw / 2, 293), d, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Tema.SUAVE)
