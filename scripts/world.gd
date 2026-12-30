extends "res://scripts/hud.gd"
# Khuli duniya: missions, cash, traffic, police car chase, din-raat
const DAY_LENGTH := 240.0  # poora din-raat: 4 minute
const PLACES := [["Stadium gali", Vector3(0,0,42)], ["Purana bazaar", Vector3(-42,0,0)], ["Station", Vector3(42,0,0)], ["Uttar chowk", Vector3(0,0,-42)]]
var traffic := []
var cash := 0
var mission := 0
var goal := Vector3.ZERO
var downed := {}
var kills := 0
var cash_label: Label
var mission_label: Label
var beacon: MeshInstance3D
var clock := 40.0
var night := -1.0
var pools: MeshInstance3D
var headlight: SpotLight3D

func _ready() -> void:
	super._ready()
	var layer: CanvasLayer = punch_button.get_parent()
	var view := get_viewport().get_visible_rect().size
	cash_label = hud_label(layer, Vector2(182, 16), 26)
	cash_label.modulate = Color(0.55, 1.0, 0.6)
	mission_label = hud_label(layer, Vector2(182, 52), 18)
	mission_label.size = Vector2(view.x - 700, 60)
	mission_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layer.move_child(menu, -1)
	var saved := ConfigFile.new()
	saved.load("user://settings.cfg")
	cash = int(saved.get_value("game", "cash", 0))
	# traffic: [shuruaat, disha, rang]
	for t in [[Vector3(1.35,0.05,35), 0.0, "7a1fa2"], [Vector3(-1.35,0.05,-40), PI, "0f8a7e"], [Vector3(32,0.05,-1.35), PI/2, "c2571a"], [Vector3(-34,0.05,1.35), -PI/2, "8c9199"], [Vector3(1.35,0.05,-30), 0.0, "f2f3f5", "police"]]:
		var car := Car.new()
		car.setup(t[3] if t.size() > 3 else "car")
		car.paint_color = Color(t[2])
		car.position = t[0]
		car.rotation.y = t[1]
		car.ai = true
		add_child(car)
		cars.append(car)
		traffic.append(car)
	for car in cars:
		car.world = self
		car.home = car.position
		car.home_turn = car.rotation.y
	make_beacon()
	make_pools()
	headlight = SpotLight3D.new()
	headlight.spot_range = 22.0
	headlight.spot_angle = 38.0
	headlight.light_energy = 5.0
	headlight.light_color = Color(1.0, 0.95, 0.82)
	headlight.visible = false
	add_child(headlight)
	next_mission(0)

func make_beacon() -> void:
	var tube := CylinderMesh.new()
	tube.top_radius = 1.6
	tube.bottom_radius = 1.6
	tube.height = 14.0
	tube.cap_top = false
	tube.cap_bottom = false
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(1.0, 0.75, 0.15, 0.28)
	beacon = MeshInstance3D.new()
	beacon.mesh = tube
	beacon.material_override = m
	add_child(beacon)

# raat me street light ke neeche roshni ka gola
func make_pools() -> void:
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.82, 0.5, 0.5))
	fade.set_color(1, Color(1.0, 0.82, 0.5, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = fade
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var st := SurfaceTool.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2(9, 9)
	for s in [-1, 1]:
		for d in [13, 30, 47]:
			for p in [Vector3(s*4.6,0,d), Vector3(s*4.6,0,-d), Vector3(d,0,s*4.6), Vector3(-d,0,s*4.6)]:
				st.append_from(quad, 0, Transform3D(Basis(), p + Vector3(0, 0.1, 0)))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = tex
	pools = MeshInstance3D.new()
	pools.mesh = st.commit()
	pools.material_override = m
	add_child(pools)

func toggle_car() -> void:
	super.toggle_car()
	if driving:
		if driving.ai and offline(): crime(null)  # chalti gaadi chheenna
		driving.ai = false
		driving.chasing = false

func next_mission(index: int) -> void:
	mission = index % 3
	downed.clear()
	kills = 0
	goal = PLACES[randi() % PLACES.size()][1]
	if player.position.distance_to(goal) < 20.0: goal = -goal

func place_name() -> String:
	for p in PLACES:
		if p[1].is_equal_approx(goal): return p[0]
	return ""

func reward(amount: int) -> void:
	cash += amount
	var saved := ConfigFile.new()
	saved.load("user://settings.cfg")
	saved.set_value("game", "cash", cash)
	saved.save("user://settings.cfg")
	message.text = "MISSION PURA!  + %d Coins" % amount
	flash = 3.0
	next_mission(mission + 1)

var flash := 0.0

func update_mission() -> void:
	var near := player.position.distance_to(goal) < 4.0 and dead_time <= 0.0
	var away := int(player.position.distance_to(goal))
	match mission:
		0:
			mission_label.text = "PARCEL: %s pahuncho (%d m)  500 Coins" % [place_name(), away]
			if near: reward(500)
		1:
			mission_label.text = "DRIVER: koi gaadi %s le jao (%d m)  900 Coins" % [place_name(), away]
			if near and driving: reward(900)
		2:
			for i in bots.size():
				var down: bool = bots[i].down()
				if not bots[i].police and down and not downed.get(i, false): kills += 1
				downed[i] = down
			mission_label.text = "GANG: 2 gunde girao (%d/2)  1500 Coins" % kills
			if kills >= 2: reward(1500)

func daylight(delta: float) -> void:
	clock += delta
	var angle := clock / DAY_LENGTH * TAU
	# 0 = din, 1 = raat
	var next := smoothstep(-0.25, 0.35, -sin(angle))
	if get("br") == true: next = 0.0  # match mein andhera nahi
	if absf(next - night) < 0.01: return
	night = next
	var dusk := clampf(1.0 - absf(night - 0.45) * 2.4, 0.0, 1.0)
	var sun: DirectionalLight3D = get_meta("sun")
	sun.light_color = Color("ffe8c4").lerp(Color("ff9350"), dusk).lerp(Color("7f9ee0"), maxf(0.0, night - 0.6) * 2.5)
	sun.light_energy = lerpf(1.6, 0.22, night)
	sun.rotation_degrees.x = lerpf(-34.0, -18.0, dusk) if night < 0.8 else -55.0
	var env: Environment = get_meta("world_environment").environment
	env.ambient_light_color = Color(0.72, 0.70, 0.68).lerp(Color(0.46, 0.52, 0.68), night)
	env.ambient_light_sky_contribution = 0.55 - night * 0.4
	env.ambient_light_energy = lerpf(1.0, 0.9, night)
	env.fog_light_color = Color(get_meta("day_fog", Color("a9c5e5"))).lerp(Color("e89a70"), dusk).lerp(Color("141c33"), night)
	get_meta("sky").set_shader_parameter("night", night)
	get_meta("sky").set_shader_parameter("dusk", dusk)
	for name in ["bulb", "warm"]:
		var m: StandardMaterial3D = get_meta(name)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.82, 0.5)
		m.emission_energy_multiplier = night * (3.0 if name == "bulb" else 0.9)
	pools.visible = night > 0.3
	pools.material_override.albedo_color.a = night

func _physics_process(delta: float) -> void:
	daylight(delta)
	var online := not offline()
	for car in traffic:
		if car.ai:
			car.visible = not online
			car.collision_layer = 0 if online else 1
	for car in cars:
		if car.police and car != driving:
			car.chasing = not online and wanted > 0 and dead_time <= 0.0
	super._physics_process(delta)
	var playing := not menu.visible
	cash_label.visible = playing and offline()
	mission_label.visible = playing and offline()
	beacon.visible = playing and offline() and mission != 2
	beacon.position = goal + Vector3(0, 7, 0)
	headlight.visible = high_quality and driving != null and night > 0.35
	if headlight.visible:
		var forward: Vector3 = -driving.global_transform.basis.z
		headlight.position = driving.position + Vector3(0, 1.0, 0) + forward * 2.4
		headlight.look_at(headlight.position + forward * 10.0 - Vector3(0, 1.6, 0))
	cash_label.text = "%d Coins" % cash
	if flash > 0.0:
		flash -= delta
		message.visible = playing
	if playing and offline(): update_mission()
