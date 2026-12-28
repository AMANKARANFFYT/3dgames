extends Node3D
# BR Island: pahad, jungle, khula maidan, gaon, vending machine
const ORIGIN := Vector3(600, 0, 0)
# [x, z, unchai, phailav] - dhalan 40 degree se kam, taaki har jagah chadh sako
const HILLS := [[-45.0, -45.0, 14.0, 19.0], [48.0, -38.0, 11.0, 17.0], [38.0, 48.0, 8.0, 15.0], [-8.0, -62.0, 7.0, 13.0]]
const PLACES := [["NAGAR", 34.0, 7.0], ["BANDARGAH", -50.0, -12.0], ["KHET GAON", -31.0, 50.0], ["STATION", 31.0, -62.0], ["PAHADI", -45.0, -45.0], ["JUNGLE", -55.0, 58.0], ["LAL QILA", -45.0, 22.0], ["BHARAT DWAR", 24.0, 58.0], ["SAFED MAHAL", 60.0, 50.0]]
const MARKS := [[-45.0, 22.0], [24.0, 58.0], [60.0, 50.0]]
const HOUSES := [[18.0, -8.0], [34.0, -6.0], [20.0, 20.0], [36.0, 18.0], [52.0, 8.0], [-56.0, -16.0], [-43.0, -18.0], [-50.0, -1.0],
	[-38.0, 44.0], [-24.0, 50.0], [-36.0, 60.0], [24.0, -62.0], [38.0, -62.0], [56.0, 24.0], [46.0, -10.0]]
# kachche raaste [x1, z1, x2, z2]
const ROADS := [[0.0, -12.0, -50.0, -10.0], [0.0, 46.0, -31.0, 52.0], [0.0, -54.0, 31.0, -56.0], [34.0, 6.0, 31.0, -56.0]]

static func road(x: float, z: float) -> bool:
	if absf(x) < 3.0 or absf(z - 6.0) < 3.0: return true
	var p := Vector2(x, z)
	for s in ROADS:
		if Geometry2D.get_closest_point_to_segment(p, Vector2(s[0], s[1]), Vector2(s[2], s[3])).distance_to(p) < 2.6: return true
	return false

# nadi se doori
static func river(x: float, z: float) -> float:
	return absf(x + 14.0 - 5.0 * sin(z * 0.07)) if z > -40.0 else 99.0

var spots: Array = []  # vending machine ki jagah

static func height(x: float, z: float) -> float:
	var y := 0.0
	for h in HILLS:
		y += h[2] * exp(-Vector2(x - ORIGIN.x - h[0], z - h[1]).length_squared() / (h[3] * h[3]))
	if not road(x - ORIGIN.x, z): y -= 1.1 * (1.0 - smoothstep(3.0, 6.0, river(x - ORIGIN.x, z)))
	return y

const LAND := """
shader_type spatial;
render_mode cull_disabled;
varying vec3 wp;
varying vec3 wn;
float h(vec2 p){ return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 p){
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void vertex(){
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
void fragment(){
	float big = n(wp.xz * 0.08);
	float fine = n(wp.xz * 1.3);
	vec3 c = COLOR.rgb * (0.72 + 0.34 * big + 0.22 * fine);
	float steep = smoothstep(0.12, 0.35, 1.0 - abs(normalize(wn).y));
	c = mix(c, vec3(0.34, 0.31, 0.28) * (0.7 + 0.6 * fine), steep * (1.0 - step(11.0, wp.y)));
	vec2 d = abs(wp.xz - vec2(600.0, 0.0));
	float shore = smoothstep(72.0, 78.0, max(d.x, d.y) + big * 4.0);
	c = mix(c, vec3(0.78, 0.68, 0.46) * (0.88 + 0.2 * fine), shore);
	ALBEDO = c;
	ROUGHNESS = 0.92;
}
"""
const SEA := """
shader_type spatial;
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	vec2 p = wp.xz;
	float a = sin(p.x * 0.35 + TIME * 1.1) + sin((p.x + p.y) * 0.22 - TIME * 0.8);
	float b = sin(p.y * 0.41 + TIME * 0.9) + sin((p.y - p.x) * 0.57 + TIME * 1.4);
	NORMAL = normalize((VIEW_MATRIX * vec4(a * 0.07, 1.0, b * 0.07, 0.0)).xyz);
	vec2 d = abs(p - vec2(600.0, 0.0));
	float edge = max(d.x, d.y);
	vec3 c = mix(vec3(0.10, 0.62, 0.66), vec3(0.02, 0.20, 0.40), smoothstep(82.0, 125.0, edge));
	float foam = step(80.0, edge) * (1.0 - smoothstep(82.0, 87.0, edge)) * step(0.3, sin(edge * 2.2 - TIME * 2.0));
	ALBEDO = mix(c, vec3(0.92), foam);
	ROUGHNESS = 0.12;
	METALLIC = 0.25;
}
"""

func shaded(code: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	return m

# Satellite jaisa naksha (-84 se 84 meter)
static var chart_cache: ImageTexture

static func chart() -> ImageTexture:
	if chart_cache: return chart_cache
	var noise := FastNoiseLite.new()
	noise.frequency = 0.05
	var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
	for ix in 256:
		for iz in 256:
			var x := ix / 256.0 * 168.0 - 84.0
			var z := iz / 256.0 * 168.0 - 84.0
			var y := height(ORIGIN.x + x, z)
			var c := Color(0.25, 0.42, 0.18)
			if x < -18.0 and z > -30.0: c = Color(0.15, 0.30, 0.13)
			if y > 3.0: c = c.lerp(Color(0.50, 0.43, 0.33), clampf((y - 3.0) / 4.0, 0.0, 1.0))
			if y > 11.0: c = Color(0.9, 0.92, 0.95)
			if river(x, z) < 7.0: c = Color(0.70, 0.62, 0.44)
			if river(x, z) < 4.5: c = Color(0.10, 0.45, 0.55)
			if road(x, z): c = Color(0.66, 0.57, 0.40)
			for h in HOUSES:
				if absf(x - h[0]) < 4.0 and absf(z - h[1]) < 3.5: c = Color(0.72, 0.29, 0.22)
			if maxf(absf(x), absf(z)) > 76.0: c = Color(0.80, 0.71, 0.49)
			for m in MARKS:
				if absf(x - m[0]) < 10.0 and absf(z - m[1]) < 5.0: c = Color(0.9, 0.75, 0.5)
			var light := clampf((y - height(ORIGIN.x + x - 2.0, z - 2.0)) * 0.22, -0.3, 0.3)
			var k := 1.0 + light + noise.get_noise_2d(ix, iz) * 0.28
			img.set_pixel(ix, iz, Color(c.r * k, c.g * k, c.b * k))
	chart_cache = ImageTexture.create_from_image(img)
	return chart_cache

static func near_house(x: float, z: float) -> bool:
	for h in HOUSES:
		if absf(x - h[0]) < 6.0 and absf(z - h[1]) < 5.5: return true
	for m in MARKS:
		if absf(x - m[0]) < 12.0 and absf(z - m[1]) < 9.0: return true
	return false

func paint(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.95
	return m

func block(at: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	var mesh := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = size
	cube.material = paint(color)
	mesh.mesh = cube
	body.add_child(shape)
	body.add_child(mesh)
	body.position = at
	add_child(body)

func ground_at(x: float, z: float) -> Vector3:
	return ORIGIN + Vector3(x, height(ORIGIN.x + x, z), z)

# Ek hi model ko kai jagah sasta draw karta hai
func model(id: String, points: Array, size: float, rng: RandomNumberGenerator) -> void:
	if points.is_empty(): return
	var source: Node3D = load("res://assets/nature/%s.glb" % id).instantiate()
	var places: Array = []
	for p in points:
		var turn := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size * rng.randf_range(0.8, 1.2))
		places.append(Transform3D(turn, p))
	for part in source.find_children("*", "MeshInstance3D", true, false):
		var local: Transform3D = part.transform
		var up: Node = part.get_parent()
		while up != source:
			local = up.transform * local
			up = up.get_parent()
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = part.mesh
		multi.instance_count = places.size()
		for i in places.size(): multi.set_instance_transform(i, places[i] * local)
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		add_child(node)
	source.free()

func shape(mesh: PrimitiveMesh, at: Vector3, color: Color) -> void:
	mesh.material = paint(color)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	add_child(node)

func box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m

func dome(at: Vector3, r: float, color: Color) -> void:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 1.3
	m.is_hemisphere = true
	shape(m, at, color)
	shape(box(Vector3(0.15, r, 0.15)), at + Vector3(0, r * 1.6, 0), Color(1.0, 0.78, 0.2))

func tower(at: Vector3, high: float, wide: float, wall: Color, top: Color) -> void:
	block(at + Vector3(0, high / 2.0, 0), Vector3(wide, high, wide), wall)
	shape(box(Vector3(wide + 0.5, 0.35, wide + 0.5)), at + Vector3(0, high, 0), Color(0.93, 0.9, 0.82))
	dome(at + Vector3(0, high + 0.15, 0), wide * 0.6, top)

func landmarks() -> void:
	var red := Color(0.66, 0.16, 0.1)
	var white := Color(0.95, 0.94, 0.9)
	var sand := Color(0.85, 0.66, 0.38)
	# Lal Qila: beech mein darwaza, chaar burj
	var p := ground_at(MARKS[0][0], MARKS[0][1])
	for side in [-1.0, 1.0]:
		block(p + Vector3(side * 6.0, 2.5, 0), Vector3(6.4, 5.0, 1.4), red)
		tower(p + Vector3(side * 3.0, 0, 0), 8.0, 2.2, red, red)
		tower(p + Vector3(side * 9.8, 0, 0), 7.0, 2.6, red, white)
	block(p + Vector3(0, 6.0, 0), Vector3(4.0, 1.6, 1.4), red)
	# Gateway
	p = ground_at(MARKS[1][0], MARKS[1][1])
	for side in [-1.0, 1.0]: block(p + Vector3(side * 3.6, 4.0, 0), Vector3(2.8, 8.0, 3.2), sand)
	block(p + Vector3(0, 9.2, 0), Vector3(10.6, 2.4, 3.6), sand)
	shape(box(Vector3(8.0, 1.0, 3.0)), p + Vector3(0, 10.9, 0), sand)
	# Safed Mahal: khula mandap, bada gumbad, chaar minar
	p = ground_at(MARKS[2][0], MARKS[2][1])
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			block(p + Vector3(x * 3.5, 2.5, z * 3.5), Vector3(1.6, 5.0, 1.6), white)
			tower(p + Vector3(x * 7.5, 0, z * 6.5), 9.0, 1.0, white, white)
	block(p + Vector3(0, 5.4, 0), Vector3(9.4, 0.8, 9.4), white)
	dome(p + Vector3(0, 5.8, 0), 3.6, white)

func _ready() -> void:
	landmarks()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ix in range(-42, 42):
		for iz in range(-42, 42):
			for c in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var p := ground_at((ix + c.x) * 2.0, (iz + c.y) * 2.0)
				var shade := 0.04 * sin(p.x * 0.31) * cos(p.z * 0.27)
				var color := Color(0.27 + shade, 0.52 + shade, 0.2)
				if p.y > 4.0: color = color.lerp(Color(0.48, 0.38, 0.27), clampf((p.y - 4.0) / 4.0, 0.0, 1.0))
				if p.y > 11.0: color = Color(0.88, 0.9, 0.93)
				if river(p.x - ORIGIN.x, p.z) < 7.0: color = Color(0.66, 0.58, 0.40)
				if road(p.x - ORIGIN.x, p.z): color = Color(0.56, 0.45, 0.31)
				p.y -= smoothstep(78.0, 84.0, maxf(absf(p.x - ORIGIN.x), absf(p.z))) * 1.2
				tool.set_color(color)
				tool.add_vertex(p)
	tool.generate_normals()
	var mesh := tool.commit()
	mesh.surface_set_material(0, shaded(LAND))
	var land := MeshInstance3D.new()
	land.mesh = mesh
	add_child(land)
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var faces := mesh.create_trimesh_shape()
	faces.backface_collision = true
	floor_shape.shape = faces
	floor_body.add_child(floor_shape)
	add_child(floor_body)
	var sea := MeshInstance3D.new()  # charon taraf paani
	var plane := PlaneMesh.new()
	plane.size = Vector2(600, 600)
	plane.material = shaded(SEA)
	sea.mesh = plane
	sea.position = ORIGIN + Vector3(0, -0.4, 0)
	add_child(sea)
	# jungle (pashchim) aur bikhre ped
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var trees: Array = []
	for i in 260:
		var x := rng.randf_range(-74.0, -18.0) if i < 200 else rng.randf_range(-74.0, 74.0)
		var z := rng.randf_range(-30.0, 72.0) if i < 200 else rng.randf_range(-74.0, 74.0)
		if road(x, z) or river(x, z) < 7.0 or near_house(x, z): continue
		var p := ground_at(x, z)
		trees.append(p)
		if i % 3 == 0: block(p + Vector3(0, 1.2, 0), Vector3(0.45, 2.4, 0.45), Color(0.33, 0.21, 0.11))
	var kinds := ["tree_default", "tree_oak", "tree_detailed", "tree_pineTallA", "tree_pineRoundA"]
	for k in kinds.size():
		var group: Array = []
		for i in range(k, trees.size(), kinds.size()): group.append(trees[i])
		model(kinds[k], group, 5.0, rng)
	# Nature Kit (Kenney, CC0): patthar, ghaas, phool, tambu
	for item in [["rock_largeA", 14, 2.2], ["rock_largeB", 14, 2.0], ["rock_tallA", 10, 2.6], ["grass_large", 450, 1.6],
			["plant_bush", 90, 2.2], ["flower_redA", 80, 1.8], ["flower_yellowA", 80, 1.8], ["log", 14, 2.5]]:
		var points: Array = []
		for i in item[1]:
			var x := rng.randf_range(-76.0, 76.0)
			var z := rng.randf_range(-76.0, 76.0)
			if not road(x, z) and river(x, z) > 5.0 and not near_house(x, z): points.append(ground_at(x, z))
		model(item[0], points, item[2], rng)
	var shore: Array = []
	for i in 28: shore.append(ground_at(rng.randf_range(-78.0, 78.0), 78.0 if i % 2 else -78.0))
	model("tree_palmTall", shore, 5.0, rng)
	model("tent_detailedOpen", [ground_at(-32.0, 24.0), ground_at(10.0, 36.0)], 4.0, rng)
	model("campfire_stones", [ground_at(-29.0, 24.0), ground_at(13.0, 36.0)], 3.0, rng)
	# gaon: darwaze wale ghar
	for place in PLACES:
		var sign := Label3D.new()
		sign.text = place[0]
		sign.position = ground_at(place[1], place[2]) + Vector3(0, 7.0, 0)
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign.pixel_size = 0.02
		sign.outline_size = 12
		add_child(sign)
	for h in HOUSES:
		var p := ground_at(h[0], h[1])
		var wall := Color.from_hsv(rng.randf(), 0.45, 0.85)
		for part in [[0.0, -3.5, 8.0, 0.3], [-4.0, 0.0, 0.3, 7.0], [4.0, 0.0, 0.3, 7.0], [-2.6, 3.5, 2.8, 0.3], [2.6, 3.5, 2.8, 0.3]]:
			block(p + Vector3(part[0], 1.4, part[1]), Vector3(part[2], 3.2, part[3]), wall)
		block(p + Vector3(0, 3.15, 0), Vector3(8.6, 0.3, 7.6), Color(0.6, 0.18, 0.14))
		var slope := PrismMesh.new()
		slope.size = Vector3(9.2, 2.4, 8.2)
		shape(slope, p + Vector3(0, 4.5, 0), Color(0.86, 0.32, 0.1) if int(h[0]) % 4 else Color(0.18, 0.45, 0.3))
	# maidan mein cover
	for i in 30:
		var p := ground_at(rng.randf_range(-14.0, 14.0), rng.randf_range(14.0, 70.0))
		block(p + Vector3(0, 0.6, 0), Vector3(1.6, 1.3, 1.2), Color(0.5, 0.52, 0.55) if i % 2 else Color(0.62, 0.42, 0.2))
	for v in [[10.0, 2.0], [-30.0, 10.0], [44.0, 14.0]]:
		var p := ground_at(v[0], v[1])
		spots.append(p)
		block(p + Vector3(0, 1.1, 0), Vector3(1.2, 2.2, 0.9), Color(0.9, 0.12, 0.3))
		var tag := Label3D.new()
		tag.text = "VENDING MACHINE"
		tag.position = p + Vector3(0, 2.7, 0)
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.pixel_size = 0.008
		add_child(tag)
