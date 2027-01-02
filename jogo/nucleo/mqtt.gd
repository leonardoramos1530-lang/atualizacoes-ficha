class_name Mqtt
extends RefCounted
# O correio da mesa online: um servidor MQTT público e gratuito repassa pacotes entre os programas. Só vê números embaralhados (Cofre).
# Ninguém precisa abrir porta no roteador: todos saem para a internet, ninguém recebe ligação de fora.

signal ligou
signal caiu(motivo: String)
signal veio(topico: String, dados: PackedByteArray)
const SERVIDORES := {"A": ["wss://broker.emqx.io:8084/mqtt", "broker.emqx.io", 1883], "B": ["wss://broker.hivemq.com:8884/mqtt", "broker.hivemq.com", 1883]}
static var local := ""          # "endereço:porta" de um servidor deste PC, só para os testes
const VIVO := 45                 # segundos sem notícia até o servidor nos dar por perdidos
const MAIOR := 400000            # pacote maior que isto não é nosso
var on := false; var servidor := "A"; var assina := []; var despede := []      # despede: [tópico, dados] que o servidor manda se cairmos
var _ws: WebSocketPeer; var _tcp: StreamPeerTCP; var _rec := PackedByteArray(); var _disse := false; var _ini := 0; var _ult := 0; var _ping := 0; var _por_tcp := false; var _id := ""; var _dns := -1; var _sai := PackedByteArray()

func ligar(s: String) -> void: servidor = s; _id = "tb" + Crypto.new().generate_random_bytes(9).hex_encode(); _por_tcp = local != ""; _abrir()
# Primeiro o endereço IPv4: em casa de IPv6 pela metade, o programa ficava esperando um caminho que não existe.
func _abrir() -> void:
	_largar(); _ini = Time.get_ticks_msec(); _ult = _ini; _rec.clear(); _sai.clear(); _disse = false
	if local != "": _sair(local.get_slice(":", 0)); return
	_dns = IP.resolve_hostname_queue_item(SERVIDORES.get(servidor, SERVIDORES.A)[1], IP.TYPE_IPV4)
	if _dns == IP.RESOLVER_INVALID_ID: _sair("")
func _sair(ip: String) -> void:
	var s: Array = SERVIDORES.get(servidor, SERVIDORES.A); _ini = Time.get_ticks_msec()
	if _por_tcp:
		_tcp = StreamPeerTCP.new()
		if _tcp.connect_to_host(ip if ip != "" else s[1], int(local.get_slice(":", 1)) if local != "" else s[2]) != OK: _falhou("sem rede")
		return
	_ws = WebSocketPeer.new(); _ws.supported_protocols = PackedStringArray(["mqtt"]); _ws.inbound_buffer_size = 1 << 20; _ws.outbound_buffer_size = 1 << 20; _ws.max_queued_packets = 4096
	if _ws.connect_to_url(s[0].replace(s[1], ip) if ip != "" else s[0], TLSOptions.client(null, s[1])) != OK: _falhou("sem rede")
func _largar() -> void:
	on = false
	if _dns >= 0: IP.erase_resolve_item(_dns); _dns = -1
	if _ws: _ws.close()
	if _tcp: _tcp.disconnect_from_host()
	_ws = null; _tcp = null
func desligar() -> void:
	if on: _cru(PackedByteArray([0xE0, 0]))
	_largar()
func _falhou(m: String) -> void:
	_largar(); _por_tcp = not _por_tcp or local != ""; caiu.emit(m)      # na próxima tenta pelo outro caminho
func religar() -> void: _abrir()
func solto() -> bool: return _ws == null and _tcp == null and _dns < 0
# Quanto ainda espera para sair daqui.
func entalado() -> int: return _ws.get_current_outbound_buffered_amount() if _ws else _sai.size()

func passo() -> void:
	if solto(): return
	var agora := Time.get_ticks_msec(); var aberto := false
	if _dns >= 0:
		var q := IP.get_resolve_item_status(_dns)
		if q == IP.RESOLVER_STATUS_WAITING and agora - _ini < 8000: return
		var ip := IP.get_resolve_item_address(_dns) if q == IP.RESOLVER_STATUS_DONE else ""; IP.erase_resolve_item(_dns); _dns = -1; _sair(ip); return
	if _ws:
		_ws.poll(); var st := _ws.get_ready_state()
		if st == WebSocketPeer.STATE_CLOSED: _falhou("fechou"); return
		aberto = st == WebSocketPeer.STATE_OPEN
		while aberto and _ws.get_available_packet_count() > 0: _rec.append_array(_ws.get_packet()); _ult = agora
	else:
		_tcp.poll(); var st := _tcp.get_status()
		if st in [StreamPeerTCP.STATUS_ERROR, StreamPeerTCP.STATUS_NONE]: _falhou("fechou"); return
		aberto = st == StreamPeerTCP.STATUS_CONNECTED
		if aberto: _escoa()
		if aberto: var n := _tcp.get_available_bytes(); if n > 0: _rec.append_array(_tcp.get_data(n)[1]); _ult = agora
	if not aberto:
		if agora - _ini > 12000: _falhou("demorou")
		return
	if not _disse: _disse = true; _apresentar()
	_ler()
	if solto(): return
	if not on and agora - _ini > 20000: _falhou("sem resposta"); return
	if on and agora - _ping > 20000: _ping = agora; _cru(PackedByteArray([0xC0, 0]))
	if on and agora - _ult > VIVO * 1000: _falhou("silêncio")

static func _txt(s: String) -> PackedByteArray: return _bin(s.to_utf8_buffer())
static func _bin(b: PackedByteArray) -> PackedByteArray: var r := PackedByteArray([b.size() >> 8, b.size() & 255]); r.append_array(b); return r
static func _pacote(tipo: int, corpo: PackedByteArray) -> PackedByteArray:
	var r := PackedByteArray([tipo]); var n := corpo.size()
	while true:
		var b := n & 127; n >>= 7
		r.append(b | (128 if n > 0 else 0))
		if n == 0: break
	r.append_array(corpo); return r
func _cru(b: PackedByteArray) -> bool:
	if _ws: return _ws.send(b, WebSocketPeer.WRITE_MODE_BINARY) == OK
	if _tcp == null: return false
	_sai.append_array(b); _escoa(); return true
# Pelo caminho simples a internet lenta travaria o programa: vai só o que cabe agora.
func _escoa() -> void:
	if _sai.is_empty() or _tcp == null: return
	var r := _tcp.put_partial_data(_sai); if r[0] == OK and r[1] > 0: _sai = _sai.slice(r[1])
func _apresentar() -> void:
	var c := _txt("MQTT"); c.append_array(PackedByteArray([4, 2 | (4 if despede.size() == 2 else 0), 0, VIVO])); c.append_array(_txt(_id))
	if despede.size() == 2: c.append_array(_txt(despede[0])); c.append_array(_bin(despede[1]))
	_cru(_pacote(0x10, c))
func _assinar() -> void:
	var c := PackedByteArray([0, 1])
	for t in assina: c.append_array(_txt(t)); c.append(0)
	_cru(_pacote(0x82, c))
func mandar(topico: String, dados: PackedByteArray) -> bool:
	if not on: return false
	var c := _txt(topico); c.append_array(dados); return _cru(_pacote(0x30, c))
func _ler() -> void:
	var o := 0
	while _rec.size() - o >= 2:
		var n := 0; var k := 1; var inteiro := false
		while k < 5 and o + k < _rec.size():
			var b := _rec[o + k]; n |= (b & 127) << (7 * (k - 1)); k += 1
			if b < 128: inteiro = true; break
		if not inteiro:
			if k >= 5: _falhou("pacote estranho"); return
			break
		if n > MAIOR: _falhou("pacote grande demais"); return
		if _rec.size() - o < k + n: break
		var tipo := _rec[o] >> 4; var qos := (_rec[o] >> 1) & 3; var a := o + k; o += k + n
		match tipo:
			2:
				if n < 2 or _rec[a + 1] != 0: _falhou("o servidor recusou"); return
				_assinar()
			9: on = true; _ping = Time.get_ticks_msec(); ligou.emit()
			3:
				if n < 2: continue
				var t := (_rec[a] << 8) | _rec[a + 1]; var ini := a + 2 + t + (2 if qos > 0 else 0)
				if ini > a + n: continue
				veio.emit(_rec.slice(a + 2, a + 2 + t).get_string_from_utf8(), _rec.slice(ini, a + n))
		if solto(): return
	if o > 0: _rec = _rec.slice(o)
