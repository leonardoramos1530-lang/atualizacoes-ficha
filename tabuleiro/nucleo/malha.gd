class_name Malha
# A conta da malha: de onde é cada quadrado, onde uma criatura encaixa e quantos quadrados há entre dois pontos.
# Não depende do desenho. 1 unidade = 1 metro; um quadrado vale 1,5 m (5 pés), ou o que o Mestre disser. Cada tabuleiro pode ter a sua própria malha.

const PADRAO := {"forma": "quadrada", "lado": 1.5, "visivel": true, "encaixe": true, "cor": "f2e2b8", "opacidade": 0.4, "espessura": 1.5, "giro": 0.0, "dx": 0.0, "dz": 0.0, "altura": 0.0, "diagonal": "padrao", "valor": 1.5, "achada": {}, "minha": {}, "usa": ""}      # achada: a malha que veio desenhada na foto; minha: a que o Mestre ajustou; usa: qual das duas vale
const R3 := 1.7320508

static var vale := 1.5            # quanto vale um quadrado da mesa aberta
var c: Dictionary
var valor := 1.5; var base := Vector2.ZERO; var dono := ""      # metros por quadrado; centro do tabuleiro e qual é ele
var ox := 0.0      # canto da mesa: a malha começa na borda
var oz := 0.0

func _init(cfg: Dictionary, largura: float, comprimento: float) -> void:
	c = PADRAO.merged(cfg, true); valor = maxf(0.01, float(c.valor))
	ox = -largura * 1.5 / 2.0; oz = -comprimento * 1.5 / 2.0

# A malha de um tabuleiro: começa no canto dele e gira junto.
const GRADE := {"on": false, "n": 8.0, "forma": "quadrada", "cor": "26262b", "opacidade": 0.7, "espessura": 1.5, "dx": 0.0, "dz": 0.0, "giro": 0.0, "valor": 1.5, "encaixe": true, "visivel": true, "fx": 0.0, "fz": 0.0, "achada": {}, "minha": {}, "usa": ""}      # fx e fz: onde cai a primeira linha, em quadrados
static func de_tabuleiro(q: Dictionary, asp: float, diagonal: String) -> Malha:
	var g: Dictionary = GRADE.merged(q.grade, true); var t := tabuleiro(q, asp); var m := Malha.new({"forma": g.forma, "lado": t.x / maxf(0.2, g.n), "encaixe": g.encaixe, "giro": g.giro - q.giro, "dx": g.dx + g.fx * t.x / maxf(0.2, g.n), "dz": g.dz + g.fz * t.x / maxf(0.2, g.n), "diagonal": diagonal, "valor": g.valor}, t.x / 1.5, t.y / 1.5); m.base = Vector2(q.x, q.z); m.dono = q.id; return m
static func tabuleiro(q: Dictionary, asp: float) -> Vector2: var w: float = q.tamanho * 1.5 * q.escala; return Vector2(w, q.comprimento * 1.5 * q.escala if q.comprimento > 0.0 else w / maxf(asp, 0.001))
# De um ponto a outro, em metros.
func metros(a: Vector3, b: Vector3) -> float: return distancia(a, b) * valor

func para_local(p: Vector3) -> Vector2: return (Vector2(p.x, p.z) - base).rotated(-deg_to_rad(c.giro)) - Vector2(ox + c.dx, oz + c.dz)
func para_mundo(v: Vector2, y := 0.0) -> Vector3:
	var r := (v + Vector2(ox + c.dx, oz + c.dz)).rotated(deg_to_rad(c.giro)) + base; return Vector3(r.x, y, r.y)

func celula(p: Vector3) -> Vector2i:
	var v := para_local(p); var l: float = c.lado
	if c.forma == "hexagonal":
		var r := v.y / (l * R3 / 2.0); var q := v.x / l - r / 2.0; var s := -q - r
		var a := roundf(q); var b := roundf(r); var d := roundf(s)
		var da := absf(a - q); var db := absf(b - r); var dd := absf(d - s)
		if da > db and da > dd: a = -b - d
		elif db > dd: b = -a - d
		return Vector2i(int(a), int(b))
	return Vector2i(floori(v.x / l), floori(v.y / l))

func centro(cel: Vector2i, y := 0.0) -> Vector3:
	var l: float = c.lado
	if c.forma == "hexagonal": return para_mundo(Vector2(l * (cel.x + cel.y / 2.0), l * R3 / 2.0 * cel.y), y)
	return para_mundo(Vector2((cel.x + 0.5) * l, (cel.y + 0.5) * l), y)

# tam em quadrados: 0,5 = Miúdo; 1 = Pequeno e Médio; 2 = Grande; 3 = Enorme; 4 = Imenso.
# Tamanho par encaixa no cruzamento das linhas; ímpar, no meio do quadrado; Miúdo, em um quarto.
func encaixar(p: Vector3, tam := 1.0) -> Vector3:
	if not c.encaixe: return p
	if c.forma == "hexagonal": return centro(celula(p), p.y)
	var l: float = c.lado; var v := para_local(p) / l
	if tam < 1.0: v = (v * 2.0).floor() / 2.0 + Vector2(0.25, 0.25)
	elif int(tam) % 2 == 0: v = v.round()
	else: v = v.floor() + Vector2(0.5, 0.5)
	return para_mundo(v * l, p.y)

# Quadrados que a criatura ocupa.
func ocupa(p: Vector3, tam := 1.0) -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	if c.forma == "hexagonal":
		var m := celula(p); var raio := int(tam) / 2
		for q in range(-raio, raio + 1):
			for k in range(maxi(-raio, -q - raio), mini(raio, -q + raio) + 1): r.append(m + Vector2i(q, k))
		return r
	var n := maxi(1, int(tam)); var v := para_local(p) / float(c.lado) - Vector2.ONE * (n / 2.0)
	var ini := Vector2i(roundi(v.x), roundi(v.y)) if tam >= 1.0 else Vector2i(floori(v.x + 0.5), floori(v.y + 0.5))
	for a in n:
		for b in n: r.append(ini + Vector2i(a, b))
	return r

# Distância em quadrados. "padrao": diagonal vale 1. "alternada": 1, 2, 1, 2 (5/10 pés). "exata": em linha reta.
func distancia(a: Vector3, b: Vector3) -> float:
	var l: float = c.lado
	if c.diagonal == "exata" or not c.encaixe: return Vector3(a - b).length() / l
	var ca := celula(a); var cb := celula(b); var d := (cb - ca)
	if c.forma == "hexagonal": return (absi(d.x) + absi(d.y) + absi(d.x + d.y)) / 2.0
	# criatura Grande fica no cruzamento: conta o quanto andou, não o quadrado do centro
	var v := (para_local(b) - para_local(a)) / l
	var dx := roundi(absf(v.x)); var dy := roundi(absf(v.y)); var dh := roundi(absf(b.y - a.y) / l)
	var o := [dx, dy, dh]; o.sort()
	if c.diagonal == "alternada": return o[2] + floori(o[1] / 2.0)
	return o[2]

# q: em quadrados de 1,5 m. Diz os metros e quantos quadrados desta mesa dá.
static func texto(q: float, v := 0.0) -> String:
	var n := snappedf(q * 1.5 / (v if v > 0.0 else vale), 0.1); var t := ("%d" % n) if is_equal_approx(n, roundf(n)) else ("%.1f" % n).replace(".", ",")
	var m := snappedf(q * 1.5, 0.1); var tm := ("%d" % m) if is_equal_approx(m, roundf(m)) else ("%.1f" % m).replace(".", ",")
	return "%s m, %s quadrado%s" % [tm, t, "" if n == 1.0 else "s"]
