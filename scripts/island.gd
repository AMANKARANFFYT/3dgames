extends Node3D
# BR Island (bada map 1920 x 1920 m): barf ke pahad, registan, nadi, sadkein, gaon, shehar,
# hawai adda, bandargah aur landmarks. Saara saamaan chunk-wise joda jaata hai (phone par tez).
const ORIGIN := Vector3(1200, 0, 0)
const HALF := 960.0
const STEP := 6.0
const SIDE := 321        # zameen ke grid point ek taraf: HALF * 2 / STEP + 1
const CHART_PX := 400
const CHUNK := 80.0

# [x, z, unchai, phailav] - dhalan itni ki chadh sako
const HILLS := [[-260, -400, 44, 96], [-120, -456, 32, 78], [70, -464, 46, 94], [250, -400, 40, 94], [380, -316, 28, 72],
	[-400, 110, 26, 62], [-290, 124, 14, 46], [-120, 344, 15, 50], [410, 310, 19, 58], [-350, -300, 26, 68], [96, -200, 8, 36],
	[-380, 380, 18, 55], [280, 40, 10, 40], [-90, 210, 8, 36],
	[-560, -600, 96, 110], [-300, -640, 72, 96], [20, -630, 110, 120], [340, -610, 84, 104], [600, -520, 92, 112],
	[-620, -240, 56, 88], [610, -120, 62, 92], [-610, 330, 48, 90], [590, 420, 54, 96], [-300, 560, 30, 70], [380, 570, 34, 76],
	[-800, -780, 130, 140], [-450, -850, 90, 110], [200, -860, 140, 140], [640, -800, 110, 130], [850, -620, 100, 120],
	[-850, -80, 80, 100], [830, 180, 76, 100], [-830, 640, 60, 100], [800, 700, 70, 110]]
const PLACES := [["SHEHER", 0, 0], ["HIMGIRI", -40, -344], ["REGISTAN", -344, -76], ["LAL QILA", -190, -200], ["BHARAT DWAR", 0, 152],
	["TAJ MAHAL", 210, 256], ["SMRITI MAHAL", -200, 266], ["HAWAI ADDA", 330, -96], ["BANDARGAH", 36, 916], ["MANDIR", 200, -268],
	["KHET GAON", -336, 280], ["GODAM", 384, 140],
	["CHANDNI CHOWK", -110, 90], ["BAZAAR", 90, 100], ["JUNGLE CAMP", -290, -250], ["PAHADI BASTI", 270, -300], ["NADI GHAT", 50, 230],
	["STATION", 260, -170], ["PURANA GAON", -250, 70], ["CHAI NAGAR", -90, -140], ["TALAB", -80, 310], ["PAKKA TOLA", 310, 330],
	["BARF CHOWKI", -180, -500], ["UNCHA GAON", 460, -420], ["PACHHIM NAGAR", -520, 80], ["PURAB NAGAR", 500, 10],
	["DAKSHIN BASTI", -430, 500], ["SAGAR TOLA", 270, 550], ["AAM BAGH", 500, 250], ["KILA MAIDAN", -500, -430],
	["SHIKHAR GAON", -620, -760], ["NEEL GHATI", 430, -700], ["RET NAGRI", -760, -180], ["SOORAJ PUR", 740, -250],
	["HARIYALI", -700, 420], ["MOTI JHEEL", 720, 470], ["DOOR DARAZ", -380, 760], ["SAMUNDAR GANJ", 480, 790]]
const FIRST_VILLAGE := 12   # PLACES mein yahan se chhote gaon shuru
# jagah ke neeche zameen samtal: [x, z, radius]
const PADS := [[0, 0, 56], [-40, -344, 34], [-364, -82, 38], [-190, -224, 78], [0, 152, 24], [210, 310, 88], [-104, -74, 26], [-200, 265, 34],
	[317, -96, 46], [351, -96, 30], [351, -158, 24], [351, -32, 24], [36, 920, 32], [200, -268, 24], [-336, 280, 36], [385, 139, 26],
	[-110, 90, 34], [90, 100, 34], [-290, -250, 34], [270, -300, 34], [50, 230, 34], [260, -170, 34], [-250, 70, 34], [-90, -140, 34],
	[-80, 310, 34], [310, 330, 34],
	[-180, -500, 34], [460, -420, 34], [-520, 80, 34], [500, 10, 34], [-430, 500, 34], [270, 550, 34], [500, 250, 34], [-500, -430, 34],
	[-620, -760, 34], [430, -700, 34], [-760, -180, 34], [740, -250, 34], [-700, 420, 34], [720, 470, 34], [-380, 760, 34], [480, 790, 34]]
# sadkein: har line [x, z, x, z, ...]
const ROADS := [
	[-330, -40, -190, -40, -90, 0, 90, 0, 200, -40, 296, -96],
	[0, 0, 0, 152, 0, 280, 36, 420],
	[0, 0, 0, -160, -24, -240, -40, -340],
	[-190, -174, -190, -40],
	[-200, 237, -100, 170, 0, 152, 100, 182, 210, 222, 300, 172, 364, 140, 350, 40, 296, -96],
	[200, -246, 200, -40],
	[-336, 268, -200, 237],
	[-330, -40, -336, 268],
	[-330, -40, -520, 80, -430, 500, -200, 560, 36, 560, 270, 550, 500, 250, 500, 10, 296, -96],
	[-520, 80, -500, -430, -180, -500, -40, -340],
	[500, 10, 460, -420, 200, -246],
	[36, 420, 36, 560, 36, 900],
	[210, 222, 282, 248, 282, 398, 210, 398, 210, 384],
	[-430, 500, -700, 420, -760, -180, -620, -760, -180, -500],
	[-180, -500, 430, -700, 740, -250, 500, 10, 720, 470, 480, 790, 36, 900, -380, 760, -430, 500]]
const RIVER := [180, -960, 150, -720, 124, -480, 112, -300, 132, -140, 124, 0, 136, 100, 84, 260, 124, 380, 156, 480, 170, 720, 190, 960]

const Trees = preload("res://scripts/trees.gd")
const Monuments = preload("res://scripts/monuments.gd")
# imaaraton ka aangan: yahan ped, ghar, petiyan nahi
const GROUNDS := [Rect2(158, 234, 104, 152), Rect2(-251, -274, 122, 100), Rect2(-119, -96, 30, 40), Rect2(-16, 143, 32, 18)]
const PLANTS := {
	"broad_a": preload("res://assets/plants/broad_a.gltf"), "broad_b": preload("res://assets/plants/broad_b.gltf"),
	"palm": preload("res://assets/plants/palm.gltf"), "pine": preload("res://assets/plants/pine.gltf"),
	"pine_snow": preload("res://assets/plants/pine_snow.gltf"), "cactus": preload("res://assets/plants/cactus.gltf"),
	"rock": preload("res://assets/plants/rock.gltf"), "bush": preload("res://assets/plants/bush.gltf"),
	"tuft": preload("res://assets/plants/tuft.gltf")}
const CITY := [preload("res://assets/city/Building_Large_2.gltf"), preload("res://assets/city/Building_Medium_2_001.gltf"),
	preload("res://assets/city/Building_Small_1.gltf")]

static var grid := PackedFloat32Array()
static var solids: Array = []   # imaaraton ki jagah (island ke andar ke x, z)
static var chart_cache: ImageTexture

var spots: Array = []           # vending machine ki jagah
var mats := {}
var batches := {}
var bodies := {}
var plant_spots := {}
var far_view := false     # bade smarak door se bhi dikhen
var units := {}          # baar-baar lagne wale 3D hisse (khidki, gamla)
var unit_spots := {}
var box_arrays: Array = []
var quad_arrays: Array = []
var rng := RandomNumberGenerator.new()

# ---------- naksha ka hisaab ----------
static func line_distance(line: Array, p: Vector2) -> float:
	var best := 9999.0
	for i in range(0, line.size() - 2, 2):
		var a := Vector2(line[i], line[i + 1])
		var b := Vector2(line[i + 2], line[i + 3])
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p))
	return best

static func road_distance(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var best := 9999.0
	for line in ROADS:
		best = minf(best, line_distance(line, p))
	return best

# nadi se doori
static func river(x: float, z: float) -> float:
	return line_distance(RIVER, Vector2(x, z))

static func raw_height(x: float, z: float) -> float:
	var y := 0.0
	for h in HILLS:
		var d: float = Vector2(x - h[0], z - h[1]).length_squared()
		y += float(h[2]) * exp(-d / float(h[3] * h[3]))
	var rough := 1.0 - absf(sin(x * 0.031 + 1.7 * sin(z * 0.017)) * cos(z * 0.027 + 1.3 * sin(x * 0.021)))
	var fine := sin(x * 0.083 + z * 0.041) * sin(z * 0.071 - x * 0.029)
	y *= 0.72 + 0.4 * rough * rough + 0.06 * fine
	y += 1.4 * maxf(0.0, sin(x * 0.047) * cos(z * 0.053))
	var flat := 1.0
	for p in PADS:
		flat = minf(flat, smoothstep(float(p[2]), float(p[2]) + 70.0, Vector2(x - p[0], z - p[1]).length()))
	y *= flat
	var wet := river(x, z)
	y *= smoothstep(6.0, 56.0, wet)  # nadi ki chaudi ghaati
	if wet < 14.0:
		y -= 1.8 * (1.0 - smoothstep(4.0, 9.0, wet)) * smoothstep(4.0, 9.0, road_distance(x, z))
	y -= 1.6 * smoothstep(HALF - 14.0, HALF, maxf(absf(x), absf(z)))
	return y

static func ensure_grid() -> void:
	if grid.size() == SIDE * SIDE: return
	grid.resize(SIDE * SIDE)
	for iz in SIDE:
		for ix in SIDE:
			grid[iz * SIDE + ix] = raw_height(ix * STEP - HALF, iz * STEP - HALF)

# world x, z par zameen ki unchai (bilkul mesh jaisi)
static func height(x: float, z: float) -> float:
	ensure_grid()
	var gx := clampf((x - ORIGIN.x + HALF) / STEP, 0.0, SIDE - 1.001)
	var gz := clampf((z + HALF) / STEP, 0.0, SIDE - 1.001)
	var ix := int(gx)
	var iz := int(gz)
	var fx := gx - ix
	var fz := gz - iz
	var h00 := grid[iz * SIDE + ix]
	var h10 := grid[iz * SIDE + ix + 1]
	var h01 := grid[(iz + 1) * SIDE + ix]
	var h11 := grid[(iz + 1) * SIDE + ix + 1]
	if fx + fz <= 1.0:
		return h00 + (h10 - h00) * fx + (h01 - h00) * fz
	return h11 + (h01 - h11) * (1.0 - fx) + (h10 - h11) * (1.0 - fz)

# kisi imaarat ke andar to nahi? (x world mein)
static func blocked(x: float, z: float, margin := 0.6) -> bool:
	var p := Vector2(x - ORIGIN.x, z)
	for rect: Rect2 in solids:
		if rect.grow(margin).has_point(p): return true
	return false

static func desert_amount(x: float, z: float) -> float:
	return (1.0 - smoothstep(-250.0, -200.0, x)) * smoothstep(-260.0, -210.0, z) * (1.0 - smoothstep(60.0, 110.0, z))

static func snow_amount(z: float, y: float) -> float:
	return maxf(1.0 - smoothstep(-350.0, -280.0, z), smoothstep(34.0, 52.0, y))

# alpha = ret kitni
static func ground_color(x: float, z: float, y: float) -> Color:
	var c := Color(0.25 + 0.05 * sin(x * 0.031) * cos(z * 0.023), 0.37 + 0.045 * sin(z * 0.043 + x * 0.019), 0.13, 0.0)
	if y > 6.0: c = c.lerp(Color(0.46, 0.39, 0.29, 0.0), smoothstep(6.0, 13.0, y))
	var dry := desert_amount(x, z)
	c = c.lerp(Color(0.74, 0.57, 0.34, 1.0), dry)
	var cold := snow_amount(z, y)
	c = c.lerp(Color(0.9, 0.93, 0.97, 0.0), cold)
	var shore := smoothstep(HALF - 26.0, HALF - 16.0, maxf(absf(x), absf(z)))
	c = c.lerp(Color(0.8, 0.68, 0.46, 1.0), shore)
	if river(x, z) < 10.0: c = c.lerp(Color(0.8, 0.7, 0.48, 1.0), 1.0 - smoothstep(6.0, 10.0, river(x, z)))
	return c

# Satellite jaisa naksha
static func chart() -> ImageTexture:
	if chart_cache: return chart_cache
	ensure_grid()
	var img := Image.create(CHART_PX, CHART_PX, false, Image.FORMAT_RGB8)
	var cell := HALF * 2.0 / CHART_PX
	for iz in CHART_PX:
		for ix in CHART_PX:
			var x := ix * cell - HALF
			var z := iz * cell - HALF
			var y := height(ORIGIN.x + x, z)
			var c := ground_color(x, z, y)
			var light := clampf((y - height(ORIGIN.x + x - 4.0, z - 4.0)) * 0.12, -0.3, 0.3)
			c = Color(c.r * (0.9 + light), c.g * (0.9 + light), c.b * (0.9 + light))
			if river(x, z) < 6.5: c = Color(0.12, 0.45, 0.56)
			if road_distance(x, z) < 3.6: c = Color(0.62, 0.6, 0.55)
			img.set_pixel(ix, iz, c)
	for rect: Rect2 in GROUNDS.slice(0, 2):  # Taj Mahal aur Lal Qila ke bageeche
		img.fill_rect(Rect2i(Vector2i((rect.position + Vector2(HALF, HALF)) / cell), Vector2i(rect.size / cell)), Color(0.3, 0.55, 0.22))
	for rect: Rect2 in solids:
		img.fill_rect(Rect2i(Vector2i((rect.position + Vector2(HALF, HALF)) / cell), Vector2i(rect.size / cell) + Vector2i.ONE), Color(0.74, 0.34, 0.24))
	chart_cache = ImageTexture.create_from_image(img)
	return chart_cache

func ground_at(x: float, z: float) -> Vector3:
	return ORIGIN + Vector3(x, height(ORIGIN.x + x, z), z)

# ---------- material aur jodne wale helper ----------
func mat(id: String, color: Color, tex := "", metres := 3.0, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if tex != "":
		m.albedo_texture = load("res://assets/tex/%s.jpg" % tex)
		m.normal_enabled = true
		m.normal_texture = load("res://assets/tex/%s_n.jpg" % tex)
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE / metres
	mats[id] = m
	return m

func decal(id: String, file: String, cut := false) -> void:
	var m := mat(id, Color.WHITE)
	m.albedo_texture = load("res://assets/tex/%s" % file)
	m.roughness = 0.5
	if cut: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR

func make_materials() -> void:
	mat("cream", Color("d9c9a3"), "plaster")
	mat("peach", Color("cf9f7c"), "plaster")
	mat("mint", Color("a7bfa6"), "plaster")
	mat("sky", Color("a9bccd"), "plaster")
	mat("white", Color("ece8de"), "plaster", 5.0, 0.6)
	mat("red", Color("a2382a"), "plaster", 4.0)
	mat("sandstone", Color("cda468"), "plaster", 4.0)
	mat("mud", Color("b98352"), "plaster")
	mat("stone", Color("8f8a80"), "paving", 3.0)
	mat("paving", Color("b7b1a6"), "paving", 3.0)
	mat("asphalt", Color("4d4c50"), "asphalt", 6.0)
	mat("dirt", Color("b59a72"), "asphalt", 5.0)
	mat("wood", Color("9c6b42"), "wood", 2.0)
	mat("planks", Color("c08a52"), "wood", 3.0)
	mat("thatch", Color("c1974c"), "thatch", 2.5)
	mat("tile_red", Color("c4603a"), "rooftile", 2.0)
	mat("tile_green", Color("5c8468"), "rooftile", 2.0)
	mat("tile_snow", Color("e6edf5"), "snow", 3.0)
	mat("concrete", Color("b8b4aa"), "plaster", 3.0)
	mat("dark", Color("1d1f24"), "", 1.0, 0.4)
	mat("gold", Color("e0b445"), "", 1.0, 0.3).metallic = 0.8
	mat("paint", Color("e8e6e0"), "", 1.0, 0.5)
	mat("yellow", Color("e0ac2c"))
	mat("metal", Color("9aa1a8"), "", 1.0, 0.4).metallic = 0.6
	mat("blue", Color("2c6fa8"), "", 1.0, 0.5)
	mat("green", Color("3f7a4c"), "", 1.0, 0.5)
	mat("orange", Color("c8622a"), "", 1.0, 0.5)
	mat("marble", Color.WHITE, "marble", 4.0, 0.32)
	mat("marble_shade", Color(0.74, 0.74, 0.77), "marble", 4.0, 0.45)
	mat("redstone", Color.WHITE, "redstone", 3.2, 0.82)
	mat("red_shade", Color(0.52, 0.46, 0.46), "redstone", 3.2, 0.9)
	mat("sand_shade", Color("8a6c46"), "plaster", 4.0)
	mat("lawn", Color.WHITE, "lawn", 4.0)
	mat("inlay", Color("2a2d34"), "", 1.0, 0.3)
	mat("doorway", Color("261a11"), "", 1.0, 0.7)
	mat("pool", Color("1d6f96"), "", 1.0, 0.03).metallic = 0.45
	mat("cypress", Color("1f4c24"), "", 1.0, 0.9)
	mat("saffron", Color("ff9933"), "", 1.0, 0.7)
	mat("flag_white", Color("f4f4f4"), "", 1.0, 0.7)
	mat("flag_green", Color("138808"), "", 1.0, 0.7)
	mat("chakra", Color("0b1f7a"), "", 1.0, 0.7)
	mat("glass", Color("35607f"), "", 1.0, 0.06).metallic = 0.7
	mat("frame", Color("f1ede2"), "", 1.0, 0.6)
	decal("window", "window.jpg")
	decal("door", "door.jpg")
	decal("winframe", "winframe.png", true)

# ek chhota tukda apne chunk ke batch mein jodo
func push(arrays: Array, at: Transform3D, id: String) -> void:
	var cx := floori((at.origin.x - ORIGIN.x) / CHUNK)
	var cz := floori(at.origin.z / CHUNK)
	var key := "%s|%d|%d|%s" % [id, cx, cz, far_view]
	if not batches.has(key):
		batches[key] = {"id": id, "far": far_view, "v": PackedVector3Array(), "n": PackedVector3Array(), "t": PackedVector2Array(), "i": PackedInt32Array()}
	var g: Dictionary = batches[key]
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var turn := at.basis.inverse().transposed()
	var base: int = g.v.size()
	for i in verts.size():
		g.v.append(at * verts[i])
		g.n.append((turn * normals[i]).normalized())
		g.t.append(uvs[i])
	for i in index:
		g.i.append(base + i)

func collide(at: Vector3, size: Vector3, turn := 0.0) -> void:
	var cx := floori((at.x - ORIGIN.x) / CHUNK)
	var cz := floori(at.z / CHUNK)
	var key := "%d|%d" % [cx, cz]
	if not bodies.has(key):
		var body := StaticBody3D.new()
		add_child(body)
		bodies[key] = body
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	shape.shape = b
	shape.position = at
	shape.rotation.y = turn
	bodies[key].add_child(shape)

func box(at: Vector3, size: Vector3, id: String, hit := false, turn := 0.0) -> void:
	push(box_arrays, Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(size), at), id)
	if hit: collide(at, size, turn)

func pane(at: Vector3, wide: float, high: float, turn: float, id: String) -> void:
	push(quad_arrays, Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(wide, high, 1.0)), at), id)

# gol aakaar: profile = [Vector2(radius, unchai), ...] neeche se upar. Gumbad, meenar, shikhar.
func lathe(at: Vector3, profile: Array, sides: int, id: String) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedVector2Array()
	var index := PackedInt32Array()
	for k in profile.size() - 1:
		var a: Vector2 = profile[k]
		var b: Vector2 = profile[k + 1]
		var slope := Vector2(b.y - a.y, a.x - b.x).normalized()
		for j in sides:
			var base := v.size()
			for corner in [[j, a], [j + 1, a], [j + 1, b], [j, b]]:
				var angle: float = TAU * corner[0] / sides
				var p: Vector2 = corner[1]
				v.append(Vector3(cos(angle) * p.x, p.y, sin(angle) * p.x))
				n.append(Vector3(cos(angle) * slope.x, slope.y, sin(angle) * slope.x))
				t.append(Vector2(float(corner[0]) / sides, p.y))
			for tri in [[0, 1, 2], [0, 2, 3]]:
				var i0: int = base + tri[0]
				var i1: int = base + tri[1]
				var i2: int = base + tri[2]
				# Godot mein saamne wala chehra ghadi ki disha mein hota hai
				if (v[i1] - v[i0]).cross(v[i2] - v[i0]).dot(n[i0] + n[i1] + n[i2]) > 0.0:
					var swap := i1
					i1 = i2
					i2 = swap
				index.append(i0)
				index.append(i1)
				index.append(i2)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_TEX_UV] = t
	arrays[Mesh.ARRAY_INDEX] = index
	push(arrays, Transform3D(Basis(), at), id)

func dome(at: Vector3, r: float, id: String) -> void:
	lathe(at, [Vector2(r * 0.88, 0), Vector2(r * 1.04, r * 0.3), Vector2(r, r * 0.62), Vector2(r * 0.8, r * 0.95),
		Vector2(r * 0.46, r * 1.2), Vector2(r * 0.14, r * 1.36), Vector2(0.04, r * 1.55)], 16, id)
	lathe(at + Vector3(0, r * 1.5, 0), [Vector2(r * 0.05, 0), Vector2(r * 0.12, r * 0.14), Vector2(r * 0.04, r * 0.26), Vector2(0.01, r * 0.62)], 8, "gold")

# chhatri: chaar patle khambhe aur chhota gumbad
func chhatri(at: Vector3, r: float, id: String) -> void:
	for x in [-1, 1]:
		for z in [-1, 1]:
			box(at + Vector3(x * r * 0.7, r * 0.7, z * r * 0.7), Vector3(r * 0.18, r * 1.4, r * 0.18), id)
	box(at + Vector3(0, r * 1.5, 0), Vector3(r * 2.1, r * 0.2, r * 2.1), id)
	dome(at + Vector3(0, r * 1.6, 0), r * 0.85, id)

func minar(at: Vector3, high: float, r: float, id: String) -> void:
	lathe(at, [Vector2(r * 1.25, 0), Vector2(r * 1.1, 1.0), Vector2(r, 1.2), Vector2(r * 0.75, high)], 14, id)
	for k in [0.45, 0.72, 1.0]:
		lathe(at + Vector3(0, high * k, 0), [Vector2(r * 0.8, -0.3), Vector2(r * 1.35, 0.0), Vector2(r * 1.35, 0.2), Vector2(r * 0.7, 0.25)], 14, id)
	chhatri(at + Vector3(0, high + 0.2, 0), r * 0.85, id)
	collide(at + Vector3(0, high / 2.0, 0), Vector3(r * 1.8, high, r * 1.8))

# mehraab wala darwaza: do khambhe aur upar gol arch
func arch(at: Vector3, gap: float, pillar: float, high: float, deep: float, id: String) -> void:
	var half := gap / 2.0
	var spring := high - half - 1.6
	for s in [-1, 1]:
		box(at + Vector3(s * (half + pillar / 2.0), high / 2.0, 0), Vector3(pillar, high, deep), id, true)
	var steps := 10
	for i in steps:
		var x := -half + gap * (i + 0.5) / steps
		var bottom := spring + sqrt(maxf(0.0, half * half - x * x))
		box(at + Vector3(x, (bottom + high) / 2.0, 0), Vector3(gap / steps + 0.02, high - bottom, deep), id)
	box(at + Vector3(0, high + 0.15, 0), Vector3(gap + pillar * 2.0 + 0.6, 0.3, deep + 0.6), id)

func footprint(x: float, z: float, wide: float, deep: float) -> void:
	solids.append(Rect2(x - wide / 2.0, z - deep / 2.0, wide, deep))

# ---------- ghar ----------
# andar ja sakne wala ghar, darwaza +z taraf. roof: 0 = dhalvan, 1 = samtal
func house(x: float, z: float, wide: float, deep: float, wall: String, roof: String, flat := false) -> void:
	var p := ground_at(x, z)
	var high := 3.2
	box(p + Vector3(0, 0.0, 0), Vector3(wide + 0.6, 0.3, deep + 0.6), "stone")
	var door := 2.2
	var side := (wide - door) / 2.0
	box(p + Vector3(0, high / 2.0, -deep / 2.0), Vector3(wide, high, 0.3), wall, true)
	for s in [-1, 1]:
		box(p + Vector3(s * wide / 2.0, high / 2.0, 0), Vector3(0.3, high, deep), wall, true)
		box(p + Vector3(s * (door + side) / 2.0, high / 2.0, deep / 2.0), Vector3(side, high, 0.3), wall, true)
		box(p + Vector3(s * door / 2.0, 1.3, deep / 2.0 + 0.02), Vector3(0.14, 2.6, 0.38), "wood")
	box(p + Vector3(0, high - 0.3, deep / 2.0), Vector3(door, 0.6, 0.3), wall, true)
	# khidkiyan: sheeshe door se bhi dikhen, 3D chaukhat aur palle paas se
	for w in [[Vector3(-(door + side) / 2.0, 0, deep / 2.0), 0.0, 1.3], [Vector3((door + side) / 2.0, 0, deep / 2.0), 0.0, 1.3],
			[Vector3(0, 0, -deep / 2.0), PI, 1.4], [Vector3(wide / 2.0, 0, 0), PI / 2.0, 1.4], [Vector3(-wide / 2.0, 0, 0), -PI / 2.0, 1.4]]:
		var b := Basis(Vector3.UP, w[1])
		var at: Vector3 = p + w[0] + Vector3(0, 1.6, 0)
		pane(at + b * Vector3(0, 0, 0.162), w[2], 1.3, w[1], "glass")
		pane(at + b * Vector3(0, 0, -0.162), w[2], 1.3, w[1] + PI, "glass")
		unit_put("window", at, w[1], Vector3(w[2] / 1.35, 1.0, 1.0))
	# dono palle andar ko khule hue
	for s in [-1, 1]:
		box(p + Vector3(s * (door / 2.0 - 0.04), 1.3, deep / 2.0 - 0.66), Vector3(0.07, 2.5, 1.0), "wood")
		box(p + Vector3(s * (door / 2.0 - 0.1), 1.25, deep / 2.0 - 1.05), Vector3(0.05, 0.16, 0.06), "gold")
		unit_put("pot", p + Vector3(s * (door / 2.0 + 0.26), 0.15, deep / 2.0 + 0.5), 0.0)
	# neeche eenton ki patti, upar safed kinari
	box(p + Vector3(0, 0.5, -deep / 2.0 - 0.17), Vector3(wide + 0.1, 0.72, 0.06), "redstone")
	for s in [-1, 1]:
		box(p + Vector3(s * (wide / 2.0 + 0.17), 0.5, 0), Vector3(0.06, 0.72, deep + 0.1), "redstone")
		box(p + Vector3(s * (door + side) / 2.0, 0.5, deep / 2.0 + 0.17), Vector3(side, 0.72, 0.06), "redstone")
		box(p + Vector3(s * (wide / 2.0 + 0.17), high - 0.16, 0), Vector3(0.09, 0.16, deep + 0.2), "frame")
		box(p + Vector3(0, high - 0.16, s * (deep / 2.0 + 0.17)), Vector3(wide + 0.2, 0.16, 0.09), "frame")
	box(p + Vector3(0, 2.66, deep / 2.0 + 0.17), Vector3(door + 0.34, 0.14, 0.1), "frame")
	if flat:
		box(p + Vector3(0, high + 0.1, 0), Vector3(wide + 0.5, 0.25, deep + 0.5), "concrete", true)
		for s in [-1, 1]:
			box(p + Vector3(s * wide / 2.0, high + 0.55, 0), Vector3(0.25, 0.7, deep + 0.3), wall)
			box(p + Vector3(0, high + 0.55, s * deep / 2.0), Vector3(wide + 0.3, 0.7, 0.25), wall)
	else:
		box(p + Vector3(0, high + 0.05, 0), Vector3(wide + 0.3, 0.15, deep + 0.3), "wood")
		var rise := 1.8
		var run := deep / 2.0 + 0.9
		var slant := sqrt(run * run + rise * rise)
		var tilt := atan2(rise, run)
		for s in [-1, 1]:
			push(box_arrays, Transform3D(Basis(Vector3.RIGHT, s * tilt) * Basis.from_scale(Vector3(wide + 1.2, 0.18, slant)), p + Vector3(0, high + rise / 2.0, s * run / 2.0)), roof)
		# dono sire ki tikoni deewar
		for i in 5:
			var shrink := 1.0 - (i + 0.5) / 5.0
			for s in [-1, 1]:
				box(p + Vector3(s * wide / 2.0, high + rise * (i + 0.5) / 5.0, 0), Vector3(0.24, rise / 5.0 + 0.02, run * 2.0 * shrink * 0.94), wall)
		box(p + Vector3(0, high + rise + 0.08, 0), Vector3(wide + 1.3, 0.2, 0.35), roof)
		# khaprail ki ubhri katarein aur kinare ki lakdi
		for s in [-1, 1]:
			var lean := Basis(Vector3.RIGHT, s * tilt)
			var up: Vector3 = lean * Vector3(0, 0.11, 0)
			for k in 4:
				var t := (k + 0.7) / 4.4
				push(box_arrays, Transform3D(lean * Basis.from_scale(Vector3(wide + 1.22, 0.07, 0.14)), p + Vector3(0, high + rise * (1.0 - t), s * run * t) + up), roof)
			box(p + Vector3(0, high + 0.02, s * (run + 0.02)), Vector3(wide + 1.26, 0.2, 0.09), "wood")
		# baramda
		for s in [-1, 1]:
			box(p + Vector3(s * (wide / 2.0 - 0.2), 1.45, deep / 2.0 + 1.4), Vector3(0.22, 2.9, 0.22), "wood", true)
		box(p + Vector3(0, 2.95, deep / 2.0 + 0.95), Vector3(wide + 0.4, 0.14, 1.9), roof)
	house_trim(p, wide, deep, high, flat)
	furnish(p, wide, deep)
	footprint(x, z, wide, deep)

# bahar ki 3D sajawat: kone ke khambhe, seedhi, chimney / paani ki tanki
func house_trim(p: Vector3, wide: float, deep: float, high: float, flat: bool) -> void:
	for x in [-1, 1]:
		for z in [-1, 1]:
			box(p + Vector3(x * wide / 2.0, high / 2.0, z * deep / 2.0), Vector3(0.44, high, 0.44), "white")
	box(p + Vector3(0, 0.0, deep / 2.0 + 0.55), Vector3(2.8, 0.14, 0.5), "stone")
	if flat:
		var tank := p + Vector3(wide / 4.0, high + 0.2, -deep / 4.0)
		lathe(tank, [Vector2(0.7, 0.0), Vector2(0.7, 1.1), Vector2(0.55, 1.25), Vector2(0.05, 1.3)], 12, "dark")
	else:
		var stack := p + Vector3(wide / 4.0, high + 1.4, -deep / 4.0)
		box(stack, Vector3(0.6, 1.3, 0.6), "red")
		box(stack + Vector3(0, 0.72, 0), Vector3(0.78, 0.14, 0.78), "stone")

# ek jaisi cheez ko har jagah dobara na banao: MultiMesh se ek saath
func unit_put(name: String, at: Vector3, turn: float, size := Vector3.ONE) -> void:
	var cx := floori((at.x - ORIGIN.x) / CHUNK)
	var cz := floori(at.z / CHUNK)
	var key := "%s|%d|%d" % [name, cx, cz]
	if not unit_spots.has(key):
		unit_spots[key] = {"name": name, "at": ORIGIN + Vector3((cx + 0.5) * CHUNK, 0, (cz + 0.5) * CHUNK), "list": []}
	unit_spots[key].list.append(Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(size), at - unit_spots[key].at))

# kai boxon ko jodkar ek mesh: parts = [[material, jagah, naap], ...]
func unit_mesh(parts: Array) -> ArrayMesh:
	var by := {}
	for part in parts:
		if not by.has(part[0]): by[part[0]] = []
		by[part[0]].append(part)
	var cube := BoxMesh.new()
	var mesh := ArrayMesh.new()
	for id in by:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part in by[id]:
			tool.append_from(cube, 0, Transform3D(Basis.from_scale(part[2]), part[1]))
		tool.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, mats[id])
	return mesh

func make_units() -> void:
	var window: Array = []
	for s in [-1, 1]:
		window.append(["frame", Vector3(s * 0.675, 0, 0.2), Vector3(0.1, 1.4, 0.1)])
		window.append(["frame", Vector3(0, s * 0.65, 0.2), Vector3(1.45, 0.1, 0.1)])
		window.append(["frame", Vector3(s * 0.675, 0, -0.18), Vector3(0.08, 1.38, 0.06)])
		window.append(["frame", Vector3(0, s * 0.65, -0.18), Vector3(1.43, 0.08, 0.06)])
		window.append(["green", Vector3(s * 0.85, 0, 0.2), Vector3(0.3, 1.3, 0.06)])
		for y in [-0.36, 0.0, 0.36]:
			window.append(["wood", Vector3(s * 0.85, y, 0.24), Vector3(0.24, 0.05, 0.03)])
	window.append(["frame", Vector3(0, 0, 0.18), Vector3(0.05, 1.3, 0.04)])
	window.append(["frame", Vector3(0, 0.12, 0.18), Vector3(1.35, 0.05, 0.04)])
	window.append(["wood", Vector3(0, -0.72, 0.26), Vector3(1.66, 0.12, 0.24)])
	window.append(["concrete", Vector3(0, 0.77, 0.32), Vector3(1.86, 0.1, 0.4)])
	units["window"] = unit_mesh(window)
	units["pot"] = unit_mesh([["tile_red", Vector3(0, 0.18, 0), Vector3(0.3, 0.36, 0.3)], ["tile_red", Vector3(0, 0.38, 0), Vector3(0.4, 0.07, 0.4)],
		["green", Vector3(0, 0.6, 0), Vector3(0.4, 0.38, 0.4)], ["green", Vector3(0.05, 0.84, -0.03), Vector3(0.24, 0.2, 0.24)]])

func place_units() -> void:
	for key in unit_spots:
		var group: Dictionary = unit_spots[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = units[group.name]
		var list: Array = group.list
		mm.instance_count = list.size()
		for i in list.size(): mm.set_instance_transform(i, list[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.position = group.at
		node.visibility_range_end = 160.0
		node.set_meta("far", true)  # inki parchhai nahi (phone tez chale)
		add_child(node)
	unit_spots.clear()

# ghar ke andar: palang, almari, mez-stool, dari
func furnish(p: Vector3, wide: float, deep: float) -> void:
	var left := -wide / 2.0 + 0.95
	var back := -deep / 2.0 + 1.25
	box(p + Vector3(0, 0.17, 0.3), Vector3(2.6, 0.03, 1.8), "tile_red")
	box(p + Vector3(left, 0.42, back), Vector3(1.3, 0.34, 2.0), "wood", true)
	box(p + Vector3(left, 0.66, back + 0.12), Vector3(1.2, 0.16, 1.7), "sky")
	box(p + Vector3(left, 0.78, back - 0.72), Vector3(0.9, 0.14, 0.36), "cream")
	box(p + Vector3(left, 0.85, back - 1.02), Vector3(1.34, 0.9, 0.1), "wood")
	var right := wide / 2.0 - 0.6
	box(p + Vector3(right - 0.2, 1.15, -deep / 2.0 + 0.5), Vector3(1.2, 2.0, 0.55), "wood", true)
	for s in [-0.08, 0.08]:
		box(p + Vector3(right - 0.2 + s, 1.15, -deep / 2.0 + 0.8), Vector3(0.05, 0.3, 0.05), "stone")
	var table := p + Vector3(right - 0.45, 0, 0.55)
	box(table + Vector3(0, 0.85, 0), Vector3(1.0, 0.08, 1.0), "wood", true)
	box(table + Vector3(0, 0.5, 0), Vector3(0.14, 0.7, 0.14), "wood")
	for s in [-0.85, 0.85]:
		box(table + Vector3(0, 0.42, s), Vector3(0.45, 0.08, 0.45), "tile_green")
		box(table + Vector3(0, 0.27, s), Vector3(0.1, 0.26, 0.1), "wood")

func hut(x: float, z: float, wall: String) -> void:
	var p := ground_at(x, z)
	box(p + Vector3(0, 1.4, 0), Vector3(5.0, 2.8, 4.2), wall, true)
	pane(p + Vector3(-1.2, 1.1, 2.12), 1.3, 2.2, 0.0, "door")
	pane(p + Vector3(1.3, 1.6, 2.12), 1.2, 1.1, 0.0, "window")
	pane(p + Vector3(2.52, 1.6, 0), 1.2, 1.1, PI / 2.0, "window")
	pane(p + Vector3(-2.52, 1.6, 0), 1.2, 1.1, -PI / 2.0, "window")
	lathe(p + Vector3(0, 2.7, 0), [Vector2(4.2, 0), Vector2(2.2, 1.3), Vector2(0.05, 2.5)], 10, "thatch")
	footprint(x, z, 5.0, 4.2)

func city_block(kind: int, x: float, z: float, turn: float) -> void:
	var source: Node3D = CITY[kind].instantiate()
	var found: MeshInstance3D = source.find_children("*", "MeshInstance3D", true, false)[0]
	var node := MeshInstance3D.new()
	node.mesh = found.mesh
	source.free()
	var bounds := node.mesh.get_aabb()
	var b := Basis(Vector3.UP, turn)
	var mid := bounds.get_center()
	mid.y = 0
	var p := ground_at(x, z)
	node.transform = Transform3D(b, p - b * mid)
	add_child(node)
	var size := (b * bounds.size).abs()
	collide(p + Vector3(0, size.y / 2.0, 0), size)
	footprint(x, z, size.x, size.z)

# ---------- jagahein ----------
func sheher() -> void:
	box(ORIGIN + Vector3(0, -0.02, 0), Vector3(96, 0.1, 96), "paving")
	for x in [-1, 1]:
		for z in [-1, 1]:
			city_block(2, x * 16.0, z * 16.0, 0.0 if z < 0 else PI)
			city_block(1, x * 36.0, z * 17.0, 0.0 if z < 0 else PI)
			city_block(0, x * 19.0, z * 38.0, -x * PI / 2.0)
	# ghanta ghar
	var p := ground_at(-10.0, -10.0)
	box(p + Vector3(0, 6.0, 0), Vector3(3.2, 12.0, 3.2), "peach", true)
	for y in [4.0, 8.0, 12.0]: box(p + Vector3(0, y, 0), Vector3(3.8, 0.35, 3.8), "white")
	for i in 4:
		var out := Basis(Vector3.UP, i * PI / 2.0) * Vector3(0, 0, 1.63)
		lathe_clock(p + Vector3(0, 10.2, 0) + out, i * PI / 2.0)
	chhatri(p + Vector3(0, 12.2, 0), 1.6, "white")
	footprint(-10.0, -10.0, 3.2, 3.2)

func lathe_clock(at: Vector3, turn: float) -> void:
	box(at, Vector3(1.6, 1.6, 0.06), "paint", false, turn)
	var front := Basis(Vector3.UP, turn) * Vector3(0, 0, 0.05)
	box(at + front + Vector3(0, 0.25, 0), Vector3(0.1, 0.6, 0.02), "dark", false, turn)
	box(at + front, Vector3(0.1, 0.1, 0.02), "dark", false, turn)

# bada gumbad wala mahal; wall = deewar ka rang, cap = gumbad ka rang
func palace(x: float, z: float, wall: String, cap: String) -> void:
	var c := ground_at(x, z)
	box(c + Vector3(0, 0.6, 0), Vector3(34, 1.2, 30), wall, true)
	for i in 4:  # seedhiyan
		box(c + Vector3(0, 0.15 + i * 0.28, -17.0 + i * 0.7), Vector3(8.0, 0.3, 2.4), wall, true)
	box(c + Vector3(0, 6.2, 0), Vector3(17, 10, 15), wall, true)
	box(c + Vector3(0, 11.5, 0), Vector3(18, 0.7, 16), wall)
	for turn in [0.0, PI / 2.0, PI, PI * 1.5]:
		var b := Basis(Vector3.UP, turn)
		var depth := 7.56 if turn == 0.0 or turn == PI else 8.56
		# beech ki badi mehraab aur dono taraf jharokhe
		box(c + b * Vector3(0, 4.7, depth), Vector3(4.4, 7.0, 0.1), "dark", false, turn)
		lathe(c + b * Vector3(0, 8.2, depth - 0.45), [Vector2(2.2, 0), Vector2(1.6, 1.3), Vector2(0.05, 2.2)], 12, "dark")
		for s in [-1, 1]:
			for y in [3.6, 8.0]:
				box(c + b * Vector3(s * 5.2, y, depth), Vector3(2.2, 3.0, 0.1), "dark", false, turn)
				box(c + b * Vector3(s * 5.2, y + 1.7, depth + 0.1), Vector3(2.8, 0.25, 0.5), wall, false, turn)
	lathe(c + Vector3(0, 11.8, 0), [Vector2(5.4, 0), Vector2(5.4, 3.0), Vector2(5.7, 3.3), Vector2(5.0, 3.4)], 20, wall)
	dome(c + Vector3(0, 15.1, 0), 5.2, cap)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			chhatri(c + Vector3(sx * 6.4, 11.8, sz * 5.4), 1.6, cap)
			minar(c + Vector3(sx * 15.5, 1.2, sz * 13.5), 15.0, 1.1, wall)
	footprint(x, z, 34.0, 30.0)

func mandir() -> void:
	var c := ground_at(200.0, -268.0)
	box(c + Vector3(0, 0.5, 0), Vector3(20, 1.0, 22), "stone", true)
	for i in 3: box(c + Vector3(0, 0.17 + i * 0.3, 12.6 - i * 0.6), Vector3(7, 0.34, 1.4), "stone", true)
	box(c + Vector3(0, 4.0, -4.0), Vector3(8, 6.0, 8), "sandstone", true)
	var spire: Array = []
	for i in 9:
		var r := 4.6 * (1.0 - pow(i / 9.0, 1.7))
		spire.append(Vector2(r, i * 1.45))
		spire.append(Vector2(r * 0.9, i * 1.45 + 0.9))
	spire.append(Vector2(0.4, 13.2))
	lathe(c + Vector3(0, 7.0, -4.0), spire, 12, "peach")
	dome(c + Vector3(0, 19.9, -4.0), 1.0, "gold")
	box(c + Vector3(0, 23.0, -4.0), Vector3(0.1, 3.0, 0.1), "metal")
	box(c + Vector3(0.8, 24.0, -4.0), Vector3(1.5, 0.8, 0.05), "orange")
	for x in [-3.6, -1.6, 1.6, 3.6]:
		for z in [2.0, 6.0]:
			lathe(c + Vector3(x, 1.0, z), [Vector2(0.45, 0), Vector2(0.28, 0.4), Vector2(0.28, 3.6), Vector2(0.5, 4.0)], 10, "sandstone")
	box(c + Vector3(0, 5.2, 4.0), Vector3(9, 0.4, 6), "sandstone")
	dome(c + Vector3(0, 5.4, 4.0), 2.4, "peach")
	pane(c + Vector3(0, 2.4, 0.06), 2.0, 2.8, 0.0, "door")
	footprint(200.0, -272.0, 8.0, 8.0)

func registan() -> void:
	var c := ground_at(-354.0, -94.0)
	for s in [-1, 1]:
		box(c + Vector3(s * 14.0, 3.0, 0), Vector3(1.4, 6.0, 24), "sandstone", true)
		for t in [-1, 1]:
			var at := c + Vector3(s * 14.0, 0, t * 12.0)
			lathe(at, [Vector2(3.4, 0), Vector2(2.7, 7.5), Vector2(3.2, 8.0), Vector2(3.2, 8.8), Vector2(0.05, 8.9)], 12, "sandstone")
			collide(at + Vector3(0, 4.0, 0), Vector3(5.0, 8.0, 5.0))
		box(c + Vector3(s * 9.0, 3.0, 12.0), Vector3(10, 6.0, 1.4), "sandstone", true)
	box(c + Vector3(0, 3.0, -12.0), Vector3(28, 6.0, 1.4), "sandstone", true)
	arch(c + Vector3(0, 0, 12.0), 5.0, 1.6, 8.0, 2.0, "sandstone")
	house(-354.0, -98.0, 10.0, 7.0, "mud", "tile_red", true)
	for at in [[-322.0, -78.0], [-330.0, -100.0], [-354.0, -64.0], [-368.0, -72.0], [-300.0, -62.0], [-360.0, -42.0]]:
		house(at[0], at[1], 7.0, 6.0, "mud", "tile_red", true)

func himgiri() -> void:
	for at in [[-56.0, -340.0], [-26.0, -334.0], [-54.0, -356.0], [-24.0, -356.0], [-40.0, -368.0], [-64.0, -326.0]]:
		house(at[0], at[1], 7.0, 6.0, "planks", "tile_snow")

func khet_gaon() -> void:
	var i := 0
	for at in [[-350.0, 264.0], [-322.0, 255.0], [-352.0, 286.0], [-326.0, 290.0], [-340.0, 304.0], [-312.0, 278.0]]:
		house(at[0], at[1], 8.0, 6.0, ["cream", "peach", "mint"][i % 3], "tile_red")
		i += 1
	# khet
	for k in 3:
		var at := Vector2(-368.0, 240.0 + k * 18.0) if k < 2 else Vector2(-306.0, 304.0)
		var p := ground_at(at.x, at.y)
		box(p, Vector3(14, 0.16, 12), "dirt")
		for row in 6:
			box(p + Vector3(0, 0.3, -5.0 + row * 2.0), Vector3(13, 0.45, 0.5), "yellow" if k == 1 else "green")

func bandargah() -> void:
	var i := 0
	for at in [[22.0, 908.0], [48.0, 906.0], [20.0, 924.0], [50.0, 924.0], [34.0, 934.0], [6.0, 916.0]]:
		hut(at[0], at[1], ["mint", "peach", "sky"][i % 3])
		i += 1
	# lakdi ka ghaat samundar mein
	for k in 3:
		var x := 8.0 + k * 24.0
		for n in 12:
			var z := 940.0 + n * 3.2
			box(Vector3(ORIGIN.x + x, 0.0, z), Vector3(4.0, 0.25, 3.1), "planks", true)
			if n % 3 == 0:
				for s in [-1, 1]:
					box(Vector3(ORIGIN.x + x + s * 1.9, -0.6, z), Vector3(0.35, 2.2, 0.35), "wood")
		var boat := Vector3(ORIGIN.x + x + 6.0, -0.15, 968.0 + k * 3.0)
		box(boat, Vector3(2.4, 0.8, 7.0), ["blue", "orange", "green"][k])
		box(boat + Vector3(0, 0.5, 0), Vector3(1.8, 0.25, 5.6), "planks")
		box(boat + Vector3(0, 2.4, 0), Vector3(0.14, 4.0, 0.14), "wood")

func hawai_adda() -> void:
	var run := ground_at(351.0, -96.0)
	box(run + Vector3(0, 0.02, 0), Vector3(18, 0.1, 170), "asphalt")
	for i in 20:
		box(run + Vector3(0, 0.09, -76.0 + i * 8.0), Vector3(0.5, 0.02, 4.0), "paint")
	for end in [-1, 1]:
		for k in range(-3, 4):
			box(run + Vector3(k * 2.2, 0.09, end * 80.0), Vector3(1.1, 0.02, 7.0), "paint")
	box(ground_at(325.0, -96.0), Vector3(30, 0.1, 90), "paving")
	# gol chhat wale hangar
	for z in [-132.0, -110.0]:
		var p := ground_at(319.0, z)
		for i in 9:
			var a := PI * (i + 0.5) / 9.0
			var piece := Vector3(12.0, 0.2, 9.0 * PI / 9.0 + 0.15)
			push(box_arrays, Transform3D(Basis(Vector3.RIGHT, a - PI / 2.0) * Basis.from_scale(piece), p + Vector3(0, sin(a) * 6.0, cos(a) * 9.0 * 1.0)), "metal")
		box(p + Vector3(-5.8, 2.6, 0), Vector3(0.3, 5.2, 14.0), "concrete", true)
		footprint(313.0, z, 1.0, 14.0)
	# control tower
	var t := ground_at(333.0, -62.0)
	lathe(t, [Vector2(2.6, 0), Vector2(1.7, 14.0), Vector2(3.4, 15.0), Vector2(3.4, 15.4)], 12, "cream")
	lathe(t + Vector3(0, 15.4, 0), [Vector2(3.0, 0), Vector2(3.3, 2.2)], 12, "dark")
	lathe(t + Vector3(0, 17.6, 0), [Vector2(3.9, 0), Vector2(3.6, 0.4), Vector2(0.05, 1.4)], 12, "tile_red")
	collide(t + Vector3(0, 8.0, 0), Vector3(4.0, 16.0, 4.0))
	footprint(333.0, -62.0, 4.0, 4.0)
	# khada hawai jahaz
	var j := ground_at(332.0, -94.0)
	box(j + Vector3(0, 2.2, 0), Vector3(2.2, 2.0, 13.0), "paint", true)
	box(j + Vector3(0, 2.0, -7.2), Vector3(1.4, 1.3, 1.6), "paint")
	box(j + Vector3(0, 2.0, 0.5), Vector3(14.0, 0.25, 2.6), "paint")
	box(j + Vector3(0, 2.6, 5.8), Vector3(5.0, 0.2, 1.4), "paint")
	box(j + Vector3(0, 4.2, 5.8), Vector3(0.25, 3.0, 1.6), "orange")
	box(j + Vector3(0, 2.6, -5.6), Vector3(2.26, 0.6, 1.4), "dark")
	for x in [-1.2, 1.2]: box(j + Vector3(x, 0.6, 0.8), Vector3(0.5, 1.2, 0.5), "dark")
	footprint(332.0, -94.0, 2.4, 14.0)

func godam() -> void:
	var colors := ["blue", "orange", "green", "red"]
	for row in 3:
		for k in 4:
			var x := 373.0 + k * 8.0
			var z := 128.0 + row * 11.0
			var p := ground_at(x, z)
			var floors := 1 + (row * 3 + k) % 2
			for f in floors:
				box(p + Vector3(0, 1.3 + f * 2.6, 0), Vector3(2.6, 2.6, 6.4), colors[(row + k + f) % 4], true)
				for r in 7:
					box(p + Vector3(0, 1.3 + f * 2.6, -2.7 + r * 0.9), Vector3(2.68, 2.3, 0.14), "metal")
			footprint(x, z, 2.6, 6.4)

# chhote gaon-bazaar, aur maidan mein akele ghar, patthar, peti
func village(x: float, z: float, style: int) -> void:
	var walls := ["cream", "peach", "mint", "sky"]
	var k := 0
	for off in [[-18.0, -14.0], [0.0, -18.0], [18.0, -14.0], [-18.0, 6.0], [18.0, 6.0], [-8.0, 20.0], [12.0, 20.0]]:
		var hx: float = x + off[0]
		var hz: float = z + off[1]
		if road_distance(hx, hz) > 8.0 and river(hx, hz) > 16.0 and level(hx, hz):
			house(hx, hz, 7.0, 6.0, walls[(style + k) % 4], "tile_red" if (style + k) % 3 else "tile_green", (style + k) % 5 == 0)
		k += 1

# ghar sirf samtal zameen par (dhalan par hawa mein latakta tha)
func level(x: float, z: float) -> bool:
	var low := 9999.0
	var high := -9999.0
	for dx in [-5.0, 0.0, 5.0]:
		for dz in [-4.0, 0.0, 4.0]:
			var y := height(ORIGIN.x + x + dx, z + dz)
			low = minf(low, y)
			high = maxf(high, y)
	return high - low < 0.9

func scattered() -> void:
	for v in range(FIRST_VILLAGE, PLACES.size()):
		village(PLACES[v][1], PLACES[v][2], v)
	var placed := 0
	for n in 2000:
		var x := rng.randf_range(-890.0, 890.0)
		var z := rng.randf_range(-800.0, 880.0)
		if road_distance(x, z) < 9.0 or river(x, z) < 18.0 or on_grounds(x, z, 10.0) or blocked(ORIGIN.x + x, z, 12.0) or not level(x, z): continue
		house(x, z, 7.0, 6.0, ["cream", "peach", "mint", "sky"][placed % 4], "tile_red" if placed % 3 else "tile_green")
		placed += 1
		if placed >= 160: break
	for n in 2800:
		var x := rng.randf_range(-890.0, 890.0)
		var z := rng.randf_range(-820.0, 890.0)
		if road_distance(x, z) < 5.0 or river(x, z) < 10.0 or on_grounds(x, z) or blocked(ORIGIN.x + x, z, 2.0): continue
		var p := ground_at(x, z)
		if n % 2: box(p + Vector3(0, 0.55, 0), Vector3(1.3, 1.3, 1.3), "planks", true, rng.randf() * TAU)
		else: box(p + Vector3(0, 0.45, 0), Vector3(2.6, 1.3, 0.5), "stone", true, rng.randf() * TAU)

# sadak: zameen par bichhi patti
func roads() -> void:
	for line in ROADS:
		for s in range(0, line.size() - 2, 2):
			var a := Vector2(line[s], line[s + 1])
			var b := Vector2(line[s + 2], line[s + 3])
			var along := b - a
			var count := maxi(1, int(along.length() / 3.0))
			var side := along.normalized().orthogonal() * 3.2
			var v := PackedVector3Array()
			var n := PackedVector3Array()
			var t := PackedVector2Array()
			var index := PackedInt32Array()
			for i in count + 1:
				var mid := a + along * (float(i) / count)
				for k in 3:
					var p := mid + side * (k - 1.0)
					v.append(ground_at(p.x, p.y) + Vector3(0, 0.12, 0) - ground_at(mid.x, mid.y))
					n.append(Vector3.UP)
					t.append(Vector2(k, i))
			for i in count:
				for k in 2:
					var q := i * 3 + k
					for tri in [[q, q + 3, q + 4], [q, q + 4, q + 1]]:
						var i0: int = tri[0]
						var i1: int = tri[1]
						var i2: int = tri[2]
						var mid0 := a + along * (float(i0 / 3) / count)
						var mid1 := a + along * (float(i1 / 3) / count)
						var mid2 := a + along * (float(i2 / 3) / count)
						var p0 := v[i0] + ground_at(mid0.x, mid0.y)
						var p1 := v[i1] + ground_at(mid1.x, mid1.y)
						var p2 := v[i2] + ground_at(mid2.x, mid2.y)
						if (p1 - p0).cross(p2 - p0).y > 0.0:
							var swap := i1
							i1 = i2
							i2 = swap
						index.append(i0)
						index.append(i1)
						index.append(i2)
			for i in count + 1:
				var mid := a + along * (float(i) / count)
				var base := ground_at(mid.x, mid.y)
				for k in 3:
					v[i * 3 + k] += base
				# pul ki railing
				if river(mid.x, mid.y) < 8.0:
					for e in [-1, 1]:
						var p: Vector2 = mid + side * (1.05 * e)
						box(Vector3(ORIGIN.x + p.x, base.y + 0.6, p.y), Vector3(0.3, 1.2, 0.3), "stone")
						box(Vector3(ORIGIN.x + p.x, base.y + 1.15, p.y), Vector3(0.18, 0.14, 3.2), "stone", false, atan2(along.x, along.y))
				# beech ki peeli lakeer
				if i % 2 == 0:
					box(base + Vector3(0, 0.15, 0), Vector3(0.18, 0.02, 1.6), "yellow", false, atan2(along.x, along.y))
			# vertex pehle se world jagah par hain
			var key := "road|%d|%d" % [s, batches.size()]
			batches[key] = {"id": "asphalt", "v": v, "n": n, "t": t, "i": index}

# ---------- ped paudhe ----------
func put(id: String, p: Vector3, size: float, chunk := CHUNK) -> void:
	var cx := floori((p.x - ORIGIN.x) / chunk)
	var cz := floori(p.z / chunk)
	var key := "%s|%d|%d" % [id, cx, cz]
	if not plant_spots.has(key):
		plant_spots[key] = {"id": id, "at": ORIGIN + Vector3((cx + 0.5) * chunk, 0, (cz + 0.5) * chunk), "list": []}
	var turn := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size * rng.randf_range(0.8, 1.2))
	plant_spots[key].list.append(Transform3D(turn, p - plant_spots[key].at))

static func on_grounds(x: float, z: float, margin := 0.0) -> bool:
	for rect: Rect2 in GROUNDS:
		if rect.grow(margin).has_point(Vector2(x, z)): return true
	return false

func open_ground(x: float, z: float, margin: float) -> bool:
	if on_grounds(x, z, margin): return false
	return road_distance(x, z) > 4.5 + margin and river(x, z) > 7.0 + margin and not blocked(ORIGIN.x + x, z, margin) and not (absf(x) < 49.0 and absf(z) < 49.0)

func nature() -> void:
	for i in 13000:
		var x := rng.randf_range(-935.0, 935.0)
		var z := rng.randf_range(-935.0, 935.0)
		if not open_ground(x, z, 1.5): continue
		var p := ground_at(x, z)
		if desert_amount(x, z) > 0.5:
			if i % 3 == 0: put("cactus", p, 1.0)
			elif i % 5 == 0: put("rock", p, 1.2)
			continue
		var tree := "broad_a" if i % 2 else "broad_b"
		if snow_amount(z, p.y) > 0.5: tree = "pine_snow"
		elif p.y > 9.0 or (x < -80.0 and z < -220.0): tree = "pine"
		elif absf(x) > 890.0 or z > 860.0: tree = "palm"
		if tree.begins_with("broad") and sin(x * 0.021) * cos(z * 0.017) > 0.55: tree = "broad_c"
		put(tree, p, 1.0)
		collide(p + Vector3(0, 1.2, 0), Vector3(0.45, 2.4, 0.45))
	for i in 4200:
		var x := rng.randf_range(-945.0, 945.0)
		var z := rng.randf_range(-945.0, 945.0)
		if not open_ground(x, z, 0.5): continue
		var p := ground_at(x, z)
		if desert_amount(x, z) > 0.5 or snow_amount(z, p.y) > 0.5 or i % 3 == 0: put("rock", p, rng.randf_range(0.5, 1.6))
		else: put("bush", p, 1.1)
	for i in 48000:
		var x := rng.randf_range(-920.0, 920.0)
		var z := rng.randf_range(-920.0, 920.0)
		if not open_ground(x, z, 0.0) or desert_amount(x, z) > 0.2: continue
		var p := ground_at(x, z)
		if snow_amount(z, p.y) < 0.3: put("tuft", p, 1.2, 40.0)

func plant() -> void:
	var meshes := {}
	for key in plant_spots:
		var group: Dictionary = plant_spots[key]
		var id: String = group.id
		if not meshes.has(id):
			if id.begins_with("pine") or id.begins_with("broad"):
				meshes[id] = Trees.mesh(id)
			else:
				var source: Node = PLANTS[id].instantiate()
				var found: MeshInstance3D = source.find_children("*", "MeshInstance3D", true, false)[0]
				meshes[id] = found.mesh
				source.free()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[id]
		var list: Array = group.list
		mm.instance_count = list.size()
		for i in list.size(): mm.set_instance_transform(i, list[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		if id.begins_with("pine") or id.begins_with("broad"):
			var far_mm := MultiMesh.new()
			far_mm.transform_format = MultiMesh.TRANSFORM_3D
			far_mm.mesh = Trees.mesh(id, true)
			far_mm.instance_count = list.size()
			for i in list.size(): far_mm.set_instance_transform(i, list[i])
			var far := MultiMeshInstance3D.new()
			far.multimesh = far_mm
			far.position = group.at
			far.set_meta("far", true)
			far.visibility_range_begin = 110.0
			far.visibility_range_end = 600.0
			add_child(far)
		node.position = group.at
		# door wali cheezein na banao (phone tez chale)
		if id == "tuft":
			node.set_meta("detail", true)
			node.visibility_range_end = 70.0
		elif id == "bush" or id == "rock":
			node.visibility_range_end = 150.0
		else:
			node.visibility_range_end = 110.0
		add_child(node)

func finish() -> void:
	for key in batches:
		var g: Dictionary = batches[key]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		var verts: PackedVector3Array = g.v
		var mid := Vector3.ZERO
		for p in verts: mid += p
		mid /= maxi(1, verts.size())
		for k in verts.size(): verts[k] -= mid
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = g.n
		arrays[Mesh.ARRAY_TEX_UV] = g.t
		arrays[Mesh.ARRAY_INDEX] = g.i
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = mats[g.id]
		node.position = mid
		node.visibility_range_end = 1600.0 if g.get("far", false) else 700.0
		add_child(node)
	batches.clear()

# ---------- zameen aur paani ----------
const LAND := """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D detail : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
varying vec3 wn;
float h(vec2 p){ return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 p){
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
float ridge(vec2 p){ return 1.0 - abs(n(p) * 2.0 - 1.0); }
float crag(vec2 p){ return ridge(p * 0.11) * 0.65 + ridge(p * 0.37 + 17.0) * 0.35; }
void vertex(){
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
void fragment(){
	vec3 nn = normalize(wn);
	float big = n(wp.xz * 0.035);
	float mid = n(wp.xz * 0.23);
	float fine = n(wp.xz * 1.7);
	float grass = mix(dot(texture(detail, wp.xz * 0.27).rgb, vec3(0.333)), dot(texture(detail, wp.xz * 0.043).rgb, vec3(0.333)), 0.4) * 1.5;
	vec3 c = COLOR.rgb * (0.74 + 0.34 * big + 0.2 * mid + 0.08 * fine) * mix(grass, 1.0, COLOR.a);
	// sookhi ghaas aur mitti ke dhabbe
	float patch_amount = smoothstep(0.58, 0.82, n(wp.xz * 0.075 + 31.0)) * (1.0 - COLOR.a) * step(COLOR.b, 0.5);
	c = mix(c, vec3(0.36, 0.29, 0.15) * (0.8 + 0.4 * fine), patch_amount * 0.65);
	c = mix(c, COLOR.rgb * texture(sand, wp.xz * 0.17).rgb * 1.1, COLOR.a);
	// chattan: dhalan aur unchai par, parton aur daraaron ke saath
	float steep = smoothstep(0.10, 0.28, 1.0 - abs(nn.y) + (mid - 0.5) * 0.1);
	float high = smoothstep(14.0, 30.0, wp.y + big * 8.0);
	float rocky = max(steep, high * 0.85);
	vec3 w = abs(nn); w /= (w.x + w.y + w.z);
	float grain = dot(texture(stone, wp.zy * 0.09).rgb * w.x + texture(stone, wp.xz * 0.09).rgb * w.y + texture(stone, wp.xy * 0.09).rgb * w.z, vec3(0.333));
	float strata = n(vec2(wp.y * 0.62 + big * 3.0, (wp.x + wp.z) * 0.02));
	float gully = ridge(vec2((wp.x + wp.z) * 0.085 + big * 2.0, (wp.x - wp.z) * 0.014));
	vec3 rock = mix(vec3(0.17, 0.15, 0.14), vec3(0.50, 0.41, 0.31), strata) * (0.42 + grain * 1.05) * (0.8 + 0.4 * mid) * (0.68 + 0.42 * gully);
	float moss = smoothstep(0.48, 0.72, n(wp.xz * 0.06 + 9.0)) * (1.0 - smoothstep(22.0, 46.0, wp.y)) * (1.0 - steep * 0.55);
	rock = mix(rock, vec3(0.11, 0.20, 0.07) * (0.65 + 0.7 * fine), moss * 0.8);
	c = mix(c, rock, rocky);
	// barf: unchi choti par, daraaron mein dhaariyan
	float cold = max(1.0 - smoothstep(-350.0, -280.0, wp.z + (big - 0.5) * 60.0), smoothstep(32.0, 50.0, wp.y + (mid - 0.5) * 14.0));
	float snow = cold * smoothstep(0.54, 0.80, nn.y + (mid - 0.5) * 0.22 - (gully - 0.6) * 0.3);
	c = mix(c, mix(vec3(0.62, 0.70, 0.84), vec3(0.88, 0.90, 0.93), smoothstep(0.2, 0.8, mid + 0.2 * fine)), snow);
	ALBEDO = c;
	ROUGHNESS = 0.96;
	float bump = rocky * (1.0 - snow * 0.65) * (1.0 - smoothstep(140.0, 460.0, length(VERTEX)));
	if (bump > 0.01) {
		float c0 = crag(wp.xz);
		vec3 rough_n = normalize(nn + vec3(c0 - crag(wp.xz + vec2(0.7, 0.0)), 0.0, c0 - crag(wp.xz + vec2(0.0, 0.7))) * 2.4 * bump);
		NORMAL = normalize((VIEW_MATRIX * vec4(rough_n, 0.0)).xyz);
	}
}
"""
const SEA := """
shader_type spatial;
uniform sampler2D depth_map : filter_linear, repeat_disable;
uniform vec3 sun_dir = vec3(-0.533, 0.5, 0.682);
varying vec3 wp;
float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p){
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
vec2 wave(vec2 p, vec2 dir, float len, float steep, float travel){
	return dir * steep * cos((dot(p, dir) - travel) * 6.28318 / len);
}
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	vec2 p = wp.xz;
	// door ki lehrein sapaat: upar se chhalle (moire) nahi bante
	float calm = 1.0 - smoothstep(50.0, 380.0, length(VERTEX));
	vec2 g = wave(p, vec2(0.93, 0.37), 11.0, 0.05, TIME * 2.6) + wave(p, vec2(-0.44, 0.90), 6.3, 0.048, TIME * 2.1) + wave(p, vec2(0.21, -0.98), 3.4, 0.042, TIME * 1.7);
	vec2 q = p * 0.8 + vec2(TIME * 0.5, TIME * 0.3);
	vec2 r = p * 1.9 - vec2(TIME * 0.45, -TIME * 0.6);
	float base = noise(q) + 0.5 * noise(r);
	g += vec2(noise(q + vec2(0.25, 0.0)) + 0.5 * noise(r + vec2(0.25, 0.0)) - base, noise(q + vec2(0.0, 0.25)) + 0.5 * noise(r + vec2(0.0, 0.25)) - base) * 0.6;
	g *= mix(0.12, 1.0, calm);
	vec3 wave_n = normalize(vec3(-g.x, 1.0, -g.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(wave_n, 0.0)).xyz);
	// gehrai: kinare par halka firozi, beech mein gehra neela
	float land = texture(depth_map, ((p - vec2(1200.0, 0.0) + 960.0) / 6.0 + 0.5) / 321.0).r * 8.0 - 4.0;
	vec2 off = abs(p - vec2(1200.0, 0.0));
	float depth = mix(max(-0.45 - land, 0.0), 6.0, smoothstep(956.0, 1050.0, max(off.x, off.y)));
	vec3 c = mix(vec3(0.36, 0.44, 0.30), vec3(0.015, 0.40, 0.40), smoothstep(0.02, 0.45, depth));
	c = mix(c, vec3(0.004, 0.17, 0.30), smoothstep(0.4, 1.25, depth));
	c = mix(c, vec3(0.002, 0.065, 0.17), smoothstep(1.3, 5.5, depth));
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	c = mix(c, vec3(0.34, 0.54, 0.80), fres * 0.6);
	// kinare ka jhaag
	float shore = 1.0 - smoothstep(0.0, 0.28, depth);
	float lace = noise(p * 1.4 + vec2(TIME * 0.35, -TIME * 0.22)) + 0.5 * noise(p * 3.7 - TIME * 0.4);
	float band = 0.5 + 0.5 * sin(depth * 26.0 + TIME * 2.2 + noise(p * 0.2) * 6.0);
	float foam = shore * smoothstep(0.78, 1.08, lace + band * 0.55);
	ALBEDO = mix(c, vec3(0.86, 0.90, 0.92), foam);
	ROUGHNESS = mix(0.09, 0.6, foam);
	METALLIC = 0.15;
	// dhoop ki chamak (jhilmil)
	vec3 look = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float s = max(dot(reflect(-look, wave_n), sun_dir), 0.0);
	float spark = smoothstep(0.62, 0.8, noise(p * 5.0 + vec2(TIME * 2.1, -TIME * 1.3)));
	EMISSION = vec3(1.0, 0.84, 0.52) * (pow(s, 70.0) * 0.22 + pow(s, 600.0) * 3.0 + pow(s, 30.0) * spark * 0.7 * calm) * (1.0 - foam);
}
"""
# tapu ke bahar door tak pahadon ki qataarein (sirf dikhne ke liye)
const RANGE := """
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
uniform float snowy = 0.0;
uniform vec3 sun_dir = vec3(-0.533, 0.5, 0.682);
uniform vec3 haze : source_color = vec3(0.67, 0.79, 0.93);
varying vec3 wp;
varying vec3 wn;
float h(vec2 p){ return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 p){
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; }
void fragment(){
	vec2 flat_p = wp.xz + vec2(wp.y * 1.7, -wp.y * 1.3);
	float a = n(flat_p * 0.022);
	float b = n(flat_p * 0.085);
	float fine = n(flat_p * 0.27);
	vec3 nn = normalize(normalize(wn) + vec3(a - 0.5, 0.0, b - 0.5) * 1.1 + vec3(fine - 0.5, 0.0, 0.5 - fine) * 0.5);
	float sun = clamp(dot(nn, sun_dir), 0.0, 1.0);
	vec3 rock = mix(vec3(0.085, 0.068, 0.060), vec3(0.22, 0.165, 0.12), b) * (0.8 + 0.4 * fine);
	vec3 forest = vec3(0.022, 0.066, 0.030) * (0.7 + 0.8 * fine);
	vec3 c = mix(forest, rock, smoothstep(30.0, 80.0, wp.y + (a - 0.5) * 55.0));
	float snow = snowy * smoothstep(125.0, 150.0, wp.y + (a - 0.5) * 80.0 + (b - 0.5) * 45.0);
	c = mix(c, vec3(0.80, 0.83, 0.90), snow);
	vec3 lit = c * (vec3(0.40, 0.50, 0.70) + vec3(1.35, 1.18, 0.92) * sun);
	ALBEDO = mix(lit, haze, clamp(0.16 + smoothstep(600.0, 2800.0, length(VERTEX)) * 0.55 + (1.0 - smoothstep(0.0, 40.0, wp.y)) * 0.18, 0.0, 0.85));
}
"""

func far_ranges() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 21
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 1.0
	noise.fractal_octaves = 4
	# [beech ka ghera, chaudai, neechi choti, unchi choti, barf, noise ka phailav]
	for layer in [[1580.0, 170.0, 30.0, 125.0, 0.0, 5.3], [1960.0, 270.0, 110.0, 340.0, 1.0, 7.1]]:
		var segs := 240
		var rows := 10
		var points: Array = []
		for i in segs:
			var a := TAU * i / segs
			var c := Vector2(cos(a), sin(a)) * float(layer[5])
			var sharp := clampf(1.0 - absf(noise.get_noise_2d(c.x, c.y)) * 2.4, 0.0, 1.0)
			var tall := clampf(0.5 + noise.get_noise_2d(c.x * 0.45 + 40.0, c.y * 0.45) * 1.3, 0.0, 1.0)
			var peak := lerpf(layer[2], layer[3], sharp * 0.55 + tall * 0.45)
			var column := PackedVector3Array()
			for j in rows + 1:
				var t := float(j) / rows
				var profile := pow(1.0 - absf(t * 2.0 - 1.0), 1.3)
				var jag := noise.get_noise_2d(c.x * 4.0 + j * 0.9, c.y * 4.0 - j * 0.7)
				var radius: float = float(layer[0]) + (t - 0.5) * 2.0 * float(layer[1]) + jag * 45.0
				var y := peak * profile * (1.0 + jag * 0.55) - 8.0
				column.append(Vector3(cos(a) * radius, y, sin(a) * radius))
			points.append(column)
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var index := PackedInt32Array()
		for i in segs:
			for j in rows + 1:
				var along: Vector3 = points[(i + 1) % segs][j] - points[(i + segs - 1) % segs][j]
				var across: Vector3 = points[i][mini(j + 1, rows)] - points[i][maxi(j - 1, 0)]
				var normal := along.cross(across).normalized()
				if normal.y < 0.0: normal = -normal
				v.append(points[i][j])
				n.append(normal)
		for i in segs:
			var next: int = (i + 1) % segs
			for j in rows:
				var p0: int = i * (rows + 1) + j
				var p1: int = next * (rows + 1) + j
				index.append_array(PackedInt32Array([p0, p1, p1 + 1, p0, p1 + 1, p0 + 1]))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v
		arrays[Mesh.ARRAY_NORMAL] = n
		arrays[Mesh.ARRAY_INDEX] = index
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var look := shaded(RANGE)
		look.set_shader_parameter("snowy", layer[4])
		mesh.surface_set_material(0, look)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.position = ORIGIN
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)

# paani ko zameen ki gehrai batane wali tasveer
func depth_map() -> ImageTexture:
	var bytes := PackedByteArray()
	bytes.resize(SIDE * SIDE)
	for i in SIDE * SIDE:
		bytes[i] = int(clampf((grid[i] + 4.0) / 8.0, 0.0, 1.0) * 255.0 + 0.5)
	return ImageTexture.create_from_image(Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_R8, bytes))

func shaded(code: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	return m

func terrain() -> void:
	var land_mat := shaded(LAND)
	land_mat.set_shader_parameter("detail", load("res://assets/tex/grass.jpg"))
	land_mat.set_shader_parameter("sand", load("res://assets/tex/sand.jpg"))
	land_mat.set_shader_parameter("stone", load("res://assets/plants/rock.jpg"))
	var per := 32  # har tukde mein 32 x 32 khaane (192 m)
	var tints := PackedColorArray()
	for gz in SIDE:
		for gx in SIDE:
			tints.append(ground_color(gx * STEP - HALF, gz * STEP - HALF, grid[gz * SIDE + gx]))
	var floor_body := StaticBody3D.new()
	add_child(floor_body)
	var chunks := (SIDE - 1) / per
	for cz in chunks:
		for cx in chunks:
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			for dz in per:
				for dx in per:
					var ix := cx * per + dx
					var iz := cz * per + dz
					for c in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
						var gx: int = ix + c.x
						var gz: int = iz + c.y
						var x := gx * STEP - HALF
						var z := gz * STEP - HALF
						var y := grid[gz * SIDE + gx]
						var left := grid[gz * SIDE + maxi(gx - 1, 0)]
						var right := grid[gz * SIDE + mini(gx + 1, SIDE - 1)]
						var back := grid[maxi(gz - 1, 0) * SIDE + gx]
						var front := grid[mini(gz + 1, SIDE - 1) * SIDE + gx]
						tool.set_normal(Vector3(left - right, STEP * 2.0, back - front).normalized())
						tool.set_color(tints[gz * SIDE + gx])
						tool.add_vertex(ORIGIN + Vector3(x, y, z))
			var mesh := tool.commit()
			mesh.surface_set_material(0, land_mat)
			var land := MeshInstance3D.new()
			land.mesh = mesh
			add_child(land)
			var floor_shape := CollisionShape3D.new()
			var faces := mesh.create_trimesh_shape()
			faces.backface_collision = true
			floor_shape.shape = faces
			floor_body.add_child(floor_shape)
	var sea := MeshInstance3D.new()  # charon taraf paani (nadi bhi isi se)
	var plane := PlaneMesh.new()
	plane.size = Vector2(6000, 6000)
	var water := shaded(SEA)
	water.set_shader_parameter("depth_map", depth_map())
	plane.material = water
	sea.mesh = plane
	sea.position = ORIGIN + Vector3(0, -0.45, 0)
	add_child(sea)

func label(text: String, at: Vector3, size: float, far: float) -> void:
	var tag := Label3D.new()
	tag.text = text
	tag.position = at
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.pixel_size = size
	tag.outline_size = 12
	tag.visibility_range_end = far
	add_child(tag)

func _ready() -> void:
	rng.seed = 7  # sab phones par same map
	solids.clear()
	ensure_grid()
	box_arrays = BoxMesh.new().get_mesh_arrays()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad_arrays = quad.get_mesh_arrays()
	make_materials()
	make_units()
	terrain()
	far_ranges()
	roads()
	sheher()
	far_view = true
	Monuments.build(self, Monuments.TAJ, ground_at(210.0, 268.0))
	Monuments.build(self, Monuments.FORT, ground_at(-190.0, -224.0))
	Monuments.build(self, Monuments.QUTUB, ground_at(-104.0, -74.0))
	Monuments.build(self, Monuments.GATE, ground_at(0.0, 152.0))
	far_view = false
	palace(-200.0, 266.0, "cream", "tile_green")
	mandir()
	registan()
	himgiri()
	khet_gaon()
	bandargah()
	hawai_adda()
	godam()
	landmarks()
	scattered()
	nature()
	plant()
	place_units()
	finish()
	var tall := {"TAJ MAHAL": 62.0, "LAL QILA": 40.0, "BHARAT DWAR": 40.0}
	for place in PLACES:
		label(place[0], ground_at(place[1], place[2]) + Vector3(0, tall.get(place[0], 26.0), 0), 0.05, 320.0)
	label("QUTUB MINAR", ground_at(-104.0, -74.0) + Vector3(0, 84.0, 0), 0.05, 320.0)
	for v in [[10.0, 12.0], [-320.0, -34.0], [300.0, 8.0], [-6.0, 320.0], [-300.0, 260.0], [-60.0, -300.0], [-120.0, 72.0], [100.0, 84.0], [268.0, -152.0], [-240.0, 88.0]]:
		var p := ground_at(v[0], v[1])
		spots.append(p)
		box(p + Vector3(0, 1.1, 0), Vector3(1.2, 2.2, 0.9), "red", true)
		box(p + Vector3(0, 1.4, 0.47), Vector3(0.8, 1.0, 0.04), "dark")
		label("VENDING MACHINE", p + Vector3(0, 2.7, 0), 0.008, 30.0)
	finish()

# ---------- machan, pavan chakki, light house ----------
const TOWERS := [[-60.0, 200.0], [300.0, 90.0], [-420.0, -120.0], [440.0, -230.0], [-600.0, 200.0], [620.0, 320.0], [-200.0, 650.0], [320.0, 700.0], [-700.0, -500.0], [650.0, -520.0]]

# seedhi wala machan: upar chadh kar door tak dekho
func watchtower(x: float, z: float) -> void:
	var p := ground_at(x, z)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			box(p + Vector3(sx * 2.0, 2.1, sz * 2.0), Vector3(0.3, 4.2, 0.3), "wood", true)
			box(p + Vector3(sx * 2.0, 5.5, sz * 2.0), Vector3(0.18, 2.4, 0.18), "wood")
	box(p + Vector3(0, 4.2, 0), Vector3(4.8, 0.25, 4.8), "planks", true)
	box(p + Vector3(0, 6.8, 0), Vector3(5.4, 0.2, 5.4), "tile_red")
	for s in [-1, 1]:
		box(p + Vector3(s * 2.3, 4.8, 0), Vector3(0.14, 1.0, 4.6), "planks", true)
	box(p + Vector3(0, 4.8, -2.3), Vector3(4.6, 1.0, 0.14), "planks", true)
	for i in 14:  # seedhiyan +z taraf
		var top := 4.32 - i * 0.31
		box(p + Vector3(0, top - 0.4, 2.65 + i * 0.5), Vector3(1.8, 0.8, 0.52), "planks", true)
	footprint(x, z, 5.0, 5.0)
	footprint(x, z + 6.0, 2.0, 7.0)

func windmill(x: float, z: float) -> void:
	var p := ground_at(x, z)
	lathe(p, [Vector2(2.6, 0), Vector2(1.5, 13.0)], 14, "white")
	lathe(p + Vector3(0, 13.0, 0), [Vector2(1.8, 0), Vector2(1.3, 1.0), Vector2(0.05, 1.8)], 14, "tile_red")
	pane(p + Vector3(0, 1.1, 2.55), 1.2, 2.2, 0.0, "door")
	collide(p + Vector3(0, 6.5, 0), Vector3(3.8, 13.0, 3.8))
	footprint(x, z, 5.0, 5.0)
	var hub := Node3D.new()
	hub.position = p + Vector3(0, 12.6, 2.2)
	add_child(hub)
	for i in 4:
		var blade := MeshInstance3D.new()
		var shape := BoxMesh.new()
		shape.size = Vector3(1.3, 6.4, 0.1)
		blade.mesh = shape
		blade.material_override = mats["paint"]
		var turn := Basis(Vector3.BACK, i * PI / 2.0)
		blade.transform = Transform3D(turn, turn * Vector3(0, 3.6, 0))
		blade.visibility_range_end = 700.0
		hub.add_child(blade)
	hub.create_tween().set_loops().tween_property(hub, "rotation:z", TAU, 7.0).from(0.0)

func lighthouse(x: float, z: float) -> void:
	var p := ground_at(x, z)
	lathe(p, [Vector2(3.4, 0), Vector2(2.9, 6.0)], 16, "white")
	lathe(p + Vector3(0, 6.0, 0), [Vector2(2.9, 0), Vector2(2.5, 6.0)], 16, "red")
	lathe(p + Vector3(0, 12.0, 0), [Vector2(2.5, 0), Vector2(2.1, 6.0)], 16, "white")
	lathe(p + Vector3(0, 18.0, 0), [Vector2(3.0, 0), Vector2(3.0, 0.4), Vector2(1.6, 0.5), Vector2(1.6, 2.6)], 16, "dark")
	lathe(p + Vector3(0, 20.6, 0), [Vector2(2.2, 0), Vector2(0.05, 1.8)], 16, "red")
	collide(p + Vector3(0, 10.0, 0), Vector3(5.4, 20.0, 5.4))
	footprint(x, z, 7.0, 7.0)

func landmarks() -> void:
	for t in TOWERS: watchtower(t[0], t[1])
	for w in [[-560.0, 300.0], [-540.0, 330.0], [-585.0, 340.0], [600.0, 120.0], [630.0, 150.0], [250.0, 820.0]]: windmill(w[0], w[1])
	for l in [[-915.0, 915.0], [915.0, 915.0], [915.0, -300.0], [-915.0, 120.0]]: lighthouse(l[0], l[1])
