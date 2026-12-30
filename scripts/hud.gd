extends "res://scripts/combat.gd"
# Premium HUD: gun slots, reload, scope, crouch, medkit, mini map
const Icon = preload("res://scripts/icon.gd")
const Radar = preload("res://scripts/radar.gd")
var root_ui: Control
var slots := []
var reload_button: TouchScreenButton
var scope_button: TouchScreenButton
var sit_button: TouchScreenButton
var med_button: TouchScreenButton
var run_button: TouchScreenButton
var jump_button: TouchScreenButton
var nade_button: TouchScreenButton
var armor_label: Label
const SLOT := Vector2(76, 60)
var radar: Control
var health_bar: ProgressBar
var energy_bar: ProgressBar
var ammo_label: Label
var cross: Label
var scoped := false
var laid_out := -1
var scope_sens := 1.0

func look_scale() -> float:
	return scope_sens if scoped else 1.0
var crouching := false
var medkits := 3
var healing := 0.0

func _ready() -> void:
	super._ready()
	var layer: CanvasLayer = punch_button.get_parent()
	var view := get_viewport().get_visible_rect().size
	for node in layer.find_children("*", "TouchScreenButton", true, false):
		if node.get_child_count() > 0:
			if node.get_child(0).text == "RUN": run_button = node
			if node.get_child(0).text == "JUMP": jump_button = node
	for node in layer.find_children("*", "Label", true, false):
		if node.text == "IG ARENA": node.hide()
	reload_button = touch_button(layer, "RELOAD", Vector2.ZERO)
	reload_button.pressed.connect(start_reload)
	scope_button = touch_button(layer, "SCOPE", Vector2.ZERO)
	scope_button.pressed.connect(func(): scoped = not scoped and gun > 0)
	sit_button = touch_button(layer, "SIT", Vector2.ZERO)
	sit_button.pressed.connect(func(): set_crouch(not crouching))
	med_button = touch_button(layer, "MEDKIT", Vector2.ZERO)
	med_button.pressed.connect(use_medkit)
	nade_button = touch_button(layer, "NADE", Vector2.ZERO)
	nade_button.pressed.connect(throw_grenade)
	place(punch_button, view + Vector2(-240, -240), 116)
	place(jump_button, view + Vector2(-108, -205), 92)
	place(sit_button, view + Vector2(-108, -100), 92)
	place(run_button, view + Vector2(-215, -108), 92)
	place(scope_button, view + Vector2(-108, -312), 92)
	place(reload_button, view + Vector2(-325, -100), 84)
	place(car_button, view + Vector2(-350, -212), 92)
	place(siren_button, view + Vector2(-228, -228), 92)
	place(med_button, Vector2(195, view.y - 100), 84)
	place(nade_button, view + Vector2(-215, -330), 82)
	add_child(preload("res://scripts/tactics.gd").new(self))
	add_child(preload("res://scripts/royale.gd").new(self))
	gun_button.modulate.a = 0.0
	gun_button.position = Vector2(-500, -500)

	radar = Radar.new()
	radar.game = self
	radar.position = Vector2(18, 16)
	radar.size = Vector2(150, 150)
	radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(radar)
	hud.position = Vector2(18, 172)
	health_bar = ProgressBar.new()
	health_bar.show_percentage = false
	health_bar.max_value = MAX_HP
	health_bar.position = Vector2(view.x / 2 - 150, view.y - 34)
	health_bar.size = Vector2(300, 14)
	health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	health_bar.add_theme_stylebox_override("background", box(Color(0, 0, 0, 0.6), Color(1, 0.8, 0.4), 6))
	health_bar.add_theme_stylebox_override("fill", box(Color.WHITE, Color.WHITE, 6))
	layer.add_child(health_bar)
	energy_bar = ProgressBar.new()  # EP: HP ke neeche peeli patti
	energy_bar.show_percentage = false
	energy_bar.max_value = MAX_EP
	energy_bar.position = Vector2(0, 18)
	energy_bar.size = Vector2(300, 8)
	energy_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	energy_bar.add_theme_font_size_override("font_size", 1)
	energy_bar.add_theme_stylebox_override("background", box(Color(0, 0, 0, 0.6), Color(0, 0, 0, 0.6), 4))
	energy_bar.add_theme_stylebox_override("fill", box(Color("ffd23a"), Color("ffd23a"), 4))
	health_bar.add_child(energy_bar)
	for i in GUNS.size():
		slots.append(weapon_slot(layer, i, Vector2(view.x - 134 - (GUNS.size() - i) * 80, 14)))
	ammo_label = hud_label(layer, Vector2(view.x - 516, 78), 22)
	ammo_label.size = Vector2(370, 30)
	ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	armor_label = hud_label(layer, Vector2(view.x / 2 - 150, view.y - 56), 15)
	armor_label.size = Vector2(300, 22)
	armor_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	armor_label.modulate = Color(0.7, 0.88, 1.0)
	cross = hud_label(layer, view / 2 - Vector2(20, 26), 40)
	cross.text = "+"
	cross.size = Vector2(40, 52)
	cross.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.move_child(menu, -1)

func box(fill: Color, edge: Color, corner: int) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = fill
	st.border_color = edge
	st.set_border_width_all(1)
	st.set_corner_radius_all(corner)
	return st

# gol, halka kaala button aur patla safed kinara
const ACCENT := {"RACE": Color("2fe0a0"), "NITRO": Color("4fc3ff"), "BRAKE": Color("ff6b6b")}

func disc(d: int, name := "") -> ImageTexture:
	var img := Image.create(d, d, false, Image.FORMAT_RGBA8)
	var main := name == "PUNCH"  # fire button bada aur saaf kinara
	var rim := 4.0 if main else 2.8
	var ring: Color = ACCENT.get(name, Color.WHITE)
	ring.a = 0.8 if ACCENT.has(name) else (0.65 if main else 0.28)
	for y in d:
		for x in d:
			var from := Vector2(x + 0.5 - d / 2.0, y + 0.5 - d / 2.0).length()
			var edge := d / 2.0 - 1.0 - from
			if edge <= -1.0: continue
			# premium: sone ka rim, gehra sheesha, upar halki chamak
			var t := float(y) / d
			var gold := Color(1.0, 0.95, 0.68).lerp(Color(0.80, 0.50, 0.07), t)
			var color := Color(0.10, 0.08, 0.14, 0.62).lerp(Color(0.02, 0.02, 0.04, 0.55), t)
			if t < 0.34: color = color.lerp(Color(1, 1, 1, color.a), 0.09)
			if edge < rim: color = gold
			elif edge < rim + 1.5: color = Color(0.12, 0.07, 0.0, 0.8)
			elif ACCENT.has(name) and edge < rim + 3.5: color = ring
			elif main and absf(edge - d * 0.11) < 1.0: color = Color(gold, 0.45)
			color.a *= clampf(edge + 1.0, 0.0, 1.0)
			img.set_pixel(x, y, color)
	return ImageTexture.create_from_image(img)

var placed := {}

func place(button: TouchScreenButton, pos: Vector2, d: int) -> void:
	var big: float = float(call("pref", "hud", "size", 1.0)) if has_method("pref") else 1.0
	pos -= Vector2(d, d) * (big - 1.0) / 2.0
	d = int(d * big)
	button.position = pos
	var label: Label = button.get_child(0)
	placed[label.text] = [button, pos]
	var moved: Vector2 = call("pref", "hudpos", label.text, Vector2(-1, -1)) if has_method("pref") else Vector2(-1, -1)
	if moved.x >= 0.0: button.position = moved
	button.texture_normal = disc(d, label.text)
	button.modulate = Color.WHITE
	label.hide()
	var icon := Icon.new()
	icon.label = label
	icon.size = Vector2(d, d)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(icon)
	if label.text == "NADE": icon.count = func(): return grenades
	if label.text == "MEDKIT": icon.count = func(): return medkits
	if button == punch_button:
		var ring: Control = preload("res://scripts/cooldown.gd").new(self)
		ring.size = Vector2(d, d)
		button.add_child(ring)
	# dabane par halka sa dab jaye
	button.pressed.connect(func(): button.modulate = Color(1.3, 1.3, 1.3))
	button.released.connect(func(): button.modulate = Color.WHITE)

func blank(size: Vector2i) -> ImageTexture:
	return ImageTexture.create_from_image(Image.create(size.x, size.y, false, Image.FORMAT_RGBA8))

const BIG := Vector2(150, 66)
const SMALL := Vector2(62, 46)
const WHITEN := "shader_type canvas_item;\nuniform vec4 tint : source_color = vec4(0.0);\nvoid fragment() {\n\tvec4 c = texture(TEXTURE, UV);\n\tfloat l = dot(c.rgb, vec3(0.299, 0.587, 0.114));\n\tCOLOR = vec4(mix(vec3(0.62 + l * 0.55), tint.rgb, tint.a), c.a);\n}"

func skin_color() -> Color:
	var skins: Array = preload("res://scripts/style_screen.gd").SKINS
	var pick: int = int(call("pref", "skin", "gun", 0)) if has_method("pref") else 0
	return Color(skins[pick % skins.size()][1])

func weapon_slot(layer: CanvasLayer, index: int, pos: Vector2) -> Dictionary:
	var button := TouchScreenButton.new()
	button.position = pos
	button.texture_normal = blank(Vector2i(SMALL))  # touch poore card par
	layer.add_child(button)
	var panel := Panel.new()
	panel.size = SMALL
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(panel)
	var art: Control
	if index == 0:
		var fist := TextureRect.new()
		fist.texture = Icon.hud("punch")
		fist.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fist.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art = fist
	else:
		art = preload("res://scripts/gun_icon.gd").new(GUNS[index][0], Color.WHITE, SMALL)
		var shader := Shader.new()
		shader.code = WHITEN
		var mat := ShaderMaterial.new()
		mat.shader = shader
		var tint := skin_color()
		tint.a = 0.0 if tint.get_luminance() > 0.95 else 0.35
		mat.set_shader_parameter("tint", tint)
		art.material = mat
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(art)
	var count := hud_label(panel, Vector2(8, 1), 24)
	var hint := hud_label(panel, Vector2(8, 29), 11)
	button.pressed.connect(func():
		if menu.visible or driving or dead_time > 0.0: return
		if index == gun: start_reload()  # chuni hui gun dabao = reload
		else: set_gun(index))
	return {"button": button, "panel": panel, "art": art, "count": count, "hint": hint}

# chuni hui gun ka card bada, baaki chhote
func layout_slots() -> void:
	var x := get_viewport().get_visible_rect().size.x - 130.0 - BIG.x - (slots.size() - 1) * (SMALL.x + 4.0)
	for i in slots.size():
		var slot: Dictionary = slots[i]
		var on: bool = i == gun
		var box_size: Vector2 = BIG if on else SMALL
		slot.button.position = Vector2(x, 8)
		slot.button.texture_normal = blank(Vector2i(box_size))
		slot.panel.size = box_size
		slot.art.position = Vector2(56, 10) if on else Vector2(6, 4)
		slot.art.size = Vector2(90, 54) if on else Vector2(50, 30)
		if i == 0:
			slot.art.position = Vector2(94, 12) if on else Vector2(17, 9)
			slot.art.size = Vector2(42, 42) if on else Vector2(28, 28)
		slot.art.modulate.a = 1.0 if on else 0.75
		slot.count.visible = i > 0
		slot.count.position = Vector2(8, 1) if on else Vector2(4, 29)
		slot.count.add_theme_font_size_override("font_size", 21 if on else 11)
		slot.hint.visible = on
		slot.panel.add_theme_stylebox_override("panel", box(Color(0.02, 0.03, 0.05, 0.66), Color(1, 0.82, 0.3, 0.95), 6) if on else box(Color(0.02, 0.03, 0.05, 0.40), Color(1, 1, 1, 0.18), 6))
		x += box_size.x + 4.0

func update_slots() -> void:
	for i in slots.size():
		var slot: Dictionary = slots[i]
		if i == 0:
			slot.hint.text = "HAATH"
			continue
		var on: bool = i == gun
		slot.count.text = "%d/%d" % [ammo[i], reserve[i]]
		slot.count.modulate = Color(1, 0.4, 0.35) if ammo[i] <= 0 else Color.WHITE
		if on:
			slot.hint.position = Vector2(8, 46)
			slot.hint.text = "RELOAD..." if reload_time > 0.0 else GUNS[i][0].to_upper()

func set_gun(index: int) -> void:
	super.set_gun(index)
	if index == 0: scoped = false

func set_crouch(on: bool) -> void:
	crouching = on and not driving and dead_time <= 0.0
	avatar.crouching = crouching
	sit_button.get_child(0).text = "KHADE" if crouching else "SIT"

func use_medkit() -> void:
	if menu.visible or medkits <= 0 or healing > 0.0 or health >= MAX_HP or dead_time > 0.0: return
	healing = 2.0

func revive() -> void:
	super.revive()
	medkits = 3
	scoped = false
	set_crouch(false)

func jump_action() -> void:
	if crouching:
		set_crouch(false)
		return
	super.jump_action()

# scope me screen ke beech wala dushman
func find_target() -> Node3D:
	if not scoped: return super.find_target()
	var best: Node3D = null
	var best_angle := 0.09
	var look := -camera.global_transform.basis.z
	for t in bots + npcs:
		if t.down() or not t.visible: continue
		var height := 1.1
		var angle := look.angle_to(t.position + Vector3(0, height, 0) - camera.global_position)
		if angle < best_angle and player.position.distance_to(t.position) < float(GUNS[gun][5]) * (4.0 if gun == 4 else 1.6) and clear_line(player.position, t.position):
			best_angle = angle
			best = t
	return best

func update_camera(delta: float) -> void:
	var zoom := 20.0 if gun == 4 else 42.0  # sniper door tak
	camera.fov = lerpf(camera.fov, zoom if scoped else 66.0, minf(1.0, delta * 10.0))
	if not scoped or driving:
		super.update_camera(delta)
		return
	var out := Vector3(sin(camera_yaw) * cos(camera_pitch), sin(camera_pitch), cos(camera_yaw) * cos(camera_pitch))
	var right := Vector3(cos(camera_yaw), 0, -sin(camera_yaw))
	var pivot := player.position + Vector3(0, 1.2 if crouching else 1.6, 0) + right * 0.6
	var spot := pivot + out * 2.3
	var q := PhysicsRayQueryParameters3D.create(pivot, spot, 1)
	q.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit: spot = hit.position.lerp(pivot, 0.15)
	camera.position = camera.position.lerp(spot, minf(1.0, delta * 16.0))
	camera.look_at(camera.position - out * 10.0)
	avatar.rotation.y = camera_yaw

func over_action_button(pos: Vector2) -> bool:
	var all := [punch_button, jump_button, sit_button, run_button, scope_button, reload_button, car_button, siren_button, med_button, nade_button]
	for slot in slots: all.append(slot.button)
	for b in all:
		if not b or not b.visible: continue
		var s: Vector2 = b.texture_normal.get_size() if b.texture_normal else SLOT
		if Rect2(b.position, s).has_point(pos): return true
	return pos.x > get_viewport().get_visible_rect().size.x - 130 and pos.y < 80

func _physics_process(delta: float) -> void:
	if driving or dead_time > 0.0:
		scoped = false
		if crouching: set_crouch(false)
	if crouching: running = false
	super._physics_process(delta)
	var playing := not menu.visible
	var armed := playing and driving == null and dead_time <= 0.0
	gun_button.visible = false
	punch_button.visible = playing and driving == null
	jump_button.visible = playing
	run_button.visible = playing
	sit_button.visible = playing and driving == null
	scope_button.visible = armed and gun > 0
	reload_button.visible = armed and gun > 0
	med_button.visible = playing and offline()
	radar.visible = playing
	health_bar.visible = playing
	cross.visible = armed and scoped
	nade_button.visible = armed and grenades > 0
	armor_label.visible = playing and offline() and (helmet > 0.0 or vest > 0.0)
	var worn := []
	if helmet > 0.0: worn.append("HELMET %d%%" % ceili(helmet))
	if vest > 0.0: worn.append("VEST %d%%" % ceili(vest))
	armor_label.text = "   •   ".join(worn)
	avatar.set_armor(helmet > 0.0, vest > 0.0, get("br") == true)
	if scoped and find_target(): cross.modulate = Color(1, 0.25, 0.2)
	else: cross.modulate = Color.WHITE
	for slot in slots: slot.button.visible = armed
	if laid_out != gun:
		laid_out = gun
		layout_slots()
	update_slots()
	ammo_label.visible = false
	if healing > 0.0 and playing:
		healing -= delta
		if healing <= 0.0 and dead_time <= 0.0:
			medkits -= 1
			health = minf(MAX_HP, health + 120.0)
	med_button.get_child(1).modulate.a = 1.0 if medkits > 0 else 0.3
	health_bar.value = health
	energy_bar.value = energy
	health_bar.self_modulate = Color(0.45, 1, 0.55) if health > 70.0 else Color(1, 0.35, 0.3)
	var info := "Medkit lag raha hai..." if healing > 0.0 else ""  # ginti ab button par hai
	if wanted > 0: info += "\nWANTED " + "★".repeat(wanted)
	hud.text = info
