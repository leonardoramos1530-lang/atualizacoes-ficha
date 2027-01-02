class_name Documento
extends RefCounted
# A mesa aberta: superfície, malha e peças, em dados puros. Tudo o que muda passa por comecar()/fechar(), e por isso pode ser desfeito.

signal mudou
const LIMITE := 300
const MESA := {"nome": "Mesa nova", "modelo": "madeira", "cor1": "6e5540", "cor2": "43332a", "imagem": "", "borda": true, "borda_cor": "2b211b", "largura": 24, "comprimento": 16, "ambiente": "taverna", "luz": 1.0, "cena_giro": 0.0, "particulas": true, "malha": {}, "camera": {}, "cameras": {}, "tracos": [],
	"forma": "retangular", "borda_tema": "lisa", "borda_larg": 1.0, "metal_cor": "b08a3a", "brilho_cor": "ffb050", "pes": "reto", "imagem_modo": "preenche", "imagem_zoom": 1.0, "imagem_x": 0.0, "imagem_y": 0.0, "imagem_gira": 0,
	"fisica": 2, "luzes": {}, "efeitos": {}, "lugares": {"on": false, "fundo": 4.0, "mestre": true, "lista": []}, "mundo": {}, "marcas": [], "nevoa": {"on": false, "memoria": true, "jogadores": false, "forca": 0.55, "cor": "15171f", "mapa": "", "onde": [], "aberta": true, "escuro": "", "luzes": true, "base": "", "vale": 192.0, "fora": false, "vulto": false}}
const PECA := {"tampo": "", "molde": "", "pes": "", "grosso": 0.0, "portas": {}, "mancha": {}, "tipo": "modelo", "item": "", "nome": "", "x": 0.0, "y": 0.0, "z": 0.0, "giro": 0.0, "virar": 0, "escala": 1.0, "tamanho": 1.0, "bloqueada": false, "oculta": false, "grupo": "", "animacao": 0, "cor": "c8942a", "opacidade": 1.0, "mostra_nome": false, "vinculo": {}, "foto": "",
	"tinta": "", "base": "", "figura": 1.0, "figura_y": 0.0, "moldura": "", "piso": 0, "barra": false, "revela": 0.0, "abre": 0.0, "escuro": 0.0, "corte": 0, "vai": "", "isenta": false, "lugar": "", "luz": {}, "comprimento": 0.0, "grade": {}, "partes": {},
	"tomba": [], "livre": false, "voa": 0.0, "estados": [], "estado": 0, "muda": "fogo", "do_mundo": [], "olho_so": false, "olho_passa": false}      # partes: {"11": [material, cor]}, o que foi trocado em cada parte (Montar.trocada)

var id := ""
var mesa := {}
var pecas := {}
var sujo := false
var ao_comecar := Callable()      # a física termina antes de outra mudança
var guarda := Callable()           # na mesa de outra pessoa, quem decide o que fica é ela (Rede)
var _antes := {}
var _feito := []
var _refeito := []

func _init() -> void: novo()

func novo(nome := "Mesa nova") -> void:
	id = Dados.novo_id(); mesa = MESA.duplicate(true); mesa.nome = nome; mesa.malha = Malha.PADRAO.duplicate(); pecas = {}
	_zerar()

func _zerar() -> void: _feito.clear(); _refeito.clear(); _antes = {}; sujo = false; mudou.emit()

func carregar(novo_id: String, d: Dictionary) -> void:
	id = novo_id; mesa = MESA.duplicate(true); mesa.merge(d.mesa, true); mesa.malha = Malha.PADRAO.merged(d.mesa.get("malha", {}), true)
	if mesa.imagem != "" and not d.mesa.has("imagem_modo"): mesa.imagem_modo = "estica"      # até a 6.2 a imagem ia de ponta a ponta: mapa já alinhado continua alinhado
	for k in ["lugares", "nevoa"]: mesa[k] = MESA[k].duplicate(true).merged(d.mesa.get(k, {}), true)
	if d.mesa.get("nevoa", {}).get("on", false) and not d.mesa.nevoa.has("aberta"): mesa.nevoa.aberta = false      # até a 6.5 a névoa nascia cobrindo tudo
	pecas = {}
	for p in d.pecas:
		var q := PECA.duplicate(true); q.merge(p, true)
		if q.get("id", "") != "": pecas[q.id] = q
	_zerar()

func exportar() -> Dictionary: return {"formato": 1, "programa": "6.7 BETA", "mesa": mesa.duplicate(true), "pecas": pecas.values().duplicate(true)}

# A malha que vale num ponto: a do tabuleiro que estiver ali, ou a da mesa.
func malha_em(v: Vector3) -> Malha:
	var r := ""; var alto := -INF
	for id in pecas:
		var q: Dictionary = pecas[id]; if q.tipo != "mapa" or not q.grade.get("on", false) or q.oculta or q.y > v.y + 2.0 or q.y < alto: continue
		var t := Malha.tabuleiro(q, aspecto(q)) / 2.0; var l := (Vector2(v.x - q.x, v.z - q.z)).rotated(deg_to_rad(q.giro)); if absf(l.x) <= t.x and absf(l.y) <= t.y: r = id; alto = q.y
	return malha() if r == "" else Malha.de_tabuleiro(pecas[r], aspecto(pecas[r]), mesa.malha.diagonal)
static func aspecto(q: Dictionary) -> float: var i := PecaCena.info(q.item) if q.item != "" else {}; return float(i.get("largura", 1.0)) / maxf(float(i.get("altura", 1.0)), 1.0)
func malha() -> Malha: return Malha.new(mesa.malha, mesa.largura, mesa.comprimento)

# junta: entra no mesmo desfazer do passo anterior (mover e cair são um gesto só).
func comecar(rotulo: String, junta := false) -> void:
	if ao_comecar.is_valid(): ao_comecar.call()
	if not _antes.is_empty(): fechar()
	_antes = {"rotulo": rotulo, "junta": junta, "mesa": mesa.duplicate(true), "pecas": pecas.duplicate(true)}

# Guarda só o que mudou desde comecar(). Devolve se mudou algo.
func fechar() -> bool:
	if _antes.is_empty(): return false
	if guarda.is_valid(): var x := _antes; _antes = {}; return guarda.call(x)
	var a := _antes; _antes = {}; var antes := {}; var depois := {}
	for k in a.pecas:
		if not pecas.has(k): antes[k] = a.pecas[k]; depois[k] = null
		elif pecas[k] != a.pecas[k]: antes[k] = a.pecas[k]; depois[k] = pecas[k].duplicate(true)
	for k in pecas:
		if not a.pecas.has(k): antes[k] = null; depois[k] = pecas[k].duplicate(true)
	var m = mesa != a.mesa
	if antes.is_empty() and not m: return false
	if a.get("junta", false) and not _feito.is_empty():
		var u: Dictionary = _feito[-1]; for k in antes: if not u.a.has(k): u.a[k] = antes[k]
		u.d.merge(depois, true); if m: u.md = mesa.duplicate(true); u.ma = u.ma if u.ma != null else a.mesa
		_refeito.clear(); sujo = true; mudou.emit(); return true
	_feito.append({"rotulo": a.rotulo, "a": antes, "d": depois, "ma": a.mesa if m else null, "md": mesa.duplicate(true) if m else null})
	if _feito.size() > LIMITE: _feito.pop_front()
	_refeito.clear(); sujo = true; mudou.emit()
	return true

func cancelar() -> void:
	if _antes.is_empty(): return
	mesa = _antes.mesa; pecas = _antes.pecas; _antes = {}; mudou.emit()

func _aplicar(p: Dictionary, m) -> void:
	for k in p:
		if p[k] == null: pecas.erase(k)
		else: pecas[k] = p[k].duplicate(true)
	if m != null: mesa = m.duplicate(true)
	sujo = true; mudou.emit()

func desfazer() -> String:
	if ao_comecar.is_valid(): ao_comecar.call()
	fechar()
	if _feito.is_empty(): return ""
	var o: Dictionary = _feito.pop_back(); _refeito.append(o); _aplicar(o.a, o.ma); return o.rotulo
func refazer() -> String:
	if _refeito.is_empty(): return ""
	var o: Dictionary = _refeito.pop_back(); _feito.append(o); _aplicar(o.d, o.md); return o.rotulo
func pode_desfazer() -> bool: return not _feito.is_empty()
func pode_refazer() -> bool: return not _refeito.is_empty()

func nova_peca(d: Dictionary) -> Dictionary:
	var p := PECA.duplicate(true); p.merge(d, true); p.id = Dados.novo_id()
	while pecas.has(p.id): p.id = Dados.novo_id()
	pecas[p.id] = p; return p
