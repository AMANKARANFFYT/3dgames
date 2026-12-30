extends Node3D
# Cargo jahaz aur doosre khiladiyon ke parachute (sirf nazara)
var game
var chutes: Array = []
var dropped := 0

static func part(parent: Node3D, mesh: Mesh, at: Vector3, color: Color, turn := Vector3.ZERO) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = 0.35
	m.roughness = 0.45
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = m
	node.position = at
	node.rotation = turn
	parent.add_child(node)
	return node

static func block(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh

static func tube(top: float, bottom: float, long: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = long
	mesh.radial_segments = 20
	return mesh

# naak +x taraf
static func plane() -> Node3D:
	var root := Node3D.new()
	var body := Color("66756a")
	var dark := Color("252b2c")
	var lie := Vector3(0, 0, -PI / 2)
	var hull := CapsuleMesh.new()
	hull.radius = 1.5
	hull.height = 13.0
	part(root, hull, Vector3.ZERO, body, lie)
	var glass := SphereMesh.new()
	glass.radius = 0.75
	glass.height = 1.1
	part(root, glass, Vector3(5.5, 0.8, 0), Color("14314d"))
	for s in [-1.0, 1.0]:
		part(root, block(Vector3(2.6, 0.26, 5.0)), Vector3(0.4, 1.55, s * 2.5), body)
		part(root, block(Vector3(1.7, 0.16, 4.5)), Vector3(0.1, 1.62, s * 7.2), body)
		part(root, block(Vector3(1.5, 0.16, 3.6)), Vector3(-6.6, 0.8, s * 1.9), body)
		var name_tag := Label3D.new()
		name_tag.text = "IG ARENA"
		name_tag.font_size = 96
		name_tag.pixel_size = 0.012
		name_tag.modulate = Color("ff9a1f")
		name_tag.position = Vector3(-0.5, 0.1, s * 1.54)
		name_tag.rotation.y = 0.0 if s > 0.0 else PI
		root.add_child(name_tag)
	var fin := PrismMesh.new()
	fin.size = Vector3(2.8, 3.4, 0.24)
	fin.left_to_right = 0.15
	part(root, fin, Vector3(-6.2, 2.8, 0), body)
	part(root, block(Vector3(0.3, 1.5, 1.7)), Vector3(-6.2, -0.45, 0), dark)
	part(root, block(Vector3(3.2, 0.16, 1.8)), Vector3(-7.0, -1.6, 0), body, Vector3(0, 0, 0.3))
	for z in [-5.8, -3.0, 3.0, 5.8]:
		var pod := CapsuleMesh.new()
		pod.radius = 0.5
		pod.height = 2.6
		part(root, pod, Vector3(1.3, 1.15, z), dark, lie)
		part(root, tube(0.0, 0.25, 0.55), Vector3(2.8, 1.15, z), Color("e0ac2c"), lie)
		var prop := Node3D.new()
		prop.position = Vector3(2.62, 1.15, z)
		root.add_child(prop)
		part(prop, block(Vector3(0.07, 2.6, 0.2)), Vector3.ZERO, Color("c9ced4"))
		part(prop, block(Vector3(0.07, 0.2, 2.6)), Vector3.ZERO, Color("c9ced4"))
		var spin := prop.create_tween().set_loops()
		spin.tween_property(prop, "rotation:x", TAU, 0.22).from(0.0)
	return root

func _process(delta: float) -> void:
	if not is_instance_valid(game.plane):
		queue_free()
		return
	var total: int = mini(game.ENEMIES, 30)
	if dropped < total and game.plane_t > 0.06 + 0.8 * dropped / total:
		dropped += 1
		var one: Node3D = load("res://scripts/para.gd").jumper(Color.from_hsv(randf(), 0.7, 0.8))
		add_child(one)
		one.position = game.plane.position + Vector3(0, -3, 0)
		chutes.append({"node": one, "drift": Vector3(randf_range(-7, 7), -randf_range(10, 15), randf_range(-7, 7))})
	for c in chutes.duplicate():
		var node: Node3D = c.node
		node.position += c.drift * delta
		if node.position.y < game.Island.height(node.position.x, node.position.z):
			node.queue_free()
			chutes.erase(c)
