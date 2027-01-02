class_name Som
extends Node
# Os sons: batidas da mesa (várias versões, para não soar repetido), golpes e o som do lugar, que segue o tempo, a água, o fogo por perto e a hora.

const VARIA := {"pega": 4, "solta": 4, "pesada": 3, "vira": 2, "aponta": 1, "raio": 3, "fogo": 2, "gelo": 2, "sagrado": 1, "trevas": 1, "tremor": 1, "porta": 2, "dado": 4, "portal": 1, "fecha": 2}
const LUGAR := {"chuva": "chuva", "vento": "vento", "fogo": "fogo", "mar": "mar", "noite": "noite", "caverna": "caverna", "mata": "mata", "lava": "lava", "astral": "astral"}
var p; var _toca: Array[AudioStreamPlayer] = []; var _ult := {}; var _am := {}; var _t := 0.0; static var _wav := {}
static func _abre(n: String, laco := false) -> AudioStreamWAV:
	if not _wav.has(n):
		var w: AudioStreamWAV = load("res://sons/%s.wav" % n)
		if w and laco: w = w.duplicate(); w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_begin = 0; w.loop_end = int(w.get_length() * w.mix_rate)
		_wav[n] = w
	return _wav[n]
func _ready() -> void: for k in 6: var t := AudioStreamPlayer.new(); add_child(t); _toca.append(t)
func toca(n: String, forca := 1.0) -> void:
	var v: float = Dados.cfg.som * forca; if v <= 0.0 or p.testando or not VARIA.has(n): return
	var k := randi() % int(VARIA[n]); if VARIA[n] > 1 and k == _ult.get(n, -1): k = (k + 1) % int(VARIA[n])
	_ult[n] = k; var t: AudioStreamPlayer = _toca[0]
	for x in _toca: if not x.playing: t = x; break
	t.stream = _abre("%s_%d" % [n, k]); t.volume_db = linear_to_db(v * v * 1.4); t.pitch_scale = randf_range(0.95, 1.05); t.play()
# Quanto cada som do lugar deve soar agora, de 0 a 1.
func quer() -> Dictionary:
	var r := {}; var m: Dictionary = p.doc.mesa; var mu: Mundo = p.cena.mundo; var c: Vector3 = p.cam.cam.global_position; var mais := func(k: String, v: float): r[k] = maxf(r.get(k, 0.0), clampf(v, 0, 1))
	var e := MesaCena.efeitos_de(m); mais.call("chuva", float(e.get("chuva", 0.0)) * 1.1); mais.call("vento", float(e.get("neve", 0.0)) * 0.9 + float(e.get("cinza", 0.0)) * 0.4)
	var n: float = mu.noite; var fora := true
	if mu.ligado:
		match mu.forma():
			"ilhas": mais.call("vento", 0.7)
			"astral": mais.call("astral", 0.7); fora = false
			"masmorra", "caverna": mais.call("caverna", 0.8); fora = false
			_:
				if mu.cova: mais.call("caverna", 0.8); fora = false
				else:
					var h: float = c.y - mu.altura(c.x, c.z); mais.call("vento", clampf((h - 30.0) / 160.0, 0.12, 0.8)); var b = mu.bioma(c.x, c.z, mu.altura(c.x, c.z)); var perto := clampf(1.0 - h / 90.0, 0.0, 1.0)
					if b in ["floresta", "campo", "faeria", "pantano", "vale"]: mais.call("mata", (0.75 if b != "campo" else 0.4) * perto * (1.0 - n))
					if b in ["tundra", "taiga", "montanha", "ermo"]: mais.call("vento", 0.5)
					if mu.tipo.get("agua") != null:
						var ag := 0.0
						for q in 9: var o := Vector2.ZERO if q == 0 else Vector2.from_angle(TAU * q / 8) * 45.0; if mu.altura(p.cam._a.x + o.x, p.cam._a.z + o.y) < mu.nivel(): ag += 1.0 / 9.0
						mais.call("lava" if mu.tipo.agua == 2 else "mar", ag * 1.3 * clampf(1.0 - h / 160.0, 0.2, 1.0))
	else:
		var a: String = str(m.ambiente); fora = a in ["dia", "noite", "neve"]; if a == "noite": n = 1.0
		var l: Array = {"taverna": ["fogo", 0.5], "dia": ["mata", 0.6 * (1.0 - n)], "entardecer": ["vento", 0.25], "masmorra": ["caverna", 0.7], "neve": ["vento", 0.6], "vulcao": ["lava", 0.7], "astral": ["astral", 0.6]}.get(a, ["noite", 0.0]); mais.call(l[0], l[1])
	if fora: mais.call("noite", n * 0.65 * (1.0 - r.get("chuva", 0.0)))
	for i in p.cena.nos: var q: Dictionary = p.doc.pecas.get(i, {}); if q.get("item", "").begins_with("pronto:"):
		var it: String = q.item.trim_prefix("pronto:"); var k: String = {"e_fogo": "fogo", "e_incendio": "fogo", "e_muralha_fogo": "fogo", "e_fogo_azul": "fogo", "e_brasas": "fogo", "fogueira": "fogo", "o_fogueira": "fogo", "e_lava": "lava", "e_agua": "mar", "e_queda": "mar", "e_chuva": "chuva", "e_nevasca": "vento", "e_tornado": "vento", "e_linha_fogo": "fogo", "e_temporal": "chuva", "e_tromba": "vento", "e_areia": "vento", "e_redemoinho": "mar", "e_onda": "mar", "e_geiser": "mar"}.get(it, "")
		if k != "": var d: float = p.cena.nos[i].global_position.distance_to(p.cam._a) + maxf(0.0, p.cam._d - 12.0) * 0.5; mais.call(k, 0.9 * clampf(1.0 - d / 30.0, 0.0, 1.0))
	return r
func _process(dt: float) -> void:
	_t -= dt; var g: float = Dados.cfg.som_clima
	if _t <= 0.0:
		_t = 0.5; var q := quer() if g > 0.0 and not p.testando else {}
		for k in q:
			if q[k] > 0.03 and not _am.has(k): var a := AudioStreamPlayer.new(); a.stream = _abre("a_" + k, true); a.volume_db = -60.0; add_child(a); a.play(randf() * 6.0); _am[k] = [a, 0.0, 0.0]
		for k in _am: _am[k][1] = q.get(k, 0.0)
	for k in _am.keys():
		var x: Array = _am[k]; x[2] = move_toward(x[2], x[1], dt * 0.45); var v: float = x[2] * g * g * 1.1; x[0].volume_db = linear_to_db(maxf(v, 0.0004))
		if x[2] <= 0.001 and x[1] <= 0.03: x[0].queue_free(); _am.erase(k)
func calar(sim: bool) -> void: for k in _am: _am[k][0].stream_paused = sim
