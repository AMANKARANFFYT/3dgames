extends RefCounted
# Buildings aur ped: Quaternius ke CC0 models (assets/CREDITS.txt)
const BIG = preload("res://assets/city/Building_Large_2.gltf")
const MID = preload("res://assets/city/Building_Medium_2_001.gltf")
const SMALL = preload("res://assets/city/Building_Small_1.gltf")
const PLANTS := {
	"broad_a": preload("res://assets/plants/broad_a.gltf"), "broad_b": preload("res://assets/plants/broad_b.gltf"),
	"palm": preload("res://assets/plants/palm.gltf"), "pine": preload("res://assets/plants/pine.gltf"),
	"pine_snow": preload("res://assets/plants/pine_snow.gltf"), "cactus": preload("res://assets/plants/cactus.gltf"),
	"rock": preload("res://assets/plants/rock.gltf"), "bush": preload("res://assets/plants/bush.gltf"),
	"tuft": preload("res://assets/plants/tuft.gltf")}
var plant_spots := {}
var quad_mesh := QuadMesh.new()
# Poora sheher code se banta hai. Ek material ki saari cheezein ek mesh mein jodi jaati hain (phone par tez).
var root: Node3D
var batches := {}
var mats := {}
var rng := RandomNumberGenerator.new()
var box_mesh := BoxMesh.new()
var leaf_mesh := SphereMesh.new()
var pole_mesh := CylinderMesh.new()

func build(parent: Node3D) -> void:
	root = parent
	rng.seed = 7  # sab phones par same sheher
	leaf_mesh.radial_segments = 10
	leaf_mesh.rings = 5
	leaf_mesh.radius = 0.5
	leaf_mesh.height = 1.0
	pole_mesh.radial_segments = 8
	pole_mesh.rings = 1
	pole_mesh.top_radius = 0.5
	pole_mesh.bottom_radius = 0.5
	pole_mesh.height = 1.0
	make_materials()
	parent.set_meta("bulb", mats["bulb"])
	parent.set_meta("warm", mats["warm"])
	sky()
	ground()
	for x in [-1,1]:
		for z in [-1,1]:
			var to_cross: float = 0.0 if z < 0 else PI   # sadak ki taraf munh
			var to_main: float = -x*PI/2
			if z < 0: building(SMALL, Vector3(x*17,0,z*17), to_cross)
			building(MID, Vector3(x*36,0,z*17), to_cross)
			building(BIG, Vector3(x*19,0,z*37), to_main)
			building(MID if z < 0 else SMALL, Vector3(x*39,0,z*38), to_main)
	# door ki skyline
	for i in range(-5,6):
		for side in [-1,1]:
			tower(Vector3(i*14,0,side*64), Vector3(10,rng.randf_range(14,42),9), ["brick","stone","glass"][rng.randi()%3], false)
			tower(Vector3(side*66,0,i*11), Vector3(9,rng.randf_range(10,30),9), ["brick","stone","glass"][rng.randi()%3], false)
	for s in [-1,1]:
		for d in [9,17,26,35,44]:
			for e in [-1,1]:
				tree(Vector3(s*7.6,0,e*d))
				if d > 9: tree(Vector3(e*d,0,s*7.6))
		for d in [13,30,47]:
			lamp(Vector3(s*5.6,0,d), -s, 0)
			lamp(Vector3(s*5.6,0,-d), -s, 0)
			lamp(Vector3(d,0,s*5.6), 0, -s)
			lamp(Vector3(-d,0,s*5.6), 0, -s)
	for s in [-1,1]:
		for d in [21,40]:
			bench(Vector3(s*7.7,0.07,-d), -s)
			bench(Vector3(s*7.7,0.07,d), -s)
	greenery()
	plant()
	finish()

func mat(name: String, color: Color, rough := 0.85, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if glow > 0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	mats[name] = m
	return m

func tiled(m: StandardMaterial3D, img: Image, metres: float) -> void:
	img.generate_mipmaps()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE/metres
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

# assets/tex ki photo jaisi texture + uska normal map
func surface(name: String, tex: String, metres: float, depth := 1.0) -> void:
	var m: StandardMaterial3D = mats[name]
	m.albedo_texture = load("res://assets/tex/%s.jpg" % tex)
	m.normal_enabled = true
	m.normal_texture = load("res://assets/tex/%s_n.jpg" % tex)
	m.normal_scale = depth
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE/metres
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

func grain(amount: float) -> Image:
	var img := Image.create(128,128,false,Image.FORMAT_RGB8)
	for y in 128:
		for x in 128:
			var v := 1.0-rng.randf()*amount
			img.set_pixel(x,y,Color(v,v,v))
	return img

func windows(name: String, wall: Color, glass: Color, win: Vector2i, gap: Vector2i, rough: float) -> void:
	var img := Image.create(256,256,false,Image.FORMAT_RGB8)
	var shine := Image.create(256,256,false,Image.FORMAT_RGB8)  # safed = sheesha
	var height := Image.create(256,256,false,Image.FORMAT_RGBA8)
	var noise := grain(0.12)
	noise.resize(256,256)
	for y in 256:
		for x in 256:
			img.set_pixel(x,y,wall*noise.get_pixel(x,y).r)
	shine.fill(Color.BLACK)
	height.fill(Color.WHITE)
	for y in 4:
		for x in 4:
			var r := Rect2i(x*64+gap.x, y*64+gap.y, win.x, win.y)
			img.fill_rect(r.grow(4), wall.lightened(0.35))
			img.fill_rect(r.grow(2), wall.darkened(0.55))
			height.fill_rect(r.grow(4), Color(0.6,0.6,0.6))
			var tone := rng.randf_range(-0.08,0.12)
			for row in r.size.y:
				var c := glass.lightened(maxf(0.0, 0.35*(1.0-float(row)/r.size.y)+tone))
				img.fill_rect(Rect2i(r.position.x, r.position.y+row, r.size.x, 1), c)
			if rng.randf() < 0.3:  # parda
				img.fill_rect(Rect2i(r.position, Vector2i(r.size.x, rng.randi_range(6,r.size.y/2))), Color("d9d3c4"))
			shine.fill_rect(r, Color.WHITE)
			img.fill_rect(Rect2i(r.position.x+r.size.x/2-1, r.position.y, 2, r.size.y), wall.darkened(0.55))
			img.fill_rect(Rect2i(x*64+gap.x-4, y*64+gap.y+win.y+4, win.x+8, 4), wall.lightened(0.5))
	var m := mat(name, Color.WHITE, 1.0, 1.0)
	tiled(m, img, 12.0)
	var gloss := Image.create(256,256,false,Image.FORMAT_RGB8)
	var metal := Image.create(256,256,false,Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			var g := shine.get_pixel(x,y).r > 0.5
			gloss.set_pixel(x,y,Color.WHITE*(0.08 if g else rough))
			metal.set_pixel(x,y,Color.WHITE*(0.55 if g else 0.0))
	gloss.generate_mipmaps()
	metal.generate_mipmaps()
	m.roughness_texture = ImageTexture.create_from_image(gloss)
	m.metallic_texture = ImageTexture.create_from_image(metal)
	bumps(m, height, 3.0)

func bumps(m: StandardMaterial3D, height: Image, strength: float) -> void:
	height.convert(Image.FORMAT_RGBA8)
	height.bump_map_to_normal_map(strength)
	height.generate_mipmaps()
	m.normal_enabled = true
	m.normal_texture = ImageTexture.create_from_image(height)

func make_materials() -> void:
	windows("brick", Color("a8563c"), Color("31506e"), Vector2i(30,40), Vector2i(17,12), 0.9)
	windows("stone", Color("d8cbb2"), Color("3a5d7a"), Vector2i(36,38), Vector2i(14,13), 0.85)
	windows("glass", Color("9fb0bd"), Color("2f6690"), Vector2i(56,52), Vector2i(4,6), 0.35)
	mat("road", Color("5c5a58"), 0.78)
	surface("road", "asphalt", 4.0, 0.8)
	mat("grass", Color("5f9436"), 0.95)
	surface("grass", "grass", 4.0, 0.8)
	mat("walk", Color("b4afa6"), 0.85)
	surface("walk", "paving", 2.0)
	mat("wood", Color("a86d40"), 0.65)
	surface("wood", "wood", 1.6)
	decal("winframe", "winframe.png", true)
	decal("door", "door.jpg")
	mat("white", Color("b9b6ad"), 0.7)
	mat("yellow", Color("c99a32"), 0.7)
	mat("dark", Color("24262b"), 0.6)
	mat("roof", Color("77757a"))
	mat("metal", Color("c3c8ce"), 0.3, 0.8)
	mat("tyre", Color("17171a"), 0.9)
	mat("awning0", Color("c0392b"))
	mat("awning1", Color("1d7a6d"))
	mat("awning2", Color("e0a11b"))
	mat("palm", Color("3d8a2e"), 0.7).cull_mode = BaseMaterial3D.CULL_DISABLED
	mat("concrete", Color("cfc8bd"))
	surface("concrete", "plaster", 3.0, 0.6)
	mat("warm", Color("47718f"), 0.05, 0.75)
	mat("bulb", Color("f4f1e8"), 0.15, 0.2)
	mat("tail", Color("c81e18"), 0.2, 0.3)
	mat("water", Color("21b4d6"), 0.03, 0.5)
	mat("trunk", Color("4d3524"))
	mat("leaf0", Color("47802c"))
	mat("leaf1", Color("6c9c33"))
	mat("leaf2", Color("34702f"))
	mat("leaf3", Color("9a6fd0"))
	mat("window", Color("2b4156"), 0.03, 0.85)

func add(mesh: Mesh, pos: Vector3, size: Vector3, name: String, basis := Basis()) -> void:
	if not batches.has(name):
		var st := SurfaceTool.new()
		batches[name] = st
	batches[name].append_from(mesh, 0, Transform3D(basis*Basis.from_scale(size), pos))

func box(pos: Vector3, size: Vector3, name: String) -> void:
	add(box_mesh, pos, size, name)

func solid(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	shape.shape = b
	body.add_child(shape)
	body.position = pos
	root.add_child(body)

func finish() -> void:
	for name in batches:
		var n := MeshInstance3D.new()
		n.mesh = batches[name].commit()
		n.material_override = mats[name]
		if name == "lightpool": n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(n)

func sky() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type sky;
uniform float night = 0.0;
uniform float dusk = 0.0;
uniform vec3 sky_low = vec3(0.66,0.82,0.97);
uniform vec3 sky_top = vec3(0.05,0.23,0.64);
uniform vec3 sky_floor = vec3(0.42,0.40,0.36);
uniform float cloud = 1.0;
float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 p){
	vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x), mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x), f.y);
}
float fbm(vec2 p, int steps){
	float n = 0.0; float a = 0.5;
	for (int i = 0; i < steps; i++) { n += a*noise(p); p = p*2.13 + vec2(1.7,9.2); a *= 0.5; }
	return n;
}
void sky(){
	float h = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 col = mix(sky_low, sky_top, pow(h, 0.52));
	float d = 0.0;
	if (LIGHT0_ENABLED) d = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	// sooraj ke paas aasman garam aur ujla
	col = mix(col, vec3(1.0,0.93,0.79), pow(d, 5.0) * 0.32 * (1.0 - h*0.6));
	col = mix(col, mix(sky_low, vec3(1.0), 0.4), pow(1.0 - h, 9.0) * 0.65);
	float m = 0.0;
	if (EYEDIR.y > 0.02 && cloud > 0.0) {
		vec2 uv = EYEDIR.xz / (EYEDIR.y + 0.18) * 1.5;
		float n = fbm(uv, 5);
		m = smoothstep(0.48, 0.76, n) * smoothstep(0.02, 0.2, EYEDIR.y) * cloud;
		if (m > 0.0) {
			// sooraj ki taraf wala kinara roshan, neeche ka hissa halka neela
			float lit = clamp((fbm(uv, 3) - fbm(uv + LIGHT0_DIRECTION.xz*0.22, 3))*3.5 + 0.62, 0.0, 1.0);
			vec3 puff = mix(vec3(0.63,0.70,0.83), vec3(1.06,1.02,0.95), lit);
			puff += vec3(1.0,0.82,0.55) * pow(d, 12.0) * (1.0 - smoothstep(0.55, 0.8, n)) * 0.9;
			col = mix(col, puff, m);
		}
	}
	if (EYEDIR.y < 0.0) col = mix(sky_low, sky_floor, clamp(-EYEDIR.y*6.0,0.0,1.0));
	if (LIGHT0_ENABLED && EYEDIR.y > -0.02) {
		float cover = 1.0 - m*0.72;
		col += vec3(1.0,0.84,0.55) * (pow(d, 10.0)*0.14 + pow(d, 90.0)*0.34 + pow(d, 700.0)*1.1) * cover;
		if (!AT_CUBEMAP_PASS && d > 0.9) {
			col += vec3(1.0,0.95,0.80) * smoothstep(0.99955, 0.99975, d) * 9.0 * cover;
			// kirne
			vec3 side = normalize(cross(LIGHT0_DIRECTION, vec3(0.0,1.0,0.0)));
			vec3 up = cross(side, LIGHT0_DIRECTION);
			float a = atan(dot(EYEDIR, up), dot(EYEDIR, side));
			float rays = pow(abs(sin(a*6.0 + sin(a*3.0)*1.6)), 8.0) + 0.6*pow(abs(sin(a*11.0 + 2.0)), 14.0);
			col += vec3(1.0,0.86,0.55) * rays * pow(d, 130.0) * 0.55 * cover;
		}
	}
	col = mix(col, vec3(1.0,0.48,0.30), dusk * pow(1.0 - h, 3.0));
	col = mix(col, mix(vec3(0.07,0.10,0.20), vec3(0.01,0.02,0.07), h), night);
	if (EYEDIR.y > 0.05 && night > 0.0) col += vec3(step(0.996, hash(floor(EYEDIR.xz / (EYEDIR.y + 0.4) * 190.0)))) * night * night;
	COLOR = col;
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = shader
	var s := Sky.new()
	s.sky_material = sm
	s.radiance_size = Sky.RADIANCE_SIZE_128
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color(0.72, 0.70, 0.68)
	env.ambient_light_sky_contribution = 0.55
	env.ambient_light_energy = 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 2.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.02
	env.fog_enabled = true
	env.fog_light_color = Color("a9c5e5")
	env.fog_density = 0.0018
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	root.set_meta("world_environment", we)
	root.set_meta("sky", sm)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30,-38,0)
	sun.light_color = Color("fff0d4")
	sun.light_energy = 1.65
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.0
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_max_distance = 60.0
	root.add_child(sun)
	root.set_meta("sun", sun)

func ground() -> void:
	box(Vector3(0,-0.25,0), Vector3(160,0.4,160), "grass")
	solid(Vector3(0,-0.2,0), Vector3(160,0.4,160))
	box(Vector3(0,-0.02,0), Vector3(140,0.08,10), "road")
	box(Vector3(0,-0.019,0), Vector3(10,0.08,140), "road")
	for s in [-1,1]:
		for e in [-1,1]:
			box(Vector3(s*6.6,0.0,e*37.5), Vector3(3.2,0.14,65), "walk")
			box(Vector3(e*39.1,0.001,s*6.6), Vector3(61.8,0.14,3.2), "walk")
		for i in range(2,17):
			box(Vector3(s*(i*4+1),0.03,0), Vector3(2,0.02,0.16), "yellow")
			box(Vector3(0,0.03,s*(i*4+1)), Vector3(0.16,0.02,2), "yellow")
		for i in range(-4,5):
			box(Vector3(i*1.05,0.03,s*6.6), Vector3(0.55,0.02,2.8), "white")
			box(Vector3(s*6.6,0.08,i*1.05), Vector3(2.8,0.02,0.55), "white")

func tower(p: Vector3, size: Vector3, kind: String, hit := true) -> void:
	var h: float = roundf(size.y/3.0)*3.0
	box(p+Vector3(0,1.6,0), Vector3(size.x+0.3,3.2,size.z+0.3), "dark")
	var front := 1.0 if p.z < 0 else -1.0
	for i in range(-1,2):
		box(p+Vector3(i*size.x*0.3,1.5,front*(size.z/2+0.17)), Vector3(size.x*0.24,2.2,0.05), "warm")
	box(p+Vector3(0,3.1,front*(size.z/2+0.6)), Vector3(size.x*0.95,0.15,1.0), "roof")
	box(p+Vector3(0,3.2+h/2,0), Vector3(size.x,h,size.z), kind)
	var trim := "metal" if kind == "glass" else "concrete"
	var step := 6 if kind == "glass" else 3
	for y in range(0, int(h)+1, step):
		box(p+Vector3(0,3.2+y,0), Vector3(size.x+0.3,0.16,size.z+0.3), trim)
	for x in [-1,1]:
		for z in [-1,1]:
			box(p+Vector3(x*size.x/2,3.2+h/2,z*size.z/2), Vector3(0.45,h,0.45), trim)
	if hit:
		var aw := "awning%d" % (rng.randi()%3)
		for i in range(-1,2):
			add(box_mesh, p+Vector3(i*size.x*0.3,2.85,front*(size.z/2+0.55)), Vector3(size.x*0.26,0.07,0.9), aw, Basis(Vector3.RIGHT, front*0.3))
		for i in range(-2,3):
			box(p+Vector3(i*size.x*0.15,1.5,front*(size.z/2+0.2)), Vector3(0.1,2.3,0.06), "metal")
		if kind != "glass":
			for y in range(1, int(h/3.0), 2):
				var yy := 3.2+y*3.0
				box(p+Vector3(0,yy+0.1,front*(size.z/2+0.55)), Vector3(size.x*0.5,0.14,1.0), "concrete")
				box(p+Vector3(0,yy+1.05,front*(size.z/2+1.02)), Vector3(size.x*0.5,0.07,0.07), "dark")
				for i in 9:
					box(p+Vector3((i-4)*size.x*0.06,yy+0.6,front*(size.z/2+1.02)), Vector3(0.05,0.9,0.05), "dark")
	box(p+Vector3(0,3.35+h,0), Vector3(size.x+0.5,0.35,size.z+0.5), "roof")
	box(p+Vector3(1,4.2+h,-1), Vector3(size.x*0.4,1.4,size.z*0.4), "roof")
	add(pole_mesh, p+Vector3(-size.x*0.25,4.3+h,size.z*0.2), Vector3(1.8,1.6,1.8), "metal")
	solid(p+Vector3(0,(h+3.4)/2,0), Vector3(size.x+0.3,h+3.4,size.z+0.3))

func first_mesh(scene: PackedScene) -> Array:
	var n := scene.instantiate()
	var mi: MeshInstance3D = n.find_children("*","MeshInstance3D",true,false)[0]
	var mesh := mi.mesh
	n.free()
	return [mesh]

func building(scene: PackedScene, center: Vector3, angle: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = first_mesh(scene)[0]
	var box3 := mi.mesh.get_aabb()
	var b := Basis(Vector3.UP, angle)
	var mid := box3.get_center()
	mid.y = 0
	mi.transform = Transform3D(b, center - b*mid)
	root.add_child(mi)
	var size := (b*box3.size).abs()
	solid(center+Vector3(0,size.y/2,0), size)

func tree(p: Vector3) -> void:
	var k := rng.randi()%2
	var size := rng.randf_range(0.6,0.8)
	put(["broad_a","broad_b"][k], p, size, rng.randf()*TAU)

func put(id: String, p: Vector3, size: float, turn: float) -> void:
	if not plant_spots.has(id): plant_spots[id] = []
	plant_spots[id].append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE*size), p))

# footpath ke paas jhaadiyan aur maidan mein ghaas
func greenery() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 23
	for s in [-1,1]:
		for d in [13.0,21.5,30.5,39.5]:
			for e in [-1,1]:
				put("bush", Vector3(s*9.3,0,e*d), r.randf_range(0.7,1.0), r.randf()*TAU)
				put("bush", Vector3(e*d,0,s*9.3), r.randf_range(0.7,1.0), r.randf()*TAU)
	for i in 700:
		var p := Vector3(r.randf_range(-55,55), 0, r.randf_range(-55,55))
		if absf(p.x) < 9.5 or absf(p.z) < 9.5 or (absf(p.x) < 25 and p.z > 9 and p.z < 24): continue
		put("tuft", p, r.randf_range(0.7,1.2), r.randf()*TAU)

# khidki/darwaza: ek seedhi tasveer deewar par
func pane(p: Vector3, wide: float, high: float, turn: float, name: String) -> void:
	add(quad_mesh, p, Vector3(wide, high, 1), name, Basis(Vector3.UP, turn))

func decal(name: String, tex: String, cut := false) -> void:
	var m := mat(name, Color.WHITE, 0.7)
	m.albedo_texture = load("res://assets/tex/%s" % tex)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if cut: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR

func plant() -> void:
	for id in plant_spots:
		var spots: Array = plant_spots[id]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = first_mesh(PLANTS[id])[0]
		mm.instance_count = spots.size()
		for i in spots.size():
			mm.set_instance_transform(i, spots[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		if id == "tuft": node.set_meta("detail", true)  # halke graphics mein chhupi
		root.add_child(node)

func lamp(p: Vector3, dx: int, dz: int) -> void:
	var dir := Vector3(dx,0,dz)
	add(pole_mesh, p+Vector3(0,2.3,0), Vector3(0.14,4.6,0.14), "dark")
	box(p+Vector3(0,4.6,0)+dir*0.5, Vector3(0.1+abs(dx)*1.0,0.1,0.1+abs(dz)*1.0), "dark")
	add(leaf_mesh, p+Vector3(0,4.45,0)+dir*1.0, Vector3(0.45,0.3,0.45), "bulb")

func bench(p: Vector3, face: float) -> void:
	box(p+Vector3(0,0.55,0), Vector3(0.55,0.08,1.8), "wood")
	box(p+Vector3(-face*0.26,0.95,0), Vector3(0.08,0.45,1.8), "wood")
	for z in [-0.75,0.75]:
		box(p+Vector3(0,0.3,z), Vector3(0.5,0.45,0.08), "dark")
