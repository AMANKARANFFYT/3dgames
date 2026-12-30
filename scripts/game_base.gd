extends Node3D
const City = preload("res://scripts/maps.gd")
const Avatar = preload("res://scripts/avatar.gd")
const Car = preload("res://scripts/vehicle.gd")
const Npc = preload("res://scripts/npc.gd")
# [jagah, ghoomav, rang]
const CARS = [
	[Vector3(3.6,0.05,-20), 0.0, "b3202c"], [Vector3(-3.6,0.05,-27), PI, "e9e9ec"], [Vector3(3.6,0.05,22), 0.0, "1f4f9c"],
	[Vector3(-21,0.05,3.6), PI/2, "17181c"], [Vector3(29,0.05,-3.6), -PI/2, "d99a12"],
	[Vector3(-3.6,0.05,-8), PI, "f2f3f5", "police"], [Vector3(14,0.05,3.6), PI/2, "f2f3f5", "police"],
	[Vector3(-3.6,0.05,-15), PI, "f2f3f5", "police_bike"],
	[Vector3(-3.8,0.05,12), PI, "c81e1e", "bike"], [Vector3(-3.8,0.05,15), PI, "1b7fc4", "scooter"],
	[Vector3(10,0.05,-3.6), -PI/2, "14803c", "auto"], [Vector3(-30,0.05,-3.6), -PI/2, "3f6b2f", "jeep"],
	[Vector3(3.6,0.05,34), 0.0, "ff5a0a", "sports"], [Vector3(-3.6,0.05,44), PI, "b8231f", "bus"],
	[Vector3(-45,0.05,3.6), PI/2, "1f5fa8", "truck"], [Vector3(44,0.05,-3.6), -PI/2, "f4f5f7", "ambulance"],
]
const Island = preload("res://scripts/island.gd")
var cars := []
var npcs := []
var driving: CharacterBody3D
var car_button: TouchScreenButton
var punch_button: TouchScreenButton
var jump_label: Label
var run_label: Label
var look_index := 0
var punch_wait := 0.0
var punch_side := false
var player: CharacterBody3D
var camera: Camera3D
var stick: Vector2 = Vector2.ZERO
var running := false
var jump_held := false
var touch_id := -1
var look_id := -1
var camera_yaw := 0.0
var aim_left := 0.0  # itne second character nishane ki taraf hi rahega (chalte hue bhi)
var aim_yaw := 0.0
var camera_pitch := 0.25
var camera_ready := false
var joystick_knob: Control
var joystick_base := Vector2(90,460)
var joystick_home := Vector2(90,460)
var avatar: Node3D
var socket: WebSocketPeer
var others := {}
var my_id := 0
var join_sent := false
var send_timer := 0.0
var connect_time := 0.0
var menu: Control
var status: Label
var name_box: LineEdit
var room_box: LineEdit
var url_box: LineEdit
var leave_button: Button
var quality_button: Button
var high_quality := true
func _ready() -> void:
	City.new().build(self)
	player = CharacterBody3D.new()
	add_child(player)
	player.floor_max_angle = deg_to_rad(62.0)  # khadi dhalan bhi chadh sako
	player.floor_snap_length = 0.6
	player.floor_constant_speed = true
	player.position = Vector3(2,0,2)
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	collider.shape = capsule
	collider.position.y = 0.9
	player.add_child(collider)
	var prefs := ConfigFile.new()
	prefs.load("user://settings.cfg")
	look_index = int(prefs.get_value("player","look",0)) % Avatar.LOOKS.size()
	if Avatar.LOOKS[look_index][1] == "priya": look_index = 0
	avatar = make_avatar(look_index)
	player.add_child(avatar)
	camera = Camera3D.new()
	add_child(camera)
	camera.current = true
	camera.fov = 66
	var layer := CanvasLayer.new()
	add_child(layer)
	pad = TouchScreenButton.new()
	pad.texture_normal = circle(120,Color(1,1,1,0.16))
	pad.position = joystick_base-Vector2(60,60)
	layer.add_child(pad)
	var ui := Control.new()
	layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var label := Label.new()
	label.text = "IG ARENA"
	label.position = Vector2(25,25)
	label.add_theme_color_override("font_outline_color",Color(0,0,0,0.7))
	label.add_theme_constant_override("outline_size",6)
	ui.add_child(label)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_knob = TextureRect.new()
	joystick_knob.texture = circle(44,Color(0.4,0.8,1.0,0.8))
	joystick_knob.size = Vector2(44,44)
	joystick_knob.position = joystick_base-Vector2(22,22)
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(joystick_knob)
	var viewport_size := get_viewport().get_visible_rect().size
	var width := viewport_size.x
	joystick_base = Vector2(90,viewport_size.y-80)
	joystick_home = joystick_base
	pad.position = joystick_base-Vector2(60,60)
	joystick_knob.position = joystick_base-Vector2(22,22)
	var jump := touch_button(layer,"JUMP",Vector2(width-125,viewport_size.y-120))
	jump.pressed.connect(jump_action)
	jump.pressed.connect(func(): jump_held=true)
	jump.released.connect(func(): jump_held=false)
	var run := touch_button(layer,"RUN",Vector2(width-215,viewport_size.y-190))
	run.pressed.connect(func(): running=true)
	run.released.connect(func(): running=false)
	jump_label = jump.get_child(0)
	run_label = run.get_child(0)
	punch_button = touch_button(layer,"PUNCH",Vector2(width-112,viewport_size.y-250),Color(0.62,0.12,0.12,0.75))
	punch_button.pressed.connect(punch_action)
	car_button = touch_button(layer,"CAR",Vector2(width-325,viewport_size.y-110),Color(0.72,0.52,0.08,0.8))
	car_button.pressed.connect(toggle_car)
	car_button.hide()
	spawn_world()
	build_menu(layer)
func touch_button(parent: Node, text: String, pos: Vector2, fill := Color(0.05,0.07,0.12,0.55)) -> TouchScreenButton:
	var b := TouchScreenButton.new()
	b.texture_normal=circle(92,fill)
	b.position=pos
	parent.add_child(b)
	var l := Label.new()
	l.text=text
	l.size=Vector2(92,92)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	b.add_child(l)
	return b
func spawn_world() -> void:
	for c in CARS:
		var car := Car.new()
		car.setup(c[3] if c.size() > 3 else "car")
		car.paint_color = Color(c[2])
		car.position = c[0]
		car.rotation.y = c[1]
		add_child(car)
		cars.append(car)
	var spots := [[6.6,10,28], [-6.6,-9,-30], [-6.6,12,40], [6.6,-44,-12]]
	for i in spots.size():
		var s: Array = spots[i]
		var npc := Npc.new()
		npc.look = (i+1) % Avatar.POLICE
		npc.from = Vector3(s[0],0.07,s[1])
		npc.to = Vector3(s[0],0.07,s[2])
		npc.position = npc.from
		add_child(npc)
		npcs.append(npc)
func nearest_car() -> CharacterBody3D:
	var best: CharacterBody3D = null
	var best_part := 1.0
	for car in cars:
		var part: float = player.position.distance_to(car.position) / car.reach
		if part < best_part:
			best = car
			best_part = part
	return best
func toggle_car() -> void:
	if menu.visible: return
	if driving:
		leave_car()
		return
	var car := nearest_car()
	if not car: return
	driving = car
	car.set_rider(look_index)
	running = false
	player.hide()
	player.process_mode = Node.PROCESS_MODE_DISABLED
	camera_yaw = car.rotation.y
	camera_pitch = 0.28
	car_button.get_child(0).text = "UTRO"
	jump_label.text = "BRAKE"
	run_label.text = "NITRO"
	punch_button.hide()
func free_spot(pos: Vector3) -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.6
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis(), pos+Vector3(0,1.0,0))
	return get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()
func leave_car() -> void:
	var side: Vector3 = driving.global_transform.basis.x
	var back: Vector3 = driving.global_transform.basis.z
	var spot: Vector3 = driving.position + Vector3(0,2.0,0)  # jagah na mile to chhat par
	var wide: float = driving.exit_side
	var long: float = driving.exit_back
	for offset: Vector3 in [-side*wide, side*wide, back*long, -back*long]:
		var p: Vector3 = driving.position + offset
		if absf(p.x) < 78.0 and absf(p.z) < 78.0 and free_spot(p):
			spot = p
			break
	driving.throttle = 0.0
	driving.steer = 0.0
	driving.nitro = false
	driving.braking = true
	driving.set_rider(-1)
	driving = null
	running = false
	player.process_mode = Node.PROCESS_MODE_INHERIT
	player.position = spot + Vector3(0,0.1,0)
	player.velocity = Vector3.ZERO
	player.show()
	car_button.get_child(0).text = "CAR"
	jump_label.text = "JUMP"
	run_label.text = "RUN"
	punch_button.show()
func punch_action() -> void:
	if menu.visible or driving or punch_wait > 0.0: return
	punch_wait = 0.55
	var target: Node3D = null
	for npc in npcs:
		if not npc.down() and player.position.distance_to(npc.position) < 1.9:
			target = npc
	if target:  # saamne ki taraf mudo
		var d := target.position - player.position
		aim_at(atan2(-d.x,-d.z))
		target.body.rotation.y = atan2(d.x,d.z)
		target.hit()
	punch_side = not punch_side
	avatar.act("Punch_Cross" if punch_side else "Punch_Jab", 0.55)
func drive(delta: float, move: Vector2) -> void:
	driving.throttle = -move.y
	driving.steer = move.x
	driving.nitro = running
	driving.braking = Input.is_action_pressed("ui_accept") or jump_held or menu.visible
	player.position = driving.position
	avatar.rotation.y = driving.rotation.y
	if look_id == -1 and absf(driving.speed) > 1.0:
		camera_yaw = lerp_angle(camera_yaw, driving.rotation.y, minf(1.0,delta*3.0))
func aim_at(yaw: float) -> void:
	aim_yaw = yaw
	aim_left = 0.8
	avatar.rotation.y = yaw
func jump_action() -> void:
	if driving: return
	if player.is_on_floor(): player.velocity.y=7.0 if get("br") == true else 5.5
func _physics_process(delta: float) -> void:
	var move := Vector2.ZERO
	if not menu.visible:
		move = Input.get_vector("ui_left","ui_right","ui_up","ui_down") + stick
		if Input.is_action_just_pressed("ui_accept"): jump_action()
	if move.length()>1: move=move.normalized()
	punch_wait -= delta
	aim_left -= delta
	car_button.visible = not menu.visible and (driving != null or nearest_car() != null)
	if driving:
		drive(delta,move)
		update_camera(delta)
		return
	var big: bool = get("br") == true  # BR island door aur bada hai
	var speed := gait_speed(move.length(), big)
	var forward := Vector3(-sin(camera_yaw),0,-cos(camera_yaw))
	var right := Vector3(cos(camera_yaw),0,-sin(camera_yaw))
	var direction := (right*move.x-forward*move.y).normalized() if move.length() > 0.12 else Vector3.ZERO
	# asli insaan jaisa: dheere raftaar pakadna, thoda jaldi rukna
	var flat := Vector2(player.velocity.x, player.velocity.z)
	var wanted := Vector2(direction.x, direction.z) * speed
	var rate := 8.0 if wanted.length() > flat.length() else 13.0
	if not player.is_on_floor(): rate = 4.0
	flat = flat.move_toward(wanted, rate*delta)
	player.velocity.x = flat.x
	player.velocity.z = flat.y
	if not player.is_on_floor(): player.velocity.y-=15.0*delta
	player.move_and_slide()
	step_up(direction)
	var mid := 1200.0 if big else 0.0
	var edge := Island.HALF + 45.0 if big else 78.0
	player.position.x=clampf(player.position.x,mid-edge,mid+edge)
	player.position.z=clampf(player.position.z,-edge,edge)
	if aim_left > 0.0: avatar.rotation.y = aim_yaw
	elif direction.length()>0.1: avatar.rotation.y=lerp_angle(avatar.rotation.y,atan2(-direction.x,-direction.z),minf(1.0,delta*9.0))
	# samundar mein gir gaye to kinare par wapas
	if big and player.position.y < -3.0 and player.position.y > -20.0:
		var x := clampf(player.position.x, mid - Island.HALF + 8.0, mid + Island.HALF - 8.0)
		var z := clampf(player.position.z, -Island.HALF + 8.0, Island.HALF - 8.0)
		player.position = Vector3(x, Island.height(x, z) + 0.5, z)
		player.velocity = Vector3.ZERO
	update_camera(delta)
# joystick halka = tehelna, poora = jog, RUN = sprint. BR island bada hai, isliye wahan thoda tez.
func gait_speed(push: float, big: bool) -> float:
	if avatar.crouching: return 0.9
	if running: return 6.5 if big else 4.8
	if push < 0.75: return lerpf(0.9, 1.8 if big else 1.4, clampf((push-0.12)/0.6, 0.0, 1.0))
	return 4.2 if big else 3.2
# seedhi, chabutra, chhoti deewar: bina jump ke upar chadh jao
func step_up(wish: Vector3) -> void:
	if wish.length() < 0.1 or not player.is_on_wall() or not player.is_on_floor(): return
	var up := Vector3(0, 0.65, 0)
	var ahead := wish.normalized() * 0.3
	var from := player.global_transform
	if player.test_move(from, up): return
	from.origin += up
	if player.test_move(from, ahead): return
	from.origin += ahead
	var under := KinematicCollision3D.new()
	if not player.test_move(from, -up, under): return
	var landing := from.origin + under.get_travel()
	if landing.y > player.global_position.y + 0.04: player.global_position = landing
func update_camera(delta: float) -> void:
	var head := player.position+Vector3(0,1.5,0)
	var far: float = driving.cam_dist if driving else 4.0
	var offset := Vector3(sin(camera_yaw)*cos(camera_pitch),sin(camera_pitch),cos(camera_yaw)*cos(camera_pitch))*far
	var spot := head+offset
	var query := PhysicsRayQueryParameters3D.create(head,spot,1)
	query.exclude = [player.get_rid()]
	if driving: query.exclude = [player.get_rid(), driving.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty(): spot = hit.position+(head-hit.position).limit_length(0.4)
	if not camera_ready:
		camera.position=spot
		camera_ready=true
	else:
		camera.position=camera.position.lerp(spot,minf(1.0,delta*12.0))
	if camera.position.distance_to(head) < 0.3:  # deewar bilkul sir se lagi ho
		camera.position = head + offset.normalized() * 0.3
	camera.look_at(head)
func make_avatar(look: int) -> Node3D:
	var a := Avatar.new()
	a.look = look
	a.mine = true
	Avatar.bundle = str(call("pref", "pass", "bundle", "")) if has_method("pref") else ""
	return a
func circle(d: int, fill: Color) -> ImageTexture:
	var img := Image.create(d,d,false,Image.FORMAT_RGBA8)
	for y in d:
		for x in d:
			var r := Vector2(x+0.5-d/2.0,y+0.5-d/2.0).length()
			if r < d/2.0-3: img.set_pixel(x,y,fill)
			elif r < d/2.0: img.set_pixel(x,y,Color(1,1,1,0.7))
	return ImageTexture.create_from_image(img)
# ---------- menu ----------
func build_menu(layer: CanvasLayer) -> void:
	var saved := ConfigFile.new()
	saved.load("user://settings.cfg")
	menu = PanelContainer.new()
	layer.add_child(menu)
	menu.position = Vector2(get_viewport().get_visible_rect().size.x/2-230,10)
	menu.custom_minimum_size = Vector2(460,0)
	var list := VBoxContainer.new()
	menu.add_child(list)
	list.add_theme_constant_override("separation",8)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.035,0.055,0.09,0.91)
	panel_style.border_color = Color(0.19,0.49,0.72,0.9)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(14)
	panel_style.set_content_margin_all(16)
	menu.add_theme_stylebox_override("panel",panel_style)
	name_box = field(list,"Tumhara naam",saved.get_value("online","name",""),14)
	room_box = field(list,"Room code (dost ke saath same)",saved.get_value("online","room",""),12)
	url_box = field(list,"Server link (xxxx.onrender.com)",saved.get_value("online","url",""),200)
	if url_box.text.strip_edges() == "": url_box.text = FileAccess.get_file_as_string("res://server_link.txt").strip_edges()
	var pick := Button.new()
	pick.custom_minimum_size.y = 44
	pick.text = "CHARACTER: %s  (badalne ke liye dabao)" % Avatar.LOOKS[look_index][0]
	pick.pressed.connect(func():
		look_index = (look_index+1) % Avatar.LOOKS.size()
		if Avatar.LOOKS[look_index][1] == "priya": look_index += 1  # Priya ab kahani ka character hai
		avatar.set_look(look_index)
		pick.text = "CHARACTER: %s  (badalne ke liye dabao)" % Avatar.LOOKS[look_index][0]
		var prefs := ConfigFile.new()
		prefs.load("user://settings.cfg")
		prefs.set_value("player","look",look_index)
		prefs.save("user://settings.cfg"))
	list.add_child(pick)
	menu_button(list,"ONLINE KHELO",join_online)
	menu_button(list,"OFFLINE KHELO",func(): menu.hide())
	high_quality = saved.get_value("video","high",false)
	quality_button = Button.new()
	quality_button.custom_minimum_size.y = 44
	quality_button.pressed.connect(toggle_quality)
	list.add_child(quality_button)
	apply_quality()
	status = Label.new()
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(status)
	leave_button = Button.new()
	leave_button.text = "MENU"
	leave_button.position = Vector2(get_viewport().get_visible_rect().size.x-130,20)
	leave_button.size = Vector2(100,50)
	leave_button.pressed.connect(func(): disconnect_online(""))
	layer.add_child(leave_button)
	menu.visibility_changed.connect(func(): leave_button.visible = not menu.visible)
	leave_button.hide()
func field(parent: Node, hint: String, value: String, limit: int) -> LineEdit:
	var f := LineEdit.new()
	f.placeholder_text = hint
	f.text = value
	f.max_length = limit
	f.custom_minimum_size.y = 48
	parent.add_child(f)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.07,0.11,0.17,0.95)
	st.border_color = Color(0.22,0.36,0.5)
	st.set_border_width_all(1)
	st.set_corner_radius_all(7)
	st.set_content_margin_all(10)
	f.add_theme_stylebox_override("normal",st)
	f.add_theme_color_override("font_color",Color.WHITE)
	return f
func menu_button(parent: Node, text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 52
	b.pressed.connect(action)
	parent.add_child(b)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.035,0.30,0.52) if text.begins_with("ONLINE") else Color(0.25,0.13,0.43)
	st.set_corner_radius_all(8)
	st.border_color = Color(0.3,0.75,0.95)
	st.set_border_width_all(1)
	b.add_theme_stylebox_override("normal",st)
	b.add_theme_color_override("font_color",Color.WHITE)
func apply_quality() -> void:
	get_meta("sun").shadow_enabled = high_quality
	var env: Environment = get_meta("world_environment").environment
	env.adjustment_contrast = 1.02 if high_quality else 1.05
	env.fog_density = 0.0018 if high_quality else 0.0025
	get_viewport().msaa_3d = Viewport.MSAA_2X if high_quality else Viewport.MSAA_DISABLED
	get_viewport().scaling_3d_scale = 1.0 if high_quality else 0.65
	quality_button.text = "GRAPHICS: PREMIUM" if high_quality else "GRAPHICS: SMOOTH"
func toggle_quality() -> void:
	high_quality = not high_quality
	apply_quality()
	var saved := ConfigFile.new()
	saved.load("user://settings.cfg")
	saved.set_value("video","high",high_quality)
	saved.save("user://settings.cfg")
# ---------- online ----------
func server_url(text: String) -> String:
	var u := text.strip_edges().trim_suffix("/")
	# phone ka keyboard "Https://" likh deta hai, aur log http:// bhi daal dete hain
	for pair in [["https://", "wss://"], ["http://", "ws://"], ["wss://", "wss://"], ["ws://", "ws://"]]:
		if u.to_lower().begins_with(pair[0]): return pair[1] + u.substr(pair[0].length())
	return "wss://" + u
var retries := 0

# connection toot jaye to 3 baar khud jodne ki koshish
func reconnect() -> void:
	retries -= 1
	socket.close()
	for id in others: others[id].node.queue_free()
	others.clear()
	join_sent = false
	my_id = 0
	connect_time = 0.0
	socket = WebSocketPeer.new()
	socket.connect_to_url(server_url(url_box.text))

func join_online() -> void:
	if url_box.text.strip_edges()=="":
		status.text="Pehle server link daalo"
		return
	disconnect_online("")
	var saved := ConfigFile.new()
	saved.load("user://settings.cfg")
	saved.set_value("online","name",name_box.text)
	saved.set_value("online","room",room_box.text)
	saved.set_value("online","url",url_box.text)
	saved.save("user://settings.cfg")
	socket = WebSocketPeer.new()
	if socket.connect_to_url(server_url(url_box.text)) != OK:
		disconnect_online("Server link galat hai")
		return
	status.text="Connect ho raha hai... (pehli baar 1 minute lag sakta hai)"
func disconnect_online(reason: String) -> void:
	if socket: socket.close()
	socket = null
	retries = 0
	join_sent = false
	my_id = 0
	connect_time = 0.0
	for id in others: others[id].node.queue_free()
	others.clear()
	running = false
	jump_held = false
	stick = Vector2.ZERO
	touch_id = -1
	look_id = -1
	if joystick_knob: joystick_knob.position=joystick_base-Vector2(22,22)
	status.text = reason
	menu.show()
func _process(delta: float) -> void:
	for id in others:
		var o = others[id]
		o.node.position = o.node.position.lerp(o.target,minf(1.0,delta*12.0))
		o.node.rotation.y = lerp_angle(o.node.rotation.y,o.angle,minf(1.0,delta*12.0))
	if not socket: return
	socket.poll()
	var state := socket.get_ready_state()
	if state == WebSocketPeer.STATE_CONNECTING or (state == WebSocketPeer.STATE_OPEN and my_id == 0):
		connect_time += delta
		if connect_time > 90.0:
			disconnect_online("Server jawab nahi de raha. Link check karo.")
			return
	if state == WebSocketPeer.STATE_CLOSED:
		if retries > 0:
			status.text = "Connection toota, dobara jod rahe hain..."
			reconnect()
			return
		disconnect_online("Connection toot gaya. Dobara ROOM MEIN JUDO dabao.")
		return
	if state != WebSocketPeer.STATE_OPEN: return
	if not join_sent:
		join_sent = true
		socket.send_text(JSON.stringify({"t":"join","name":name_box.text,"room":room_code()}))
	while socket and socket.get_available_packet_count() > 0:
		var packet := socket.get_packet()
		if socket.was_string_packet(): handle(JSON.parse_string(packet.get_string_from_utf8()))
		else: hear(packet)
	if not socket or my_id == 0: return
	send_timer += delta
	if send_timer >= 1.0/15.0:
		send_timer = 0.0
		var p := player.position
		socket.send_text(JSON.stringify({"t":"s","x":p.x,"y":p.y,"z":p.z,"r":avatar.rotation.y}))
func room_code() -> String:
	return room_box.text
func hear(_packet: PackedByteArray) -> void:
	pass
func handle(m) -> void:
	if typeof(m) != TYPE_DICTIONARY: return
	match m.get("t",""):
		"welcome":
			retries = 3
			my_id = int(m.id)
			status.text = ""
			menu.hide()
		"full":
			disconnect_online("Room full hai (8 players). Dusra room code daalo.")
		"join":
			add_other(int(m.id),str(m.name))
		"s":
			var id := int(m.id)
			if others.has(id):
				others[id].target = Vector3(m.x,m.y,m.z)
				others[id].angle = float(m.r)
		"left":
			var id := int(m.id)
			if others.has(id):
				others[id].node.queue_free()
				others.erase(id)
func add_other(id: int, player_name: String) -> void:
	var n := make_avatar(id % Avatar.POLICE)
	var tag := Label3D.new()
	tag.text = player_name
	tag.position.y = 2.25
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 64
	tag.pixel_size = 0.005
	n.add_child(tag)
	add_child(n)
	n.position = Vector3(2,0,2)
	others[id] = {"node":n,"target":Vector3(2,0,2),"angle":0.0,"tag":tag,"name":player_name}
func _input(event: InputEvent) -> void:
	if menu.visible:
		if touch_id != -1 or look_id != -1:
			touch_id=-1
			look_id=-1
			stick=Vector2.ZERO
			if joystick_knob: joystick_knob.position=joystick_base-Vector2(22,22)
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if stick_zone(event.position) and touch_id==-1:
				touch_id=event.index
				move_stick(event.position)  # jahan ungli, wahin joystick
				update_stick(event.position)
			elif event.position.x>get_viewport().get_visible_rect().size.x*0.45 and look_id==-1 and not over_action_button(event.position):
				look_id=event.index
		elif event.index==touch_id:
			touch_id=-1
			stick=Vector2.ZERO
			move_stick(joystick_home)
			joystick_knob.position=joystick_base-Vector2(22,22)
		elif event.index==look_id:
			look_id=-1
	if event is InputEventScreenDrag:
		if event.index==touch_id: update_stick(event.position)
		elif event.index==look_id:
			camera_yaw-=event.relative.x*0.008*look_scale()
			camera_pitch=clampf(camera_pitch+event.relative.y*0.006*look_scale(),-0.15,0.85)

func stick_zone(pos: Vector2) -> bool:
	var size := get_viewport().get_visible_rect().size
	if pos.distance_to(joystick_home) < 100.0: return true
	return pos.x < size.x * 0.4 and pos.y > size.y * 0.45 and not over_action_button(pos)

var pad: TouchScreenButton
func move_stick(at: Vector2) -> void:
	joystick_base = at
	if pad: pad.position = at - Vector2(60, 60)

func update_stick(pos: Vector2) -> void:
	var offset=(pos-joystick_base).limit_length(60.0)
	stick=offset/60.0
	joystick_knob.position=joystick_base+offset-Vector2(22,22)

func over_action_button(pos: Vector2) -> bool:
	var size=get_viewport().get_visible_rect().size
	return Rect2(size-Vector2(220,305),Vector2(100,100)).has_point(pos) or Rect2(size-Vector2(335,120),Vector2(190,120)).has_point(pos) or Rect2(size-Vector2(145,260),Vector2(145,260)).has_point(pos) or Rect2(size-Vector2(140,size.y),Vector2(140,80)).has_point(pos)

func look_scale() -> float:
	return 1.0
