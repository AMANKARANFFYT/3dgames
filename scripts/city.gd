extends RefCounted
# Buildings aur ped: Quaternius ke CC0 models (assets/CREDITS.txt)
const BIG = preload("res://assets/city/Building_Large_2.gltf")
const MID = preload("res://assets/city/Building_Medium_2_001.gltf")
const SMALL = preload("res://assets/city/Building_Small_1.gltf")
const TREES = [preload("res://assets/tree/CommonTree_1.gltf"), preload("res://assets/tree/CommonTree_3.gltf")]
var tree_spots := [[],[]]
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
	sky()
	ground()
	for x in [-1,1]:
		for z in [-1,1]:
			var to_cross: float = 0.0 if z < 0 else PI   # sadak ki taraf munh
			var to_main: float = -x*PI/2
			building(SMALL, Vector3(x*17,0,z*17), to_cross)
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
	car(Vector3(3.6,0,-14), false, Color("b3202c"))
	car(Vector3(-3.6,0,-27), false, Color("e9e9ec"))
	car(Vector3(3.6,0,22), false, Color("1f4f9c"))
	car(Vector3(-21,0,3.6), true, Color("17181c"))
	car(Vector3(29,0,-3.6), true, Color("d99a12"))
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
	tiled(mat("road", Color("34383f"), 0.94), grain(0.35), 4.0)
	bumps(mats["road"], grain(0.6), 1.5)
	tiled(mat("grass", Color("5f9436")), grain(0.5), 5.0)
	var tiles := grain(0.14)
	var seam := Image.create(128,128,false,Image.FORMAT_RGBA8)
	seam.fill(Color.WHITE)
	for i in 128:
		for j in [0,1,64,65]:
			tiles.set_pixel(i,j,Color(0.65,0.65,0.65))
			tiles.set_pixel(j,i,Color(0.65,0.65,0.65))
			seam.set_pixel(i,j,Color.BLACK)
			seam.set_pixel(j,i,Color.BLACK)
	tiled(mat("walk", Color("aaa69f"), 0.88), tiles, 2.0)
	bumps(mats["walk"], seam, 2.0)
	var planks := grain(0.22)
	for i in 128:
		for j in range(0,128,16):
			planks.set_pixel(j,i,Color(0.45,0.45,0.45))
	tiled(mat("wood", Color("a86d40"), 0.6), planks, 1.6)
	mat("white", Color("d6d2c8"))
	mat("yellow", Color("e3b341"))
	mat("dark", Color("24262b"), 0.6)
	mat("roof", Color("77757a"))
	mat("metal", Color("c3c8ce"), 0.3, 0.8)
	mat("tyre", Color("17171a"), 0.9)
	mat("awning0", Color("c0392b"))
	mat("awning1", Color("1d7a6d"))
	mat("awning2", Color("e0a11b"))
	mat("palm", Color("3d8a2e"), 0.7).cull_mode = BaseMaterial3D.CULL_DISABLED
	mat("concrete", Color("cfc8bd"))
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
float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 p){
	vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x), mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x), f.y);
}
void sky(){
	float h = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 col = mix(vec3(0.68,0.82,0.96), vec3(0.10,0.30,0.68), pow(h, 0.55));
	if (EYEDIR.y > 0.02) {
		vec2 uv = EYEDIR.xz / (EYEDIR.y + 0.18) * 1.6;
		float n = 0.0; float a = 0.5;
		for (int i = 0; i < 5; i++) { n += a*noise(uv); uv *= 2.1; a *= 0.5; }
		col = mix(col, vec3(1.0), smoothstep(0.48, 0.78, n) * smoothstep(0.02, 0.2, EYEDIR.y));
	}
	if (EYEDIR.y < 0.0) col = mix(vec3(0.72,0.85,0.96), vec3(0.42,0.40,0.36), clamp(-EYEDIR.y*6.0,0.0,1.0));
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
	env.ambient_light_energy = 0.78
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 2.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.12
	env.fog_enabled = true
	env.fog_light_color = Color("a9c5e5")
	env.fog_density = 0.0018
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	root.set_meta("world_environment", we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,-35,0)
	sun.light_color = Color("fff1d8")
	sun.light_energy = 1.15
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.0
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 55.0
	root.add_child(sun)
	root.set_meta("sun", sun)

func ground() -> void:
	box(Vector3(0,-0.25,0), Vector3(160,0.4,160), "grass")
	solid(Vector3(0,-0.2,0), Vector3(100,0.4,100))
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
	if hit: solid(p+Vector3(0,(h+3.4)/2,0), Vector3(size.x+0.3,h+3.4,size.z+0.3))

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
	tree_spots[k].append(Transform3D(Basis(Vector3.UP, rng.randf()*TAU).scaled(Vector3.ONE*size), p))

func plant() -> void:
	for k in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = first_mesh(TREES[k])[0]
		for i in mm.mesh.get_surface_count():
			var m := mm.mesh.surface_get_material(i) as BaseMaterial3D
			if m and "Leaves" in m.resource_name:
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mm.instance_count = tree_spots[k].size()
		for i in tree_spots[k].size():
			mm.set_instance_transform(i, tree_spots[k][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		root.add_child(node)

func lamp(p: Vector3, dx: int, dz: int) -> void:
	var dir := Vector3(dx,0,dz)
	add(pole_mesh, p+Vector3(0,2.3,0), Vector3(0.14,4.6,0.14), "dark")
	box(p+Vector3(0,4.6,0)+dir*0.5, Vector3(0.1+abs(dx)*1.0,0.1,0.1+abs(dz)*1.0), "dark")
	add(leaf_mesh, p+Vector3(0,4.45,0)+dir*1.0, Vector3(0.45,0.3,0.45), "bulb")

func extrude(points: PackedVector2Array, width: float) -> ArrayMesh:
	# side se dikhne wala aakaar (z, y) ko chaudai mein kheenchta hai
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var tris := Geometry2D.triangulate_polygon(points)
	for side in [-1.0,1.0]:
		for i in range(0,tris.size(),3):
			var v := []
			for k in 3: v.append(Vector3(side*width/2, points[tris[i+k]].y, points[tris[i+k]].x))
			if (v[2]-v[0]).cross(v[1]-v[0]).x*side < 0: v.reverse()
			for q in v:
				st.set_uv(Vector2.ZERO)
				st.add_vertex(q)
	var cw := Geometry2D.is_polygon_clockwise(points)
	for i in points.size():
		var a2 := points[i]
		var b2 := points[(i+1)%points.size()]
		var q := [Vector3(-width/2,a2.y,a2.x), Vector3(width/2,a2.y,a2.x), Vector3(width/2,b2.y,b2.x), Vector3(-width/2,b2.y,b2.x)]
		var order := [0,1,2,0,2,3] if cw else [0,2,1,0,3,2]
		for k in order:
			st.set_uv(Vector2.ZERO)
			st.add_vertex(q[k])
	st.generate_normals()
	st.generate_tangents()
	st.index()  # box wali meshes ke saath judne ke liye zaroori
	return st.commit()

func car(p: Vector3, along_x: bool, color: Color) -> void:
	var paint := "car" + color.to_html(false)
	mat(paint, color, 0.16, 0.55)
	var b := Basis(Vector3.UP, PI/2 if along_x else 0.0)
	var put := func(mesh: Mesh, off: Vector3, size: Vector3, name: String): add(mesh, p+b*off, size, name, b)
	var body := PackedVector2Array([Vector2(-2.25,0.38),Vector2(-2.3,0.72),Vector2(-2.05,0.9),Vector2(-0.95,1.05),Vector2(1.55,1.1),Vector2(2.2,0.98),Vector2(2.3,0.6),Vector2(2.15,0.34)])
	var glass := PackedVector2Array([Vector2(-1.05,1.04),Vector2(-0.3,1.55),Vector2(0.85,1.57),Vector2(1.6,1.09)])
	var roof := PackedVector2Array([Vector2(-0.36,1.53),Vector2(-0.22,1.63),Vector2(0.78,1.65),Vector2(0.95,1.54)])
	put.call(extrude(body,1.96), Vector3.ZERO, Vector3.ONE, paint)
	put.call(extrude(glass,1.76), Vector3.ZERO, Vector3.ONE, "window")
	put.call(extrude(roof,1.78), Vector3.ZERO, Vector3.ONE, paint)
	put.call(box_mesh, Vector3(0,1.3,0.3), Vector3(1.8,0.48,0.09), paint)
	put.call(box_mesh, Vector3(0,0.42,0), Vector3(2.0,0.16,4.4), "dark")
	put.call(box_mesh, Vector3(0,0.68,-2.29), Vector3(0.9,0.18,0.06), "dark")
	for x in [-0.68,0.68]:
		put.call(box_mesh, Vector3(x,0.76,-2.25), Vector3(0.42,0.14,0.1), "bulb")
		put.call(box_mesh, Vector3(x,0.86,2.26), Vector3(0.48,0.13,0.1), "tail")
	for x in [-1.08,1.08]:
		put.call(box_mesh, Vector3(x,1.12,-0.85), Vector3(0.24,0.14,0.14), paint)
	for x in [-0.93,0.93]:
		for z in [-1.45,1.45]:
			var turn := b*Basis(Vector3.FORWARD,PI/2)
			add(pole_mesh, p+b*Vector3(x,0.4,z), Vector3(0.82,0.28,0.82), "tyre", turn)
			add(pole_mesh, p+b*Vector3(x*1.02,0.4,z), Vector3(0.5,0.3,0.5), "metal", turn)
	var s := Vector3(4.6,1.6,2.1) if along_x else Vector3(2.1,1.6,4.6)
	solid(p+Vector3(0,0.8,0), s)

func bench(p: Vector3, face: float) -> void:
	box(p+Vector3(0,0.55,0), Vector3(0.55,0.08,1.8), "wood")
	box(p+Vector3(-face*0.26,0.95,0), Vector3(0.08,0.45,1.8), "wood")
	for z in [-0.75,0.75]:
		box(p+Vector3(0,0.3,z), Vector3(0.5,0.45,0.08), "dark")
