extends Node3D
# Controle do tabuleiro: liga documento, cena 3D, câmera, importador e interface. Mouse, teclado, arquivos e ferramentas.

var doc := Documento.new()
var cena := MesaCena.new()
var cam := CameraMesa.new()
var imp := Importador.new()
var mini := Miniaturas.new()
var ui: Interface
var liga = Ligacao.new()
var combate := Combate.new()
var mao := Mao.new()
var rede := Rede.new()
var traco := {"cor": "ffb020", "larg": 0.14, "apaga": false, "forma": "livre", "cheio": 0.0, "tr": false}; var _ini_r := Vector3.ZERO; var _risco := {}      # o lápis da mesa
var sobre_peca := ""             # a peça debaixo do mouse
var sel: Array = []
var copiadas := []
var ferramenta := "mover"
var colocando := {}              # {item, tipo, no}
var gesto := ""                  # mover, caixa, orbitar, arrastar, medir
var g_ini := Vector2.ZERO; var g_mundo := Vector3.ZERO; var g_origem := {}; var g_lider := ""; var g_andou := false; var g_somar := false
var regua := []                  # dois pontos do mundo
var _rec := 0.0; var _cam_ant := Transform3D()
var _capa: SubViewport
var testando := false; var roteiro := ""
var salva_uma_vez := false

func _ready() -> void:
	var pasta := ""; var guia := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("dados="): pasta = a.substr(6)
		if a.begins_with("guia="): guia = a.substr(5)
		if a in ["testes", "testes_guia", "ver", "vitrine", "tempos", "telas", "tom", "fotos", "novos", "cenas", "pecas", "rede", "rede_muitos", "leve", "prova", "modelos", "extremo"]: testando = true; roteiro = a
	Dados.iniciar(pasta)
	if not testando and not Dados.cfg.get("viu_pc", false):      # primeira vez num PC com pouca memória: já começa leve
		Dados.cfg.viu_pc = true; var me: int = OS.get_memory_info().physical
		var q := Dados.sugerida(me, OS.get_processor_count(), RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU)
		if q != "": Dados.cfg.qualidade = q; Dados.cfg.merge(Dados.QUALIDADES[q], true); Dados.cfg.economico = q in ["fraca", "baixa"]
		Dados.salvar_cfg()
	if "primeira" in OS.get_cmdline_user_args() and not Dados.cfg.economico: _relancar(); get_tree().quit(); return      # o JOGAR abre leve na primeira vez; este PC aguenta mais
	if Dados.cfg.get("economico", false) and not testando and RenderingServer.get_current_rendering_method() != "gl_compatibility" and not "economico" in OS.get_cmdline_user_args():
		OS.create_process(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"), "--rendering-method", "gl_compatibility", "--", "economico"] + Array(OS.get_cmdline_user_args())); get_tree().quit(); return
	if testando: Dados.cfg.continua = false
	get_window().min_size = Vector2i(1280, 720); get_window().title = "Tabuleiro " + Atualiza.NOME; Tema.definir(Tema.minhas())
	cena.doc = doc; add_child(cena); add_child(cam); cam.trocou.connect(_limites); add_child(imp); add_child(mini)
	combate.p = self; combate.liga = liga; cena.add_child(combate); add_child(liga); mao.p = self; add_child(mao); rede.p = self; add_child(rede); rede.mudou.connect(func(): if ui: ui.rede_mudou())
	_camada = CanvasLayer.new(); add_child(_camada); ui = Interface.new(); ui.p = self; _camada.add_child(ui); mao.iniciar()
	combate.iniciar(); liga.mudou.connect(func(k): if k == "cor": _cores(liga.parte("cor"))); liga.iniciar(guia); liga.disse.connect(func(x, tp): ui.aviso(x, tp in ["erro", "aviso"])); liga.frente.connect(func(): get_window().move_to_foreground())
	if not liga.ouvindo and not testando: ui.aviso("O tabuleiro já está aberto em outra janela. Esta não se liga ao Guia.", true)
	doc.mudou.connect(_mudou); get_window().files_dropped.connect(_soltou)
	imp.andou.connect(func(_x): ui.andamento()); imp.pronto.connect(_importou)
	imp.falhou.connect(func(p, e): ui.andamento(); ui.aviso("%s não entrou. %s" % [p.nome, _motivo(e)], true))
	mini.pronta.connect(func(id): ui.miniatura(id))
	cena.clima.trovejou.connect(func(_v, d): get_tree().create_timer(minf(d / 180.0, 2.5)).timeout.connect(func(): mao.som("raio", clampf(1.2 - d / 420.0, 0.2, 1.0))))
	aplicar_cfg(); _mudou(); ver_tudo(); cam.pular()
	for i in Dados.itens():
		if i.tipo in ["modelo", "token"] and not FileAccess.file_exists(Dados.pasta_item(i.id) + "/miniatura.png"): mini.pedir(i.id)
	_aquecer(); _vigia = 4.0
	if testando: var t = load("res://testes/%s.gd" % roteiro).new(); t.p = self; add_child(t); return
	var rec := Dados.recuperacoes()
	if not rec.is_empty(): ui.perguntar("Recuperar a mesa?", "\"%s\" fechou sem salvar." % rec[0].nome, [["Recuperar", func(): abrir(rec[0].id, "recuperacao.json")], ["Descartar", func(): Dados.descartar_recuperacao(rec[0].id); _abrir_ultima()]])
	else: _abrir_ultima()
	ui.cortina(); atualiza = Atualiza.new(); add_child(atualiza); get_tree().create_timer(4.0).timeout.connect(func(): atualiza.iniciar(self))

# O Guia contou as cores dele: a interface inteira se refaz com elas.
var _camada: CanvasLayer; var _cor_nova := false
func _cores(c: Dictionary) -> void:
	if c.is_empty(): return
	Dados.cfg.cores = c; Dados.salvar_cfg()
	if Tema.definir(Tema.minhas()): _cor_nova = true
# O Mestre mexeu nas cores daqui: refaz tudo e volta para a janela onde ele estava.
func cores_novas() -> void:
	Dados.salvar_cfg(); Tema.definir(Tema.minhas()); refazer_ui(); ui.jan._cat = "visual"; if not ui.jan.flut.has("opcoes"): ui.jan.config()
func refazer_ui() -> void:
	_cor_nova = false; var ab = ui.aba; var velha = ui; ui = Interface.new(); ui.p = self; ui.aba = ab; for k in ["painel", "tudo_oculto", "objetos", "cat"]: ui.set(k, velha.get(k))
	var soltas: Array = velha.jan.flut.keys(); ui.jan._cat = velha.jan._cat
	velha.visible = false; _camada.remove_child(velha); velha.queue_free(); _camada.add_child(ui); ui.atualizar(); ui.comb.mudou("tudo"); mao.refazer(); ui.jan.reabrir(soltas)

func _abrir_ultima() -> void:
	if Dados.cfg.ultima_mesa != "" and Dados.abrir_mesa(Dados.cfg.ultima_mesa) != null: abrir(Dados.cfg.ultima_mesa)

# Desenha uma vez, escondido debaixo da mesa, tudo o que uma peça usa: assim a primeira não engasga.
func _aquecer() -> void:
	var i := Image.create(32, 32, false, Image.FORMAT_RGBA8); i.fill_rect(Rect2i(8, 8, 16, 16), Color.WHITE); var r := Recorte.preparar(i, false, 0.2); Recorte.na_memoria("aquece", r, null); var n := Node3D.new(); cena.add_child(n); n.position = Vector3(0, 0.3, 0); n.scale = Vector3.ONE * 0.02
	for f in ["figura", "recorte", "redonda", "quadrada"]:
		for tr in [0.0, 0.5]:
			var c := Node3D.new(); n.add_child(c); TokenMalha.montar(c, Recorte.medidas(r, null).merged({"id": "aquece", "formato": f, "borda": 0.03}), 1.0, 1.0, Color.BLACK)
			for m in c.find_children("*", "GeometryInstance3D", true, false): TokenMalha.opacidade(m, 1.0 - tr)
	# e os materiais de um modelo importado, na mesa e na máquina de fotos
	var tx := ImageTexture.create_from_image(i); var bm := BoxMesh.new(); var mt := []
	for k in 4:
		var s := StandardMaterial3D.new(); if k > 0: s.albedo_texture = tx
		if k > 1: s.normal_enabled = true; s.normal_texture = tx
		if k > 2: s.roughness_texture = tx; s.metallic_texture = tx
		mt.append(s)
	for s in mt: var a := MeshInstance3D.new(); a.mesh = bm; a.material_override = s; n.add_child(a)
	await mini.aquecer(mt, bm)
	for k in 4: await get_tree().process_frame
	n.queue_free(); for k in ["", "/campo", "/masc"]: PecaCena.texs.erase("aquece" + k)
	TokenMalha.esquecer("aquece")
func _motivo(e: String) -> String:
	if "Python" in e: return e
	if "triângulos" in e or "sem malha" in e: return "O arquivo não tem nenhuma forma 3D."
	return "O arquivo está com defeito ou é de um formato que o conversor não lê."

func _mudou() -> void:
	sel = sel.filter(func(i): return doc.pecas.has(i)); cena.escolhidas = sel; cena.atualizar(); _limites(); _lembrar(); if ui: ui.atualizar(); ui.sobre.queue_redraw(); combate.pintar(); ui.comb.mudou("mesa")

# O que as peças descobriram na névoa fica guardado na mesa, sem ocupar um desfazer.
func _lembrar() -> void:
	if rede.sou_jogador(): cena.nevoa.suja = false; return
	if cena.nevoa.suja: cena.nevoa.suja = false; cena.nevoa.guardar(doc.mesa.nevoa)
# Até onde a câmera vai: depende do tamanho da mesa e do cenário em volta.
func _limites() -> void:
	var x := MesaCena.medidas(doc.mesa); var mu: bool = cena.mundo.ligado; var esc := maxf(x.W / 2.7, x.D / 2.0); cam.chao = cena.solo if mu else Callable(); cam.sala = {}
	if cam.modo == "ultra": cam.chao = Callable(); cam.longe = 4000.0; cam.alcance = maxf(Mundo.alcance() * 1.6 if mu else 0.0, esc * 110.0 + 400.0); cam.anda = AABB(Vector3(-60000, -3000, -60000), Vector3(120000, 6000, 120000)); return
	if mu and cena.mesinhas.em != "": var t := cena.mesinhas.qual_id(cena.mesinhas.em); var y: float = t.c.y; cam.chao = func(_x, _z): return y; cam.longe = 70.0; cam.alcance = Mundo.alcance() * 1.6; cam.anda = AABB(Vector3(-50000, 0, -50000), Vector3(100000, 80, 100000)); return
	if mu: var a = Mundo.alcance(); cam.longe = a * 0.55; cam.alcance = a * 1.6; cam.anda = AABB(Vector3(-50000, 0, -50000), Vector3(100000, 80, 100000)); return
	var l: Dictionary = cena.cenario.limite; cam.alcance = esc * 110.0 + 80.0; cam.longe = maxf(12.0, maxf(x.W, x.D) * 4.0); cam.anda = AABB(Vector3(x.cx - x.W * 0.7, 0, x.cz - x.D * 0.7), Vector3(x.W * 1.4, maxf(6.0, esc * 1.6), x.D * 1.4))
	if Dados.cfg.cam_solta or l.is_empty(): return
	var c: Vector3 = cena.cenario.position; cam.sala = {"caixa": AABB(l.caixa.position + c, l.caixa.size)} if l.has("caixa") else l
func ver_tudo() -> void:
	var x := MesaCena.medidas(doc.mesa); if cena.mundo.ligado: x.W = 36.0; x.D = 24.0
	cam.enquadrar(x.W, x.D); cam.alvo = Vector3(x.cx, 0, x.cz)

# Com algo se mexendo na mesa o programa não cochila entre um quadro e outro: é isso que fazia a animação tremer.
var atualiza: Atualiza; var _vivo := false; var _tv := 0.0
# Longe ou fora da vista: o que não daria nem dois pontos na tela não se desenha, e o que ninguém vê não gasta animação.
var _tmi := 0.0
func _miudas(dt: float) -> void:
	_tmi -= dt; if _tmi > 0.0: return
	_tmi = 0.25; var c := cam.cam; var h := get_viewport().get_visible_rect().size.y; var on: bool = Dados.cfg.longe_leve; var orto := c.projection == Camera3D.PROJECTION_ORTHOGONAL; var k := h / (2.0 * tan(deg_to_rad(c.fov) * 0.5)); var v := c.global_position
	for id in cena.nos:
		var n: PecaCena = cena.nos[id]; var t := maxf(n.lado, n.altura); var q := (t * h / c.size if orto else t * k / maxf(0.5, n.global_position.distance_to(v) - t * 0.5)) if on else 9999.0
		var m: bool = q < 2.2 and not id in sel and n.luz == null; if m != n.miuda: n.miuda = m; n._ver()
		n.repousar(on and n.visible and (q < 26.0 or c.is_position_behind(n.global_position + (n.global_position - v).normalized() * t * 2.0)), q)
func _ritmo(dt: float) -> void:
	_miudas(dt)
	_tv -= dt; if _tv > 0.0 or testando: return
	_tv = 0.3; var v: bool = not Dados.cfg.parado and (cena.treme or cena.mundo.ligado or cena.ar.vivo() or cena.clima.is_processing() or cena.nevoa.ligada or cena.nos.values().any(func(n): return n.anima()))
	if v != _vivo: _vivo = v; OS.low_processor_usage_mode = not v
# Segurar os quadros: mede quanto o quadro custa de verdade e baixa ou devolve a nitidez aos poucos.
var _escala := 1.0; var _custo := 0.0; var _tq := 0.0; var _nq := 0; var _qps := 0; var _tm := 0.0
func _segurar(dt: float) -> void:
	_tm += dt; _nq += 1
	if _tm >= 0.5: _qps = roundi(_nq / _tm); _nq = 0; _tm = 0.0; if Dados.cfg.mostra_fps and ui: ui.sobre.queue_redraw()
	if not (Dados.cfg.manter or Dados.cfg.mostra_fps): return
	var r := get_viewport().get_viewport_rid(); _custo = lerpf(_custo, maxf(RenderingServer.viewport_get_measured_render_time_gpu(r), RenderingServer.viewport_get_measured_render_time_cpu(r) + RenderingServer.get_frame_setup_time_cpu()), 0.1)
	_tq += dt; if not Dados.cfg.manter or _tq < 0.6: return
	_tq = 0.0; var alvo := 1000.0 / float(quadros() if quadros() > 0 else 60); var n := _escala
	if _custo > alvo * 0.92: n = maxf(0.5, _escala - 0.07)
	elif _custo < alvo * 0.62: n = minf(1.0, _escala + 0.04)
	if n != _escala: _escala = n; get_viewport().scaling_3d_scale = clampf(Dados.cfg.render * _escala, 0.35, 2.0); _bordas(get_viewport())
func quadros() -> int:
	var f := int(Dados.cfg.fps); var hz := DisplayServer.screen_get_refresh_rate()
	if not Dados.cfg.vsync or hz < 30.0: return f
	return 0 if f == 0 or f >= hz - 2.0 else roundi(hz / maxf(1.0, roundf(hz / f)))

func aplicar_cfg() -> void:
	var c := Dados.cfg; var v := get_viewport(); var e := cena.ambiente.environment; var s := int(c.sombras)
	cena.luz.shadow_enabled = s > 0; _bordas(v); v.scaling_3d_scale = clampf(c.render * _escala, 0.35, 2.0); RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), c.manter or c.mostra_fps)
	v.mesh_lod_threshold = c.detalhe; v.positional_shadow_atlas_size = [0, 1024, 2048, 4096, 4096][s]; cena.grafico()      # sem sombra, nada fica reservado para ela
	RenderingServer.directional_shadow_atlas_set_size([1024, 1024, 2048, 4096, 8192][s], s < 4); RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][s])
	OS.low_processor_usage_mode = not testando and not _vivo; Engine.max_fps = quadros() if not testando else 0; get_window().content_scale_factor = c.letra; cam.cam.fov = c.campo; Tema.vidro()
	if not testando:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if c.vsync else DisplayServer.VSYNC_DISABLED); var w := get_window()
		if c.tela_cheia and w.mode != Window.MODE_FULLSCREEN: w.mode = Window.MODE_FULLSCREEN
		elif not c.tela_cheia and w.mode == Window.MODE_FULLSCREEN: w.mode = Window.MODE_MAXIMIZED
# Bordas lisas. A oclusão e os reflexos precisam de um desenho à parte da cena, e em algumas placas ele sai preto, aos quadradinhos, junto com o MSAA. Com eles ligados as bordas ficam por conta do SMAA.
func _bordas(v: Viewport) -> void:
	var c := Dados.cfg; var extra: bool = not Mundo.ECO and not seguro and (c.oclusao or c.gi or c.ssr)
	v.msaa_3d = {0: Viewport.MSAA_DISABLED, 2: Viewport.MSAA_2X, 4: Viewport.MSAA_4X, 8: Viewport.MSAA_8X}[int(c.msaa) if not extra else 0]; v.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if extra and int(c.msaa) > 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if not Mundo.ECO and c.render * _escala < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR; if not Mundo.ECO: v.texture_mipmap_bias = -0.25 if int(c.nivel) > 0 else 0.0
# O vigia: depois de mudar os gráficos, olha uma foto pequena da tela. Se ela saiu quase toda preta com a cena clara o bastante, desliga o que costuma causar isso e avisa.
static var seguro := false
var _vigia := -1.0
func _vigiar(dt: float) -> void:
	if _vigia < 0.0: return
	_vigia -= dt; if _vigia > 0.0 or testando and not has_meta("vigia"): return
	_vigia = -1.0; if Mundo.ECO or seguro or not (Dados.cfg.oclusao or Dados.cfg.gi or Dados.cfg.ssr or Dados.cfg.brilho): return
	if preta(get_viewport().get_texture().get_image()): seguro = true; cena.grafico(); _bordas(get_viewport()); ui.aviso("A sua placa de vídeo desenhou a tela com defeito. Desliguei a oclusão e os reflexos.", true)
static func preta(i: Image) -> bool:
	if i == null or i.is_empty(): return false
	i.resize(64, 36, Image.INTERPOLATE_NEAREST); i.convert(Image.FORMAT_RGB8); var d := i.get_data(); var n := 0
	for k in range(0, d.size(), 3): if d[k] + d[k + 1] + d[k + 2] <= 2: n += 1
	return n > 64 * 36 * 0.30
func cfg_mudou(ch: String) -> void:
	Dados.salvar_cfg(); aplicar_cfg()
	if ch.begins_with("mao"): mao.refazer()
	if ch in ["qualidade", "sombras", "parado", "economico", "nivel", "pedacos", "visao", "mato", "particulas", "arvores_longe", "lampadas", "vento", "densidade"]: cena.de_novo()
	if ch == "luzes": cena.acender()
	if ch in ["qualidade", "textura"]: PecaCena.reler_imagens(); for n in cena.nos.values(): n._feito = ""
	if ch == "textura": cena.de_novo()
	if ch == "token_nitidez": for n in cena.nos.values(): n._feito = ""
	if ch == "token_nitidez": cena.de_novo()
	if ch == "longe_leve" and not Dados.cfg.longe_leve: for n in cena.nos.values(): n.miuda = false; n._ver(); n.repousar(false, 9999.0)
	_escala = 1.0; _vigia = 1.5
	if ch == "cam_solta": _limites()
	if ch == "som": mao.som("solta")
	ui.sobre.queue_redraw(); ui.atualizar(); ui.comb.mudou("mesa"); cam._por()
func graficos(passo: int) -> void:
	var k := Dados.NIVEIS.find(Dados.cfg.qualidade); var n := clampi(k + passo, 0, Dados.NIVEIS.size() - 1)
	if n == k: ui.aviso("Já é o mais leve." if passo < 0 else "Já é o mais bonito."); return
	qualidade(Dados.NIVEIS[n]); ui.aviso("Gráficos: %s. Só neste PC." % Dados.NOME_NIVEL[Dados.cfg.qualidade])
func qualidade(k: String) -> void: Dados.cfg.merge(Dados.QUALIDADES[k], true); Dados.cfg.qualidade = k; cfg_mudou("qualidade"); if ui.jan.flut.has("opcoes") and is_instance_valid(ui.jan.flut.opcoes): ui.jan.config()
func cfg_padrao() -> void:
	for k in Dados.CFG_PADRAO: if not k in ["atalhos", "guia_senha", "modelos", "ultima_mesa", "cores"] and not k.begins_with("rede_"): Dados.cfg[k] = Dados.de_fabrica(k)
	cfg_mudou("mao"); cores_novas()
# Experimenta da qualidade maior para a menor e fica com a primeira que roda lisa.
func medir_pc() -> void:
	var antes: String = Dados.cfg.qualidade; var g := cam.giro; var r := {}
	for q in ["ultra", "maxima", "alta", "media", "baixa", "minima", "fraca"]:
		ui.aviso("Testando a qualidade %s…" % Dados.NOME_NIVEL[q].to_lower()); Dados.cfg.merge(Dados.QUALIDADES[q], true); Dados.cfg.qualidade = q; aplicar_cfg(); cena.de_novo(); Engine.max_fps = 0; OS.low_processor_usage_mode = false; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		for k in 25: await get_tree().process_frame
		var t := Time.get_ticks_usec(); var n := 0
		while Time.get_ticks_usec() - t < 1200000: cam.giro += 1.0; n += 1; await get_tree().process_frame
		r[q] = n / 1.2
		if r[q] >= (90.0 if q == "ultra" else 75.0) or q == "fraca": break
	cam.giro = g; cfg_mudou("qualidade"); ui.aviso("Ficou na qualidade %s: %d quadros por segundo sem limite." % [Dados.NOME_NIVEL[Dados.cfg.qualidade].to_lower(), r[Dados.cfg.qualidade]], true)

func _notification(o: int) -> void:
	if o == NOTIFICATION_WM_CLOSE_REQUEST: sair()
	elif o in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_IN] and is_instance_valid(mao.sons): mao.sons.calar(o == NOTIFICATION_APPLICATION_FOCUS_OUT)
	if o == NOTIFICATION_APPLICATION_FOCUS_OUT and not testando and not Dados.cfg.is_empty(): Engine.max_fps = mini_fps()
	elif o == NOTIFICATION_APPLICATION_FOCUS_IN and not testando and not Dados.cfg.is_empty(): Engine.max_fps = quadros()
func mini_fps() -> int: return 20 if int(Dados.cfg.fps) == 0 else mini(20, int(Dados.cfg.fps))

# ---------------------------------------------------------------- Mudanças
# Leva a câmera para dentro da água mais perto, ou traz de volta para cima.
func submersa() -> bool: return cena._mergulho
func mergulhar() -> void:
	var mu: Mundo = cena.mundo
	if submersa(): cam.definir("livre"); cam.dist = 30.0; cam.inclina = -35.0; cam.pular(); return
	if not mu.ligado or mu.tipo.agua != 1: ui.aviso("Não há água neste cenário."); return
	var onde := Vector2.INF; var fundo := 0.0; var c := Vector2(cam.alvo.x, cam.alvo.z)
	for r in range(0, 320, 5):
		for k in (1 if r == 0 else 16): var v := c + Vector2.from_angle(TAU * k / 16.0) * r; var h := mu.nivel() - mu.altura(v.x, v.y); if onde == Vector2.INF and h > 2.0: onde = v; fundo = h
		if onde != Vector2.INF: break
	if onde == Vector2.INF: ui.aviso("Não achei água funda por perto. Chegue a câmera mais perto dela."); return
	var melhor := INF; var gi: float = cam.giro      # olha para o lado mais fundo
	for k in 12: var d := Vector2(0, -1).rotated(-TAU * k / 12.0); var h := mu.altura(onde.x + d.x * 9.0, onde.y + d.y * 9.0) + mu.altura(onde.x + d.x * 20.0, onde.y + d.y * 20.0); if h < melhor - 0.05: melhor = h; gi = k * 30.0
	cam.giro = gi; cam.definir("ultra"); cam.seguir = ""; cam.dist = 6.0; cam.inclina = -6.0; cam.alvo = Vector3(onde.x, mu.nivel() - clampf(fundo * 0.55, 1.1, 5.0), onde.y) - CameraMesa._base(cam.giro, cam.inclina) * Vector3(0, 0, cam.dist); cam.pular(); ui.aviso("Debaixo da água. Ande com W, A, S e D e olhe com o mouse.")
func editar(rotulo: String, f: Callable) -> void: doc.comecar(rotulo); f.call(); doc.fechar(); cena.atualizar()
func cada(rotulo: String, f: Callable) -> void:
	if sel.is_empty(): return
	editar(rotulo, func(): for i in sel: f.call(doc.pecas[i]))
func livres() -> Array: return sel.filter(func(i): return not doc.pecas[i].bloqueada)
func cada_livre(rotulo: String, f: Callable) -> void:
	var l := livres()
	if not l.is_empty(): editar(rotulo, func(): for i in l: f.call(doc.pecas[i]))
	elif not sel.is_empty(): ui.aviso("A peça está bloqueada.")

func escolher(ids: Array) -> void:
	var r := []
	for i in ids:
		if not doc.pecas.has(i): continue
		var g: String = doc.pecas[i].grupo
		if not i in r: r.append(i)
		if g != "":
			for k in doc.pecas:
				if doc.pecas[k].grupo == g and not k in r: r.append(k)
	sel = r; cena.escolher(sel); combate.escolheu(); combate.pintar(); ui.atualizar()

func centro_sel() -> Vector3:
	var c := Vector3.ZERO
	for i in sel: c += cena.no_chao(Vector3(doc.pecas[i].x, doc.pecas[i].y, doc.pecas[i].z))
	return c / maxi(1, sel.size())

func girar(g: float) -> void:
	if gesto == "mover" and g_andou:      # com a peça na mão: entra no mesmo desfazer do movimento
		for i in livres(): doc.pecas[i].giro = wrapf(doc.pecas[i].giro + g, -180.0, 180.0); cena.uma(i)
		return
	var c := centro_sel(); var varias := livres().size() > 1
	cada_livre("Girar", func(q):
		q.giro = wrapf(q.giro + g, -180.0, 180.0)
		if varias: var v := (Vector3(q.x, 0, q.z) - Vector3(c.x, 0, c.z)).rotated(Vector3.UP, deg_to_rad(g)); q.x = c.x + v.x; q.z = c.z + v.z)

func excluir() -> void:
	var l := livres()
	if not l.is_empty(): editar("Excluir", func(): for i in l: doc.pecas.erase(i))
	elif not sel.is_empty(): ui.aviso("A peça está bloqueada. Solte antes de excluir.")

# A cópia de uma criatura é outra criatura: ainda não está no combate. Personagem só existe um.
func _copia_vinculo(v: Dictionary) -> Dictionary: return {} if v.get("k", "") == "pj" else v.merged({"u": ""}, true) if not v.is_empty() else {}
func copiar() -> void: copiadas = sel.map(func(i): return doc.pecas[i].duplicate(true))
func colar(em := Vector3.INF) -> void:
	if copiadas.is_empty(): return
	var c := Vector3.ZERO
	for q in copiadas: c += Vector3(q.x, 0, q.z)
	c /= copiadas.size(); var m := doc.malha_em(em if em.is_finite() else c); var alvo := em if em.is_finite() else c + Vector3(1.5, 0, 1.5); var passo := m.encaixar(alvo, copiadas[0].tamanho) - m.encaixar(c, copiadas[0].tamanho); var novas := []; var grupos := {}
	doc.comecar("Colar")
	for q in copiadas:
		var n: Dictionary = q.duplicate(true); n.erase("id"); n.vinculo = _copia_vinculo(n.vinculo); n.x += passo.x; n.z += passo.z
		if n.grupo != "":
			if not grupos.has(n.grupo): grupos[n.grupo] = Dados.novo_id()
			n.grupo = grupos[n.grupo]
		novas.append(doc.nova_peca(n).id)
	sel = novas; doc.fechar(); cena.escolher(sel)
# A cópia fica presa no mouse e só cai com o clique.
func duplicar() -> void:
	if sel.is_empty(): return
	pegar_copias(sel.map(func(i): return doc.pecas[i].duplicate(true)))
func pegar_copias(ps: Array) -> void:
	parar_de_colocar(); var c := Vector3.ZERO; var y := INF
	for q in ps: c += Vector3(q.x, 0, q.z); y = minf(y, q.y)
	c /= ps.size(); if ps.size() == 1 or not doc.mesa.malha.encaixe: pass
	else: c = Vector3(ps[0].x, 0, ps[0].z)
	var nos := []; var rel := []
	for q in ps:
		var g: Dictionary = q.duplicate(true); g.id = "fantasma"; g.opacidade = 0.6 * g.opacidade; g.oculta = false; g.x = 0.0; g.z = 0.0; g.y = 0.0; var n := PecaCena.new(); cena.add_child(n); n.aplicar(g, 0); n.forma.collision_layer = 0; n.escolher(true); n.na_mao(true); nos.append(n); rel.append(Vector3(q.x - c.x, q.y - y, q.z - c.z))
	colocando = {"pecas": ps, "tipo": "copia", "no": nos[0], "nos": nos, "rel": rel, "tam": float(ps[0].tamanho) if ps[0].tipo != "mapa" else 2.0}; _fantasma(get_viewport().get_mouse_position()); ui.atualizar()

func usar_ferramenta(f: String) -> void: parar_de_colocar(); ferramenta = f; regua = []; ui.atualizar(); ui.sobre.queue_redraw()
func fazer(a: String) -> void:
	if gesto == "mover" and g_andou and not a in ["girar_esq", "girar_dir", "cima", "isometrica", "livre", "ultra", "paineis"]: return
	if rede.sou_jogador() and not a in Rede.PODE and not (Permissao.COMANDOS.has(a) and rede.tenho(Permissao.COMANDOS[a])): ui.aviso("O Mestre não liberou isto para você."); return
	match a:
		"nova": antes_de_sair(func(): ui.janela_nova())
		"abrir": ui.janela_mesas()
		"salvar": salvar()
		"salvar_como": ui.janela_salvar_como()
		"desfazer": var ant := _onde_vez(); var r := doc.desfazer(); _andou_vez(ant, -1.0); ui.aviso("Desfeito: " + r if r != "" else "Nada para desfazer.")
		"refazer": var ant := _onde_vez(); var r := doc.refazer(); _andou_vez(ant, 1.0); ui.aviso("Refeito: " + r if r != "" else "Nada para refazer.")
		"copiar": copiar()
		"recortar": copiar(); excluir()
		"colar": var m = no_plano(get_viewport().get_mouse_position()); colar(m if m != null and not ui.em_cima() else Vector3.INF)
		"duplicar": duplicar()
		"excluir": excluir()
		"tudo": escolher(doc.pecas.keys().filter(func(i): return not doc.pecas[i].bloqueada or Dados.cfg.pega_presas))
		"agrupar": if sel.size() > 1: var g := Dados.novo_id(); cada("Agrupar", func(q): q.grupo = g)
		"desagrupar": cada("Desagrupar", func(q): q.grupo = "")
		"girar_esq", "girar_dir":
			var g: float = float(Dados.cfg.passo) * (1.0 if a == "girar_esq" else -1.0)
			if not colocando.is_empty(): _girar_fantasma(g)
			elif sel.is_empty(): cam.giro += g
			else: girar(g)
		"levantar": cada_livre("Levantar ou deitar", func(q): q.virar = (int(q.virar) + 1) % 4)
		"maior": cada_livre("Aumentar", func(q): q.escala = minf(q.escala * 1.1, 200))
		"menor": cada_livre("Diminuir", func(q): q.escala = maxf(q.escala / 1.1, 0.01))
		"subir": cada_livre("Subir", func(q): q.y = minf(q.y + passo_y(), 200))
		"descer": cada_livre("Descer", func(q): q.y = maxf(q.y - passo_y(), -30))
		"bloquear": if not sel.is_empty(): var b: bool = not doc.pecas[sel[0]].bloqueada; cada("Bloquear" if b else "Soltar", func(q): q.bloqueada = b)
		"ocultar": if not sel.is_empty(): var b: bool = not doc.pecas[sel[0]].oculta; cada("Ocultar" if b else "Mostrar", func(q): q.oculta = b)
		"mao": usar_ferramenta("mover")
		"medir", "apontar", "desenhar", "nevoa", "tirar", "raio", "construir": usar_ferramenta("mover" if ferramenta == a else a)
		"biblioteca": ui.abrir_biblioteca()
		"mapa": ui.jan.mapa()
		"token": ui.janela_token()
		"malha": editar("Malha", func(): doc.mesa.malha.visivel = not doc.mesa.malha.visivel)
		"encaixe": editar("Encaixe", func(): doc.mesa.malha.encaixe = not doc.mesa.malha.encaixe)
		"focar": if not sel.is_empty(): var n: PecaCena = cena.nos[sel[0]]; cam.focar(Vector3(0, _confere_mesa(doc.pecas[sel[0]]), 0) + centro_sel() + Vector3(0, n.altura * 0.45 - (cena.solo(n.position.x, n.position.z) if cena.mundo.ligado else 0.0), 0), clampf(maxf(n.altura, n.lado * 0.7) * 3.4, 0.6, cam.longe))
		"apoiar": apoiar_todas()
		"jogadores": editar("Ver como os jogadores", func(): doc.mesa.nevoa.jogadores = not doc.mesa.nevoa.jogadores)
		"paineis": ui.esconder()
		"enquadrar": ver_tudo()
		"grafico_menos": graficos(-1)
		"grafico_mais": graficos(1)
		"cima", "isometrica", "livre", "ultra": cam.definir(a); ui.atualizar()
		"acompanhar": cam.seguir = "" if cam.seguir != "" or sel.is_empty() else sel[0]; ui.atualizar()

# Desfazer um passo de quem está na vez devolve o deslocamento.
func _onde_vez() -> Array: var id := combate.peca_de(combate.vez()); return [id, Vector3(doc.pecas[id].x, doc.pecas[id].y, doc.pecas[id].z)] if id != "" else []
func _andou_vez(a: Array, sinal: float) -> void:
	if not a.is_empty() and doc.pecas.has(a[0]): var q: Dictionary = doc.pecas[a[0]]; combate.andou(a[0], a[1], Vector3(q.x, q.y, q.z), sinal)

# ---------------------------------------------------------------- Mouse e teclado
# Tudo o que está na linha do mouse, do mais perto ao mais longe: [{id, position, normal}].
func batidas(de: Vector3, ate: Vector3, fora := [], maximo := 8) -> Array:
	var q := PhysicsRayQueryParameters3D.create(de, ate); var ex: Array[RID] = []; var r := []; var ee := get_world_3d().direct_space_state
	for i in fora: if cena.nos.has(i): ex.append(cena.nos[i].forma.get_rid())
	for k in maximo:
		q.exclude = ex; var h := ee.intersect_ray(q)
		if h.is_empty(): break
		ex.append(h.rid); if h.collider.has_meta("id") and cena.nos.has(h.collider.get_meta("id")): h.id = h.collider.get_meta("id"); r.append(h)
	return r
func _linha(m: Vector2) -> Array: var o := cam.cam.project_ray_origin(m); return [o, o + cam.cam.project_ray_normal(m) * maxf(1500.0, cam.cam.far)]
# A peça debaixo do mouse. Peça enterrada no mapa, dentro do vão de outra ou muito pequena também conta.
func peca_em(m: Vector2, exato := false) -> String:
	var l := _linha(m); var b := batidas(l[0], l[1]).filter(func(h): return cena.nos[h.id].visible); var um := ""
	if not b.is_empty():
		um = b[0].id; var n0: PecaCena = cena.nos[um]; var piso := n0.serve_de_piso()
		for k in range(1, b.size()):
			var n: PecaCena = cena.nos[b[k].id]
			if n.serve_de_piso() or n.lado > n0.lado * 0.6 or doc.pecas[b[k].id].bloqueada: continue
			var fundo: float = b[k].position.distance_to(b[0].position)
			if piso and fundo < maxf(n.altura, n.lado) * 1.5 or not piso and exato and fundo < n0.lado * 1.3 and not n0.acerta(l[0], l[1]): um = b[k].id; break
		if um != b[0].id or not piso: return um
	# nada, ou só o chão: vale a peça mais perto, com uma folga de poucos pontos na tela
	var melhor := 13.0; var c := cam.cam
	for id in cena.nos:
		var n: PecaCena = cena.nos[id]
		if not n.visible or n.serve_de_piso() or not doc.pecas.has(id): continue
		var p0 := n.global_position; if c.is_position_behind(p0): continue
		var p1 := p0 + Vector3(0, n.altura, 0); var a := c.unproject_position(p0); var d := Geometry2D.get_closest_point_to_segment(m, a, c.unproject_position(p1) if not c.is_position_behind(p1) else a).distance_to(m)
		if d < melhor and (um == "" or b[0].position.distance_to(l[0]) > p0.distance_to(l[0]) - n.lado * 2.0): melhor = d; um = id
	return um
# Onde o mouse toca a mesa (ou o chão dos mundos), com a altura contada a partir dele.
func no_plano(m: Vector2, y := 0.0):
	var o := cam.cam.project_ray_origin(m); var v := cam.cam.project_ray_normal(m)
	if not cena.mundo.ligado: return Plane(Vector3.UP, y).intersects_ray(o, v)
	var mz = cena.mesinhas.toca(o, v)
	if mz != null: return Vector3(mz.x, mz.y - cena.solo(mz.x, mz.z), mz.z)
	var t := 0.0; var ps := 0.5; var lim = Mundo.alcance() * 1.3
	while t < lim:
		var w := o + v * t; var h := w.y - cena.solo(w.x, w.z) - y
		if h < 0.02:
			var a := maxf(0.0, t - ps); var b := t
			for k in 14: var c := (a + b) * 0.5; var z := o + v * c; if z.y - cena.solo(z.x, z.z) - y > 0.0: a = c
			else: b = c
			var r := o + v * b; return Vector3(r.x, y, r.z)
		ps = clampf(h * 0.5, 0.15, 12.0); t += ps
	return null
# ---- Apoio: as peças pousam em cima do que serve de chão (mapas, pisos, construções grandes) em vez de afundar.
func apoio(x: float, z: float, fora: Array, de := INF) -> float:
	var s := cena.solo(x, z); if not Dados.cfg.apoia: return 0.0
	var topo := 400.0 if de == INF else s + de + 1.3
	if de != INF: var mz := cena.mesinhas.sob(x, topo, z); if not mz.is_empty(): s = mz.c.y
	var zero := cena.solo(x, z); if cena.mundo.ligado and s == zero: s = maxf(s, cena.mundo.andar_em(x, z, topo))
	for h in batidas(Vector3(x, topo, z), Vector3(x, s - 0.5, z), fora, 12): if h.normal.y > 0.35 and cena.nos[h.id].serve_de_piso(): return maxf(0.0, h.position.y - zero)
	return maxf(0.0, s - zero)
# O lugar que o mouse mostra: em cima de um piso ou na mesa.
func lugar(m: Vector2, fora: Array):
	var pl = no_plano(m)
	if not Dados.cfg.apoia: return pl
	var l := _linha(m)
	if cena.mundo.ligado:      # o piso de uma construção aberta, em qualquer andar
		var dv: Vector3 = l[1] - l[0]; var an = cena.mundo.piso_no_raio(l[0], dv.normalized(), minf(dv.length(), cena.no_chao(pl).distance_to(l[0]) + 2.0 if pl != null else 900.0)); if an != null: pl = Vector3(an.x, maxf(0.0, an.y - cena.solo(an.x, an.z)), an.z)
	for h in batidas(l[0], l[1], fora, 12):
		if h.normal.y < 0.35 or not cena.nos[h.id].serve_de_piso(): continue
		if pl != null and h.position.distance_to(l[0]) > cena.no_chao(pl).distance_to(l[0]): break
		return Vector3(h.position.x, h.position.y - cena.solo(h.position.x, h.position.z), h.position.z)
	return pl
# Traz para cima as peças que ficaram enterradas.
# ---- Pessoas: ver com os olhos de cada um e ir até a mesa dele.
func pode(i: String) -> bool:
	if rede.sou_jogador(): return rede.tenho("mover_todas") or doc.pecas[i].lugar == rede.lugar and rede.tenho("mover")
	return cena.mesinhas.eu == "mestre" or doc.pecas[i].lugar == cena.mesinhas.eu
func cor_de(id: String) -> String:
	if id == "mestre": return doc.mesa.lugares.get("cor_mestre", "f0c060")
	for x in doc.mesa.lugares.lista: if x.id == id: return Mesinhas.CINZA if x.get("cinza", false) else x.cor
	return Mesinhas.CINZA
func ver_como(id: String) -> void:
	if rede.sou_jogador(): return
	cena.mesinhas.eu = id; Mao.minha = cor_de(id); mao.refazer(); escolher([])
	if doc.mesa.nevoa.jogadores != (id != "mestre"): doc.mesa.nevoa.jogadores = id != "mestre"
	if cena.mesinhas.em != "" and not cena.mesinhas.ve(cena.mesinhas.em): sair_da_mesa()
	cena.atualizar(); cena.mesinhas.mostrar(); cena.enxergar(); ui.pessoas.refazer(); ui.atualizar()
var _volta := {}
func ir_para_mesa(id: String) -> void:
	var mz: Mesinhas = cena.mesinhas
	if not cena.mundo.ligado:
		if doc.mesa.forma != "retangular": ui.aviso("Os lugares aparecem na mesa retangular."); return
		if not doc.mesa.lugares.on: editar("Lugares na mesa", func(): doc.mesa.lugares.on = true)
		for l in MesaCena.lugares(doc.mesa): if l[0].id == id: var r: Rect2 = l[1]; cam.seguir = ""; cam.alvo = Vector3(r.get_center().x, 0, r.get_center().y); cam.dist = clampf(maxf(r.size.x * 0.9, r.size.y * 1.8), 4.0, cam.longe); cam.inclina = -58.0; cam.giro = 0.0 if r.size.x >= r.size.y else (90.0 if r.get_center().x > 0 else -90.0); cam._prender()
		return
	if not mz.d.on: editar("Mesas no alto", func(): doc.mesa.lugares.mesas = Mesinhas.de(doc.mesa).merged({"on": true}, true))
	var t := mz.qual_id(id); if t.is_empty(): return
	if mz.em == "": _volta = cam.guardar(); _altura_cam(t.c.y)
	if cam.modo in ["ultra", "cima", "isometrica"]: cam.definir("livre")
	mz.em = id; _limites(); cam.seguir = ""; cam.alvo = Vector3(t.c.x, 0, t.c.z); cam.giro = 0.0; cam.inclina = -52.0; cam.dist = maxf(t.r.size.x * 1.05, t.r.size.y * 1.7); mz.mostrar(); cena.enxergar(); ui.pessoas.refazer(); ui.atualizar()
# A altura de onde a câmera parte não pode pular quando o chão dela troca.
func _altura_cam(y: float) -> void: cam._a.y += cam._ch - y; cam._ch = y
func _longe_da_mesa() -> bool: var t := cena.mesinhas.qual_id(cena.mesinhas.em); return t.is_empty() or Vector2(cam.alvo.x - t.c.x, cam.alvo.z - t.c.z).length() > 90.0 + 30.0 * cena.mesinhas.lista.size()
# A peça está numa mesinha? Vai para lá; está no chão? Sai dela. Devolve o que somar na altura da câmera.
func _confere_mesa(q: Dictionary) -> float:
	if not cena.mundo.ligado: return 0.0
	var t := cena.mesinhas.de_peca(q)
	if t == "": sair_da_mesa(false); return 0.0
	if cena.mesinhas.em == "": ir_para_mesa(t)
	return cena.solo(q.x, q.z) - cena.mesinhas.qual_id(t).c.y
func sair_da_mesa(voltar := true) -> void:
	var mz: Mesinhas = cena.mesinhas; if mz.em == "": return
	var y: float = cam._a.y + cam._ch; mz.em = ""; _limites(); cam._ch = cena.solo(cam._a.x, cam._a.z); cam._a.y = y - cam._ch
	if voltar and not _volta.is_empty(): cam.ir(_volta)
	mz.mostrar(); cena.enxergar(); ui.pessoas.refazer(); ui.atualizar()
# Mudou o lugar, a altura ou o tamanho: o que está em cima vai junto.
func mudar_mesas(rotulo: String, f: Callable) -> void:
	var mz: Mesinhas = cena.mesinhas; var em_cima := []
	for i in doc.pecas: var q: Dictionary = doc.pecas[i]; var t := mz.sob(q.x, q.y + cena.solo(q.x, q.z), q.z) if cena.mundo.ligado else {}; if not t.is_empty(): em_cima.append([i, t.id, Vector3(q.x, q.y + cena.solo(q.x, q.z), q.z) - t.c])
	var livre: bool = not doc._antes.is_empty()
	if not livre: doc.comecar(rotulo)
	f.call(); cena.mesinhas.aplicar(doc.mesa)
	for x in em_cima:
		var t := mz.qual_id(x[1]); var q: Dictionary = doc.pecas[x[0]]
		if t.is_empty(): q.y = 0.0; continue
		var v: Vector3 = t.c + x[2]; q.x = v.x; q.z = v.z; q.y = v.y - cena.solo(v.x, v.z)
	if not livre: doc.fechar()
	cena.atualizar(); if mz.em != "": _limites()
func apoiar_todas() -> void:
	editar("Pôr em cima", func():
		for i in (livres() if not sel.is_empty() else doc.pecas.keys()):
			var q: Dictionary = doc.pecas[i]; if q.tipo != "mapa" and not cena.nos[i].serve_de_piso() and cena.mesinhas.de_peca(q) == "": q.y = apoio(q.x, q.z, [i]))
func passo_y() -> float: var t: float = doc.pecas[sel[0]].tamanho * doc.pecas[sel[0]].escala if not sel.is_empty() else 1.0; return 1.5 if t >= 0.5 else clampf(snappedf(t, 0.05), 0.05, 1.5)

func _unhandled_input(e: InputEvent) -> void:
	if ui.aberta(): return
	if e is InputEventMouseButton: _botao(e)
	elif e is InputEventMouseMotion: _moveu(e)
	elif e is InputEventMagnifyGesture: cam.zoom(1.0 / e.factor)
	elif e is InputEventKey and e.pressed: _tecla(e)

func _botao(e: InputEventMouseButton) -> void:
	var m := e.position
	if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if ui.em_cima_painel(m) or ui.em_cima(): return      # no fim da lista, a roda para ali
		if not colocando.is_empty() and e.shift_pressed: _girar_fantasma(float(Dados.cfg.passo) * (-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1)); return
		if gesto == "mover" and g_andou: girar(float(Dados.cfg.passo) * (-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1)); return
		var pt = lugar(m, []); cam.zoom(0.88 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 0.88, pt if pt != null else Vector3.INF); return
	if e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: _apertou(m, e)
		else: _largou(m)
	elif e.button_index == MOUSE_BUTTON_RIGHT:
		if e.pressed: g_ini = m; g_andou = false; gesto = "arrastar" if e.shift_pressed else "orbitar"
		else:
			var foi := gesto in ["orbitar", "arrastar"] and not g_andou; gesto = ""
			if foi and not combate.area.is_empty(): combate.parar_area()
			elif foi and not colocando.is_empty(): parar_de_colocar()
			elif foi and ferramenta in ["raio", "apontar", "medir", "desenhar", "nevoa"]: usar_ferramenta("mover")
			elif foi:
				var i := peca_em(m, true)
				if i != "" and not i in sel: escolher([i])
				ui.menu(m, i)
	elif e.button_index == MOUSE_BUTTON_MIDDLE: g_ini = m; g_andou = e.pressed; gesto = "arrastar" if e.pressed else ""

func _apertou(m: Vector2, e: InputEventMouseButton) -> void:
	get_viewport().gui_release_focus(); ui.fechar_cor()
	if mao.clicou(m): return
	if not colocando.is_empty(): _por(Dados.cfg.continua != e.shift_pressed); return
	if combate.marcando(): combate.clicou_area(m); return
	g_ini = m; g_andou = false; g_somar = e.ctrl_pressed or e.shift_pressed
	if combate.mirando() and peca_em(m, true) != "": combate.clicou(peca_em(m, true)); return
	if ferramenta == "nevoa":
		if not doc.mesa.nevoa.on: ui.aviso("Ligue a névoa primeiro."); return
		gesto = "nevoa"; doc.comecar("Pintar a névoa"); _pincel(m); return
	if ferramenta == "raio":
		var a = lugar(m, [])
		if a != null: cena.raio(cena.no_chao(a), golpe.k, golpe.tam); mao.som(Efeito.som_de(golpe.k)); rede.golpe(cena.no_chao(a), golpe.k, golpe.tam)
		return
	if ferramenta == "construir": ui.construir.apertou(m, e); return
	if ferramenta == "tirar":
		if not cena.mundo.ligado: ui.aviso("Serve para os mundos sem fim."); return
		if borracha > 0.0: gesto = "tirar"; doc.comecar("Limpar o chão"); _tira_ult = Vector3.INF; _tirando(m); return
		var am := no_mundo(m)
		if am.get("t", "") == "casa": telhado(am)
		elif not am.is_empty(): tirar_do_mundo([[am.x, am.z, 0.35]])
		return
	if ferramenta == "medir":
		var a = no_plano(m)
		if a != null: gesto = "medir"; regua = [a, a]
		return
	if ferramenta == "apontar":
		var a = lugar(m, [])
		if a != null: mao.apontar(cena.no_chao(a))
		return
	if ferramenta == "desenhar":
		var a = no_plano(m)
		if a == null: return
		gesto = "riscar"; doc.comecar("Apagar risco" if traco.apaga else "Desenhar"); _ini_r = a; _risco = {} if traco.apaga else {"c": traco.cor, "l": traco.larg, "p": [snappedf(a.x, 0.01), snappedf(a.z, 0.01)]}
		if not traco.apaga and traco.forma == "texto": gesto = ""; doc.cancelar(); _risco = {}; _escrever(a); return
		if not traco.apaga and traco.get("cheio", 0.0) > 0.0 and traco.forma in ["ret", "circulo", "contorno"]: _risco.f = float(traco.cheio)
		if not traco.apaga and traco.get("tr", false): _risco.tr = true
		_riscando(a); return
	var i := peca_em(m, true)
	if e.double_click and i != "": escolher([i]); fazer("focar"); gesto = ""; return
	if i == "" or doc.pecas[i].bloqueada: gesto = "caixa"; g_lider = i; return
	if g_somar:
		var n := sel.duplicate()
		if i in n: n.erase(i)
		else: n.append(i)
		escolher(n); gesto = ""; return
	if not i in sel: escolher([i])
	if not pode(i): ui.aviso("Quem está vendo não mexe nas peças." if cena.mesinhas.eu == "cinza" else "Esta peça não é sua."); gesto = ""; return
	gesto = "mover"; g_lider = i; g_origem = {}
	for k in livres().filter(pode): var q: Dictionary = doc.pecas[k]; g_origem[k] = Vector3(q.x, q.y, q.z)
	var pt = no_plano(m, doc.pecas[i].y); g_mundo = pt if pt != null else Vector3.ZERO; var ba := cena.nos[i].global_position as Vector3; g_desv = cam.cam.unproject_position(ba) - m if not cam.cam.is_position_behind(ba) else Vector2.ZERO; g_sobe = {}; var fora := g_origem.keys()
	for k in fora: var o: Vector3 = g_origem[k]; var ap := apoio(o.x, o.z, fora, maxf(o.y, 0.0) + cena.nos[k].altura); var rel := o.y - ap; g_sobe[k] = 0.0 if absf(rel) < 0.02 or rel < 0.0 and (ap > 0.0 or not cena.mundo._cav.is_empty() and not cena.mundo._cava_em(o.x, o.z).is_empty()) else rel

func _moveu(e: InputEventMouseMotion) -> void:
	var m := e.position
	if not colocando.is_empty(): _fantasma(m)
	elif combate.marcando(): combate.mover_area(m)
	if gesto == "" and not combate.por_uid.is_empty(): var sp := peca_em(m); if sp != sobre_peca: sobre_peca = sp; ui.sobre.queue_redraw()
	if ferramenta == "tirar" and borracha <= 0.0 and gesto == "": alvo_mundo = no_mundo(m) if cena.mundo.ligado and not ui.em_cima() else {}; ui.sobre.queue_redraw()
	if gesto == "": return
	if not g_andou and not gesto in ["medir", "riscar", "nevoa", "tirar", "construir"]:
		if m.distance_to(g_ini) < 5: return
		g_andou = true
		if gesto == "mover":
			doc.comecar("Mover"); mao.som("pega")
			for k in g_origem: cena.nos[k].na_mao(true)
	match gesto:
		"orbitar": cam.orbitar(e.relative)
		"arrastar": cam.puxar(m - e.relative, m)
		"nevoa": _pincel(m)
		"tirar": _tirando(m)
		"construir": ui.construir.moveu(m)
		"medir":
			var pt = no_plano(m)
			if pt != null: regua[1] = pt
		"riscar":
			var pt = no_plano(m)
			if pt != null: _riscando(pt)
		"mover":
			var o: Vector3 = g_origem[g_lider]; var fora := g_origem.keys(); var apoia: bool = Dados.cfg.apoia and doc.pecas[g_lider].tipo != "mapa"; var pt = lugar(m + g_desv, fora) if apoia and g_sobe.get(g_lider, 0.0) < 0.5 else no_plano(m, o.y)
			if pt == null: return
			var alvo: Vector3 = Vector3(pt.x, o.y, pt.z) if apoia and g_sobe.get(g_lider, 0.0) < 0.5 else o + pt - g_mundo; var livre := alvo; var base: float = maxf(pt.y, 0.0)
			if not e.alt_pressed: alvo = doc.malha_em(alvo).encaixar(alvo, doc.pecas[g_lider].tamanho if doc.pecas[g_lider].tipo != "mapa" else 2.0)
			if g_origem.size() == 1 and not e.alt_pressed and g_sobe.get(g_lider, 0.0) < 0.5:
				var gr := _grudar(doc.pecas[g_lider], Vector3(pt.x, base, pt.z))
				if not gr.is_empty(): var qg: Dictionary = doc.pecas[g_lider]; qg.x = gr.pos.x; qg.y = gr.pos.y; qg.z = gr.pos.z; qg.giro = gr.giro; cena.uma(g_lider); cena.nos[g_lider].seguir(cena.no_chao(gr.pos)); ui.sobre.queue_redraw(); return
			for k in g_origem:
				var q: Dictionary = doc.pecas[k]; var n: Vector3 = g_origem[k] + alvo - o; q.x = n.x; q.z = n.z
				var ns = cena.na_sala(q, g_origem[k])
				if ns != null: q.y = ns
				elif apoia and q.tipo != "mapa": q.y = apoio(n.x, n.z, fora, base + cena.nos[k].altura) + g_sobe.get(k, 0.0)
				cena.uma(k); var ir: Vector3 = g_origem[k] + livre - o; cena.nos[k].seguir(cena.no_chao(Vector3(ir.x, q.y, ir.z)))
	ui.sobre.queue_redraw()

# ---- O que já nasce no mundo: árvore, pedra, casa. O Mestre tira, devolve ou transforma em peça.
var golpe := {"k": "raio", "tam": 1.0}; var borracha := 0.0; var alvo_mundo := {}; var _tira_ult := Vector3.INF
func no_mundo(m: Vector2) -> Dictionary:
	var l := _linha(m); var pt = no_plano(m); var ate: float = l[0].distance_to(cena.no_chao(pt)) + 1.5 if pt != null else Mundo.alcance()
	return cena.mundo.acha(l[0], (l[1] - l[0]).normalized(), minf(ate, 900.0))
func tirar_do_mundo(l: Array) -> void: editar("Tirar do chão", func(): _soma_tirados(l)); alvo_mundo = {}; ui.atualizar()
func _soma_tirados(l: Array) -> void:
	var t: Array = doc.mesa.mundo.get("tirados", []).duplicate()
	for x in l: t.append([snappedf(x[0], 0.01), snappedf(x[1], 0.01), x[2]])
	doc.mesa.mundo = doc.mesa.mundo.merged({"tirados": t}, true)
# Abre ou fecha uma construção do mundo: passo 0 = tudo; -1 = tira o que está por cima; 1 = devolve um andar.
func telhado(a: Dictionary, passo := 0) -> void: editar("Abrir a construção", func(): doc.mesa.mundo = doc.mesa.mundo.merged(Mundo.mudar_corte(Mundo.PADRAO.merged(doc.mesa.mundo, true), a, passo), true)); alvo_mundo = {}; ui.atualizar()
func _grupo_teto() -> bool: return Mundo.PADRAO.merged(doc.mesa.mundo, true).tetos
func pegar_do_mundo(a: Dictionary) -> void:
	var id: String = a.nome if Prontos.e(a.nome) else "pronto:m_" + a.nome; var i = Prontos.info(id)
	if i.is_empty(): ui.aviso("Este não vira peça."); return
	doc.comecar("Pegar do mundo"); _soma_tirados([[a.x, a.z, 0.35]]); var q := nova_de(i, "modelo"); q.x = a.x; q.z = a.z; q.y = 0.0; q.giro = rad_to_deg(a.tr.basis.get_euler().y)
	var h0: float = Recursos.ajuste(a.nome).basis.get_scale().y * Recursos.malha(a.nome).get_aabb().size.y * a.tr.basis.get_scale().y; var h1: float = Prontos.alto(i); q.escala = clampf(h0 / maxf(h1, 0.01), 0.05, 50.0); var id2: String = doc.nova_peca(q).id; doc.fechar(); cena.atualizar(); escolher([id2])
func _tirando(m: Vector2) -> void:
	var pt = no_plano(m)
	if pt == null or _tira_ult.is_finite() and pt.distance_to(_tira_ult) < borracha * 0.5: return
	_tira_ult = pt; _soma_tirados([[pt.x, pt.z, borracha]]); cena.atualizar()
var g_desv := Vector2.ZERO; var g_sobe := {}      # do mouse até a base da peça, e quanto cada uma já estava acima do chão
var pincel := {"limpa": true, "raio": 1.5, "area": false}; var _canto_n = null; var _laco := PackedVector2Array()        # a névoa pintada à mão
func _pincel(m: Vector2) -> void:
	var pt = no_plano(m)
	if pincel.area:
		if pt != null and _canto_n == null: _canto_n = pt; _laco = PackedVector2Array()
		if pt != null and (_laco.is_empty() or _laco[-1].distance_to(Vector2(pt.x, pt.z)) > 0.25): _laco.append(Vector2(pt.x, pt.z))
		ui.sobre.queue_redraw(); return
	if pt != null: cena.nevoa.pintar(pt, pincel.raio * float(doc.mesa.malha.lado), pincel.limpa, pincel.get("escura", false)); ui.sobre.queue_redraw()
# A área que o mouse está marcando: retângulo de canto a canto, círculo do meio para fora, ou o contorno livre.
func forma_n(b: Vector3) -> PackedVector2Array:
	var a: Vector3 = _canto_n; var f: String = pincel.get("forma", "ret")
	if f == "circulo": return Nevoa.roda(a, maxf(0.3, Vector2(b.x - a.x, b.z - a.z).length()))
	if f == "laco" and _laco.size() > 2: return _laco
	return PackedVector2Array([Vector2(a.x, a.z), Vector2(b.x, a.z), Vector2(b.x, b.z), Vector2(a.x, b.z)])
func _riscando(v: Vector3) -> void:
	if traco.apaga:
		var fica: Array = doc.mesa.tracos.filter(func(t):
			for k in range(0, t.p.size() - 1, 2):
				var a := Vector2(t.p[k], t.p[k + 1]); var b := Vector2(t.p[k + 2], t.p[k + 3]) if k + 3 < t.p.size() else a
				if Geometry2D.get_closest_point_to_segment(Vector2(v.x, v.z), a, b).distance_to(Vector2(v.x, v.z)) < 0.25 + t.l / 2.0: return false
			return true)
		if fica.size() != doc.mesa.tracos.size(): doc.mesa.tracos = fica; cena.atualizar()
		return
	if not traco.forma in ["livre", "contorno"]: _risco.p = _forma_risco(traco.forma, _ini_r, v); cena.riscar(_risco); return
	var n: int = _risco.p.size()
	if n < 4 or Vector2(_risco.p[n - 2], _risco.p[n - 1]).distance_to(Vector2(v.x, v.z)) > 0.08: _risco.p.append_array([snappedf(v.x, 0.01), snappedf(v.z, 0.01)])
	cena.riscar(_risco)
# Reta, seta, retângulo e círculo viram pontos, e por isso acompanham o chão e vão pela rede como qualquer risco.
func _forma_risco(f: String, a: Vector3, b: Vector3) -> Array:
	var o := Vector2(a.x, a.z); var w := Vector2(b.x, b.z); var l := PackedVector2Array(); var r := []
	if f == "ret": l = PackedVector2Array([o, Vector2(w.x, o.y), w, Vector2(o.x, w.y), o])
	elif f == "circulo": for k in 61: l.append(o + Vector2.from_angle(TAU * k / 60) * maxf(0.05, o.distance_to(w)))
	elif f == "seta": var d := (w - o).normalized(); var t := clampf(o.distance_to(w) * 0.22, traco.larg * 3.0, 2.4); l = PackedVector2Array([o, w, w - d.rotated(0.5) * t, w, w - d.rotated(-0.5) * t])
	else: l = PackedVector2Array([o, w])
	var passo := maxf(0.75 if cena.mundo.ligado else 100000.0, _comprido(l) / 400.0)
	for k in l.size():
		if k > 0: var n := ceili(l[k - 1].distance_to(l[k]) / passo); for q in range(1, n): var m := l[k - 1].lerp(l[k], float(q) / n); r.append_array([snappedf(m.x, 0.01), snappedf(m.y, 0.01)])
		r.append_array([snappedf(l[k].x, 0.01), snappedf(l[k].y, 0.01)])
	return r
static func _comprido(l: PackedVector2Array) -> float:
	var s := 0.0; for k in range(1, l.size()): s += l[k].distance_to(l[k - 1])
	return s
func _escrever(a: Vector3) -> void:
	ui.pedir_texto("Escrever na mesa", "", func(t): if str(t).strip_edges() != "": editar("Escrever", func(): doc.mesa.tracos.append({"c": traco.cor, "l": traco.larg, "p": [snappedf(a.x, 0.01), snappedf(a.z, 0.01)], "tx": str(t).strip_edges().left(60)})))
# Tira o que esta pessoa desenhou. O Mestre pode tirar tudo.
func limpar_riscos(todos := false) -> void:
	editar("Limpar os desenhos", func(): doc.mesa.tracos = [] if todos and not rede.sou_jogador() else doc.mesa.tracos.filter(func(t): return t.get("d", "") != (rede.lugar if rede.sou_jogador() else "")))
# ---- Portais: a peça que para em cima de um sai no outro
func portal_em(x: float, z: float, y: float, fora: Array) -> String:
	for id in doc.pecas:
		var q: Dictionary = doc.pecas[id]; if q.vai == "" or id in fora or not doc.pecas.has(q.vai) or not cena.nos.has(id): continue
		if absf(q.y - y) < 2.5 and Vector2(q.x - x, q.z - z).length() < maxf(0.75, minf(cena.nos[id].lado * 0.5, 6.0)): return id
	return ""
# Devolve onde cada peça sai, ou nada: {id: [x, y, z, giro]}.
func atravessa(ids: Array) -> Dictionary:
	var r := {}
	for id in ids:
		if not doc.pecas.has(id): continue
		var q: Dictionary = doc.pecas[id]; if q.tipo == "mapa" or q.vai != "": continue
		var a := portal_em(q.x, q.z, q.y, ids); if a == "": continue
		var e: Dictionary = doc.pecas[a]; var s: Dictionary = doc.pecas[e.vai]; var no: PecaCena = cena.nos.get(e.vai); var d: float = maxf(1.5, (no.lado if no else 1.5) * 0.5 + q.tamanho * 0.75 + 0.2); var g := deg_to_rad(s.giro)
		var v := Vector3(s.x + sin(g) * d, s.y, s.z + cos(g) * d); if not cena.mundo.ligado or cena.mesinhas.em != "": v = doc.malha_em(v).encaixar(v, q.tamanho)
		r[id] = [v.x, s.y if s.y > 0.3 else 0.0, v.z, wrapf(q.giro + s.giro - e.giro, -180.0, 180.0)]
		for w in [a, e.vai]: var m: Dictionary = doc.pecas[w]; var c: Vector3 = cena.no_chao(Vector3(m.x, 0, m.z)) + Vector3(0, m.y, 0); cena.raio(c, "sagrado", 0.6); rede.golpe(c, "sagrado", 0.6)
	return r
func ligar_portal(a: String, b: String) -> void: editar("Ligar portais", func(): doc.pecas[a].vai = b; doc.pecas[b].vai = a); ui.aviso("Portais ligados. Solte uma peça em cima de um e ela sai no outro.", true)
# A outra ponta nasce ao lado, igual, e já ligada.
func outra_ponta(a: String) -> void:
	var q: Dictionary = doc.pecas[a].duplicate(true); q.erase("id"); q.x += maxf(3.0, cena.nos[a].lado * 1.5); var novo := [""]
	editar("Outra ponta do portal", func(): q.vai = a; novo[0] = doc.nova_peca(q).id; doc.pecas[a].vai = novo[0]); escolher([novo[0]])
func _pousar() -> void:
	for k in g_origem: if cena.nos.has(k): cena.nos[k].na_mao(false); cena.nos[k].assentar()

func _largou(m: Vector2) -> void:
	var g := gesto; gesto = ""
	if g == "riscar":
		if not _risco.is_empty():
			if traco.forma == "contorno" and _risco.p.size() > 6: _risco.p.append_array([_risco.p[0], _risco.p[1]])
			doc.mesa.tracos.append(_risco); _risco = {}
		doc.fechar(); cena.atualizar()
	if g == "tirar": doc.fechar()
	if g == "construir": ui.construir.largou(m)
	if g == "nevoa" and pincel.area:
		var b = no_plano(m)
		if b != null and _canto_n != null: cena.nevoa.poligono(forma_n(b), pincel.limpa, pincel.get("escura", false))
		_canto_n = null
	if g == "nevoa": cena.nevoa.guardar(doc.mesa.nevoa); doc.fechar()
	if g == "mover" and g_andou: _pousar(); mao.som("pesada" if cena.nos.has(g_lider) and (cena.nos[g_lider].lado > 4.0 or cena.nos[g_lider].altura > 5.0) else "solta")
	if g == "mover" and g_andou:
		var q: Dictionary = doc.pecas[g_lider]; var b := Vector3(q.x, q.y, q.z); var a: Vector3 = g_origem[g_lider]
		if combate.pode_andar(g_lider, a, b):
			var sai := atravessa(g_origem.keys()); for k in sai: var pq: Dictionary = doc.pecas[k]; pq.x = sai[k][0]; pq.y = sai[k][1]; pq.z = sai[k][2]; pq.giro = sai[k][3]
			doc.fechar(); combate.andou(g_lider, a, b); if not sai.is_empty(): cena.atualizar(); mao.som("sagrado")
		else: doc.cancelar(); ui.aviso("Passa do deslocamento que resta: %s." % Malha.texto(combate.resta(g_lider) / 1.5))
	elif g == "caixa":
		if not g_andou:
			if g_lider != "": escolher([g_lider])
			elif not g_somar: escolher([])
		else:
			var r := Rect2(g_ini, m - g_ini).abs(); var l: Array = sel.duplicate() if g_somar else []
			for k in doc.pecas:
				if not k in l and cena.nos.has(k) and _na_caixa(cena.nos[k], r): l.append(k)
			escolher(l)
	ui.sobre.queue_redraw()

func _na_caixa(n: PecaCena, r: Rect2) -> bool:
	if not n.visible: return false
	var c := cam.cam; var grande: bool = n.serve_de_piso() and n.lado > 9.0; var b := n.global_position; var m: float = n.lado * 0.38; var pts := [b + Vector3(0, n.altura * 0.5, 0)]; if not grande: pts += [b, b + Vector3(0, n.altura, 0), b + Vector3(m, 0, 0), b - Vector3(m, 0, 0), b + Vector3(0, 0, m), b - Vector3(0, 0, m)]
	return pts.any(func(v): return not c.is_position_behind(v) and r.has_point(c.unproject_position(v)))
func _tecla(e: InputEventKey) -> void:
	if e.keycode == KEY_ESCAPE:
		if gesto == "mover" and g_andou: _pousar(); doc.cancelar(); gesto = ""
		elif gesto == "nevoa": gesto = ""; _canto_n = null; doc.cancelar(); cena.nevoa.reler(doc.mesa.nevoa); cena.enxergar()
		elif gesto == "tirar": gesto = ""; doc.cancelar()
		elif gesto == "construir": gesto = ""; ui.construir.cancela()
		elif gesto == "riscar": gesto = ""; _risco = {}; doc.cancelar(); cena.riscar()
		elif ui.fechar_cor(): pass
		elif not colocando.is_empty(): parar_de_colocar()
		elif not combate.area.is_empty(): combate.parar_area()
		elif combate.mirando(): combate.mirar("mira_nao")
		elif ferramenta != "mover": usar_ferramenta("mover")
		elif ui.jan.fecha_solta(): pass
		elif not sel.is_empty(): escolher([])
		elif ui.painel and not ui.tudo_oculto: ui.fechar_painel()
		elif Dados.cfg.gaveta and not ui.tudo_oculto: ui.abrir_biblioteca()
		elif cena.mesinhas.em != "": sair_da_mesa()
		ui.sobre.queue_redraw(); return
	var setas := {KEY_LEFT: Vector3(-1, 0, 0), KEY_RIGHT: Vector3(1, 0, 0), KEY_UP: Vector3(0, 0, -1), KEY_DOWN: Vector3(0, 0, 1)}
	if setas.has(e.keycode) and not sel.is_empty():
		var v: Vector3 = setas[e.keycode].rotated(Vector3.UP, deg_to_rad(roundf(cam.giro / 90.0) * 90.0)) * doc.mesa.malha.lado
		var ant := _onde_vez()
		cada_livre("Mover", func(q): q.x += v.x; q.z += v.z)
		if not ant.is_empty() and ant[0] in sel: _andou_vez(ant, 1.0)
		return
	if e.shift_pressed and not e.echo and e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_9:      # câmeras guardadas na mesa
		var n := str(e.physical_keycode - KEY_0)
		if rede.sou_jogador(): return
		if e.ctrl_pressed: doc.mesa.cameras[n] = cam.guardar(); doc.sujo = true; ui.atualizar(); ui.aviso("Câmera %s guardada." % n)
		elif doc.mesa.cameras.has(n): cam.ir(doc.mesa.cameras[n]); ui.atualizar()
		else: ui.aviso("Ainda não há câmera %s. Ctrl + Shift + %s guarda." % [n, n])
		return
	var a := Atalhos.acao(OS.get_keycode_string(e.get_keycode_with_modifiers()))
	if a != "" and (not e.echo or a in ["desfazer", "refazer", "girar_esq", "girar_dir", "maior", "menor", "subir", "descer"]): fazer(a)

func _process(dt: float) -> void:
	if ui == null: return
	mao.passo(); _ritmo(dt); _segurar(dt); _vigiar(dt)
	if _cor_nova and not ui.aberta() and gesto == "": refazer_ui()
	if cam.cam.global_transform != _cam_ant: _cam_ant = cam.cam.global_transform; ui.sobre.queue_redraw(); cena.mudou_olhar(cam.cam, cam._a, cam._d)
	if not ui.aberta() and get_viewport().gui_get_focus_owner() == null and not Input.is_key_pressed(KEY_CTRL):
		var v := Vector2(int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A)), int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W)))
		if sel.is_empty(): v += Vector2(int(Input.is_key_pressed(KEY_RIGHT)) - int(Input.is_key_pressed(KEY_LEFT)), int(Input.is_key_pressed(KEY_DOWN)) - int(Input.is_key_pressed(KEY_UP)))
		if v != Vector2.ZERO: cam.andar(v.normalized(), dt)
		if cam.modo == "ultra" and sel.is_empty(): cam.subir(float(int(Input.is_key_pressed(KEY_PAGEUP)) - int(Input.is_key_pressed(KEY_PAGEDOWN))), dt)
	if cena.mesinhas.em != "" and _longe_da_mesa(): sair_da_mesa(false)
	if cam.seguir != "":
		if doc.pecas.has(cam.seguir): var q: Dictionary = doc.pecas[cam.seguir]; var so := _confere_mesa(q); cam.alvo = Vector3(q.x, q.y + so + (cena.nos[cam.seguir].altura * 0.45 if cena.nos.has(cam.seguir) else 0.0), q.z)
		else: cam.seguir = ""; ui.atualizar()
	if doc.sujo and gesto == "" and not rede.sou_jogador():
		_rec += dt
		_auto += dt; var cd: float = Dados.cfg.salvar_cada * 60.0
		if cd > 0 and _auto > cd and not ui.aberta() and Dados.abrir_mesa(doc.id) != null: _auto = 0.0; _rec = 0.0; salvar()
		elif _rec > 45.0: _rec = 0.0; guardar_recuperacao()
	else: _auto = 0.0

var _auto := 0.0
func guardar_recuperacao() -> void:
	DirAccess.make_dir_recursive_absolute(Dados.pasta_mesa(doc.id)); var d := doc.exportar(); d.mesa.camera = cam.guardar(); Dados.gravar(Dados.pasta_mesa(doc.id) + "/recuperacao.json", d)

# ---------------------------------------------------------------- Colocar peças
func nova_de(item: Dictionary, tipo: String) -> Dictionary:
	if Prontos.e(item.id): item = PecaCena.info(item.id)
	var q := {"tipo": tipo, "item": item.id, "nome": item.nome}
	if tipo == "modelo": q.virar = int(item.get("virar", 0)); q.tamanho = float(item.get("tamanho", 1.0))
	elif tipo == "token":
		q.tamanho = float(item.get("tamanho", 1.0)); q.cor = item.get("base", "2c2c33"); q.vinculo = item.get("vinculo", {}).duplicate(); q.mostra_nome = not q.vinculo.is_empty()
	if Prontos.e(item.id): q.cor = item.base if tipo == "token" else Dados.cfg.cor_objeto if item.cor else q.get("cor", "c8942a")
	if item.id == "pronto:bruma": q.cor = "cdd8e6"
	elif item.has("base_cor"): q.cor = item.base_cor
	if tipo == "mapa": q.tamanho = float(doc.mesa.largura) if not cena.mundo.ligado else 24.0; q.bloqueada = true
	if item.id == "pronto:tabuleiro": q.tamanho = 8.0; q.comprimento = 8.0; q.bloqueada = false; q.moldura = "lisa"; q.grade = {"on": true, "n": 8.0}; q.cor = "ffffff"
	return q

func colocar(item: Dictionary, tipo: String) -> void:
	parar_de_colocar()
	if Prontos.e(item.id): item = PecaCena.info(item.id)
	if tipo == "tampo": editar("Imagem no tampo", func(): doc.mesa.imagem = item.id); return
	if tipo == "mapa" and item.id != "pronto:tabuleiro": _acrescentar(nova_de(item, tipo), Vector3.ZERO if not cena.mundo.ligado else Vector3(cam.alvo.x, 0, cam.alvo.z)); return
	var n := PecaCena.new(); cena.add_child(n); var q := Documento.PECA.merged(nova_de(item, tipo), true); q.id = "fantasma"; n.aplicar(q, 0); n.forma.collision_layer = 0; n.escolher(true); n.na_mao(true)
	colocando = {"item": item, "tipo": tipo, "no": n, "nos": [n], "rel": [Vector3.ZERO], "tam": float(q.tamanho)}; _fantasma(get_viewport().get_mouse_position()); ui.atualizar()

func _fantasma(m: Vector2) -> void:
	var pt = lugar(m, [])
	if pt == null: return
	var some: bool = ui.em_cima_painel(m); var a := _dentro(pt, colocando.tam); var gr := {}
	if colocando.nos.size() == 1 and not Input.is_key_pressed(KEY_ALT): gr = _grudar(colocando.no.d, Vector3(pt.x, maxf(pt.y, 0.0), pt.z))
	if not gr.is_empty(): var ng: PecaCena = colocando.no; ng.d.giro = gr.giro; ng.rotation.y = deg_to_rad(gr.giro); ng.position = cena.no_chao(gr.pos); ng.seguir(ng.position); ng.set_meta("y", gr.pos.y); ng.set_meta("gruda", gr.pos); if some or not ng.visible: ng._vis = ng.position
	if not gr.is_empty(): colocando.no.visible = not some; return
	colocando.no.remove_meta("gruda")
	for k in colocando.nos.size():
		var n: PecaCena = colocando.nos[k]; var r: Vector3 = colocando.rel[k]; var w := a + Vector3(r.x, 0, r.z); w.y = apoio(w.x, w.z, [], maxf(pt.y, 0.0) + 0.5) + r.y; n.position = cena.no_chao(w); var v: Vector3 = cena.no_chao(Vector3(pt.x + r.x, w.y, pt.z + r.z)); n.seguir(v); n.set_meta("y", w.y); if some or not n.visible: n._vis = v
		n.visible = not some
# As peças de construir grudam umas nas outras: piso com piso, parede na beira do piso, telhado na parede, andar sobre andar. Devolve {pos, giro} ou nada.
func _grudar(q: Dictionary, pt: Vector3) -> Dictionary:
	if not Dados.cfg.gruda or not Prontos.e(q.get("item", "")) or Montar.encaixe_de(q).is_empty(): return {}
	var base: float = cena.solo(pt.x, pt.z); var l := []
	for id in doc.pecas:
		var o: Dictionary = doc.pecas[id]; if id == q.get("id", "") or absf(o.x - pt.x) > 30.0 or absf(o.z - pt.z) > 30.0 or not Prontos.e(o.item) or Montar.encaixe_de(o).is_empty(): continue
		l.append({"id": id, "item": o.item, "x": o.x, "y": o.y + cena.solo(o.x, o.z), "z": o.z, "giro": o.giro, "escala": o.escala, "figura": o.figura, "tamanho": o.tamanho})
	if l.is_empty(): return {}
	var r := Montar.grudar(q, l, Vector3(pt.x, pt.y + base, pt.z)); if not r.ok: return {}
	var v: Vector3 = r.pos; return {"pos": Vector3(v.x, v.y - cena.solo(v.x, v.z), v.z), "giro": r.giro}
func _girar_fantasma(g: float) -> void:
	colocando.giro = colocando.get("giro", 0.0) + g
	for k in colocando.nos.size(): colocando.rel[k] = colocando.rel[k].rotated(Vector3.UP, deg_to_rad(g)); var n: PecaCena = colocando.nos[k]; n.d.giro = wrapf(n.d.giro + g, -180, 180); n.rotation.y = deg_to_rad(n.d.giro)
	_fantasma(get_viewport().get_mouse_position())
# Peça nova sempre cai em cima da mesa, mesmo que o mouse esteja fora dela.
func _dentro(v: Vector3, tam := 1.0) -> Vector3:
	var r: Vector3 = doc.malha_em(v).encaixar(v, tam)
	if cena.mundo.ligado: return r
	var x := MesaCena.medidas(doc.mesa); var w: float = maxf(0.0, x.W / 2 - 0.05); var c: float = maxf(0.0, x.D / 2 - 0.05)
	if absf(r.x - x.cx) <= w and absf(r.z - x.cz) <= c: return r
	return doc.malha().encaixar(Vector3(x.cx + clampf(v.x - x.cx, -w, w), v.y, x.cz + clampf(v.z - x.cz, -c, c)), tam)
func _por(mais: bool) -> void:
	if colocando.tipo == "copia": _por_copias(mais); return
	var pos: Vector3 = colocando.no.position; pos.y = colocando.no.get_meta("y", 0.0); var gd: bool = colocando.no.has_meta("gruda"); if gd: pos = colocando.no.get_meta("gruda")
	var vis: Vector3 = colocando.no.visto(); var q := nova_de(colocando.item, colocando.tipo); q.giro = colocando.no.d.giro; var antes := doc.pecas.keys(); if q.get("vinculo", {}).get("k", "") == "pj": mais = false      # personagem só existe um
	if not mais: parar_de_colocar()
	if q.tipo == "token": por_token(colocando.item if mais else PecaCena.info(q.item), pos)
	else: _acrescentar(q, pos, gd)
	for k in doc.pecas: if not k in antes and cena.nos.has(k): cena.nos[k].vem_de(vis)
func _por_copias(mais: bool) -> void:
	var novas := []; var grupos := {}; var vis := []; doc.comecar("Duplicar")
	for k in colocando.pecas.size():
		var n: Dictionary = colocando.pecas[k].duplicate(true); var no: PecaCena = colocando.nos[k]; n.erase("id"); n.vinculo = _copia_vinculo(n.vinculo); n.x = no.position.x; n.z = no.position.z; n.y = no.get_meta("y", 0.0); n.giro = no.d.giro
		if n.grupo != "": n.grupo = grupos.get_or_add(n.grupo, Dados.novo_id())
		novas.append(doc.nova_peca(n).id); vis.append(no.visto())
	if not mais: parar_de_colocar()
	sel = novas; doc.fechar(); cena.escolher(sel); mao.som("solta")
	for k in novas.size(): if cena.nos.has(novas[k]): cena.nos[novas[k]].vem_de(vis[k])
func parar_de_colocar() -> void:
	if not colocando.is_empty(): for n in colocando.nos: n.queue_free()
	if not colocando.is_empty(): colocando = {}; ui.atualizar()
# Token ligado a uma ficha: se o personagem já está na mesa, é a peça dele que ganha a aparência nova.
func por_token(item: Dictionary, pos: Vector3) -> void:
	var q := nova_de(item, "token"); var v: Dictionary = q.vinculo
	if not v.is_empty():
		Dados.cfg.modelos[combate.chave_modelo(v)] = item.id; Dados.salvar_cfg()
		if v.k == "pj":
			for id in doc.pecas:
				if doc.pecas[id].vinculo.get("k", "") == "pj" and doc.pecas[id].vinculo.id == v.id: combate.trocar_modelo([id], item); escolher([id]); combate.olhar(id); ui.aviso("%s já estava na mesa e ganhou este token." % doc.pecas[id].nome); return
	_acrescentar(q, combate.livre(pos, q.tamanho))

# As peças escolhidas viram um item da biblioteca, do jeito que estão.
func guardar_conjunto(nome: String) -> void:
	if sel.is_empty(): return
	var ps := sel.map(func(i): var q: Dictionary = doc.pecas[i].duplicate(true); q.erase("id"); q.vinculo = {}; return q)
	var it := {"id": Dados.novo_id(), "nome": nome, "tipo": "conjunto", "pecas": ps, "favorito": false, "origem": "", "criado": Time.get_datetime_string_from_system(false, true).left(16)}
	DirAccess.make_dir_recursive_absolute(Dados.pasta_item(it.id)); Dados.salvar_item(it); var mn: String = Dados.pasta_item(ps[0].item) + "/miniatura.png" if ps[0].item != "" else ""
	if mn != "" and FileAccess.file_exists(mn): DirAccess.copy_absolute(mn, Dados.pasta_item(it.id) + "/miniatura.png")
	ui.biblioteca(); ui.aviso("\"%s\" guardado na biblioteca." % nome)
func por_conjunto(item: Dictionary, pos: Vector3) -> void: var g := copiadas; copiadas = item.pecas.duplicate(true); colar(pos); copiadas = g
func trazer_pecas(id: String) -> void:
	var d = Dados.abrir_mesa(id)
	if d == null or d.pecas.is_empty(): ui.aviso("Essa mesa não tem peças."); return
	var g := copiadas; copiadas = d.pecas.map(func(q): return Documento.PECA.merged(q, true)); var c := Vector3.ZERO
	for q in copiadas: c += Vector3(q.x, 0, q.z)
	colar(c / copiadas.size()); ui.aviso("%d peças vieram." % copiadas.size()); copiadas = g

func _acrescentar(q: Dictionary, pos: Vector3, exato := false) -> String:
	if q.tipo != "mapa" and not exato: pos = _dentro(pos)
	q.x = pos.x; q.y = pos.y; q.z = pos.z; if q.get("vinculo", {}).get("k", "") == "pj": for l in doc.mesa.lugares.lista: if l.get("pj", "") == q.vinculo.id: q.lugar = l.id
	if rede.sou_jogador(): q.lugar = rede.lugar; q.vinculo = {}
	doc.comecar("Colocar " + q.nome); var id: String = doc.nova_peca(q).id; sel = [id]; doc.fechar(); cena.escolher(sel); return id

# ---------------------------------------------------------------- Importar
func _soltou(arqs: PackedStringArray) -> void:
	if not rede.tenho("por"): ui.aviso("O Mestre não deixou você pôr arquivos na mesa."); return
	if ui.jan.ativo is Criador: ui.jan.ativo.soltou(arqs); return
	importar(Array(arqs), no_plano(get_viewport().get_mouse_position()))
func importar(arqs: Array, onde = null, por_na_mesa := true) -> void:
	var s := Importador.separar(arqs)
	for r in s.ruins:
		var pr: String = Importador.SO_NO_PROGRAMA.get(r.get_extension().to_lower(), "")
		ui.aviso("%s só abre no %s. Exporte de lá em FBX, GLB ou OBJ." % [r.get_file(), pr] if pr != "" else "%s não é modelo nem imagem." % r.get_file(), true)
	var n := 0; var total: int = s.modelos.size(); var pos: Vector3 = onde if onde != null else cam.alvo; pos.y = 0
	for a in s.modelos:
		var lado := ceili(sqrt(total)); imp.pedir(a, {"pos": pos + Vector3(n % lado, 0, n / lado) * 1.5 if por_na_mesa and total <= 40 else null, "mao": total == 1}); n += 1
	if total > 40: ui.aviso("%d modelos vão entrar só na biblioteca." % total)
	for a in s.imagens: imp.pedir(a, {"pos": pos if por_na_mesa else null, "imagem_solta": s.imagens.size() == 1})

# A imagem num tabuleiro: ele fica do formato dela.
func _veste(id: String, item: Dictionary) -> void: var q: Dictionary = doc.pecas[id]; q.item = item.id; q.comprimento = 0.0; q.cor = "ffffff"
func _importou(pd: Dictionary, item: Dictionary) -> void:
	PecaCena.infos[item.id] = item; ui.andamento(); ui.biblioteca()
	if item.tipo == "modelo" and not FileAccess.file_exists(Dados.pasta_item(item.id) + "/miniatura.png"): mini.pedir(item.id)
	for a in item.get("avisos", []): if a.begins_with("textura não encontrada"): ui.aviso("%s veio sem uma das pinturas: o arquivo dela não estava junto." % item.nome); break
	if pd.has("peca"):
		if doc.pecas.has(pd.peca): editar("Imagem do tabuleiro", func(): _veste(pd.peca, item))
		ui.remontar(); return
	if pd.get("tampo", false): editar("Foto no tampo", func(): doc.mesa.imagem = item.id); ui.remontar(); return
	if pd.get("pos") == null: return
	if item.tipo == "modelo":
		if pd.get("mao", false) and colocando.is_empty() and not ui.aberta() and gesto == "": colocar(item, "modelo"); return
		_acrescentar(nova_de(item, "modelo"), doc.malha_em(pd.pos).encaixar(pd.pos, 1.0))
	elif pd.get("imagem_solta", false): ui.escolher_uso(item, pd.pos)

# ---------------------------------------------------------------- Mesas
func antes_de_sair(f: Callable) -> void:
	if rede.sou_jogador(): f.call(); return
	doc.fechar()
	if not doc.sujo: f.call(); return
	ui.perguntar("Salvar a mesa antes?", "\"%s\" tem mudanças que ainda não foram salvas." % doc.mesa.nome, [["Salvar", func(): if salvar(): f.call()], ["Não salvar", func(): Dados.descartar_recuperacao(doc.id); f.call()], ["Cancelar", func(): pass]])
# Troca o modo de desenho: só dá abrindo outra janela.
func reabrir() -> void:
	ui.perguntar("Abrir o tabuleiro de novo?", "O modo econômico só muda ao abrir. Leva alguns segundos.", [["Abrir agora", func(): antes_de_sair(func(): rede._mostra = false; rede.fechar(); Recorte.esperar(); liga._srv.stop(); _relancar(); get_tree().quit())], ["Depois", func(): pass]])
func _relancar() -> void:
	var eco: bool = Dados.cfg.economico; OS.create_process(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"), "--rendering-method", "gl_compatibility" if eco else "forward_plus", "--"] + (["economico"] if eco else []) + Array(OS.get_cmdline_user_args()).filter(func(a): return not a in ["economico", "primeira"]))
func sair() -> void: antes_de_sair(func(): rede._mostra = false; rede.fechar(); Recorte.esperar(); get_tree().quit())

func nova(nome: String, modelo, w: int, c: int) -> void:
	parar_de_colocar(); sel = []; doc.novo(nome); doc.mesa.largura = w; doc.mesa.comprimento = c
	if modelo is int: ui.pn.conjunto(modelo); doc.mesa.ambiente = ["taverna", "taverna", "entardecer", "taverna", "neve", "vulcao", "masmorra", "dia"][modelo] if modelo < 8 else "taverna"
	elif Mundo.TIPOS.has(modelo): doc.mesa.mundo = Mundo.PADRAO.merged({"tipo": modelo, "semente": randi() % 99999}, true)
	else: _modelo_mesa(modelo)
	doc.mudou.emit(); cam.definir("livre"); cam.giro = 0; cam.inclina = -50; ver_tudo(); _arejar()
# Um pouco depois de trocar de mesa, solta as peças da mesa que ficou para trás.
var _arejando := false
func _arejar() -> void:
	if _arejando: return
	_arejando = true; await get_tree().create_timer(1.5).timeout; _arejando = false; var usa := {}
	for q in doc.pecas.values(): usa[q.item] = true
	PecaCena.largar(usa)
func _modelo_mesa(k: String) -> void:
	var a: Array = MesaCena.MODELOS[k]; doc.mesa.modelo = k; doc.mesa.cor1 = a[2]; doc.mesa.cor2 = a[3]; if doc.mesa.borda_tema == "lisa": doc.mesa.borda_cor = a[4]
	doc.mesa.imagem = ""; doc.mesa.malha.cor = _cor_malha(Color(a[2]))
static func _cor_malha(tampo: Color) -> String: return "26262b" if tampo.get_luminance() > 0.45 else Malha.PADRAO.cor

func abrir(id: String, arquivo := "mesa.json") -> bool:
	var d = Dados.abrir_mesa(id, arquivo)
	if d == null: ui.aviso("Esta mesa não abriu. Tente uma versão anterior em Minhas mesas.", true); return false
	Pacote.relembrar(d.pecas.map(func(q): return str(q.get("item", ""))) + [str(d.mesa.get("imagem", ""))]); parar_de_colocar(); sel = []; doc.carregar(id, d); ver_tudo(); cam.abrir(doc.mesa.camera); _arejar()
	if arquivo != "mesa.json": doc.sujo = true
	Dados.cfg.ultima_mesa = id; Dados.salvar_cfg(); ui.atualizar()
	var falta := doc.pecas.values().filter(func(q): return q.item != "" and PecaCena.info(q.item).is_empty()).size()
	if falta > 0: ui.aviso("%d peças perderam o modelo na biblioteca e aparecem como bloco." % falta, true)
	return true

func salvar() -> bool:
	if rede.sou_jogador(): ui.aviso("Quem guarda esta mesa é o Mestre."); return false
	doc.fechar(); var d := doc.exportar(); d.mesa.camera = cam.guardar()
	if not Dados.salvar_mesa(doc.id, d): ui.aviso("Não consegui salvar. A versão anterior continua inteira.", true); return false
	doc.sujo = false; Dados.cfg.ultima_mesa = doc.id; Dados.salvar_cfg(); ui.aviso("Mesa salva."); ui.atualizar(); _fotografar(doc.id); return true
func salvar_como(nome: String) -> bool: doc.fechar(); doc.id = Dados.novo_id(); doc.mesa.nome = nome; return salvar()

func _fotografar(id: String) -> void:
	if _capa: return
	_capa = SubViewport.new(); _capa.size = Vector2i(480, 270); _capa.world_3d = get_world_3d(); _capa.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(_capa)
	var c := Camera3D.new(); _capa.add_child(c); c.global_transform = cam.cam.global_transform; c.projection = cam.cam.projection; c.size = cam.cam.size; c.fov = cam.cam.fov; c.far = cam.cam.far; c.current = true
	for k in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_capa.get_texture().get_image().save_jpg(Dados.pasta_mesa(id) + "/capa.jpg", 0.85); _capa.queue_free(); _capa = null
