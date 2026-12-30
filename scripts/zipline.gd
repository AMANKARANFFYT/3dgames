extends Node3D
# Zipline: khambe ke paas jao, button dabao
var game
var ends := []
var button := Button.new()
var ride := -1.0
var a := Vector3.ZERO
var b := Vector3.ZERO

func _ready() -> void:
	process_physics_priority = 10
	var ground = game.Island
	for s in [[-90, -60, 40, -20], [30, 70, -70, 20], [-40, 50, 80, 90]]:
		var top := []
		for i in 2:
			var x: float = ground.ORIGIN.x + s[i * 2]
			var z: float = s[i * 2 + 1]
			var p := Vector3(x, ground.height(x, z) + 9.0, z)
			top.append(p)
			box(Vector3(0.5, 9.0, 0.5), Color("6b7280")).position = p - Vector3(0, 4.5, 0)
		box(Vector3(0.14, 0.14, top[0].distance_to(top[1])), Color("ffc83d")).look_at_from_position((top[0] + top[1]) / 2.0, top[1])
		ends.append([top[0], top[1]])
		ends.append([top[1], top[0]])
	var layer := CanvasLayer.new()
	add_child(layer)
	button.text = "ZIPLINE"
	button.size = Vector2(160, 56)
	button.position = get_viewport().get_visible_rect().size * Vector2(0.56, 0.62)
	button.hide()
	button.pressed.connect(start)
	layer.add_child(button)

func box(size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	add_child(node)
	return node

func near() -> Array:
	for e in ends:
		if Vector2(game.player.position.x - e[0].x, game.player.position.z - e[0].z).length() < 5.0:
			return e
	return []

func start() -> void:
	var e := near()
	if e.is_empty(): return
	a = e[0]
	b = e[1]
	ride = 0.0

func _physics_process(delta: float) -> void:
	if not game.br or game.phase != "ground" or game.driving or game.knocked:
		button.hide()
		ride = -1.0
		return
	if ride < 0.0:
		button.visible = not near().is_empty()
		return
	button.hide()
	ride = minf(1.0, ride + delta * 22.0 / a.distance_to(b))
	var p := a.lerp(b, ride)
	p.y = maxf(p.y - 2.2, game.Island.height(p.x, p.z) + 0.2)
	game.player.position = p
	game.player.velocity = Vector3.ZERO
	if ride >= 1.0: ride = -1.0
