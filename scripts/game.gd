extends Node3D
const City = preload("res://scripts/city.gd")
const Avatar = preload("res://scripts/avatar.gd")
var player: CharacterBody3D
var camera: Camera3D
var stick: Vector2 = Vector2.ZERO
var running := false
var touch_id := -1
var look_id := -1
var camera_yaw := 0.0
var camera_pitch := 0.25
var camera_ready := false
var joystick_knob: Control
var joystick_base := Vector2(90,460)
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
	player.position = Vector3(2,0,2)
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	collider.shape = capsule
	collider.position.y = 0.9
	player.add_child(collider)
	avatar = make_avatar(Color("315b85"))
	player.add_child(avatar)
	camera = Camera3D.new()
	add_child(camera)
	camera.current = true
	camera.fov = 66
	var layer := CanvasLayer.new()
	add_child(layer)
	var pad := TouchScreenButton.new()
	pad.texture_normal = circle(120,Color(1,1,1,0.16))
	pad.position = joystick_base-Vector2(60,60)
	layer.add_child(pad)
	var ui := Control.new()
	layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var label := Label.new()
	label.text = "PREMIUM CITY"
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
	pad.position = joystick_base-Vector2(60,60)
	joystick_knob.position = joystick_base-Vector2(22,22)
	var jump := touch_button(layer,"JUMP",Vector2(width-125,viewport_size.y-120))
	jump.pressed.connect(jump_action)
	var run := touch_button(layer,"RUN",Vector2(width-215,viewport_size.y-190))
	run.pressed.connect(func(): running=true)
	run.released.connect(func(): running=false)
	build_menu(layer)
func touch_button(parent: Node, text: String, pos: Vector2) -> TouchScreenButton:
	var b := TouchScreenButton.new()
	b.texture_normal=circle(92,Color(0.05,0.07,0.12,0.55))
	b.position=pos
	parent.add_child(b)
	var l := Label.new()
	l.text=text
	l.size=Vector2(92,92)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	b.add_child(l)
	return b
func jump_action() -> void:
	if player.is_on_floor(): player.velocity.y=5.5
func _physics_process(delta: float) -> void:
	var move := Vector2.ZERO
	if not menu.visible:
		move = Input.get_vector("ui_left","ui_right","ui_up","ui_down") + stick
		if Input.is_action_just_pressed("ui_accept"): jump_action()
	if move.length()>1: move=move.normalized()
	var speed := 7.0 if running else 4.0
	var forward := Vector3(-sin(camera_yaw),0,-cos(camera_yaw))
	var right := Vector3(cos(camera_yaw),0,-sin(camera_yaw))
	var direction := right*move.x-forward*move.y
	player.velocity.x=move_toward(player.velocity.x,direction.x*speed,18.0*delta)
	player.velocity.z=move_toward(player.velocity.z,direction.z*speed,18.0*delta)
	if not player.is_on_floor(): player.velocity.y-=15.0*delta
	player.move_and_slide()
	player.position.x=clampf(player.position.x,-49.0,49.0)
	player.position.z=clampf(player.position.z,-49.0,49.0)
	if direction.length()>0.1: avatar.rotation.y=lerp_angle(avatar.rotation.y,atan2(-direction.x,-direction.z),minf(1.0,delta*12.0))
	update_camera(delta)
func update_camera(delta: float) -> void:
	var head := player.position+Vector3(0,1.5,0)
	var offset := Vector3(sin(camera_yaw)*cos(camera_pitch),sin(camera_pitch),cos(camera_yaw)*cos(camera_pitch))*4.6
	var wanted := head+offset
	var query := PhysicsRayQueryParameters3D.create(head,wanted)
	query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty(): wanted = hit.position+(head-hit.position).limit_length(0.4)
	if not camera_ready:
		camera.position=wanted
		camera_ready=true
	else:
		camera.position=camera.position.lerp(wanted,minf(1.0,delta*12.0))
	camera.look_at(head)
func make_avatar(shirt: Color) -> Node3D:
	var a := Avatar.new()
	a.shirt = shirt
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
	menu_button(list,"ONLINE KHELO",join_online)
	menu_button(list,"OFFLINE KHELO",func(): menu.hide())
	high_quality = saved.get_value("video","high",true)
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
	env.adjustment_contrast = 1.12 if high_quality else 1.05
	env.fog_density = 0.0018 if high_quality else 0.0025
	get_viewport().msaa_3d = Viewport.MSAA_2X if high_quality else Viewport.MSAA_DISABLED
	get_viewport().scaling_3d_scale = 1.0 if high_quality else 0.75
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
	if u.begins_with("https://"): return "wss://"+u.substr(8)
	if u.begins_with("ws://") or u.begins_with("wss://"): return u
	return "wss://"+u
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
	join_sent = false
	my_id = 0
	connect_time = 0.0
	for id in others: others[id].node.queue_free()
	others.clear()
	running = false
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
		disconnect_online("Connection toot gaya. Dobara ONLINE KHELO dabao.")
		return
	if state != WebSocketPeer.STATE_OPEN: return
	if not join_sent:
		join_sent = true
		socket.send_text(JSON.stringify({"t":"join","name":name_box.text,"room":room_box.text}))
	while socket and socket.get_available_packet_count() > 0:
		handle(JSON.parse_string(socket.get_packet().get_string_from_utf8()))
	if not socket or my_id == 0: return
	send_timer += delta
	if send_timer >= 1.0/15.0:
		send_timer = 0.0
		var p := player.position
		socket.send_text(JSON.stringify({"t":"s","x":p.x,"y":p.y,"z":p.z,"r":avatar.rotation.y}))
func handle(m) -> void:
	if typeof(m) != TYPE_DICTIONARY: return
	match m.get("t",""):
		"welcome":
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
	var n := make_avatar(Color.from_hsv(fmod(id*0.27,1.0),0.7,0.8))
	var tag := Label3D.new()
	tag.text = player_name
	tag.position.y = 2.25
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 64
	tag.pixel_size = 0.005
	n.add_child(tag)
	add_child(n)
	n.position = Vector3(2,0,2)
	others[id] = {"node":n,"target":Vector3(2,0,2),"angle":0.0}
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
			if event.position.distance_to(joystick_base)<100.0 and touch_id==-1:
				touch_id=event.index
				update_stick(event.position)
			elif event.position.x>get_viewport().get_visible_rect().size.x*0.45 and look_id==-1 and not over_action_button(event.position):
				look_id=event.index
		elif event.index==touch_id:
			touch_id=-1
			stick=Vector2.ZERO
			joystick_knob.position=joystick_base-Vector2(22,22)
		elif event.index==look_id:
			look_id=-1
	if event is InputEventScreenDrag:
		if event.index==touch_id: update_stick(event.position)
		elif event.index==look_id:
			camera_yaw-=event.relative.x*0.008
			camera_pitch=clampf(camera_pitch+event.relative.y*0.006,-0.15,0.85)

func update_stick(pos: Vector2) -> void:
	var offset=(pos-joystick_base).limit_length(60.0)
	stick=offset/60.0
	joystick_knob.position=joystick_base+offset-Vector2(22,22)

func over_action_button(pos: Vector2) -> bool:
	var size=get_viewport().get_visible_rect().size
	return Rect2(size-Vector2(145,215),Vector2(145,215)).has_point(pos) or Rect2(size-Vector2(140,size.y),Vector2(140,80)).has_point(pos)
