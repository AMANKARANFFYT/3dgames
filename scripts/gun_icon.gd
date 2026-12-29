extends TextureRect
# asli 3D gun se bana icon
const Weapons = preload("res://scripts/weapons.gd")

func _init(kind: String, tint: Color, box: Vector2) -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(4, 3)
	size = box
	modulate = tint
	var port := SubViewport.new()
	port.size = Vector2i(256, 128)
	port.own_world_3d = true
	port.transparent_bg = true
	port.msaa_3d = Viewport.MSAA_4X
	port.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(port)
	var model := MeshInstance3D.new()
	model.mesh = Weapons.mesh(kind)
	port.add_child(model)
	var bounds := model.mesh.get_aabb()
	var along_z := bounds.size.z >= bounds.size.x
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(maxf(bounds.size.x, bounds.size.z) / 2.0, bounds.size.y) * 1.15
	cam.position = bounds.get_center() + (Vector3(3, 0, 0) if along_z else Vector3(0, 0, 3))
	cam.rotation.y = PI / 2.0 if along_z else 0.0
	port.add_child(cam)
	for light in [[Vector3(-0.7, 0.9, 0), 1.7], [Vector3(0.4, 1.9, 0), 0.8]]:
		var sun := DirectionalLight3D.new()
		sun.rotation = light[0]
		sun.light_energy = light[1]
		port.add_child(sun)
	texture = port.get_texture()
