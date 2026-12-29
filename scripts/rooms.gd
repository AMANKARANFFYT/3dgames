extends Node3D
# Building ke andar ka kamra (zameen ke neeche banta hai, bina light ke: phone par halka)
const Avatar = preload("res://scripts/avatar.gd")
const Batch = preload("res://scripts/batch.gd")
const NAMES := ["GUN SHOP", "CAFE", "GHAR"]
const Y := -40.0
var kind := 0
var parts := []
var mats := {}
var keeper: Node3D

static func spot_of(index: int) -> Vector3:
	return Vector3((index - 1) * 40.0, Y, 0.0)

func mat(color: String) -> StandardMaterial3D:
	if not mats.has(color):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(color)
		mats[color] = m
	return mats[color]

func block(pos: Vector3, size: Vector3, color: String, hit := false) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat(color)
	n.position = pos
	add_child(n)
	parts.append(n)
	if hit:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = size
		shape.shape = b
		body.add_child(shape)
		body.position = pos
		add_child(body)

func words(text: String, pos: Vector3, turn := 0.0, size := 0.008) -> void:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.rotation.y = turn
	l.font_size = 72
	l.pixel_size = size
	l.modulate = Color(1.0, 0.85, 0.4)
	l.outline_size = 12
	add_child(l)

func build(index: int) -> void:
	kind = index
	position = spot_of(index)
	var wall: String = ["3d4658", "8a5a44", "d8c7a6"][index]
	var side: String = ["343c4c", "7b4e3b", "c9b794"][index]
	block(Vector3(0, -0.1, 0), Vector3(12, 0.2, 10), ["565b66", "6e4a30", "8d6a48"][index], true)
	for i in range(-5, 6):  # farsh ki dhaariyan
		block(Vector3(i, 0.002, 0), Vector3(0.03, 0.004, 10), "2b2b30")
	block(Vector3(0, 1.8, -5), Vector3(12, 3.6, 0.2), wall, true)
	block(Vector3(0, 1.8, 5), Vector3(12, 3.6, 0.2), wall, true)
	block(Vector3(-6, 1.8, 0), Vector3(0.2, 3.6, 10), side, true)
	block(Vector3(6, 1.8, 0), Vector3(0.2, 3.6, 10), side, true)
	block(Vector3(0, 3.65, 0), Vector3(12, 0.1, 10), "23262e")
	for x in [-3.0, 3.0]:
		block(Vector3(x, 3.57, 0), Vector3(1.6, 0.05, 0.5), "fff4d0")
	# peeche darwaza (bahar jaane ka)
	block(Vector3(0, 1.2, 4.88), Vector3(1.6, 2.4, 0.06), "20242c")
	block(Vector3(0, 1.2, 4.83), Vector3(1.3, 2.2, 0.04), "9fd4ff")
	words("BAHAR", Vector3(0, 2.75, 4.8), PI, 0.005)
	words(NAMES[index], Vector3(0, 2.9, -4.85), 0.0, 0.009)
	# counter
	block(Vector3(0, 0.55, -3.0), Vector3(4.6, 1.1, 0.8), "2a1d14", true)
	block(Vector3(0, 1.13, -3.0), Vector3(4.8, 0.08, 0.95), "d9a441")
	if index == 0: gun_shop()
	elif index == 1: cafe()
	else: home()
	Batch.merge(self, parts)
	parts.clear()
	keeper = Avatar.new()
	keeper.look = [4, 7, 8][index]
	add_child(keeper)
	keeper.position = Vector3(1.4, 0, -4.0)
	keeper.rotation.y = PI

func gun_shop() -> void:
	for x in [-3.6, -1.2, 1.2, 3.6]:
		for y in [1.5, 2.2]:
			block(Vector3(x, y, -4.86), Vector3(1.7, 0.55, 0.05), "20242c")
			block(Vector3(x, y, -4.8), Vector3(1.2, 0.12, 0.08), "c9ced8")
			block(Vector3(x + 0.35, y - 0.14, -4.8), Vector3(0.14, 0.28, 0.08), "8b5a2b")
			block(Vector3(x - 0.2, y - 0.12, -4.8), Vector3(0.1, 0.22, 0.08), "c9ced8")
	for x in [-4.6, 4.6]:
		for z in [-1.0, 1.2]:
			block(Vector3(x, 0.4, z), Vector3(1.1, 0.8, 1.1), "4a5d33", true)
			block(Vector3(x, 0.82, z), Vector3(1.15, 0.05, 0.3), "e3b341")

func cafe() -> void:
	for x in [-3.8, 3.8]:
		for z in [-0.8, 2.2]:
			block(Vector3(x, 0.75, z), Vector3(1.2, 0.08, 1.2), "e8e2d4", true)
			block(Vector3(x, 0.37, z), Vector3(0.14, 0.72, 0.14), "2b2b30")
			for s in [-1.0, 1.0]:
				block(Vector3(x + s * 0.95, 0.45, z), Vector3(0.5, 0.1, 0.5), "b3202c")
				block(Vector3(x + s * 1.17, 0.8, z), Vector3(0.08, 0.6, 0.5), "b3202c")
			block(Vector3(x, 0.86, z), Vector3(0.14, 0.14, 0.14), "ffffff")
	for x in [-4.0, -2.5, 2.5, 4.0]:
		block(Vector3(x, 2.0, -4.86), Vector3(1.1, 0.8, 0.05), "1d2b24")
		for i in 3:
			block(Vector3(x, 2.2 - i * 0.2, -4.82), Vector3(0.7, 0.04, 0.03), "f1efe6")

func home() -> void:
	block(Vector3(-4.6, 0.3, 0.6), Vector3(1.0, 0.5, 2.8), "2f5d7a", true)
	block(Vector3(-5.1, 0.8, 0.6), Vector3(0.3, 0.8, 2.8), "2f5d7a")
	block(Vector3(-3.2, 0.3, 0.6), Vector3(0.8, 0.08, 1.4), "2a1d14", true)
	block(Vector3(-0.0, 0.01, 0.8), Vector3(4.0, 0.01, 2.8), "7a2f52")
	block(Vector3(5.8, 1.6, 0.6), Vector3(0.1, 1.3, 2.3), "101318")
	block(Vector3(5.72, 1.6, 0.6), Vector3(0.02, 1.15, 2.15), "3a7bd5")
	block(Vector3(5.4, 0.35, 0.6), Vector3(0.6, 0.6, 2.4), "2a1d14", true)
	for x in [-5.3, 5.3]:
		block(Vector3(x, 0.3, -4.3), Vector3(0.6, 0.6, 0.6), "8b5a2b", true)
		block(Vector3(x, 0.95, -4.3), Vector3(0.75, 0.8, 0.75), "3f8a3a")
