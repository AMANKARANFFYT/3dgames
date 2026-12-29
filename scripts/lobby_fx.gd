extends Node3D
# Lobby ka barfila tyohaar: aurora aasman, jami jheel, ped, tohfe, jhaalar, girti barf, udne wala dost
var pet: Node3D
var clock := 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 7
	sky()
	ice()
	# pahad peeche
	for i in 11:
		var x := -26.0 + i * 5.2 + rng.randf_range(-1.5, 1.5)
		var h := rng.randf_range(3.0, 6.5)
		var z := rng.randf_range(19.0, 23.0)
		cone(Vector3(x, h / 2.0, z), h * 0.8, h, flat(Color("46639e")))
		cone(Vector3(x, h * 0.82, z - 0.05), h * 0.29, h * 0.37, flat(Color("dce9ff")))
	# kinare barf aur ped
	for side in [-1.0, 1.0]:
		for i in 7:
			var at := Vector3(side * rng.randf_range(4.6, 9.5), 0, 1.5 + i * 2.0)
			drift(at, rng.randf_range(1.0, 2.2))
			pine(at + Vector3(side * 0.3, 0, 0.4), rng.randf_range(0.7, 1.35))
	for item in [[3.6, 2.8, "d9304f"], [4.2, 2.3, "1f9d63"], [3.9, 3.6, "e8a317"], [-3.7, 3.0, "2f6bff"], [-4.4, 2.5, "d9304f"], [-3.5, 4.0, "8b4dff"]]:
		gift(Vector3(item[0], 0, item[1]), rng.randf_range(0.4, 0.65), Color(item[2]))
	tower(Vector3(0, 0, 15.0))
	lights(Vector3(-6.0, 3.6, 7.0), Vector3(6.0, 3.6, 7.0))
	snow()
	make_pet()

func flat(color: Color, energy := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color * energy
	m.disable_fog = true
	return m

func add(mesh: Mesh, m: Material, at: Vector3, parent: Node3D = self) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.position = at
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

func cone(at: Vector3, radius: float, high: float, m: Material, top := 0.0) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = radius
	c.top_radius = top
	c.height = high
	c.radial_segments = 9
	c.rings = 1
	return add(c, m, at)

func ball(at: Vector3, radius: float, m: Material, parent: Node3D = self, squash := 1.0) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0 * squash
	s.radial_segments = 16
	s.rings = 8
	return add(s, m, at, parent)

func shaded(code: String) -> ShaderMaterial:
	var s := Shader.new()
	s.code = code
	var m := ShaderMaterial.new()
	m.shader = s
	return m

func sky() -> void:
	var dome := SphereMesh.new()
	dome.radius = 34.0
	dome.height = 68.0
	add(dome, shaded("""
shader_type spatial;
render_mode unshaded, cull_front, fog_disabled;
varying vec3 at;
float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex(){ at = VERTEX; }
void fragment(){
	vec3 d = normalize(at);
	float h = clamp(d.y, 0.0, 1.0);
	vec3 col = mix(vec3(0.62,0.60,0.86), vec3(0.12,0.30,0.64), smoothstep(0.0, 0.16, h));
	col = mix(col, vec3(0.02,0.05,0.18), smoothstep(0.16, 0.55, h));
	float a = atan(d.x, d.z);
	float wave = 0.24 + 0.05 * sin(a * 5.0 + TIME * 0.25) + 0.025 * sin(a * 13.0 - TIME * 0.4);
	float band = exp(-pow((d.y - wave) * 16.0, 2.0));
	col += vec3(0.05,0.75,0.60) * band * (0.55 + 0.45 * sin(a * 23.0 + TIME * 0.7)) * 0.55;
	vec2 cell = floor(vec2(a * 120.0, d.y * 240.0));
	col += vec3(step(0.993, hash(cell)) * smoothstep(0.12, 0.3, h));
	col += vec3(1.0,0.96,0.88) * smoothstep(0.9992, 0.9996, dot(d, normalize(vec3(-0.36, 0.3, 1.0))));
	ALBEDO = col;
}
"""), Vector3.ZERO)

func ice() -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = 30.0
	disc.bottom_radius = 30.0
	disc.height = 0.2
	disc.radial_segments = 48
	add(disc, shaded("""
shader_type spatial;
render_mode unshaded, fog_disabled;
varying vec3 at;
vec2 hash(vec2 p){ return fract(sin(vec2(dot(p, vec2(127.1,311.7)), dot(p, vec2(269.5,183.3)))) * 43758.5453); }
void vertex(){ at = VERTEX; }
void fragment(){
	vec2 p = at.xz * 0.8, g = floor(p);
	float a = 8.0, b = 8.0;
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) {
		vec2 c = g + vec2(float(x), float(y));
		float d = distance(p, c + hash(c));
		if (d < a) { b = a; a = d; } else if (d < b) b = d;
	}
	float r = length(at.xz);
	vec3 col = mix(vec3(0.10,0.45,0.72), vec3(0.02,0.14,0.34), smoothstep(0.0, 9.0, r));
	col += vec3(0.45,0.80,0.95) * smoothstep(0.035, 0.0, b - a) * 0.5 * (1.0 - smoothstep(4.0, 16.0, r));
	col += vec3(1.0,0.78,0.35) * smoothstep(0.03, 0.0, abs(r - 1.05));
	col += vec3(0.4,0.9,1.0) * smoothstep(0.25, 0.0, abs(r - 1.05)) * 0.25;
	col *= mix(0.55, 1.0, smoothstep(0.15, 0.75, length(at.xz * vec2(1.6, 2.6))));
	ALBEDO = mix(col, vec3(0.62,0.60,0.86), smoothstep(14.0, 29.0, r));
}
"""), Vector3(0, -0.12, 0))

func drift(at: Vector3, size: float) -> void:
	ball(at, size, flat(Color("b9cdf0")), self, 0.3)
	ball(at + Vector3(0.1, size * 0.1, -0.1), size * 0.7, flat(Color("e4eeff")), self, 0.32)

func pine(at: Vector3, s: float) -> void:
	cone(at + Vector3(0, 0.3 * s, 0), 0.16 * s, 0.6 * s, flat(Color("3a2a26")), 0.14 * s)
	for i in 4:
		var y := (0.9 + i * 0.6) * s
		var r := (1.15 - i * 0.22) * s
		cone(at + Vector3(0, y, 0), r, 0.9 * s, flat(Color("14504f").lightened(i * 0.05)))
		cone(at + Vector3(0, y + 0.22 * s, 0), r * 0.55, 0.47 * s, flat(Color("dbeaff")))
	for i in 9:
		var a := rng.randf() * TAU
		var y := rng.randf_range(0.7, 2.3)
		var r := (1.05 - y * 0.36) * s
		ball(at + Vector3(cos(a) * r, y * s, sin(a) * r), 0.045 * s, flat([Color("ffd34d"), Color("ff5c6c"), Color("66e0ff")][i % 3], 1.5))

func gift(at: Vector3, s: float, color: Color) -> void:
	var holder := Node3D.new()
	holder.position = at
	holder.rotation.y = rng.randf_range(-0.6, 0.6)
	add_child(holder)
	var gold := flat(Color("ffd66b"))
	for item in [[Vector3.ONE, flat(color), 0.0], [Vector3(1.04, 1.02, 0.18), gold, 0.0], [Vector3(0.18, 1.02, 1.04), gold.duplicate(), 0.0]]:
		var b := BoxMesh.new()
		b.size = item[0] * s
		add(b, item[1], Vector3(0, s / 2.0, 0), holder)
	for x in [-0.14, 0.14]:
		ball(Vector3(x * s, s * 1.08, 0), 0.14 * s, gold, holder, 0.6)

func tower(at: Vector3) -> void:
	# barf ka mahal: chamakte burj
	for item in [[0.0, 6.5, 1.1], [-1.9, 4.4, 0.8], [1.9, 4.4, 0.8], [-3.4, 3.0, 0.6], [3.4, 3.0, 0.6]]:
		var x: float = item[0]
		var h: float = item[1]
		var r: float = item[2]
		cone(at + Vector3(x, h * 0.35, 0), r, h * 0.7, flat(Color("7fa6de")), r * 0.7)
		cone(at + Vector3(x, h * 0.7 + r * 0.8, 0), r, r * 2.2, flat(Color("c9e4ff")))
		for k in int(h / 1.3):
			var b := BoxMesh.new()
			b.size = Vector3(0.16, 0.4, 0.05)
			add(b, flat(Color("ffdf8a"), 1.3), at + Vector3(x, 0.8 + k * 1.0, -r))

func lights(from: Vector3, to: Vector3) -> void:
	for i in 34:
		var t := i / 33.0
		var at := from.lerp(to, t) - Vector3(0, sin(t * PI) * 0.7, 0)
		ball(at, 0.045, flat([Color("ffd34d"), Color("ff7ab0"), Color("7ae7ff")][i % 3], 1.6))

func snow() -> void:
	var flakes := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.035)
	var m := flat(Color(1, 1, 1, 0.85))
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m
	flakes.mesh = q
	flakes.amount = 220
	flakes.lifetime = 9.0
	flakes.preprocess = 9.0
	flakes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flakes.emission_box_extents = Vector3(8, 0.2, 6)
	flakes.position = Vector3(0, 5.0, 2.0)
	flakes.direction = Vector3(0.2, -1, 0)
	flakes.spread = 12.0
	flakes.gravity = Vector3.ZERO
	flakes.initial_velocity_min = 0.45
	flakes.initial_velocity_max = 0.8
	add_child(flakes)

# udne wala robot ullu: IG ARENA ka apna dost
func make_pet() -> void:
	pet = Node3D.new()
	add_child(pet)
	var body := flat(Color("eef4ff"))
	var dark := flat(Color("17213f"))
	var glow := flat(Color("52f2ff"), 1.4)
	var gold := flat(Color("ffc83d"))
	ball(Vector3.ZERO, 0.22, body, pet, 1.1)
	ball(Vector3(0, 0.04, -0.13), 0.15, dark, pet, 0.75)
	for s in [-1.0, 1.0]:
		ball(Vector3(s * 0.06, 0.05, -0.27), 0.032, glow, pet)
		var ear := cone(Vector3.ZERO, 0.06, 0.16, gold)
		ear.reparent(pet, false)
		ear.position = Vector3(s * 0.13, 0.25, 0)
		ear.rotation.z = -s * 0.45
		var wing := BoxMesh.new()
		wing.size = Vector3(0.24, 0.035, 0.14)
		var w := add(wing, gold, Vector3(s * 0.31, 0, 0), pet)
		w.name = "L" if s < 0 else "R"
	var halo := TorusMesh.new()
	halo.inner_radius = 0.13
	halo.outer_radius = 0.16
	add(halo, glow, Vector3(0, -0.34, 0), pet)

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	clock += delta
	pet.position = Vector3(-0.95, 1.0 + sin(clock * 2.0) * 0.08, -0.2)
	pet.rotation.y = sin(clock * 0.7) * 0.3 - 0.15
	for s in [["L", -1.0], ["R", 1.0]]:
		pet.get_node(s[0]).rotation.z = s[1] * sin(clock * 9.0) * 0.45
