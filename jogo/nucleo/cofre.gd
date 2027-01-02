class_name Cofre
extends RefCounted
# O segredo da mesa: um código curto que só quem joga conhece. Dele saem o endereço das conversas e as chaves. O servidor público só repassa bytes cifrados e selados.

const LETRAS := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"      # sem I, L, O, 0 e 1, que se confundem
const VOLTAS := 20000            # contas repetidas: adivinhar o código no chute sai caro
var base := ""                   # começo de todos os tópicos desta mesa
var _cifra: PackedByteArray; var _selo: PackedByteArray; var _cr := Crypto.new(); var _aes := AESContext.new()

# Exemplo: TA-7KQ2M-X9PDT. T = tabuleiro; a letra seguinte diz o servidor.
static func novo(servidor := "A") -> String:
	var s := ""; var cr := Crypto.new()
	while s.length() < 10: for b in cr.generate_random_bytes(16): if b < 248 and s.length() < 10: s += LETRAS[b % 31]
	return "T%s-%s-%s" % [servidor, s.left(5), s.right(5)]
# Arruma o que a pessoa colou ou digitou. "" = não é um código daqui.
static func limpo(t: String) -> String:
	var r := RegEx.create_from_string("T\\s*([AB])[\\s\\-]*([%s]{5})[\\s\\-]*([%s]{5})(?![A-Z0-9])" % [LETRAS, LETRAS]).search(t.to_upper())
	return "T%s-%s-%s" % [r.get_string(1), r.get_string(2), r.get_string(3)] if r else ""
# O código da mesa da Ficha é parecido, mas é de outra conversa.
static func da_ficha(t: String) -> bool: return limpo(t) == "" and RegEx.create_from_string("^\\s*[AB]-?[%s]{5}-?[%s]{5}\\s*$" % [LETRAS, LETRAS]).search(t.to_upper()) != null

func _init(codigo: String) -> void:
	var c := _cr; var senha := codigo.to_utf8_buffer(); var u := c.hmac_digest(HashingContext.HASH_SHA256, senha, "modo-tabuleiro/6.5/mesa\u0001".to_utf8_buffer()); var k := u.duplicate()
	for i in VOLTAS - 1:
		u = c.hmac_digest(HashingContext.HASH_SHA256, senha, u)
		for j in 4: k.encode_u64(j * 8, k.decode_u64(j * 8) ^ u.decode_u64(j * 8))
	var de := func(n: String) -> PackedByteArray: return c.hmac_digest(HashingContext.HASH_SHA256, k, n.to_utf8_buffer())
	_cifra = de.call("cifra"); _selo = de.call("selo"); base = "mt65/" + de.call("endereco").slice(0, 16).hex_encode()
func fechar(d: PackedByteArray, topico: String) -> PackedByteArray:
	var iv := _cr.generate_random_bytes(16); var s := 16 - d.size() % 16; var x := d.duplicate(); for i in s: x.append(s)
	_aes.start(AESContext.MODE_CBC_ENCRYPT, _cifra, iv); var r := iv.duplicate(); r.append_array(_aes.update(x)); _aes.finish(); r.append_array(_selar(r, topico)); return r
func _selar(r: PackedByteArray, topico: String) -> PackedByteArray: var h := HMACContext.new(); h.start(HashingContext.HASH_SHA256, _selo); h.update((topico + "\n").to_utf8_buffer()); h.update(r); return h.finish()
# Vazio = não é desta mesa, ou alguém mexeu no caminho.
func abrir(b: PackedByteArray, topico: String) -> PackedByteArray:
	if b.size() < 64 or (b.size() - 48) % 16 != 0: return PackedByteArray()
	var c := b.slice(0, b.size() - 32)
	if not _cr.constant_time_compare(_selar(c, topico), b.slice(b.size() - 32)): return PackedByteArray()
	_aes.start(AESContext.MODE_CBC_DECRYPT, _cifra, b.slice(0, 16)); var x := _aes.update(c.slice(16)); _aes.finish(); var s := x[x.size() - 1]
	return x.slice(0, x.size() - s) if s >= 1 and s <= 16 else PackedByteArray()
