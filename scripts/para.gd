extends RefCounted
# Parachute (chaukor ram-air), jumper aur badal
const Sky = preload("res://scripts/sky_drop.gd")
static var cache := {}

static func canopy(accent: Color, logo := false) -> Node3D:
	var root := Node3D.new()
	var node := MeshInstance3D.new()
	var key := accent.to_html()
	if not cache.has(key): cache[key] = build(accent)
	node.mesh = cache[key]
	root.add_child(node)
	if logo:
		var tag := Label3D.new()
		tag.text = "IG ARENA"
		tag.font_size = 110
		tag.pixel_size = 0.007
		tag.outline_size = 28
		tag.modulate = Color("ff9a1f")
		tag.position = Vector3(0, 5.5, 0)
		tag.rotation.x = -PI / 2
		root.add_child(tag)
	return root

static func point(i: int, z: float) -> Vector3:
	var a := -0.9 + i * 0.18
	return Vector3(sin(a) * 3.8, 5.0 + (cos(a) - 1.0) * 3.8 + (0.35 if z == 0.0 else 0.0), z)

static func build(accent: Color) -> ArrayMesh:
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lines := SurfaceTool.new()
	lines.begin(Mesh.PRIMITIVE_LINES)
	for i in 10:
		var camo: Color = [Color("39432f"), Color("222820"), Color("4d5539")][i % 3]
		if i == 0 or i == 9: camo = accent
		for z in [-1.1, 0.0]:
			var a := point(i, z)
			var b := point(i + 1, z)
			var c := point(i + 1, z + 1.1)
			var d := point(i, z + 1.1)
			for v in [a, b, c, a, c, d]:
				cloth.set_color(accent if z < 0.0 and i in [4, 5] else camo)
				cloth.add_vertex(v)
	for i in range(0, 11, 2):
		for z in [-1.1, 1.1]:
			lines.add_vertex(point(i, z))
			lines.add_vertex(Vector3(-0.3 if i < 5 else 0.3, 1.5, 0))
	cloth.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloth.set_material(mat)
	var thread := StandardMaterial3D.new()
	thread.albedo_color = Color("c9ccd1")
	thread.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lines.set_material(thread)
	return lines.commit(cloth.commit())

static func pill(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = 10
	m.rings = 4
	return m

static func jumper(accent: Color, logo := false) -> Node3D:
	var root := Node3D.new()
	var suit := Color("2b3138")
	Sky.part(root, pill(0.28, 0.9), Vector3(0, 0.9, 0), suit)
	Sky.part(root, pill(0.2, 0.65), Vector3(0, 0.95, 0.28), Color("4d5539"))
	Sky.part(root, pill(0.18, 0.38), Vector3(0, 1.52, 0), Color("c68a63"))
	for x in [-1.0, 1.0]:
		Sky.part(root, pill(0.13, 0.85), Vector3(x * 0.19, 0.18, -0.1), suit, Vector3(0.3, 0, x * 0.1))
		Sky.part(root, pill(0.09, 0.75), Vector3(x * 0.38, 1.35, 0), suit, Vector3(0, 0, -x * 0.45))
	var top := canopy(accent, logo)
	top.name = "top"
	root.add_child(top)
	return root

static func glow(node: MeshInstance3D, color: Color) -> void:
	var m: StandardMaterial3D = node.material_override
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 1.8

static func board() -> Node3D:
	var root := Node3D.new()
	var dark := Color("2a2f38")
	var fire := Color("ff8a14")
	var flat := Vector3(PI / 2, 0, 0)
	Sky.part(root, Sky.block(Vector3(0.85, 0.14, 1.7)), Vector3.ZERO, dark)
	var tip := PrismMesh.new()
	tip.size = Vector3(0.85, 0.7, 0.14)
	Sky.part(root, tip, Vector3(0, 0, -1.2), dark, -flat)
	for x in [-1.0, 1.0]:
		glow(Sky.part(root, Sky.block(Vector3(0.08, 0.1, 1.7)), Vector3(x * 0.45, 0, 0), fire), fire)
		Sky.part(root, Sky.tube(0.14, 0.19, 0.5), Vector3(x * 0.27, -0.04, 0.95), dark, flat)
		glow(Sky.part(root, Sky.tube(0.01, 0.13, 0.8), Vector3(x * 0.27, -0.04, 1.58), Color("4fc3ff"), flat), Color("4fc3ff"))
	var tag := Label3D.new()
	tag.text = "IG ARENA"
	tag.font_size = 64
	tag.pixel_size = 0.0045
	tag.modulate = fire
	tag.position = Vector3(0, 0.08, -0.1)
	tag.rotation = Vector3(-PI / 2, PI / 2, 0)
	root.add_child(tag)
	return root

static func clouds(center: Vector3, half: float) -> MultiMeshInstance3D:
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.55))
	fade.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = fade
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	var quad := QuadMesh.new()
	quad.size = Vector2(60, 26)
	quad.material = mat
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = quad
	many.instance_count = 60
	for i in 60:
		var at := center + Vector3(randf_range(-half, half), randf_range(140, 190), randf_range(-half, half))
		if i % 3: at = many.get_instance_transform(i - 1).origin + Vector3(randf_range(-30, 30), randf_range(-6, 6), randf_range(-20, 20))
		many.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * randf_range(0.7, 1.4)), at))
	var out := MultiMeshInstance3D.new()
	out.multimesh = many
	return out
