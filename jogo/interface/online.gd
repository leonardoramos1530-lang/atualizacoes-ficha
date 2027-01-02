class_name Online
extends RefCounted
# A janela "Jogar online": abrir a mesa para os amigos ou entrar na de alguém, com um código curto.

var p; var ui: Interface; var _v: VBoxContainer; var _ch := ""
func aberta() -> bool: return is_instance_valid(_v) and ui.modal != null and ui.modal.is_ancestor_of(_v)
func janela() -> void:
	_v = ui.abrir_janela("Jogar online", 620); _v.name = "online"; _ch = ""; refazer()
func _chave() -> String: var r: Rede = p.rede; return str([r.papel, r.estado, r.porque, r.codigo, r.perto, r.lugar, r.gente.values().map(func(g): return [g.nome, g.lugar]), p.doc.mesa.lugares.lista.map(func(x): return [x.id, x.nome, x.cor])])
func refazer() -> void:
	if not aberta(): return
	var c := _chave(); if c == _ch: return
	_ch = c; while _v.get_child_count() > 1: var x := _v.get_child(1); _v.remove_child(x); x.queue_free()
	var r: Rede = p.rede
	if r.papel == "": _escolher()
	elif r.sou_mestre(): _mestre(r)
	else: _jogador(r)
func _bloco(ic: String, t: String, d: String) -> VBoxContainer:
	var c := PanelContainer.new(); c.add_theme_stylebox_override("panel", Tema.caixa(Tema.CARTAO, 12, Tema.LINHA, 16, 14)); _v.add_child(c); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); c.add_child(v)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); v.add_child(h); h.add_child(Tema.quadro(ic, 42)); var tv := VBoxContainer.new(); tv.add_theme_constant_override("separation", 0); tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(tv); tv.add_child(Tema.quebra(t, 18, Tema.TINTA, "b")); if d != "": tv.add_child(Tema.quebra(d, 15))
	return v
func _escolher() -> void:
	var a := _bloco("mesa", "Abrir a mesa para os amigos", "Você é o Mestre. Sai um código para mandar a quem vai jogar."); var b := Tema.botao("Abrir a mesa", func(): p.rede.abrir(), true, "", "grupo"); b.name = "abrir_online"; a.add_child(b)
	var e := _bloco("grupo", "Entrar numa mesa", "Use o código que o Mestre mandou."); var l1 := LineEdit.new(); l1.name = "nome_online"; l1.placeholder_text = "Seu nome"; l1.max_length = 24; l1.text = str(Dados.cfg.rede_nome); e.add_child(l1); var l2 := LineEdit.new(); l2.name = "codigo_online"; l2.placeholder_text = "Código, como TB-7KQ2M-X9PDT"; l2.max_length = 400; l2.text = str(Dados.cfg.rede_ultimo); e.add_child(l2)
	var er := Tema.quebra("", 15, Color("ff8a7a")); er.visible = false
	var vai := func():
		var c := Cofre.limpo(l2.text); er.visible = true
		if l1.text.strip_edges() == "": er.text = "Escreva o seu nome."; l1.grab_focus(); return
		if c == "": er.text = "Este código é da mesa da Ficha. O do tabuleiro começa com T." if Cofre.da_ficha(l2.text) else "O código não está completo. Ele tem este jeito: TB-7KQ2M-X9PDT."; l2.grab_focus(); return
		er.visible = false; var n := l1.text.strip_edges(); p.antes_de_sair(func(): p.rede.entrar(c, n); janela())
	l1.text_submitted.connect(func(_t): l2.grab_focus()); l2.text_submitted.connect(func(_t): vai.call()); e.add_child(er); var b2 := Tema.botao("Entrar", vai, true, "", "ir"); b2.name = "entrar_online"; e.add_child(b2)
	_v.add_child(Tema.quebra("Os gráficos e o desempenho são de cada um: o que o Mestre usa não pesa no PC de quem joga.", 14))
func _sinal(r: Rede) -> void:
	var t: String = {"ligando": "Ligando…", "aberta": "Mesa aberta", "entrando": "Procurando a mesa…", "dentro": "Na mesa", "religando": "Religando…"}.get(r.estado, ""); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 9); _v.add_child(h); var l := Tema.rotulo("●", 16, Tema.VERDE if r.online() else Color("f0c060")); h.add_child(l); h.add_child(Tema.rotulo(t, 17, Tema.TINTA, "b"))
	if r.porque != "": _v.add_child(Tema.quebra(r.porque, 15, Color("ffb070")))
func _mestre(r: Rede) -> void:
	_sinal(r)
	if r.estado == "ligando": _v.add_child(Tema.botao("Cancelar", func(): r.fechar(), false, "", "fechar")); return
	var c := _bloco("link", r.codigo, "Mande este código só para quem vai jogar."); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); c.add_child(h)
	h.add_child(Tema.botao("Copiar o código", func(): DisplayServer.clipboard_set(r.codigo); ui.aviso("Código copiado."), true, "", "copiar")); h.add_child(Tema.botao("Trocar o código", func(): ui.perguntar("Trocar o código?", "Quem está na mesa sai e precisa do código novo.", [["Trocar", func(): r.outro_codigo(); janela()], ["Cancelar", func(): janela()]]), false, "O antigo deixa de valer", "virar"))
	_v.add_child(Tema.rotulo("Quem está na mesa", 17, Tema.TINTA, "b"))
	if r.gente.is_empty(): _v.add_child(Tema.quebra("Ninguém entrou ainda.", 15))
	for g in r.gente.values():
		var q := HBoxContainer.new(); q.add_theme_constant_override("separation", 9); _v.add_child(q); q.add_child(Tema.rotulo("●", 18, Color(p.cor_de(g.lugar)))); var n := Tema.rotulo(g.nome, 16); n.size_flags_horizontal = Control.SIZE_EXPAND_FILL; n.clip_text = true; q.add_child(n)
		var o := OptionButton.new(); o.focus_mode = Control.FOCUS_NONE; o.tooltip_text = "O lugar desta pessoa: as peças dele são dela"; var ls: Array = p.doc.mesa.lugares.lista; for x in ls: o.add_item(str(x.nome).left(22))
		o.selected = ls.map(func(x): return x.id).find(g.lugar); o.item_selected.connect(func(k): r.mudar_lugar(g.id, ls[k].id)); q.add_child(o); q.add_child(Tema.botao(_nome_jeito(g.lugar), func(): permissoes(g.lugar), false, "O que esta pessoa pode fazer na mesa", "trancar")); q.add_child(Tema.bt_icone("fechar", "Tirar da mesa", func(): r.expulsar(g.id)))
	var h3 := HBoxContainer.new(); h3.add_theme_constant_override("separation", 8); _v.add_child(h3); h3.add_child(Tema.botao("Quem entrar pode: " + _nome_jeito(""), func(): permissoes(""), false, "O que um jogador novo já entra podendo fazer", "grupo"))
	var mm := Tema.liga(Dados.cfg.rede_mao, func(s): Dados.cfg.rede_mao = s; Dados.salvar_cfg()); mm.text = "Os jogadores veem a minha mão"; _v.add_child(mm)
	var gd := Tema.liga(Dados.cfg.rede_guardar, func(s): Dados.cfg.rede_guardar = s; Dados.salvar_cfg()); gd.text = "Lembrar das peças que eles trazem (%s MB)" % str(snappedf(Pacote.tamanho_guardado() / 1048576.0, 0.1)).replace(".", ","); _v.add_child(gd)
	var li := Tema.liga(r.riscar, func(s): r.por_riscar(s)); li.text = "Os jogadores podem desenhar na mesa"; _v.add_child(li)
	_v.add_child(Tema.quebra("Para alguém mover uma peça, clique nela com o botão direito e escolha \"Dar a um jogador\". O que está oculto ou na névoa não chega a eles.", 14))
	_v.add_child(Tema.botao("Fechar a mesa online", func(): ui.perguntar("Fechar a mesa online?", "Os jogadores saem. A mesa continua aberta aqui.", [["Fechar", func(): r.fechar()], ["Cancelar", func(): janela()]]), false, "", "fechar"))
static func _nome_do(k: String) -> String:
	for j in Permissao.JEITOS: if j[0] == k: return j[1]
	return "Do seu jeito"
func _nome_jeito(l: String) -> String: return _nome_do(Permissao.jeito({"pode": p.doc.mesa.lugares.get("padrao", {})} if l == "" else Permissao.lugar(p.doc.mesa, l)))
# O que uma pessoa pode fazer. l = "" é o que vale para quem ainda vai entrar.
func permissoes(l: String) -> void:
	var x: Dictionary = {"nome": "Quem entrar", "pode": p.doc.mesa.lugares.get("padrao", {})} if l == "" else Permissao.lugar(p.doc.mesa, l); if x.is_empty(): return
	var v := ui.abrir_janela("%s pode" % x.nome, 620, func(): janela()) if p.rede.papel != "" else ui.abrir_janela("%s pode" % x.nome, 620); var d := Permissao.de(x)
	var at := Permissao.jeito(x); v.add_child(Tema.pilula(Permissao.JEITOS.map(func(j): return [j[0], j[1]]), at, func(k): p.rede.permitir(l, Permissao.do_jeito(k)); permissoes.call_deferred(l), 15, 12))
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 22); g.add_theme_constant_override("v_separation", 4); v.add_child(g)
	for t in Permissao.TODAS:
		var b := Tema.liga(d[t[0]] == true, func(s): var n := Permissao.de(x); n[t[0]] = s; x.pode = n; p.rede.permitir(l, n); permissoes.call_deferred(l)); b.text = t[1]; b.disabled = d.mestre == true and t[0] != "mestre"; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.add_child(b)
	if l != "":
		var mo := Tema.liga(not x.get("mao_oculta", false), func(s): p.editar("Mão do jogador", func(): for y in p.doc.mesa.lugares.lista: if y.id == l: y.mao_oculta = not s)); mo.text = "Os outros jogadores veem a mão desta pessoa"; v.add_child(mo)
	v.add_child(Tema.quebra("Você sempre vê a mão de todos. Quem confere cada pedido é o seu PC, e tudo o que eles mudam dá para desfazer.", 14))
func _jogador(r: Rede) -> void:
	_sinal(r)
	if r.estado == "dentro":
		var ns := ["Mestre"] + r.perto.values(); _v.add_child(Tema.quebra("Na mesa: " + ", ".join(PackedStringArray(ns)) + ".", 16)); _v.add_child(Tema.quebra("Você pode: " + ", ".join(PackedStringArray(Permissao.TODAS.filter(func(t): return r.tenho(t[0])).map(func(t): return str(t[1]).to_lower()))) + ". As suas peças têm o aro da sua cor. Os arquivos da mesa ficam só na memória e somem quando você sai.", 15))
	else: _v.add_child(Tema.quebra("O Mestre precisa estar com a mesa aberta.", 15))
	_v.add_child(Tema.botao("Sair da mesa" if r.estado == "dentro" else "Cancelar", func(): r.fechar(), false, "", "fechar"))
