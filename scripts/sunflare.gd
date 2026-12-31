extends Control
# sooraj ki taraf dekho to aankhon par chamak (lens flare)
var game: Node3D
var soft: GradientTexture2D
var strength := 0.0
var sun_at := Vector2.ZERO
var open_sky := false

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.32), Color(1, 1, 1, 0)])
	soft = GradientTexture2D.new()
	soft.gradient = g
	soft.width = 128
	soft.height = 128
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m

func _physics_process(delta: float) -> void:
	open_sky = false
	var cam: Camera3D = game.camera
	if cam != null and not game.menu.visible and game.has_meta("sun"):
		var toward: Vector3 = game.get_meta("sun").global_transform.basis.z
		var far := cam.global_position + toward * 100.0
		if not cam.is_position_behind(far):
			sun_at = cam.unproject_position(far)
			if get_viewport_rect().grow(-4.0).has_point(sun_at):
				var ray := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + toward * 500.0, 1)
				open_sky = game.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
	var was := strength
	strength = move_toward(strength, 1.0 if open_sky else 0.0, delta * 5.0)
	if strength > 0.0 or was > 0.0: queue_redraw()

func blob(at: Vector2, radius: float, color: Color) -> void:
	draw_texture_rect(soft, Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, Color(color, color.a * strength))

func _draw() -> void:
	if strength <= 0.01: return
	var view := get_viewport_rect().size
	var axis := view * 0.5 - sun_at
	blob(sun_at, view.y * 0.55, Color(1.0, 0.86, 0.58, 0.20))
	blob(sun_at, view.y * 0.17, Color(1.0, 0.95, 0.84, 0.45))
	blob(sun_at + axis * 0.45, view.y * 0.035, Color(0.5, 0.8, 1.0, 0.18))
	blob(sun_at + axis * 0.85, view.y * 0.08, Color(1.0, 0.68, 0.38, 0.10))
	blob(sun_at + axis * 1.35, view.y * 0.028, Color(0.6, 1.0, 0.7, 0.18))
	blob(sun_at + axis * 1.7, view.y * 0.12, Color(0.6, 0.62, 1.0, 0.08))
