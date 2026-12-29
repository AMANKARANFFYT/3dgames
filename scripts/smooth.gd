extends "res://scripts/lobby.gd"
# v4.6: building ke andar jaana, aasaan chalna-daudna aur phone ke liye halka graphics
const Rooms = preload("res://scripts/rooms.gd")
var rooms := {}
var door_button: TouchScreenButton
var ammo_button: TouchScreenButton
var outside := Vector3.ZERO
var doors: Array = []
var door_index := -1
var told := -1
var room_now := -1
var plain := {}
var auto_stick := false
var run_lock := false  # RUN ek baar dabao: daudte raho

func _ready() -> void:
	if not pref("video", "v511", false):  # naya look: ek baar PREMIUM chalu (atke to AUTO SMOOTH)
		keep("video", "v511", true)
		keep("video", "high", true)
	super._ready()
	for rect: Rect2 in get_meta("footprints", []):
		if rect.size.x >= 3.5 and rect.size.y >= 3.5: doors.append(rect)
	var layer: CanvasLayer = punch_button.get_parent()
	var view := get_viewport().get_visible_rect().size
	door_button = touch_button(layer, "ANDAR", Vector2.ZERO)
	place(door_button, Vector2(view.x / 2 - 150, view.y - 140), 100)
	door_button.pressed.connect(use_door)
	ammo_button = touch_button(layer, "GOLI", Vector2.ZERO)
	place(ammo_button, Vector2(view.x / 2 + 50, view.y - 140), 100)
	ammo_button.pressed.connect(refill)
	door_button.hide()
	for link in run_button.pressed.get_connections() + run_button.released.get_connections():
		(link.signal as Signal).disconnect(link.callable)
	run_button.pressed.connect(run_down)
	run_button.released.connect(func():
		if driving: running = false)
	ammo_button.hide()
	layer.move_child(big_map, -1)
	layer.move_child(menu, -1)
	apply_quality()

# baat karte waqt hathiyar andar (warna bandook taan kar baat hoti thi)
func open_talk() -> void:
	super.open_talk()
	if partner != "" and gun > 0: set_gun(0)

func run_down() -> void:
	if driving: running = true  # gaadi mein: nitro, dabaye rakho
	else: run_lock = not run_lock

func inside() -> bool:
	return player.position.y < -20.0

# sabse paas ki building (deewar se 1.8 metre tak)
func door_near() -> int:
	if player.position.y > 1.5: return -1
	var p := Vector2(player.position.x, player.position.z)
	var best := 1.8
	var found := -1
	for i in doors.size():
		var rect: Rect2 = doors[i]
		var d := p.distance_to(p.clamp(rect.position, rect.end))
		if d < best:
			best = d
			found = i
	return found

func use_door() -> void:
	if menu.visible or driving or dead_time > 0.0: return
	if inside():
		move_to(outside)
		return
	if door_index < 0: return
	var kind := door_index % 3
	outside = player.position
	if not rooms.has(kind):
		var room := Rooms.new()
		add_child(room)
		room.build(kind)
		rooms[kind] = room
	room_now = kind
	move_to(Rooms.spot_of(kind) + Vector3(0, 0.1, 3.2))
	camera_yaw = 0.0
	message.text = Rooms.NAMES[kind] + (" — GOLI dabakar goli bharo" if kind == 0 and offline() else " mein swagat hai")
	flash = 3.0

func move_to(spot: Vector3) -> void:
	player.position = spot
	player.velocity = Vector3.ZERO
	camera_pitch = 0.25
	camera_ready = false
	if following: priya.position = spot + Vector3(-1.0, 0, 0.4)

func refill() -> void:
	reserve = [0, 120, 300, 48, 40]
	grenades = 5
	ammo = [0, 12, 30, 6, 5]
	reload_time = 0.0
	medkits = 3
	if gun == 0: set_gun(1)
	message.text = "Goli aur medkit bhar gaye!"
	flash = 2.0

func revive() -> void:
	super.revive()
	room_now = -1

func update_camera(delta: float) -> void:
	if menu.visible or not inside() or scoped:
		super.update_camera(delta)
		return
	var head := player.position + Vector3(0, 1.5, 0)
	var out := Vector3(sin(camera_yaw) * cos(camera_pitch), sin(camera_pitch), cos(camera_yaw) * cos(camera_pitch))
	var spot := head + out * 3.4
	var q := PhysicsRayQueryParameters3D.create(head, spot, 1)
	q.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit: spot = hit.position.lerp(head, 0.12)
	spot.y = minf(spot.y, Rooms.Y + 3.4)
	camera.position = spot if not camera_ready else camera.position.lerp(spot, minf(1.0, delta * 14.0))
	camera_ready = true
	camera.look_at(head)

func _physics_process(delta: float) -> void:
	if player.position.y < -60.0: move_to(Vector3(2, 0.1, 2))
	if door_button and menu.visible and inside(): move_to(outside)
	if door_button != null and driving == null:
		if menu.visible or crouching or dead_time > 0.0: run_lock = false
		# RUN chalu ho, ya joystick poora aage dabaya ho
		running = not crouching and (run_lock or stick.length() > 0.96)
	if run_lock and touch_id == -1 and driving == null:
		stick = Vector2(0, -1)  # RUN lock: bina joystick ke bhi aage daudo
		auto_stick = true
	elif auto_stick and touch_id == -1:
		stick = Vector2.ZERO
		auto_stick = false
	if touch_id == -1 and joystick_base != joystick_home:
		move_stick(joystick_home)
		joystick_knob.position = joystick_base - Vector2(22, 22)
	super._physics_process(delta)
	if door_button == null: return
	if driving == null:
		run_button.modulate = Color(0.6, 1.7, 0.9) if run_lock else Color.WHITE
	else:
		run_button.modulate = Color.WHITE
		run_lock = false
	var free := not menu.visible and not big_map.visible and partner == "" and scene_time <= 0.0 and driving == null and dead_time <= 0.0
	door_index = -1 if inside() else door_near()
	door_button.visible = free and (inside() or door_index >= 0)
	door_button.get_child(0).text = "BAHAR" if inside() else "ANDAR"
	ammo_button.visible = free and inside() and room_now == 0 and offline()
	for kind in rooms: rooms[kind].visible = inside() and kind == room_now
	if free and door_index >= 0 and door_index != told:
		message.text = "%s: ANDAR dabao" % Rooms.NAMES[door_index % 3]
		flash = 1.5
	told = door_index
	if inside():
		call_button.visible = false
		radar.visible = false
		map_tap.visible = false
		beacon.visible = false
	if not menu.visible and not high_quality and offline():
		for bot in bots:  # door ke dushman na dikhao (phone tez chale)
			if bot.position.distance_to(player.position) > 45.0: bot.visible = false

func over_action_button(pos: Vector2) -> bool:
	for b in [door_button, ammo_button]:
		if b and b.visible and Rect2(b.position, Vector2(100, 100)).has_point(pos): return true
	return super.over_action_button(pos)

# ---------- halka / premium graphics ----------
func apply_quality() -> void:
	super.apply_quality()
	var fine := high_quality
	Car.lights = fine
	Avatar.detail = fine
	get_viewport().scaling_3d_scale = 1.0 if fine else 0.65
	Engine.physics_ticks_per_second = 60 if fine else 30
	Engine.max_physics_steps_per_frame = 8 if fine else 4
	Engine.max_fps = 60
	var env: Environment = get_meta("world_environment").environment
	env.adjustment_enabled = fine
	env.sky.radiance_size = Sky.RADIANCE_SIZE_128 if fine else Sky.RADIANCE_SIZE_32
	env.sky.process_mode = Sky.PROCESS_MODE_AUTOMATIC if fine else Sky.PROCESS_MODE_INCREMENTAL
	var sky: ShaderMaterial = get_meta("sky")
	if not has_meta("cloud"):
		var was = sky.get_shader_parameter("cloud")
		set_meta("cloud", 1.0 if was == null else float(was))
	sky.set_shader_parameter("cloud", get_meta("cloud") if fine else 0.0)
	lighten(self)

# halke graphics me: roshni har kone par (pixel par nahi), normal map band, door ki gaadi chhupi
func lighten(node: Node) -> void:
	if node is OmniLight3D:
		var light := node as OmniLight3D
		if light.global_position.distance_to(STAGE) > 20.0 and not light.get_parent() is Car: light.visible = high_quality
	elif node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.material_override: soften(mi.material_override)
		elif mi.mesh:
			for i in mi.mesh.get_surface_count(): soften(mi.get_active_material(i))
		if node.get_parent() is Car or node.get_parent().get_parent() is Car:
			mi.visibility_range_end = 0.0 if high_quality else 65.0
	elif node is MultiMeshInstance3D:
		var mesh: Mesh = node.multimesh.mesh
		for i in mesh.get_surface_count(): soften(mesh.surface_get_material(i))
		var detail: bool = node.has_meta("detail")
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if high_quality and not detail and not node.has_meta("far") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if detail: node.visible = high_quality
	for child in node.get_children(): lighten(child)

func soften(material: Material) -> void:
	var m := material as BaseMaterial3D
	if m == null or m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED: return
	if not plain.has(m): plain[m] = [m.shading_mode, m.normal_enabled]
	m.shading_mode = plain[m][0] if high_quality else BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.normal_enabled = plain[m][1] and high_quality

func spawn_ride() -> void:
	super.spawn_ride()
	if my_ride: lighten(my_ride)
