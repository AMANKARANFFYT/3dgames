extends "res://scripts/city.gd"
# Chaar maps: Sheher, Registan, Barf Nagar, Samundar Kinara. Sadak sab mein ek jaisi (police aur traffic chalte rahein).
const MAPS := [
	["city", "PREMIUM SHEHER", "Unchi imaaratein, bazaar aur bheed"],
	["desert", "REGISTAN", "Ret ke teele, cactus aur pyramid"],
	["snow", "BARF NAGAR", "Barfbari, pahaad aur cabin"],
	["beach", "SAMUNDAR KINARA", "Island, naariyal ke ped aur lighthouse"],
]
# jahan ghar banane hain: [x, z]
const PLOTS := [[-17,-17], [17,-17], [-36,-17], [36,-17], [-36,17], [36,17], [-19,37], [19,37], [-19,-37], [19,-37], [-40,38], [40,38], [-40,-38], [40,-38]]
var theme := "city"
var footprints: Array = []
var cone := CylinderMesh.new()
var prism := PrismMesh.new()

static func current() -> int:
	var saved := ConfigFile.new()
	saved.load("user://settings.cfg")
	return clampi(int(saved.get_value("world", "map", 0)), 0, MAPS.size() - 1)

func build(parent: Node3D) -> void:
	theme = MAPS[current()][0]
	cone.top_radius = 0.0
	cone.bottom_radius = 0.5
	cone.height = 1.0
	cone.radial_segments = 10
	cone.rings = 1
	prism.size = Vector3.ONE
	parent.set_meta("footprints", footprints)
	if theme == "city":
		super.build(parent)
		return
	root = parent
	rng.seed = 11
	leaf_mesh.radial_segments = 12
	leaf_mesh.rings = 6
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
	match theme:
		"desert": desert()
		"snow": snow()
		"beach": beach()
	for s in [-1,1]:
		for d in [13,30,47]:
			lamp(Vector3(s*5.6,0,d), -s, 0)
			lamp(Vector3(s*5.6,0,-d), -s, 0)
			lamp(Vector3(d,0,s*5.6), 0, -s)
			lamp(Vector3(-d,0,s*5.6), 0, -s)
		for d in [21,40]:
			bench(Vector3(s*7.7,0.07,-d), -s)
			bench(Vector3(s*7.7,0.07,d), -s)
	plant()
	finish()

func solid(pos: Vector3, size: Vector3) -> void:
	super.solid(pos, size)
	if size.x < 100: footprints.append(Rect2(pos.x - size.x / 2, pos.z - size.z / 2, size.x, size.z))

func mood(low: Color, top: Color, floor_c: Color, cloud: float, fog: Color) -> void:
	var sm: ShaderMaterial = root.get_meta("sky")
	sm.set_shader_parameter("sky_low", Vector3(low.r, low.g, low.b))
	sm.set_shader_parameter("sky_top", Vector3(top.r, top.g, top.b))
	sm.set_shader_parameter("sky_floor", Vector3(floor_c.r, floor_c.g, floor_c.b))
	sm.set_shader_parameter("cloud", cloud)
	root.set_meta("day_fog", fog)
	root.get_meta("world_environment").environment.fog_light_color = fog

# sadak ki taraf darwaze wala ghar
func front_of(p: Vector3) -> float:
	return 1.0 if p.z < 0 else -1.0

# ---------- registan ----------
func desert() -> void:
	mats["grass"].albedo_color = Color("bd9254")
	mats["walk"].albedo_color = Color("ab825a")
	mats["road"].albedo_color = Color("554d45")
	surface("grass", "sand", 6.0)
	mood(Color("f6d9a8"), Color("3f7fc4"), Color("c79b5a"), 0.25, Color("e8c796"))
	ground()
	for n in ["mud0", "mud1", "mud2"]: mat(n, Color({"mud0":"bd8650", "mud1":"9c6038", "mud2":"c9a672"}[n]))
	for n in ["mud0", "mud1", "mud2"]: surface(n, "plaster", 4.0)
	mat("cactus", Color("3f8a4a"), 0.7)
	mat("sand", Color("dcb26c"))
	mat("stone_old", Color("c59a58"), 0.95)
	surface("stone_old", "plaster", 5.0)
	for i in PLOTS.size():
		mud_house(Vector3(PLOTS[i][0], 0, PLOTS[i][1]), rng.randf_range(7, 11), rng.randf_range(3.6, 7.5), "mud%d" % (i % 3))
	for i in 90:
		var p := free_spot()
		cactus(p, rng.randf_range(0.7, 1.5))
	for i in 40:
		put("rock", free_spot() - Vector3(0, 0.1, 0), rng.randf_range(0.4,1.1), rng.randf()*TAU)
	for s in [-1,1]:
		for d in [11,24,39]:
			palm(Vector3(s*9.2,0,d), 1.0)
			palm(Vector3(s*9.2,0,-d), 1.0)
	for i in 70:  # sheher ke bahar ret ke teele
		var a := TAU * i / 70.0 + rng.randf() * 0.1
		var far := rng.randf_range(100, 150)
		add(leaf_mesh, Vector3(cos(a)*far, -1, sin(a)*far), Vector3(rng.randf_range(30,60), rng.randf_range(8,22), rng.randf_range(20,40)), "sand", Basis(Vector3.UP, a))
	cone.radial_segments = 4
	for p in [[Vector3(-45,14,-135), 44, 28], [Vector3(12,20,-165), 62, 40], [Vector3(62,11,-128), 34, 22]]:
		add(cone, p[0], Vector3(p[1], p[2], p[1]), "stone_old", Basis(Vector3.UP, PI/4))
	cone.radial_segments = 10

func side_windows(p: Vector3, half: float, y: float) -> void:
	for x in [-1,1]:
		for z in [-0.45, 0.45]:
			box(p + Vector3(x*(half + 0.02), y, z*half), Vector3(0.06, 1.2, 1.1), "warm")
			pane(p + Vector3(x*(half + 0.07), y, z*half), 1.25, 1.35, x*PI/2, "winframe")

func mud_house(p: Vector3, wide: float, high: float, kind: String) -> void:
	box(p + Vector3(0, high/2, 0), Vector3(wide, high, wide), kind)
	box(p + Vector3(0, high + 0.1, 0), Vector3(wide + 0.4, 0.3, wide + 0.4), "concrete")
	for x in [-1,1]:
		for z in [-1,1]:
			box(p + Vector3(x*wide/2, high + 0.5, z*wide/2), Vector3(0.8, 0.8, 0.8), kind)
	if rng.randf() < 0.6: add(leaf_mesh, p + Vector3(0, high, 0), Vector3(wide*0.6, wide*0.55, wide*0.6), "concrete")
	var f := front_of(p)
	box(p + Vector3(0, 1.2, f*(wide/2 + 0.03)), Vector3(1.5, 2.4, 0.08), "wood")
	for i in [-1,1]:
		box(p + Vector3(i*wide*0.3, 2.0, f*(wide/2 + 0.02)), Vector3(1.1, 1.2, 0.06), "warm")
		box(p + Vector3(i*wide*0.3, 1.32, f*(wide/2 + 0.1)), Vector3(1.4, 0.12, 0.25), "wood")
		pane(p + Vector3(i*wide*0.3, 2.0, f*(wide/2 + 0.07)), 1.25, 1.35, 0.0 if f > 0 else PI, "winframe")
	pane(p + Vector3(0, 1.2, f*(wide/2 + 0.08)), 1.5, 2.4, 0.0 if f > 0 else PI, "door")
	side_windows(p, wide/2, 2.0)
	box(p + Vector3(0, 0.12, f*(wide/2 + 0.45)), Vector3(2.2, 0.24, 0.9), "concrete")
	if rng.randf() < 0.5: add(pole_mesh, p + Vector3(wide*0.28, high + 0.8, -f*wide*0.28), Vector3(1.3, 1.1, 1.3), "dark")
	box(p + Vector3(0, 0.25, 0), Vector3(wide + 0.16, 0.5, wide + 0.16), "stone_old")
	box(p + Vector3(0, high - 0.45, 0), Vector3(wide + 0.14, 0.14, wide + 0.14), "concrete")
	add(box_mesh, p + Vector3(0, 2.75, f*(wide/2 + 0.6)), Vector3(2.6, 0.07, 1.3), "awning%d" % (rng.randi()%3), Basis(Vector3.RIGHT, f*0.25))
	solid(p + Vector3(0, high/2, 0), Vector3(wide, high, wide))

func cactus(p: Vector3, k: float) -> void:
	put("cactus", p, k, rng.randf()*TAU)

func palm(p: Vector3, k: float) -> void:
	put("palm", p, k*0.9, rng.randf()*TAU)

func free_spot() -> Vector3:
	while true:
		var p := Vector3(rng.randf_range(-72,72), 0, rng.randf_range(-72,72))
		if absf(p.x) < 10 or absf(p.z) < 10 or (absf(p.x) < 26 and p.z > 8 and p.z < 26): continue
		var clear := true
		for plot in PLOTS:
			if absf(p.x - plot[0]) < 7.5 and absf(p.z - plot[1]) < 7.5: clear = false
		if clear: return p
	return Vector3.ZERO

# ---------- barf nagar ----------
func snow() -> void:
	mats["grass"].albedo_color = Color("c9d5e3")
	mats["walk"].albedo_color = Color("9aa6b6")
	mats["road"].albedo_color = Color("4a525e")
	surface("grass", "snow", 6.0)
	mats["roof"].albedo_color = Color("dfe7f2")
	mood(Color("d5e2ef"), Color("6f8fb8"), Color("c4d0de"), 0.8, Color("c3d2e4"))
	ground()
	mat("snow", Color("dfe7f2"), 0.9)
	surface("snow", "snow", 4.0)
	mat("pine", Color("1f5a45"), 0.9)
	mat("rock", Color("6b7688"), 0.95)
	mat("ice", Color("a8d8f0"), 0.05, 0.4)
	mat("coal", Color("15171a"))
	mat("carrot", Color("ef7d1a"))
	for i in PLOTS.size():
		cabin(Vector3(PLOTS[i][0], 0, PLOTS[i][1]), rng.randf_range(7, 10), rng.randf_range(3.4, 5.0), ["mud0","mud1"][i % 2])
	for i in 170: pine(free_spot(), rng.randf_range(0.7, 1.5))
	for s in [-1,1]:
		for d in [11,24,39]:
			pine(Vector3(s*9.4,0,d), 0.9)
			pine(Vector3(s*9.4,0,-d), 0.9)
	for i in 45: put("rock", free_spot(), rng.randf_range(0.4,1.3), rng.randf()*TAU)
	for p in [Vector3(-10,0,-10), Vector3(10,0,-27), Vector3(-27,0,10), Vector3(30,0,28), Vector3(-10,0,31)]: snowman(p)
	add(pole_mesh, Vector3(-30,0.04,-30), Vector3(14,0.06,14), "ice")
	for i in 40:
		var a := TAU * i / 40.0 + rng.randf() * 0.1
		var far := rng.randf_range(115, 150)
		var h := rng.randf_range(35, 70)
		var w := h * rng.randf_range(1.0, 1.5)
		add(cone, Vector3(cos(a)*far, h/2 - 1, sin(a)*far), Vector3(w, h, w), "rock")
		add(cone, Vector3(cos(a)*far, h*0.82 - 0.7, sin(a)*far), Vector3(w*0.37, h*0.37, w*0.37), "snow")
	falling_snow()

func cabin(p: Vector3, wide: float, high: float, kind: String) -> void:
	if not mats.has(kind):
		mat(kind, Color("8a5533") if kind == "mud0" else Color("6d7f96"))
		surface(kind, "wood", 2.4)
	box(p + Vector3(0, high/2, 0), Vector3(wide, high, wide), kind)
	for i in range(1, int(high/0.7)):
		box(p + Vector3(0, i*0.7, 0), Vector3(wide + 0.08, 0.07, wide + 0.08), "wood")
	add(prism, p + Vector3(0, high + wide*0.2, 0), Vector3(wide + 1.0, wide*0.4, wide + 0.8), "snow")
	box(p + Vector3(wide*0.25, high + wide*0.34, 0), Vector3(0.7, 1.6, 0.7), "dark")
	box(p + Vector3(wide*0.25, high + wide*0.34 + 0.85, 0), Vector3(0.9, 0.2, 0.9), "snow")
	var f := front_of(p)
	box(p + Vector3(0, 1.15, f*(wide/2 + 0.04)), Vector3(1.4, 2.3, 0.1), "wood")
	for i in [-1,1]:
		box(p + Vector3(i*wide*0.3, 1.9, f*(wide/2 + 0.03)), Vector3(1.3, 1.1, 0.08), "warm")
		box(p + Vector3(i*wide*0.3, 1.3, f*(wide/2 + 0.14)), Vector3(1.6, 0.14, 0.3), "snow")
		pane(p + Vector3(i*wide*0.3, 1.9, f*(wide/2 + 0.085)), 1.45, 1.25, 0.0 if f > 0 else PI, "winframe")
	pane(p + Vector3(0, 1.15, f*(wide/2 + 0.1)), 1.4, 2.3, 0.0 if f > 0 else PI, "door")
	side_windows(p, wide/2, 1.9)
	solid(p + Vector3(0, high/2, 0), Vector3(wide, high, wide))

func pine(p: Vector3, k: float) -> void:
	put("pine_snow", p, k*0.75, rng.randf()*TAU)

func snowman(p: Vector3) -> void:
	add(leaf_mesh, p + Vector3(0,0.55,0), Vector3(1.2,1.1,1.2), "snow")
	add(leaf_mesh, p + Vector3(0,1.35,0), Vector3(0.85,0.8,0.85), "snow")
	add(leaf_mesh, p + Vector3(0,1.95,0), Vector3(0.55,0.55,0.55), "snow")
	for x in [-0.1, 0.1]: add(leaf_mesh, p + Vector3(x,2.03,0.25), Vector3(0.07,0.07,0.07), "coal")
	add(cone, p + Vector3(0,1.93,0.42), Vector3(0.11,0.35,0.11), "carrot", Basis(Vector3.RIGHT, PI/2))
	add(pole_mesh, p + Vector3(0,2.3,0), Vector3(0.4,0.3,0.4), "coal")

func falling_snow() -> void:
	var flake := QuadMesh.new()
	flake.size = Vector2(0.05, 0.05)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	flake.material = m
	var p := CPUParticles3D.new()
	p.name = "Snowfall"
	p.mesh = flake
	p.amount = 700
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(22, 0.5, 22)
	p.direction = Vector3(0.2, -1, 0)
	p.spread = 8.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.2
	p.position.y = 11.0
	root.add_child(p)
	root.set_meta("snowfall", p)

# ---------- samundar kinara ----------
func beach() -> void:
	mats["grass"].albedo_color = Color("d6bd86")
	mats["walk"].albedo_color = Color("d9c3a0")
	surface("grass", "sand", 6.0, 0.7)
	mood(Color("bfe6f7"), Color("1673c9"), Color("1b7f9c"), 0.7, Color("b6def0"))
	mat("sea", Color("12a3c4"), 0.08, 0.35)
	mat("foam", Color("f2fbff"))
	box(Vector3(0,-0.75,0), Vector3(900,0.3,900), "sea")
	ground()
	for s in [-1,1]:
		box(Vector3(s*80.3,-0.4,0), Vector3(0.9,0.2,161), "foam")
		box(Vector3(0,-0.4,s*80.3), Vector3(161,0.2,0.9), "foam")
	for i in PLOTS.size():
		hut(Vector3(PLOTS[i][0], 0, PLOTS[i][1]), rng.randf_range(6, 8), ["awning0","awning1","awning2"][i % 3])
	for i in 110: palm(free_spot(), rng.randf_range(0.8, 1.3))
	for s in [-1,1]:
		for d in [11,24,39,52]:
			palm(Vector3(s*9.2,0,d), 1.0)
			palm(Vector3(s*9.2,0,-d), 1.0)
	for i in 160: put("bush", free_spot(), rng.randf_range(0.6,1.3), rng.randf()*TAU)
	for i in 30:
		var p := free_spot()
		add(pole_mesh, p + Vector3(0,1.1,0), Vector3(0.08,2.2,0.08), "metal")
		add(cone, p + Vector3(0,2.3,0), Vector3(2.6,0.6,2.6), "awning%d" % (i % 3))
		box(p + Vector3(0.9,0.3,0), Vector3(0.7,0.1,1.8), "white")
	# lighthouse aur naavein
	for i in 6:
		add(pole_mesh, Vector3(-60, 1.5 + i*3, -60), Vector3(5 - i*0.45, 3, 5 - i*0.45), "awning0" if i % 2 == 0 else "white")
	add(leaf_mesh, Vector3(-60, 19.4, -60), Vector3(2.6,2.6,2.6), "bulb")
	add(cone, Vector3(-60, 21.3, -60), Vector3(3.4,1.8,3.4), "dark")
	solid(Vector3(-60, 9, -60), Vector3(5,18,5))
	for p in [Vector3(98,0,-20), Vector3(-105,0,35), Vector3(30,0,115), Vector3(-40,0,-120)]:
		box(p + Vector3(0,0,0), Vector3(3,1.2,9), "wood")
		add(pole_mesh, p + Vector3(0,4,0), Vector3(0.2,7,0.2), "trunk")
		add(prism, p + Vector3(0,4.3,1.6), Vector3(0.1,5.5,3.2), "white")

func hut(p: Vector3, wide: float, color: String) -> void:
	for x in [-1,1]:
		for z in [-1,1]:
			add(pole_mesh, p + Vector3(x*wide*0.48, 1.6, z*wide*0.48), Vector3(0.3,3.2,0.3), "trunk")
	box(p + Vector3(0, 1.4, 0), Vector3(wide*0.86, 2.8, wide*0.86), "wood")
	cone.radial_segments = 4
	add(cone, p + Vector3(0, 4.2, 0), Vector3(wide*1.75, 2.4, wide*1.75), "thatch", Basis(Vector3.UP, PI/4))
	cone.radial_segments = 10
	var f := front_of(p)
	box(p + Vector3(0, 1.1, f*(wide*0.43 + 0.04)), Vector3(1.3, 2.2, 0.1), "dark")
	for i in [-1,1]:
		box(p + Vector3(i*wide*0.27, 1.7, f*(wide*0.43 + 0.03)), Vector3(1.1, 0.9, 0.08), "warm")
		pane(p + Vector3(i*wide*0.27, 1.7, f*(wide*0.43 + 0.085)), 1.25, 1.05, 0.0 if f > 0 else PI, "winframe")
	pane(p + Vector3(0, 1.1, f*(wide*0.43 + 0.1)), 1.3, 2.2, 0.0 if f > 0 else PI, "door")
	box(p + Vector3(0, 2.95, f*(wide*0.5 + 0.3)), Vector3(wide*0.8, 0.45, 0.15), color)
	solid(p + Vector3(0, 1.6, 0), Vector3(wide, 3.2, wide))

func make_materials() -> void:
	super.make_materials()
	mat("thatch", Color("b98a3e"), 0.95)
	surface("thatch", "thatch", 2.5)
