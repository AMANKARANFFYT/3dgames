extends Node
# Deewar (barf ki dhaal), nishan marker aur quick chat
const WAIT := 8.0
var game
var buttons := {}
var cool := 0.0
var talk: VBoxContainer
var bag: PanelContainer
var prone := false

func _init(g) -> void:
	game = g

func _ready() -> void:
	var view := get_viewport().get_visible_rect().size
	var layer: Node = game.punch_button.get_parent()
	for item in [["DEEWAR", view + Vector2(-294, -298), 74, wall], ["NISHAN", view + Vector2(-382, -190), 66, ping], ["BOLO", Vector2(256, view.y - 88), 66, chat],
			["LETE", view + Vector2(-306, -202), 70, lie], ["BAG", Vector2(174, view.y - 170), 66, open_bag]]:
		var b: TouchScreenButton = game.touch_button(layer, item[0], Vector2.ZERO)
		game.place(b, item[1], item[2])
		b.pressed.connect(item[3])
		buttons[item[0]] = b
	layer.move_child(game.menu, -1)

func _process(delta: float) -> void:
	cool = maxf(0.0, cool - delta)
	var in_br_air_or_end: bool = game.get("br") == true and game.get("phase") != "ground"
	var on: bool = game.punch_button.visible and not game.menu.visible and not game.driving and not in_br_air_or_end
	for key in buttons:
		buttons[key].visible = on
	buttons["DEEWAR"].modulate.a = 0.35 if cool > 0.0 else 1.0
	if not on and talk: close_chat()
	if not on and bag: close_bag()
	if prone and (not game.crouching or not on or game.dead_time > 0.0): stand()

var base_y := 0.0

func lie() -> void:
	if prone:
		game.set_crouch(false)
		stand()
		return
	game.set_crouch(true)
	if not game.crouching: return
	prone = true
	base_y = game.avatar.position.y
	game.avatar.crouching = false
	game.avatar.rotation.x = -PI / 2.0
	game.avatar.position.y = base_y + 0.2

func stand() -> void:
	if not prone: return
	prone = false
	game.avatar.rotation.x = 0.0
	game.avatar.position.y = base_y
	game.avatar.crouching = game.crouching

func close_bag() -> void:
	if is_instance_valid(bag): bag.queue_free()
	bag = null

func open_bag() -> void:
	if bag:
		close_bag()
		return
	bag = PanelContainer.new()
	bag.add_theme_stylebox_override("panel", game.box(Color(0.03, 0.05, 0.12, 0.94), Color("ffd45a"), 14))
	bag.position = Vector2(230, 150)
	var list := VBoxContainer.new()
	bag.add_child(list)
	var text := "  BACKPACK\n  Medkit: %d\n  Grenade: %d\n  Helmet: %d%%\n  Vest: %d%%" % [game.medkits, game.grenades, roundi(game.helmet), roundi(game.vest)]
	for i in range(1, game.GUNS.size()):
		text += "\n  %s goli: %d / %d  " % [game.GUNS[i][0], game.ammo[i], game.reserve[i]]
	var label := Label.new()
	label.text = text
	list.add_child(label)
	var heal := Button.new()
	heal.text = "MEDKIT LAGAO"
	heal.custom_minimum_size.y = 46
	heal.pressed.connect(func():
		close_bag()
		game.use_medkit())
	list.add_child(heal)
	game.punch_button.get_parent().add_child(bag)

func aim() -> Vector3:
	return -get_viewport().get_camera_3d().global_transform.basis.z

func wall() -> void:
	if cool > 0.0 or not buttons["DEEWAR"].visible: return
	cool = WAIT
	var dir := aim()
	dir.y = 0.0
	dir = dir.normalized()
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.8, 2.2, 0.45)
	shape.shape = box
	body.add_child(shape)
	var ice := StandardMaterial3D.new()
	ice.albedo_color = Color(0.55, 0.85, 1.0, 0.88)
	ice.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ice.roughness = 0.1
	ice.emission_enabled = true
	ice.emission = Color(0.1, 0.35, 0.6)
	for i in 5:
		var mesh := PrismMesh.new()
		var tall: float = [1.7, 2.2, 1.95, 2.35, 1.6][i]
		mesh.size = Vector3(0.75, tall, 0.45)
		var part := MeshInstance3D.new()
		part.mesh = mesh
		part.material_override = ice
		part.position = Vector3(-1.12 + i * 0.56, tall / 2.0 - 1.1, 0.02 * (i % 2))
		body.add_child(part)
	game.add_child(body)
	body.position = game.player.position + dir * 1.8 + Vector3(0, 1.1, 0)
	body.rotation.y = atan2(dir.x, dir.z)
	body.scale.y = 0.1
	body.create_tween().tween_property(body, "scale:y", 1.0, 0.18)
	get_tree().create_timer(15.0).timeout.connect(func():
		if is_instance_valid(body): body.queue_free())

func ping() -> void:
	var cam := get_viewport().get_camera_3d()
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + aim() * 150.0, 1)
	q.exclude = [game.player.get_rid()]
	var hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(q)
	var at: Vector3 = hit.position if hit else q.to
	var mark := Label3D.new()
	mark.text = "%d m\n▼" % roundi(game.player.position.distance_to(at))
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.no_depth_test = true
	mark.fixed_size = true
	mark.pixel_size = 0.001
	mark.font_size = 34
	mark.outline_size = 10
	mark.modulate = Color("ffd45a")
	game.add_child(mark)
	mark.position = at + Vector3(0, 1.0, 0)
	get_tree().create_timer(6.0).timeout.connect(func():
		if is_instance_valid(mark): mark.queue_free())

func close_chat() -> void:
	if is_instance_valid(talk): talk.queue_free()
	talk = null

func chat() -> void:
	if talk:
		close_chat()
		return
	talk = VBoxContainer.new()
	talk.position = Vector2(285, get_viewport().get_visible_rect().size.y - 330)
	game.punch_button.get_parent().add_child(talk)
	for line in ["Dushman dikha!", "Mere paas aao", "Madad karo", "Yahan loot hai"]:
		var b := Button.new()
		b.text = line
		b.custom_minimum_size = Vector2(190, 46)
		b.pressed.connect(say.bind(line))
		talk.add_child(b)

func say(line: String) -> void:
	close_chat()
	var view := get_viewport().get_visible_rect().size
	var label: Label = game.hud_label(game.punch_button.get_parent(), Vector2(view.x / 2 - 200, 140), 22)
	label.size = Vector2(400, 30)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text = "AAP: " + line
	get_tree().create_timer(2.5).timeout.connect(func():
		if is_instance_valid(label): label.queue_free())
