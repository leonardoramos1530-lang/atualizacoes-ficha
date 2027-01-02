class_name Barro
# O relevo feito à mão em qualquer mundo: quanto cada ponto do chão subiu ou desceu. Guardado em pedaços de 48 m, um ponto a cada 75 cm, só onde o Mestre mexeu.
const LADO := 48.0; const N := 64; const M := 0.75
static func ler(d: Dictionary) -> Dictionary:
	var r := {}
	for k in d:
		var q: PackedStringArray = str(k).split(","); if q.size() != 2 or not d[k] is String: continue
		var b := Marshalls.base64_to_raw(d[k]).decompress(N * N * 2, FileAccess.COMPRESSION_ZSTD); if b.size() != N * N * 2: continue
		var v := PackedFloat32Array(); v.resize(N * N); for i in N * N: v[i] = b.decode_s16(i * 2) * 0.01
		r[Vector2i(int(q[0]), int(q[1]))] = v
	return r
static func escrever(v: PackedFloat32Array) -> String:
	var b := PackedByteArray(); b.resize(N * N * 2); for i in N * N: b.encode_s16(i * 2, clampi(roundi(v[i] * 100.0), -32000, 32000))
	return Marshalls.raw_to_base64(b.compress(FileAccess.COMPRESSION_ZSTD))
static func no(t: Dictionary, i: int, j: int) -> float:
	var v = t.get(Vector2i(floori(i / float(N)), floori(j / float(N)))); return v[posmod(j, N) * N + posmod(i, N)] if v != null else 0.0
static func em(t: Dictionary, x: float, z: float) -> float:
	var a := x / M; var b := z / M; var i := floori(a); var j := floori(b); var u := a - i; var w := b - j; var ci := posmod(i, N); var cj := posmod(j, N)
	if ci < N - 1 and cj < N - 1:
		var v = t.get(Vector2i(floori(i / float(N)), floori(j / float(N)))); if v == null: return 0.0
		var k := cj * N + ci; return lerpf(lerpf(v[k], v[k + 1], u), lerpf(v[k + N], v[k + N + 1], u), w)
	return lerpf(lerpf(no(t, i, j), no(t, i + 1, j), u), lerpf(no(t, i, j + 1), no(t, i + 1, j + 1), u), w)
# Passa por todos os pontos de um retângulo: f(x, z, valor de agora) devolve o novo.
static func mexer(t: Dictionary, a: Rect2, f: Callable) -> Dictionary:
	var sujos := {}
	for j in range(ceili(a.position.y / M - 0.001), floori(a.end.y / M + 0.001) + 1):
		for i in range(ceili(a.position.x / M - 0.001), floori(a.end.x / M + 0.001) + 1):
			var k := Vector2i(floori(i / float(N)), floori(j / float(N))); var n := posmod(j, N) * N + posmod(i, N); var v = t.get(k); var at: float = v[n] if v != null else 0.0; var nv := clampf(f.call(i * M, j * M, at), -300.0, 300.0)
			if absf(nv - at) < 0.004: continue
			if v == null: v = PackedFloat32Array(); v.resize(N * N); t[k] = v
			t[k][n] = nv; sujos[k] = true
	return sujos
