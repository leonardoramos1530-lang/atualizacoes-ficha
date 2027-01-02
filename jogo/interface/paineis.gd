class_name Paineis
extends RefCounted
# O conteúdo dos painéis da direita: peça, mesa, cenário, luz, jogadores e névoa. A moldura, as abas e os controles básicos são da Interface.

var u: Interface; var p
var _sub := "pronta"; var _lugar := ""; var _abre := {}
static var _fotos := {}
static func foto(arq: String) -> Texture2D:
	if not _fotos.has(arq): var a = Prontos.pasta() + "/" + arq; _fotos[arq] = ImageTexture.create_from_image(Image.load_from_file(a)) if FileAccess.file_exists(a) else null
	return _fotos[arq]
func m() -> Dictionary: return p.doc.mesa
func muda(r: String, f: Callable) -> void: p.editar(r, f)
func _pct(v) -> String: return "%d%%" % roundi(v * 100)
func _gr(v) -> String: return "%d°" % roundi(v)

# Quadros para escolher com foto: l = [[chave, nome, foto]].
func quadros(l: Array, atual, f: Callable, cols := 3, alto := 66) -> void:
	var g := GridContainer.new(); g.columns = cols; g.add_theme_constant_override("h_separation", 6); g.add_theme_constant_override("v_separation", 6); u.corpo.add_child(g); var bs := {}
	for x in l:
		var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.custom_minimum_size = Vector2(0, alto + 30); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.tooltip_text = x[1]; b.clip_contents = true; g.add_child(b); bs[x[0]] = b; _borda(b, x[0] == atual)
		var v := VBoxContainer.new(); v.set_anchors_preset(Control.PRESET_FULL_RECT); v.offset_left = 4; v.offset_right = -4; v.offset_top = 4; v.offset_bottom = -3; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_theme_constant_override("separation", 1); b.add_child(v)
		var im := TextureRect.new(); im.texture = x[2]; im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; im.size_flags_vertical = Control.SIZE_EXPAND_FILL; im.mouse_filter = Control.MOUSE_FILTER_IGNORE; im.clip_contents = true; v.add_child(im)
		var t := Tema.rotulo(x[1], 14 if cols < 3 else 13, Tema.TINTA, "b"); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; t.add_theme_constant_override("line_spacing", -3); v.add_child(t)
		b.pressed.connect(func(): f.call(x[0]); for k in bs: _borda(bs[k], k == x[0]))
func _borda(b: Button, on: bool) -> void:
	for e in ["normal", "hover", "pressed"]: var cx := Tema.caixa(Tema.SOBRE if e == "hover" else Tema.CARTAO, 10, Tema.OURO if on else Tema.LINHA, 4, 4); cx.set_border_width_all(2 if on else 1); b.add_theme_stylebox_override(e, cx)
# Parte que abre e fecha; só o que está aberto é montado.
func dobra(t: String, k: String, f: Callable, aberta := false) -> void:
	var on: bool = _abre.get(k, aberta); u.corpo.add_child(HSeparator.new()); var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.text = t; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.add_theme_font_override("font", Tema.fonte("b")); b.add_theme_font_size_override("font_size", 16); b.add_theme_color_override("font_color", Tema.OURO); b.add_theme_color_override("font_hover_color", Tema.OURO)
	for e in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(e, Tema.caixa(Color.TRANSPARENT if e == "normal" else Tema.SOBRE, 8, Color.TRANSPARENT, 4, 3))
	Tema.por_icone(b, "acima" if on else "abaixo", 14); b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT; b.pressed.connect(func(): _abre[k] = not on; u.remontar()); u.corpo.add_child(b)
	if on: f.call()

# ---------------------------------------------------------------- Peça
func peca() -> void:
	var s: Array = p.sel
	if s.is_empty(): u.corpo.add_child(u.vazia("mao", "Nenhuma peça escolhida", "Clique numa peça da mesa.")); return
	var um: Dictionary = p.doc.pecas[s[0]]; var q := func() -> Dictionary: return p.doc.pecas.get(s[0], um)
	var mapa: bool = um.tipo == "mapa"; var todas := func(f: Callable): for i in p.livres(): f.call(p.doc.pecas[i])
	if s.size() == 1: u._linha("Nome", u._texto(func(): return q.call().nome, func(t): q.call().nome = t, "Renomear"))
	else: u.corpo.add_child(Tema.rotulo("%d peças escolhidas" % s.size(), 19, Tema.TINTA, "b"))
	var hb := HFlowContainer.new(); hb.add_theme_constant_override("h_separation", 5); hb.add_theme_constant_override("v_separation", 5); u.corpo.add_child(hb)
	for a in [["girar_esq", "girar_esq"], ["girar_dir", "girar_dir"]] + ([["levantar", "virar"]] if um.tipo == "modelo" else []) + [["focar", "acompanhar"], ["duplicar", "duplicar"]] + ([["apoiar", "apoiar"]] if not mapa else []) + ([["agrupar", "grupo"]] if s.size() > 1 and um.grupo == "" else []) + ([["desagrupar", "grupo"]] if um.grupo != "" else []) + [["excluir", "lixo"]]:
		hb.add_child(Tema.bt_icone(a[1], "%s (%s)" % [Atalhos.PADRAO[a[0]][0], Atalhos.texto(Atalhos.tecla(a[0]))], func(): p.fazer(a[0]), 35))
	if p.liga.on and not mapa and s.size() == 1:
		if um.vinculo.is_empty(): u.corpo.add_child(Tema.botao("Ligar a uma ficha", func(): u.jan.fichas("Ligar \"%s\" a uma ficha" % um.nome, func(v, n, t, _ft): p.combate.ligar(s, v, n, t)), true, "A peça passa a agir com a ficha escolhida", "link"))
		else: u.corpo.add_child(u.cartao("link", "Ligada à ficha", um.nome, func(): u.ir("comb")))
	if not mapa and not m().lugares.lista.is_empty(): u._escolhe("Jogador", [["", "Ninguém"]] + m().lugares.lista.map(func(x): return [x.id, x.nome]), func(): return q.call().lugar, func(v): todas.call(func(x): x.lugar = v))
	# tamanho
	var tem_base: bool = um.tipo == "token" and PecaCena.info(um.item).get("formato", "figura") == "figura" or um.tipo == "modelo" and not Especial.e(um.item)
	if mapa:
		u._medida("Largura", 0.2, 1000, func(): return q.call().tamanho, func(v): todas.call(func(x): x.tamanho = v), "quadrados"); u._medida("Comprimento", 0.2, 1000, func(): var t := Malha.tabuleiro(q.call(), Documento.aspecto(q.call())); return t.y / 1.5 / q.call().escala, func(v): todas.call(func(x): x.comprimento = v), "quadrados")
		_tabuleiro(s, um, q, todas)
	else: u._escolhe("Tamanho", Interface.TAMANHOS, func(): return q.call().tamanho, func(v): todas.call(func(x): x.tamanho = v; var e: Vector3 = p.doc.malha_em(Vector3(x.x, x.y, x.z)).encaixar(Vector3(x.x, x.y, x.z), v); x.x = e.x; x.z = e.z))
	u._medida("Escala", 1, 10000, func(): return q.call().escala * 100.0, func(v): todas.call(func(x): x.escala = v / 100.0), "%")
	if tem_base:
		u._pilha("Base", ([["", "Própria"]] if um.tipo == "token" else [["", "Sem"]]) + [["redonda", "Redonda"], ["quadrada", "Quadrada"], ["hexagonal", "Hexágono"]] + ([["sem", "Sem"]] if um.tipo == "token" else []), func(): return q.call().base, func(v): todas.call(func(x): x.base = v); u.remontar.call_deferred(), 3)
		if um.tipo == "token" or um.base != "": u._medida("Figura em relação à base", 5, 2000, func(): return q.call().figura * 100.0, func(v): todas.call(func(x): x.figura = v / 100.0), "%"); u._desliza("Altura da figura na base", -1, 3, 0.01, func(): return q.call().figura_y, func(v): todas.call(func(x): x.figura_y = v), func(v): return ("%.2f m" % v).replace(".", ","))
	elif um.tipo == "ficha": u._medida("Tamanho do disco", 5, 2000, func(): return q.call().figura * 100.0, func(v): todas.call(func(x): x.figura = v / 100.0), "%")
	u._desliza("Giro", -180, 180, 1, func(): return q.call().giro, func(v): todas.call(func(x): x.giro = v), _gr)
	if not mapa: u._desliza("Voo", 0, 60, 1.5, func(): return q.call().voa, func(v): todas.call(func(x): x.voa = v), func(v): return Malha.texto(v / 1.5) if v > 0 else "No chão")
	u._desliza("Altura", minf(-6.0, floorf(p.cena.fundo_de(um))), 30, 0.05, func(): return q.call().y, func(v): todas.call(func(x): x.y = v), func(v): return Malha.texto(v / 1.5))
	if um.tipo != "mapa" and p.cena.fundo_de(um) < 0.0: u.corpo.add_child(Tema.botao("Trazer para cima da água" if um.y < -0.25 else "Pôr no fundo da água", func(): var vai: bool = um.y >= -0.25; p.editar("Fundo da água", func(): todas.call(func(x): x.y = p.cena.fundo_de(x) if vai else 0.0)); u.remontar.call_deferred(), false, "As peças ficam embaixo da água, pousadas no fundo"))
	# cores
	var pin: bool = Prontos.e(um.item) and um.tipo == "modelo" and PecaCena.info(um.item).get("cor") is bool and PecaCena.info(um.item).cor
	if um.tipo in ["ficha", "token"] or um.base != "" or pin: u._lado("Cor" if pin and um.base == "" else "Cor da base", u._cor("Cor da peça" if pin and um.base == "" else "Cor da base", func(): return q.call().cor, func(v): todas.call(func(x): x.cor = v)))
	if not pin or um.base != "": u._lado("Tinta da figura" if um.tipo != "mapa" else "Tinta", u._tinta(func(): return q.call().tinta, func(v): todas.call(func(x): x.tinta = v)))
	u._desliza("Opacidade", 0.05, 1, 0.05, func(): return q.call().opacidade, func(v): todas.call(func(x): x.opacidade = v), _pct)
	if mapa: u._escolhe("Moldura", [["", "Sem"]] + MesaFeita.BORDAS.keys().filter(func(k): return k != "sem").map(func(k): return [k, MesaFeita.BORDAS[k][0]]), func(): return q.call().moldura, func(v): todas.call(func(x): x.moldura = v))
	if s.size() == 1 and p.cena.nos.has(s[0]) and not p.cena.nos[s[0]].animacoes.is_empty():
		var a: Array = [[-1, "Parada"]]; var n := 0
		for k in p.cena.nos[s[0]].animacoes: a.append([n, "%d: %s" % [n + 1, k]]); n += 1
		u._escolhe("Animação", a, func(): return int(q.call().animacao), func(v): q.call().animacao = v)
	u.corpo.add_child(HSeparator.new())
	u._liga("Segue a malha", func(): return not q.call().livre, func(): var v: bool = not q.call().livre; p.cada("Seguir a malha", func(x): x.livre = v)); u._liga("Bloqueada", func(): return q.call().bloqueada, func(): p.fazer("bloquear")); u._liga("Oculta", func(): return q.call().oculta, func(): p.fazer("ocultar")); u._liga("Mostrar o nome", func(): return q.call().mostra_nome, func(): var v: bool = not q.call().mostra_nome; p.cada("Nome na mesa", func(x): x.mostra_nome = v))
	dobra("Luz", "luz", func():
		var l := func() -> Dictionary: return PecaCena.luz_de(q.call())
		var por := func(k: String, v): todas.call(func(x): x.luz = x.luz.merged({k: v}, true))
		u._liga("Acesa", func(): return l.call().on, func(): var v: bool = not l.call().on; p.editar("Luz", func(): por.call("on", v)); u.remontar.call_deferred())
		if not l.call().on: return
		u._lado("Cor da luz", u._cor("Cor da luz", func(): return l.call().cor, func(v): por.call("cor", v))); u._medida("Força da luz", 1, 10000, func(): return l.call().forca * 100.0, func(v): por.call("forca", v / 100.0), "%"); u._medida("Alcance", 0.2, 400, func(): return l.call().alcance, func(v): por.call("alcance", v), "quadrados"); u._desliza("Altura da luz", 0, 60, 0.25, func(): return l.call().get("alto", 0.0), func(v): por.call("alto", v), func(v): return ("%.2f m" % v).replace(".", ",") if v > 0 else "Da peça")
		if l.call().get("foco", false): u._desliza("Abertura do facho", 2, 85, 1, func(): return l.call().get("abre", 0.0) if l.call().get("abre", 0.0) > 0 else 40.0, func(v): por.call("abre", v), _gr)
		u._liga("Faz sombra", func(): return l.call().get("sombra", true), func(): var v: bool = not l.call().get("sombra", true); p.editar("Luz", func(): por.call("sombra", v)))
		u._liga("Tremer como chama", func(): return l.call().get("treme", false), func(): var v: bool = not l.call().get("treme", false); p.editar("Luz", func(): por.call("treme", v))); u._liga("Facho de cima para baixo", func(): return l.call().get("foco", false), func(): var v: bool = not l.call().get("foco", false); p.editar("Luz", func(): por.call("foco", v)); u.remontar.call_deferred()), PecaCena.luz_de(um).on)
	dobra("Chão e névoa", "nevoa", func():
		u._pilha("Outras peças ficam em cima dela", [[0, "Automático"], [1, "Sim"], [2, "Não"]], func(): return int(q.call().piso), func(v): todas.call(func(x): x.piso = v))
		if not mapa:
			var vem := float(PecaCena.info(um.item).get("revela", 0)) if um.item != "" else 0.0
			u._desliza("Limpa a névoa em volta", 0, 40, 1, func(): return q.call().revela if q.call().revela != 0.0 else vem, func(v): todas.call(func(x): x.revela = v if v > 0 else -1.0 if vem > 0 else 0.0), func(v): return Malha.texto(v) if v > 0 else "Não")
			u._desliza("Vê no escuro até", 0, 60, 1, func(): return q.call().escuro, func(v): todas.call(func(x): x.escuro = v), func(v): return Malha.texto(v) if v > 0 else "Não")
			u._liga("Tapa a visão", func(): return q.call().barra, func(): var v: bool = not q.call().barra; p.cada("Tapar a visão", func(x): x.barra = v)); u._liga("Aparece mesmo na névoa", func(): return q.call().isenta, func(): var v: bool = not q.call().isenta; p.cada("Aparecer na névoa", func(x): x.isenta = v)))
	if s.size() == 1 and Prontos.e(um.item) and Prontos.andares(um.item) > 0:
		var na := Prontos.andares(um.item); u._pilha("Andares à vista", [[0, "Inteiro"]] + range(na, 0, -1).map(func(k): return [k, "Sem telhado" if k == na and not um.item.begins_with("pronto:b_") else "Até o %dº" % k if k > 1 else "Só o de baixo"]), func(): return int(q.call().corte), func(v): todas.call(func(x): x.corte = v), 2)
	var pts: Array = Montar.partes_de(um.item) if um.tipo == "modelo" and Prontos.e(um.item) else []
	if not pts.is_empty():
		dobra("Material de cada parte", "partes", func():
			for k in pts:
				var nm: String = Montar.PARTES.get(k, "Parte"); var ler := func(z: int): return Montar._parte(q.call().get("partes", {}), k)[z]
				var cor := func(): return u._tinta(func(): return ler.call(1), func(v): todas.call(func(x): Montar.por_parte(x, k, null, v)), "ffffff")
				if k == Montar.PANO: u._lado(nm, cor.call()); continue
				u._escolhe(nm, [[k, "Original"]] + Montar.MATERIAIS.filter(func(x): return x[0] != k).map(func(x): return [x[0], x[1]]), func(): return ler.call(0), func(v): todas.call(func(x): Montar.por_parte(x, k, v))); u._lado("Cor", cor.call())
			u.corpo.add_child(Tema.botao("Voltar tudo ao original", func(): p.editar("Material original", func(): todas.call(func(x): x.partes = {})); u.remontar.call_deferred(), false, "", "desfazer")), not um.get("partes", {}).is_empty())
	if not mapa:
		dobra("Portal", "portal", func():
			u.corpo.add_child(Tema.quebra("Qualquer peça vira portal: o que for solto em cima dela sai na outra ponta, em pé ou deitada.", 14))
			if s.size() == 2: u.corpo.add_child(Tema.botao("Ligar as duas peças escolhidas", func(): p.ligar_portal(s[0], s[1]); u.remontar.call_deferred(), true, "Quem entra numa sai na outra", "link")); return
			if s.size() > 2: return
			var la: String = q.call().vai
			if la != "" and p.doc.pecas.has(la):
				u._lado("Leva para", Tema.rotulo(p.doc.pecas[la].nome if p.doc.pecas[la].nome != "" else "A outra ponta", 15, Tema.OURO, "b")); u.corpo.add_child(u._duo_de([Tema.botao("Ver a outra ponta", func(): p.escolher([la]); p.fazer("focar"), false, "", "acompanhar"), Tema.botao("Desligar", func(): p.editar("Desligar o portal", func(): q.call().vai = ""; if p.doc.pecas.has(la) and p.doc.pecas[la].vai == s[0]: p.doc.pecas[la].vai = ""); u.remontar.call_deferred(), false, "", "fechar")]))
			else: u.corpo.add_child(Tema.botao("Criar a outra ponta", func(): p.outra_ponta(s[0]), false, "Nasce uma igual ao lado, já ligada. Leve para onde quiser", "link")); u.corpo.add_child(Tema.quebra("Ou escolha duas peças e ligue as duas.", 14)), um.vai != "" or "portal" in um.item)
	u.corpo.add_child(HSeparator.new())
	if s.size() == 1 and um.tipo in ["modelo", "token"] and not Prontos.e(um.item) and not PecaCena.info(um.item).is_empty(): u.corpo.add_child(Tema.botao("Ajustar o modelo" if um.tipo == "modelo" else "Editar o token", func(): u.jan.ajustar(PecaCena.info(um.item)) if um.tipo == "modelo" else u.jan.criador(PecaCena.info(um.item)), false, "", "partes" if um.tipo == "modelo" else "token"))
	u.corpo.add_child(Tema.botao("Guardar na biblioteca", func(): u.pedir_texto("Guardar na biblioteca", um.nome, func(t): p.guardar_conjunto(t)), false, "Guarda as peças escolhidas do jeito que estão, para usar em outras mesas", "guardar"))

func _estilos_tab(todas: Callable) -> void:
	var l := Tabuleiro.PRONTOS.keys().map(func(k): return [Tabuleiro.PRONTOS[k][0], _veste_tab.bind(k, todas), "mesa"]); u._abrir_menu(l, u.get_local_mouse_position())
func _veste_tab(k: String, todas: Callable) -> void:
	var t: Array = Tabuleiro.PRONTOS[k]; var f := func(x):
		if x.tipo == "mapa": x.tampo = t[1]; x.moldura = t[2]; x.molde = t[3]; x.pes = t[4]; x.grosso = t[5]; x.cor = "ffffff"
	muda("Estilo do tabuleiro", func(): todas.call(f)); u.remontar.call_deferred()
func _mexe_tab(todas: Callable, k: String, v) -> void:
	todas.call(func(x):
		if x.tipo != "mapa": return
		x[k] = v; if k == "tampo" and v != "": x.cor = "ffffff"
		if k != "grosso": x.grosso = maxf(x.grosso, 1.2 if k == "pes" and v != "sem" else 0.35))
# A imagem e a malha própria de um tabuleiro.
func _tabuleiro(s: Array, um: Dictionary, q: Callable, todas: Callable) -> void:
	u._secao("Imagem"); var tx := PecaCena.textura(um.item) if um.item != "" else null; var id: String = s[0]
	if tx: var im := TextureRect.new(); im.texture = tx; im.custom_minimum_size.y = 110; im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; u.corpo.add_child(im)
	u.corpo.add_child(u._duo_de([Tema.botao("Escolher" if tx == null else "Trocar", func(): _imagem_de(id), tx == null, "Uma imagem do computador", "importar"), Tema.botao("Das minhas", func(): u.jan.imagens(func(i): muda("Imagem do tabuleiro", func(): p._veste(id, i)); u.remontar()), false, "As imagens que já estão na biblioteca", "imagem")]))
	if tx: u.corpo.add_child(u._duo_de([Tema.botao("Formato dela", func(): muda("Formato da imagem", func(): q.call().comprimento = 0.0); u.atualizar(), false, "O tabuleiro fica do formato da imagem", "escala"), Tema.botao("Em branco", func(): muda("Tirar a imagem", func(): var t := Malha.tabuleiro(q.call(), Documento.aspecto(q.call())); q.call().comprimento = t.y / 1.5 / q.call().escala; q.call().item = "pronto:tabuleiro"); u.remontar(), false, "", "lixo")]))
	else: u._lado("Cor do tabuleiro", u._cor("Cor do tabuleiro", func(): return q.call().cor, func(v): todas.call(func(x): x.cor = v)))
	u._secao("Corpo do tabuleiro"); u.corpo.add_child(u._duo_de([Tema.botao("Estilos prontos", func(): _estilos_tab(todas), true, "Troca tampo, borda e forma de uma vez", "partes")]))
	if not tx: u._escolhe("Tampo", [["", "Cor lisa"]] + MesaCena.MODELOS.keys().map(func(k): return [k, MesaCena.MODELOS[k][0]]), func(): return q.call().tampo, func(v): _mexe_tab(todas, "tampo", v))
	u._pilha("Forma", [["", "Retangular"], ["redonda", "Redonda"], ["oitavada", "Oitavada"]], func(): return q.call().molde if q.call().molde != "retangular" else "", func(v): _mexe_tab(todas, "molde", v), 3)
	u._desliza("Altura do tabuleiro", 0, 6, 0.05, func(): return q.call().grosso, func(v): _mexe_tab(todas, "grosso", v), func(v): return "Fino" if v <= 0.0 else ("%.2f m" % v).replace(".", ","))
	u._escolhe("Pés", [["sem", "Sem pés"]] + MesaFeita.PES.keys().filter(func(k): return k != "sem").map(func(k): return [k, MesaFeita.PES[k][0]]), func(): return q.call().pes if q.call().pes != "" else "sem", func(v): _mexe_tab(todas, "pes", v))
	if p.cena.mundo.ligado: u.corpo.add_child(Tema.botao("Limpar o chão embaixo", func(): var t := Malha.tabuleiro(q.call(), Documento.aspecto(q.call())); p.tirar_do_mundo([[q.call().x, q.call().z, t.length() / 2.0]]), false, "Tira as árvores e pedras que atravessam", "borracha"))
	var g := func() -> Dictionary: return Malha.GRADE.merged(q.call().grade, true)
	var por := func(k: String, v): todas.call(func(x): if x.tipo == "mapa": x.grade = x.grade.merged({k: v, "usa": "minha"} if k in ["n", "dx", "dz", "giro"] else {k: v}, true))
	u._secao("Malha deste tabuleiro"); if tx: malha_do_desenho(id)
	u._liga("Malha própria", func(): return g.call().on, func(): var v: bool = not g.call().on; muda("Malha do tabuleiro", func(): por.call("on", v); if v and not um.grade.has("n"): por.call("n", float(maxi(1, roundi(um.tamanho * um.escala))))); u.remontar.call_deferred())
	if not g.call().on: return
	u._liga("Mostrar as linhas", func(): return g.call().visivel, func(): var v: bool = not g.call().visivel; muda("Linhas da malha", func(): por.call("visivel", v)))
	u._medida("Quadrados na largura", 1, 500, func(): return g.call().n, func(v): por.call("n", v)); u._medida("Um quadrado vale", 0.1, 10000, func(): return g.call().valor, func(v): por.call("valor", v), "m"); u._liga("Encaixar as peças", func(): return g.call().encaixe, func(): var v: bool = not g.call().encaixe; muda("Encaixe", func(): por.call("encaixe", v)))
	u._pilha("", [["quadrada", "Quadrados"], ["hexagonal", "Hexágonos"]], func(): return g.call().forma, func(v): por.call("forma", v))
	var met := func(v): return ("%.2f m" % v).replace(".", ",")
	var l := Malha.tabuleiro(um, Documento.aspecto(um)).x / maxf(0.2, g.call().n)
	u._desliza("Mover para o lado", -l, l, l / 100.0, func(): return g.call().dx, func(v): por.call("dx", v), met); u._desliza("Mover para a frente", -l, l, l / 100.0, func(): return g.call().dz, func(v): por.call("dz", v), met); u._desliza("Giro da malha", -45, 45, 0.5, func(): return g.call().giro, func(v): por.call("giro", v), _gr)
	u._lado("Cor da malha", u._cor("Cor da malha", func(): return g.call().cor, func(v): por.call("cor", v))); u._desliza("Opacidade da malha", 0.05, 1, 0.05, func(): return g.call().opacidade, func(v): por.call("opacidade", v), _pct); u._desliza("Espessura", 0.5, 8, 0.5, func(): return g.call().espessura, func(v): por.call("espessura", v), func(v): return ("%.1f" % v).replace(".", ","))
	u._secao("Posição")
# A malha que já vem desenhada no mapa: achar, marcar à mão, e ir e voltar entre ela e a ajustada. alvo "" = a foto do tampo.
func malha_do_desenho(alvo: String) -> void:
	var g := func() -> Dictionary: return m().malha if alvo == "" else Malha.GRADE.merged(p.doc.pecas[alvo].grade if p.doc.pecas.has(alvo) else {}, true)
	u.corpo.add_child(u._duo_de([Tema.botao("Achar no desenho", func(): p.procurar_malha(alvo, 0.0, true), g.call().achada.is_empty(), "Procura as linhas que já vêm no mapa e põe a malha em cima delas", "malha"), Tema.botao("Marcar à mão", func(): p.marcar_malha(alvo), false, "Arraste em cima de um quadrado do desenho", "recortar")]))
	if g.call().achada.is_empty(): return
	u._lado("No desenho", Tema.rotulo("%d quadrados de largura" % roundi(g.call().achada.n), 15, Tema.OURO, "b"))
	var pi := Tema.pilula([["desenho", "Do desenho"], ["minha", "A que ajustei"]], g.call().usa, func(k): p.usar_malha.call_deferred(alvo, k), 14, 6); u.corpo.add_child(pi); u._refaz.append(func(): Tema.marcar(pi, g.call().usa))
	if alvo != "" and not p.cena.mundo.ligado: u.corpo.add_child(u._duo_de([Tema.botao("Tamanho real", func(): muda("Tamanho real do mapa", func(): var q: Dictionary = p.doc.pecas[alvo]; q.escala = 1.0; q.comprimento = 0.0; q.tamanho = snappedf(g.call().n, 0.001)); u.remontar(), false, "Um quadrado do mapa fica do tamanho de um quadrado da mesa", "escala"), Tema.botao("Mesa do tamanho dele", func(): muda("Mesa do tamanho do mapa", func(): var q: Dictionary = p.doc.pecas[alvo]; var t := Malha.tabuleiro(q, Documento.aspecto(q)); m().largura = clampi(ceili(t.x / 1.5 - 0.02), 1, 500); m().comprimento = clampi(ceili(t.y / 1.5 - 0.02), 1, 500); q.x = 0.0; q.z = 0.0; q.giro = 0.0); u.remontar(); p.ver_tudo(), false, "A mesa cresce ou encolhe até caber certinho", "mesa")]))
func _imagem_de(id: String) -> void:
	DisplayServer.file_dialog_show("Imagem do tabuleiro", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, PackedStringArray(["*." + ",*.".join(PackedStringArray(Importador.IMAGENS)) + ";Imagens"]), func(ok, arqs, _f): if ok and not arqs.is_empty(): p.imp.pedir(arqs[0], {"pos": null, "peca": id}))
# ---------------------------------------------------------------- Mesa
func _cores_borda(k: String) -> void: var b: Array = MesaFeita.BORDAS[k]; m().borda_tema = k; m().borda = k != "sem"; m().pes = MesaFeita.COMBINA.get(k, "reto"); if k != "sem": m().borda_cor = b[6]; m().metal_cor = b[7]; m().brilho_cor = b[8]
func conjunto(i: int) -> void: var c: Array = MesaFeita.CONJUNTOS[i]; p._modelo_mesa(c[1]); _cores_borda(c[2])
func _fisica_op() -> void: u._pilha("Física das peças", [[0, "Não"], [1, "Caem"], [2, "Tudo bate"]], func(): return int(m().fisica), func(v): m().fisica = v)
func _bt_padrao() -> void: u.corpo.add_child(HSeparator.new()); u.corpo.add_child(Tema.botao("Voltar ao padrão", func(): u.jan.voltar_mesa(), false, "Escolha o que volta a ser como numa mesa nova", "desfazer"))
func mesa() -> void:
	u._linha("Nome", u._texto(func(): return m().nome, func(t): m().nome = t, "Renomear a mesa"))
	if p.cena.mundo.ligado: u.corpo.add_child(Tema.quebra("Nos mundos, as mesas flutuam no alto. Veja em Jogadores.")); u.corpo.add_child(Tema.botao("Voltar para a mesa", func(): muda("Voltar para a mesa", func(): m().mundo = {}); u.remontar(); p.ver_tudo(), true, "", "mesa")); _fisica_op(); _bt_padrao(); return
	u._medida("Largura", 1, 500, func(): return m().largura, func(v): m().largura = maxi(1, roundi(v)), "quadrados", 1.0); u._medida("Comprimento", 1, 500, func(): return m().comprimento, func(v): m().comprimento = maxi(1, roundi(v)), "quadrados", 1.0)
	u.corpo.add_child(HSeparator.new()); u.corpo.add_child(Tema.pilula([["pronta", "Prontas"], ["tampo", "Tampo"], ["borda", "Borda"], ["pes", "Pés"], ["foto", "Foto"]], _sub, func(k): _sub = k; u.remontar.call_deferred(), 14, 4))
	match _sub:
		"pronta":
			var at := -1; for i in MesaFeita.CONJUNTOS.size(): var c: Array = MesaFeita.CONJUNTOS[i]; if m().modelo == c[1] and m().borda_tema == c[2]: at = i; break
			quadros(range(MesaFeita.CONJUNTOS.size()).map(func(i): return [i, MesaFeita.CONJUNTOS[i][0], foto("mesas/conj_%d.jpg" % i)]), at, func(i): muda("Mesa pronta", func(): conjunto(i)), 2, 84)
		"tampo":
			quadros(MesaCena.MODELOS.keys().map(func(k): return [k, MesaCena.MODELOS[k][0], foto("mesas/tampo_%s.jpg" % k)]), m().modelo, func(k): muda("Tampo", func(): p._modelo_mesa(k)))
			u._lado("Cor principal", u._cor("Cor principal", func(): return m().cor1, func(v): m().cor1 = v)); u._lado("Segunda cor", u._cor("Segunda cor", func(): return m().cor2, func(v): m().cor2 = v))
			u._pilha("Forma", [["retangular", "Retangular"], ["redonda", "Redonda"], ["oitavada", "Oitavada"]], func(): return m().forma, func(v): m().forma = v)
			if not m().tracos.is_empty(): u.corpo.add_child(Tema.botao("Apagar os desenhos", func(): muda("Apagar os desenhos", func(): m().tracos = []); u.remontar(), false, "", "borracha"))
		"borda":
			quadros(MesaFeita.BORDAS.keys().map(func(k): return [k, MesaFeita.BORDAS[k][0], foto("mesas/borda_%s.jpg" % k)]), m().borda_tema if m().borda else "sem", func(k): muda("Borda", func(): _cores_borda(k)); u.remontar.call_deferred())
			if m().borda and m().borda_tema != "sem":
				u._desliza("Largura da borda", 0.3, 3, 0.05, func(): return m().borda_larg, func(v): m().borda_larg = v, _pct)
				u._lado("Cor da borda", u._cor("Cor da borda", func(): return m().borda_cor, func(v): m().borda_cor = v)); u._lado("Cor dos enfeites", u._cor("Cor dos enfeites", func(): return m().metal_cor, func(v): m().metal_cor = v)); u._lado("Cor do brilho", u._cor("Cor do brilho", func(): return m().brilho_cor, func(v): m().brilho_cor = v))
		"pes": quadros(MesaFeita.PES.keys().map(func(k): return [k, MesaFeita.PES[k][0], foto("mesas/pes_%s.jpg" % k)]), m().pes, func(k): muda("Pés", func(): m().pes = k))
		"foto":
			if m().imagem == "": u.corpo.add_child(u.vazia("imagem", "Nenhuma foto no tampo", "Ela se ajusta ao tamanho da mesa.")); u.corpo.add_child(Tema.botao("Escolher foto", escolher_foto, true, "", "importar"))
			else:
				var t := PecaCena.textura(m().imagem); var im := TextureRect.new(); im.texture = t; im.custom_minimum_size.y = 130; im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; u.corpo.add_child(im)
				var segue := func(): if m().malha.usa == "desenho": p.acertar_tampo()      # a malha acompanha a foto
				u._pilha("Encaixe", [["preenche", "Preenche"], ["inteira", "Inteira"], ["estica", "Estica"], ["repete", "Repete"]], func(): return m().imagem_modo, func(v): m().imagem_modo = v; segue.call(), 3)
				u._medida("Tamanho da foto", 5, 2000, func(): return m().imagem_zoom * 100.0, func(v): m().imagem_zoom = v / 100.0; segue.call(), "%"); u._desliza("Mover para o lado", -1, 1, 0.01, func(): return m().imagem_x, func(v): m().imagem_x = v; segue.call(), _pct); u._desliza("Mover para a frente", -1, 1, 0.01, func(): return m().imagem_y, func(v): m().imagem_y = v; segue.call(), _pct)
				u._secao("Malha da foto"); malha_do_desenho("")
				u._desliza("Girar a foto", -180, 180, 1, func(): return float(m().imagem_gira), func(v): m().imagem_gira = v, _gr)
				if t: u.corpo.add_child(Tema.botao("Mesa do formato da foto", func(): muda("Mesa do formato da foto", func(): var a := float(t.get_width()) / maxf(1, t.get_height()); var g := maxi(m().largura, m().comprimento); m().largura = clampi(roundi(g if a >= 1 else g * a), 1, 500); m().comprimento = clampi(roundi(g / a if a >= 1 else g), 1, 500)), false, "", "escala"))
				u._duo([Tema.botao("Trocar", escolher_foto, false, "", "imagem"), Tema.botao("Tirar", func(): muda("Tirar a foto", func(): m().imagem = ""); u.remontar(), false, "", "lixo")])
	u.corpo.add_child(HSeparator.new()); _fisica_op(); _bt_padrao()
func escolher_foto() -> void:
	DisplayServer.file_dialog_show("Foto do tampo", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, PackedStringArray(["*." + ",*.".join(PackedStringArray(Importador.IMAGENS)) + ";Imagens"]), func(ok, arqs, _f): if ok and not arqs.is_empty(): p.imp.pedir(arqs[0], {"pos": null, "tampo": true}))

# ---------------------------------------------------------------- Cenário e mundos sem fim
# Régua de um valor guardado num grupo da mesa: "mundo" ou "luzes". Os mundos só mudam quando o Mestre solta a régua.
func _grupo(g: String) -> Dictionary: return (Mundo.PADRAO if g == "mundo" else Tempo.PADRAO).merged(m()[g], true)
func _grava(g: String, k: String, v) -> void: m()[g] = m()[g].merged({k: v}, true)
func _reg(t: String, g: String, k: String, mi: float, ma: float, ps: float, txt: Callable = _pct) -> void: u._desliza(t, mi, ma, ps, func(): return float(_grupo(g)[k]), func(v): _grava(g, k, v), txt, g == "mundo")
func _sn(t: String, g: String, k: String) -> void: u._liga(t, func(): return _grupo(g)[k], func(): var v: bool = not _grupo(g)[k]; muda(t, func(): _grava(g, k, v)); u.remontar.call_deferred())
static func _nao(v) -> String: return "%d%%" % roundi(v * 100) if v > 0.005 else "Não"
func sair_do_mundo() -> void: muda("Voltar para a mesa", func(): m().mundo = {}); _lugar = "salas"; u.remontar(); p.ver_tudo(); p.cam.pular()
var _gp := "terra"
func cena() -> void:
	var on: bool = p.cena.mundo.ligado
	if _lugar == "": _lugar = "mundos" if on else "salas"; if on: _gp = Mundo.TIPOS[m().mundo.tipo].grupo
	u.corpo.add_child(Tema.pilula([["salas", "Em volta da mesa"], ["mundos", "Mundos sem fim"]], _lugar, func(k): _lugar = k; u.remontar.call_deferred(), 14, 6))
	if _lugar == "salas":
		if on: u.corpo.add_child(Tema.botao("Voltar para a mesa", sair_do_mundo, true, "", "mesa"))
		quadros(MesaCena.AMBIENTES.keys().map(func(k): return [k, MesaCena.AMBIENTES[k][0], MesaCena.foto(k)]), m().ambiente if not on else "", func(k): var ia: bool = p.cena.mundo.ligado; muda("Cenário", func(): m().ambiente = k; m().mundo = {}); if ia: p.ver_tudo(); u.remontar.call_deferred(), 2, 74)
		u._desliza("Girar o cenário", -180, 180, 5, func(): return m().cena_giro, func(v): m().cena_giro = v, _gr); u._desliza("Brilho do cenário", 0.1, 2, 0.05, func(): return MesaCena.luzes_de(m()).cena, func(v): m().luzes = m().luzes.merged({"cena": v}, true), _pct)
		return
	u.corpo.add_child(Tema.pilula(Bioma.GRUPOS.slice(0, 2), _gp, func(k): _gp = k; u.remontar.call_deferred(), 14, 6)); u.corpo.add_child(Tema.pilula(Bioma.GRUPOS.slice(2), _gp, func(k): _gp = k; u.remontar.call_deferred(), 14, 6))
	quadros(Mundo.TIPOS.keys().filter(func(k): return Mundo.TIPOS[k].grupo == _gp).map(func(k): return [k, Mundo.TIPOS[k].nome, foto("mundos/%s.jpg" % k)]), m().mundo.get("tipo", ""), entrar, 2, 74)
	if not on: return
	var t: Dictionary = Mundo.TIPOS[m().mundo.tipo]; var fo: String = t.get("forma", ""); var tp: String = m().mundo.tipo; var ct: String = t.get("carta", "")
	u._secao(t.nome)
	if tp == "meu": u.corpo.add_child(Tema.botao("Construir o mapa", func(): p.fazer("construir"), true, "Pinta o terreno e põe cidades, castelos e caminhos", "desenhar"))
	elif ct == "": u.corpo.add_child(Tema.botao("Sortear outro lugar", func(): muda("Sortear outro lugar", func(): _grava("mundo", "semente", randi() % 99999)), true, "Muda o desenho de tudo", "girar_dir"))
	u.corpo.add_child(u._duo_de([Tema.botao("Ver o mapa", func(): u.jan.mapa(), false, "", "escala"), Tema.botao("Tirar do chão", func(): p.fazer("tirar"), false, "Tira árvores, pedras e telhados com um clique", "borracha")]))
	if ct == "vale": _reg("Distância entre os lugares", "mundo", "distancia", 0.1, 1.0, 0.05)
	if fo == "ilhas":
		_reg("Quantas ilhas", "mundo", "ilhas", 0.2, 4, 0.1); _reg("Tamanho das ilhas", "mundo", "ilha_tam", 0.2, 5, 0.1); _reg("Espaço entre elas", "mundo", "ilha_longe", 0.6, 4, 0.1); _reg("Diferença de altura", "mundo", "ilha_alt", 0, 4, 0.1)
		u._pilha("Formato", [["solta", "Soltas"], ["redonda", "Redondas"], ["comprida", "Compridas"], ["recortada", "Recortadas"], ["lua", "Meia-lua"]], func(): return _grupo("mundo").ilha_forma, func(v): _grava("mundo", "ilha_forma", v), 3)
	if fo == "astral": _reg("Planetas", "mundo", "planetas", 0, 3, 0.1, _nao); _reg("Deuses mortos", "mundo", "deuses", 0, 3, 0.25, _nao); _reg("Pedras no ar", "mundo", "pedras_ar", 0, 4, 0.1, _nao)
	if fo == "masmorra":
		_reg("Tamanho das salas", "mundo", "sala", 0.5, 2.5, 0.1); u._pilha("Corredores", [[1, "Estreitos"], [2, "Normais"], [3, "Largos"]], func(): return int(_grupo("mundo").corredor), func(v): _grava("mundo", "corredor", v)); _reg("Caminhos a mais", "mundo", "voltas", 0, 1, 0.05, _nao)
		u._pilha("Tamanho da masmorra", [[0, "Sem fim"], [3, "Pequena"], [6, "Média"], [12, "Grande"]], func(): return int(_grupo("mundo").limite), func(v): _grava("mundo", "limite", v), 2)
	if tp == "castelo": _reg("Tamanho do castelo", "mundo", "castelo", 0.7, 3, 0.1)
	if not fo in ["masmorra", "astral", "metropole"] and tp != "oceano": _sn("Terreno plano", "mundo", "plano"); if not _grupo("mundo").plano: if t.relevo > 0.0: _reg("Relevo", "mundo", "relevo", 0, 3, 0.1, _nao); if t.serra > 0.0: _reg("Montanhas", "mundo", "serra", 0, 2.5, 0.1, _nao)
	if fo == "" and not tp in ["oceano", "castelo"] and t.bio != "carta" or tp == "cidade": u._desliza("Cidades e vilas", 0, 6, 0.25, func(): var v: float = _grupo("mundo").cidades; return v if v >= 0.0 else float(t.cid), func(v): _grava("mundo", "cidades", v), _nao, true)
	if fo == "" or fo == "metropole":
		_sn("Casas com telhado", "mundo", "tetos"); _sn("Casas alinhadas à malha", "mundo", "alinha")
	if not fo in ["masmorra"] and tp != "oceano": dobra("Natureza", "natureza", func():
		_reg("Árvores e plantas", "mundo", "plantas", 0, 3, 0.1, _nao); _reg("Pedras", "mundo", "pedras", 0, 3, 0.1, _nao); _reg("Capim e flores", "mundo", "mato", 0, 3, 0.1, _nao); _reg("Ruínas", "mundo", "ruinas", 0, 6, 0.25, _nao)
		if fo == "" and tp != "mar": _sn("Caminhos", "mundo", "trilhas"))
	if not m().mundo.get("tirados", []).is_empty() or not m().mundo.get("sem_teto", []).is_empty() or not m().mundo.get("corte", {}).is_empty() or not m().mundo.get("cavas", []).is_empty(): u.corpo.add_child(Tema.botao("Devolver tudo o que foi tirado", func(): muda("Devolver tudo", func(): _grava("mundo", "tirados", []); _grava("mundo", "sem_teto", []); _grava("mundo", "corte", {}); _grava("mundo", "cavas", [])); u.remontar.call_deferred(), false, "", "desfazer"))
func entrar(k: String) -> void:
	var ia: bool = p.cena.mundo.ligado
	var d: Dictionary = m().mundo.duplicate()
	if d.get("tipo", "") != k: for x in ["tirados", "sem_teto", "corte", "cavas", "cidades"]: d.erase(x)
	muda("Mundo sem fim", func(): m().mundo = Mundo.PADRAO.merged(d, true).merged({"tipo": k}, true))
	if not ia: p.ver_tudo()
	u.remontar.call_deferred()

# ---------------------------------------------------------------- Luz, hora do dia, céu e efeitos
func luz() -> void:
	var l := func() -> Dictionary: return MesaCena.luzes_de(m())
	var mu: bool = p.cena.mundo.ligado; var tc: int = p.cena.mundo.tipo.ceu[2] if mu else 1; var h0 := func() -> float: return p.cena.hora()
	if not tc in [2, 4]:
		if not mu: u._liga("Escolher a hora do dia", func(): return l.call().hora >= 0.0, func(): var v: float = -1.0 if l.call().hora >= 0.0 else 12.0; muda("Hora do dia", func(): _grava("luzes", "hora", v)); u.remontar.call_deferred())
		if mu or l.call().hora >= 0.0:
			u._desliza("Hora do dia", 0, 23.95, 0.05, h0, func(v): _grava("luzes", "hora", v); p.cena._hora = -1.0, Tempo.texto)
			u._pilha("", Tempo.MOMENTOS, func(): return h0.call(), func(v): _grava("luzes", "hora", v); p.cena._hora = -1.0, 3)
			_reg("O tempo passa sozinho", "luzes", "corre", 0, 6, 0.25, func(v): return ("%.2f h por minuto" % v).replace(".", ",").replace(",00", "").replace(",50", ",5") if v > 0 else "Não")
		dobra("Céu e estrelas", "ceu", func():
			_reg("Quantas estrelas", "luzes", "estrelas", 0, 3, 0.05, _nao); _reg("Brilho das estrelas", "luzes", "estrela_brilho", 0, 3, 0.05); _reg("Tamanho das estrelas", "luzes", "estrela_tam", 0.4, 3, 0.05); _reg("Via Láctea", "luzes", "galaxia", 0, 2, 0.05, _nao); _reg("Estrelas cadentes", "luzes", "cadente", 0, 1, 0.05, _nao); _reg("Aurora", "luzes", "aurora", 0, 1.5, 0.05, _nao)
			if mu: _reg("Nuvens", "luzes", "nuvens", 0, 1, 0.05, _nao); _reg("Céu fechado", "luzes", "fechado", 0, 1, 0.05, _nao); _reg("Trovões", "luzes", "raios", 0, 1, 0.05, _nao)
			u._lado("Cor do alto", u._tinta(func(): return l.call().ceu_alto, func(v): _grava("luzes", "ceu_alto", v), "3f7fc8")); u._lado("Cor do horizonte", u._tinta(func(): return l.call().ceu_baixo, func(v): _grava("luzes", "ceu_baixo", v), "c6dcee")), true)
		dobra("Sol e lua", "sol", func():
			_reg("Força do sol", "luzes", "sol", 0, 4, 0.05, _nao); _reg("Tamanho do sol", "luzes", "sol_tam", 0.2, 6, 0.1); _reg("Força da lua", "luzes", "lua", 0, 4, 0.05, _nao); _reg("Tamanho da lua", "luzes", "lua_tam", 0.2, 8, 0.1)
			u._pilha("Fase da lua", [[0.0, "Cheia"], [0.25, "Crescente"], [0.5, "Nova"], [0.75, "Minguante"]], func(): return l.call().fase, func(v): _grava("luzes", "fase", v), 2)
			u._desliza("De onde vem", -180, 180, 2, func(): return l.call().giro, func(v): _grava("luzes", "giro", v), _gr); u._desliza("Altura no céu", 0, 89, 1, func(): return l.call().alto, func(v): _grava("luzes", "alto", v), func(v): return _gr(v) if v > 0 else "Pela hora")
			u._lado("Cor da luz", u._tinta(func(): return l.call().sol_cor, func(v): _grava("luzes", "sol_cor", v), "ffe0b0")))
	elif tc == 2: dobra("Estrelas", "ceu", func(): _reg("Quantas estrelas", "luzes", "estrelas", 0, 3, 0.05, _nao); _reg("Brilho das estrelas", "luzes", "estrela_brilho", 0, 3, 0.05); _reg("Tamanho das estrelas", "luzes", "estrela_tam", 0.4, 3, 0.05); _reg("Estrelas cadentes", "luzes", "cadente", 0, 1, 0.05, _nao), true)
	if mu and p.cena.mundo.tipo.agua == 1: u._pilha("Mar", [[0.0, "Calmo"], [1.0, "Normal"], [2.0, "Agitado"], [3.0, "Tormenta"]], func(): return float(l.call().mar), func(v): _grava("luzes", "mar", v), 2)
	if mu and p.cena.mundo.tipo.agua == 1: u.corpo.add_child(Tema.botao("Voltar para cima da água" if p.submersa() else "Ver debaixo da água", func(): p.mergulhar(); await p.get_tree().create_timer(0.4).timeout; u.remontar(), false, "Leva a câmera para dentro da água", "agua"))
	dobra("Claridade", "claro", func():
		u._escolhe("Jeito da luz", MesaCena.JEITOS.keys().map(func(k): return [k, MesaCena.JEITOS[k][0]]), func(): return l.call().jeito, func(v): _grava("luzes", "jeito", v))
		u._desliza("Luz geral", 0, 3, 0.05, func(): return m().luz, func(v): m().luz = v, _pct); _reg("Luz das sombras", "luzes", "amb", 0, 4, 0.05); u._lado("Cor das sombras", u._tinta(func(): return l.call().amb_cor, func(v): _grava("luzes", "amb_cor", v), "8890b0"))
		if mu: _reg("Neblina ao longe", "luzes", "neblina", 0, 4, 0.1, _nao)
		u.corpo.add_child(Tema.botao("Voltar à luz do cenário", func(): muda("Luz do cenário", func(): m().luzes = {}; m().luz = 1.0); p.cena._hora = -1.0; u.remontar.call_deferred(), false, "", "desfazer")), true)
	u._secao("No ar")
	u.corpo.add_child(u._duo_de([Tema.botao("Do cenário", func(): muda("Efeitos do cenário", func(): m().efeitos = {}; m().particulas = true); u.remontar(), false, "", "sol"), Tema.botao("Tirar tudo", func(): muda("Tirar os efeitos", func(): m().efeitos = {}; m().particulas = false); u.remontar(), false, "", "fechar")]))
	for x in Ar.EFEITOS: u._desliza(x[1], 0, 1, 0.05, func(): return float(MesaCena.efeitos_de(m()).get(x[0], 0.0)), func(v): var e := MesaCena.efeitos_de(m()).duplicate(); e[x[0]] = v; m().efeitos = e, _nao)
	_grade_pecas("Luzes", "luz"); _grade_pecas("Efeitos num lugar", "efeito")
	u.corpo.add_child(Tema.botao("Cair um raio", func(): p.fazer("raio"), true, "Clique no lugar onde ele deve cair", "raio"))
func _grade_pecas(t: String, c: String) -> void:
	u._secao(t); var g := GridContainer.new(); g.columns = 5; g.add_theme_constant_override("h_separation", 5); g.add_theme_constant_override("v_separation", 5); u.corpo.add_child(g)
	for i in Prontos.lista(): if i.cat == c and i.id != "pronto:olho": g.add_child(u.botao_foto(u._foto(i.id), i.nome, func(): p.colocar(i, "modelo"), 51))

# ---------------------------------------------------------------- Jogadores
func _lugar_de(x: Dictionary) -> Dictionary:
	for y in m().lugares.lista: if y.id == x.id: return y
	return x
func novo_lugar(nome: String, pj := "") -> void:
	var l: Array = m().lugares.lista; var c := "d83a34"; for k in [1, 6, 4, 3, 8, 2, 5, 9, 0, 10, 7, 11]: if not l.any(func(x): return x.cor == Pessoas.CORES[k][0]): c = Pessoas.CORES[k][0]; break
	l.append({"id": Dados.novo_id(), "nome": nome, "cor": c, "pj": pj})
func jogadores() -> void:
	var lg := func() -> Dictionary: return m().lugares
	var cabe: bool = m().forma == "retangular" and not p.cena.mundo.ligado
	if lg.call().lista.is_empty(): u.corpo.add_child(u.vazia("grupo", "Nenhum jogador ainda", "Cada um ganha uma cor e um lugar na mesa."))
	for x in lg.call().lista:
		var c := PanelContainer.new(); c.add_theme_stylebox_override("panel", Tema.caixa(Tema.CARTAO, 11, Tema.LINHA, 8, 7)); u.corpo.add_child(c); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); c.add_child(v); var h := HBoxContainer.new(); v.add_child(h); var acha := _lugar_de.bind(x)
		h.add_child(u.bolinha(p.cor_de(x.id), false, func(): u.pessoas.cores(x.id), 32)); var tx: LineEdit = u._texto(func(): return acha.call().nome, func(t): acha.call().nome = t, "Nome do jogador"); tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(tx)
		h.add_child(Tema.bt_icone("trancar", "O que este jogador pode fazer", func(): u.online.permissoes(x.id), 32)); h.add_child(Tema.bt_icone("lixo", "Tirar o jogador", func(): u.pessoas.tirar(x.id); u.remontar.call_deferred(), 32))
		var ps: Array = p.doc.pecas.values().filter(func(q): return q.lugar == x.id); var h2 := HBoxContainer.new(); v.add_child(h2); var t2 := Tema.rotulo("Sem token" if ps.is_empty() else ps[0].nome + (" e mais %d" % (ps.size() - 1) if ps.size() > 1 else ""), 15, Tema.SUAVE if ps.is_empty() else Tema.TINTA); t2.size_flags_horizontal = Control.SIZE_EXPAND_FILL; t2.clip_text = true; t2.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; h2.add_child(t2)
		if not ps.is_empty(): h2.add_child(Tema.bt_icone("acompanhar", "Ir até o token", func(): p.escolher([ps[0].id]); p.fazer("focar"), 32))
		h2.add_child(Tema.bt_icone("link", "Dar a peça escolhida a este jogador", func():
			if p.sel.is_empty(): u.aviso("Escolha uma peça na mesa primeiro."); return
			p.cada("Dar a peça", func(q): q.lugar = x.id); u.remontar.call_deferred(), 32))
	u.corpo.add_child(Tema.botao("Novo jogador", func(): muda("Novo jogador", func(): novo_lugar("Jogador %d" % (m().lugares.lista.size() + 1))); u.remontar.call_deferred(), true, "", "mais"))
	if p.liga.on: u.corpo.add_child(Tema.botao("Trazer os personagens do Guia", trazer, false, "Cria um lugar para cada personagem e liga os tokens que já estão na mesa", "guia"))
	u._secao("Mesas")
	if p.cena.mundo.ligado:
		var mz := func(k: String): return Mesinhas.de(m())[k]
		var poe := func(k: String, v): m().lugares.mesas = Mesinhas.de(m()).merged({k: v}, true)
		u._liga("Mesa de cada um, no alto", func(): return mz.call("on"), func(): muda("Mesas no alto", func(): poe.call("on", not mz.call("on"))); u.remontar.call_deferred())
		if not mz.call("on"): return
		u.corpo.add_child(u._duo_de([Tema.botao("Ir para a minha", func(): p.ir_para_mesa("mestre"), true, "", "mesa"), Tema.botao("Trazer para cá", func(): var c: Vector3 = p.cam.alvo; p.mudar_mesas("Trazer as mesas", func(): poe.call("x", snappedf(c.x, 3.0)); poe.call("z", snappedf(c.z, 3.0))), false, "As mesas vêm para cima do lugar que você está vendo", "importar")]))
		for x in [["Altura", "alto", 12, 400, "m"], ["Largura", "w", 6, 160, "quadrados"], ["Comprimento", "d", 4, 120, "quadrados"]]: u._medida(x[0], x[2], x[3], func(): return mz.call(x[1]), func(v): p.mudar_mesas(x[0] + " das mesas", func(): poe.call(x[1], v)), x[4])
		u.corpo.add_child(Tema.quebra("Puxe o pegador dourado de uma mesa para levá-la. Com Shift ela sobe e desce.")); u.corpo.add_child(Tema.botao("Juntar as mesas", func(): p.mudar_mesas("Juntar as mesas", func(): poe.call("pos", {})), false, "Todas voltam para perto da sua", "grupo"))
		dobra("Aparência das mesas", "mesinhas", func():
			var refaz := func(r: String, k: String, v): p.mudar_mesas(r, func(): poe.call(k, v)); u.remontar.call_deferred()
			u._pilha("Forma", [["retangular", "Retangular"], ["redonda", "Redonda"], ["oitavada", "Oitavada"]], func(): return mz.call("forma"), func(v): poe.call("forma", v), 3)
			u._escolhe("Borda", MesaFeita.BORDAS.keys().map(func(k): return [k, MesaFeita.BORDAS[k][0]]), func(): return mz.call("borda_tema"), func(v): poe.call("borda_tema", v); poe.call("borda_cor", MesaFeita.BORDAS[v][6]); poe.call("metal_cor", MesaFeita.BORDAS[v][7]))
			u._desliza("Largura da borda", 0.4, 3, 0.1, func(): return mz.call("borda_larg"), func(v): poe.call("borda_larg", v), func(v): return ("%.1f" % v).replace(".", ","))
			u._lado("Cor da borda", u._cor("Cor da borda", func(): return mz.call("borda_cor"), func(v): poe.call("borda_cor", v))); u._lado("Cor dos enfeites", u._cor("Cor dos enfeites", func(): return mz.call("metal_cor"), func(v): poe.call("metal_cor", v)))
			u._escolhe("Tampo", [["", "Feltro da cor de cada um"]] + MesaCena.MODELOS.keys().map(func(k): return [k, MesaCena.MODELOS[k][0]]), func(): return mz.call("modelo"), func(v): poe.call("modelo", v); poe.call("cor1", ""); poe.call("cor2", ""))
			if mz.call("modelo") != "": u._lado("Cor 1", u._tinta(func(): return mz.call("cor1"), func(v): poe.call("cor1", v), MesaCena.MODELOS[mz.call("modelo")][2])); u._lado("Cor 2", u._tinta(func(): return mz.call("cor2"), func(v): poe.call("cor2", v), MesaCena.MODELOS[mz.call("modelo")][3]))
			u._liga("Malha nas mesas", func(): return mz.call("malha"), func(): refaz.call("Malha das mesas", "malha", not mz.call("malha")))
			if mz.call("malha"): u._lado("Cor da malha", u._cor("Cor da malha", func(): return mz.call("malha_cor"), func(v): poe.call("malha_cor", v))); u._desliza("Força da malha", 0.02, 1, 0.02, func(): return mz.call("malha_forca"), func(v): poe.call("malha_forca", v), _pct)
			u._pilha("Embaixo", [["disco", "Disco voador"], ["pedra", "Pedra"], ["nada", "Nada"]], func(): return mz.call("casco") if mz.call("pedra") else "nada", func(v): poe.call("casco", v); poe.call("pedra", true), 3)
			u.corpo.add_child(Tema.botao("Voltar ao padrão", func(): p.mudar_mesas("Mesas no padrão", func(): for k in ["forma", "borda_tema", "borda_larg", "borda_cor", "metal_cor", "modelo", "cor1", "cor2", "malha", "malha_cor", "malha_forca", "pedra", "casco"]: poe.call(k, Mesinhas.PADRAO[k])); u.remontar.call_deferred(), false, "", "desfazer")))
		u._liga("Ver as mesas de longe", func(): return mz.call("longe"), func(): muda("Ver as mesas de longe", func(): poe.call("longe", not mz.call("longe"))); p.cena.mesinhas.mostrar(); p.cena.enxergar())
		u._liga("Jogadores veem a do Mestre", func(): return mz.call("mestre_a_vista"), func(): muda("Mesa do Mestre à vista", func(): poe.call("mestre_a_vista", not mz.call("mestre_a_vista"))))
		u._liga("Jogadores veem as dos outros", func(): return mz.call("jogadores_a_vista"), func(): muda("Mesas dos jogadores à vista", func(): poe.call("jogadores_a_vista", not mz.call("jogadores_a_vista"))))
		return
	if not cabe: u.corpo.add_child(Tema.quebra("Os lugares aparecem na mesa retangular.")); return
	u._liga("Mostrar os lugares", func(): return lg.call().on, func(): muda("Lugares na mesa", func(): lg.call().on = not lg.call().on); u.remontar.call_deferred())
	if not lg.call().on: return
	u.corpo.add_child(Tema.botao("Ir para o meu lugar", func(): p.ir_para_mesa("mestre"), true, "", "mesa"))
	u.corpo.add_child(Tema.quebra("Puxe os pegadores dourados da beira da mesa para aumentar cada área.")); u._medida("Lugar dos jogadores", 1, 60, func(): return lg.call().fundo, func(v): lg.call().fundo = v, "quadrados"); u._liga("Em volta da mesa", func(): return lg.call().get("volta", false), func(): muda("Lugares em volta", func(): lg.call().volta = not lg.call().get("volta", false)))
	u._secao("Área do Mestre"); u._liga("Área do Mestre", func(): return lg.call().mestre, func(): muda("Área do Mestre", func(): lg.call().mestre = not lg.call().mestre); u.remontar.call_deferred()); u._lado("Cor do Mestre", u._cor("Cor do Mestre", func(): return lg.call().get("cor_mestre", "f0c060"), func(v): lg.call().cor_mestre = v))
	if not lg.call().mestre: return
	var ar := func(k: String): return AreaMestre.de(m())[k] if k != "fundo" else MesaCena.medidas(m()).frente / 1.5
	var pa := func(k: String, v): m().lugares.area = AreaMestre.de(m()).merged({k: v}, true)
	u._medida("Tamanho", 2, 60, func(): return ar.call("fundo"), func(v): pa.call("fundo", v), "quadrados")
	u._liga("Esconder dos jogadores", func(): return ar.call("esconde"), func(): muda("Esconder a área do Mestre", func(): pa.call("esconde", not ar.call("esconde"))))
	u._escolhe("Muro", [["sem", "Sem muro"]] + MesaFeita.BORDAS.keys().filter(func(k): return k != "sem").map(func(k): return [k, MesaFeita.BORDAS[k][0]]), func(): return ar.call("muro"), func(v): pa.call("muro", v); pa.call("cor", ""); pa.call("metal", ""); u.remontar.call_deferred())
	u._medida("Altura do muro", 0.4, 15, func(): return ar.call("alto"), func(v): pa.call("alto", v), "m")
	if ar.call("muro") == "sem": return
	u._liga("Muro em toda a volta", func(): return ar.call("volta"), func(): muda("Volta do muro", func(): pa.call("volta", not ar.call("volta"))))
	u._lado("Cor do muro", u._tinta(func(): return ar.call("cor"), func(v): pa.call("cor", v), MesaFeita.BORDAS[ar.call("muro")][6])); u._lado("Cor dos enfeites", u._tinta(func(): return ar.call("metal"), func(v): pa.call("metal", v), MesaFeita.BORDAS[ar.call("muro")][7]))
func trazer() -> void:
	muda("Trazer os personagens", func():
		for x in p.liga.parte("camp").get("pj", []):
			var a: Array = m().lugares.lista.filter(func(y): return y.get("pj", "") == x.a)
			if a.is_empty(): novo_lugar(x.n, x.a); a = [m().lugares.lista[-1]]
			for q in p.doc.pecas.values(): if q.vinculo.get("k", "") == "pj" and q.vinculo.id == x.a: q.lugar = a[0].id
		m().lugares.on = true)
	u.remontar.call_deferred()

# ---------------------------------------------------------------- Névoa
func nevoa() -> void:
	var n := func() -> Dictionary: return m().nevoa
	u._liga("Névoa de guerra", func(): return n.call().on, func(): muda("Névoa de guerra", func(): n.call().on = not n.call().on); u.remontar.call_deferred())
	if not n.call().on: u.corpo.add_child(u.vazia("nevoa", "Esconda o que o grupo ainda não viu", "Ligar não cobre nada: você escolhe as áreas. Você enxerga através dela.")); return
	var pega := func(forma: String, limpa: bool, escura: bool): p.pincel.area = not forma in ["pincel", "quad"]; p.pincel.forma = forma; p.pincel.limpa = limpa; p.pincel.escura = escura; p.usar_ferramenta("nevoa")
	u._secao("Cobrir e revelar")
	u.corpo.add_child(u._duo_de([Tema.botao("Cobrir área", func(): pega.call("ret", false, false), true, "Arraste uma área com o mouse", "recortar"), Tema.botao("Revelar área", func(): pega.call("ret", true, false), false, "Arraste uma área com o mouse", "recortar")]))
	u.corpo.add_child(u._duo_de([Tema.botao("Contorno livre", func(): pega.call("laco", false, false), false, "Desenhe em volta do que quer cobrir", "pincel"), Tema.botao("Pincel", func(): pega.call("pincel", p.pincel.limpa, false), false, "Revela ou cobre à mão (%s)" % Atalhos.texto(Atalhos.tecla("nevoa")), "pincel")]))
	u.corpo.add_child(u._duo_de([Tema.botao("Revelar tudo", func(): tudo(true), false, "", "sol"), Tema.botao("Cobrir tudo", func(): tudo(false), false, "", "nevoa")]))
	u.corpo.add_child(u._duo_de([Tema.botao("Quadrado a quadrado", func(): pega.call("quad", false, false), false, "Cobre ou revela um quadrado da malha de cada vez", "malha"), Tema.botao("Recomeçar", func(): muda("Recomeçar a névoa", func(): p.cena.nevoa.recomecar(); p.cena.nevoa.guardar(m().nevoa)); p.cena.enxergar(), false, "Esquece o que as peças descobriram e volta ao que você cobriu", "desfazer")]))
	u._liga("Lembrar o que já foi visto", func(): return n.call().memoria, func(): muda("Memória da névoa", func(): n.call().memoria = not n.call().memoria)); u._liga("Ver como os jogadores", func(): return n.call().jogadores, func(): p.fazer("jogadores"))
	u._liga("Mostrar a forma do que está coberto", func(): return n.call().vulto, func(): muda("Formas na névoa", func(): n.call().vulto = not n.call().vulto))
	if p.cena.mundo.ligado: u._liga("Cobrir o mundo todo em volta", func(): return n.call().fora, func(): muda("Névoa no mundo todo", func(): n.call().fora = not n.call().fora))
	u._secao("Quem enxerga")
	u.corpo.add_child(Tema.botao("Pôr um olho revelador", func(): p.colocar(Prontos.info("pronto:olho"), "modelo"), false, "Flutua sobre a mesa e limpa a névoa em volta dele", "olho"))
	for id in p.doc.pecas:
		var q: Dictionary = p.doc.pecas[id]; var inf := PecaCena.info(q.item) if q.item != "" else {}; var vem := float(inf.get("revela", 0)); var r: float = q.revela if q.revela != 0.0 else vem; if r <= 0.0 and q.escuro <= 0.0 and not id in p.sel or q.tipo == "mapa": continue
		var acha := func() -> Dictionary: return p.doc.pecas.get(id, q)
		var h := HBoxContainer.new(); u.corpo.add_child(h); var t := Tema.rotulo(q.nome if q.nome != "" else str(inf.get("nome", "Peça")), 15, Tema.OURO if id in p.sel else Tema.TINTA, "b"); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; t.clip_text = true; h.add_child(t); h.add_child(Tema.bt_icone("acompanhar", "Ir até ela", func(): p.escolher([id]); p.fazer("focar"), 30))
		u._desliza("Enxerga até", 0, 60, 1, func(): return maxf(0.0, acha.call().revela if acha.call().revela != 0.0 else vem), func(v): acha.call().revela = v if v > 0 else -1.0 if vem > 0 else 0.0, func(v): return Malha.texto(v) if v > 0 else "Não revela")
		u._liga("A névoa volta quando sai", func(): return acha.call().olho_so, func(): p.editar("Olho da névoa", func(): acha.call().olho_so = not acha.call().olho_so)); u._liga("Vê através das paredes", func(): return acha.call().olho_passa, func(): p.editar("Olho da névoa", func(): acha.call().olho_passa = not acha.call().olho_passa))
		u._desliza("Abertura da vista", 0, 350, 10, func(): return acha.call().abre, func(v): acha.call().abre = v, func(v): return _gr(v) if v > 0 else "Toda a volta")
		u._desliza("Vê no escuro até", 0, 60, 1, func(): return acha.call().escuro, func(v): acha.call().escuro = v, func(v): return Malha.texto(v) if v > 0 else "Não")
	u._secao("Escuridão")
	u.corpo.add_child(Tema.quebra("Lugares sem luz. Tochas e lanternas clareiam em volta, as paredes fazem sombra, e quem vê no escuro enxerga até onde alcança.", 14))
	u.corpo.add_child(u._duo_de([Tema.botao("Escurecer área", func(): pega.call("ret", false, true), false, "Arraste a área que fica sem luz", "recortar"), Tema.botao("Clarear área", func(): pega.call("ret", true, true), false, "Arraste a área que volta a ter luz", "sol")]))
	u.corpo.add_child(u._duo_de([Tema.botao("Escurecer tudo", func(): tudo(false, true), false, "", "nevoa"), Tema.botao("Clarear tudo", func(): tudo(true, true), false, "", "sol")]))
	u._liga("Tochas e luzes clareiam", func(): return n.call().luzes, func(): muda("Luzes na escuridão", func(): n.call().luzes = not n.call().luzes); p.cena.enxergar())
	u._secao("Aparência"); u.corpo.add_child(Tema.pilula([["15171f", "Noite"], ["8d96a3", "Bruma"], ["3d2f63", "Arcana"], ["2c4a3a", "Pântano"], ["5a1f22", "Sangue"]], n.call().cor, func(k): muda("Cor da névoa", func(): n.call().cor = k), 13, 8)); u._desliza("Força para você", 0.1, 1, 0.05, func(): return n.call().forca, func(v): n.call().forca = v, _pct); u._lado("Cor", u._cor("Cor da névoa", func(): return n.call().cor, func(v): n.call().cor = v))
func tudo(limpa: bool, escura := false) -> void: muda(("Clarear tudo" if limpa else "Escurecer tudo") if escura else "Revelar tudo" if limpa else "Cobrir tudo", func(): p.cena.nevoa.tudo(limpa, escura); p.cena.nevoa.guardar(m().nevoa)); p.cena.enxergar()
