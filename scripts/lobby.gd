extends "res://scripts/places.gd"
# Battle-royale jaisi lobby: showroom stage, character + gaadi, maps, room, settings, START
const SettingsScreen = preload("res://scripts/settings_screen.gd")
const UiSkin = preload("res://scripts/skin.gd")
const LobbyFx = preload("res://scripts/lobby_fx.gd")
const ModeScreen = preload("res://scripts/mode_screen.gd")
const Rank = preload("res://scripts/rank.gd")
const Badge = preload("res://scripts/rank_badge.gd")
const Recruit = preload("res://scripts/recruit.gd")
var mode := "br"
var cs := false  # Clash Squad chal raha hai
var mode_card: Button
var stage_fx: Node3D
var squad_box: Control
const Maps = preload("res://scripts/maps.gd")
const BigMap = preload("res://scripts/bigmap.gd")
const Voice = preload("res://scripts/voice.gd")
const Login = preload("res://scripts/login.gd")
const GOLD := Color(1.0, 0.8, 0.35)
const NAVY := Color(0.04, 0.07, 0.13, 0.9)
const BLUE := Color(0.06, 0.3, 0.55, 0.96)
const STAGE := Vector3(0, 300, 0)
const RIDES := ["bike", "scooter", "sports", "car", "jeep", "auto", "police", "police_bike", "ambulance", "bus", "truck"]
const COLORS := ["d11f2a", "1565d8", "f2b705", "14935a", "6d28d9", "16181d", "f2f3f5", "ff6a13"]
const POLICE_LINES := [preload("res://assets/sound/police_1.wav"), preload("res://assets/sound/police_2.wav"), preload("res://assets/sound/police_3.wav")]
var char_label: Label
var sway := 0.0
var lobby_ui: Control
var stage_avatar: Node3D
var stage_ride: Node3D
var panels := {}
var panel_box: PanelContainer
var panel_title: Label
var open_panel := ""
var start_area: Control
var start_button: Button
var name_tag: Label
var rank_sign: TextureRect
var cash_chip: Label
var love_chip: Label
var level_label: Label
var level_bar: ProgressBar
var online_mode := false
var ride_kind := "bike"
var ride_color := 0
var police_voice := true
var sensitivity := 1.0
var my_ride: CharacterBody3D
var call_button: TouchScreenButton
var map_tap: TouchScreenButton
var big_map: Control
var map_wait := 0.0
var line_wait := 4.0
var police_line: AudioStreamPlayer
var music: AudioStreamPlayer
var muted := {}  # report kiye gaye khiladiyon ki awaaz band
var cam_at := Vector3.ZERO
var cam_to := Vector3.ZERO
var cam_set := false
var use_pedals := true  # gaadi ke button (band = joystick)
var pedals := {}
var pedal_mode := false
var wheel_turn := 0.0
var car_view := 0
var speedo: Control
var horn: AudioStreamPlayer
var auto_smooth := true
var show_fps := false
var slow_time := 0.0
var fps_label: Label
var voice_chat: Node
var login_screen: CanvasLayer
var account_label: Label
var account_button: Button
var server_voice := false
var mic_button: TouchScreenButton
var sound_button: TouchScreenButton

var hud_alpha := 1.0

const IdCard := preload("res://scripts/id_card.gd")

func pref(section: String, key: String, fallback) -> Variant:
	var saved := ConfigFile.new()
	saved.load("user://settings.cfg")
	return saved.get_value(section, key, fallback)

func keep(section: String, key: String, value) -> void:
	var saved := ConfigFile.new()
	saved.load("user://settings.cfg")
	saved.set_value(section, key, value)
	saved.save("user://settings.cfg")

func _ready() -> void:
	ride_kind = pref("garage", "kind", "bike")
	if not ride_kind in RIDES: ride_kind = "bike"
	ride_color = int(pref("garage", "color", 0)) % COLORS.size()
	online_mode = pref("lobby", "online", false)
	police_voice = pref("talk", "police", true)
	sensitivity = float(pref("control", "sensitivity", 1.0))
	AudioServer.set_bus_volume_db(0, linear_to_db(float(pref("sound", "volume", 1.0))))
	use_pedals = pref("control", "pedals", true)
	auto_smooth = pref("video", "auto", true)
	show_fps = pref("video", "fps", false)
	super._ready()
	police_line = AudioStreamPlayer.new()
	police_line.volume_db = 0.0
	add_child(police_line)
	spawn_ride()
	music = AudioStreamPlayer.new()
	music.stream = preload("res://scripts/sfx.gd").get_sound("music")
	music.volume_db = -14.0
	add_child(music)
	play_music()
	add_child(preload("res://scripts/report.gd").new(self))
	if str(pref("account", "mode", "")) != "": show_tutorial.call_deferred(false)
	build_pedals()
	build_voice()
	style_button(leave_button, Color(0.05, 0.08, 0.15, 0.75), Color(1, 1, 1, 0.55), 24)
	leave_button.text = "MENU"
	for link in leave_button.pressed.get_connections(): leave_button.pressed.disconnect(link.callable)
	leave_button.pressed.connect(func(): SettingsScreen.open(self))  # match se bahar nahi nikalta
	with_icon(leave_button, "settings")
	leave_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	leave_button.add_theme_font_size_override("font_size", 14)
	leave_button.add_theme_constant_override("icon_max_width", 20)
	get_tree().set_quit_on_go_back(false)
	if str(pref("account", "mode", "")) == "" or (str(pref("account", "email", "")) == "" and not pref("account", "new_login", false)):
		show_login()  # purane guest ko bhi nayi screen ek baar dikhe
		login_screen.box.text = str(pref("online", "name", ""))
		login_screen.typed()
	else:
		show_id_card.call_deferred()
	fps_label = hud_label(punch_button.get_parent(), Vector2(get_viewport().get_visible_rect().size.x / 2 - 40, 2), 14)
	fps_label.hide()

func play_music() -> void:
	if not music: return
	var on: bool = menu.visible and pref("sound", "music", true)
	if on and not music.playing: music.play()
	elif not on: music.stop()

func show_tutorial(again: bool) -> void:
	if not again and pref("guide", "tutorial", false): return
	keep("guide", "tutorial", true)
	add_child(preload("res://scripts/tutorial.gd").new())

# ---------- account ----------
func account_uid() -> String:
	var mail := str(pref("account", "email", ""))
	if mail != "":
		var id := str(pref("account", "id", ""))
		return IdCard.uid_of(id if id != "" else mail.to_lower())
	var mine := str(pref("account", "guest_uid", ""))
	if mine == "":
		mine = IdCard.random_uid()
		keep("account", "guest_uid", mine)
	return mine

# har naye account par ek baar ID card
func show_id_card() -> Node:
	var id := account_uid()
	if str(pref("account", "card_seen2", "")) == id: return null
	keep("account", "card_seen2", id)
	var shown := IdCard.new(name_tag.text, id)
	add_child(shown)
	return shown

func show_login() -> void:
	login_screen = Login.new()
	add_child(login_screen)
	login_screen.done.connect(func(who: String, email: String):
		keep("account", "id", login_screen.account_id if email != "" else "")
		logged_in(who, email))

func logged_in(who: String, email: String) -> void:
	keep("account", "new_login", true)
	keep("account", "mode", "google" if email != "" else "guest")
	keep("account", "email", email)
	if who != "":
		var first := who.get_slice(" ", 0).left(14)
		name_box.text = first
		keep("online", "name", first)
		name_tag.text = first
	elif str(pref("online", "name", "")) == "":
		name_tag.text = "Khiladi"
	show_account()
	var shown := show_id_card()  # pehle ID card, phir tutorial
	if shown: shown.closed.connect(show_tutorial.bind(false))
	else: show_tutorial(false)

func show_account() -> void:
	var email: String = str(pref("account", "email", ""))
	account_label.text = "Login: %s" % email if email != "" else "Guest ke roop mein khel rahe ho"
	account_button.text = "LOGOUT" if email != "" else "GMAIL SE LOGIN"
	var server := FileAccess.get_file_as_string("res://login_server.txt").strip_edges()
	account_button.visible = email != "" or server != ""

func account_action() -> void:
	if str(pref("account", "email", "")) != "":
		keep("account", "email", "")
		keep("account", "mode", "")
		keep("online", "name", "")
		name_box.text = ""
		name_tag.text = "Khiladi"
		show_account()
	show_panel("")
	show_login()

# ---------- online voice chat ----------
func build_voice() -> void:
	voice_chat = Voice.new()
	add_child(voice_chat)
	voice_chat.send = func(data: PackedByteArray):
		if socket and server_voice and my_id != 0 and socket.get_ready_state() == WebSocketPeer.STATE_OPEN and socket.get_current_outbound_buffered_amount() < 32000:
			socket.send(data)
	var layer: CanvasLayer = punch_button.get_parent()
	mic_button = touch_button(layer, "MIC OFF", Vector2.ZERO)
	place(mic_button, Vector2(104, 232), 78)
	sound_button = touch_button(layer, "SUNO", Vector2.ZERO)
	place(sound_button, Vector2(190, 232), 78)
	for b in [mic_button, sound_button]: b.hide()
	mic_button.pressed.connect(toggle_mic)
	sound_button.pressed.connect(toggle_sound)
	layer.move_child(big_map, -1)
	layer.move_child(menu, -1)

func toggle_mic() -> void:
	if not server_voice:
		message.text = "Is server par voice nahi hai. Naya server lagao."
		flash = 3.0
		return
	voice_chat.set_mic(not (voice_chat.mic_on or voice_chat.waiting))

func toggle_sound() -> void:
	voice_chat.speaker_on = not voice_chat.speaker_on

# server se aayi awaaz: pehle 4 byte bolne wale ka number
func hear(packet: PackedByteArray) -> void:
	if packet.size() <= 4: return
	var id := packet.decode_u32(0)
	if others.has(id) and not muted.has(id): voice_chat.receive(id, packet.slice(4))

func handle(m) -> void:
	super.handle(m)
	if typeof(m) != TYPE_DICTIONARY: return
	if m.get("t", "") == "hp":
		if int(m.id) == my_id:
			health = float(m.hp)
			if m.dead: player.position = Vector3(2, 0, 2)
			message.text = "Tum gir gaye! Dobara shuru" if m.dead else "Goli lagi! Health %d" % int(m.hp)
			flash = 3.0
		elif int(m.by) == my_id:
			message.text = "Gira diya!" if m.dead else "Nishana laga! Uski health %d" % int(m.hp)
			flash = 2.0
	if m.get("t", "") == "welcome":
		server_voice = m.get("voice", false) == true
		message.text = "MIC dabao aur doston se baat karo" if server_voice else "Online ho. (Is server par voice chat nahi hai)"
		flash = 4.0
	elif m.get("t", "") == "left":
		voice_chat.drop(int(m.id))
		muted.erase(int(m.id))

func voice_tick() -> void:
	var online := socket != null and my_id != 0 and not menu.visible and not big_map.visible
	mic_button.visible = online
	sound_button.visible = online
	mic_button.get_child(0).text = "MIC ON" if voice_chat.mic_on else "MIC OFF"
	sound_button.get_child(0).text = "SUNO" if voice_chat.speaker_on else "CHUP"
	if online:
		message.visible = flash > 0.0
		for id in others:
			others[id].tag.text = ("♪ " if voice_chat.talking(id) else "") + others[id].name
			others[id].tag.modulate = Color(0.45, 1.0, 0.55) if voice_chat.talking(id) else Color.WHITE

# phone ka BACK: pehle map/panel/baat band, phir lobby, lobby se bahar
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and voice_chat: voice_chat.set_mic(false)  # app peeche jaye to mic band
	if what != NOTIFICATION_WM_GO_BACK_REQUEST or big_map == null: return
	if has_node("Settings"): get_node("Settings").close()
	elif big_map.visible: open_map(false)
	elif partner != "": close_talk()
	elif is_instance_valid(login_screen): get_tree().quit()
	elif not menu.visible: SettingsScreen.open(self)
	elif is_instance_valid(get("event_screen")): get("event_screen").shut()
	elif open_panel != "": show_panel("")
	else: get_tree().quit()

# phone dheema pade to graphics apne aap halke
func apply_quality() -> void:
	super.apply_quality()
	get_viewport().scaling_3d_scale = 1.0 if high_quality else 0.65

func watch_speed(delta: float) -> void:
	fps_label.visible = show_fps
	if show_fps: fps_label.text = "FPS %d" % Engine.get_frames_per_second()
	if not auto_smooth or not high_quality or menu.visible:
		slow_time = 0.0
		return
	slow_time = slow_time + delta if Engine.get_frames_per_second() < 26 else maxf(0.0, slow_time - delta)
	if slow_time > 6.0:
		slow_time = 0.0
		high_quality = false
		apply_quality()
		keep("video", "high", false)
		message.text = "Game smooth karne ke liye graphics halke kiye (Settings se badlo)"
		flash = 3.0

# ---------- gaadi chalane ke button ----------
func build_pedals() -> void:
	var layer: CanvasLayer = punch_button.get_parent()
	var view := get_viewport().get_visible_rect().size
	for item in [["left", "LEFT", Vector2(24, view.y - 156), 124], ["right", "RIGHT", Vector2(164, view.y - 156), 124],
			["race", "RACE", view + Vector2(-150, -182), 130], ["brake", "BRAKE", view + Vector2(-288, -132), 110],
			["nitro", "NITRO", view + Vector2(-128, -298), 96], ["horn", "HORN", view + Vector2(-240, -350), 80],
			["view", "VIEW", Vector2(view.x - 108, 88), 80]]:
		var b := touch_button(layer, item[1], Vector2.ZERO)
		place(b, item[2], item[3])
		b.hide()
		pedals[item[0]] = b
	pedals.view.pressed.connect(func(): car_view = (car_view + 1) % 3)
	horn = AudioStreamPlayer.new()
	horn.stream = make_horn()
	horn.volume_db = -8.0
	add_child(horn)
	pedals.horn.pressed.connect(func(): horn.play())
	speedo = Control.new()
	speedo.position = Vector2(view.x / 2 - 75, view.y - 172)
	speedo.size = Vector2(150, 110)
	speedo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speedo.draw.connect(draw_speedo)
	speedo.hide()
	layer.add_child(speedo)
	layer.move_child(big_map, -1)
	layer.move_child(menu, -1)

func make_horn() -> AudioStreamWAV:
	var data := PackedByteArray()
	var count := 11000
	for i in count:
		var t := i / 22050.0
		var fade := minf(1.0, minf(i / 400.0, (count - i) / 800.0))
		var v := (signf(sin(TAU * 392.0 * t)) + signf(sin(TAU * 494.0 * t))) * 40.0 * fade
		data.append(int(v) & 255)
	var wav := AudioStreamWAV.new()
	wav.data = data
	wav.mix_rate = 22050
	return wav

func draw_speedo() -> void:
	if driving == null: return
	var c := Vector2(75, 70)
	var part := clampf(absf(driving.speed) / driving.nitro_speed, 0.0, 1.0)
	speedo.draw_circle(c, 62.0, Color(0.02, 0.04, 0.09, 0.72))
	speedo.draw_arc(c, 54.0, PI * 0.8, PI * 2.2, 40, Color(1, 1, 1, 0.18), 7.0, true)
	if part > 0.01: speedo.draw_arc(c, 54.0, PI * 0.8, PI * (0.8 + 1.4 * part), 40, Color(1.0, 0.8, 0.3).lerp(Color(1.0, 0.25, 0.15), part * part), 7.0, true)
	var font := speedo.get_theme_default_font()
	speedo.draw_string(font, Vector2(0, 76), str(int(absf(driving.speed) * 6.0)), HORIZONTAL_ALIGNMENT_CENTER, 150, 32, Color.WHITE)
	speedo.draw_string(font, Vector2(0, 98), "km/h  R" if driving.speed < -0.3 else "km/h", HORIZONTAL_ALIGNMENT_CENTER, 150, 13, Color(1.0, 0.82, 0.45))

func drive(delta: float, move: Vector2) -> void:
	if not pedal_mode:
		super.drive(delta, move)
		return
	var turn := float(pedals.right.is_pressed()) - float(pedals.left.is_pressed()) + Input.get_axis("ui_left", "ui_right")
	wheel_turn = move_toward(wheel_turn, clampf(turn, -1.0, 1.0), delta * (3.5 if turn != 0.0 else 7.0))
	var gas := 1.0 if pedals.race.is_pressed() or Input.is_action_pressed("ui_up") else 0.0
	var back: bool = pedals.brake.is_pressed() or Input.is_action_pressed("ui_down")
	var stop: bool = back and driving.speed > 0.6  # pehle ruko, phir reverse
	if back and not stop: gas = -1.0
	running = pedals.nitro.is_pressed()
	if running and not back: gas = 1.0
	super.drive(delta, Vector2(wheel_turn, -gas))
	driving.braking = stop or menu.visible

func pedals_tick() -> void:
	var on: bool = use_pedals and driving != null and not menu.visible and not big_map.visible
	for key in pedals: pedals[key].visible = on
	speedo.visible = driving != null and not menu.visible and not big_map.visible
	speedo.queue_redraw()
	var view := get_viewport().get_visible_rect().size
	if on != pedal_mode:
		pedal_mode = on
		wheel_turn = 0.0
		stick = Vector2.ZERO
		touch_id = -1
		running = false
		jump_held = false
		car_button.position = view + (Vector2(-244, -256) if on else Vector2(-350, -212))
		siren_button.position = view + (Vector2(-352, -240) if on else Vector2(-228, -228))
		joystick_knob.position = joystick_base - Vector2(22, 22)
	if on:
		for b in [jump_button, run_button, med_button]: b.visible = false
	joystick_knob.visible = not menu.visible and not on
	if pad: pad.visible = not menu.visible and not on

# ---------- lobby ka screen ----------
func premium_menu(layer: CanvasLayer, view: Vector2) -> void:
	title_card = Control.new()
	layer.add_child(title_card)
	build_stage()
	build_game_buttons(layer, view)

	# purane menu ke zaroori hisse nikaal lo
	var old: Node = menu.get_child(0)
	var join: Button
	var rest := []
	for c in old.get_children():
		old.remove_child(c)
		if c is Button and c.text.begins_with("ONLINE"): join = c
		elif c is Button and c != quality_button: rest.append(c)
	menu.remove_child(old)
	old.queue_free()
	for c in rest: c.queue_free()
	menu.position = Vector2.ZERO
	menu.custom_minimum_size = view
	menu.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	lobby_ui = Control.new()
	lobby_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lobby_ui.theme = UiSkin.theme()
	menu.add_child(lobby_ui)
	shade(view)
	mode = pref("lobby", "mode", "br")
	spin_area(view)

	top_bar(view)
	left_menu(view)
	squad_panel(view)
	start_corner(view)
	character_plate(view)
	side_panel(view)
	character_panel()
	garage_panel()
	maps_panel()
	room_panel(join)
	settings_panel()
	guide_panel()

	menu.visibility_changed.connect(lobby_changed)
	set_mode(online_mode)
	lobby_changed()

func soft(fill: Color, edge: Color, corner := 12, width := 1) -> StyleBox:
	return UiSkin.box(fill, edge, corner, width)

func style_button(b: Button, fill: Color, edge := Color(1.0, 0.8, 0.35, 0.55), corner := 12) -> void:
	b.add_theme_stylebox_override("normal", soft(fill, edge, corner))
	b.add_theme_stylebox_override("hover", soft(fill.lightened(0.07), GOLD, corner))
	b.add_theme_stylebox_override("pressed", soft(fill.lightened(0.2), Color.WHITE, corner, 2))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color.WHITE)

func card(parent: Node, text: String, size: Vector2, fill: Color, font: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.size = size
	b.add_theme_font_size_override("font_size", font)
	style_button(b, fill)
	parent.add_child(b)
	b.pressed.connect(func(): Sfx.play(self, "click", -12.0))
	b.button_down.connect(func():
		b.pivot_offset = b.size / 2.0
		b.create_tween().tween_property(b, "scale", Vector2.ONE * 0.95, 0.06))
	b.button_up.connect(func(): b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK))
	return b

func text_at(parent: Node, text: String, pos: Vector2, font: int, color: Color) -> Label:
	var l := hud_label(parent, pos, font)
	l.text = text
	l.modulate = color
	return l

func plate(parent: Node, pos: Vector2, size: Vector2, fill := NAVY) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", soft(fill, Color(GOLD, 0.45)))
	parent.add_child(p)
	return p

# upar aur neeche halki parchhai: button saaf dikhte hain
func shade(view: Vector2) -> void:
	for item in [[0.0, 130.0, 0.75, 0.0], [view.y - 170.0, 170.0, 0.0, 0.8]]:
		var g := Gradient.new()
		g.set_color(0, Color(0.0, 0.01, 0.04, item[2]))
		g.set_color(1, Color(0.0, 0.01, 0.04, item[3]))
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill_to = Vector2(0, 1)
		var r := TextureRect.new()
		r.texture = tex
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.position = Vector2(0, item[0])
		r.size = Vector2(view.x, item[1])
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lobby_ui.add_child(r)

func top_bar(view: Vector2) -> void:
	var profile := plate(lobby_ui, Vector2(18, 14), Vector2(266, 66), NAVY)
	var badge := plate(profile, Vector2(8, 8), Vector2(50, 50), Color("c8901a"))
	var logo := text_at(badge, "IG", Vector2(0, 9), 22, Color.WHITE)
	logo.size = Vector2(50, 30)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_tag = text_at(profile, "", Vector2(68, 5), 19, Color.WHITE)
	rank_sign = TextureRect.new()
	rank_sign.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rank_sign.position = Vector2(150, 4)
	rank_sign.size = Vector2(28, 28)
	rank_sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	profile.add_child(rank_sign)
	level_label = text_at(profile, "", Vector2(68, 31), 13, GOLD)
	level_bar = ProgressBar.new()
	level_bar.show_percentage = false
	level_bar.position = Vector2(120, 40)
	level_bar.size = Vector2(132, 7)
	level_bar.add_theme_stylebox_override("background", box(Color(0, 0, 0, 0.6), Color(0, 0, 0, 0), 3))
	level_bar.add_theme_stylebox_override("fill", box(GOLD, GOLD, 3))
	profile.add_child(level_bar)
	var tap := Button.new()  # card dabao: UID profile aur badge album
	tap.flat = true
	tap.size = Vector2(266, 66)
	tap.pressed.connect(open_profile)
	profile.add_child(tap)

	var middle := minf(view.x / 2.0, (284.0 + view.x - 326.0) / 2.0)  # chhoti screen par chips se na takraye
	var title := text_at(lobby_ui, "IG ARENA", Vector2(middle - 130, 20), 28 if view.x >= 1100 else 25, GOLD)
	title.size = Vector2(260, 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("outline_size", 8)
	title.add_theme_color_override("font_outline_color", Color(0.25, 0.13, 0.0))
	var sub := text_at(lobby_ui, "◆  BATTLE  ARENA  ◆", Vector2(middle - 130, 57), 12, Color(0.75, 0.85, 1.0))
	sub.size = Vector2(260, 18)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var front := card(lobby_ui, "◆  HOME  ◆", Vector2(130, 30), NAVY, 13)  # premium lobby par wapas
	front.position = Vector2(middle - 65, 80)
	front.pressed.connect(func(): call("open_home"))

	cash_chip = chip(Vector2(view.x - 326, 18), 130, Color(0.55, 1.0, 0.65))
	love_chip = chip(Vector2(view.x - 186, 18), 106, Color(1.0, 0.55, 0.7))
	var gear: Button = card(lobby_ui, "", Vector2(52, 44), NAVY, 15)
	gear.position = Vector2(view.x - 70, 18)
	gear.icon = Icon.badge("settings", Color("4a6fa5"), 96)
	gear.add_theme_constant_override("icon_max_width", 38)
	gear.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_at(lobby_ui, "coin", Color("e8a012"), Vector2(view.x - 338, 19), 42)
	badge_at(lobby_ui, "heart", Color("ff3d6e"), Vector2(view.x - 198, 19), 42)
	gear.pressed.connect(func(): SettingsScreen.open(self))

func open_profile() -> void:
	if is_instance_valid(get("event_screen")): get("event_screen").shut()  # peeche Event Center na dikhe
	var screen = load("res://scripts/profile.gd").new()
	screen.game = self
	set("event_screen", screen)
	add_child(screen)

func with_icon(b: Button, name: String) -> void:
	b.icon = Icon.texture(name, 48)
	b.add_theme_constant_override("icon_max_width", 26)
	b.add_theme_constant_override("h_separation", 10)
	if b.text == "": b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else: b.alignment = HORIZONTAL_ALIGNMENT_LEFT

func chip(pos: Vector2, width: float, color: Color) -> Label:
	var p := plate(lobby_ui, pos, Vector2(width, 44))
	var l := text_at(p, "", Vector2(0, 9), 18, color)
	l.size = Vector2(width, 26)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

# baayein dukaan wale button, neeche aapke saamaan ki patti
func left_menu(view: Vector2) -> void:
	var list := VBoxContainer.new()
	list.position = Vector2(18, 96)
	list.add_theme_constant_override("separation", 6)
	lobby_ui.add_child(list)
	var bar := HBoxContainer.new()
	bar.position = Vector2(18, view.y - 62)
	bar.add_theme_constant_override("separation", 4)
	lobby_ui.add_child(bar)
	if has_method("open_store"):
		for item in [["STORE", "store", "f0a11c", "open_store"], ["SPIN", "spin", "ff3d6e", "open_luck"], ["PASS", "pass", "9a4dff", "open_pass"], ["MISSION", "mission", "2fbf6f", "open_events"], ["EVENT", "event", "ff7a2e", "open_events"]]:
			side_button(list, item[0], item[1], Color(item[2]), Vector2(150, 48), 36).pressed.connect(Callable(self, item[3]))
	for item in [["VAULT", "vault", "e8a012"], ["HERO", "character", "ff4d8d"], ["GARAGE", "garage", "ff7a2e"], ["MAPS", "maps", "1fc47a"], ["ROOM", "room", "3f8bff"], ["GUIDE", "guide", "20b8c8"]]:
		var key: String = item[1]
		if key == "vault" and not has_method("open_vault"): continue
		var b := side_button(bar, item[0], key, Color(item[2]), Vector2(86, 48), 28)
		b.add_theme_font_size_override("font_size", 13)
		if key == "vault": b.pressed.connect(Callable(self, "open_vault"))
		else: b.pressed.connect(func(): show_panel("" if open_panel == key else key))

	var extra := side_button(bar, "STYLE", "heart", Color("e0457b"), Vector2(86, 48), 28)
	extra.add_theme_font_size_override("font_size", 13)
	extra.pressed.connect(func(): add_child(preload("res://scripts/style_screen.gd").new(self)))
	var locker := side_button(bar, "LOCKER", "vault", Color("4a6fd0"), Vector2(96, 48), 28)
	locker.add_theme_font_size_override("font_size", 13)
	locker.pressed.connect(func(): add_child(preload("res://scripts/locker.gd").new(self)))
	for b in bar.get_children():  # 8 button START se pehle poore aa jayein
		b.custom_minimum_size = Vector2(74, 56)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_font_size_override("font_size", 12)
	var spot := 0
	for item in [["mail", "3f8bff", "mail"], ["guild", "9a4dff", "guild"], ["news", "ff7a2e", "news"], ["emote", "ff4d8d", "character"], ["hud", "20b8c8", "scope"], ["dost", "22b573", "guild"]]:
		var key: String = item[0]
		var social := Button.new()
		social.flat = true
		social.icon = Icon.badge(item[2], Color(item[1]), 96)
		social.expand_icon = true
		social.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		social.position = Vector2(178, 96 + spot * 62)
		social.size = Vector2(52, 52)
		var tag := text_at(social, key.to_upper(), Vector2(0, 47), 11, Color.WHITE)
		tag.size = Vector2(52, 14)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		social.pressed.connect(func():
			if key == "emote": preload("res://scripts/emote.gd").menu(self)
			elif key == "dost": add_child(preload("res://scripts/friends_screen.gd").new(self))
			elif key == "hud": add_child(preload("res://scripts/hud_edit.gd").new(self))
			else: add_child(preload("res://scripts/social.gd").new(self, key)))
		lobby_ui.add_child(social)
		spot += 1
	if not has_node("Friends"): add_child(preload("res://scripts/friends.gd").new(self))
	if not has_node("Pet"):
		var buddy: Node3D = preload("res://scripts/pet.gd").new(self)
		buddy.name = "Pet"
		add_child(buddy)

func side_button(parent: Node, text: String, key: String, tone: Color, size: Vector2, art: int) -> Button:
	var b := card(parent, text, size, NAVY, 14)
	for state in [["normal", 0.55], ["hover", 0.75], ["pressed", 0.95]]:
		var strip := StyleBoxFlat.new()
		strip.bg_color = Color(0.02, 0.07, 0.18, state[1])
		strip.border_color = Color("ffd45a")
		strip.border_width_bottom = 2
		strip.corner_radius_top_right = 14
		strip.corner_radius_bottom_left = 14
		strip.shadow_color = Color(tone, 0.3)
		strip.shadow_size = 4
		strip.content_margin_left = 4
		b.add_theme_stylebox_override(state[0], strip)
	b.icon = Icon.badge(key, tone, 96)
	b.add_theme_constant_override("icon_max_width", art)
	b.add_theme_constant_override("h_separation", 4)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return b

func badge_at(parent: Node, name: String, tone: Color, pos: Vector2, side: float) -> void:
	var t := TextureRect.new()
	t.texture = Icon.badge(name, tone, 96)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.position = pos
	t.size = Vector2(side, side)
	parent.add_child(t)

# ungli se hero ghumao
func spin_area(view: Vector2) -> void:
	var area := Control.new()
	area.position = Vector2(view.x * 0.3, 90)
	area.size = Vector2(view.x * 0.4, view.y - 230)
	area.gui_input.connect(func(e):
		if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			stage_avatar.rotation.y += e.relative.x * 0.012)
	lobby_ui.add_child(area)

func squad_panel(view: Vector2) -> void:
	squad_box = Control.new()
	squad_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	squad_box.position = Vector2(view.x - 236, 84)
	lobby_ui.add_child(squad_box)
	fill_squad()
	var plates := preload("res://scripts/nameplates.gd").new(self)
	lobby_ui.add_child(plates)
	lobby_ui.move_child(plates, 0)
	for i in 3:  # khaali jagah par bada + button
		var plus := card(lobby_ui, "+", Vector2(54, 54), Color(0.05, 0.12, 0.28, 0.85), 34)
		plus.visible = false
		plus.pressed.connect(open_recruit)
		plates.pluses.append(plus)

var stage_mates: Array = []
var squad_count := 3

# mode: SOLO 0, DUO 1, SQUAD 3 jagah. team_size = jitne saathi sach mein add hain
func capacity() -> int:
	return int(pref("br", "mates", 3 if pref("br", "squad", true) else 0))

func team_size() -> int:
	return mini(capacity(), team_names().size())

func set_team(count: int) -> void:
	keep("br", "mates", count)
	keep("br", "squad", count > 0)

# chune hue saathi hero ke saath khade dikhein
func show_mates() -> void:
	if not stage_fx: return
	if stage_mates.is_empty():
		var spots := [Vector3(1.25, 0.0, 0.8), Vector3(-1.25, 0.0, 0.8), Vector3(1.95, 0.0, 1.8)]
		for i in 3:
			var mate := Avatar.new()
			mate.look = i + 1
			stage_fx.add_child(mate)
			mate.position = spots[i]
			mate.rotation.y = -0.25 if spots[i].x > 0.0 else 0.25
			stage_mates.append(mate)
	squad_count = team_size()

func team_names() -> Array:
	return Array(pref("br", "team", ["Sheru", "Rocky", "Vicky"])).slice(0, 3)

func open_recruit() -> void:
	var screen = load("res://scripts/recruit.gd").new()
	screen.game = self
	lobby_ui.add_child(screen)

func remove_mate(who: String) -> void:
	var team := team_names()
	team.erase(who)
	keep("br", "team", team)
	fill_squad.call_deferred()

func fill_squad() -> void:
	if mode_card: show_mode.call_deferred()
	show_mates()
	for c in squad_box.get_children(): c.free()
	var room := capacity()
	var team := team_names()
	plate(squad_box, Vector2.ZERO, Vector2(218, 232), Color(0.02, 0.07, 0.18, 0.86))
	var choices := [["SOLO", 0], ["DUO", 1], ["SQUAD", 3]]
	for i in choices.size():
		var value: int = choices[i][1]
		var b := card(squad_box, choices[i][0], Vector2(64, 36), Color("c98a00") if value == room else NAVY, 13)
		b.position = Vector2(8 + i * 69, 8)
		b.pressed.connect(func():
			set_team(value)
			fill_squad.call_deferred())
	if room == 0:
		text_at(squad_box, "SOLO: aap akele khelenge", Vector2(18, 90), 13, Color.WHITE)
		text_at(squad_box, "Saathi ke liye DUO ya\nSQUAD dabao", Vector2(18, 116), 12, Color(0.7, 0.8, 1.0))
	for i in room:
		var y := 52 + i * 46
		if i >= team.size():
			var add := card(squad_box, "+  PLAYER ADD KARO", Vector2(202, 42), Color(0.08, 0.3, 0.2), 13)
			add.position = Vector2(8, y)
			add.pressed.connect(open_recruit)
			continue
		var who: String = str(team[i])
		var tier := 0
		for p in Recruit.PLAYERS:
			if p[0] == who: tier = p[1]
		var row := plate(squad_box, Vector2(8, y), Vector2(202, 42), Color(0.07, 0.16, 0.34, 0.95))
		var crest := TextureRect.new()
		crest.texture = Badge.CRESTS[tier]
		crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		crest.position = Vector2(4, 3)
		crest.size = Vector2(36, 36)
		crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(crest)
		text_at(row, who, Vector2(46, 3), 15, Color.WHITE)
		text_at(row, "MYTHIC" if tier == 4 else Rank.TIERS[tier][1], Vector2(46, 23), 11, Color(Rank.TIERS[tier][2]))
		var drop := card(squad_box, "✕", Vector2(36, 34), Color(0.45, 0.1, 0.12), 14)
		drop.position = Vector2(170, y + 4)
		drop.pressed.connect(remove_mate.bind(who))
	var friend := card(squad_box, "DOST BULAO (online)", Vector2(202, 34), NAVY, 12)
	friend.position = Vector2(8, 190)
	friend.pressed.connect(func(): add_child(preload("res://scripts/friends_screen.gd").new(self)))

func thumb(index: int, size: Vector2, pos: Vector2) -> TextureRect:
	var t := TextureRect.new()
	var path := "res://assets/thumbs/%s.png" % Maps.MAPS[index][0]
	if ResourceLoader.exists(path): t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.position = pos
	t.size = size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

func start_corner(view: Vector2) -> void:
	start_area = Control.new()
	start_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lobby_ui.add_child(start_area)
	mode_card = card(start_area, "", Vector2(296, 68), NAVY, 14)
	mode_card.position = Vector2(view.x - 314, view.y - 188)
	mode_card.pressed.connect(open_modes)
	start_button = card(start_area, "START", Vector2(296, 94), Color("ffb800"), 44)
	start_button.position = Vector2(view.x - 314, view.y - 110)
	style_button(start_button, Color("ffc400"), Color("fff3b0"), 10)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: start_button.add_theme_color_override(c, Color("2a1800"))
	var pulse := start_button.create_tween().set_loops()
	pulse.tween_property(start_button, "self_modulate", Color(1.2, 1.15, 0.9), 0.6)
	pulse.tween_property(start_button, "self_modulate", Color.WHITE, 0.6)
	start_button.pressed.connect(press_start)

func open_modes() -> void:
	var screen := ModeScreen.new()
	screen.game = self
	lobby_ui.add_child(screen)

func pick_mode(key: String) -> void:
	set_mode(key == "online")
	mode = key
	keep("lobby", "mode", key)
	show_mode()

func show_mode() -> void:
	for c in mode_card.get_children(): c.free()
	var m: Array = ModeScreen.info(mode)
	style_button(mode_card, Color(m[4]).darkened(0.45), Color(m[4]).lightened(0.4), 10)
	text_at(mode_card, m[1], Vector2(16, 9), 21, Color.WHITE)
	text_at(mode_card, m[2].replace("squad", {0: "solo", 1: "duo"}.get(capacity(), "squad")), Vector2(16, 40), 12, Color(0.85, 0.92, 1.0))
	text_at(mode_card, "⇄", Vector2(262, 18), 24, GOLD)

func set_mode(online: bool) -> void:
	online_mode = online
	keep("lobby", "online", online)
	if online: mode = "online"
	elif mode == "online": mode = "br"
	show_mode()

func press_start() -> void:
	if mode == "online" or mode == "obr": show_panel("room")
	elif mode == "br" or mode == "cs":
		cs = mode == "cs"
		lobby_ui.add_child(preload("res://scripts/matching.gd").new(self))
	else: menu.hide()

func start_br() -> void:  # br.gd mein
	pass

func character_plate(view: Vector2) -> void:
	var row := HBoxContainer.new()
	row.name = "Plate"
	row.position = Vector2(view.x / 2 - 154, view.y - 128)
	row.add_theme_constant_override("separation", 8)
	lobby_ui.add_child(row)
	card(row, "‹", Vector2(48, 52), NAVY, 28).pressed.connect(func(): change_look(-1))
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(196, 52)
	p.add_theme_stylebox_override("panel", soft(NAVY, GOLD))
	row.add_child(p)
	char_label = Label.new()
	char_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	char_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	char_label.add_theme_font_size_override("font_size", 21)
	p.add_child(char_label)
	card(row, "›", Vector2(48, 52), NAVY, 28).pressed.connect(func(): change_look(1))

# ---------- daayi taraf ke panel ----------
func side_panel(view: Vector2) -> void:
	panel_box = PanelContainer.new()
	panel_box.position = Vector2(view.x - 376, 74)
	panel_box.size = Vector2(360, view.y - 88)
	panel_box.add_theme_stylebox_override("panel", soft(Color(0.03, 0.05, 0.1, 0.94), GOLD, 16))
	lobby_ui.add_child(panel_box)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	panel_box.add_child(list)
	var head := HBoxContainer.new()
	list.add_child(head)
	panel_title = Label.new()
	panel_title.add_theme_font_size_override("font_size", 21)
	panel_title.modulate = GOLD
	panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(panel_title)
	card(head, "✕", Vector2(44, 38), NAVY, 18).pressed.connect(func(): show_panel(""))
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.add_child(scroll)
	var holder := VBoxContainer.new()
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(holder)

func new_panel(key: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_box.find_child("Scroll", true, false).get_child(0).add_child(v)
	panels[key] = v
	return v

func show_panel(key: String) -> void:
	open_panel = key
	panel_box.visible = key != ""
	start_area.visible = key == ""
	squad_box.visible = key == ""
	for k in panels: panels[k].visible = k == key
	panel_title.text = {"character": "CHARACTER", "garage": "GARAGE", "maps": "MAP CHUNO", "room": "ONLINE ROOM", "settings": "SETTINGS", "guide": "KAISE KHELEIN", "": ""}[key]
	lobby_ui.get_node("Plate").visible = key in ["", "character"]

func para(parent: Node, text: String, font := 15, color := Color(0.82, 0.88, 1.0)) -> Label:
	var l := Label.new()
	l.text = text
	l.modulate = color
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 320
	l.add_theme_font_size_override("font_size", font)
	parent.add_child(l)
	return l

func grid(parent: Node, columns: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	parent.add_child(g)
	return g

func playable(i: int) -> bool:
	return not Avatar.LOOKS[i][1] in ["priya", "police"]

var look_buttons := {}
func character_panel() -> void:
	var g := grid(new_panel("character"), 2)
	for i in Avatar.LOOKS.size():
		if not playable(i): continue
		var index := i
		var b := card(g, Avatar.LOOKS[i][0], Vector2(160, 46), NAVY, 17)
		b.pressed.connect(func():
			set_character(index)
			intro_hero())
		look_buttons[i] = b

var ride_buttons := {}
var color_buttons := []
var ride_info: Label
func garage_panel() -> void:
	var v := new_panel("garage")
	var colors := grid(v, 8)
	colors.add_theme_constant_override("h_separation", 4)
	var g := grid(v, 3)
	g.add_theme_constant_override("h_separation", 5)
	g.add_theme_constant_override("v_separation", 6)
	for kind in RIDES:
		var key: String = kind
		var b := card(g, Car.SPECS[kind][0].replace("Auto Rickshaw", "Auto"), Vector2(104, 44), NAVY, 13)
		b.pressed.connect(func(): choose_ride(key, ride_color))
		ride_buttons[kind] = b
	ride_info = para(v, "", 14, GOLD)
	for i in COLORS.size():
		var index := i
		var b := card(colors, "", Vector2(37, 34), Color(COLORS[i]), 12)
		b.pressed.connect(func(): choose_ride(ride_kind, index))
		color_buttons.append(b)
	para(v, "Yeh gaadi game shuru hote hi tumhare saamne milegi. Door ho to GAADI BULAO dabao.", 13)

func maps_panel() -> void:
	var v := new_panel("maps")
	var now := Maps.current()
	for i in Maps.MAPS.size():
		var index := i
		var b := card(v, "", Vector2(326, 92), NAVY, 14)
		if i == now: style_button(b, BLUE, GOLD)
		b.add_child(thumb(i, Vector2(124, 80), Vector2(6, 6)))
		text_at(b, Maps.MAPS[i][1], Vector2(140, 14), 16, Color.WHITE)
		var about := text_at(b, Maps.MAPS[i][2], Vector2(140, 40), 11, Color(0.75, 0.85, 1.0))
		about.size = Vector2(178, 46)
		about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.pressed.connect(func(): choose_map(index))

func room_panel(join: Button) -> void:
	var v := new_panel("room")
	para(v, "Dono dost same map, same room code aur same server link daalo. Game mein MIC se baat karo (sirf jaan-pehchan walon ko code do).", 13)
	for f in [name_box, room_box, url_box]:
		f.custom_minimum_size = Vector2(326, 46)
		v.add_child(f)
	name_box.text_changed.connect(func(t):  # nickname yahan se kabhi bhi badlo
		var who: String = t.strip_edges()
		if who == "": return
		keep("online", "name", who)
		name_tag.text = who)
	var make := card(v, "NAYA ROOM CODE BANAO", Vector2(326, 44), NAVY, 14)
	make.pressed.connect(func(): room_box.text = "PC%04d" % (randi() % 10000))
	join.text = "ROOM MEIN JUDO  ▶"
	join.custom_minimum_size = Vector2(326, 62)
	join.add_theme_font_size_override("font_size", 20)
	style_button(join, Color(0.9, 0.58, 0.02), Color(1.0, 0.95, 0.7))
	v.add_child(join)
	var quick := card(v, "RANDOM MATCH (ONLINE BR)", Vector2(326, 46), NAVY, 15)
	quick.pressed.connect(func():
		mode = "obr"
		show_mode()
		room_box.text = "PUBLIC"
		join.pressed.emit())
	status.custom_minimum_size.x = 320
	status.modulate = Color(1.0, 0.75, 0.5)
	v.add_child(status)

func toggle(parent: Node, name: String, on: bool, action: Callable) -> void:
	var b := card(parent, "%s:  %s" % [name, "ON" if on else "OFF"], Vector2(326, 46), NAVY, 16)
	b.set_meta("on", on)
	b.pressed.connect(func():
		var now: bool = not b.get_meta("on")
		b.set_meta("on", now)
		b.text = "%s:  %s" % [name, "ON" if now else "OFF"]
		action.call(now))

func settings_panel() -> void:
	var v := new_panel("settings")
	hud_alpha = float(pref("control", "alpha", 1.0))
	para(v, "▍DISPLAY", 18, GOLD)
	quality_button.custom_minimum_size = Vector2(326, 46)
	style_button(quality_button, NAVY)
	v.add_child(quality_button)
	toggle(v, "AUTO SMOOTH (phone atke to)", auto_smooth, func(on):
		auto_smooth = on
		keep("video", "auto", on))
	toggle(v, "FPS DIKHAO", show_fps, func(on):
		show_fps = on
		keep("video", "fps", on))
	para(v, "▍ACCOUNT", 18, GOLD)
	account_label = para(v, "", 14, GOLD)
	account_button = card(v, "", Vector2(326, 46), NAVY, 16)
	account_button.pressed.connect(account_action)
	show_account()
	para(v, "▍SOUND", 18, GOLD)
	para(v, "Online voice: game mein MIC dabao. Goonj se bachne ke liye earphone lagao.", 13)
	para(v, "GAME VOLUME", 13)
	var vol := HSlider.new()
	vol.custom_minimum_size = Vector2(326, 46)
	vol.max_value = 1.0
	vol.step = 0.05
	vol.value = float(pref("sound", "volume", 1.0))
	vol.value_changed.connect(func(x: float):
		AudioServer.set_bus_volume_db(0, linear_to_db(x))
		keep("sound", "volume", x))
	v.add_child(vol)
	toggle(v, "LOBBY MUSIC", pref("sound", "music", true), func(on):
		keep("sound", "music", on)
		play_music())
	toggle(v, "BAAT-CHEET KI AWAAZ", voice_on, func(on):
		voice_on = on
		save_story())
	toggle(v, "POLICE SIREN AUR AWAAZ", police_voice, func(on):
		police_voice = on
		keep("talk", "police", on))
	toggle(v, "BR SQUAD (3 saathi)", capacity() > 0, func(on): set_team(3 if on else 0))
	para(v, "▍CONTROLS", 18, GOLD)
	var dim := card(v, "BUTTON OPACITY %d%%" % roundi(hud_alpha * 100), Vector2(326, 46), NAVY, 16)
	dim.pressed.connect(func():
		hud_alpha = 0.4 if hud_alpha > 0.9 else hud_alpha + 0.2
		dim.text = "BUTTON OPACITY %d%%" % roundi(hud_alpha * 100)
		keep("control", "alpha", hud_alpha))
	toggle(v, "NISHANA MADAD", pref("control", "assist", true), func(on): keep("control", "assist", on))
	toggle(v, "VIBRATION", pref("control", "vibrate", true), func(on): keep("control", "vibrate", on))
	toggle(v, "GAADI KE BUTTON (band = joystick)", use_pedals, func(on):
		use_pedals = on
		keep("control", "pedals", on))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	var less := card(row, "−", Vector2(60, 46), NAVY, 26)
	var shown := card(row, "CAMERA %.1fx" % sensitivity, Vector2(190, 46), NAVY, 16)
	var more := card(row, "+", Vector2(60, 46), NAVY, 24)
	for pair in [[less, -0.2], [more, 0.2]]:
		var step: float = pair[1]
		pair[0].pressed.connect(func():
			sensitivity = clampf(sensitivity + step, 0.4, 2.0)
			shown.text = "CAMERA %.1fx" % sensitivity
			keep("control", "sensitivity", sensitivity))
	preload("res://scripts/options.gd").add(self, v)

func guide_panel() -> void:
	var v := new_panel("guide")
	card(v, "TUTORIAL DEKHO", Vector2(326, 46), NAVY, 16).pressed.connect(show_tutorial.bind(true))
	for line in ["NADE: grenade pheko. SNIPER + SCOPE: door ka nishana. BR mein helmet aur vest uthao, goli kam lagegi.", "Baayein gola: chalna. Daayein taraf ungli ghumao: camera.", "Kisi gaadi ke paas jao aur CAR dabao. UTRO se bahar.", "Gaadi mein: ◀ ▶ se modo, RACE se chalao, BRAKE se roko ya peeche jao. NITRO, HORN, VIEW bhi hain.", "Upar baayein radar par tap karo: poora map.", "GAADI BULAO: garage wali gaadi paas aa jayegi.", "Peeli roshni wala mission pura karo aur Coins kamao.", "Logon ke paas jaakar BAAT dabao.", "Online: MIC se doston se baat karo, SUNO/CHUP se unki awaaz chalu-band."]:
		para(v, "•  " + line)

# ---------- showroom stage ----------
func glow_mat(color: Color, energy := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color * energy
	return m

func mesh_at(mesh: Mesh, m: Material, pos: Vector3) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.position = pos
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n

func build_stage() -> void:
	stage_fx = LobbyFx.new()
	stage_fx.position = STAGE
	add_child(stage_fx)
	for l in [[Vector3(2.5, 3.5, -2.5), Color(1.0, 0.86, 0.65), 1.7], [Vector3(-4.0, 3.0, -0.5), Color(0.45, 0.65, 1.0), 1.5], [Vector3(0.5, 3.0, 2.5), Color(0.6, 0.85, 1.0), 1.5]]:
		var light := OmniLight3D.new()
		light.position = STAGE + l[0]
		light.light_color = l[1]
		light.light_energy = l[2]
		light.omni_range = 11.0
		add_child(light)
	stage_avatar = make_avatar(look_index)
	add_child(stage_avatar)
	stage_avatar.position = STAGE
	stage_avatar.rotation.y = 0.65
	stage_avatar.set_gun("Rifle")
	show_mates()
	var idle := Timer.new()
	idle.wait_time = 9.0
	idle.autostart = true
	idle.timeout.connect(func():
		if menu.visible and stage_avatar.is_visible_in_tree():
			preload("res://scripts/emote.gd").play(stage_avatar, HeroStyle.STYLE[Avatar.LOOKS[look_index][1]][0]))
	add_child(idle)
	show_ride()

func show_ride() -> void:
	if stage_ride: stage_ride.queue_free()
	stage_ride = Car.new()
	stage_ride.setup(ride_kind)
	stage_ride.paint_color = Color(COLORS[ride_color])
	add_child(stage_ride)
	stage_ride.set_physics_process(false)
	var long: float = stage_ride.box_size.z
	stage_ride.position = STAGE + Vector3(-1.6 - long * 0.32, 0.0, 1.2 + long * 0.22)
	stage_ride.rotation.y = -2.1

# ---------- chunna ----------
func set_character(index: int) -> void:
	look_index = index
	avatar.set_look(index)
	stage_avatar.set_look(index)
	stage_avatar.set_gun("Rifle")
	keep("player", "look", index)
	refresh_choices()

const HeroStyle = preload("res://scripts/hero_style.gd")

# hero chunte hi uska apna action aur awaaz
func intro_hero() -> void:
	var style: Array = HeroStyle.STYLE[Avatar.LOOKS[look_index][1]]
	preload("res://scripts/emote.gd").play(stage_avatar, style[0])
	speak(style[2], style[1])

func change_look(step: int) -> void:
	var n := Avatar.LOOKS.size()
	var next := posmod(look_index + step, n)
	while not playable(next): next = posmod(next + step, n)
	set_character(next)
	intro_hero()

func choose_ride(kind: String, color: int) -> void:
	if driving and driving == my_ride: leave_car()
	ride_kind = kind
	ride_color = color
	keep("garage", "kind", kind)
	keep("garage", "color", color)
	show_ride()
	spawn_ride()
	refresh_choices()

func choose_map(index: int) -> void:
	if index == Maps.current():
		show_panel("")
		return
	keep("world", "map", index)
	disconnect_online("")
	get_tree().change_scene_to_file.call_deferred("res://boot.tscn")

func refresh_choices() -> void:
	if char_label == null: return
	char_label.text = Avatar.LOOKS[look_index][0]
	for i in look_buttons: style_button(look_buttons[i], BLUE if i == look_index else NAVY, GOLD if i == look_index else Color(GOLD, 0.35))
	for k in ride_buttons: style_button(ride_buttons[k], BLUE if k == ride_kind else NAVY, GOLD if k == ride_kind else Color(GOLD, 0.35))
	for i in color_buttons.size(): color_buttons[i].text = "✓" if i == ride_color else ""
	var s: Array = Car.SPECS[ride_kind]
	var fixed := ride_kind in ["police", "police_bike", "ambulance", "auto"]
	ride_info.text = "%s   •   Speed %d km/h   •   Nitro %d" % [s[0], int(s[2] * 6), int(s[3] * 6)] + ("\n(Iska rang fix hai)" if fixed else "")

# ---------- meri gaadi ----------
func spawn_ride() -> void:
	if traffic.is_empty(): return  # duniya abhi poori nahi bani
	var at := Vector3(3.6, 0.05, -8.5)
	var turn := 0.0
	if my_ride:
		if driving == my_ride: return
		at = my_ride.position
		turn = my_ride.rotation.y
		cars.erase(my_ride)
		my_ride.queue_free()
	my_ride = Car.new()
	my_ride.setup(ride_kind)
	my_ride.paint_color = Color(COLORS[ride_color])
	my_ride.position = at
	my_ride.rotation.y = turn
	add_child(my_ride)
	my_ride.world = self
	my_ride.home = at
	my_ride.home_turn = turn
	cars.append(my_ride)

# sabse paas wali sadak par bulao
func call_ride() -> void:
	if menu.visible or driving or my_ride == null or dead_time > 0.0: return
	var p := player.position
	var along_z := absf(p.x) < absf(p.z)
	var at := Vector3((3.0 if p.x >= 0 else -3.0), 0.05, clampf(p.z, -60.0, 60.0)) if along_z else Vector3(clampf(p.x, -60.0, 60.0), 0.05, (3.0 if p.z >= 0 else -3.0))
	# khaali jagah dhoondo, doosri gaadi ke andar na phanse
	var step := Vector3(0, 0, 1) if along_z else Vector3(1, 0, 0)
	for shift in [0.0, 6.0, -6.0, 11.0, -11.0, 17.0, -17.0]:
		var spot: Vector3 = at + step * shift
		var clear := true
		for car in cars:
			if car != my_ride and car.position.distance_to(spot) < (car.box_size.z + my_ride.box_size.z) / 2.0 + 0.6: clear = false
		if clear:
			at = spot
			break
	my_ride.position = at
	my_ride.rotation.y = 0.0 if along_z else -PI / 2
	my_ride.home = at
	my_ride.home_turn = my_ride.rotation.y
	my_ride.speed = 0.0
	my_ride.returning = false
	message.text = "%s aa gayi!" % Car.SPECS[ride_kind][0] if at.distance_to(p) < 8.0 else "Gaadi paas wali sadak par hai"
	flash = 2.0

# ---------- game ke andar ke naye button ----------
func build_game_buttons(layer: CanvasLayer, view: Vector2) -> void:
	call_button = touch_button(layer, "BULAO", Vector2.ZERO)
	call_button.pressed.connect(call_ride)
	place(call_button, Vector2(18, 232), 78)
	map_tap = TouchScreenButton.new()
	map_tap.texture_normal = blank(Vector2i(150, 150))
	map_tap.position = Vector2(18, 16)
	layer.add_child(map_tap)
	map_tap.pressed.connect(func(): open_map(true))
	big_map = BigMap.new()
	big_map.game = self
	big_map.size = view
	big_map.hide()
	layer.add_child(big_map)

func open_map(on: bool) -> void:
	if on and get("br") == true: return  # bada map sirf city ka hai
	if on and (menu.visible or partner != ""): return
	big_map.visible = on
	map_wait = 0.3
	stick = Vector2.ZERO
	touch_id = -1
	look_id = -1
	fire_held = false
	running = false
	joystick_knob.position = joystick_base - Vector2(22, 22)

func lobby_changed() -> void:
	var lobby := menu.visible
	play_music()
	if pad: pad.visible = not lobby
	joystick_knob.visible = not lobby
	camera_ready = false
	cam_set = false
	stage_avatar.visible = lobby
	stage_avatar.process_mode = Node.PROCESS_MODE_INHERIT if lobby else Node.PROCESS_MODE_DISABLED
	if stage_ride: stage_ride.visible = lobby and open_panel == "garage"
	if has_meta("snowfall"): get_meta("snowfall").visible = not lobby
	if lobby:
		if big_map: big_map.hide()
		subtitle.hide()
		if police_line: police_line.stop()
		var who: String = str(pref("online", "name", ""))
		name_tag.text = who if who != "" else "Khiladi"
		level_label.text = "LV %d" % (1 + cash / 2000)
		level_bar.value = (cash % 2000) / 20.0
		cash_chip.text = "%d Coins" % cash
		love_chip.text = "♥ %d/100" % love
		refresh_choices()
		show_panel("")
		fill_squad()
		stage_avatar.rotation.y = 0.65
	else:
		camera_yaw = 0.0
		camera_pitch = 0.25
		avatar.rotation.y = 0.0

func disconnect_online(reason: String) -> void:
	super.disconnect_online(reason)
	health = MAX_HP
	energy = MAX_EP
	server_voice = false
	if voice_chat: voice_chat.stop_all()
	if reason != "" and panel_box: show_panel("room")

# online room map ke hisaab se alag (Sheher ke liye code waisa hi)
func join_online() -> void:
	var typed := room_box.text
	var index := Maps.current()
	if index > 0: room_box.text = "%d%s" % [index, typed.left(11)]
	super.join_online()
	sent_room = room_box.text
	room_box.text = typed
	keep("online", "room", typed)

var sent_room := ""
func room_code() -> String:
	return sent_room

var emote_button: TouchScreenButton

# match mein: dabao to hero apna action kare
func update_emote_button() -> void:
	if not emote_button:
		var view := get_viewport().get_visible_rect().size
		emote_button = touch_button(punch_button.get_parent(), "EMOTE", Vector2(200, 236), Color(0.45, 0.2, 0.6, 0.8))
		emote_button.pressed.connect(func():
			if dead_time <= 0.0 and not driving:
				preload("res://scripts/emote.gd").play(avatar, HeroStyle.STYLE[Avatar.LOOKS[look_index][1]][0]))
		place(emote_button, Vector2(180, 146), 56)
	emote_button.visible = not menu.visible and not driving and not big_map.visible

# lobby mein camera stage ko dekhta hai
func update_camera(delta: float) -> void:
	update_emote_button()
	for i in stage_mates.size(): stage_mates[i].visible = i < squad_count and open_panel == ""
	stage_fx.visible = menu.visible
	if not menu.visible:
		if driving and car_view == 2:  # bonnet view
			var ahead: Vector3 = Vector3(-sin(camera_yaw), 0, -cos(camera_yaw))
			var nose: Vector3 = -driving.global_transform.basis.z
			var high: float = 1.62 if driving.kind in Car.TWO else driving.box_size.y + 0.5
			var front: float = 0.55 if driving.kind in Car.TWO else driving.box_size.z * 0.18
			camera.fov = 72.0
			camera.position = driving.position + nose * front + Vector3(0, high, 0)
			camera.look_at(camera.position + ahead * 10.0 - Vector3(0, 1.4, 0))
			return
		if driving and car_view == 1:  # door se
			var keep_dist: float = driving.cam_dist
			driving.cam_dist = keep_dist * 1.6
			super.update_camera(delta)
			driving.cam_dist = keep_dist
			return
		super.update_camera(delta)
		return
	sway += delta
	camera.fov = 45.0
	stage_fx.visible = true
	var at := Vector3(sin(sway * 0.25) * 0.15, 1.45, -4.4)
	var to := Vector3(0, 0.72, 0)
	if open_panel == "garage" and stage_ride:
		var mid: Vector3 = stage_ride.position - STAGE
		var far: float = maxf(4.8, stage_ride.box_size.z * 1.45)
		var side := Vector3(-far * 0.22, 0, 0)
		at = mid + Vector3(0, 0.9 + far * 0.18, -far) + side
		to = mid + Vector3(0, stage_ride.box_size.y * 0.45, 0) + side
		stage_ride.rotation.y += delta * 0.45
	elif open_panel != "":
		at.x -= 1.2
		to.x -= 1.2
	if not cam_set:
		cam_at = at
		cam_to = to
		cam_set = true
	cam_at = cam_at.lerp(at, minf(1.0, delta * 4.0))
	cam_to = cam_to.lerp(to, minf(1.0, delta * 4.0))
	camera.position = STAGE + cam_at
	camera.look_at(STAGE + cam_to)
	stage_avatar.visible = open_panel != "garage"
	if stage_ride: stage_ride.visible = open_panel == "garage"

# ---------- police: siren, batti aur awaaz ----------
func update_police_cars() -> void:
	var mine: bool = driving != null and driving.blink
	siren_button.visible = not menu.visible and mine
	if not mine: my_siren = false
	if wanted > 0 and not was_wanted and police_voice: voice.play()
	was_wanted = wanted > 0
	# ek waqt par sirf sabse paas wali police ka siren
	var near: Node3D = null
	var best := 18.0
	for car in cars:
		if car.police and car != driving and car != my_ride and car.visible:
			var d: float = player.position.distance_to(car.position)
			if d < best:
				best = d
				near = car
	for car in cars:
		if not car.blink: continue
		if car.kind == "police_bike" and car != driving:  # peechha karte waqt police wala baitha ho
			var moving: bool = car.chasing or car.returning
			if moving != (car.rider != null): car.set_rider(Avatar.POLICE if moving else -1)
		var on: bool = car == driving and my_siren
		if car != driving and car.police and police_voice: on = on or car == near or (wanted > 0 and car.chasing)
		car.set_siren(not menu.visible and on)

func police_talk(delta: float) -> void:
	line_wait -= delta
	if not police_voice or line_wait > 0.0 or menu.visible or partner != "" or scene_time > 0.0 or wanted > 0: return
	for car in cars:
		var close: bool = car.police and car.visible and player.position.distance_to(car.position) < 14.0
		if close or (car == driving and car.police and my_siren):
			police_line.stream = POLICE_LINES[randi() % POLICE_LINES.size()]
			police_line.play()
			line_wait = 16.0
			return

func _input(event: InputEvent) -> void:
	if has_node("Settings"): return
	if big_map and big_map.visible:
		if event is InputEventScreenTouch and not event.pressed and map_wait <= 0.0: open_map(false)
		return
	super._input(event)
	if pedal_mode:  # joystick band hai
		touch_id = -1
		stick = Vector2.ZERO
		joystick_knob.position = joystick_base - Vector2(22, 22)
	if event is InputEventScreenDrag and event.index == look_id and not menu.visible:
		camera_yaw -= event.relative.x * 0.008 * (sensitivity - 1.0) * look_scale()
		camera_pitch = clampf(camera_pitch + event.relative.y * 0.006 * (sensitivity - 1.0) * look_scale(), -0.15, 0.85)

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	map_wait -= delta
	watch_speed(delta)
	voice_tick()
	pedals_tick()
	police_talk(delta)
	if has_meta("snowfall"):
		var snow: Node3D = get_meta("snowfall")
		snow.position = Vector3(player.position.x, 11.0, player.position.z)
	var free := not menu.visible and partner == "" and scene_time <= 0.0
	call_button.visible = free and driving == null and dead_time <= 0.0 and my_ride != null
	map_tap.visible = free and not big_map.visible
	if big_map.visible:
		for b in [punch_button, jump_button, sit_button, run_button, scope_button, reload_button, car_button, med_button, nade_button, siren_button, lift_button, talk_button, call_button]:
			b.visible = false
		for slot in slots: slot.button.visible = false

func over_action_button(pos: Vector2) -> bool:
	for b in [mic_button, sound_button]:
		if b.visible and Rect2(b.position, Vector2(78, 78)).has_point(pos): return true
	for key in pedals:
		var p: TouchScreenButton = pedals[key]
		if p.visible and Rect2(p.position, p.texture_normal.get_size()).has_point(pos): return true
	if call_button.visible and Rect2(call_button.position, Vector2(78, 78)).has_point(pos): return true
	return super.over_action_button(pos)

# ---------- online ladai: damage server tay karta hai ----------
func punch_action() -> void:
	if offline():
		super.punch_action()
		return
	if menu.visible or my_id == 0 or punch_wait > 0.0: return
	punch_wait = GUNS[gun][2]
	aim_at(camera_yaw)
	if gun == 0: avatar.act("Punch_Jab", 0.55)
	else:
		avatar.kick()
		shot_sound.stream = Sfx.get_sound(GUNS[gun][0])
		shot_sound.play()
	var forward := Vector3(-sin(camera_yaw), 0, -cos(camera_yaw))
	var best := 0
	var near := float(GUNS[gun][5]) + 1.0
	for id in others:
		var d: Vector3 = others[id].node.position - player.position
		if d.length() < near and forward.dot(d.normalized()) > 0.5 and clear_line(player.position, others[id].node.position):
			best = id
			near = d.length()
	if best != 0: socket.send_text(JSON.stringify({"t":"hit","id":best,"g":gun}))

# ---------- Battle Royale loading screen ----------
var loading: CanvasLayer

func load_br() -> void:
	if is_instance_valid(loading): return
	loading = CanvasLayer.new()
	loading.layer = 100
	add_child(loading)
	var view := get_viewport().get_visible_rect().size
	var back := ColorRect.new()
	back.color = Color(0.03, 0.05, 0.12)
	back.size = view
	loading.add_child(back)
	var line := ColorRect.new()
	line.color = Color(1.0, 0.76, 0.2)
	line.size = Vector2(220, 4)
	line.position = Vector2(view.x / 2 - 110, view.y * 0.52)
	loading.add_child(line)
	for row in [["CLASH SQUAD" if cs else "BATTLE ROYALE", 46, 0.36], ["Loading...", 20, 0.57], ["Tip: 4 round jeeto" if cs else "Tip: safe zone ke andar raho", 16, 0.86]]:
		var l := Label.new()
		l.text = row[0]
		l.add_theme_font_size_override("font_size", row[1])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(view.x, 60)
		l.position = Vector2(0, view.y * row[2])
		loading.add_child(l)
	# screen dikh jaye, phir bhaari map banao
	for i in 3: await get_tree().process_frame
	start_br()
	# map ke pehle atakte frame loading ke peeche hi nikal jayein
	for i in 20: await get_tree().process_frame
	loading.queue_free()
