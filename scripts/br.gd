extends "res://scripts/smooth.gd"
# Battle Royale (offline, bots ke saath): plane -> parachute -> loot -> safe zone -> winner
const BrBot = preload("res://scripts/br_bot.gd")
const BrMate = preload("res://scripts/br_mate.gd")
var mates := []
const Events = preload("res://scripts/events.gd")
const Pass = preload("res://scripts/pass.gd")
var ENEMIES := 29  # 30 khiladi, LOW mein 20
var island_cars: Array = []
const Rank = preload("res://scripts/rank.gd")
const AIR := 170.0
const EDGE := Island.HALF - 25.0
const FLIGHT := 70.0  # plane ko map paar karne ke second
const Sky3D = preload("res://scripts/sky_drop.gd")
# har zone: [chhota hone se pehle ruko, chhota hone ka samay, naya radius, bahar damage/second]
const ZONES := [[170.0, 120.0, 680.0, 1.0], [110.0, 100.0, 370.0, 3.0], [80.0, 75.0, 180.0, 5.0], [55.0, 50.0, 70.0, 8.0], [35.0, 40.0, 0.0, 14.0]]
const KINDS := {"pistol": ["PISTOL", Color(0.95, 0.8, 0.3)], "rifle": ["RIFLE", Color(1.0, 0.45, 0.2)], "shotgun": ["SHOTGUN", Color(0.8, 0.35, 1.0)],
	"sniper": ["SNIPER", Color(1.0, 0.25, 0.35)],
	"helmet": ["HELMET", Color(0.75, 0.9, 1.0)], "vest": ["VEST", Color(0.6, 0.75, 1.0)], "grenade": ["GRENADE", Color(0.7, 1.0, 0.3)],
	"ammo": ["GOLI", Color(0.35, 0.8, 1.0)], "medkit": ["MEDKIT", Color(0.35, 1.0, 0.5)]}
var br := false
var island: Node3D
var extras: CanvasLayer
var feed: CanvasLayer
var event_screen: CanvasLayer
static var event_shown := false  # app khulne par ek hi baar
var phase := ""  # plane, fall, ground, over
var owned := [true, false, false, false, false]
var loot: Array = []
var zone_at := Vector3.ZERO
var zone_from := Vector3.ZERO
var zone_next := Vector3.ZERO
var zone_r := 100.0
var zone_from_r := 100.0
var zone_step := 0
var zone_time := 0.0
var zone_shrinking := false
var zone_wall: MeshInstance3D
var grace := 0.0
var my_kills := 0
var alive := 0
var air := Vector3.ZERO
var plane: Node3D
var plane_from := Vector3.ZERO
var plane_to := Vector3.ZERO
var plane_t := 0.0
var chute: MeshInstance3D
var match_hud: Control
var jump_out: Button
var br_label: Label
var air_player: AudioStreamPlayer
const Weapons = preload("res://scripts/weapons.gd")
var end_screen: CanvasLayer
var kept_bots: Array = []
var kept_cars: Array = []

func _ready() -> void:
	super._ready()
	var view := get_viewport().get_visible_rect().size
	var layer: CanvasLayer = punch_button.get_parent()
	br_label = hud_label(layer, Vector2(160, 12), 14)
	br_label.hide()
	match_hud = preload("res://scripts/match_hud.gd").new()
	match_hud.game = self
	layer.add_child(match_hud)

	jump_out = Button.new()
	jump_out.text = "KOODO  ▼"
	jump_out.size = Vector2(220, 80)
	jump_out.position = Vector2(view.x / 2 - 110, view.y - 130)
	jump_out.add_theme_font_size_override("font_size", 28)
	style_button(jump_out, Color(0.9, 0.58, 0.02), Color(1.0, 0.95, 0.7), 16)
	jump_out.pressed.connect(leap)
	jump_out.hide()
	layer.add_child(jump_out)
	layer.move_child(big_map, -1)
	layer.move_child(menu, -1)
	if not event_shown:
		if is_instance_valid(login_screen): login_screen.done.connect(func(_a, _b): open_events(), CONNECT_DEFERRED)
		else: open_events.call_deferred()

# ---------- event screen ----------
func open_events() -> void:
	if br or not menu.visible or is_instance_valid(event_screen): return
	event_shown = true
	event_screen = Events.new()
	event_screen.game = self
	add_child(event_screen)

func open_luck() -> void:
	if br or not menu.visible: return
	if is_instance_valid(event_screen): event_screen.shut()
	var screen = load("res://scripts/luck.gd").new()
	screen.game = self
	event_screen = screen
	add_child(screen)

func open_store() -> void:
	if br or not menu.visible: return
	if is_instance_valid(event_screen): event_screen.shut()
	var screen = load("res://scripts/store.gd").new()
	screen.game = self
	event_screen = screen
	add_child(screen)

# bundle badlo to hero turant naye kapde pehne
func wear() -> void:
	Avatar.bundle = str(pref("pass", "bundle", ""))
	set_character(look_index)

func open_mission() -> void:
	open_pass()
	if not br and menu.visible: event_screen.go("mission", 1)

func open_vault() -> void:
	if br or not menu.visible: return
	if is_instance_valid(event_screen): event_screen.shut()
	var screen = load("res://scripts/vault.gd").new()
	screen.game = self
	event_screen = screen
	add_child(screen)

func open_pass() -> void:
	if br or not menu.visible: return
	if is_instance_valid(event_screen): event_screen.shut()
	event_screen = Pass.new()
	event_screen.game = self
	add_child(event_screen)

# ---------- match shuru / khatam ----------
func open_spot(limit: float, around := Vector3.ZERO) -> Vector3:
	if br:
		var c: Vector3 = around if around != Vector3.ZERO else Island.ORIGIN
		var edge: float = Island.HALF - 22.0
		var x := 0.0
		var z := 0.0
		for attempt in 30:
			x = clampf(c.x - Island.ORIGIN.x + randf_range(-limit, limit), -edge, edge)
			z = clampf(c.z + randf_range(-limit, limit), -edge, edge)
			if not Island.blocked(Island.ORIGIN.x + x, z) and Island.river(x, z) > 7.0: break
		return Vector3(Island.ORIGIN.x + x, Island.height(Island.ORIGIN.x + x, z) + 0.3, z)
	for attempt in 60:
		var p := around + Vector3(randf_range(-limit, limit), 0, randf_range(-limit, limit))
		p.x = clampf(p.x, -62.0, 62.0)
		p.z = clampf(p.z, -62.0, 62.0)
		if not walled(p, 1.0) and free_spot(p): return p + Vector3(0, 0.1, 0)
	return Vector3(2, 0.1, 2)

func walled(p: Vector3, margin: float) -> bool:
	for rect: Rect2 in get_meta("footprints", []):
		if rect.grow(margin).has_point(Vector2(p.x, p.z)): return true
	return false

func start_br() -> void:
	if br: return
	drop_mates()
	disconnect_online("")
	menu.hide()
	br = true
	if is_instance_valid(island): island.queue_free()
	if is_instance_valid(extras): extras.queue_free()
	island = Island.new()
	add_child(island)
	lighten(island)  # SMOOTH mode mein halka
	extras = preload("res://scripts/extras.gd").new()
	extras.game = self
	extras.island = island
	add_child(extras)
	if is_instance_valid(feed): feed.queue_free()
	feed = preload("res://scripts/feed.gd").new()
	add_child(feed)
	if not cs: add_child(preload("res://scripts/intro.gd").new())
	if driving: leave_car()
	if inside(): move_to(outside)
	if partner != "": close_talk()
	# sheher ke log, police aur traffic hata do (phone halka rahe)
	for n in npcs:
		n.visible = false
		n.process_mode = Node.PROCESS_MODE_DISABLED
	kept_bots = bots.duplicate()
	for b in kept_bots:
		b.visible = false
		b.process_mode = Node.PROCESS_MODE_DISABLED
	bots.clear()
	kept_cars = cars.duplicate()
	for car in kept_cars:
		if car.ai or car.police:
			cars.erase(car)
			car.visible = false
			car.process_mode = Node.PROCESS_MODE_DISABLED
	for rect_bubble in bubbles:
		for l in rect_bubble: l.text = ""
	wanted = 0
	health = 100.0
	dead_time = 0.0
	owned = [true, false, false, false, false]
	ammo = [0, 0, 0, 0, 0]
	reserve = [0, 0, 0, 0, 0]
	helmet = 0.0
	vest = 0.0
	grenades = 0
	medkits = 0
	healing = 0.0
	set_gun(0)
	my_kills = 0
	grace = 6.0
	zone_at = Island.ORIGIN
	zone_r = 1370.0
	zone_step = 0
	zone_time = ZONES[0][0]
	zone_shrinking = false
	zone_next = open_spot(240.0)
	zone_next.y = 0.0
	grade(true)
	if not cs: spawn_loot()
	ENEMIES = 19 if pref("settings", "low", false) else 29
	if cs: ENEMIES = 4
	for at in [[0.0, -20.0], [0.0, 48.0], [-30.0, -6.0], [30.0, 0.0], [-320.0, -40.0], [296.0, -90.0], [0.0, 280.0], [-30.0, -300.0],
			[-300.0, 260.0], [300.0, 172.0], [-190.0, -110.0], [200.0, -180.0], [-110.0, 172.0], [100.0, 182.0], [-196.0, 237.0], [200.0, -60.0],
			[-520.0, 90.0], [500.0, 20.0], [-430.0, 490.0], [270.0, 540.0], [-180.0, -490.0], [460.0, -410.0], [500.0, 240.0], [-500.0, -420.0],
			[-620.0, -750.0], [430.0, -690.0], [-750.0, -180.0], [740.0, -240.0], [-700.0, 410.0], [720.0, 460.0], [-380.0, 750.0], [480.0, 780.0]].slice(0, 16):
		if cs: break
		var car := Car.new()
		car.setup(ride_kind)
		car.position = island.ground_at(at[0], at[1]) + Vector3(0, 0.3, 0)
		add_child(car)
		car.world = self
		car.home = car.position
		cars.append(car)
		island_cars.append(car)
	for i in ENEMIES:
		var bot := BrBot.new()
		bot.game = self
		bot.home = place_spot(i)
		add_child(bot)
		bot.process_mode = Node.PROCESS_MODE_DISABLED
		bots.append(bot)
	alive = ENEMIES + 1
	make_zone_wall()
	make_plane()
	var z := randf_range(-450.0, 450.0)
	plane_from = Island.ORIGIN + Vector3(-860, AIR, z)
	plane_to = Island.ORIGIN + Vector3(860, AIR, -z)
	plane_t = 0.0
	air = plane_from
	phase = "plane"
	player.position = air
	camera_ready = false
	camera_yaw = -PI / 2
	camera_pitch = 0.55
	if cs: start_cs()

func drop_mates() -> void:
	for m in mates: m.queue_free()
	mates.clear()

# zameen par utarte hi do saathi saath aa jaate hain
func call_mates() -> void:
	var count := 3 if cs else team_size()
	if not mates.is_empty() or count <= 0: return
	var team: Array = Array(pref("br", "team", ["Sheru", "Rocky"])).duplicate()
	for spare in ["Sheru", "Rocky", "Vicky"]:
		if team.size() < 3 and not spare in team: team.append(spare)
	for i in count:
		var mate := BrMate.new()
		mate.game = self
		mate.slot = i
		mate.tag = team[i]
		mate.home = player.position + Vector3(2.0 if i == 0 else -2.0, 0.5, 1.5)
		add_child(mate)
		mates.append(mate)
	message.text = "Squad aa gaya: " + ", ".join(team.slice(0, mates.size()))
	flash = 2.5

func end_br() -> void:
	cs_id += 1
	drop_mates()
	if driving in island_cars: leave_car()
	for car in island_cars:
		cars.erase(car)
		car.queue_free()
	island_cars.clear()
	get_viewport().scaling_3d_scale = 1.0
	if is_instance_valid(island): island.queue_free()
	if is_instance_valid(extras): extras.queue_free()
	if is_instance_valid(feed): feed.queue_free()
	if not br: return
	grade(false)
	air_sound("")
	avatar.rotation.x = 0.0
	if driving: leave_car()
	br = false
	phase = ""
	for b in bots: b.queue_free()
	bots.clear()
	bots.append_array(kept_bots)
	for b in bots: b.respawn()
	cars.clear()
	cars.append_array(kept_cars)
	for car in cars:
		car.visible = true
		car.process_mode = Node.PROCESS_MODE_INHERIT
		car.position = car.home
		car.rotation.y = car.home_turn
		car.speed = 0.0
	for n in npcs:
		n.visible = true
		n.process_mode = Node.PROCESS_MODE_INHERIT
	for item in loot: item.node.queue_free()
	loot.clear()
	if is_instance_valid(plane) and plane.has_meta("jumpers") and is_instance_valid(plane.get_meta("jumpers")): plane.get_meta("jumpers").queue_free()
	for node in [zone_wall, plane, chute, end_screen]:
		if is_instance_valid(node): node.queue_free()
	zone_wall = null
	plane = null
	chute = null
	end_screen = null
	owned = [true, true, true, true, true]
	health = 100.0
	ammo = [0, 12, 30, 6, 5]
	reserve = [0, 60, 150, 24, 20]
	helmet = 0.0
	vest = 0.0
	grenades = 3
	medkits = 3
	set_gun(0)
	avatar.busy = 0.0
	player.show()
	player.position = Vector3(2, 0.1, 2)
	player.velocity = Vector3.ZERO
	br_label.hide()
	jump_out.hide()
	radar.hide()
	health_bar.hide()
	ammo_label.hide()
	armor_label.hide()
	cross.hide()
	if emote_button: emote_button.hide()
	camera_ready = false

# BR mein gehre rang aur door tak halki dhund
func grade(on: bool) -> void:
	var env: Environment = get_meta("world_environment").environment
	env.tonemap_exposure = 1.0
	env.adjustment_saturation = 1.16 if on else 1.08
	env.fog_aerial_perspective = 0.35 if on else 0.0
	camera.far = 2400.0 if on else 4000.0
	if on: env.fog_density = 0.0009
	else: apply_quality()

# kisi mashhoor jagah ke aas-paas khaali jagah
func place_spot(index: int) -> Vector3:
	var place: Array = Island.PLACES[index % Island.PLACES.size()]
	return open_spot(32.0, Island.ORIGIN + Vector3(place[1], 0, place[2]))

# ---------- cheezein ----------
func spawn_loot() -> void:
	var list := []
	for i in 130: list.append_array(["pistol", "ammo"])
	for i in 105: list.append_array(["rifle", "medkit", "ammo"])
	for i in 75: list.append("shotgun")
	for i in 45: list.append("sniper")
	for i in 80: list.append_array(["helmet", "vest", "grenade"])
	list.shuffle()
	var number := 0
	for kind: String in list:
		var node := Weapons.pickup(kind, KINDS[kind][1])
		node.rotation.y = randf() * TAU
		var tag := Label3D.new()
		tag.text = KINDS[kind][0]
		tag.position.y = 0.55
		tag.font_size = 48
		tag.pixel_size = 0.005
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.visibility_range_end = 18.0
		node.add_child(tag)
		tag.modulate = KINDS[kind][1]
		add_child(node)
		var pos := place_spot(number) if number % 4 else open_spot(890.0)
		number += 1
		if number <= Island.TOWERS.size() * 2:  # machan ke upar achha saaman
			var t: Array = Island.TOWERS[(number - 1) / 2]
			pos = island.ground_at(t[0] + (0.8 if number % 2 else -0.8), t[1]) + Vector3(0, 4.4, 0)
		node.position = pos + Vector3(0, 0.25, 0)
		loot.append({"kind": kind, "pos": pos, "node": node})

func pick_up() -> void:
	for item in loot.duplicate():
		if Vector2(item.pos.x - player.position.x, item.pos.z - player.position.z).length() > 1.4 or absf(player.position.y - item.pos.y) > 2.0: continue
		var kind: String = item.kind
		var text := ""
		var guns := ["pistol", "rifle", "shotgun", "sniper"]
		if kind in guns:
			var index := guns.find(kind) + 1
			var fresh: bool = not owned[index]
			owned[index] = true
			if fresh: ammo[index] = GUNS[index][3]
			reserve[index] += GUNS[index][3] * 2
			if gun == 0: set_gun(index)
			text = "%s mili!" % KINDS[kind][0]
		elif kind == "ammo":
			if owned.count(true) == 1: continue  # bina bandook goli bekaar, padi rehne do
			for i in [1, 2, 3, 4]:
				if owned[i]: reserve[i] += GUNS[i][3]
			if gun > 0 and ammo[gun] == 0: start_reload()
			text = "Goli mili!"
		elif kind == "helmet":
			if helmet >= 99.0: continue
			helmet = 100.0
			text = "Helmet pehna!"
		elif kind == "vest":
			if vest >= 99.0: continue
			vest = 100.0
			text = "Vest pehni!"
		elif kind == "grenade":
			if grenades >= 4: continue
			grenades += 1
			text = "Grenade mila!"
		else:
			if medkits >= 5: continue
			medkits += 1
			text = "Medkit mila!"
		Sfx.play(self, "pickup")
		message.text = text
		flash = 1.5
		item.node.queue_free()
		loot.erase(item)

func set_gun(index: int) -> void:
	if br and index > 0 and not owned[index]:
		message.text = "Pehle yeh hathiyar dhoondo"
		flash = 1.5
		return
	super.set_gun(index)

func next_gun() -> void:
	if not br:
		super.next_gun()
		return
	var index := gun
	for i in GUNS.size():
		index = (index + 1) % GUNS.size()
		if owned[index]: break
	set_gun(index)

# ---------- plane aur parachute ----------
func make_plane() -> void:
	plane = Sky3D.plane()
	add_child(plane)
	var jumpers := Sky3D.new()
	jumpers.game = self
	plane.set_meta("jumpers", jumpers)
	add_child(jumpers)
	var way := plane_to - plane_from
	plane.position = Vector3(-70, AIR, 0)
	plane.rotation.y = atan2(-way.z, way.x)
	var dome := SphereMesh.new()
	dome.radius = 1.5
	dome.height = 1.4
	dome.is_hemisphere = true
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(str(pref("pass", "chute", "e0455a")))
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	chute = MeshInstance3D.new()
	chute.mesh = dome
	chute.material_override = cloth
	chute.visible = false
	add_child(chute)

func make_zone_wall() -> void:
	var tube := CylinderMesh.new()
	tube.top_radius = 1.0
	tube.bottom_radius = 1.0
	tube.height = 160.0
	tube.radial_segments = 96
	tube.cap_top = false
	tube.cap_bottom = false
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.2, 0.55, 1.0, 0.22)
	zone_wall = MeshInstance3D.new()
	zone_wall.mesh = tube
	zone_wall.material_override = m
	zone_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(zone_wall)

func leap() -> void:
	if phase != "plane": return
	phase = "fall"
	air.x = clampf(air.x, Island.ORIGIN.x - EDGE, Island.ORIGIN.x + EDGE)
	air.z = clampf(air.z, -EDGE, EDGE)
	jump_out.hide()

func land() -> void:
	phase = "ground"
	avatar.rotation.x = 0.0
	air_sound("")
	grace = 12.0
	chute.visible = false
	var spot := Vector3(air.x, Island.height(air.x, air.z) + 0.3, air.z)
	player.position = spot
	player.velocity = Vector3.ZERO
	camera_ready = false
	camera_pitch = 0.25
	for bot in bots:
		if bot.position.distance_to(spot) < 20.0:
			var away := open_spot(890.0)
			for i in 10:
				if away.distance_to(spot) >= 25.0: break
				away = open_spot(890.0)
			bot.position = away
		bot.process_mode = Node.PROCESS_MODE_INHERIT
	message.text = "Hathiyar dhoondo! Zone ke andar raho"
	flash = 3.0

func air_sound(id: String) -> void:
	if not is_instance_valid(air_player):
		air_player = AudioStreamPlayer.new()
		add_child(air_player)
	if id == "":
		air_player.stop()
		return
	var sound := Sfx.get_sound(id)
	if air_player.stream != sound or not air_player.playing:
		air_player.stream = sound
		air_player.volume_db = -12.0
		air_player.play()

func fly(delta: float) -> void:
	air_sound("plane" if phase == "plane" else "wind")
	# khuli chhatri tak pet ke bal udo
	var diving: bool = phase == "fall" and air.y - Island.height(air.x, air.z) >= 30.0
	avatar.rotation.x = lerp_angle(avatar.rotation.x, -1.25 if diving else 0.0, minf(1.0, delta * 4.0))
	if phase == "fall": avatar.rotation.y = camera_yaw
	if phase == "plane":
		plane_t += delta / FLIGHT
		air = plane_from.lerp(plane_to, plane_t)
		if plane_t > 0.85: leap()
	else:
		var move := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down") + stick
		move = move.limit_length(1.0)
		var open: bool = air.y - Island.height(air.x, air.z) < 30.0
		var dir := Vector3(cos(camera_yaw), 0, -sin(camera_yaw)) * move.x + Vector3(sin(camera_yaw), 0, cos(camera_yaw)) * move.y
		air += dir * (14.0 if open else 45.0) * delta
		air.y -= (9.0 if open else 34.0) * delta
		air.x = clampf(air.x, Island.ORIGIN.x - EDGE, Island.ORIGIN.x + EDGE)
		air.z = clampf(air.z, -EDGE, EDGE)
		chute.visible = open
		chute.position = air + Vector3(0, 3.8, 0)
		if air.y <= Island.height(air.x, air.z) + 0.3: land()

# ---------- zone ----------
func zone_damage() -> float:
	return ZONES[mini(zone_step, ZONES.size() - 1)][3]

func run_zone(delta: float) -> void:
	if zone_step < ZONES.size():
		zone_time -= delta
		var z: Array = ZONES[zone_step]
		if zone_shrinking:
			var k := clampf(1.0 - zone_time / z[1], 0.0, 1.0)
			zone_at = zone_from.lerp(zone_next, k)
			zone_r = lerpf(zone_from_r, z[2], k)
			if zone_time <= 0.0:
				zone_shrinking = false
				zone_step += 1
				if zone_step < ZONES.size():
					zone_time = ZONES[zone_step][0]
					# naya gola purane ke andar hi
					zone_next = zone_at
					var room: float = maxf(0.0, zone_r - ZONES[zone_step][2]) * 0.6
					for i in 20:
						var p := open_spot(room, zone_at)
						if Vector2(p.x - zone_at.x, p.z - zone_at.z).length() <= room:
							zone_next = Vector3(p.x, 0, p.z)
							break
		elif zone_time <= 0.0:
			zone_shrinking = true
			zone_time = z[1]
			zone_from = zone_at
			zone_from_r = zone_r
			message.text = "Zone chhota ho raha hai!"
			flash = 2.5
	zone_wall.position = Vector3(zone_at.x, 60.0, zone_at.z)
	zone_wall.scale = Vector3(maxf(zone_r, 0.2), 1.0, maxf(zone_r, 0.2))

# ---------- ladai ----------
func br_shot(bot: Node3D, target: Node3D, dist: float) -> void:
	if phase != "ground": return
	var mine := target == player
	bot.body.act("Pistol_Shoot", 0.2)
	var chance: float = clampf(0.7 - dist / 45.0, 0.15, 0.6) * bot.skill
	if mine and avatar.crouching: chance *= 0.55
	var success := randf() < chance
	var aim := target.position + Vector3(0, 1.1, 0)
	if not success: aim += Vector3(randf_range(-1.5, 1.5), randf_range(-0.3, 0.8), randf_range(-1.5, 1.5))
	if bot.position.distance_to(player.position) < 40.0:
		tracer(bot.position + Vector3(0, 1.35, 0), aim, Color(1.0, 0.45, 0.2))
		if bot.position.distance_to(player.position) < 25.0:
			shot_sound.play()
			var fire := OmniLight3D.new()  # muzzle flash
			fire.light_color = Color(1.0, 0.65, 0.2)
			fire.light_energy = 3.0
			fire.omni_range = 4.0
			fire.position = bot.position + Vector3(0, 1.35, 0) + (aim - bot.position).normalized() * 0.6
			add_child(fire)
			get_tree().create_timer(0.06).timeout.connect(fire.queue_free)
	if not success: return
	var power := 0.6 if bot.rifle else 1.0  # burst hai, har goli halki
	if mine:
		hurt(armored((3.0 if driving else 6.0) * power))
		if is_instance_valid(extras): extras.hit_from(bot.position)
	else:
		target.last_hit_by = bot.tag
		target.hit(8.0 * power, false)

func br_killed(bot: Node3D, by_player: bool) -> void:
	alive -= 1
	var killer: String = "AAP" if by_player else (bot.last_hit_by if bot.last_hit_by != "" else "ZONE")
	if is_instance_valid(feed): feed.push(killer, bot.tag, by_player)
	if by_player:
		my_kills += 1
		message.text = "KILL! (%d)" % my_kills
		flash = 1.5
	if alive <= 1 and phase != "over":
		if cs: end_round(true)
		else: finish_br(true)

func hurt(amount: float) -> void:
	if br:
		if phase != "ground": return
		if pref("control", "vibrate", true): Input.vibrate_handheld(60)
		if health - amount <= 0.0:
			health = 0.0
			if cs: end_round(false)
			else: finish_br(false)
			return
	super.hurt(amount)

func crime(target: Node3D) -> void:
	if not br: super.crime(target)

func finish_br(won: bool) -> void:
	phase = "over"
	fire_held = false
	run_lock = false
	if driving: leave_car()
	for b in bots + mates: b.process_mode = Node.PROCESS_MODE_DISABLED
	message.visible = false
	if not won: avatar.act("Death01", 60.0)
	var prize := my_kills * 100 + (1000 if won else 0)
	reward_br(prize)
	preload("res://scripts/locker.gd").record(self, won, my_kills)
	Events.add(self, "play", 1)
	Events.add(self, "kill", my_kills)
	Events.add(self, "win", 1 if won else 0)
	var got_badges := Pass.match_done(self, my_kills, won)
	var points := int(pref("stats", "points", 0))
	var change := Rank.gain(points, 1 if won else alive + 1, my_kills)
	points = maxi(0, points + change)
	keep("stats", "points", points)
	end_screen = CanvasLayer.new()
	end_screen.layer = 30
	add_child(end_screen)
	var view := get_viewport().get_visible_rect().size
	var back := ColorRect.new()
	back.color = Color(0.02, 0.035, 0.075, 0.82)
	back.size = view
	end_screen.add_child(back)
	if won: back.add_child(preload("res://scripts/art.gd").new())
	for item in [["DHAMAKA JEET!" if won else "AAP HAAR GAYE", 52, GOLD if won else Color(1, 0.4, 0.4), 0.12],
			["Rank  #%d / %d" % [1 if won else alive + 1, ENEMIES + 1], 28, Color.WHITE, 0.32],
			["Kills: %d     Inaam: ₹%d     Badge: +%d" % [my_kills, prize, got_badges], 22, Color(0.55, 1.0, 0.65), 0.43]]:
		var l := hud_label(back, Vector2(0, view.y * item[3]), item[1])
		l.z_index = 1
		l.text = item[0]
		l.modulate = item[2]
		l.size = Vector2(view.x, item[1] + 20)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var rank_line := hud_label(back, Vector2(0, view.y * 0.5), 22)
	rank_line.text = "BR RANKED:  %s   %d  (%+d)" % [Rank.tier(points)[1], points, change]
	rank_line.modulate = Color(Rank.tier(points)[2])
	rank_line.size = Vector2(view.x, 30)
	rank_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var again := card(back, "DOBARA KHELO  ▶", Vector2(320, 70), Color(0.9, 0.58, 0.02), 24)
	again.position = Vector2(view.x / 2 - 160, view.y * 0.57)
	again.pressed.connect(func():
		end_br()
		start_br())
	var home := card(back, "LOBBY", Vector2(320, 58), NAVY, 20)
	home.position = Vector2(view.x / 2 - 160, view.y * 0.75)
	home.pressed.connect(func(): disconnect_online(""))

func reward_br(prize: int) -> void:
	if prize <= 0: return
	cash += prize
	keep("game", "cash", cash)

# ---------- Clash Squad: 4 vs 4, pehle 4 round ----------
var wins := 0
var losses := 0
var cs_id := 0  # match chhodne par purana timer bekaar
var arena := Vector3.ZERO

func start_cs() -> void:
	if is_instance_valid(extras):
		extras.queue_free()
		extras = null
	if is_instance_valid(plane): plane.queue_free()
	if is_instance_valid(chute): chute.visible = false
	wins = 0
	losses = 0
	arena = place_spot(0)
	arena.y = 0.0
	new_round()

func new_round() -> void:
	drop_mates()
	for b in bots: b.queue_free()
	bots.clear()
	phase = "ground"
	jump_out.hide()
	avatar.rotation.x = 0.0
	avatar.busy = 0.0
	player.show()
	player.position = open_spot(5.0, arena + Vector3(-18, 0, 0))
	player.velocity = Vector3.ZERO
	camera_ready = false
	camera_pitch = 0.25
	camera_yaw = -PI / 2
	health = 100.0
	owned = [true, true, true, false, false]
	ammo = [0, 12, 30, 0, 0]
	reserve = [0, 60, 150, 0, 0]
	grenades = 2
	medkits = 1
	set_gun(2)
	grace = 4.0
	zone_at = arena
	zone_next = arena
	zone_r = 45.0
	zone_step = ZONES.size()
	zone_shrinking = false
	for i in 4:
		var bot := BrBot.new()
		bot.game = self
		bot.home = open_spot(6.0, arena + Vector3(20, 0, 0))
		add_child(bot)
		bot.arm()
		bots.append(bot)
	alive = 5
	message.text = "ROUND %d" % (wins + losses + 1)
	flash = 2.5

func end_round(won: bool) -> void:
	phase = "over"
	fire_held = false
	run_lock = false
	for b in bots + mates: b.process_mode = Node.PROCESS_MODE_DISABLED
	if won: wins += 1
	else:
		losses += 1
		avatar.act("Death01", 3.0)
	if wins >= 4 or losses >= 4:
		finish_cs()
		return
	message.text = "ROUND JEETA!" if won else "ROUND HAARA"
	message.visible = true
	var id := cs_id
	get_tree().create_timer(3.0, false).timeout.connect(func():
		if br and cs and id == cs_id: new_round())

func finish_cs() -> void:
	var won := wins > losses
	message.visible = false
	var prize := 800 if won else 200
	reward_br(prize)
	Events.add(self, "play", 1)
	Events.add(self, "win", 1 if won else 0)
	end_screen = CanvasLayer.new()
	end_screen.layer = 30
	add_child(end_screen)
	var view := get_viewport().get_visible_rect().size
	var back := ColorRect.new()
	back.color = Color(0.02, 0.035, 0.075, 0.85)
	back.size = view
	end_screen.add_child(back)
	var l := hud_label(back, Vector2(0, view.y * 0.2), 40)
	l.text = "%s   %d - %d\nInaam: ₹%d" % ["SQUAD JEETA!" if won else "SQUAD HAARA", wins, losses, prize]
	l.size = Vector2(view.x, 130)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var again := card(back, "DOBARA KHELO  ▶", Vector2(320, 70), Color(0.9, 0.58, 0.02), 24)
	again.position = Vector2(view.x / 2 - 160, view.y * 0.57)
	again.pressed.connect(func():
		end_br()
		start_br())
	var home := card(back, "LOBBY", Vector2(320, 58), NAVY, 20)
	home.position = Vector2(view.x / 2 - 160, view.y * 0.75)
	home.pressed.connect(func(): disconnect_online(""))

# ---------- battle ke dauran khuli duniya band ----------
func lobby_changed() -> void:
	if menu.visible and br: end_br()
	super.lobby_changed()
	var title := str(pref("pass", "title", ""))
	if menu.visible and title != "": level_label.text += "  •  " + title

func liven(delta: float) -> void:
	if not br: super.liven(delta)

func chatter(delta: float) -> void:
	if not br: super.chatter(delta)

func move_priya(delta: float) -> void:
	if not br: super.move_priya(delta)

func can_talk() -> bool:
	return not br and super.can_talk()

func door_near() -> int:
	return -1 if br else super.door_near()

func update_mission() -> void:
	if not br: super.update_mission()

func update_camera(delta: float) -> void:
	if br and not menu.visible and (phase == "plane" or phase == "fall"):
		var head := air + Vector3(0, 1.5, 0)
		var far := 16.0 if phase == "plane" else 8.0
		var out := Vector3(sin(camera_yaw) * cos(camera_pitch), sin(camera_pitch), cos(camera_yaw) * cos(camera_pitch))
		camera.fov = 66.0
		camera.position = head + out * far
		camera.look_at(head)
		return
	super.update_camera(delta)

func _physics_process(delta: float) -> void:
	if br and phase == "over":
		for b in [punch_button, jump_button, run_button, sit_button, scope_button, reload_button, med_button, car_button, nade_button, door_button, lift_button]: b.visible = false
		for s in slots: s.button.visible = false
		health_bar.visible = false
		armor_label.visible = false
		ammo_label.visible = false
		cross.visible = false
		radar.visible = false
		br_label.visible = false
		jump_out.visible = false
		if pad: pad.visible = false
		joystick_knob.visible = false
		if emote_button: emote_button.visible = false
		return
	super._physics_process(delta)
	for b in [punch_button, jump_button, run_button, sit_button, scope_button, reload_button, med_button, car_button, nade_button]: b.modulate.a = hud_alpha
	if not br or menu.visible: return
	# island ke bahar paani mein girne se roko
	if phase == "ground":
		var who: Node3D = player
		if driving: who = driving
		who.position.x = clampf(who.position.x, Island.ORIGIN.x - Island.HALF - 45.0, Island.ORIGIN.x + Island.HALF + 45.0)
		who.position.z = clampf(who.position.z, -Island.HALF - 45.0, Island.HALF + 45.0)
	mission_label.visible = false
	cash_label.visible = false
	beacon.visible = false
	call_button.visible = false
	hurt_time = 10.0  # apne aap health nahi bharti, medkit lagao
	grace = maxf(0.0, grace - delta)
	for i in [1, 2, 3, 4]:
		slots[i].button.modulate.a = 1.0 if owned[i] else 0.3
	var flying: bool = phase == "plane" or phase == "fall"
	if flying:
		fly(delta)
		if phase != "ground":
			player.position = air
			player.velocity = Vector3.ZERO
			player.visible = phase == "fall"
			for b in [punch_button, jump_button, run_button, sit_button, scope_button, reload_button, med_button, car_button, door_button, lift_button, nade_button]: b.visible = false
			for s in slots: s.button.visible = false
			health_bar.visible = false
			hud.visible = false
			if emote_button: emote_button.visible = false
			if phase == "plane":
				if pad: pad.visible = false
				joystick_knob.visible = false
	elif not driving:
		player.visible = true
	if is_instance_valid(plane):
		if phase != "plane": plane_t += delta / FLIGHT
		plane.position = plane_from.lerp(plane_to, plane_t)
		plane.visible = plane_t < 1.1
	jump_out.visible = phase == "plane"
	run_zone(delta)
	# upar se map saaf dikhe, zameen par door halki dhund
	get_meta("world_environment").environment.fog_density = 0.00025 if flying and phase != "ground" else 0.0009
	if phase == "ground":
		call_mates()
		pick_up()
		var gap := Vector2(player.position.x - zone_at.x, player.position.z - zone_at.z).length()
		if gap > zone_r:
			hurt(zone_damage() * delta)
			if flash <= 0.0:
				message.text = "Zone ke BAHAR ho! Andar bhaago"
				flash = 0.5
	message.visible = flash > 0.0
	br_label.visible = true
	var clock_text := "%d:%02d" % [int(maxf(0.0, zone_time)) / 60, int(maxf(0.0, zone_time)) % 60]
	var alt_m := maxi(0, roundi(air.y - Island.height(air.x, air.z))) if flying else 0
	br_label.text = "CLASH SQUAD\nAAP %d  -  %d DUSHMAN\nBache dushman: %d" % [wins, losses, alive - 1] if cs else ("BR RANKED %s\nZINDA %d/%d    ALT %dm\n%s" % [Rank.tier(int(pref("stats", "points", 0)))[1], alive, ENEMIES + 1, alt_m, "PARACHUTE KHULA" if alt_m < 30 and phase == "fall" else ("DIVING" if phase == "fall" else "PLANE MEIN")] if flying else "BR RANKED %s\nZINDA %d/%d    KILLS %d\n%s %s" % [Rank.tier(int(pref("stats", "points", 0)))[1], alive, ENEMIES + 1, my_kills, "Zone chhota ho raha" if zone_shrinking else "Zone", clock_text if zone_step < ZONES.size() else ""])
