class_name Ligacao
extends Node
# Conversa com o Guia do Mestre: só dentro deste PC, uma mensagem JSON por linha, com senha. O Guia liga; o tabuleiro espera.

signal mudou(parte: String)
signal disse(texto: String, tipo: String)
signal posto(m: Dictionary)
signal frente
const PORTA := 47653
var porta := PORTA
var on := false
var calado := false              # jogando na mesa de outro: o meu Guia não se mete
var ouvindo := false
var est := {}                    # camp, comb, jan, pn: o que o Guia contou por último
var _srv := TCPServer.new()
var _s: StreamPeerTCP
var _rec := PackedByteArray()
var _t := 0

func iniciar(arg: String) -> void:
	if arg.contains(":"):
		porta = int(arg.get_slice(":", 0)); var s := arg.get_slice(":", 1)
		if s != Dados.cfg.guia_senha: Dados.cfg.guia_senha = s; Dados.salvar_cfg()
	ouvindo = _srv.listen(porta, "127.0.0.1") == OK

func parte(k: String) -> Dictionary: var v = est.get(k); return v if v is Dictionary else {}
func mandar(d: Dictionary) -> void: if on and not calado: _escrever(d)
func _escrever(d: Dictionary) -> void: if _s: _s.put_data((JSON.stringify(d) + "\n").to_utf8_buffer())

func _process(_dt: float) -> void:
	if _srv.is_connection_available():
		var n := _srv.take_connection()
		if on and _s.get_status() == StreamPeerTCP.STATUS_CONNECTED: n.disconnect_from_host()
		else: _s = n; _s.set_no_delay(true); _rec.clear(); _t = Time.get_ticks_msec(); on = false
	if _s == null: return
	_s.poll()
	if _s.get_status() != StreamPeerTCP.STATUS_CONNECTED or (not on and Time.get_ticks_msec() - _t > 5000): _cair("estado %d" % _s.get_status()); return
	var q := _s.get_available_bytes()
	if q <= 0: return
	_rec.append_array(_s.get_data(q)[1])
	while _s != null:
		var f := _rec.find(10)
		if f < 0: break
		var l := _rec.slice(0, f).get_string_from_utf8(); _rec = _rec.slice(f + 1)
		var m = JSON.parse_string(l)
		if m is Dictionary: _chegou(m)
	if _rec.size() > 8000000: _cair("cheio")

func _cair(pq := "") -> void:
	var era := on; if era: print("ligação com o Guia caiu: ", pq)
	on = false; est = {}; _rec.clear()
	if _s: _s.disconnect_from_host()
	_s = null
	if era: mudou.emit("fora")

func _chegou(m: Dictionary) -> void:
	var t := str(m.get("t", ""))
	if not on:
		if t == "oi" and str(m.get("senha", "")) == Dados.cfg.guia_senha and Dados.cfg.guia_senha != "": on = true; _escrever({"c": "pronto"}); mudou.emit("dentro")
		else: _cair()
		return
	match t:
		"camp", "comb", "jan", "pn", "cor": est[t] = m.get("d"); mudou.emit(t)
		"diz": disse.emit(str(m.x), str(m.get("tp", "")))
		"posto": posto.emit(m)
		"frente": frente.emit()
