class_name Mancha
# Um líquido pintado no chão: lava, gelo, ácido, sangue. A mancha toda é uma peça só: uma folha e um desenho pequeno em tons de cinza.
# O jogo só faz conta enquanto se pinta; parada, quem anima é o material.
const C := 0.3                  # cada ponto do desenho, em metros
const MAXIMO := 256             # até 76 m; depois disso nasce outra mancha
const TIPOS := [["lava", "Lava"], ["agua", "Água"], ["gelo", "Gelo"], ["acido", "Ácido"], ["sangue", "Sangue"], ["lodo", "Lodo"], ["brasas", "Brasa"]]
const TIPO := {"agua": 0, "lava": 1, "gelo": 2, "brasas": 3, "acido": 4, "sangue": 5, "lodo": 5}
static func ok(x) -> bool: return x is Dictionary and x.get("b") is String and x.b.length() < 120000 and (x.get("n") is int or x.get("n") is float) and int(x.n) >= 8 and int(x.n) <= MAXIMO
static func ler(x: Dictionary) -> PackedByteArray:
	if not ok(x): return PackedByteArray()
	var n := int(x.n); var b := Marshalls.base64_to_raw(x.b).decompress(n * n, FileAccess.COMPRESSION_ZSTD); return b if b.size() == n * n else PackedByteArray()
static func escrever(n: int, b: PackedByteArray) -> Dictionary: return {"n": n, "b": Marshalls.raw_to_base64(b.compress(FileAccess.COMPRESSION_ZSTD))}
# Uma gota de raio r (em pontos) no lugar v: soma macia, e por isso duas gotas perto se juntam como líquido.
static func gota(n: int, b: PackedByteArray, v: Vector2, r: float, seca := false) -> void:
	var l := r * 1.9; var x0 := maxi(0, int(v.x - l)); var x1 := mini(n - 1, int(v.x + l) + 1); var i1 := mini(n - 1, int(v.y + l) + 1)
	for j in range(maxi(0, int(v.y - l)), i1 + 1):
		for i in range(x0, x1 + 1):
			var d := Vector2(i + 0.5 - v.x, j + 0.5 - v.y).length() / r; if d > 1.9: continue
			var k := j * n + i
			if seca: b[k] = mini(b[k], int(clampf(d - 0.62, 0.0, 1.0) * 255.0))
			else: b[k] = maxi(b[k], int(clampf(1.06 - d * 0.56, 0.0, 1.0) * 255.0))
# Aumenta a folha para caber v, com folga. Devolve [n, b, quanto o canto andou em pontos] ou [] se não couber.
static func caber(n: int, b: PackedByteArray, v: Vector2, r: float) -> Array:
	var e := [0, 0, 0, 0]; var f := r * 2.0 + 2.0
	while v.x + e[0] < f: e[0] += 8
	while v.y + e[1] < f: e[1] += 8
	while v.x > n + e[2] - f: e[2] += 8
	while v.y > n + e[3] - f: e[3] += 8
	if e == [0, 0, 0, 0]: return [n, b, Vector2i.ZERO]
	var m := n + maxi(e[0] + e[2], e[1] + e[3]); if m > MAXIMO: return []
	var o := Vector2i(e[0], e[1]); return [m, mudar(n, b, m, o), o]
static func mudar(n: int, b: PackedByteArray, m: int, o: Vector2i) -> PackedByteArray:
	var r := PackedByteArray(); r.resize(m * m)
	for j in n:
		var y := j + o.y; if y < 0 or y >= m: continue
		for i in n: var x := i + o.x; if x >= 0 and x < m: r[y * m + x] = b[j * n + i]
	return r
static func textura(n: int, b: PackedByteArray) -> ImageTexture: return ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_R8, b))
# A folha deitada no chão de verdade: acompanha morro, ponte e degrau. alt(x, z) em coordenadas da folha.
static func folha(t: float, alt: Callable) -> Mesh:
	var k := clampi(ceili(t / 0.6), 2, 72 if not Cenario.leve() else 40); var v := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array(); var nn := PackedVector3Array()
	for j in k + 1: for i in k + 1: var q := Vector2(float(i) / k, float(j) / k); u.append(q); v.append(Vector3((q.x - 0.5) * t, alt.call((q.x - 0.5) * t, (q.y - 0.5) * t), (q.y - 0.5) * t)); nn.append(Vector3.UP)
	for j in k: for i in k: var o := j * (k + 1) + i; ix.append_array([o, o + 1, o + k + 1, o + 1, o + k + 2, o + k + 1])
	return Efeito._arr(v, nn, u, ix)
