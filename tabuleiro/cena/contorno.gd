class_name Contorno
extends CanvasLayer
# A linha em volta do que está escolhido ou debaixo do mouse: peça da mesa ou coisa do cenário. Uma segunda câmera desenha só o escolhido, e a tela pinta a beirada dele.

const CAMADA := 1 << 17
var vista := SubViewport.new(); var olho := Camera3D.new(); var tela := ColorRect.new(); var _m := ShaderMaterial.new(); var _pintados := []; var _fantasma: MeshInstance3D; var _ch := ""; var _some := 0.0
func _ready() -> void:
	layer = -1; vista.transparent_bg = true; vista.render_target_update_mode = SubViewport.UPDATE_DISABLED; vista.positional_shadow_atlas_size = 0; vista.msaa_3d = Viewport.MSAA_2X if not Mundo.ECO else Viewport.MSAA_DISABLED; vista.mesh_lod_threshold = 2.0; add_child(vista); vista.add_child(olho); olho.cull_mask = CAMADA
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; olho.environment = e
	var s := Shader.new(); s.code = "shader_type canvas_item;\nuniform sampler2D m:filter_linear,repeat_disable;uniform vec4 cor:source_color=vec4(1.0,0.78,0.3,1.0);uniform float larg=2.5;uniform float forca=1.0;\nvoid fragment(){vec2 p=larg/vec2(textureSize(m,0));float d=texture(m,UV).a;float a=0.0;float b=0.0;for(int i=0;i<12;i++){float t=float(i)*0.5235988;vec2 o=vec2(cos(t),sin(t));a=max(a,texture(m,UV+o*p).a);b+=texture(m,UV+o*p*2.6).a;}float l=clamp(a-d,0.0,1.0);COLOR=vec4(cor.rgb,max(l,b/12.0*(1.0-d)*0.45)*cor.a*forca);}"
	_m.shader = s; tela.material = _m; tela.set_anchors_preset(Control.PRESET_FULL_RECT); tela.mouse_filter = Control.MOUSE_FILTER_IGNORE; tela.visible = false; add_child(tela); _m.set_shader_parameter("m", vista.get_texture())
# nos: as peças; do_mundo: {malha, tr} de uma árvore, pedra ou casa que ainda é do cenário.
func marcar(nos: Array, do_mundo := {}, cor := Color(1.0, 0.78, 0.3)) -> void:
	var novo := []
	for n in nos:
		if not is_instance_valid(n) or n.corpo == null or not n.visible: continue
		for g in n.corpo.find_children("*", "MeshInstance3D", true, false): if not g.has_meta("grade") and not g.has_meta("voo"): novo.append(g)
	for g in _pintados: if is_instance_valid(g) and not g in novo: g.layers &= ~CAMADA
	for g in novo: g.layers |= CAMADA
	_pintados = novo
	if do_mundo.is_empty(): if _fantasma: _fantasma.visible = false
	if not do_mundo.is_empty():
		if _fantasma == null: _fantasma = MeshInstance3D.new(); _fantasma.layers = CAMADA; _fantasma.lod_bias = 64.0; _fantasma.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; _fantasma.material_override = mt; add_child(_fantasma)
		_fantasma.mesh = do_mundo.malha; _fantasma.global_transform = do_mundo.tr; _fantasma.visible = true
	var sim := not novo.is_empty() or not do_mundo.is_empty(); _m.set_shader_parameter("cor", cor); tela.visible = sim; vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS if sim else SubViewport.UPDATE_DISABLED
func seguir(c: Camera3D) -> void:
	if not tela.visible: return
	var v := get_viewport(); if vista.world_3d != v.world_3d: vista.world_3d = v.world_3d
	var t := Vector2i(v.get_visible_rect().size * (0.5 if Cenario.leve() else 1.0)); if vista.size != t and t.x > 1: vista.size = t; _m.set_shader_parameter("larg", 1.4 if Cenario.leve() else 2.4)
	olho.global_transform = c.global_transform; olho.projection = c.projection; olho.fov = c.fov; olho.size = c.size; olho.near = c.near; olho.far = c.far; olho.keep_aspect = c.keep_aspect; olho.h_offset = c.h_offset; olho.v_offset = c.v_offset
