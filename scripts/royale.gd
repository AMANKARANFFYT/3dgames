extends Node
# Airdrop, kill streak aur nishana madad
const FALL := 6.0
const NAMES := ["PEHLA KILL", "DOUBLE DHAMAKA", "TRIPLE TOOFAN", "BEKABU", "IG BAADSHAH"]
var game
var crate: Node3D
var tag: Label3D
var ground := 0.0
var wait := 30.0
var kills := 0
var streak := 0
var since := 0.0

func _init(g) -> void:
	game = g

func banner(text: String, size := 34) -> void:
	var view := get_viewport().get_visible_rect().size
	var label: Label = game.hud_label(game.punch_button.get_parent(), Vector2(view.x / 2 - 300, 180), size)
	label.size = Vector2(600, 56)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color("ffd45a"))
	label.add_theme_constant_override("outline_size", 10)
	label.add_theme_color_override("font_outline_color", Color("3a1d00"))
	label.text = text
	var t := label.create_tween()
	t.tween_interval(1.6)
	t.tween_property(label, "modulate:a", 0.0, 0.4)
	t.tween_callback(label.queue_free)

func _process(delta: float) -> void:
	if game.menu.visible: return
	if game.fire_held and game.gun > 0 and game.pref("control", "assist", true): assist(delta)
	if not game.br or game.phase != "ground":
		if crate: clear()
		wait = 30.0
		kills = 0
		return
	since += delta
	if game.my_kills > kills:
		streak = streak + 1 if kills > 0 and since < 15.0 else 1
		if kills == 0 or streak > 1: banner(NAMES[mini(streak, NAMES.size()) - 1])
		kills = game.my_kills
		since = 0.0
	if crate == null:
		wait -= delta
		if wait <= 0.0: drop(game.open_spot(game.zone_r * 0.5, game.zone_at))
		return
	crate.position.y = maxf(ground, crate.position.y - FALL * delta)
	var far: float = game.player.position.distance_to(crate.position)
	tag.text = "AIRDROP %d m" % roundi(far)
	if far < 2.5: collect()

func assist(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var ahead := -cam.global_transform.basis.z
	ahead.y = 0.0
	var best := 0.12
	for bot in game.bots:
		if not is_instance_valid(bot) or bot.get("dead") == true or game.player.position.distance_to(bot.position) > 45.0: continue
		var to: Vector3 = bot.position - cam.global_position
		to.y = 0.0
		var off := ahead.signed_angle_to(to, Vector3.UP)
		if absf(off) < absf(best) and game.clear_line(game.player.position, bot.position): best = off
	if absf(best) < 0.12: game.camera_yaw += best * minf(1.0, delta * 5.0)

func mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if color.a < 1.0: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func part(mesh: Mesh, color: Color, at: Vector3) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat(color)
	node.position = at
	crate.add_child(node)

func drop(at: Vector3) -> void:
	crate = Node3D.new()
	game.add_child(crate)
	ground = at.y
	crate.position = at + Vector3(0, 45, 0)
	var box := BoxMesh.new()
	box.size = Vector3(1.2, 0.8, 1.2)
	part(box, Color("c8901a"), Vector3(0, 0.4, 0))
	var band := BoxMesh.new()
	band.size = Vector3(1.24, 0.16, 1.24)
	part(band, Color("2a1c66"), Vector3(0, 0.45, 0))
	var chute := SphereMesh.new()
	chute.radius = 1.4
	chute.height = 1.4
	chute.is_hemisphere = true
	part(chute, Color("7a3cff"), Vector3(0, 2.6, 0))
	var beam := CylinderMesh.new()
	beam.top_radius = 0.18
	beam.bottom_radius = 0.18
	beam.height = 40.0
	part(beam, Color(1.0, 0.8, 0.3, 0.3), Vector3(0, 21, 0))
	tag = Label3D.new()
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.fixed_size = true
	tag.pixel_size = 0.001
	tag.font_size = 30
	tag.outline_size = 10
	tag.modulate = Color("ffd45a")
	tag.position.y = 4.5
	crate.add_child(tag)
	banner("AIRDROP AA RAHA HAI", 28)

func clear() -> void:
	if is_instance_valid(crate): crate.queue_free()
	crate = null

func collect() -> void:
	game.helmet = 100.0
	game.vest = 100.0
	game.medkits += 3
	game.grenades += 3
	game.reserve = [0, 60, 150, 24, 20]
	if not game.owned[4]:
		game.owned[4] = true
		game.ammo[4] = 5
	clear()
	wait = 90.0
	banner("AIRDROP MIL GAYA")
