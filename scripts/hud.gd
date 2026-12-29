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
const SLOT := Vector2(68, 54)
var radar: Control
var health_bar: ProgressBar
var ammo_label: Label
var cross: Label
var scoped := false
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
	place(punch_button, view + Vector2(-240, -222), 108)
	place(jump_button, view + Vector2(-118, -202), 82)
	place(sit_button, view + Vector2(-118, -106), 82)
	place(run_button, view + Vector2(-220, -102), 82)
	place(scope_button, view + Vector2(-118, -298), 82)
	place(reload_button, view + Vector2(-312, -98), 76)
	place(car_button, view + Vector2(-348, -202), 82)
	place(siren_button, view + Vector2(-240, -222), 82)
	place(med_button, Vector2(174, view.y - 92), 74)
	place(nade_button, view + Vector2(-220, -298), 74)
	add_child(preload("res://scripts/tactics.gd").new(self))
	add_child(preload("res://scripts/royale.gd").new(self))
	gun_button.modulate.a = 0.0
	gun_button.position = Vector2(-500, -500)

	radar = Radar.new()
	radar.game = self
	radar.position = Vector2(14, 12)
	radar.size = Vector2(138, 138)
	radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(radar)
	hud.position = Vector2(14, 156)
	health_bar = ProgressBar.new()
	health_bar.show_percentage = false
	health_bar.position = Vector2(view.x / 2 - 125, view.y - 24)
	health_bar.size = Vector2(250, 14)
	health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	health_bar.add_theme_stylebox_override("background", box(Color(0, 0, 0, 0.6), Color(1, 0.8, 0.4), 6))
	health_bar.add_theme_stylebox_override("fill", box(Color.WHITE, Color.WHITE, 6))
	layer.add_child(health_bar)
	for i in GUNS.size():
		slots.append(weapon_slot(layer, i, Vector2(view.x - 122 - (GUNS.size() - i) * 72, 12)))
	ammo_label = hud_label(layer, Vector2(view.x - 340, 74), 20)
	ammo_label.size = Vector2(222, 26)
	ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	armor_label = hud_label(layer, Vector2(view.x / 2 - 125, view.y - 46), 14)
	armor_label.size = Vector2(250, 20)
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

# naya glass button: patla chamakta kinara; khaas button rangeen
const ACCENT := {"PUNCH": [Color("ff6a2b"), Color("c81845")], "FIRE": [Color("ff6a2b"), Color("c81845")], "DEEWAR": [Color("27a8ff"), Color("0c4f8a")], "RACE": [Color("22d394"), Color("0a7d5c")], "NITRO": [Color("45bdff"), Color("4f46e5")], "BRAKE": [Color("ff5c5c"), Color("991b1b")]}

func disc(d: int, name := "") -> ImageTexture:
	var img := Image.create(d, d, false, Image.FORMAT_RGBA8)
	var half := d / 2.0
	for y in d:
		for x in d:
			var p := Vector2(x + 0.5 - half, y + 0.5 - half)
			var edge := d * 0.47 - p.length()  # Free Fire smooth circular glass button
			if edge <= 0.0: continue
			var down := float(y) / d
			var color := Color(0.07, 0.09, 0.14, 0.54).lerp(Color(0.01, 0.02, 0.05, 0.68), down)
			if ACCENT.has(name):
				color = (ACCENT[name][0] as Color).lerp(ACCENT[name][1], clampf(down * 1.15, 0.0, 1.0))
				color.a = 0.86 if name in ["PUNCH", "FIRE"] else 0.72
			var shine := Vector2((x - d * 0.5) / (d * 0.34), (y - d * 0.22) / (d * 0.18)).length()
			if shine < 1.0: color = color.lerp(Color(1, 1, 1, color.a), (1.0 - shine) * 0.22)
			var rim := maxf(1.8, d * 0.03)
			if edge < rim:
				if name in ["BAG", "MEDKIT"]: color = Color("ffd45a")
				elif name == "DEEWAR": color = Color("7ce8ff")
				elif name in ["PUNCH", "FIRE"]: color = Color("ffe082")
				else: color = Color(1.0, 1.0, 1.0, 0.78)
			elif edge < rim + 1.2:
				color = Color(0.0, 0.0, 0.0, 0.5)
			color.a *= clampf(edge, 0.0, 1.0)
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
	label.size = Vector2(d, d * 0.83)
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color(1, 1, 1, 0.92))
	var icon := Icon.new()
	icon.label = label
	icon.size = Vector2(d, d)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(icon)
	if button == punch_button:
		var ring: Control = preload("res://scripts/cooldown.gd").new(self)
		ring.size = Vector2(d, d)
		button.add_child(ring)
	# dabane par halka sa dab jaye
	button.pressed.connect(func(): button.modulate = Color(1.3, 1.3, 1.3))
	button.released.connect(func(): button.modulate = Color.WHITE)

func blank(size: Vector2i) -> ImageTexture:
	return ImageTexture.create_from_image(Image.create(size.x, size.y, false, Image.FORMAT_RGBA8))

func weapon_slot(layer: CanvasLayer, index: int, pos: Vector2) -> Dictionary:
	var button := TouchScreenButton.new()
	button.position = pos
	button.texture_normal = blank(Vector2i(SLOT))  # touch poore button par
	layer.add_child(button)
	var panel := Panel.new()
	panel.size = SLOT
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(panel)
	var art := Control.new()
	art.size = panel.size
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(art)
	art.draw.connect(func(): draw_gun(art, index))
	if index > 0:
		var skins: Array = preload("res://scripts/style_screen.gd").SKINS
		var pick: int = int(call("pref", "skin", "gun", 0)) if has_method("pref") else 0
		art.add_child(preload("res://scripts/gun_icon.gd").new(GUNS[index][0], Color(skins[pick % skins.size()][1]), Vector2(SLOT.x - 8, 38)))
	var name_label := hud_label(panel, Vector2(0, 36), 10)
	name_label.text = GUNS[index][0].to_upper()
	name_label.size = Vector2(SLOT.x, 16)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.pressed.connect(func():
		if not menu.visible and not driving and dead_time <= 0.0: set_gun(index))
	return {"button": button, "panel": panel}

func draw_gun(art: Control, index: int) -> void:
	var tex := Icon.texture(["haath", "pistol", "rifle", "shotgun", "sniper"][index], 128)
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.draw_rect(Rect2(8, 1, SLOT.x - 16, 2), Color("ffd45a"))
	if index > 0: return
	art.draw_texture_rect(tex, Rect2(Vector2(17, 3), Vector2(42, 42)), false, Color(0, 0, 0, 0.7))
	var pick: int = int(call("pref", "skin", "gun", 0)) if has_method("pref") else 0
	var skins: Array = preload("res://scripts/style_screen.gd").SKINS
	art.draw_texture_rect(tex, Rect2(Vector2(17, 1), Vector2(42, 42)), false, Color(skins[pick % skins.size()][1]))

func set_gun(index: int) -> void:
	super.set_gun(index)
	if index == 0: scoped = false

func set_crouch(on: bool) -> void:
	crouching = on and not driving and dead_time <= 0.0
	avatar.crouching = crouching
	sit_button.get_child(0).text = "KHADE" if crouching else "SIT"

func use_medkit() -> void:
	if menu.visible or medkits <= 0 or healing > 0.0 or health >= 100.0 or dead_time > 0.0: return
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
	var phase_now := str(get("phase")) if get("phase") != null else ""
	var flying := get("br") == true and (phase_now == "plane" or phase_now == "fall")
	var match_over := get("br") == true and phase_now == "over"
	var on_ground := playing and not flying and not match_over
	var armed := on_ground and driving == null and dead_time <= 0.0
	gun_button.visible = false
	punch_button.visible = on_ground and driving == null
	jump_button.visible = on_ground
	run_button.visible = on_ground
	sit_button.visible = on_ground and driving == null
	scope_button.visible = armed and gun > 0
	reload_button.visible = armed and gun > 0
	med_button.visible = on_ground and offline()
	radar.visible = playing and not match_over
	health_bar.visible = on_ground
	cross.visible = armed and scoped
	nade_button.visible = armed and grenades > 0
	armor_label.visible = on_ground and offline() and (helmet > 0.0 or vest > 0.0)
	var worn := []
	if helmet > 0.0: worn.append("HELMET %d%%" % ceili(helmet))
	if vest > 0.0: worn.append("VEST %d%%" % ceili(vest))
	armor_label.text = "   •   ".join(worn)
	avatar.set_armor(helmet > 0.0, vest > 0.0, get("br") == true)
	if scoped and find_target(): cross.modulate = Color(1, 0.25, 0.2)
	else: cross.modulate = Color.WHITE
	for i in slots.size():
		slots[i].button.visible = armed
		if slots[i].get("on") != (i == gun):
			slots[i].on = i == gun
			slots[i].panel.add_theme_stylebox_override("panel", box(Color(0.18, 0.14, 0.05, 0.82), Color(1, 0.85, 0.35), 4) if i == gun else box(Color(0.02, 0.04, 0.08, 0.62), Color(1, 1, 1, 0.32), 4))
	ammo_label.visible = armed and gun > 0
	if gun > 0:
		ammo_label.text = "RELOAD..." if reload_time > 0.0 else "%d / %d" % [ammo[gun], reserve[gun]]
	if healing > 0.0 and playing:
		healing -= delta
		if healing <= 0.0 and dead_time <= 0.0:
			medkits -= 1
			health = minf(100.0, health + 60.0)
	if med_button.get_child_count() > 1: med_button.get_child(1).modulate.a = 1.0 if medkits > 0 else 0.3
	health_bar.value = health
	health_bar.modulate = Color(0.96, 0.98, 1.0) if health > 35.0 else Color(1.0, 0.28, 0.26)
	var info := "MEDKIT %d%s\nGRENADE %d" % [medkits, "  lag raha hai..." if healing > 0.0 else "", grenades]
	if not offline() or not on_ground: info = ""
	if wanted > 0 and on_ground: info += "\nWANTED " + "★".repeat(wanted)
	hud.text = info
	hud.visible = on_ground and info != "" 
