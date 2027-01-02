class_name Carta
# Um mapa desenhado: altura, bioma e mata em pontos, mais lugares e caminhos. Serve ao Vale do Vento Gélido e ao "Construir do zero".

const BIOS := ["campo", "floresta", "montanha", "tundra", "taiga", "deserto", "ermo", "ilhas", "lava", "avernus", "faeria", "sombras", "pantano", "fungos", "vale"]
var n := 256; var nz := 256; var m := 4.0          # pontos de lado, metros por ponto
var alto := 300.0                # altura que o branco do desenho vale
var alt := PackedFloat32Array(); var bio := PackedByteArray(); var mata := PackedByteArray()
var nomes := []; var lugares := []; var linhas := []; var esc := 1.0; var ox := 0.0; var oz := 0.0

static func nova(pontos: int, metros: float, base := "campo") -> Carta:
	var c := Carta.new(); c.n = pontos; c.nz = pontos; c.m = metros; var t := pontos * pontos; c.alt.resize(t); c.alt.fill(1.2); c.bio.resize(t); c.bio.fill(maxi(0, BIOS.find(base))); c.mata.resize(t); c.mata.fill(90); c._meio(); return c
func _meio() -> void: ox = n * m * 0.5; oz = nz * m * 0.5
func dentro(x: float, z: float) -> bool: var a := px(x); var b := pz(z); return a > -0.5 and b > -0.5 and a < n - 0.5 and b < nz - 0.5
func area() -> Rect2: return Rect2(-ox * esc, -oz * esc, n * m * esc, nz * m * esc)
func lado() -> float: return maxi(n, nz) * m * esc
# Vira texto para ir junto da mesa: duas pinturas pequenas.
func guardar() -> Dictionary:
	var i := Image.create_empty(n, nz, false, Image.FORMAT_RGBA8); var b := PackedByteArray(); b.resize(n * nz * 4)
	for k in n * nz: var h := clampf(alt[k] / alto, -1, 1); var q := int(roundf((signf(h) * sqrt(absf(h)) * 0.5 + 0.5) * 65535.0)); b[k * 4] = q >> 8; b[k * 4 + 1] = q & 255; b[k * 4 + 2] = bio[k]; b[k * 4 + 3] = mata[k]
	i.set_data(n, nz, false, Image.FORMAT_RGBA8, b); return {"m": m, "alto": alto, "mapa": Marshalls.raw_to_base64(i.save_png_to_buffer()), "lugares": lugares.duplicate(true), "linhas": linhas.duplicate(true)}
static func abrir(d: Dictionary) -> Carta:
	if not d.has("mapa"): return null
	var i := Image.new(); if i.load_png_from_buffer(Marshalls.base64_to_raw(d.mapa)) != OK: return null
	return _de(i, d)
static func do_disco(pasta: String) -> Carta:
	var d = Dados.ler(pasta + "/carta.json"); var i := Image.load_from_file(pasta + "/mapa.png"); return _de(i, d) if d != null and i != null else null
static func _de(i: Image, d: Dictionary) -> Carta:
	i.convert(Image.FORMAT_RGBA8); var c := Carta.new(); c.n = i.get_width(); c.nz = i.get_height(); c.m = d.m; c.alto = d.get("alto", 300.0); var b := i.get_data(); var t := c.n * c.nz; c.alt.resize(t); c.bio.resize(t); c.mata.resize(t)
	for k in t: var h := ((b[k * 4] << 8) | b[k * 4 + 1]) / 65535.0 * 2.0 - 1.0; c.alt[k] = signf(h) * h * h * c.alto; c.bio[k] = b[k * 4 + 2]; c.mata[k] = b[k * 4 + 3]
	c._meio(); if d.has("ox"): c.ox = d.ox; c.oz = d.oz
	c.nomes = d.get("nomes", []); c.lugares = d.get("lugares", []).duplicate(true); c.linhas = d.get("linhas", []).duplicate(true); return c
func px(x: float) -> float: return (x / esc + ox) / m - 0.5
func pz(z: float) -> float: return (z / esc + oz) / m - 0.5
func altura(x: float, z: float) -> float:
	var a := clampf(px(x), 0.0, n - 1.001); var b := clampf(pz(z), 0.0, nz - 1.001); var i := int(a); var j := int(b); var u := a - i; var v := b - j; u = u * u * (3.0 - 2.0 * u); v = v * v * (3.0 - 2.0 * v); var k := j * n + i
	var h := lerpf(lerpf(alt[k], alt[k + 1], u), lerpf(alt[k + n], alt[k + n + 1], u), v)
	if h < 0.0: var f := Vector2(px(x) - a, pz(z) - b).length() * m * esc; h = maxf(h - f * 0.06, -32.0)      # fora do desenho o mar vai ficando fundo
	return h
func _i(x: float, z: float) -> int: return clampi(roundi(pz(z)), 0, nz - 1) * n + clampi(roundi(px(x)), 0, n - 1)
func bioma(x: float, z: float) -> String: return BIOS[mini(bio[_i(x, z)], BIOS.size() - 1)]
func matas(x: float, z: float) -> float:
	var a := clampf(px(x), 0.0, n - 1.001); var b := clampf(pz(z), 0.0, nz - 1.001); var i := int(a); var j := int(b); var k := j * n + i; return lerpf(lerpf(mata[k], mata[k + 1], a - i), lerpf(mata[k + n], mata[k + n + 1], a - i), b - j) / 90.0
# Um pincel redondo e macio. f recebe (índice, força de 0 a 1).
func pincel(x: float, z: float, raio: float, f: Callable) -> void:
	var a := px(x); var b := pz(z); var r := maxf(raio / (m * esc), 0.6)
	for j in range(maxi(0, int(b - r)), mini(nz, int(b + r) + 2)):
		for i in range(maxi(0, int(a - r)), mini(n, int(a + r) + 2)): var d := Vector2(i - a, j - b).length() / r; if d < 1.0: f.call(j * n + i, 1.0 - smoothstep(0.35, 1.0, d))
