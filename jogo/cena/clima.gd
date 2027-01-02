class_name Clima
extends Node3D
# O que o tempo faz sozinho: trovões que caem perto de quem olha e estrelas cadentes. Só enfeita: cada PC sorteia os seus, nada vai para a rede.

signal trovejou(onde: Vector3, longe: float)      # quem cuida do som liga aqui
var chao := Callable()           # altura do chão num ponto (MesaCena.solo)
var ceu: ShaderMaterial          # para o clarão nas nuvens
var raios := 0.0                 # 0 nunca, 1 sem parar
var cadentes := 0.0              # 0 nunca, 1 chuva de estrelas
var escuro := 0.0                # quanto é noite: de dia não há estrela cadente
var tampado := 0.0               # céu fechado também esconde
var ligado := false
var _tr := 4.0; var _tc := 3.0; var _cl := 0.0; var _cv := 1.0; var _dir := Vector3.UP; var _sol: DirectionalLight3D; var _pinta := 0.0
var _voam := []                  # [{no, mt, de, rumo, t, dura, anda, rastro}]

# lz: MesaCena.luzes_de(mesa). fora: o lugar tem céu aberto (false na taverna, na masmorra e nas cavernas).
func aplicar(lz: Dictionary, noite: float, fora: bool, material_do_ceu: ShaderMaterial) -> void:
	ceu = material_do_ceu; ligado = fora and not Dados.cfg.parado; raios = clampf(float(lz.get("raios", 0.0)), 0.0, 1.0); cadentes = clampf(float(lz.get("cadente", 0.0)), 0.0, 1.0); escuro = noite; tampado = clampf(float(lz.get("fechado", 0.0)), 0.0, 1.0)
	if not ligado: _apaga()
	set_process(ligado and (raios > 0.0 or cadentes > 0.0) or _cl > 0.0)
func _ready() -> void: set_process(false)
func _process(dt: float) -> void:
	var c := get_viewport().get_camera_3d(); if c == null: return
	if ligado and raios > 0.0:
		_tr -= dt
		if _tr <= 0.0: _tr = lerpf(26.0, 1.6, pow(raios, 0.6)) * randf_range(0.45, 1.5); trovao(c)
	if ligado and cadentes > 0.0 and escuro > 0.5 and tampado < 0.6:
		_tc -= dt
		if _tc <= 0.0: _tc = lerpf(34.0, 1.3, pow(cadentes, 0.6)) * randf_range(0.5, 1.4); _solta(c)
	_clareia(dt); _voa(dt, c)
	if not ligado and _cl <= 0.0 and _voam.is_empty(): set_process(false)

# ---------------------------------------------------------------- Trovão
func trovao(c: Camera3D) -> void:
	var o := c.global_position; var f := -c.global_basis.z; var g := atan2(f.x, f.z) + randf_range(-0.75, 0.75); var leve := Cenario.leve(); var alc := minf(c.far * 0.6, 420.0); var d := lerpf(28.0, alc, pow(randf(), 1.3)); var v := o + Vector3(sin(g), 0.0, cos(g)) * d
	v.y = float(chao.call(v.x, v.z)) if chao.is_valid() else 0.0; var n := Node3D.new(); add_child(n); n.global_position = v; var al := clampf(d * 0.75, 45.0, 260.0); var fo := clampf(d / 60.0, 1.0, 4.5); var ms := []; var nq := 1 if leve else 2
	for q in nq: var b := Efeito.faixa(Vector3.ZERO, al * 0.55, al, Color("c4d6ff"), 0.0, 12.0 + q * 5.0, fo * (1.0 if q == 0 else 0.6)); n.add_child(b); ms.append(b.material_override)
	if d < 90.0 and not leve: var l := OmniLight3D.new(); l.omni_range = 46.0; l.light_color = Color("bcd2ff"); l.light_energy = 0.0; l.shadow_enabled = false; l.position.y = 7.0; n.add_child(l); ms.append(l)
	if d < 70.0: n.add_child(Efeito._faisca(1.8, 26, Color("d8e6ff"), true))
	var tw := n.create_tween(); var ant := 1.3
	for z in [0.2, 1.15, 0.3, 0.9, 0.0]: tw.tween_method(_pisca.bind(ms), ant, z, 0.07 if z > 0.0 else 0.25); ant = z
	tw.tween_interval(1.1); tw.tween_callback(n.queue_free); _dir = (v + Vector3(0, al * 0.55, 0) - o).normalized(); _cl = 1.0; _cv = randf_range(0.8, 1.0) * clampf(1.25 - d / 600.0, 0.5, 1.0); trovejou.emit(v, d)
func _pisca(a: float, ms: Array) -> void:
	for m in ms:
		if m is ShaderMaterial: m.set_shader_parameter("vida", a)
		elif is_instance_valid(m): m.light_energy = a * 7.0
# O clarão: as nuvens acendem do lado do raio e o chão clareia um instante. No leve, só o risco do raio.
func _clareia(dt: float) -> void:
	if _cl <= 0.0: return
	_cl = maxf(0.0, _cl - dt * 1.9); _pinta -= dt; if Cenario.leve(): return
	var a := _cl * _cl * (0.55 + 0.45 * sin(_cl * 31.0)) * _cv
	if _sol == null: _sol = DirectionalLight3D.new(); _sol.shadow_enabled = false; _sol.light_color = Color("b8ccff"); _sol.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; _sol.light_specular = 0.2; add_child(_sol)
	_sol.visible = a > 0.01; _sol.light_energy = a * 1.1; if absf(_dir.y) < 0.99: _sol.look_at_from_position(Vector3.ZERO, -_dir * Vector3(1, 0, 1) + Vector3(0, -0.7, 0), Vector3.UP)
	if ceu and (_pinta <= 0.0 or _cl <= 0.0): _pinta = 0.05; ceu.set_shader_parameter("clarao", Vector4(_dir.x, _dir.y, _dir.z, a if _cl > 0.0 else 0.0))
func _apaga() -> void:
	_cl = 0.0; if _sol: _sol.visible = false
	if ceu: ceu.set_shader_parameter("clarao", Vector4(0, 1, 0, 0))
	for x in _voam: x.no.queue_free()
	_voam = []

# ---------------------------------------------------------------- Estrela cadente: um risco longe de tudo, que anda junto com a câmera
func _solta(c: Camera3D) -> void:
	if _voam.size() >= (2 if Cenario.leve() else 5): return
	var f := -c.global_basis.z; var g := atan2(f.x, f.z) + randf_range(-0.55, 0.55) * (1.0 if randf() < 0.8 else 2.5); var meio := asin(clampf(f.y, -1.0, 1.0)); var al := clampf(meio + randf_range(-0.05, 0.34), 0.14, 1.25); var de := Vector3(sin(g) * cos(al), sin(al), cos(g) * cos(al))
	var lado := de.cross(Vector3.UP).normalized() * (1.0 if randf() < 0.5 else -1.0); var ru := (lado * randf_range(0.55, 1.0) + Vector3.DOWN * randf_range(0.25, 0.7)); ru = (ru - de * ru.dot(de)).normalized(); var q := QuadMesh.new(); q.size = Vector2.ONE; var mt := Recursos._novo("magia"); var forte := pow(randf(), 2.0); var cs: Array = [["a8d0ff", "ffffff"], ["9affd8", "ffffff"], ["ffd49a", "fffbe8"]][randi() % 3 if randf() < 0.4 else 0]
	for x in [["tipo", 7], ["cor", Color(cs[0])], ["cor2", Color(cs[1])], ["semente", randf() * 9.0], ["vida", 0.0]]: mt.set_shader_parameter(x[0], x[1])
	mt.render_priority = -10; var n := MeshInstance3D.new(); n.mesh = q; n.material_override = mt; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.extra_cull_margin = 500.0; add_child(n)
	_voam.append({"no": n, "mt": mt, "de": de, "rumo": ru, "t": 0.0, "dura": randf_range(0.7, 1.3) + forte * 0.6, "anda": randf_range(0.28, 0.5) + forte * 0.2, "rastro": randf_range(0.13, 0.22) + forte * 0.14, "larg": 0.0055 + forte * 0.006, "brilho": 0.75 + forte * 0.7})
func _voa(dt: float, c: Camera3D) -> void:
	if _voam.is_empty(): return
	var di := minf(c.far * 0.85, 3000.0)
	for x in _voam:
		x.t += dt; var u: float = x.t / x.dura; var an: float = x.anda * u; var cab: Vector3 = (x.de * cos(an) + x.rumo * sin(an)).normalized(); var ru: Vector3 = (x.rumo * cos(an) - x.de * sin(an)).normalized(); var r: float = x.rastro * smoothstep(0.0, 0.35, u)
		var m: Vector3 = cab * di - ru * r * di * 0.5; x.no.global_transform = Transform3D(Basis(ru * maxf(r, 0.001) * di, ru.cross(-cab) * float(x.larg) * di * -1.0, -cab), c.global_position + m); x.mt.set_shader_parameter("vida", smoothstep(0.0, 0.12, u) * smoothstep(1.0, 0.55, u) * float(x.brilho) * smoothstep(0.03, 0.14, cab.y) * (1.0 - tampado))
		if u >= 1.0: x.no.queue_free()
	_voam = _voam.filter(func(x): return x.t < x.dura)
