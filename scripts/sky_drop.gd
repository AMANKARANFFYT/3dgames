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
	var body := Color("5b6b55")
	var dark := Color("2b3230")
	var lie := Vector3(0, 0, -PI / 2)
	part(root, tube(1.35, 1.35, 9.0), Vector3.ZERO, body, lie)
	part(root, tube(0.25, 1.35, 2.2), Vector3(5.6, 0, 0), body, lie)
	part(root, tube(1.35, 0.4, 4.0), Vector3(-6.5, 0.3, 0), body, lie)
	part(root, block(Vector3(1.0, 0.55, 1.9)), Vector3(4.9, 0.65, 0), Color("183247"))
	part(root, block(Vector3(2.6, 0.22, 17.0)), Vector3(0.4, 1.35, 0), body)
	part(root, block(Vector3(1.4, 0.18, 6.4)), Vector3(-7.4, 0.8, 0), body)
	part(root, block(Vector3(1.7, 2.8, 0.22)), Vector3(-7.6, 2.2, 0), body)
	part(root, block(Vector3(0.5, 0.5, 2.8)), Vector3(-7.9, 3.2, 0), Color("e0ac2c")).scale.z = 0.12
	for z in [-5.6, -2.9, 2.9, 5.6]:
		part(root, tube(0.45, 0.55, 1.9), Vector3(1.4, 0.95, z), dark, lie)
		var prop := part(root, block(Vector3(0.1, 2.3, 0.2)), Vector3(2.45, 0.95, z), Color("c9ced4"))
		var spin := prop.create_tween().set_loops()
		spin.tween_property(prop, "rotation:x", TAU, 0.18).from(0.0)
	return root

func _process(delta: float) -> void:
	if not is_instance_valid(game.plane):
		queue_free()
		return
	var total: int = mini(game.ENEMIES, 30)
	if dropped < total and game.plane_t > 0.06 + 0.8 * dropped / total:
		dropped += 1
		var one := Node3D.new()
		var cloth := Color.from_hsv(randf(), 0.75, 0.9)
		var dome := SphereMesh.new()
		dome.radius = 2.0
		dome.height = 1.7
		dome.is_hemisphere = true
		var top := part(one, dome, Vector3(0, 3.6, 0), cloth)
		top.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
		part(one, block(Vector3(0.5, 1.1, 0.35)), Vector3(0, 0.6, 0), Color("22262e"))
		part(one, block(Vector3(0.3, 0.3, 0.3)), Vector3(0, 1.35, 0), Color("c68a63"))
		for x in [-1.5, 1.5]:
			part(one, block(Vector3(0.03, 2.9, 0.03)), Vector3(x * 0.5, 2.4, 0), Color("dddddd"), Vector3(0, 0, -x * 0.32))
		add_child(one)
		one.position = game.plane.position + Vector3(0, -3, 0)
		chutes.append({"node": one, "drift": Vector3(randf_range(-7, 7), -randf_range(10, 15), randf_range(-7, 7))})
	for c in chutes.duplicate():
		var node: Node3D = c.node
		node.position += c.drift * delta
		if node.position.y < game.Island.height(node.position.x, node.position.z):
			node.queue_free()
			chutes.erase(c)
