extends "res://scripts/smooth.gd"
# Battle Royale (offline, bots ke saath): plane -> parachute -> loot -> safe zone -> winner
const BrBot = preload("res://scripts/br_bot.gd")
const BrMate = preload("res://scripts/br_mate.gd")
var mates := []
const Events = preload("res://scripts/events.gd")
const Pass = preload("res://scripts/pass.gd")
var ENEMIES := 29  # 30 khiladi, LOW mein 20
var island_cars: Array = []
const AIR := 240.0
const Para = preload("res://scripts/para.gd")
const AirDrop = preload("res://scripts/airdrop.gd")
var opened := false
var drop_spots: Array = []
var wings: Array = []
var air_label: Label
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
var chute: Node3D
var skyboard: Node3D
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
	br_label = hud_label(layer, Vector2(182, 10), 14)  # compass se upar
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
	air_label = hud_label(layer, Vector2(view.x - 180, view.y * 0.42), 18)
	air_label.hide()
	layer.move_child(big_map, -1)
	layer.move_child(menu, -1)
	if is_instance_valid(login_screen): login_screen.done.connect(func(_a, _b):
		open_home()
		if not event_shown: open_events(), CONNECT_DEFERRED)
	else:
		open_home.call_deferred()
		if not event_shown: (func(): open_events.call_deferred()).call_deferred()  # tutorial ke baad

# ---------- event screen ----------
# ---------- gire hue: saathi uthaye ----------
var knocked := false
var down_left := 0.0
var help_time := 0.0

func mate_alive() -> bool:
	return mates.any(func(m): return not m.dead)

# sabse paas wala khada saathi (wahi uthayega)
func helper() -> Node3D:
	var best: Node3D = null
	for m in mates:
		if not m.dead and (best == null or m.position.distance_to(player.position) < best.position.distance_to(player.position)): best = m
	return best

func knock_down() -> void:
	if driving: leave_car()
	knocked = true
	down_left = 30.0
	help_time = 0.0
	health = 1.0
	healing = 0.0
	fire_held = false
	run_lock = false
	running = false
	scoped = false
	avatar.act("Death01", 45.0)

func get_up() -> void:
	knocked = false
	health = 60.0
	avatar.busy = 0.0
	message.text = "Saathi ne utha liya!"
	flash = 2.0

func run_knocked(delta: float) -> void:
	down_left -= delta
	var mate := helper()
	var near := mate != null and mate.position.distance_to(player.position) < 2.5
	help_time = help_time + delta if near else 0.0
	message.text = "Saathi utha raha hai %d%%" % int(help_time / 4.0 * 100.0) if near else "AAP GIR GAYE! Saathi aa raha hai (%d)" % ceili(down_left)
	flash = 0.2
	if help_time >= 4.0: get_up()
	elif down_left <= 0.0 or mate == null:
		knocked = false
		health = 0.0
		finish_br(false)

func gait_speed(push: float, big: bool) -> float:
	if knocked: return 0.0
	if swimming(): return 2.2 if running else 1.5
	return super.gait_speed(push, big)

func jump_action() -> void:
	if not knocked and not swimming(): super.jump_action()

func toggle_car() -> void:
	if not knocked: super.toggle_car()

func use_medkit() -> void:
	if not knocked: super.use_medkit()

# ---------- tairna (paani y = -0.45 par hai) ----------
func swimming() -> bool:
	return br and phase == "ground" and not driving and player.position.y < -1.0

# ---------- online battle royale ----------
var obr := false
var obr_total := 0
var obr_seed := 0
var plane_z := 0.0
var wait_screen: CanvasLayer
var wait_label: Label
var heal_was := 0.0

# online BR mein bandook, medkit, HUD sab offline jaisa; sirf damage server deta hai
func offline() -> bool:
	return socket == null or obr

func room_code() -> String:
	return "BR-" + str(pref("online", "room", "")).strip_edges() if mode == "obr" else super.room_code()

func net(m: Dictionary) -> void:
	if socket and socket.get_ready_state() == WebSocketPeer.STATE_OPEN: socket.send_text(JSON.stringify(m))

func show_wait() -> void:
	if is_instance_valid(wait_screen): return
	wait_screen = CanvasLayer.new()
	wait_screen.layer = 40
	add_child(wait_screen)
	var view := get_viewport().get_visible_rect().size
	var back := ColorRect.new()
	back.color = Color(0.02, 0.035, 0.075, 0.96)
	back.size = view
	wait_screen.add_child(back)
	wait_label = hud_label(back, Vector2(0, view.y * 0.22), 24)
	wait_label.size = Vector2(view.x, 90)
	wait_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var go := card(back, "MATCH SHURU  ▶", Vector2(320, 70), Color(0.9, 0.58, 0.02), 24)
	go.position = Vector2(view.x / 2 - 160, view.y * 0.52)
	go.pressed.connect(func(): net({"t": "start"}))
	var out := card(back, "WAPAS", Vector2(320, 58), NAVY, 20)
	out.position = Vector2(view.x / 2 - 160, view.y * 0.72)
	out.pressed.connect(func(): disconnect_online(""))

func close_wait() -> void:
	if is_instance_valid(wait_screen): wait_screen.queue_free()

func disconnect_online(reason: String) -> void:
	close_wait()
	super.disconnect_online(reason)

func reconnect() -> void:
	if mode == "obr" and obr: disconnect_online("Connection toot gaya, match khatam")
	else: super.reconnect()

func begin_online(m: Dictionary) -> void:
	close_wait()
	menu.hide()
	cs = false
	obr = true
	obr_total = int(m.n)
	obr_seed = int(m.seed)
	plane_z = float(m.z)
	start_br()

func handle(m) -> void:
	if typeof(m) != TYPE_DICTIONARY: return
	var kind: String = m.get("t", "")
	if kind == "score":
		var head: String = ("TEAM %s JEETI!   " % m.win) if m.win != "" else ""
		message.text = head + "A  %d  |  B  %d" % [int(m.a), int(m.b)]
		message.visible = true
		flash = 5.0
		return
	if mode != "obr":
		super.handle(m)
		return
	match kind:
		"welcome":
			my_id = int(m.id)
			retries = 0
			server_voice = m.get("voice", false) == true
			status.text = ""
			show_wait()
		"lobby":
			if is_instance_valid(wait_label): wait_label.text = "Room %s\nKhiladi: %d / 16   (kam se kam 2)" % [str(pref("online", "room", "")), int(m.n)]
		"start": begin_online(m)
		"teamwin":
			if is_instance_valid(end_screen):
				var won_label := hud_label(end_screen.get_child(0), Vector2(30, 16), 30)
				won_label.text = "AAPKI TEAM JEET GAYI!"
				won_label.modulate = GOLD
		"oneside":
			if is_instance_valid(wait_label): wait_label.text = "Kam se kam 2 alag team chahiye (-A, -B)"
		"boom":
			var bomb := preload("res://scripts/grenade.gd").new()
			bomb.game = self
			bomb.remote = true
			bomb.fuse = 0.0
			bomb.position = Vector3(m.x, m.y, m.z)
			add_child(bomb)
		"started": disconnect_online("Is room mein match chal chuka hai. Naya room code daalo.")
		"full": disconnect_online("Room full hai (16). Dusra code daalo.")
		"zone":
			zone_step = int(m.step)
			zone_time = float(m.left)
			zone_shrinking = m.shrinking
			zone_at = Vector3(m.x, 0, m.z)
			zone_r = float(m.r)
		"hp": online_hp(m)
		"taken": online_taken(int(m.i), int(m.id) == my_id)
		"win":
			if br and phase != "over":
				alive = 1
				finish_br(true)
		"left":
			if br and obr:
				alive = int(m.alive)
			super.handle(m)
		_: super.handle(m)

func online_hp(m: Dictionary) -> void:
	if not br or not obr or phase == "over": return
	var id := int(m.id)
	var by := int(m.by)
	var dead: bool = m.dead
	if dead:
		alive = int(m.alive)
		var who: String = others[id].name if others.has(id) else "AAP"
		var killer: String = "AAP" if by == my_id else (others[by].name if others.has(by) else "ZONE")
		if is_instance_valid(feed): feed.push(killer, who, by == my_id)
		if by == my_id and id != my_id: my_kills += 1
	if id == my_id:
		if float(m.hp) < health:
			if pref("control", "vibrate", true): Input.vibrate_handheld(60)
			if others.has(by) and is_instance_valid(extras): extras.hit_from(others[by].node.position)
		health = float(m.hp)
		if m.has("ep"): energy = float(m.ep)
		if dead:
			finish_br(false)
	else:
		if by == my_id: hit_mark(dead)
		if dead and others.has(id):
			others[id]["out"] = true
			others[id].node.hide()

# online mein nishana: saamne wala asli khiladi
func punch_action() -> void:
	if swimming() or knocked: return
	if not obr:
		super.punch_action()
		return
	if menu.visible or driving or phase != "ground" or punch_wait > 0.0 or reload_time > 0.0: return
	if gun > 0 and ammo[gun] <= 0:
		start_reload()
		return
	punch_wait = GUNS[gun][2]
	var forward := Vector3(-sin(camera_yaw), 0, -cos(camera_yaw))
	var best := 0
	var near := float(GUNS[gun][5]) + 0.5
	for id in others:
		var node: Node3D = others[id].node
		var d: Vector3 = node.position - player.position
		var flat := Vector3(d.x, 0, d.z).normalized()
		if node.visible and d.length() < near and forward.dot(flat) > 0.93 and clear_line(player.position, node.position):
			best = id
			near = d.length()
	var from := player.position + Vector3(0, 1.35, 0)
	var end := from + forward * float(GUNS[gun][5])
	var head := false
	if best != 0:
		var target: Node3D = others[best].node
		end = target.position + Vector3(0, 1.2, 0)
		var cam := get_viewport().get_camera_3d()
		var middle := get_viewport().get_visible_rect().size / 2.0
		var skull: Vector3 = target.position + Vector3(0, 1.65, 0)
		head = gun > 0 and (skull - cam.project_ray_origin(middle)).cross(cam.project_ray_normal(middle)).length() < 0.3
	aim_at(camera_yaw)
	if gun > 0:
		ammo[gun] -= 1
		avatar.kick()
		tracer(avatar.muzzle_point(from), end, preload("res://scripts/rank.gd").skin(self))
		shot_sound.stream = Sfx.get_sound(GUNS[gun][0])
		shot_sound.play()
		if ammo[gun] == 0: start_reload()
	else:
		avatar.act("Punch_Jab", 0.55)
	if best != 0: net({"t": "hit", "id": best, "g": gun, "head": head})

func throw_grenade() -> void:
	if not knocked and not swimming(): super.throw_grenade()

func explode(at: Vector3) -> void:
	super.explode(at)
	if obr: net({"t": "nade", "x": at.x, "y": at.y, "z": at.z})

func online_taken(index: int, mine: bool) -> void:
	for item in loot.duplicate():
		if item.id != index: continue
		if mine: apply_loot(item)
		item.node.queue_free()
		loot.erase(item)

func open_home() -> void:
	if br or not menu.visible or has_node("Home"): return
	var home = preload("res://scripts/home_screen.gd").new()
	home.name = "Home"
	home.game = self
	add_child(home)

func open_events() -> void:
	if br or not menu.visible or is_instance_valid(event_screen): return
	for c in get_children():  # naye player: pehle tutorial, uske band hone par Event
		if c.get_script() == preload("res://scripts/tutorial.gd"):
			if not c.tree_exited.is_connected(open_events): c.tree_exited.connect(open_events, CONNECT_DEFERRED | CONNECT_ONE_SHOT)
			return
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
	var front := get_node_or_null("Home")
	if front: front.queue_free()
	drop_mates()
	if not obr: disconnect_online("")
	menu.hide()
	knocked = false
	br = true
	if is_instance_valid(island): island.queue_free()
	if is_instance_valid(extras): extras.queue_free()
	island = Island.new()
	add_child(island)
	lighten(island)  # SMOOTH mode mein halka
	var zip := preload("res://scripts/zipline.gd").new()
	zip.game = self
	island.add_child(zip)
	extras = preload("res://scripts/extras.gd").new()
	extras.game = self
	extras.island = island
	add_child(extras)
	if is_instance_valid(feed): feed.queue_free()
	feed = preload("res://scripts/feed.gd").new()
	add_child(feed)
	if not cs and not pref("stats", "intro_seen", false):  # 4 card sirf pehli baar
		keep("stats", "intro_seen", true)
		add_child(preload("res://scripts/intro.gd").new())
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
	health = MAX_HP
	energy = MAX_EP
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
	if obr: seed(obr_seed)  # sab phones par ek jaisa loot
	zone_next = open_spot(240.0)
	zone_next.y = 0.0
	grade(true)
	if not cs: spawn_loot()
	drop_spots = [open_spot(260.0), open_spot(260.0), open_spot(260.0)]  # seed se: sab par same
	if obr: randomize()
	ENEMIES = 19 if pref("settings", "low", false) else 29
	if cs: ENEMIES = 4
	if obr: ENEMIES = 0
	for at in [[0.0, -20.0], [0.0, 48.0], [-30.0, -6.0], [30.0, 0.0], [-320.0, -40.0], [296.0, -90.0], [0.0, 280.0], [-30.0, -300.0],
			[-300.0, 260.0], [300.0, 172.0], [-190.0, -110.0], [200.0, -180.0], [-110.0, 172.0], [100.0, 182.0], [-196.0, 237.0], [200.0, -60.0],
			[-520.0, 90.0], [500.0, 20.0], [-430.0, 490.0], [270.0, 540.0], [-180.0, -490.0], [460.0, -410.0], [500.0, 240.0], [-500.0, -420.0],
			[-620.0, -750.0], [430.0, -690.0], [-750.0, -180.0], [740.0, -240.0], [-700.0, 410.0], [720.0, 460.0], [-380.0, 750.0], [480.0, 780.0]].slice(0, 16):
		if cs or obr: break  # online mein gaadiyan sync nahi hoti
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
	if obr:
		ENEMIES = obr_total - 1
		alive = obr_total
		grace = 0.0
	clear_wings()
	opened = false
	island.add_child(Para.clouds(Island.ORIGIN, Island.HALF))
	if not cs:
		var supply := AirDrop.new()
		supply.game = self
		island.add_child(supply)
	make_zone_wall()
	make_plane()
	var z := plane_z if obr else randf_range(-450.0, 450.0)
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
	if phase == "plane": hide_flight_hud()  # pehle frame se hi saaf screen

# jahaz mein baithe ho to sirf map, compass aur KOODO
func hide_flight_hud() -> void:
	for b in [punch_button, jump_button, run_button, sit_button, scope_button, reload_button, med_button, car_button, door_button, lift_button, nade_button, gun_button, call_button, mission_label, cash_label, health_bar, pad, joystick_knob]:
		if b: b.visible = false
	for s in slots: s.button.visible = false

func drop_mates() -> void:
	for m in mates: m.queue_free()
	mates.clear()

# zameen par utarte hi do saathi saath aa jaate hain
func call_mates() -> void:
	var count := 3 if cs else team_size()
	if not mates.is_empty() or count <= 0: return
	var team: Array = team_names()
	for spare in ["Sheru", "Rocky", "Vicky"]:  # Clash Squad hamesha 4 vs 4
		if team.size() < count and not spare in team: team.append(spare)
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
	obr = false
	knocked = false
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
	clear_wings()
	avatar.rotation.z = 0.0
	if is_instance_valid(plane) and plane.has_meta("jumpers") and is_instance_valid(plane.get_meta("jumpers")): plane.get_meta("jumpers").queue_free()
	for node in [zone_wall, plane, chute, skyboard, end_screen]:
		if is_instance_valid(node): node.queue_free()
	zone_wall = null
	plane = null
	chute = null
	end_screen = null
	owned = [true, true, true, true, true]
	health = MAX_HP
	energy = MAX_EP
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
	camera_ready = false

# BR mein gehre rang aur door tak halki dhund
func grade(on: bool) -> void:
	var env: Environment = get_meta("world_environment").environment
	env.tonemap_exposure = 1.18 if high_quality else 1.0
	env.adjustment_saturation = 1.16 if on else 1.08
	env.fog_aerial_perspective = 0.35 if on else 0.0
	camera.far = 3600.0 if on else 4000.0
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
		var pos := place_spot(number) if number % 4 else open_spot(890.0)
		number += 1
		if number <= Island.TOWERS.size() * 2:  # machan ke upar achha saaman
			var t: Array = Island.TOWERS[(number - 1) / 2]
			pos = island.ground_at(t[0] + (0.8 if number % 2 else -0.8), t[1]) + Vector3(0, 4.4, 0)
		put_loot(kind, pos, number)

func put_loot(kind: String, pos: Vector3, id: int) -> void:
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
	node.position = pos + Vector3(0, 0.25, 0)
	loot.append({"kind": kind, "pos": pos, "node": node, "id": id, "asked": 0})

func pick_up() -> void:
	for item in loot.duplicate():
		if Vector2(item.pos.x - player.position.x, item.pos.z - player.position.z).length() > 1.4 or absf(player.position.y - item.pos.y) > 2.0: continue
		if knocked: return
		if obr:  # server batayega kisne pehle uthaya
			if useful(item.kind) and Time.get_ticks_msec() - int(item.asked) > 1000:
				item.asked = Time.get_ticks_msec()
				net({"t": "loot", "i": item.id, "k": item.kind})
			continue
		if apply_loot(item):
			item.node.queue_free()
			loot.erase(item)

func useful(kind: String) -> bool:
	if kind == "ammo": return owned.count(true) > 1
	if kind == "helmet": return helmet < 99.0
	if kind == "vest": return vest < 99.0
	if kind == "grenade": return not obr and grenades < 4
	if kind == "medkit": return medkits < 5
	return true

func apply_loot(item: Dictionary) -> bool:
	if not useful(item.kind): return false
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
		for i in [1, 2, 3, 4]:
			if owned[i]: reserve[i] += GUNS[i][3]
		if gun > 0 and ammo[gun] == 0: start_reload()
		text = "Goli mili!"
	elif kind == "helmet":
		helmet = 100.0
		text = "Helmet pehna!"
	elif kind == "vest":
		vest = 100.0
		text = "Vest pehni!"
	elif kind == "grenade":
		grenades += 1
		text = "Grenade mila!"
	else:
		medkits += 1
		text = "Medkit mila!"
	Sfx.play(self, "pickup")
	message.text = text
	flash = 1.5
	return true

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
	chute = Para.canopy(Color(str(pref("pass", "chute", "e0455a"))), true)
	chute.visible = false
	add_child(chute)
	skyboard = Para.board()
	skyboard.visible = false
	add_child(skyboard)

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
	if phase == "fall":
		open_chute()
		return
	if phase != "plane": return
	phase = "fall"
	opened = false
	message.text = "Squad, skyboard pe chadho! IG ARENA mein swagat hai"
	flash = 3.5
	for i in mini(2, team_size()):  # saathi saath kood rahe
		var mate := Node3D.new()
		var body := Avatar.new()  # asli 3D character
		body.look = [1, 2, 13, 14][randi() % 4]
		mate.add_child(body)
		var top := Para.canopy(Color("ff9a1f"), true)
		top.name = "top"
		mate.add_child(top)
		var ride := Para.board()
		ride.name = "board"
		mate.add_child(ride)
		add_child(mate)
		body.airborne = true
		if body.shade: body.shade.visible = false
		mate.position = air + Vector3(-7 + i * 14, 2, -9)
		wings.append(mate)
	if avatar.shade: avatar.shade.visible = false
	avatar.airborne = true

func open_chute() -> void:
	opened = true
	if pref("control", "vibrate", true): Input.vibrate_handheld(80)

func clear_wings() -> void:
	avatar.airborne = false
	for w in wings: w.queue_free()
	wings.clear()
	air_label.hide()

func land() -> void:
	clear_wings()
	avatar.rotation.z = 0.0
	avatar.crouching = false
	avatar.airborne = false
	if avatar.shade: avatar.shade.visible = true
	skyboard.visible = false
	phase = "ground"
	avatar.rotation.x = 0.0
	air_sound("")
	grace = 12.0
	chute.visible = false
	var spot := Vector3(air.x, Island.height(air.x, air.z) + 0.3, air.z)
	# smarak ke chabutre ya deewar ke andar na utro
	if Island.on_grounds(spot.x - Island.ORIGIN.x, spot.z) and Island.blocked(spot.x, spot.z, 0.5):
		spot = open_spot(45.0, spot)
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
	var diving: bool = phase == "fall" and not opened
	avatar.rotation.x = lerp_angle(avatar.rotation.x, -0.15 if diving else 0.0, minf(1.0, delta * 4.0))
	if phase == "fall":
		avatar.rotation.y = camera_yaw + (0.9 if diving else 0.0)  # surf jaisa tirchha
		avatar.crouching = diving
	if phase == "plane":
		plane_t += delta / FLIGHT
		air = plane_from.lerp(plane_to, plane_t)
		if plane_t > 0.85: leap()
	else:
		var move := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down") + stick
		move = move.limit_length(1.0)
		if not opened and air.y - Island.height(air.x, air.z) < 55.0: open_chute()
		var before := air
		var dive := clampf(-move.y, 0.0, 1.0)  # joystick aage = tez
		var dir := Vector3(cos(camera_yaw), 0, -sin(camera_yaw)) * move.x + Vector3(sin(camera_yaw), 0, cos(camera_yaw)) * move.y
		air += dir * (22.0 if opened else 40.0) * delta
		air.y -= (8.0 if opened else 26.0 + 22.0 * dive) * delta
		air.x = clampf(air.x, Island.ORIGIN.x - EDGE, Island.ORIGIN.x + EDGE)
		air.z = clampf(air.z, -EDGE, EDGE)
		avatar.rotation.z = lerpf(avatar.rotation.z, -move.x * 0.3, minf(1.0, delta * 5.0))
		chute.visible = opened
		chute.position = air
		skyboard.visible = not opened
		skyboard.position = air - Vector3(0, 0.1, 0)
		skyboard.rotation = Vector3(0, camera_yaw, avatar.rotation.z)
		chute.rotation = Vector3(0, camera_yaw, avatar.rotation.z * 0.6)
		for i in wings.size():
			var w: Node3D = wings[i]
			var side := Vector3(cos(camera_yaw), 0, -sin(camera_yaw)) * (-7.0 + i * 14.0)
			var ahead := Vector3(-sin(camera_yaw), 0, -cos(camera_yaw)) * 9.0
			w.position = w.position.lerp(air + side + ahead + Vector3(0, 1, 0), minf(1.0, delta * 2.0))
			w.rotation.y = camera_yaw
			w.get_node("top").visible = opened
			w.get_node("board").visible = not opened
			var body: Node3D = w.get_child(0)
			body.crouching = not opened
			body.rotation.y = 0.0 if opened else 0.9
		var high: float = maxf(0.0, air.y - Island.height(air.x, air.z))
		air_label.visible = true
		air_label.text = "SPEED %d m/s\nUNCHAI %d m" % [roundi(before.distance_to(air) / delta), roundi(high)]
		if air.y <= Island.height(air.x, air.z) + 0.3: land()

# ---------- zone ----------
func zone_damage() -> float:
	return ZONES[mini(zone_step, ZONES.size() - 1)][3]

func run_zone(delta: float) -> void:
	if obr: zone_time -= delta  # baaki sab server bhejta hai
	elif zone_step < ZONES.size():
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
		energy = minf(MAX_EP, energy + 40.0)
		message.text = "KILL! (%d)" % my_kills
		flash = 1.5
	if alive <= 1 and phase != "over":
		if cs: end_round(true)
		else: finish_br(true)

func hurt(amount: float) -> void:
	if br:
		if phase != "ground" or obr: return
		if pref("control", "vibrate", true): Input.vibrate_handheld(60)
		if knocked:  # gire hue ko goli/zone se time kam
			down_left -= amount * 0.2
			return
		if health - amount <= 0.0 and not cs and mate_alive():
			knock_down()
			return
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
	var place: int = 1 if won else (alive + 1 if obr else alive)  # offline ginti mein aap bhi ho
	var change := Rank.gain(points, place, my_kills)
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
	var art := preload("res://scripts/win_screen.gd").new()
	back.add_child(art)
	art.build(self, back, won, place, my_kills, prize, got_badges, change, points)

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
	extras.queue_free()
	if is_instance_valid(plane): plane.queue_free()
	if is_instance_valid(chute): chute.visible = false
	if is_instance_valid(skyboard): skyboard.visible = false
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
	health = MAX_HP
	energy = MAX_EP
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
	l.text = "%s   %d - %d\nInaam: %d Coins" % ["SQUAD JEETA!" if won else "SQUAD HAARA", wins, losses, prize]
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
		var chuted: bool = phase == "fall" and opened
		var head := air + Vector3(0, 2.8 if chuted else 1.5, 0)
		var far := 18.0 if phase == "plane" else (12.0 if chuted else 8.0)
		var out := Vector3(sin(camera_yaw) * cos(camera_pitch), sin(camera_pitch), cos(camera_yaw) * cos(camera_pitch))
		camera.fov = 66.0
		camera.position = head + out * far
		camera.look_at(head)
		return
	super.update_camera(delta)

func _physics_process(delta: float) -> void:
	if br and phase == "over":
		for b in [punch_button, jump_button, run_button, sit_button, scope_button, reload_button, med_button, car_button, nade_button]: b.visible = false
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
			pad.visible = phase == "fall"  # joystick sirf koodne ke baad
			joystick_knob.visible = phase == "fall"
			for b in [punch_button, jump_button, run_button, sit_button, scope_button, reload_button, med_button, car_button, door_button, lift_button, nade_button]: b.visible = false
			for s in slots: s.button.visible = false
			health_bar.visible = false
	elif not driving:
		player.visible = true
	if swimming():
		player.position.y = maxf(player.position.y, -1.25)
		player.velocity.y = 0.0
		scoped = false
		if crouching: set_crouch(false)
		avatar.rotation.x = lerp_angle(avatar.rotation.x, -0.7 if player.velocity.length() > 0.3 else 0.0, minf(1.0, delta * 5.0))
		for b in [punch_button, jump_button, sit_button, scope_button, reload_button, nade_button]: b.visible = false
	elif phase == "ground":
		avatar.rotation.x = 0.0
	if knocked:
		run_knocked(delta)
		if phase == "over": return
		for b in [punch_button, jump_button, run_button, sit_button, scope_button, reload_button, med_button, car_button, nade_button]: b.visible = false
	if obr:
		for id in others:  # plane mein baithe khiladi mat dikhao
			others[id].node.visible = others[id].target.y <= AIR - 4.0 and not others[id].get("out", false)
		if healing > 0.0: heal_was = healing
		elif heal_was > 0.0:
			if heal_was <= delta * 2.0: net({"t": "heal"})
			heal_was = 0.0
	if is_instance_valid(plane):
		if phase != "plane": plane_t += delta / FLIGHT
		plane.position = plane_from.lerp(plane_to, plane_t)
		plane.visible = plane_t < 1.1
	jump_out.visible = phase == "plane" or (phase == "fall" and not opened)
	jump_out.text = "KOODO  ▼" if phase == "plane" else "CHUTE KHOLO"
	run_zone(delta)
	# upar se map saaf dikhe, zameen par door halki dhund
	get_meta("world_environment").environment.fog_density = 0.00025 if flying and phase != "ground" else 0.0009
	if phase == "ground":
		if not obr: call_mates()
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
	br_label.text = "CLASH SQUAD\nAAP %d  -  %d DUSHMAN\nBache dushman: %d" % [wins, losses, alive - 1] if cs else "BR RANKED %s\nZINDA %d/%d    KILLS %d\n%s %s" % [Rank.full(int(pref("stats", "points", 0))), alive, ENEMIES + 1, my_kills, "Zone chhota ho raha" if zone_shrinking else "Zone", clock_text if zone_step < ZONES.size() else ""]
