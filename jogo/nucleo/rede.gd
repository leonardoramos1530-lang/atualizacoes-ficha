class_name Rede
extends Node
# A mesa pela internet. O PC do Mestre manda: guarda a mesa, confere cada pedido e conta a todos o que mudou. Quem joga só tem uma cópia na memória.
# O que o Mestre esconde não sai do PC dele, e nada de gráficos, câmera ou desempenho passa por aqui: isso é de cada um.
# As cartas vão cifradas (Cofre) por um servidor público e gratuito (Mqtt), no máximo sete por segundo: por isso tudo o que há para dizer vai junto.

signal mudou
const VERSAO := 67; const PASSO := {"A": 130, "B": 80}; const CARTA := 90000; const BLOCO := 24000; const ULTIMA := 0xFFFFFFFF; const GENTE := 10
const MEXE := ["x", "y", "z", "giro"]      # o que quem joga muda numa peça dele
const PODE := ["mao", "medir", "apontar", "desenhar", "mapa", "focar", "acompanhar", "girar_esq", "girar_dir", "cima", "isometrica", "livre", "ultra", "paineis", "enquadrar", "grafico_menos", "grafico_mais"]
var p
var papel := ""                  # "", "mestre" ou "jogador"
var estado := ""                 # ligando, aberta, entrando, dentro, religando
var porque := ""                 # o que dizer na janela quando algo não vai bem
var codigo := ""
var lugar := ""                  # quem eu sou, quando jogo
var riscar := true               # quem joga pode desenhar
var gente := {}                  # Mestre: id -> {id, nome, lugar, ses, t}
var perto := {}                  # quem joga: lugar -> nome de quem está ligado
var comb := {}                   # quem joga: o combate que o Mestre deixa ver
var _cofre: Cofre; var _mq: Mqtt; var _ses := 0; var _n := 0; var _nc := 0; var _ligou := false; var _falhas := 0; var _volta := 0; var _tp := 0; var _tv := 0; var _conta := 0
var _cx := {}; var _bl := {}; var _fr := []; var _vez := ""      # o que espera para sair: mensagens, pedaços de arquivo e cartas prontas
var _visto := {}                 # quem mandou -> última carta, e os pedaços da que está chegando

func sou_jogador() -> bool: return papel == "jogador"
func sou_mestre() -> bool: return papel == "mestre"
func online() -> bool: return estado in ["aberta", "dentro"]
# Está ligado agora? id de um lugar da mesa.
func presente(l: String) -> bool:
	if sou_jogador(): return perto.has(l) or l == lugar
	return gente.values().any(func(g): return g.lugar == l)

# ---------------------------------------------------------------- Abrir, entrar e sair
func _sorte() -> int: return Crypto.new().generate_random_bytes(8).decode_s64(0)
func _zerar() -> void:
	_cx = {}; _bl = {}; _fr = []; _visto = {}; gente = {}; perto = {}; comb = {}; _pub = {}; _fonte = {}; _us = {}; _pmesa = {}; _fmesa = {}; _pcomb = {}; _v = 0; _doc = ""; _leva = {}; _meus = {}; _srv = {}; _ses = _sorte(); _n = 0; _nc = 0; _ligou = false; _falhas = 0; _volta = 0; porque = ""; lugar = ""; _mestre = 0
	_maos_fora(); _pend = {}; _ed = {}; _pm = {}; _feitos = []; _papel_ch = ""; _quero = []; _maos_u = {}; _soltar_pacs(); _falta = []; Pacote.negados = {}; _baixa = {}
func _ligar(cod: String) -> void:
	codigo = cod; _cofre = Cofre.new(cod); _mq = Mqtt.new(); _mq.veio.connect(_veio); _mq.ligou.connect(_entrou_rede); _mq.caiu.connect(_caiu)
	var me := sou_mestre(); _mq.assina = [_cofre.base + "/p"] if me else [_cofre.base + "/m", _cofre.base + "/j/" + _eu()]
	var t := "/m" if me else "/p"; _mq.despede = [_cofre.base + t, _cofre.fechar(_cabeca(ULTIMA, 0, 0, 1, 0, var_to_bytes({"de": _eu() if not me else "", "m": [{"t": "caiu"}]})), _cofre.base + t)]; _mq.ligar(cod.substr(1, 1))
func _eu() -> String:
	if not Dados.cfg.rede_id is String or Dados.cfg.rede_id.length() != 16: Dados.cfg.rede_id = Crypto.new().generate_random_bytes(8).hex_encode(); Dados.salvar_cfg()
	return Dados.cfg.rede_id
func abrir(novo := false) -> void:
	if papel != "": return
	_zerar(); papel = "mestre"; estado = "ligando"; riscar = Dados.cfg.rede_riscar; var c := Cofre.limpo(str(Dados.cfg.rede_codigo)); if c == "" or novo: c = Cofre.novo("B"); Dados.cfg.rede_codigo = c; Dados.salvar_cfg()
	_ligar(c); mudou.emit()
# Troca o código com a mesa aberta: quem tinha o antigo sai.
func outro_codigo() -> void: fechar(); abrir(true)
func entrar(cod: String, nome: String) -> void:
	var c := Cofre.limpo(cod); if c == "" or papel != "": return
	Dados.cfg.rede_nome = nome; Dados.cfg.rede_ultimo = c; Dados.salvar_cfg(); _zerar(); papel = "jogador"; estado = "entrando"; _era = p.doc.id if Dados.abrir_mesa(p.doc.id) != null else ""; _mostra = false; _t_entra = Time.get_ticks_msec(); _nonce = _sorte(); _ligar(c); mudou.emit()
# Fecha a mesa (Mestre) ou sai dela (quem joga), avisando os outros.
func fechar(motivo := "") -> void:
	if papel == "": return
	if _mq and _mq.on:
		_fr = []; _escrever("m" if sou_mestre() else "p", [{"t": "tchau"}]); for f in _fr: _mq.mandar(f[0], f[1])
		for k in 25: _mq.passo(); OS.delay_msec(8); if k > 6 and _mq.entalado() == 0: break
	if _mq: _mq.desligar(); _mq = null
	var era := papel; papel = ""; estado = ""; var mostrava := _mostra; _mostra = false
	if era == "mestre":
		for id in _leva.keys(): _devolve(id)
	elif mostrava: _largar_mesa()
	_zerar(); codigo = ""; mudou.emit()
	if motivo != "": p.ui.perguntar("Você saiu da mesa", motivo, [["Entendi", func(): pass]])
func _exit_tree() -> void: if _mq: _mq.desligar()

# ---------------------------------------------------------------- O fio: ligar, cair, religar
func _entrou_rede() -> void:
	_falhas = 0; _ligou = true; porque = ""
	if sou_mestre(): estado = "aberta"; _tv = 0
	else:
		_t_oi = 0
		if estado == "religando": estado = "entrando"; _nonce = _sorte(); _t_entra = Time.get_ticks_msec()
	mudou.emit()
func _caiu(_m: String) -> void:
	_falhas += 1; _volta = Time.get_ticks_msec() + int(minf(15.0, pow(1.7, _falhas)) * 1000.0); _fr = []
	if sou_mestre() and not _ligou and _falhas >= 4 and gente.is_empty():      # este servidor não responde: tenta no outro, com outro código
		var c := Cofre.novo("A" if codigo.substr(1, 1) == "B" else "B"); Dados.cfg.rede_codigo = c; Dados.salvar_cfg(); _mq.desligar(); _falhas = 0; _volta = 0; _ligar(c); return
	if _ligou: estado = "religando"
	porque = "A internet caiu. Tentando de novo." if _ligou else "Ainda sem resposta do servidor. Confira a internet." if _falhas > 1 else ""; mudou.emit()
func _process(_dt: float) -> void:
	if papel == "" or _mq == null: return
	var ag := Time.get_ticks_msec()
	if _mq.solto():
		if _volta > 0 and ag >= _volta: _volta = 0; _mq.religar()
		_arquivos(ag); return
	_mq.passo(); if papel == "" or _mq == null: return
	_arquivos(ag)
	if not _mq.on or ag < _tp: return
	_tp = ag + (PASSO.get(codigo.substr(1, 1), 130) if Mqtt.local == "" else 60); _conta += 1; _maozinhas(ag)
	if sou_mestre(): _passo_mestre(ag)
	else: _passo_jogador(ag)
	if papel != "" and _mq != null and _mq.on: _despachar()
func _por(top: String, m: Dictionary) -> void:
	if not _cx.has(top): _cx[top] = []
	_cx[top].append(m)
static func _cabeca(n: int, ses: int, i: int, k: int, cru: int, d: PackedByteArray, carta := 0) -> PackedByteArray:
	var h := PackedByteArray(); h.resize(24); h.encode_s64(0, ses); h.encode_u32(8, n); h.encode_u32(12, carta); h.encode_u16(16, i); h.encode_u16(18, k); h.encode_u32(20, cru); h.append_array(d); return h
func _escrever(top: String, ms: Array) -> void:
	var c := {"m": ms}; if sou_jogador(): c.de = _eu(); c.h = _mestre
	var b := var_to_bytes(c); var cru := 0; if b.size() > 300: cru = b.size(); b = b.compress(FileAccess.COMPRESSION_ZSTD)
	var k := ceili(b.size() / float(CARTA)); _nc += 1; var t := _cofre.base + ("/" if top in ["m", "p"] else "/j/") + top
	for i in k: _n += 1; _fr.append([t, _cofre.fechar(_cabeca(_n, _ses, i, k, cru, b.slice(i * CARTA, (i + 1) * CARTA), _nc), t)])
# Uma carta por vez. Cada destino tem a sua, e ninguém fura a fila.
func _despachar() -> void:
	if _mq.entalado() > 220000: return
	if _fr.is_empty():
		var ts := _cx.keys().filter(func(t): return not _cx[t].is_empty()); for t in _bl: if not _bl[t].is_empty() and not t in ts: ts.append(t)
		if ts.is_empty(): return
		ts.sort(); var dep := ts.filter(func(t): return t > _vez); _vez = dep[0] if not dep.is_empty() else ts[0]
		var ms: Array = _cx.get(_vez, []); _cx[_vez] = []; var bl: Array = _bl.get(_vez, [])
		for q in 3:
			if bl.is_empty(): break
			var b := _pedaco(bl.pop_front()); if not b.is_empty(): ms.append(b)
		if ms.is_empty(): return
		_escrever(_vez, ms)
	var f: Array = _fr.pop_front(); _mq.mandar(f[0], f[1])

func _veio(topico: String, dados: PackedByteArray) -> void:
	var x := _cofre.abrir(dados, topico); if x.size() < 24: return
	var s := x.decode_s64(0); var n := x.decode_u32(8); var carta := x.decode_u32(12); var i := x.decode_u16(16); var k := x.decode_u16(18); var cru := x.decode_u32(20); x = x.slice(24); var me := sou_mestre()
	if n == ULTIMA: var d = bytes_to_var(x) if x.size() >= 4 and x.size() < 400 else null; if d is Dictionary: _testamento(d)
	if n == ULTIMA: return
	if not _visto.has(s):
		if _visto.size() > 60: _visto.erase(_visto.keys()[0])
		_visto[s] = {"n": 0, "carta": -1, "ps": {}, "tam": 0}
	var v: Dictionary = _visto[s]; if n <= v.n: return      # carta repetida ou fora de hora
	v.n = n; if k < 1 or i >= k or k > (4 if me else 400) or cru > (600000 if me else 40000000): return
	if k > 1:
		if v.carta != carta: v.carta = carta; v.ps = {}
		v.ps[i] = x; if v.ps.size() < k: return
		x = PackedByteArray(); for q in k: x.append_array(v.ps[q])
		v.ps = {}
	if cru > 0: x = x.decompress(cru, FileAccess.COMPRESSION_ZSTD)
	if x.size() < 4: return
	var c = bytes_to_var(x); if not c is Dictionary or not c.get("m") is Array: return
	for m in c.m:
		if not m is Dictionary or not m.get("t") is String or papel == "": continue
		if me: _pedido(str(c.get("de", "")), s, c.get("h", 0), m)
		else: _noticia(s, m)
func _testamento(d: Dictionary) -> void:
	if sou_mestre(): var g: Dictionary = gente.get(str(d.get("de", "")), {}); if not g.is_empty(): g.t = mini(g.t, Time.get_ticks_msec() - 20000)      # pode ser só um soluço: espera um pouco
	if sou_jogador() and estado == "dentro": _ouvi = mini(_ouvi, Time.get_ticks_msec() - 20000)

# ---------------------------------------------------------------- No PC do Mestre
var _pub := {}; var _fonte := {}; var _us := {}; var _pmesa := {}; var _fmesa := {}; var _pcomb := {}; var _v := 0; var _doc := ""; var _de_u := {}
var _leva := {}                  # peça que alguém está arrastando: id -> {a: de onde saiu, g: quem, t}
var _fora := {}; var _lugares := {}; var _fotos := {}
func _passo_mestre(ag: int) -> void:
	for id in gente.keys(): if ag - gente[id].t > 35000: _saiu(id, "%s perdeu a ligação.")
	for id in _leva.keys(): if ag - _leva[id].t > 5000: _devolve(id)
	_buscar(ag)
	if ag > _tv:
		_tv = ag + 6000; _conferir_lugares(); _por("m", {"t": "vivo", "v": _v, "hora": p.cena._hora, "g": _ligados(), "r": riscar})
	if gente.is_empty(): return
	if _cx.get("m", []).is_empty() and _fr.is_empty(): _difundir()
func _ligados() -> Dictionary:
	var r := {}
	for g in gente.values(): r[g.lugar] = g.nome
	return r
# Sumiu para os outros: escondida, na névoa ou na mesa particular do Mestre.
func _some(id: String, q: Dictionary) -> bool:
	if q.oculta: return true
	var no = p.cena.nos.get(id); var mz: Mesinhas = p.cena.mesinhas
	if p.doc.mesa.nevoa.on and no != null and no.na_nevoa and not q.barra and q.lugar == "": return true
	if not p.cena.mundo.ligado and AreaMestre.cobre(p.doc.mesa, q.x, q.z): return true
	return not mz.lista.is_empty() and not mz.d.mestre_a_vista and mz.de_peca(q) == "mestre"
# A peça como os outros a conhecem: sem a ficha por trás e sem o nome que o Mestre não mostra.
func _publica(q: Dictionary, u: String) -> Dictionary:
	var r := q.duplicate(true); r.erase("id"); r.vinculo = {"k": "mon", "id": "", "u": u} if u != "" else {}; r.foto = _foto_de(q.foto) if q.foto != "" and q.item == "" else ""
	if not q.mostra_nome and q.lugar == "": r.nome = ""
	return r
func _foto_de(n: String) -> String: var h := "r" + n.sha256_text().left(24); _fotos[h] = n; return h
func _mesa_publica() -> Dictionary:
	var m: Dictionary = p.doc.mesa.duplicate(); for k in ["camera", "cameras", "marcas"]: m.erase(k)
	m = m.duplicate(true); m.nevoa.jogadores = true; for l in m.lugares.lista: l.erase("pj")
	return m
static func _magra(q: Dictionary) -> Dictionary:
	var r := {}
	for k in q: if not Documento.PECA.has(k) or Documento.PECA[k] != q[k]: r[k] = q[k]
	return r
# Compara com o que já foi contado e manda só a diferença.
func _difundir() -> void:
	if p.doc.id != _doc:
		var era := _doc != ""; _doc = p.doc.id; _pub = {}; _fonte = {}; _us = {}; _pmesa = {}; _fmesa = {}; _leva = {}
		_cx["m"] = []; if era: _conferir_lugares(); _sincronizar(); _v += 1; for g in gente.values(): _por(g.id, {"t": "troca", "l": g.lugar}.merged(_tudo())); _pcomb = {}; return
	var d := _sincronizar()
	if not d.is_empty(): _v += 1; d.t = "d"; d.v = _v; _por("m", d)
	if _conta % 4 == 0 or _pcomb.is_empty(): var c := _combate(); if c != _pcomb: _pcomb = c; _por("m", {"t": "comb", "d": c})
func _sincronizar() -> Dictionary:
	var novas := {}; var muda := {}; var fora := []; var vis := {}; var d := {}
	if _conta % 4 == 0 or _pub.is_empty():
		_de_u = {}; if not p.combate.por_uid.is_empty(): for id in p.doc.pecas: var u: String = p.combate.uid_de(id); if u != "": _de_u[id] = u
	for id in p.doc.pecas:
		var q: Dictionary = p.doc.pecas[id]; if _some(id, q): continue
		vis[id] = true; var u: String = _de_u.get(id, ""); if _pub.has(id) and _us[id] == u and _fonte[id] == q: continue
		var a := _publica(q, u); _fonte[id] = q.duplicate(true); _us[id] = u
		if not _pub.has(id): novas[id] = _magra(a)
		else:
			var c := {}; for k in a: if a[k] != _pub[id].get(k): c[k] = a[k]
			if not c.is_empty(): muda[id] = c
		_pub[id] = a
	for id in _pub.keys(): if not vis.has(id): fora.append(id); _pub.erase(id); _fonte.erase(id); _us.erase(id)
	if _fmesa != p.doc.mesa:
		_fmesa = p.doc.mesa.duplicate(true); var m := _mesa_publica(); var c := {}
		for k in m:
			if _pmesa.has(k) and _pmesa[k] == m[k]: continue
			var a = _pmesa.get(k); if k == "tracos" and a is Array and a.size() < m.tracos.size() and m.tracos.slice(0, a.size()) == a: d.tr = m.tracos.slice(a.size()); continue
			c[k] = m[k]
		_pmesa = m; if not c.is_empty(): d.m = c
	if not novas.is_empty(): d.n = novas
	if not muda.is_empty(): d.p = muda
	if not fora.is_empty(): d.x = fora
	return d
func _tudo() -> Dictionary:
	var ps := {}
	for id in _pub: ps[id] = _magra(_pub[id])
	return {"v": _v, "mesa": _pmesa, "pecas": ps}
# A ordem do combate: dos personagens vai tudo; das criaturas, só das que estão à vista, e sem a vida delas.
func _combate() -> Dictionary:
	var c: Dictionary = p.combate.comb(); if not p.liga.on or c.is_empty(): return {"l": []}
	var l := []; var v := ""; for x in p.combate.lista():
		var r := {"u": x.u, "n": x.n, "tp": x.tp, "tam": x.get("tam", 1), "ini": x.get("ini", 0), "falta": x.get("falta", false), "cx": x.get("cx", false), "cd": x.get("cd", []), "fic": "", "mon": "", "ft": "", "pv": 1, "pvm": 1, "pvt": 0, "m": 0, "mg": 0, "sv": true}
		if x.tp == "pj": r.sv = false; for k in ["pv", "pvm", "pvt", "m", "mg"]: r[k] = x.get(k, 0)
		else:
			var id: String = p.combate.peca_de(x.u); if x.tp != "covil" and not _pub.has(id): continue
			r.n = "Covil" if x.tp == "covil" else p.doc.pecas[id].nome if p.doc.pecas[id].mostra_nome else "Criatura"
		l.append(r); if x.u == p.combate.vez(): v = x.u
	return {"r": p.combate.rodada(), "v": v, "volta": 0, "l": l}

func _pedido(id: String, s: int, h, m: Dictionary) -> void:
	if id.length() != 16 or not id.is_valid_hex_number(): return
	if m.t == "oi": _chegou(id, s, m); return
	var g: Dictionary = gente.get(id, {}); if g.is_empty() or g.ses != s or h != _ses: return
	g.t = Time.get_ticks_msec()
	match m.t:
		"tchau": _saiu(id, "%s saiu da mesa.")
		"tudo": _sincronizar_ja(); _por(id, {"t": "tudo", "l": g.lugar}.merged(_tudo())); if not _pcomb.is_empty(): _por(id, {"t": "comb", "d": _pcomb})
		"mv": _mover(g, m)
		"nova": _nova(g, m)
		"ed": _edita(g, m)
		"del": _exclui(g, m)
		"mesa": _muda_mesa(g, m)
		"mo": if _ponto(m.get("v")): maos[g.lugar] = {"v": m.v, "e": str(m.get("e", "aberta")).left(8), "t": Time.get_ticks_msec()}
		"golpe": if _pode(g, "efeitos") and _ponto(m.get("v")) and Efeito.GOLPES.any(func(x): return x[0] == m.get("k")) and Time.get_ticks_msec() - g.get("gp", 0) > 250: g.gp = Time.get_ticks_msec(); var tg := clampf(float(m.get("tam", 1.0)), 0.3, 5.0); p.cena.raio(m.v, m.k, tg); p.mao.som(Efeito.som_de(m.k)); _por("m", {"t": "golpe", "v": m.v, "k": m.k, "tam": tg, "l": g.lugar})
		"tem", "naotem", "bloco": if m.get("k") is String: _chega(g, m)
		"risco": _risco(g, m.get("r"))
		"porta": _porta(g, m)
		"rola": _rola(g, m)
		"apaga": if m.get("k") is Array and riscar and _pode(g, "desenhar"): var ks: Array = m.k; _por_fora(g.nome + " apagou um risco", func(me, _ps): me.tracos = me.tracos.filter(func(t): return t.get("d", "") != g.lugar or not t.get("k", 0) in ks))
		"aponta":
			if not _ponto(m.get("v")) or Time.get_ticks_msec() - g.get("ap", 0) < 400: return
			g.ap = Time.get_ticks_msec(); var c: String = p.cor_de(g.lugar); p.mao.apontar(m.v, c, g.nome); _por("m", {"t": "aponta", "v": m.v, "c": c, "n": g.nome, "l": g.lugar})
		"cor": if m.get("c") is String and m.c.length() == 6 and m.c.is_valid_hex_number(): _por_fora(g.nome + " mudou de cor", func(me, _ps): for l in me.lugares.lista: if l.id == g.lugar and not me.lugares.lista.any(func(y): return y.id != g.lugar and y.cor == m.c): l.cor = m.c); p.ui.pessoas.refazer()
		"quer": if m.get("k") is String: _querem(g, m.k)
		"blocos": if m.get("k") is String and m.get("i") is Array: _pedem(g, m.k, m.i)
func _sincronizar_ja() -> void: var d := _sincronizar(); if not d.is_empty(): _v += 1; d.t = "d"; d.v = _v; _por("m", d)
static func _ponto(v) -> bool: return v is Vector3 and v.is_finite() and v.length() < 100000.0
static func _nome(t) -> String:
	var r := ""; for c in str(t).strip_edges().left(24): if c.unicode_at(0) >= 32 and not c in ["\u202e", "\u200b", "\u2066", "\u2067"]: r += c
	return r.strip_edges() if r.strip_edges() != "" else "Jogador"
func _chegou(id: String, s: int, m: Dictionary) -> void:
	var x = m.get("x", 0); if int(m.get("ver", 0)) != VERSAO: _por(id, {"t": "nao", "x": x, "pq": "versao"}); return
	if _fora.has(id): _por(id, {"t": "nao", "x": x, "pq": "fora"}); return
	var g: Dictionary = gente.get(id, {}); var nova := g.is_empty()
	if nova:
		if gente.size() >= GENTE: _por(id, {"t": "nao", "x": x, "pq": "cheia"}); return
		g = {"id": id, "nome": _nome(m.get("nome", "")), "lugar": ""}; g.lugar = _sentar(g); gente[id] = g
	g.ses = s; g.t = Time.get_ticks_msec(); _cx[id] = []; _bl[id] = []
	if p.doc.id != _doc: _difundir()
	_sincronizar_ja(); if _pcomb.is_empty(): _pcomb = _combate()
	_por(id, {"t": "bem", "x": x, "l": g.lugar, "r": riscar, "g": _ligados(), "hora": p.cena._hora, "comb": _pcomb}.merged(_tudo()))
	if nova: p.ui.aviso("%s entrou na mesa." % g.nome, true); _tv = 0; p.ui.pessoas.refazer(); mudou.emit()
func _saiu(id: String, t: String) -> void:
	var g: Dictionary = gente[id]; gente.erase(id); _cx.erase(id); _bl.erase(id)
	for i in _leva.keys(): if _leva[i].g == id: _devolve(i)
	p.ui.aviso(t % g.nome, true); _tv = 0; p.ui.pessoas.refazer(); mudou.emit()
func expulsar(id: String) -> void:
	if not gente.has(id): return
	_fora[id] = true; var ms := _fr; _fr = []; _escrever(id, [{"t": "fora"}]); _fr = ms + _fr; _saiu(id, "%s foi tirado da mesa.")
# O Mestre mudou o que alguém pode fazer (lugar "" = quem ainda vai entrar).
func permitir(l: String, d: Dictionary) -> void:
	p.editar("Permissões", func():
		if l == "": p.doc.mesa.lugares.padrao = d.duplicate(); return
		for x in p.doc.mesa.lugares.lista: if x.id == l: x.pode = d.duplicate())
	mudou.emit()
func perdoar() -> void: _fora = {}
# O lugar de quem chega: o que já era dele, o que tem o nome dele ou um novo.
func _sentar(g: Dictionary) -> String:
	var l: Array = p.doc.mesa.lugares.lista; var livre := func(x) -> bool: return not gente.values().any(func(y): return y.lugar == x.id)
	for x in l: if x.id == _lugares.get(g.id, "") and livre.call(x): return x.id
	for x in l: if str(x.nome).strip_edges().to_lower() == g.nome.to_lower() and livre.call(x): _lugares[g.id] = x.id; return x.id
	var novo := Dados.novo_id(); var cor := "d83a34"; for k in [1, 6, 4, 3, 8, 2, 5, 9, 0, 10, 7, 11]: if not l.any(func(x): return x.cor == Pessoas.CORES[k][0]): cor = Pessoas.CORES[k][0]; break
	_por_fora(g.nome + " entrou", func(me, _ps): me.lugares.lista.append({"id": novo, "nome": g.nome, "cor": cor, "pj": "", "pode": me.lugares.get("padrao", {}).duplicate()})); _lugares[g.id] = novo; return novo
func _conferir_lugares() -> void:      # o Mestre abriu outra mesa ou desfez a entrada de alguém
	for g in gente.values():
		if p.doc.mesa.lugares.lista.any(func(x): return x.id == g.lugar): continue
		g.lugar = ""; g.lugar = _sentar(g); _por(g.id, {"t": "lugar", "l": g.lugar}); mudou.emit()
func mudar_lugar(id: String, l: String) -> void:
	for o in gente.values(): if o.lugar == l and o.id != id: o.lugar = gente[id].lugar; _lugares[o.id] = o.lugar; _por(o.id, {"t": "lugar", "l": o.lugar})
	gente[id].lugar = l; _lugares[id] = l; _por(id, {"t": "lugar", "l": l}); _tv = 0; p.ui.pessoas.refazer(); mudou.emit()
# Uma mudança que veio de fora. Se o Mestre estiver no meio de um gesto, entra por baixo dele, sem atrapalhar o desfazer.
func _por_fora(rotulo: String, f: Callable) -> void:
	if p.doc._antes.is_empty(): p.editar(rotulo, func(): f.call(p.doc.mesa, p.doc.pecas)); return
	f.call(p.doc.mesa, p.doc.pecas); f.call(p.doc._antes.mesa, p.doc._antes.pecas); p.doc.sujo = true; p.cena.atualizar()
func _desliza(id: String) -> void:
	var no = p.cena.nos.get(id); if no == null: return
	var v: Vector3 = no.visto(); p.cena.uma(id); if no.position.distance_to(v) > 0.02: no.vem_de(v, true)
func _escreve(id: String, v: Array) -> void:
	for ps in [p.doc.pecas] + ([p.doc._antes.pecas] if not p.doc._antes.is_empty() else []): if ps.has(id): for k in 4: ps[id][MEXE[k]] = v[k]
func _devolve(id: String) -> void:
	if p.doc.pecas.has(id): _escreve(id, _leva[id].a); _desliza(id)
	_leva.erase(id)
func _mover(g: Dictionary, m: Dictionary) -> void:
	if not m.get("p") is Dictionary or m.p.size() > 300: return
	var fim: bool = m.get("fim", false) == true; var foi := {}; var nega := ""
	for id in m.p:
		var v = m.p[id]; if not id is String or not p.doc.pecas.has(id) or not v is Array or v.size() != 4 or not v.all(func(n): return (n is float or n is int) and is_finite(n)): continue
		var q: Dictionary = p.doc.pecas[id]; if not (q.lugar == g.lugar and _pode(g, "mover") or _pode(g, "mover_todas")) or q.bloqueada or q.oculta or p.gesto == "mover" and p.g_origem.has(id) or _leva.has(id) and _leva[id].g != g.id: nega = "O Mestre está com esta peça." if p.gesto == "mover" else "Esta peça não é sua."; continue
		if not _leva.has(id): _leva[id] = {"a": [q.x, q.y, q.z, q.giro], "g": g.id, "t": 0}
		_leva[id].t = Time.get_ticks_msec(); foi[id] = [clampf(v[0], -60000, 60000), clampf(v[1], -3000, 3000), clampf(v[2], -60000, 60000), wrapf(v[3], -180.0, 180.0)]
	if not fim: for id in foi: _escreve(id, foi[id]); _desliza(id)
	if not fim: return
	var ant := {}; var passou := false
	for id in foi:
		var a: Array = _leva[id].a; _leva.erase(id); _escreve(id, a); ant[id] = a
		if not p.combate.pode_andar(id, Vector3(a[0], a[1], a[2]), Vector3(foi[id][0], foi[id][1], foi[id][2])): passou = true
	if passou: nega = "Passa do deslocamento que resta."; for id in foi: _desliza(id)
	elif not foi.is_empty():
		var vs := {}; for id in foi: if p.cena.nos.has(id): vs[id] = p.cena.nos[id].visto()
		var sz := []; _por_fora(g.nome + " moveu", func(_me, ps):
			for id in foi: if ps.has(id): for k in 4: ps[id][MEXE[k]] = foi[id][k]
			if sz.is_empty(): sz.append(p.atravessa(foi.keys()))
			for id in sz[0]: vs.erase(id); if ps.has(id): for k in 4: ps[id][MEXE[k]] = sz[0][id][k])
		for id in vs: if p.cena.nos.has(id) and p.cena.nos[id].position.distance_to(vs[id]) > 0.02: p.cena.nos[id].vem_de(vs[id])
		for id in foi: var a: Array = ant[id]; p.combate.andou(id, Vector3(a[0], a[1], a[2]), Vector3(foi[id][0], foi[id][1], foi[id][2]))
		p.mao.som("solta", 0.6)
	_sincronizar_ja(); _feito_p(g, m, nega)
func _risco(g: Dictionary, r) -> void:
	if not riscar or not _pode(g, "desenhar") or not _traco_ok(r) or p.doc.mesa.tracos.size() > 3000: return
	var t := {"c": r.c, "l": clampf(r.l, 0.02, 1.0), "p": r.p, "d": g.lugar, "k": int(r.get("k", 0))}; if r.get("f") is float: t.f = clampf(r.f, 0.0, 1.0)
	if r.get("tx") is String: t.tx = r.tx.strip_edges().left(60)
	if r.get("tr") == true: t.tr = true
	_por_fora(g.nome + " desenhou", func(me, _ps): me.tracos.append(t.duplicate(true)))
static func _traco_ok(r) -> bool: return r is Dictionary and r.get("c") is String and r.c.length() <= 9 and (r.get("l") is float or r.get("l") is int) and r.get("p") is Array and r.p.size() >= 2 and r.p.size() <= 6000 and r.p.size() % 2 == 0 and r.p.all(func(n): return (n is float or n is int) and is_finite(n) and absf(n) < 100000.0)
# O que acontece na mesa e não fica guardado nela.
func apontei(v: Vector3) -> void:
	if sou_mestre() and not gente.is_empty(): _por("m", {"t": "aponta", "v": v, "c": p.cor_de("mestre"), "n": "Mestre", "l": "mestre"})
	elif estado == "dentro": _por("p", {"t": "aponta", "v": v})
func golpe(v: Vector3, k: String, tam: float) -> void:
	if sou_mestre() and not gente.is_empty(): _por("m", {"t": "golpe", "v": v, "k": k, "tam": tam, "l": "mestre"})
	elif estado == "dentro": _por("p", {"t": "golpe", "v": v, "k": k, "tam": tam})
# ---- Dados: o jogador pede, o PC do Mestre sorteia e todos veem o mesmo resultado.
func rolar(txt: String, so_mestre := false) -> void: _por("p", {"t": "rola", "x": txt.left(60), "e": Dados.cfg.dados.get("est", {}), "so": so_mestre})
func rolou(r: Dictionary, est: Dictionary, nome: String, cor: String, para := "m") -> void: _por(para, {"t": "rolou", "r": r, "e": est, "n": nome, "c": cor})
func _rola(g: Dictionary, m: Dictionary) -> void:
	if not _pode(g, "dados") or Time.get_ticks_msec() - g.get("dd", 0) < 700: return
	var x := Rolagem.ler(str(m.get("x", "")).left(60)); if not x.ok: return
	g.dd = Time.get_ticks_msec(); var r := Rolagem.sortear(x); var e := _est(m.get("e")); var c := str(Permissao.lugar(p.doc.mesa, g.lugar).get("cor", "f0c060")); var so: bool = m.get("so") == true; rolou(r, e, g.nome, c, g.id if so else "m"); p.chegou_rolagem(r, e, g.nome, Color(c) if Color.html_is_valid(c) else Color("f0c060"), so)
static func _est(e) -> Dictionary:
	var r := {}; if not e is Dictionary: return r
	for k in e: if str(k).length() < 6 and e[k] is Dictionary and r.size() < 10: r[str(k)] = {"id": str(e[k].get("id", "ouro")).left(24), "fonte": str(e[k].get("fonte", "")).left(30), "cores": e[k].cores if e[k].get("cores") is Dictionary and e[k].cores.size() < 8 else {}}
	return r
func porta(casa: bool, id: String, k: String, v: int) -> void: if estado == "dentro": _por("p", {"t": "porta", "casa": casa, "id": id, "k": k, "v": v})
# O jogador abriu ou fechou uma porta: o PC do Mestre confere se ela existe e se não está trancada.
func _porta(g: Dictionary, m: Dictionary) -> void:
	var casa: bool = m.get("casa") == true; var id := str(m.get("id", "")).left(48); var k := str(m.get("k", "")).left(12); var v := 1 if int(m.get("v", 0)) == 1 else 0
	if not _pode(g, "portas") or id == "" or k == "" or Time.get_ticks_msec() - g.get("pt", 0) < 150: return
	g.pt = Time.get_ticks_msec(); var e: Dictionary = {}
	if casa:
		if not p.cena.mundo.ligado or not p.cena.mundo.tem_porta(id, k): return
		e = p.doc.mesa.mundo.get("portas", {}).get(id, {})
	else:
		if not p.doc.pecas.has(id) or p.doc.pecas[id].oculta or not p.cena.nos.has(id) or not p.cena.nos[id].portas().any(func(n): return n.get_meta("porta").k == k): return
		e = p.doc.pecas[id].portas
	if int(e.get(k, 0)) == 2: return
	_por_fora(g.nome + (" abriu uma porta" if v == 1 else " fechou uma porta"), func(me, ps): Portas.grava(me, ps, casa, id, k, v))
func por_riscar(s: bool) -> void: riscar = s; Dados.cfg.rede_riscar = s; Dados.salvar_cfg(); _tv = 0

# ---- O que os jogadores com permissão mudam: cada pedido é conferido aqui, no PC do Mestre
func _pode(g: Dictionary, k: String) -> bool: return Permissao.tem(p.doc.mesa, g.lugar, k)
func _feito_p(g: Dictionary, m: Dictionary, nega := "") -> void: _por(g.id, {"t": "feito", "q": m.get("q", 0), "pq": nega, "v": _v})
func _dele(g: Dictionary, q: Dictionary, k: String) -> bool: return not q.oculta and (q.lugar == g.lugar and _pode(g, k) or _pode(g, k + "_todas"))
func _nova(g: Dictionary, m: Dictionary) -> void:
	var id = m.get("id"); var nega := ""
	if not id is String or id.length() < 8 or id.length() > 24 or not id.is_valid_hex_number() or not m.get("d") is Dictionary: return
	if not _pode(g, "por"): nega = "O Mestre não deixou você pôr peças."
	elif p.doc.pecas.size() >= 3000: nega = "A mesa está cheia de peças."
	elif not p.doc.pecas.has(id):
		var q := _peca(id, m.d); q.vinculo = {}; q.oculta = false; q.foto = ""; q.x = clampf(q.x, -60000, 60000); q.y = clampf(q.y, -3000, 3000); q.z = clampf(q.z, -60000, 60000); if not _pode(g, "mestre"): q.lugar = g.lugar
		if q.item != "" and not Prontos.e(q.item) and PecaCena.info(q.item).is_empty() and not _quero.any(func(x): return x[1] == q.item): PecaCena.infos.erase(q.item); _quero.append([g.id, q.item])
		_por_fora(g.nome + " colocou " + (q.nome if q.nome != "" else "uma peça"), func(_me, ps): ps[id] = q.duplicate(true)); p.mao.som("solta", 0.6)
	_sincronizar_ja(); _feito_p(g, m, nega)
func _edita(g: Dictionary, m: Dictionary) -> void:
	if not m.get("p") is Dictionary or m.p.size() > 200: return
	var ok := {}; var nega := ""
	for id in m.p:
		if not p.doc.pecas.has(id) or not m.p[id] is Dictionary: continue
		var q: Dictionary = p.doc.pecas[id]
		if not _dele(g, q, "mover" if m.p[id].keys() == ["tomba"] else "editar") or q.bloqueada and not _pode(g, "editar_todas"): nega = "O Mestre não deixou você mudar esta peça."; continue
		var c := {}; for k in m.p[id]: if Documento.PECA.has(k) and not k in ["id", "vinculo", "oculta", "foto"] + MEXE and (k != "lugar" or _pode(g, "editar_todas")) and (k != "bloqueada" or _pode(g, "editar_todas")): c[k] = m.p[id][k]
		var cheia := _peca(id, q.merged(c, true)); for k in c: c[k] = cheia[k]
		if not c.is_empty(): ok[id] = c
	if not ok.is_empty(): _por_fora(g.nome + " mudou", func(_me, ps): for id in ok: if ps.has(id): ps[id].merge(ok[id].duplicate(true), true))
	_sincronizar_ja(); _feito_p(g, m, nega)
func _exclui(g: Dictionary, m: Dictionary) -> void:
	if not m.get("ids") is Array: return
	var l := []; var nega := ""
	for id in m.ids: if p.doc.pecas.has(id): var q: Dictionary = p.doc.pecas[id]; if not q.bloqueada and (q.lugar == g.lugar and _pode(g, "excluir") or _pode(g, "editar_todas")): l.append(id)
	else: nega = "O Mestre não deixou você excluir esta peça."
	if not l.is_empty(): _por_fora(g.nome + " excluiu", func(_me, ps): for id in l: ps.erase(id))
	_sincronizar_ja(); _feito_p(g, m, nega)
func _muda_mesa(g: Dictionary, m: Dictionary) -> void:
	if not m.get("d") is Dictionary: return
	var c := {}; var nega := ""
	for k in m.d: if Documento.MESA.has(k): if Permissao.parte(p.doc.mesa, g.lugar, k): c[k] = m.d[k]
	else: nega = "Só o Mestre muda isto."
	if c.has("nevoa") and c.nevoa is Dictionary: c.nevoa = p.doc.mesa.nevoa.merged(c.nevoa, true); c.nevoa.jogadores = p.doc.mesa.nevoa.jogadores
	if not c.is_empty():
		var cheia := _mesa(p.doc.mesa.merged(c, true)); for k in c.keys(): if k != "nevoa": c[k] = cheia[k]
		_por_fora(g.nome + " mudou a mesa", func(me, _ps): me.merge(c.duplicate(true), true))
	_sincronizar_ja(); _feito_p(g, m, nega)

# ---- As mãos de todos: onde o mouse de cada um aponta na mesa
var maos := {}; var _minha := [Vector3.INF, ""]; var _tm_mo := 0      # lugar -> {v, e: pose, t}
func _maos_fora() -> void: maos = {}
func _maozinhas(ag: int) -> void:
	if estado != ("aberta" if sou_mestre() else "dentro") or ag < _tm_mo: return
	_tm_mo = ag + 70; var eu = p.mao.onde(); var e: String = p.mao.gesto_de()
	if sou_jogador():
		if eu != null and (_minha[0].distance_to(eu) > 0.03 or _minha[1] != e): _minha = [eu, e]; _por("p", {"t": "mo", "v": eu, "e": e})
		return
	if gente.is_empty(): maos = {}; return
	if Dados.cfg.rede_mao and eu != null: maos["mestre"] = {"v": eu, "e": e, "t": ag}
	else: maos.erase("mestre")
	for l in maos.keys(): if l != "mestre" and not gente.values().any(func(g): return g.lugar == l): maos.erase(l)
	var r := {}; for l in maos: if l == "mestre" or not Permissao.lugar(p.doc.mesa, l).get("mao_oculta", false): r[l] = [maos[l].v, maos[l].e]
	if r != _maos_u: _maos_u = r; _por("m", {"t": "maos", "m": r})
var _maos_u := {}
func _vem_maos(m: Dictionary) -> void:
	var r := {}; for l in m: if l is String and l != lugar and m[l] is Array and m[l].size() == 2 and _ponto(m[l][0]) and m[l][1] is String: r[l] = {"v": m[l][0], "e": m[l][1].left(8), "t": Time.get_ticks_msec()}
	maos = r

# ---- O que um jogador traz do PC dele: vem aos pedaços, fica na memória e o Mestre repassa aos outros
var _quero := []; var _vem := {}      # [[quem, item]]; o que está chegando
func _buscar(ag: int) -> void:
	if _vem.has("tar"):
		if not _vem.s.get("pronto", false): return
		WorkerThreadPool.wait_for_task_completion(_vem.tar); var k: String = _vem.k; var x: Dictionary = _vem.s.x
		if x.is_empty(): Pacote.negados[k] = true
		else:
			Pacote.entregar(k, x); _pacs[k] = {"s": {}, "espera": [], "t": ag, "d": _vem.b, "h": _vem.h, "i": 0, "fixo": true}; if Dados.cfg.rede_guardar: Pacote.guardar(k, _vem.b)
			_usar(k); _por("m", {"t": "velho", "k": k})
		_vem = {}; return
	if _vem.is_empty():
		while not _quero.is_empty():
			var q: Array = _quero.pop_front(); if gente.has(q[0]): _vem = {"g": q[0], "k": q[1], "n": 0, "t": ag, "t0": ag, "ps": {}, "pd": {}}; _por(q[0], {"t": "quer", "k": q[1]}); return
		return
	if not gente.has(_vem.g) or ag - _vem.t > 30000: Pacote.negados[_vem.k] = true; _usar(_vem.k); _vem = {}; return
	if _vem.n == 0: return
	for i in _vem.pd.keys(): if _vem.ps.has(i) or ag - _vem.pd[i] > 6000: _vem.pd.erase(i)
	if _vem.pd.size() > 7: return
	var ps := []; for i in _partes(_vem.n): if ps.size() + _vem.pd.size() < 14 and not _vem.ps.has(i) and not _vem.pd.has(i): ps.append(i); _vem.pd[i] = ag
	if not ps.is_empty(): _por(_vem.g, {"t": "blocos", "k": _vem.k, "i": ps})
func _chega(g: Dictionary, m: Dictionary) -> void:
	if _vem.is_empty() or _vem.has("tar") or _vem.g != g.id or _vem.k != m.k: return
	_vem.t = Time.get_ticks_msec()
	match m.t:
		"naotem": Pacote.negados[m.k] = true; p.ui.aviso("Não consegui receber uma peça de %s." % g.nome, true); _vem = {}; _usar(m.k)
		"tem": if m.get("n") is int and m.n > 0 and m.n <= Pacote.MAIOR and m.get("h") is String: _vem.n = m.n; _vem.h = m.h
		"bloco":
			if _vem.n == 0 or not m.get("i") is int or not m.get("b") is PackedByteArray or m.i < 0 or m.i >= _partes(_vem.n) or m.b.size() != mini(BLOCO, _vem.n - m.i * BLOCO): return
			_vem.ps[m.i] = m.b; if _vem.ps.size() < _partes(_vem.n): return
			var b := PackedByteArray(); for i in _partes(_vem.n): b.append_array(_vem.ps[i])
			var h := HashingContext.new(); h.start(HashingContext.HASH_SHA256); h.update(b); if h.finish().hex_encode() != _vem.h: _vem.ps = {}; _vem.pd = {}; return
			_vem.b = b; _vem.s = {"d": b}; _vem.tar = WorkerThreadPool.add_task(Pacote.abrir.bind(_vem.s))
# No PC do jogador: entrega o que é dele quando o Mestre pede.
func _mandar_meu(k: String) -> void:
	if not _pend.values().any(func(x): return x.d.get("item", "") == k) and not _srv.pecas.values().any(func(q): return q.item == k and q.lugar == lugar) or Pacote.remotos.has(k): return
	if not _pacs.has(k): var s := {"info": PecaCena.info(k).duplicate(true)}; _pacs[k] = {"s": s, "espera": ["p"], "t": Time.get_ticks_msec(), "i": 0, "fixo": true, "tar": WorkerThreadPool.add_task(Pacote.fazer.bind(k, s))}
	elif _pacs[k].has("h"): _por("p", {"t": "tem", "k": k, "n": _pacs[k].d.size(), "h": _pacs[k].h})
func _mandar_blocos(k: String, l: Array) -> void:
	if not _pacs.has(k) or not _pacs[k].has("h"): return
	var f: Array = _bl.get("p", []); _bl["p"] = f; for i in l.slice(0, 24): if i is int and i >= 0 and i * BLOCO < _pacs[k].d.size() and f.size() < 48 and not [k, i] in f: f.append([k, i])

# ---- Os arquivos do Mestre, entregues na hora em que alguém precisa deles
var _pacs := {}                  # item -> {s: trabalho, tar, d, h, espera, t, i}
func _usado(k: String) -> bool:
	if k.begins_with("foto:"): return _pub.values().any(func(q): return q.foto != "" and "foto:" + q.foto == k)
	return Pacote.item_ok(k) and not Prontos.e(k) and (_pmesa.get("imagem", "") == k or _pub.values().any(func(q): return q.item == k or k in Estados.itens(q)))
func _querem(g: Dictionary, k: String) -> void:
	if not _usado(k): _por(g.id, {"t": "naotem", "k": k, "pq": "sumiu"}); return
	if not _pacs.has(k):
		var s := {}; var i := {}
		if k.begins_with("foto:"): s.foto = Dados.raiz + "/fotos/" + str(_fotos.get(k.substr(5), "")).get_file()
		elif Pacote.guardado(k): var gb := Pacote.ler_guardado(k); var gh := HashingContext.new(); gh.start(HashingContext.HASH_SHA256); gh.update(gb); _pacs[k] = {"s": {}, "espera": [], "t": 0, "i": 0, "fixo": true, "d": gb, "h": gh.finish().hex_encode()}
		else: i = PecaCena.info(k); s.info = i.duplicate(true)
		if not _pacs.has(k): _pacs[k] = {"s": s, "espera": [], "t": 0, "i": hash(i), "tar": WorkerThreadPool.add_task(Pacote.fazer.bind(k, s))}
	var q: Dictionary = _pacs[k]; q.t = Time.get_ticks_msec()
	if q.has("h"): _por(g.id, {"t": "tem", "k": k, "n": q.d.size(), "h": q.h})
	elif q.has("pq"): _por(g.id, {"t": "naotem", "k": k, "pq": q.pq})
	elif not g.id in q.espera: q.espera.append(g.id)
func _pedem(g: Dictionary, k: String, l: Array) -> void:
	if not _pacs.has(k) or not _pacs[k].has("h") or not _usado(k): return
	_pacs[k].t = Time.get_ticks_msec(); var f: Array = _bl.get(g.id, []); _bl[g.id] = f
	for i in l.slice(0, 24): if i is int and i >= 0 and i * BLOCO < _pacs[k].d.size() and f.size() < 48 and not [k, i] in f: f.append([k, i])
func _pedaco(x: Array) -> Dictionary: return {"t": "bloco", "k": x[0], "i": x[1], "b": _pacs[x[0]].d.slice(x[1] * BLOCO, (x[1] + 1) * BLOCO)} if _pacs.has(x[0]) and _pacs[x[0]].has("d") else {}
func _soltar_pacs() -> void:
	for k in _pacs: if _pacs[k].has("tar"): WorkerThreadPool.wait_for_task_completion(_pacs[k].tar)
	_pacs = {}
	if _abre.has("tar"): WorkerThreadPool.wait_for_task_completion(_abre.tar)
	_abre = {}
	if _vem.has("tar"): WorkerThreadPool.wait_for_task_completion(_vem.tar)
	_vem = {}
func _pacotes() -> void:
	var soma := 0
	for k in _pacs.keys():
		var q: Dictionary = _pacs[k]
		if q.has("tar") and q.s.get("pronto", false):
			WorkerThreadPool.wait_for_task_completion(q.tar); q.erase("tar")
			if q.s.has("d"): q.d = q.s.d; var h := HashingContext.new(); h.start(HashingContext.HASH_SHA256); h.update(q.d); q.h = h.finish().hex_encode()
			else:
				q.pq = q.s.pq; var n: String = str(PecaCena.info(k).get("nome", "")) if not k.begins_with("foto:") else "Uma foto"
				p.ui.aviso({"pessoal": "\"%s\" é de uso pessoal e não sai deste PC. Os jogadores veem um bloco no lugar.", "grande": "\"%s\" é grande demais para ir pela internet. Os jogadores veem um bloco no lugar."}.get(q.pq, "\"%s\" não pôde ser enviado aos jogadores.") % n, true)
			q.s = {}; for id in q.espera: if gente.has(id) or id == "p": _por(id, {"t": "tem", "k": k, "n": q.d.size(), "h": q.h} if q.has("h") else {"t": "naotem", "k": k, "pq": q.pq})
			q.espera = []
		elif not q.get("fixo", false) and not q.has("tar") and _conta % 16 == 0 and not k.begins_with("foto:") and hash(PecaCena.info(k)) != q.i: _pacs.erase(k); _por("m", {"t": "velho", "k": k}); continue      # o Mestre mudou este item
		if q.has("d") and not q.get("fixo", false): soma += q.d.size()
	if soma > 100000000:
		var l := _pacs.keys().filter(func(k): return _pacs[k].has("d") and not _pacs[k].get("fixo", false)); l.sort_custom(func(a, b): return _pacs[a].t < _pacs[b].t); if Time.get_ticks_msec() - _pacs[l[0]].t > 20000: _pacs.erase(l[0])

# ---------------------------------------------------------------- No PC de quem joga
var _srv := {}                   # a mesa como o Mestre contou: {mesa, pecas}
var _meus := {}                  # o que mexi e ele ainda não confirmou: id -> {v, q, t}
var _mestre := 0; var _nonce := 0; var _t_oi := 0; var _t_entra := 0; var _ouvi := 0; var _era := ""; var _mostra := false; var _q := 0; var _t_tudo := 0; var _ve := 0; var _vivo_mv := {}
func _passo_jogador(ag: int) -> void:
	if estado == "entrando":
		if ag > _t_oi: _t_oi = ag + 4000; _cx["p"] = []; _por("p", {"t": "oi", "x": _nonce, "nome": Dados.cfg.rede_nome, "ver": VERSAO})
		if ag - _t_entra > 16000 and porque == "": porque = "Ninguém respondeu ainda. Confira o código e veja se o Mestre está com a mesa aberta."; mudou.emit()
		return
	if estado != "dentro": return
	if ag - _ouvi > 26000: estado = "entrando"; _t_entra = ag; _nonce = _sorte(); porque = "O Mestre ficou sem ligação. Esperando por ele."; mudou.emit(); return
	if ag > _tv: _tv = ag + 8000; _por("p", {"t": "vivo"})
	if p.gesto == "mover" and p.g_andou:      # os outros veem a peça andando na minha mão
		var l := {}; for id in p.g_origem: if p.doc.pecas.has(id): var q: Dictionary = p.doc.pecas[id]; l[id] = [q.x, q.y, q.z, q.giro]
		if l != _vivo_mv or _conta % 12 == 0: _vivo_mv = l; _por("p", {"t": "mv", "p": l})
	elif not _vivo_mv.is_empty():      # desisti no meio do caminho: a peça volta para todos
		var l := {}; for id in _vivo_mv: if p.doc.pecas.has(id): var q: Dictionary = p.doc.pecas[id]; l[id] = [q.x, q.y, q.z, q.giro]
		_vivo_mv = {}; _q += 1; _por("p", {"t": "mv", "p": l, "fim": true, "q": _q})
	var velho := false; for x in [_meus, _ed, _pend]: for id in x.keys(): if ag - x[id].t > (9000 if not x[id].get("arq", false) else 120000): x.erase(id); velho = true
	if not _pm.is_empty() and ag - _pm.t > 9000: _pm = {}; velho = true
	if velho: _montar()
	if _ve > 0 and ag > _ve: _ve = 0; p.cena.enxergar(); p.combate.pintar()
func _pedir_tudo() -> void: var ag := Time.get_ticks_msec(); if ag > _t_tudo: _t_tudo = ag + 2500; _por("p", {"t": "tudo"})
func _noticia(s: int, m: Dictionary) -> void:
	if estado == "entrando":
		if not m.get("x") is int or m.x != _nonce or _nonce == 0: return
		if m.t == "bem": _bem_vindo(s, m)
		elif m.t == "nao": fechar({"versao": "O Mestre usa outra versão do tabuleiro. Os dois precisam da mesma (esta é a %s). Feche, abra JOGAR de novo e clique em Atualizar agora." % Atualiza.NOME, "cheia": "A mesa já está cheia.", "fora": "O Mestre tirou você desta mesa."}.get(m.get("pq"), "O Mestre não deixou entrar."))
		return
	if s != _mestre or estado != "dentro": return
	_ouvi = Time.get_ticks_msec()
	match m.t:
		"d":
			if int(m.get("v", 0)) <= _v: return
			if int(m.v) != _v + 1: _pedir_tudo(); return
			_v = m.v; _diferenca(m); _conferir_feitos(false)
		"tudo", "troca":
			if m.get("l") is String: lugar = m.l
			_inteira(m); _sou(lugar); _conferir_feitos(false)
			if m.t == "troca": p.sel = []; p.ver_tudo(); p.cam.pular()
		"vivo":
			if int(m.get("v", 0)) != _v: _pedir_tudo()
			_hora(m); if m.get("g") is Dictionary and m.g != perto: perto = m.g; p.ui.pessoas.refazer(); mudou.emit()
			riscar = m.get("r", true) == true
		"comb": if m.get("d") is Dictionary: comb = m.d; p.combate._mudou("comb")
		"lugar": if m.get("l") is String: _sou(m.l); p.ui.papel()
		"maos": if m.get("m") is Dictionary: _vem_maos(m.m)
		"quer": if m.get("k") is String: _mandar_meu(m.k)
		"blocos": if m.get("k") is String and m.get("i") is Array: _mandar_blocos(m.k, m.i)
		"aponta": if _ponto(m.get("v")) and m.get("l") != lugar: p.mao.apontar(m.v, str(m.get("c", "f0c060")), _nome(m.get("n", "")))
		"golpe": if m.get("l") != lugar and _ponto(m.get("v")) and Efeito.GOLPES.any(func(g): return g[0] == m.get("k")): p.cena.raio(m.v, m.k, clampf(float(m.get("tam", 1.0)), 0.3, 5.0)); p.mao.som(Efeito.som_de(m.k))
		"rolou": var rr := Rolagem.limpa(m.get("r")); if not rr.is_empty(): p.chegou_rolagem(rr, _est(m.get("e")), _nome(m.get("n", "")), Color(str(m.get("c", ""))) if Color.html_is_valid(str(m.get("c", ""))) else Color("f0c060"), false)
		"feito":
			_feitos.append([m.get("q"), int(m.get("v", 0))]); _conferir_feitos(true)
			if str(m.get("pq", "")) != "": p.ui.aviso(str(m.pq).left(120))
		"tem", "naotem", "bloco", "velho": if m.get("k") is String: _arquivo(m)
		"fora": fechar("O Mestre tirou você da mesa.")
		"tchau": fechar("O Mestre fechou a mesa.")
func _hora(m: Dictionary) -> void: if (m.get("hora") is float) and m.hora >= 0.0 and not _srv.is_empty() and float(_srv.mesa.luzes.get("corre", 0.0)) > 0.0 and absf(p.cena._hora - m.hora) > 0.03: p.cena._hora = fposmod(m.hora, 24.0); p.cena._clarear()
func _sou(l: String) -> void: lugar = l; p.cena.mesinhas.eu = l if l != "" else "cinza"; Mao.minha = p.cor_de(l); p.mao.refazer(); p.ui.pessoas.refazer(); p.cena.mesinhas.mostrar()
func _bem_vindo(s: int, m: Dictionary) -> void:
	var era := _mostra; _mestre = s; _nonce = 0; estado = "dentro"; porque = ""; _ouvi = Time.get_ticks_msec(); _tv = 0; _meus = {}; _pend = {}; _ed = {}; _pm = {}; _feitos = []; riscar = m.get("r", true) == true; perto = m.g if m.get("g") is Dictionary else {}; Pacote.negados = {}
	if not era:
		p.parar_de_colocar(); p.doc.cancelar(); p.gesto = ""; p.ferramenta = "mover"; p.sel = []; p.copiadas = []; p.sair_da_mesa(false); p.liga.calado = true; p.doc.guarda = _guarda; p.doc.id = "rede"; p.doc._zerar(); _mostra = true
	lugar = str(m.get("l", "")); p.cena.mesinhas.eu = lugar if lugar != "" else "cinza"; _inteira(m); _sou(lugar); _hora(m); comb = m.comb if m.get("comb") is Dictionary else {}; p.combate._mudou("comb")
	if not era: p.ui.fechar(); p.ui.papel(); p.cam.definir("livre"); p.ver_tudo(); p.cam.pular(); p.ui.aviso("Você entrou na mesa. As suas peças têm o aro da sua cor.", true)
	mudou.emit()
# Tipo errado ou número maluco não entra: vale o padrão.
static func _casa(mod: Dictionary, d: Dictionary) -> Dictionary:
	var r := mod.duplicate(true)
	for k in mod:
		if not d.has(k): continue
		var a = mod[k]; var b = d[k]
		if a is float or a is int: if (b is float or b is int) and is_finite(b): r[k] = clampf(b, -1000000.0, 1000000.0) if b is float else clampi(b, -1000000, 1000000)
		if typeof(a) == typeof(b) and not (a is float or a is int): r[k] = b
	return r
static func _peca(id: String, d: Dictionary) -> Dictionary:
	var q := _casa(Documento.PECA, d); q.id = id; if not q.tipo in ["modelo", "token", "ficha", "mapa"]: q.tipo = "ficha"
	if q.item != "" and not Pacote.item_ok(q.item): q.item = ""
	if q.foto != "" and not Pacote.foto_ok(q.foto): q.foto = ""
	q.estados = Estados.limpa(q.estados, Documento.PECA, _casa); q.estado = clampi(int(q.estado), 0, maxi(0, q.estados.size() - 1)); q.voa = clampf(q.voa, 0.0, 400.0); if not Mancha.ok(q.mancha): q.mancha = {}
	if q.tomba.size() != 4 or not q.tomba.all(func(n): return (n is float or n is int) and is_finite(n)): q.tomba = []
	q.escala = clampf(q.escala, 0.001, 500.0); q.tamanho = clampf(q.tamanho, 0.01, 5000.0); return q
static func _mesa(d: Dictionary) -> Dictionary:
	var m := _casa(Documento.MESA, d); m.malha = _casa(Malha.PADRAO, m.malha); m.nevoa = _casa(Documento.MESA.nevoa, m.nevoa); m.nevoa.jogadores = true; m.largura = clampf(m.largura, 1, 400); m.comprimento = clampf(m.comprimento, 1, 400)
	if m.imagem != "" and not Pacote.item_ok(m.imagem): m.imagem = ""
	m.lugares = Documento.MESA.lugares.duplicate(true).merged(m.lugares, true); m.lugares.lista = m.lugares.lista.filter(func(x): return x is Dictionary and x.get("id") is String and x.get("nome") is String and x.get("cor") is String) if m.lugares.lista is Array else []
	m.tracos = m.tracos.filter(_traco_ok); return m
func _inteira(m: Dictionary) -> void:
	if not m.get("mesa") is Dictionary or not m.get("pecas") is Dictionary: return
	_v = int(m.get("v", 0)); var ps := {}; for id in m.pecas: if id is String and id.length() <= 40 and m.pecas[id] is Dictionary: ps[id] = _peca(id, m.pecas[id])
	_srv = {"mesa": _mesa(m.mesa), "pecas": ps}; _montar(); _procurar(); _papel()
func _diferenca(m: Dictionary) -> void:
	if _srv.is_empty(): return
	var so := not m.has("m") and not m.has("tr") and not m.has("n") and not m.has("x"); var ids := []
	if m.get("m") is Dictionary: _srv.mesa = _mesa(_srv.mesa.merged(m.m, true)); _papel()
	if m.get("tr") is Array: _srv.mesa.tracos = _srv.mesa.tracos + m.tr.filter(_traco_ok)
	if m.get("x") is Array: for id in m.x: _srv.pecas.erase(id)
	if m.get("n") is Dictionary: for id in m.n: if id is String and id.length() <= 40 and m.n[id] is Dictionary: _srv.pecas[id] = _peca(id, m.n[id])
	if m.get("p") is Dictionary: for id in m.p: if _srv.pecas.has(id) and m.p[id] is Dictionary: _srv.pecas[id] = _peca(id, _srv.pecas[id].merged(m.p[id], true)); ids.append(id); so = so and m.p[id].keys().all(func(k): return k in MEXE)
	if so: _andar(ids)
	else: _montar(); _procurar()
# O que eu posso mudou: a tela mostra ou guarda os botões.
var _papel_ch := ""
func _papel() -> void:
	var ch := str(Permissao.de(Permissao.lugar(_srv.mesa, lugar))); if ch == _papel_ch: return
	var era := _papel_ch; _papel_ch = ch; p.ui.papel.call_deferred(); if era != "" and estado == "dentro": p.ui.aviso("O Mestre mudou o que você pode fazer.", true)
# Só andaram: nem a mesa nem a tela inteira se refazem.
func _na_mao(id: String) -> bool: return p.gesto == "mover" and p.g_andou and p.g_origem.has(id)
func _andar(ids: Array) -> void:
	for id in ids:
		if _na_mao(id) or _meus.has(id) or not p.doc.pecas.has(id): continue
		var q: Dictionary = _srv.pecas[id]; _escreve(id, [q.x, q.y, q.z, q.giro]); _desliza(id)
	_ve = Time.get_ticks_msec() + 350; p.ui.sobre.queue_redraw()
# A mesa daqui = a do Mestre, mais o que ainda está na minha mão.
func _montar() -> void:
	if _srv.is_empty(): return
	var ps := {}; var d: Documento = p.doc
	for id in _srv.pecas:
		var q: Dictionary = _srv.pecas[id].duplicate(true); ps[id] = q
		if _meus.has(id): for k in 4: q[MEXE[k]] = _meus[id].v[k]
		elif _na_mao(id) and d.pecas.has(id): for k in MEXE: q[k] = d.pecas[id][k]
		if _ed.has(id): for k in _ed[id].d: q[k] = _ed[id].d[k]
	for id in _pend: if not ps.has(id) and not _pend[id].get("fora", false): ps[id] = _pend[id].d.duplicate(true)
	for id in _pend: if _pend[id].get("fora", false): ps.erase(id)
	if not d._antes.is_empty():
		var a: Dictionary = _srv.pecas.duplicate(true)
		for id in a: if _na_mao(id) and d._antes.pecas.has(id): for k in MEXE: a[id][k] = d._antes.pecas[id][k]
		d._antes.pecas = a; d._antes.mesa = _srv.mesa.duplicate(true)
	var vs := {}; for id in ps: if p.cena.nos.has(id): vs[id] = p.cena.nos[id].visto()
	if p.gesto == "mover" and not ps.has(p.g_lider): p.gesto = ""; d._antes = {}      # o Mestre tirou a peça da minha mão
	for id in p.g_origem.keys(): if not ps.has(id): p.g_origem.erase(id)
	d.pecas = ps; d.mesa = _srv.mesa.duplicate(true); if not _pm.is_empty(): d.mesa.merge(_pm.d.duplicate(true), true)
	d.sujo = false; d.mudou.emit()
	for id in vs: var no = p.cena.nos.get(id); if no != null and not _na_mao(id) and no.position.distance_to(vs[id]) > 0.02 and no.position.distance_to(vs[id]) < 60.0: no.vem_de(vs[id], true)
# Tudo o que se muda aqui passa por esta porta: as minhas peças e os meus riscos viram pedido; o resto volta atrás.
func _guarda(a: Dictionary) -> bool:
	var d: Documento = p.doc; var ag := Time.get_ticks_msec(); var mv := {}; var eds := {}; var novas := {}; var some := []; var nega := ""; _q += 1; var posso := func(q: Dictionary, k: String) -> bool: return (q.lugar == lugar and lugar != "" and tenho(k)) or tenho(k + "_todas")
	for id in a.pecas:
		var o: Dictionary = a.pecas[id]
		if not d.pecas.has(id):
			if tenho("excluir") and o.lugar == lugar and lugar != "" or tenho("editar_todas"): some.append(id)
			else: nega = "O Mestre não deixou você excluir esta peça."
			continue
		var q: Dictionary = d.pecas[id]; if q == o: continue
		var c := {}; for k in q: if not k in MEXE and k != "id" and q[k] != o.get(k): c[k] = q[k]
		if MEXE.any(func(k): return q[k] != o[k]):
			if posso.call(o, "mover"): mv[id] = [float(q.x), float(q.y), float(q.z), float(q.giro)]
			else: nega = "Esta peça não é sua."
		if not c.is_empty():
			if posso.call(o, "mover" if c.keys() == ["tomba"] else "editar"): eds[id] = c
			else: nega = "O Mestre não deixou você mudar esta peça."
	for id in d.pecas:
		if a.pecas.has(id): continue
		if tenho("por"): novas[id] = d.pecas[id]
		else: nega = "O Mestre não deixou você pôr peças."
	var pm := {}
	if d.mesa != a.mesa:
		var t0: Array = a.mesa.tracos; var t1: Array = d.mesa.tracos
		if t1 != t0 and not (riscar and tenho("desenhar")): p.ui.aviso("O Mestre não deixou desenhar nesta mesa.")
		elif t1.size() > t0.size(): for t in t1.slice(t0.size()): var rk := {"c": t.c, "l": t.l, "p": t.p, "k": randi() % 2000000000}; _manda_risco(rk, t)
		elif t1.size() < t0.size():
			var ks := []; var alheio := false
			for t in t0:
				if t in t1: continue
				if t.get("d", "") == lugar: ks.append(t.get("k", 0))
				else: alheio = true
			if not ks.is_empty(): _por("p", {"t": "apaga", "k": ks})
			elif alheio: p.ui.aviso("Você só apaga o que você desenhou.")
		for k in d.mesa:
			if k == "tracos" or k == "nevoa" and not tenho("nevoa") or d.mesa[k] == a.mesa.get(k): continue
			if Permissao.parte(d.mesa, lugar, k): pm[k] = d.mesa[k]
			else: nega = "Só o Mestre muda isto."
	if not mv.is_empty(): _por("p", {"t": "mv", "p": mv, "fim": true, "q": _q}); for id in mv: _meus[id] = {"v": mv[id], "q": _q, "t": ag}
	if not eds.is_empty(): _por("p", {"t": "ed", "p": eds, "q": _q}); for id in eds: _ed[id] = {"d": (_ed[id].d if _ed.has(id) else {}).merged(eds[id], true), "q": _q, "t": ag}
	for id in novas:
		var q: Dictionary = novas[id].duplicate(true); if q.lugar == "" or not tenho("mestre"): q.lugar = lugar
		var meu: bool = q.item != "" and not Prontos.e(q.item) and not Pacote.remotos.has(q.item); _pend[id] = {"d": q, "q": _q, "t": ag, "arq": meu}; _por("p", {"t": "nova", "id": id, "d": _magra(q), "q": _q})
	if not some.is_empty(): _por("p", {"t": "del", "ids": some, "q": _q}); for id in some: _pend[id] = {"d": {}, "fora": true, "q": _q, "t": ag}
	if not pm.is_empty(): _por("p", {"t": "mesa", "d": pm, "q": _q}); _pm = {"d": (_pm.d if not _pm.is_empty() else {}).merged(pm, true), "q": _q, "t": ag}
	_vivo_mv = {}; _montar(); if nega != "": p.ui.aviso(nega)
	return not (mv.is_empty() and eds.is_empty() and novas.is_empty() and some.is_empty() and pm.is_empty())
func _manda_risco(rk: Dictionary, t: Dictionary) -> void:
	if t.has("f"): rk.f = float(t.f)
	if t.has("tx"): rk.tx = str(t.tx)
	if t.get("tr", false) == true: rk.tr = true
	_por("p", {"t": "risco", "r": rk})
# O que eu, aqui, posso fazer. O Mestre pode tudo.
func tenho(k: String) -> bool: return not sou_jogador() or estado == "dentro" and not _srv.is_empty() and Permissao.tem(_srv.mesa, lugar, k)
# O Mestre respondeu. A minha versão só sai da frente quando a dele chega: assim a peça não volta e vai de novo.
var _feitos := []; var _pend := {}; var _ed := {}; var _pm := {}
func _conferir_feitos(montar: bool) -> void:
	var mexi := false
	for f in _feitos.duplicate():
		if f[1] > _v: continue
		_feitos.erase(f); for x in [_meus, _ed, _pend]: for id in x.keys(): if x[id].q == f[0]: x.erase(id); mexi = true
		if not _pm.is_empty() and _pm.q == f[0]: _pm = {}; mexi = true
	if mexi or montar: _montar()
func pedir_cor(c: String) -> void: _por("p", {"t": "cor", "c": c})
func _largar_mesa() -> void:
	p.doc.guarda = Callable(); p.liga.calado = false; p.gesto = ""; p.g_origem = {}; p.doc._antes = {}; p.ferramenta = "mover"; p.sel = []; p.sair_da_mesa(false); p.cena.mesinhas.eu = "mestre"; comb = {}
	p.cena._hora = -1.0; if _era == "" or not p.abrir(_era): p.nova("Mesa nova", "madeira", 24, 16)
	Mao.minha = p.cor_de("mestre"); p.mao.refazer(); Pacote.esquecer(); p.combate._mudou("fora"); p.ui.papel()

# ---- Os arquivos que faltam: chegam aos pedaços, ficam na memória e somem ao sair
var _falta := []; var _baixa := {}; var _abre := {}; var _t_and := 0
func baixando() -> String:
	if _baixa.is_empty() and _falta.is_empty(): return ""
	var n := _falta.size() + int(not _baixa.is_empty()); var q := 0; if _baixa.get("n", 0) > 0: q = _baixa.ps.size() * 100 / _partes(_baixa.n)
	return "Recebendo da mesa: %d%%" % q if n == 1 else "Recebendo da mesa: %d%%, e mais %d" % [q, n - 1]
static func _partes(n: int) -> int: return ceili(n / float(BLOCO))
func _procurar() -> void:
	var l := {}; if _srv.mesa.imagem != "": l[_srv.mesa.imagem] = 0
	for q in _srv.pecas.values():
		if q.item != "": l[q.item] = 2 if q.tipo == "modelo" else 1
		elif q.foto != "": l["foto:" + q.foto] = 1
		for e in Estados.itens(q): if not l.has(e): l[e] = 3      # as outras aparências vêm depois, para a troca sair na hora
	for k in l.keys():
		if Prontos.e(k) or Pacote.remotos.has(k) or Pacote.negados.has(k) or k in _falta or _baixa.get("k", "") == k or _abre.get("k", "") == k or not k.begins_with("foto:") and not PecaCena.info(k).is_empty(): l.erase(k)
	_falta = _falta.filter(func(k): return k.begins_with("foto:") or k == _srv.mesa.imagem or _srv.pecas.values().any(func(q): return q.item == k or k in Estados.itens(q))); var n := l.keys(); n.sort_custom(func(a, b): return l[a] < l[b]); _falta.append_array(n)
func _arquivos(ag: int) -> void:
	_pacotes(); if sou_mestre(): return
	if _abre.has("tar") and _abre.s.get("pronto", false):
		WorkerThreadPool.wait_for_task_completion(_abre.tar); var k: String = _abre.k; var x: Dictionary = _abre.s.x; _abre = {}
		if x.is_empty(): Pacote.negados[k] = true
		else: Pacote.entregar(k, x); _usar(k)
	if estado != "dentro" or ag < _t_and: return
	_t_and = ag + 120; var tx := baixando(); if tx != _txa: _txa = tx; p.ui.andamento()
	if _baixa.is_empty():
		if _falta.is_empty() or _abre.has("tar"): return
		_baixa = {"k": _falta.pop_front(), "n": 0, "t": ag, "ps": {}, "pd": {}, "erro": 0}; _por("p", {"t": "quer", "k": _baixa.k}); return
	if _baixa.n == 0: if ag - _baixa.t > 12000: _baixa.t = ag; _por("p", {"t": "quer", "k": _baixa.k})
	if _baixa.n == 0: return
	var esp := 0; for i in _baixa.pd.keys(): if _baixa.ps.has(i) or ag - _baixa.pd[i] > 6000: _baixa.pd.erase(i)
	esp = _baixa.pd.size(); if esp > 9: return
	var ps := []
	for i in _partes(_baixa.n):
		if ps.size() + esp >= 18: break
		if not _baixa.ps.has(i) and not _baixa.pd.has(i): ps.append(i); _baixa.pd[i] = ag
	if not ps.is_empty(): _por("p", {"t": "blocos", "k": _baixa.k, "i": ps})
var _txa := ""
func _arquivo(m: Dictionary) -> void:
	if m.t == "velho": Pacote.negados.erase(m.k); if Pacote.remotos.has(m.k): Pacote.remotos.erase(m.k); PecaCena.infos.erase(m.k); _procurar()
	if m.t == "velho" or _baixa.get("k", "") != m.k: return
	match m.t:
		"naotem": Pacote.negados[m.k] = true; _baixa = {}; _usar(m.k)
		"tem": if m.get("n") is int and m.n > 0 and m.n <= Pacote.MAIOR and m.get("h") is String: _baixa.n = m.n; _baixa.h = m.h
		"bloco":
			if _baixa.n == 0 or not m.get("i") is int or not m.get("b") is PackedByteArray or m.i < 0 or m.i >= _partes(_baixa.n) or m.b.size() != mini(BLOCO, _baixa.n - m.i * BLOCO): return
			_baixa.ps[m.i] = m.b; if _baixa.ps.size() < _partes(_baixa.n): return
			var b := PackedByteArray(); for i in _partes(_baixa.n): b.append_array(_baixa.ps[i])
			var h := HashingContext.new(); h.start(HashingContext.HASH_SHA256); h.update(b)
			if h.finish().hex_encode() != _baixa.h:
				_baixa.ps = {}; _baixa.pd = {}; _baixa.erro += 1
				if _baixa.erro > 2: Pacote.negados[m.k] = true; _baixa = {}
				return
			var s := {"d": b}; _abre = {"k": m.k, "s": s, "tar": WorkerThreadPool.add_task(Pacote.abrir.bind(s))}; _baixa = {}
func _usar(k: String) -> void:
	if k.begins_with("foto:"): for id in p.cena.nos: if p.doc.pecas.has(id) and "foto:" + p.doc.pecas[id].foto == k: p.cena.nos[id]._feito = ""; p.cena.uma(id)
	if k.begins_with("foto:"): return
	p.cena.refazer(k); if p.doc.mesa.imagem == k: p.cena._mesa_vista = {}
	p.cena.atualizar(); p.ui.atualizar()
