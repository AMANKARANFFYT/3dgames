extends "res://scripts/game_base.gd"
const Sfx = preload("res://scripts/sfx.gd")
# Guns, bots, police, health aur wanted stars
const Bot = preload("res://scripts/bot.gd")
# [naam, damage, fire gap, goli, reload samay, range]
const GUNS = [["Haath", 0, 0.55, 0, 0.0, 1.9], ["Pistol", 34, 0.4, 12, 1.2, 25.0], ["Rifle", 20, 0.13, 30, 1.8, 35.0], ["Shotgun", 100, 0.9, 6, 2.0, 11.0], ["Sniper", 100, 1.3, 5, 2.6, 45.0]]
var bots := []
var gun := 0
var ammo := [0, 12, 30, 6, 5]
var reserve := [0, 60, 150, 24, 20]
var helmet := 0.0  # 100 = naya, goli lagne par ghista hai
var vest := 0.0
var grenades := 3
var nade_wait := 0.0
var reload_time := 0.0
var fire_held := false
var locked: Node3D  # pichhli goli jis par lagi
const MAX_HP := 200.0
const MAX_EP := 200.0
var health := MAX_HP
var energy := MAX_EP  # EP: dheere dheere HP banti hai
var hurt_time := 0.0
var dead_time := 0.0
var wanted := 0
var wanted_time := 0.0
var hud: Label
var message: Label
var marker: Label3D
var gun_button: TouchScreenButton
var shot_sound: AudioStreamPlayer
var siren_button: TouchScreenButton
var voice: AudioStreamPlayer
var was_wanted := false
var my_siren := false

func _ready() -> void:
	super._ready()
	var layer: CanvasLayer = punch_button.get_parent()
	var size := get_viewport().get_visible_rect().size
	gun_button = touch_button(layer, "GUN", Vector2(size.x - 215, size.y - 300), Color(0.1, 0.35, 0.55, 0.8))
	gun_button.pressed.connect(next_gun)
	punch_button.pressed.connect(func(): fire_held = true)
	punch_button.released.connect(func(): fire_held = false)
	siren_button = touch_button(layer, "SIREN", Vector2(size.x - 112, size.y - 250), Color(0.75, 0.08, 0.1, 0.85))
	siren_button.pressed.connect(func(): my_siren = not my_siren)
	voice = AudioStreamPlayer.new()
	voice.stream = load("res://assets/sound/ruk_jao.wav")
	voice.volume_db = 3.0
	add_child(voice)
	hud = hud_label(layer, Vector2(25, 55), 20)
	message = hud_label(layer, Vector2(0, size.y * 0.3), 34)
	message.size = Vector2(size.x, 50)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.move_child(menu, -1)
	marker = Label3D.new()
	marker.text = "▼"
	marker.modulate = Color(1, 0.2, 0.15)
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.no_depth_test = true
	marker.font_size = 72
	marker.pixel_size = 0.005
	add_child(marker)
	shot_sound = AudioStreamPlayer.new()
	shot_sound.stream = make_shot()
	shot_sound.max_polyphony = 6
	shot_sound.volume_db = -8
	add_child(shot_sound)
	for spot in [Vector3(6.6, 0.1, -22), Vector3(-6.6, 0.1, 25), Vector3(25, 0.1, 6.6), Vector3(-28, 0.1, -6.6)]:
		add_bot(spot, false)
	for spot in [Vector3(-6.6, 0.1, -42), Vector3(6.6, 0.1, 44), Vector3(44, 0.1, -6.6)]:
		add_bot(spot, true)

func hud_label(parent: Node, pos: Vector2, font: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 6)
	parent.add_child(l)
	return l

func add_bot(spot: Vector3, police: bool) -> void:
	var bot := Bot.new()
	bot.game = self
	bot.police = police
	bot.home = spot
	add_child(bot)
	bots.append(bot)

func make_shot() -> AudioStreamWAV:
	var data := PackedByteArray()
	for i in 3300:
		var fade := pow(1.0 - i / 3300.0, 3.0)
		data.append(int(randf_range(-110, 110) * fade) & 255)
	var wav := AudioStreamWAV.new()
	wav.data = data
	wav.mix_rate = 22050
	return wav

func offline() -> bool:
	return socket == null

func next_gun() -> void:
	if menu.visible or driving or dead_time > 0.0: return
	set_gun((gun + 1) % GUNS.size())

func set_gun(index: int) -> void:
	gun = index
	reload_time = 0.0
	avatar.set_gun("" if gun == 0 else GUNS[gun][0])
	punch_button.get_child(0).text = "PUNCH" if gun == 0 else "FIRE"
	gun_button.get_child(0).text = GUNS[gun][0].to_upper() if gun > 0 else "GUN"

func clear_line(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a + Vector3(0, 1.3, 0), b + Vector3(0, 1.3, 0), 1)
	q.exclude = [player.get_rid()]
	if driving: q.exclude = [player.get_rid(), driving.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

# sabse kareeb dushman jo saamne aur nazar me ho
func find_target() -> Node3D:
	var reach: float = GUNS[gun][5]
	var forward := Vector3(-sin(camera_yaw), 0, -cos(camera_yaw))
	var best: Node3D = null
	var best_score := 1e9
	for t in bots + npcs:
		if t.down() or not t.visible: continue
		var d: Vector3 = t.position - player.position
		var dist := d.length()
		var facing := forward.dot(d.normalized())
		if dist > reach or (gun > 0 and facing < 0.72) or not clear_line(player.position, t.position): continue
		var score := dist * (2.0 - facing) + (100.0 if t in npcs else 0.0)
		if is_instance_valid(locked) and t == locked: score *= 0.6
		if score < best_score:
			best_score = score
			best = t
	return best

func crime(target: Node3D) -> void:
	wanted_time = 30.0
	var level := 3 if (target != null and target in bots and target.police) else 1
	if target != null and target in npcs: level = 2
	wanted = clampi(maxi(wanted, level), 0, 3)

func punch_action() -> void:
	if menu.visible or driving or dead_time > 0.0 or punch_wait > 0.0: return
	if gun > 0:
		shoot()
		return
	punch_wait = GUNS[0][2]
	Sfx.play(self, "punch", -6.0)
	var t := find_target()
	if t:
		face(t)
		if t in npcs: t.hit()
		else: t.damage(34)
		crime(t)
	punch_side = not punch_side
	avatar.act("Punch_Cross" if punch_side else "Punch_Jab", 0.55)

func face(t: Node3D) -> void:
	var d := t.position - player.position
	aim_at(atan2(-d.x, -d.z))

func start_reload() -> void:
	if gun == 0 or reload_time > 0.0 or reserve[gun] <= 0 or ammo[gun] >= GUNS[gun][3]: return
	reload_time = GUNS[gun][4]
	Sfx.play(self, "reload")
	if avatar.speed < 0.5 and not avatar.crouching: avatar.act("Pistol_Reload", reload_time)

func shoot() -> void:
	if reload_time > 0.0: return
	if ammo[gun] <= 0:
		start_reload()
		return
	ammo[gun] -= 1
	punch_wait = GUNS[gun][2]
	avatar.kick()
	var t := find_target()
	locked = t
	var from := player.position + Vector3(0, 1.35, 0)
	var end := from + Vector3(-sin(camera_yaw), 0, -cos(camera_yaw)) * float(GUNS[gun][5])
	if t:
		face(t)
		end = t.position + Vector3(0, 1.2, 0)
		if t in npcs:
			for i in (3 if gun == 3 else 1): t.hit()
		else:
			var power = GUNS[gun][1]
			if get("br") == true and is_instance_valid(get("extras")):
				var cam := get_viewport().get_camera_3d()
				var middle := get_viewport().get_visible_rect().size / 2.0
				var origin := cam.project_ray_origin(middle)
				var ray := cam.project_ray_normal(middle)
				var skull: Vector3 = t.position + Vector3(0, 1.65, 0)
				var head: bool = (skull - origin).cross(ray).length() < 0.3  # nishana sach mein sir par
				if head: power *= 2
				get("extras").number(t.position, int(power), head)
				if head: call("keep", "stats", "heads", int(call("pref", "stats", "heads", 0)) + 1)
			t.damage(power)
			hit_mark(t.get("dead") == true)
		crime(t)
	else:
		aim_at(camera_yaw)
		var q := PhysicsRayQueryParameters3D.create(from, end, 1)
		q.exclude = [player.get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit: end = hit.position
	if avatar.speed < 0.5 and not avatar.crouching: avatar.act("Pistol_Shoot", 0.2)
	tracer(avatar.muzzle_point(from), end, preload("res://scripts/rank.gd").skin(self))
	shot_sound.stream = Sfx.get_sound(GUNS[gun][0])  # har gun ki alag awaaz
	shot_sound.pitch_scale = randf_range(0.94, 1.06)
	shot_sound.play()
	if ammo[gun] == 0: start_reload()

# nishana laga: beech mein X, maara to laal
func hit_mark(killed: bool) -> void:
	Sfx.play(self, "kill" if killed else "hit", -10.0)
	var mark := Node2D.new()
	for corner in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var line := Line2D.new()
		line.points = PackedVector2Array([corner * 7.0, corner * (20.0 if killed else 15.0)])
		line.width = 3.5
		line.default_color = Color(1, 0.2, 0.15) if killed else Color.WHITE
		mark.add_child(line)
	mark.position = get_viewport().get_visible_rect().size / 2.0
	punch_button.get_parent().add_child(mark)
	var fade := mark.create_tween()
	fade.tween_property(mark, "modulate:a", 0.0, 0.35)
	fade.tween_callback(mark.queue_free)

func tracer(a: Vector3, b: Vector3, color: Color) -> void:
	if a.distance_to(b) < 1.0: return
	var box := BoxMesh.new()
	box.size = Vector3(0.025, 0.025, a.distance_to(b) - 0.8)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	var line := MeshInstance3D.new()
	line.mesh = box
	line.material_override = m
	add_child(line)
	line.look_at_from_position((a + b) / 2.0 + (b - a).normalized() * 0.4, b)
	get_tree().create_timer(0.06).timeout.connect(line.queue_free)

func bot_shoot(bot: Node3D, dist: float) -> void:
	if menu.visible or not offline(): return
	bot.body.act("Pistol_Shoot", 0.2)
	var hit := randf() < clampf(0.85 - dist / 40.0, 0.25, 0.8) * (0.55 if avatar.crouching else 1.0)
	var aim := player.position + Vector3(0, 1.1, 0)
	if not hit: aim += Vector3(randf_range(-1.5, 1.5), randf_range(-0.3, 0.8), randf_range(-1.5, 1.5))
	tracer(bot.position + Vector3(0, 1.35, 0), aim, Color(1.0, 0.45, 0.2))
	shot_sound.play()
	if hit: hurt(armored(4.0 if driving else 8.0))

# helmet aur vest goli ka asar kam karte hain (zone ka nahi)
func armored(amount: float) -> float:
	var out := amount
	if vest > 0.0:
		out -= amount * 0.35
		vest = maxf(0.0, vest - amount * 0.9)
	if helmet > 0.0:
		out -= amount * 0.2
		helmet = maxf(0.0, helmet - amount * 0.6)
	return out

func throw_grenade() -> void:
	if menu.visible or driving or dead_time > 0.0 or grenades <= 0 or nade_wait > 0.0 or not offline(): return
	grenades -= 1
	nade_wait = 1.2
	var bomb := preload("res://scripts/grenade.gd").new()
	bomb.game = self
	var forward := Vector3(-sin(camera_yaw), 0, -cos(camera_yaw))
	bomb.position = player.position + Vector3(0, 1.5, 0) + forward * 0.4
	bomb.velocity = forward * 13.0 + Vector3(0, clampf(6.5 - camera_pitch * 6.0, 2.0, 8.0), 0)
	aim_at(camera_yaw)
	avatar.act("Punch_Cross", 0.5)
	add_child(bomb)

func explode(at: Vector3) -> void:
	var hits := 0
	for t in bots.duplicate():
		if t.down() or not t.visible: continue
		var d: float = t.position.distance_to(at)
		if d >= 8.0 or not clear_line(at - Vector3(0, 1.0, 0), t.position): continue
		t.damage(140.0 * (1.0 - d / 9.0))
		crime(t)
		hits += 1
		if hits == 1: hit_mark(t.get("dead") == true)
	var mine := player.position.distance_to(at)
	if mine < 6.0: hurt(armored(60.0 * (1.0 - mine / 6.0)))

func hurt(amount: float) -> void:
	if dead_time > 0.0: return
	health = maxf(0.0, health - amount)
	hurt_time = 6.0
	if health <= 0.0:
		if driving: leave_car()
		dead_time = 4.0
		fire_held = false
		avatar.act("Death01", 4.0)

func revive() -> void:
	health = MAX_HP
	energy = MAX_EP
	wanted = 0
	dead_time = 0.0
	avatar.busy = 0.0
	player.position = Vector3(2, 0.1, 2)
	ammo = [0, 12, 30, 6, 5]
	reserve = [0, 60, 150, 24, 20]
	helmet = 0.0
	vest = 0.0
	grenades = 3
	for bot in bots: bot.respawn()

func update_police_cars() -> void:
	var mine: bool = driving != null and driving.blink
	siren_button.visible = not menu.visible and mine
	if not mine: my_siren = false
	# WANTED hote hi voice aur khadi police cars ki siren
	if wanted > 0 and not was_wanted: voice.play()
	was_wanted = wanted > 0
	for car in cars:
		if car.police: car.set_siren(not menu.visible and ((car == driving and my_siren) or (car != driving and wanted > 0)))

func _physics_process(delta: float) -> void:
	update_police_cars()
	for bot in bots:
		bot.visible = offline()
		bot.process_mode = Node.PROCESS_MODE_INHERIT if offline() and not menu.visible else Node.PROCESS_MODE_DISABLED
	if not offline() and (gun > 0 or wanted > 0):
		set_gun(0)
		wanted = 0
	gun_button.visible = not menu.visible and offline() and driving == null
	hud.visible = not menu.visible and offline()
	message.visible = not menu.visible and dead_time > 0.0
	marker.visible = false
	if menu.visible:
		fire_held = false
		super._physics_process(delta)
		return
	if dead_time > 0.0:
		dead_time -= delta
		message.text = "AAP GIR GAYE! Dobara shuru ho raha hai..."
		player.velocity = Vector3.ZERO
		update_camera(delta)
		if dead_time <= 0.0: revive()
		return
	super._physics_process(delta)
	nade_wait -= delta
	if reload_time > 0.0:
		reload_time -= delta
		if reload_time <= 0.0:
			var take := mini(GUNS[gun][3] - ammo[gun], reserve[gun])
			ammo[gun] += take
			reserve[gun] -= take
	if fire_held and (gun == 1 or gun == 2): punch_action()
	hurt_time -= delta
	if offline() and hurt_time <= 0.0: health = minf(MAX_HP, health + 24.0 * delta)
	# online mein HP/EP server sambhalta hai; gire hue (knocked) par EP nahi chalti
	if socket == null and health > 0.0 and health < MAX_HP and energy > 0.0 and get("knocked") != true:
		var gain := minf(5.0 * delta, minf(energy, MAX_HP - health))
		health += gain
		energy -= gain
	if wanted > 0:
		wanted_time -= delta
		if wanted_time <= 0.0: wanted = 0
	if gun > 0 and not driving:
		var t := find_target()
		if t:
			marker.visible = true
			marker.position = t.position + Vector3(0, 2.5, 0)
	var info := "HP %d   EP %d" % [ceili(health), ceili(energy)]
	if gun > 0: info += "   %s  %s" % [GUNS[gun][0], "RELOAD..." if reload_time > 0.0 else str(ammo[gun])]
	if wanted > 0: info += "\nWANTED " + "★".repeat(wanted)
	hud.text = info
