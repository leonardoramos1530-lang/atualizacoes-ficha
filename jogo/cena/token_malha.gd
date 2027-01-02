class_name TokenMalha
# A forma 3D de um token: figura em pé numa base, recorte deitado, disco ou quadrado. Tudo sai do contorno guardado na biblioteca.

static var campos := {}         # id -> mapa de distância (Image), para a lateral
static var _lat := {}            # laterais já feitas: cópias do mesmo token saem de graça
static func esquecer(id: String) -> void:
	campos.erase(id)
	for c in _lat.keys(): if c.begins_with(id + "|"): _lat.erase(c)
static var _sh: Shader; static var _sht: Shader      # inteiro e translúcido
# O recorte por corte seco não aceita transparência: peça oculta ou no ar troca de shader.
static func opacidade(m: GeometryInstance3D, a: float) -> void:
	var mt := m.material_override as ShaderMaterial
	if mt and (mt.shader == _sh or mt.shader == _sht): mt.shader = _sh if a >= 1.0 else _sht; mt.set_shader_parameter("op", a)
	else: m.transparency = 1.0 - a
# Frente e verso: a placa de vídeo recorta a figura e pinta o contorno pela distância. Mudar contorno ou cor não refaz nada.
static func material(id: String, i: Dictionary, img: Texture2D, dist: float, avesso := false, solida := false) -> ShaderMaterial:
	if _sh == null:
		_sh = Shader.new(); _sh.code = "shader_type spatial;\nrender_mode cull_back;\nuniform sampler2D img:source_color,filter_linear_mipmap_anisotropic,repeat_disable;uniform sampler2D campo:filter_linear,repeat_disable;uniform sampler2D masc:filter_linear_mipmap,repeat_disable,hint_default_white;\nuniform vec3 contorno:source_color;uniform vec3 tinta:source_color=vec3(1.0);uniform float dist;uniform float longe;uniform vec2 px;uniform bool avesso;uniform bool solida;uniform float nitido=0.0;\nvoid fragment(){vec2 u=avesso?vec2(1.0-UV.x,UV.y):UV;vec4 c=texture(img,u,-0.6*nitido);vec3 bo=texture(img,u,1.6).rgb;c.rgb=clamp(c.rgb+(c.rgb-bo)*0.45*nitido*c.a,0.0,1.0);c.rgb*=tinta;float a=min(c.a,texture(masc,u).r);float f=(1.0-texture(campo,u).a)*longe;float b=dist>0.0?clamp(0.5+(dist-f)*200.0,0.0,1.0):0.0;ALBEDO=dist>0.0?mix(contorno,c.rgb,smoothstep(0.25,0.75,a)):c.rgb;if(solida)ALBEDO=contorno;ALPHA=max(a,b);ALPHA_SCISSOR_THRESHOLD=0.5;ROUGHNESS=0.62;SPECULAR=0.35;}"
		_sht = Shader.new(); _sht.code = _sh.code.replace("cull_back;", "cull_back,depth_prepass_alpha;uniform float op=1.0;").replace("ALPHA=max(a,b);ALPHA_SCISSOR_THRESHOLD=0.5;", "float al=max(a,b);if(al<0.5)discard;ALPHA=op;")
	var m := ShaderMaterial.new(); m.shader = _sh; m.set_shader_parameter("img", img); m.set_shader_parameter("campo", PecaCena.textura(id + "/campo")); m.set_shader_parameter("masc", PecaCena.textura(id + "/masc") if i.get("masc", false) else null)
	m.set_shader_parameter("contorno", Color(i.get("contorno", "ffffff"))); m.set_shader_parameter("dist", dist); m.set_shader_parameter("longe", Recorte.LONGE); m.set_shader_parameter("avesso", avesso); m.set_shader_parameter("solida", solida); m.set_shader_parameter("nitido", nitidez(i)); return m
# A nitidez é feita na placa de vídeo: a deste token vezes a deste PC.
static func nitidez(i: Dictionary) -> float: return float(i.get("nitidez", 1.0)) * float(Dados.cfg.get("token_nitidez", 1.0))
static func _foto(tx: Texture2D, fundo: Color, nit := 0.0) -> ShaderMaterial:
	if _shq == null: _shq = Shader.new(); _shq.code = "shader_type spatial;\nuniform sampler2D img:source_color,filter_linear_mipmap_anisotropic,repeat_disable;uniform vec3 fundo:source_color;uniform vec3 tinta:source_color=vec3(1.0);uniform bool tem;uniform float nitido=0.0;\nvoid fragment(){vec4 c=tem?texture(img,UV,-0.6*nitido):vec4(0.0);if(tem){vec3 bo=texture(img,UV,1.6).rgb;c.rgb=clamp(c.rgb+(c.rgb-bo)*0.45*nitido*c.a,0.0,1.0);}c.rgb*=tinta;ALBEDO=mix(fundo,c.rgb,c.a);ROUGHNESS=0.62;SPECULAR=0.35;}"
	var m := ShaderMaterial.new(); m.shader = _shq; m.set_shader_parameter("img", tx); m.set_shader_parameter("tem", tx != null); m.set_shader_parameter("fundo", fundo); m.set_shader_parameter("nitido", nit); return m
static var _shq: Shader
static func liso(c: Color, r := 0.5) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = r; m.metallic = 0.1; return m
static func _no(pai: Node3D, m: Mesh, mt: Material, em := Vector3.ZERO) -> MeshInstance3D: var n := MeshInstance3D.new(); n.mesh = m; n.material_override = mt; n.position = em; pai.add_child(n); return n

# A faixa em volta, com a espessura do token. Plano XY, canto da imagem em (-larg/2, alto).
static func lateral(id: String, dist: float, larg: float, alto: float, esp: float) -> Mesh:
	var ch := "%s|%.4f|%.3f|%.3f|%.3f" % [id, dist, larg, alto, esp]
	if _lat.has(ch): return _lat[ch]
	if not campos.has(id): PecaCena.texs.erase(id + "/campo"); PecaCena.textura(id + "/campo")
	if not campos.has(id): return null
	var vs := PackedVector3Array(); var ns := PackedVector3Array()
	for p: PackedVector2Array in Recorte.beirada(campos[id], dist):
		var sinal := signf(Recorte._area(p)); var n := p.size()
		for k in n:
			var a := Vector3((p[k].x - 0.5) * larg, (1.0 - p[k].y) * alto, esp / 2); var b := Vector3((p[(k + 1) % n].x - 0.5) * larg, (1.0 - p[(k + 1) % n].y) * alto, esp / 2); var f := Vector3(0, 0, -esp); var d := b - a; var no := (Vector3(d.y, -d.x, 0) * -sinal).normalized()
			if d.cross(d + f).dot(no) < 0: vs.append_array([a, b, b + f, a, b + f, a + f])
			else: vs.append_array([a, b + f, b, a, a + f, b + f])
			for q in 6: ns.append(no)
	if vs.is_empty(): return null
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = vs; ar[Mesh.ARRAY_NORMAL] = ns; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	if _lat.size() > 200: _lat.clear()
	_lat[ch] = m; return m
# A chapa inteira (frente, verso e lateral), com a parte visível apoiada em y = 0. cabe = [largura, altura] máximas da parte visível.
static func chapa(pai: Node3D, i: Dictionary, cabe: Vector2, esp: float) -> Vector2:
	var id: String = i.id; var med: Array = i.med; var w: float = i.largura; var h: float = i.altura; var bd: float = float(i.get("borda", 0.025)) * maxf(med[2], med[3]); var vis := Vector2(med[2] + bd * 2, med[3] + bd * 2); var k := minf(cabe.x / vis.x, cabe.y / vis.y); var dist := bd / maxf(w, h)
	var larg := w * k; var alto := h * k; var desce: float = (h - med[1] - med[3] - bd) * k; var lado: float = ((med[0] + med[2] / 2.0) / w - 0.5) * larg; if bd <= 0.0: esp = 0.002
	var tx := PecaCena.textura(id); var q := QuadMesh.new(); q.size = Vector2(larg, alto); var em := Vector3(-lado, alto / 2 - desce, esp / 2)
	_no(pai, q, material(id, i, tx, dist), em); var v := PecaCena.textura(id + "/verso") if i.get("verso", false) else null
	_no(pai, q, material(id, i, tx, dist, true, v != null), Vector3(-lado, alto / 2 - desce, -esp / 2)).rotation.y = PI
	if v: var qa := QuadMesh.new(); var av := float(v.get_width()) / maxf(1, v.get_height()); var vv := vis * k; qa.size = Vector2(minf(vv.x, vv.y * av), minf(vv.y, vv.x / av)); _no(pai, qa, _solta(v), Vector3(0, qa.size.y / 2, -esp / 2 - 0.004)).rotation.y = PI
	if bd > 0.0:
		var l := lateral(id, dist, larg, alto, esp)
		if l: var mt := liso(Color(i.get("contorno", "ffffff")).darkened(0.12), 0.7); _no(pai, l, mt, Vector3(-lado, -desce, 0))
	return vis * k
static func _solta(tx: Texture2D) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_texture = tx; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = 0.5; m.roughness = 0.65; return m

# Devolve [altura, lado ocupado].
static func base(pai: Node3D, forma: String, u: float, hb: float, cor: Color) -> void:
	var mb := liso(cor, 0.42); mb.metallic = 0.3; var topo := liso(cor.darkened(0.32), 0.7); var c: Mesh; var t: Mesh
	if forma == "quadrada": c = BoxMesh.new(); c.size = Vector3(u * 0.82, hb, u * 0.82); t = BoxMesh.new(); t.size = Vector3(u * 0.74, 0.004, u * 0.74)
	else:
		var s := 6 if forma == "hexagonal" else 48; c = CylinderMesh.new(); c.top_radius = u * 0.40; c.bottom_radius = u * 0.43; c.height = hb; c.radial_segments = s; t = CylinderMesh.new(); t.top_radius = u * 0.36; t.bottom_radius = u * 0.36; t.height = 0.004; t.radial_segments = s
	_no(pai, c, mb, Vector3(0, hb / 2, 0)).set_meta("base", true); _no(pai, t, topo, Vector3(0, hb + 0.001, 0)).set_meta("base", true)
# fig: tamanho da figura em relação à base; sobe: altura dela acima da base; troca: outra forma de base.
static func montar(pai: Node3D, i: Dictionary, tam: float, escala: float, cor_base: Color, fig := 1.0, sobe := 0.0, troca := "") -> Array:
	var tx := PecaCena.textura(i.id); var u := tam * 1.5 * escala; var asp: float = float(i.get("largura", 1)) / maxf(1.0, i.get("altura", 1)); var esp := 0.05 * sqrt(tam) * escala * clampf(fig, 0.3, 3.0)
	if not i.has("med"): return [0.1, u]
	if i.get("formato", "figura") != "figura": u *= fig
	match i.get("formato", "figura"):
		"figura":
			var hb := 0.0; var fb: String = i.get("base_forma", "redonda") if troca == "" else troca
			if not fb in ["sem", "nenhuma"]: hb = 0.09 * sqrt(tam) * escala; base(pai, fb, u, hb, cor_base)
			var n := FiguraToken.new(); var t := chapa(n, i, Vector2(u * 1.25, u * 1.3) * fig, esp); n.alto = t.y; n.piso = hb + sobe; n.cabe = minf(1.0, u * 0.92 * maxf(fig, 1.0) / maxf(t.y, t.x)); n.position.y = hb + sobe; pai.add_child(n); return [t.y + hb + sobe, maxf(u * 0.86, t.x)]
		"recorte":
			var n := Node3D.new(); n.rotation.x = -PI / 2; esp = maxf(esp, 0.05); var t := chapa(n, i, Vector2.ONE * u * 0.94, esp); n.position = Vector3(0, esp / 2 + 0.003, t.y / 2); pai.add_child(n); return [esp, maxf(t.x, t.y)]
		"redonda":
			var h := 0.12; var r := u * 0.46; var c := CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r * 1.03; c.height = h; c.radial_segments = 64; _no(pai, c, liso(cor_base, 0.42), Vector3(0, h / 2, 0))
			var p := PlaneMesh.new(); p.size = Vector2.ONE * r * 1.82; var mt := ShaderMaterial.new(); mt.shader = PecaCena._sh_ficha(); mt.set_shader_parameter("img", tx); mt.set_shader_parameter("asp", asp); mt.set_shader_parameter("tem", tx != null); mt.set_shader_parameter("fundo", cor_base.darkened(0.35)); mt.set_shader_parameter("nitido", nitidez(i)); _no(pai, p, mt, Vector3(0, h + 0.003, 0))
			return [h, r * 2.0]
		"quadrada":
			var h := 0.12; var b := BoxMesh.new(); b.size = Vector3(u * 0.92, h, u * 0.92); _no(pai, b, liso(cor_base, 0.45), Vector3(0, h / 2, 0)); var q := QuadMesh.new(); q.size = Vector2.ONE * u * 0.82; var n := _no(pai, q, _foto(tx, cor_base.darkened(0.35), nitidez(i)), Vector3(0, h + 0.003, 0)); n.rotation.x = -PI / 2
			var m: Mesh = quadro(asp, u * 0.82); n.mesh = m
			return [h, u * 0.92]
	return [0.1, u]
# Quadrado com a imagem cortada no centro (retrato: um pouco mais para cima, onde fica o rosto).
static func quadro(asp: float, l: float) -> Mesh:
	var e := Vector2(1.0 / asp, 1.0) if asp > 1.0 else Vector2(1.0, asp); var o := Vector2((1.0 - e.x) / 2.0, (1.0 - e.y) * 0.18); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]: st.set_normal(Vector3(0, 0, 1)); st.set_uv(o + v * e); st.add_vertex(Vector3((v.x - 0.5) * l, (0.5 - v.y) * l, 0))
	return st.commit()
