class_name FiguraToken
extends Node3D
# A imagem em pé de um token. Quando a câmera olha de cima ela deita sobre a base, virada para quem vê, em vez de sumir num risco.

var alto := 1.0
var cabe := 1.0                  # quanto encolher, deitada, para caber no quadrado
var piso := 0.0
var _t := 0.0
var _g := 0.0

func _process(_dt: float) -> void:
	var c := get_viewport().get_camera_3d()
	if c == null: return
	var b := c.global_basis; var t := smoothstep(0.94, 0.995, b.z.y); var g := 0.0
	if t > 0.0: g = wrapf(atan2(-b.x.z, b.x.x) - get_parent().global_rotation.y, -PI, PI)
	if t == _t and (t == 0.0 or is_equal_approx(g, _g)): return
	_t = t; _g = g; var r := Basis(Vector3.UP, g * t) * Basis(Vector3.RIGHT, -PI / 2 * t); var s := lerpf(1.0, cabe, t); var m := r * Vector3(0, alto / 2 * s, 0)
	transform = Transform3D(r.scaled(Vector3.ONE * s), Vector3(-m.x * t, piso + 0.05 * t, -m.z * t))
