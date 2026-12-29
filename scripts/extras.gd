extends CanvasLayer
# Vending machine aur danger zone
const Island = preload("res://scripts/island.gd")
var game
var island: Node3D
var timer := 30.0
var warn := 0.0
var ring: MeshInstance3D
var wall_button: Button
var gfx_button: Button
var walls := 3
var step: AudioStreamPlayer
var step_wait := 0.0

func _ready() -> void:
	layer = 8
	var view := get_viewport().get_visible_rect().size
	wall_button = round_button("DEEWAR x3", Vector2(-500, -500), Color("2f9bff"))
	wall_button.pressed.connect(throw_wall)
	wall_button.hide()  # DEEWAR ka button match HUD mein pehle se hai
	gfx_button = round_button("", Vector2(view.x - 130, 78), Color("5b21b6"))
	gfx_button.size = Vector2(100, 32)
	gfx_button.add_theme_font_size_override("font_size", 11)
	apply_graphics(gfx_button)
	gfx_button.pressed.connect(func():
		game.keep("settings", "low", not game.pref("settings", "low", false))
		apply_graphics(gfx_button))
	var data := PackedByteArray()
	var soft := 0.0
	for i in 1400:
		soft = lerpf(soft, randf_range(-90.0, 90.0), 0.12)
		data.append(int(soft * pow(1.0 - i / 1400.0, 2.0)) & 255)
	var wav := AudioStreamWAV.new()
	wav.data = data
	wav.mix_rate = 22050
	step = AudioStreamPlayer.new()
	step.stream = wav
	add_child(step)
	ring = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 11.0
	disc.bottom_radius = 11.0
	disc.height = 30.0
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(1, 0.05, 0.05, 0.22)
	red.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material = red
	ring.mesh = disc
	ring.visible = false
	island.add_child(ring)

func say(text: String) -> void:
	game.message.text = text
	game.flash = 2.5

func _process(delta: float) -> void:
	if is_instance_valid(gfx_button):
		gfx_button.visible = is_instance_valid(game) and game.br and not game.menu.visible and game.phase != "over"
	if not is_instance_valid(game) or not game.br or game.menu.visible or game.phase != "ground": return
	step_wait -= delta
	var speed: float = Vector2(game.player.velocity.x, game.player.velocity.z).length()
	if step_wait <= 0.0 and speed > 1.0 and game.player.is_on_floor() and not game.driving:
		step_wait = 1.9 / speed
		step.pitch_scale = randf_range(0.85, 1.1)
		step.play()
	for spot in island.spots:
		if game.player.position.distance_to(spot) < 2.4:
			island.spots.erase(spot)
			game.medkits += 1
			for i in game.reserve.size(): game.reserve[i] += 30
			say("VENDING: +1 medkit, +goliyan")
			break
	timer -= delta
	if timer <= 0.0 and warn <= 0.0:
		warn = 7.0
		var x: float = game.player.position.x - Island.ORIGIN.x + randf_range(-14.0, 14.0)
		ring.position = island.ground_at(x, game.player.position.z + randf_range(-14.0, 14.0))
		ring.visible = true
		say("DANGER ZONE! Laal ghere se bahar bhaago")
	if warn > 0.0:
		warn -= delta
		if warn <= 0.0:
			if Vector2(game.player.position.x - ring.position.x, game.player.position.z - ring.position.z).length() < 11.0:
				game.hurt(55.0)
				say("Dhamaka! Danger zone")
			ring.visible = false
			timer = 35.0

func round_button(text: String, at: Vector2, color: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.position = at
	b.size = Vector2(92, 56)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(color, 0.85)
	st.border_color = Color("ffe27a")
	st.set_border_width_all(3)
	st.set_corner_radius_all(28)
	st.shadow_size = 8
	st.shadow_color = Color(color, 0.5)
	for state in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(state, st)
	b.focus_mode = Control.FOCUS_NONE
	add_child(b)
	return b

func apply_graphics(button: Button) -> void:
	var low: bool = game.pref("settings", "low", false)
	button.text = "LOW 30" if low else "HIGH 50"
	get_viewport().scaling_3d_scale = 0.6 if low else 1.0

func throw_wall() -> void:
	if walls <= 0 or game.phase != "ground": return
	walls -= 1
	wall_button.text = "DEEWAR x%d" % walls
	var ahead := Vector3(-sin(game.camera_yaw), 0, -cos(game.camera_yaw))
	preload("res://scripts/br_bot.gd").make_wall(game, game.player.position, ahead, preload("res://scripts/rank.gd").skin(game))
	game.keep("stats", "walls", int(game.pref("stats", "walls", 0)) + 1)

func number(at: Vector3, amount: int, head: bool) -> void:
	var tag := Label3D.new()
	tag.text = ("HEADSHOT %d" if head else "%d") % amount
	tag.font_size = 72 if head else 56
	tag.modulate = Color("ff3b3b") if head else Color("ffe27a")
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.fixed_size = true
	tag.pixel_size = 0.0007
	tag.position = at + Vector3(0, 2.2, 0)
	game.add_child(tag)
	var move := tag.create_tween()
	move.tween_property(tag, "position:y", tag.position.y + 1.0, 0.7)
	move.tween_callback(tag.queue_free)

func hit_from(source: Vector3) -> void:  # laal nishaan: goli kidhar se aayi
	var d: Vector3 = source - game.player.position
	var angle: float = Vector2(d.x, d.z).rotated(game.camera_yaw).angle()
	var arc := Line2D.new()
	for i in 9: arc.add_point(Vector2.from_angle(angle - 0.35 + i * 0.0875) * 130.0)
	arc.width = 12
	arc.default_color = Color(1, 0.1, 0.1, 0.9)
	arc.position = get_viewport().get_visible_rect().size / 2
	add_child(arc)
	var fade := arc.create_tween()
	fade.tween_property(arc, "modulate:a", 0.0, 0.8)
	fade.tween_callback(arc.queue_free)
