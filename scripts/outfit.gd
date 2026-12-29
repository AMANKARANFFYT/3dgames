extends Node3D
# poora bundle: kapdon ke rang, aur mask, taj, seeng, kavach, cape, chamakte joote
const CLOTH := """shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D bump : hint_normal;
uniform vec3 trim : source_color;
uniform int pattern;
uniform float lux;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float shade = pow(dot(c, vec3(0.3, 0.6, 0.1)), 0.45);
	float on = clamp(COLOR.a * 4.0, 0.0, 1.0);
	bool shoe = COLOR.a < 0.5;
	bool pant = !shoe && COLOR.a < 0.85;
	vec2 p = UV * 520.0;
	float weave = sin(p.x * 3.14) * sin(p.y * 3.14) * clamp(1.5 - fwidth(p.x) * 0.5, 0.0, 1.0);
	float mark = 0.0;
	if (pattern == 1) mark = smoothstep(0.56, 0.62, noise(UV * 14.0) * 0.7 + noise(UV * 37.0) * 0.3);
	if (pattern == 2) mark = step(0.5, fract((UV.x + UV.y) * 60.0)) * step(0.5, fract((UV.x - UV.y) * 60.0)) * 0.3;
	if (pattern == 3) mark = smoothstep(0.7, 0.9, sin(UV.x * 110.0) * sin(UV.y * 110.0));
	if (pattern == 4) mark = step(0.6, fract(UV.y * 34.0));
	if (pattern == 5) mark = step(0.86, fract(UV.x * 48.0));
	if (pattern == 6) mark = max(step(0.7, fract(UV.x * 30.0)), step(0.7, fract(UV.y * 30.0))) * 0.7;
	if (pattern == 7) mark = 1.0 - smoothstep(0.2, 0.28, length(fract(UV * 30.0) - 0.5));
	if (pant || shoe) mark = 0.0;
	vec3 dye = mix(pow(COLOR.rgb, vec3(2.2)), trim, mark);
	float detail = 1.0 + weave * (pant ? 0.14 : 0.08) + (noise(UV * 180.0) - 0.5) * 0.14;
	ALBEDO = mix(c, dye * (0.2 + shade * 1.15) * detail, on);
	NORMAL_MAP = texture(bump, UV).rgb;
	NORMAL_MAP_DEPTH = 1.6;
	ROUGHNESS = mix(0.7, shoe ? 0.28 : (pant ? 0.88 : 0.62), on);
	SPECULAR = shoe ? 0.6 : 0.35;
	METALLIC = 0.35 * lux * mark * on;
	float sweep = pow(max(0.0, sin(UV.y * 9.0 - TIME * 1.8)), 24.0);
	EMISSION = (trim * mark * 0.3 + trim * sweep * 0.25) * lux * on;
	RIM = (0.3 + 0.35 * lux) * on;
	RIM_TINT = 0.8;
}"""
const CAPE := """shader_type spatial;
render_mode cull_disabled;
uniform vec3 tone : source_color;
uniform vec3 trim : source_color;
void vertex() { VERTEX.z += sin(TIME * 3.0 + UV.y * 5.0 + UV.x * 4.0) * 0.045 * UV.y; }
void fragment() {
	float inside = step(UV.y, 0.94) * step(0.04, UV.x) * step(UV.x, 0.96);
	ALBEDO = mix(trim, tone, inside) * (0.85 + 0.15 * sin(UV.x * 18.85));
	ROUGHNESS = 0.7;
	RIM = 0.4;
}"""
const PATTERN := {"shola": 1, "himraj": 3, "ninja": 2, "sher": 3, "pari": 3}
var av
var person: Node3D
var items := []

func _init(a, p: Node3D) -> void:
	av = a
	person = p

func _ready() -> void:
	var b: Array = preload("res://scripts/bundles.gd").FULL[av.bundle]
	paint([Color(b[1]), Color(Color(b[2]), 0.66), Color(Color(b[3]), 0.33)])
	var glow := Color(b[4])
	var dark := Color(b[2]).darkened(0.35)
	var parts: Array = b[5]
	if "mask" in parts: add(band(0.106, 0.085, 2.4, 0.026), dark, 0.0, "Head", Vector3(0, 0.035, -0.01), Vector3.ONE, Vector3.ZERO, 0.0)
	if "visor" in parts: add(band(0.119, 0.03, 2.3), glow, 1.2, "Head", Vector3(0, 0.105, -0.01))
	if "belt" in parts:
		add(band(0.15, 0.055, TAU), dark, 0.0, "Pelvis", Vector3(0, 0.07, 0), Vector3(1.05, 1.0, 0.76), Vector3.ZERO, 0.1)
		add(box(Vector3(0.062, 0.046, 0.016)), glow, 0.15, "Pelvis", Vector3(0, 0.07, -0.118))
	if "cape" in parts:
		var cape := add(cape_mesh(), glow, 0.0, "Spine1", Vector3(0, 0.14, 0.14))
		var cloth := ShaderMaterial.new()
		cloth.shader = Shader.new()
		cloth.shader.code = CAPE
		cloth.set_shader_parameter("tone", Color(b[2]))
		cloth.set_shader_parameter("trim", glow)
		cape.material_override = cloth
	if "crown" in parts:
		add(band(0.095, 0.028, TAU), glow, 0.2, "Head", Vector3(0, 0.21, 0))
		for i in 5:
			var a := TAU * i / 5.0
			add(cone(0.015, 0.055), glow, 0.3, "Head", Vector3(cos(a) * 0.093, 0.25, sin(a) * 0.093))
	if "cap" in parts:
		add(dome(0.108), Color(b[1]), 0.0, "Head", Vector3(0, 0.135, 0.0), Vector3(1.0, 0.85, 1.1), Vector3.ZERO, 0.0)
		add(box(Vector3(0.11, 0.012, 0.08)), dark, 0.0, "Head", Vector3(0, 0.14, -0.135), Vector3.ONE, Vector3.ZERO, 0.0)
	for side in [-1.0, 1.0]:
		var s := "R " if side > 0.0 else "L "
		if "pads" in parts:
			var tilt := Vector3(0, 0, -side * 0.45)
			add(dome(0.094), glow, 0.15, s + "UpperArm", Vector3(side * 0.015, 0.015, 0), Vector3(1.1, 0.75, 1.15), tilt)
			add(dome(0.084), dark, 0.0, s + "UpperArm", Vector3(side * 0.02, 0.038, 0), Vector3(1.1, 0.8, 1.15), tilt)
		if "soles" in parts: add(pill(0.058, 0.27), glow, 0.7, s + "Foot", Vector3(0, -0.072, -0.055), Vector3(1.0, 1.0, 0.22), Vector3(PI / 2.0, 0, 0))

func paint(tones: Array) -> void:
	var shader := Shader.new()
	shader.code = CLOTH
	for mi in person.find_children("*", "MeshInstance3D", true, false):
		if not mi.skin: continue
		var mesh := ArrayMesh.new()
		var mats := []
		for i in mi.mesh.get_surface_count():
			var arrays: Array = mi.mesh.surface_get_arrays(i)
			var source: Material = mi.mesh.surface_get_material(i)
			var label: String = source.resource_name.to_lower()
			var mat: Material = mi.get_surface_override_material(i)
			if not "opacity" in label and not "head" in label:
				var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
				var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
				var per: int = bones.size() / verts.size()
				var colors := PackedColorArray()
				colors.resize(verts.size())
				for v in verts.size():
					var best := 0
					for k in per:
						if weights[v * per + k] > weights[v * per + best]: best = k
					var bind: int = bones[v * per + best]
					var bone: String = mi.skin.get_bind_name(bind)
					if bone == "": bone = av.target.get_bone_name(mi.skin.get_bind_bone(bind))
					var c := Color(0, 0, 0, 0)
					if "Foot" in bone or "Toe" in bone: c = tones[2]
					elif "Thigh" in bone or "Calf" in bone or "Pelvis" in bone: c = tones[1]
					elif "Spine" in bone or "Clavicle" in bone or "Arm" in bone or "Forearm" in bone: c = tones[0]
					colors[v] = c
				arrays[Mesh.ARRAY_COLOR] = colors
				var cloth := ShaderMaterial.new()
				cloth.shader = shader
				cloth.set_shader_parameter("tex", mat.get("albedo_texture"))
				if mat.get("normal_enabled"): cloth.set_shader_parameter("bump", mat.get("normal_texture"))
				cloth.set_shader_parameter("trim", Color(preload("res://scripts/bundles.gd").FULL[av.bundle][4]))
				var info: Array = preload("res://scripts/bundles.gd").FULL[av.bundle]
				cloth.set_shader_parameter("pattern", info[6] if info.size() > 6 else PATTERN.get(av.bundle, 0))
				cloth.set_shader_parameter("lux", clampf((info[7] - 300) / 500.0, 0.0, 1.0) if info.size() > 7 else 0.8)
				mat = cloth
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, mi.mesh.surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			mesh.surface_set_material(i, source)
			mats.append(mat)
		mi.mesh = mesh
		for i in mats.size(): mi.set_surface_override_material(i, mats[i])

func box(size: Vector3) -> Mesh:
	var m := BoxMesh.new()
	m.size = size
	return m

func dome(r: float) -> Mesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r
	m.is_hemisphere = true
	return m

func pill(r: float, h: float) -> Mesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	return m

func cone(r: float, h: float) -> Mesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = r
	m.height = h
	return m

const QUAD := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]

# ghoomti hui patti (mask, visor, belt, taj); beech saamne
func band(radius: float, height: float, arc: float, taper := 0.0) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 20:
		for q in QUAD:
			var a: float = ((i + q.x) / 20.0 - 0.5) * arc
			var r: float = radius - (1.0 - q.y) * taper
			st.add_vertex(Vector3(sin(a) * r, (q.y - 0.5) * height, -cos(a) * r))
	st.generate_normals()
	return st.commit()

func cape_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in 10:
		for x in 12:
			for q in QUAD:
				var u: float = (x + q.x) / 12.0
				var v: float = (y + q.y) / 10.0
				st.set_uv(Vector2(u, v))
				var fold := sin(u * TAU * 3.0) * 0.025 * (0.3 + v)
				st.add_vertex(Vector3((u - 0.5) * (0.32 + v * 0.22), -v * 0.9, fold + v * 0.14 - (u - 0.5) * (u - 0.5) * 0.2))
	st.generate_normals()
	return st.commit()

func add(mesh: Mesh, tone: Color, glow: float, bone: String, at: Vector3, stretch := Vector3.ONE, tilt := Vector3.ZERO, metal := 0.7) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tone
	mat.metallic = metal
	mat.roughness = 0.3 if metal > 0.5 else 0.75
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.emission_enabled = glow > 0.0
	mat.emission = tone
	mat.emission_energy_multiplier = glow
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.top_level = true
	add_child(node)
	items.append([node, av.target.find_bone("Bip01 " + bone), at, Basis.from_euler(tilt) * Basis.from_scale(stretch)])
	return node

func _process(_delta: float) -> void:
	var turn: Basis = av.global_basis.orthonormalized()
	var bones: Skeleton3D = av.target
	for it in items:
		if it[1] < 0: continue
		it[0].visible = av.is_visible_in_tree()
		var pos: Vector3 = bones.global_transform * bones.get_bone_global_pose(it[1]).origin
		it[0].global_transform = Transform3D(turn * it[3], pos + turn * it[2])
