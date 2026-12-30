extends "res://scripts/talk.gd"
# Bahut saare log, andar jaane layak Tower (lift + terrace), Ghar, aur premium look
const FLOOR := 3.2
# [markaz, aadhi chaudai, manzil (terrace samet), naam]
const HOUSES := [[Vector3(17, 0, 17), 6.0, 4, "TOWER"], [Vector3(-17, 0, 16), 5.0, 2, "GHAR"]]
# [naam, look, x, manzil, z, x2, z2]  -- x2,z2 alag ho to tehelte hain
const FOLK := [
	["Anjali","anjali", 6.6,0,13, 6.6,24], ["Kabir","kabir", -6.6,0,-16, -6.6,-26], ["Kavya","kavya", 12,0,6.6, 26,6.6], ["Arjun","arjun", -12,0,-6.6, -30,-6.6],
	["Simran","simran", -6.6,0,30, -6.6,45], ["Imran","imran", 6.6,0,-33, 6.6,-46], ["Neha","neha", 36,0,6.6, 45,6.6], ["Raj","raj", -36,0,6.6, -47,6.6],
	["Riya","riya", -7.4,0,-5.6, -7.4,-5.6], ["Dev","dev", -7.4,0,-7.0, -7.4,-7.0], ["Meera","meera", 7.4,0,-6.0, 7.4,-6.0], ["Sam","sam", 7.4,0,-7.4, 7.4,-7.4],
	["Pooja","anjali", 14,0,19, 14,19], ["Vikram","arjun", 19,0,19.5, 19,19.5],
	["Tanya","riya", 14.5,1,18, 20,14], ["Aditya","kabir", 19,2,19, 19,19], ["Isha","kavya", 17.6,2,19, 17.6,19],
	["Nikhil","raj", 14,3,15, 14,20], ["Sana","simran", 20,3,19, 20,19], ["Rahul","dev", 20,3,17.7, 20,17.7],
	["Aisha","meera", -19,0,17, -19,17], ["Karan","imran", -15,1,17, -15,17],
	["Mohit","sam", 6.6,0,55, 6.6,68], ["Nisha","neha", -55,0,-6.6, -70,-6.6],
]
const HELLOS := ["Hi! Kaise ho?", "Arre, namaste!", "Hello, naye ho yahan?", "Kya haal hai?"]
const GUPSHUP := [["Kal movie chalein?", "Haan, pakka!"], ["Chai peeyoge?", "Adrak wali ho to."], ["Terrace se view dekha?", "Kamaal hai!"], ["Aaj garmi hai na?", "Haan yaar."]]
var folk := []
var blocks := []
const Batch = preload("res://scripts/batch.gd")
var lift_button: TouchScreenButton
var bubbles := []
var gup_wait := 3.0
var gup_step := 0
var hello_wait := 5.0
var greeted := {}
var lod_wait := 0.0
var title_card: Control

func _ready() -> void:
	super._ready()
	for h in HOUSES: build_house(h[0], h[1], h[2], h[3])
	Batch.merge(self, blocks)
	blocks.clear()
	for f in FOLK:
		var npc := Npc.new()
		npc.look = look_of(f[1])
		var y: float = 0.07 + f[3] * FLOOR + (0.05 if f[3] > 0 else 0.0)
		npc.from = Vector3(f[2], y, f[4])
		npc.to = Vector3(f[5], y, f[6])
		npc.position = npc.from
		add_child(npc)
		npcs.append(npc)
		npc.set_meta("name", f[0])
		npc.set_meta("female", f[1] in Avatar.FEMALE)
		folk.append(npc)
		add_tag(npc, f[0])
	for pair in [["Riya", "Dev"], ["Meera", "Sam"], ["Aditya", "Isha"], ["Sana", "Rahul"]]:
		var a := person(pair[0])
		var b := person(pair[1])
		a.body.rotation.y = atan2(-(b.position.x - a.position.x), -(b.position.z - a.position.z))
		b.body.rotation.y = atan2(-(a.position.x - b.position.x), -(a.position.z - b.position.z))
		bubbles.append([bubble(a), bubble(b)])
	var layer: CanvasLayer = punch_button.get_parent()
	var view := get_viewport().get_visible_rect().size
	lift_button = touch_button(layer, "LIFT", Vector2.ZERO)
	lift_button.pressed.connect(use_lift)
	place(lift_button, Vector2(view.x / 2 + 60, view.y - 135), 92)
	lift_button.hide()
	layer.move_child(panel, -1)
	premium_menu(layer, view)
	apply_quality()

# ---------- premium look ----------
func premium_menu(layer: CanvasLayer, view: Vector2) -> void:
	title_card = Control.new()
	title_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(title_card)
	layer.move_child(title_card, menu.get_index())
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.02, 0.05, 0.45)
	shade.size = view
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_card.add_child(shade)
	menu.position = Vector2(view.x - 490, 10)
	var gold := Color(1.0, 0.82, 0.4)
	for item in [["PREMIUM", 62, gold, 150], ["CITY", 96, Color.WHITE, 215], ["Ghoomo  •  Baat karo  •  Dosti karo", 19, Color(0.8, 0.87, 1.0), 340]]:
		var l := hud_label(title_card, Vector2(30, item[3]), item[1])
		l.text = item[0]
		l.modulate = item[2]
		l.size = Vector2(view.x - 530, item[1] + 20)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var st := box(Color(0.03, 0.045, 0.08, 0.93), gold, 18)
	st.set_content_margin_all(16)
	menu.add_theme_stylebox_override("panel", st)
	for b in menu.find_children("*", "Button", true, false):
		var style := box(Color(0.09, 0.12, 0.2), Color(gold, 0.75), 10)
		if b.text.begins_with("OFFLINE"):
			style = box(Color(0.55, 0.39, 0.08), gold, 10)
		for state in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(state, style)

func apply_quality() -> void:
	super.apply_quality()
	var env: Environment = get_meta("world_environment").environment
	env.glow_enabled = high_quality
	env.glow_intensity = 0.65
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.5
	env.tonemap_mode = Environment.TONE_MAPPER_ACES if high_quality else Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0 if high_quality else 2.0
	env.tonemap_exposure = 1.18 if high_quality else 1.0
	env.adjustment_saturation = 1.1 if high_quality else 1.04
	RenderingServer.directional_shadow_atlas_set_size(4096 if high_quality else 2048, true)
	get_viewport().anisotropic_filtering_level = Viewport.ANISOTROPY_8X if high_quality else Viewport.ANISOTROPY_2X

# ---------- naye log ----------
func look_of(key: String) -> int:
	for i in Avatar.LOOKS.size():
		if Avatar.LOOKS[i][1] == key: return i
	return 0

func person(who: String) -> Node3D:
	for n in folk:
		if n.get_meta("name") == who: return n
	return null

func add_tag(npc: Node3D, text: String) -> void:
	var tag := Label3D.new()
	tag.text = text
	tag.position.y = 2.05
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 40
	tag.pixel_size = 0.005
	tag.visibility_range_end = 14.0
	npc.add_child(tag)

func bubble(npc: Node3D) -> Label3D:
	var l := Label3D.new()
	l.position.y = 2.35
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 40
	l.pixel_size = 0.005
	l.modulate = Color(1.0, 0.92, 0.6)
	l.visibility_range_end = 18.0
	npc.add_child(l)
	return l

# ---------- imaaratein ----------
func paint(color: Color, rough := 0.8, glass := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if not glass and rough >= 0.8:
		m.albedo_texture = load("res://assets/tex/plaster.jpg")
		m.normal_enabled = true
		m.normal_texture = load("res://assets/tex/plaster_n.jpg")
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE / 3.0
	if glass:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func block(pos: Vector3, size: Vector3, m: Material, hit := true) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = m
	node.position = pos
	add_child(node)
	blocks.append(node)
	if hit: wall_body(pos, size)

func wall_body(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	shape.shape = b
	body.add_child(shape)
	body.position = pos
	add_child(body)

func sign_text(text: String, pos: Vector3, turn: float, px := 0.01) -> void:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.rotation.y = turn
	l.font_size = 72
	l.pixel_size = px
	l.modulate = Color(1.0, 0.85, 0.4)
	l.outline_size = 12
	l.double_sided = false
	add_child(l)

func build_house(c: Vector3, half: float, levels: int, title: String) -> void:
	var tower := title == "TOWER"
	var wall := paint(Color("e2d3b6") if tower else Color("b5654a"))
	var floor_m := paint(Color("6e4f36") if not tower else Color("575d69"), 0.85)
	var trim := paint(Color("232733"), 0.4)
	var glass := paint(Color(0.45, 0.7, 0.9, 0.2), 0.05, true)
	var sofa := paint(Color("7a2f52") if tower else Color("2f5d7a"))
	var wide := half * 2.0
	for f in levels:
		var y := f * FLOOR
		var roof := f == levels - 1
		if f == 0: block(c + Vector3(0, 0.08, 0), Vector3(wide, 0.04, wide), floor_m, false)
		else: block(c + Vector3(0, y - 0.05, 0), Vector3(wide, 0.2, wide), floor_m)
		if roof:  # terrace ki railing: dikhne me neechi, par koi gir nahi sakta
			for s in [-1, 1]:
				block(c + Vector3(0, y + 0.55, s * half), Vector3(wide, 1.0, 0.1), glass, false)
				block(c + Vector3(s * half, y + 0.55, 0), Vector3(0.1, 1.0, wide), glass, false)
				block(c + Vector3(0, y + 1.08, s * half), Vector3(wide, 0.08, 0.2), trim, false)
				block(c + Vector3(s * half, y + 1.08, 0), Vector3(0.2, 0.08, wide), trim, false)
				wall_body(c + Vector3(0, y + 1.5, s * half), Vector3(wide, 3.0, 0.2))
				wall_body(c + Vector3(s * half, y + 1.5, 0), Vector3(0.2, 3.0, wide))
		else:
			# teen taraf neeche deewar, upar khidki; aage (sadak ki taraf) darwaza
			for side in [[Vector3(0, 0, half), true], [Vector3(half, 0, 0), false], [Vector3(-half, 0, 0), false]]:
				var p: Vector3 = c + side[0] + Vector3(0, y, 0)
				var along: bool = side[1]
				block(p + Vector3(0, 0.55, 0), Vector3(wide, 1.1, 0.2) if along else Vector3(0.2, 1.1, wide), wall, false)
				block(p + Vector3(0, 2.8, 0), Vector3(wide, 0.6, 0.2) if along else Vector3(0.2, 0.6, wide), wall, false)
				block(p + Vector3(0, 1.8, 0), Vector3(wide, 1.4, 0.05) if along else Vector3(0.05, 1.4, wide), glass, false)
				for i in [-1.0, -0.33, 0.33, 1.0]:
					var at: Vector3 = Vector3(i * (half - 0.1), 1.8, 0) if along else Vector3(0, 1.8, i * (half - 0.1))
					block(p + at, Vector3(0.3, 1.4, 0.24) if along else Vector3(0.24, 1.4, 0.3), wall, false)
				wall_body(p + Vector3(0, 1.55, 0), Vector3(wide, 3.1, 0.2) if along else Vector3(0.2, 3.1, wide))
			var front := c + Vector3(0, y, -half)
			if f == 0:
				var part := half - 1.2
				for s in [-1, 1]:
					block(front + Vector3(s * (1.2 + part / 2.0), 1.55, 0), Vector3(part, 3.1, 0.2), wall)
					block(front + Vector3(s * 1.25, 1.3, -0.05), Vector3(0.12, 2.6, 0.3), trim, false)
				block(front + Vector3(0, 2.85, 0), Vector3(2.4, 0.5, 0.2), wall)
			else:
				block(front + Vector3(0, 0.55, 0), Vector3(wide, 1.1, 0.2), wall, false)
				block(front + Vector3(0, 1.8, 0), Vector3(wide, 1.4, 0.05), glass, false)
				block(front + Vector3(0, 2.8, 0), Vector3(wide, 0.6, 0.2), wall, false)
				wall_body(front + Vector3(0, 1.55, 0), Vector3(wide, 3.1, 0.2))
			var light := OmniLight3D.new()
			light.position = c + Vector3(0, y + 2.6, 0)
			light.omni_range = half * 1.7
			light.light_energy = 0.6
			light.light_color = Color(1.0, 0.9, 0.75)
			add_child(light)
		# samaan: sofa, table, gamla
		var back := c + Vector3(-half * 0.45, y, half - 0.8)
		block(back + Vector3(0, 0.35, 0), Vector3(2.2, 0.4, 0.8), sofa)
		block(back + Vector3(0, 0.8, 0.32), Vector3(2.2, 0.6, 0.2), sofa, false)
		block(back + Vector3(0, 0.45, -1.3), Vector3(1.2, 0.08, 0.7), trim)
		block(c + Vector3(-half + 0.6, y + 0.3, -half + 0.6), Vector3(0.5, 0.6, 0.5), trim)
		block(c + Vector3(-half + 0.6, y + 0.9, -half + 0.6), Vector3(0.7, 0.6, 0.7), paint(Color("3f8a3a")), false)
		var lift := lift_spot(c, half, f)
		block(lift + Vector3(0.75, 1.2, 0), Vector3(0.12, 2.3, 1.5), paint(Color("c3c8ce"), 0.2), false)
		sign_text("LIFT", lift + Vector3(0.65, 2.55, 0), -PI / 2, 0.004)
		sign_text("TERRACE" if roof else ("GROUND" if f == 0 else "FLOOR %d" % f), c + Vector3(0, y + (1.4 if roof else 2.4), half - 0.15), PI, 0.005)
	sign_text(title, c + Vector3(0, FLOOR - 0.3, -half - 0.2), PI, 0.009)

func lift_spot(c: Vector3, half: float, level: int) -> Vector3:
	return c + Vector3(half - 1.0, level * FLOOR + 0.1, half - 1.2)

func house_at(p: Vector3) -> Array:
	for h in HOUSES:
		var c: Vector3 = h[0]
		if absf(p.x - c.x) < h[1] and absf(p.z - c.z) < h[1]: return h
	return []

func near_lift() -> Array:
	var h := house_at(player.position)
	if h.is_empty(): return []
	var level := clampi(roundi(player.position.y / FLOOR), 0, h[2] - 1)
	return [h, level] if player.position.distance_to(lift_spot(h[0], h[1], level)) < 2.2 else []

func use_lift() -> void:
	var found := near_lift()
	if found.is_empty() or menu.visible or driving or dead_time > 0.0: return
	var h: Array = found[0]
	var level: int = (found[1] + 1) % int(h[2])
	player.position = lift_spot(h[0], h[1], level) + Vector3(-0.8, 0.05, 0)
	player.velocity = Vector3.ZERO
	camera_ready = false
	if following: priya.position = player.position + Vector3(-1.1, 0, -0.6)
	message.text = "TERRACE" if level == h[2] - 1 else ("GROUND FLOOR" if level == 0 else "FLOOR %d" % level)
	flash = 1.5

# andar camera paas rahta hai
func update_camera(delta: float) -> void:
	if scene_time > 0.0 or scoped or driving or house_at(player.position).is_empty():
		super.update_camera(delta)
		return
	var head := player.position + Vector3(0, 1.5, 0)
	var out := Vector3(sin(camera_yaw) * cos(camera_pitch), sin(camera_pitch), cos(camera_yaw) * cos(camera_pitch))
	var spot := head + out * 3.2
	var q := PhysicsRayQueryParameters3D.create(head, spot, 1)
	q.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit: spot = hit.position.lerp(head, 0.12)
	camera.position = spot if not camera_ready else camera.position.lerp(spot, minf(1.0, delta * 14.0))
	camera_ready = true
	camera.look_at(head)

# ---------- log ----------
func open_talk() -> void:
	super.open_talk()
	if partner != "" and partner != "Priya" and partner_node.get_meta("female", false):
		say("Hi! Bolo?")

func liven(delta: float) -> void:
	# door wale log so jaate hain (phone tez chale)
	lod_wait -= delta
	if lod_wait <= 0.0:
		lod_wait = 0.5
		for n in npcs:
			var seen: bool = n.position.distance_to(player.position) < (40.0 if high_quality else 28.0)
			n.visible = seen
			n.process_mode = Node.PROCESS_MODE_INHERIT if seen else Node.PROCESS_MODE_DISABLED
	gup_wait -= delta
	if gup_wait <= 0.0:
		gup_wait = 2.8
		for i in bubbles.size():
			var lines: Array = GUPSHUP[(gup_step / 2 + i) % GUPSHUP.size()]
			bubbles[i][0].text = lines[0] if gup_step % 2 == 0 else ""
			bubbles[i][1].text = lines[1] if gup_step % 2 == 1 else ""
		gup_step += 1
	# paas aane par log khud bulate hain
	hello_wait -= delta
	if hello_wait > 0.0 or partner != "" or scene_time > 0.0 or subtitle.visible or not can_talk(): return
	for n in folk:
		var who: String = n.get_meta("name")
		if n.visible and not greeted.has(who) and not n.down() and player.position.distance_to(n.position) < 3.0:
			greeted[who] = true
			hello_wait = 9.0
			var text: String = HELLOS[randi() % HELLOS.size()]
			subtitle.text = "%s: %s" % [who, text]
			subtitle.show()
			speak(text, 1.3 if n.get_meta("female") else 0.85)
			get_tree().create_timer(3.0).timeout.connect(subtitle.hide)
			break

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	title_card.visible = menu.visible
	if not menu.visible: liven(delta)
	lift_button.visible = partner == "" and scene_time <= 0.0 and not menu.visible and driving == null and dead_time <= 0.0 and not near_lift().is_empty()

func over_action_button(pos: Vector2) -> bool:
	if lift_button.visible and Rect2(lift_button.position, Vector2(92, 92)).has_point(pos): return true
	return super.over_action_button(pos)
