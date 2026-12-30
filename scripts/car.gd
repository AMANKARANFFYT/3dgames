extends CharacterBody3D
# Chalane wali car: chikni body, ghoomte pahiye, headlight aur brake light
var throttle := 0.0
var steer := 0.0
var braking := false
var nitro := false
var speed := 0.0
var paint_color := Color("b3202c")
var wheels: Array[Node3D] = []
var fronts: Array[Node3D] = []
var tail: StandardMaterial3D
var police := false
var ai := false  # apne aap chalne wali traffic
var chasing := false  # police peechha
var world
var home := Vector3.ZERO
var home_turn := 0.0
var waited := 0.0
var push := 0.0
var returning := false
var siren_on := false
var clock := 0.0
var siren: AudioStreamPlayer3D
var lamps: Array[StandardMaterial3D] = []
var glows: Array[OmniLight3D] = []
static var lights := true  # asli roshni sirf premium graphics mein
var heads: Array[StandardMaterial3D] = []  # police: jhapakti headlight
var beacons: Array = []  # [material, laal/neela]
var kind := "car"
var blink := false
var box_size := Vector3(2.1, 1.3, 4.5)
var top_speed := 15.0
var nitro_speed := 24.0
var accel := 9.0
var turn_rate := 1.9
var cam_dist := 7.5
var reach := 3.6
var exit_side := 1.9
var exit_back := 3.1
var wheel_r := 0.43

func _ready() -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = box_size
	shape.shape = box
	shape.position.y = box_size.y / 2.0 + 0.1
	add_child(shape)
	floor_snap_length = 0.3
	build()

func build() -> void:
	build_body()

func material(color: Color, rough: float, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m

func part(mesh: Mesh, m: Material, pos: Vector3, parent: Node3D = self) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.position = pos
	parent.add_child(n)
	return n

func cube(size: Vector3, m: Material, pos: Vector3, parent: Node3D = self) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return part(b, m, pos, parent)

# har section: Vector4(z, neeche, upar, aadhi chaudai)
func sample(keys: Array, z: float) -> Vector4:
	for i in range(keys.size() - 1):
		var a: Vector4 = keys[i]
		var b: Vector4 = keys[i + 1]
		if z <= b.x:
			return a.lerp(b, clampf((z - a.x) / (b.x - a.x), 0.0, 1.0))
	return keys[-1]

func ring(s: Vector4, top_in: float) -> Array:
	var w := s.w
	var h := s.z - s.y
	var half := [Vector2(w * 0.9, s.y), Vector2(w, s.y + h * 0.22), Vector2(w * lerpf(1.0, top_in, 0.45), s.y + h * 0.68),
		Vector2(w * lerpf(1.0, top_in, 0.88), s.z - h * 0.07), Vector2(w * top_in * 0.66, s.z + 0.015), Vector2(0, s.z + 0.035)]
	var out := []
	for p in half: out.append(Vector3(p.x, p.y, s.x))
	for i in range(half.size() - 2, -1, -1): out.append(Vector3(-half[i].x, half[i].y, s.x))
	return out

func loft(keys: Array, top_in: float, steps: int, arches: bool) -> ArrayMesh:
	var rings := []
	var first: float = keys[0].x
	var last_z: float = keys[-1].x
	for i in steps + 1:
		var s := sample(keys, lerpf(first, last_z, float(i) / steps))
		if arches:
			for wz in [-1.45, 1.45]:
				var d: float = absf(s.x - wz)
				if d < 0.53:
					s.y = maxf(s.y, minf(0.43 + sqrt(0.2809 - d * d), s.z - 0.12))
		rings.append(ring(s, top_in))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var n: int = rings[0].size()
	for i in rings.size() - 1:
		for k in n:
			var j := (k + 1) % n
			for v in [rings[i][k], rings[i + 1][k], rings[i + 1][j], rings[i][k], rings[i + 1][j], rings[i][j]]:
				st.add_vertex(v)
	# aage-peechhe ke dhakkan
	st.set_smooth_group(-1)
	for end in [0, rings.size() - 1]:
		var mid := Vector3.ZERO
		for v in rings[end]: mid += v
		mid /= n
		for k in n:
			var a: Vector3 = rings[end][k]
			var b: Vector3 = rings[end][(k + 1) % n]
			for v in ([mid, a, b] if end == 0 else [mid, b, a]):
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()

func build_body() -> void:
	var paint := material(paint_color, 0.18, 0.6)
	var glass := material(Color("16232f"), 0.04, 0.9)
	var black := material(Color("0e0f12"), 0.55)
	var chrome := material(Color("d9dde3"), 0.16, 0.95)
	var lamp := material(Color("fff6dc"), 0.1, 0.1, 1.4)
	tail = material(Color("d51d18"), 0.2, 0.2, 0.5)
	part(loft([Vector4(-2.34,0.46,0.64,0.66), Vector4(-2.2,0.33,0.76,0.9), Vector4(-1.7,0.3,0.88,1.01), Vector4(-0.9,0.3,0.99,1.03),
		Vector4(0.3,0.3,1.02,1.0), Vector4(1.4,0.3,1.08,1.04), Vector4(2.05,0.34,1.07,0.98), Vector4(2.3,0.48,0.92,0.82)], 0.82, 36, true), paint, Vector3.ZERO)
	part(loft([Vector4(-1.12,0.94,1.0,0.86), Vector4(-0.35,0.96,1.5,0.86), Vector4(0.2,0.97,1.58,0.86), Vector4(0.85,0.99,1.53,0.86), Vector4(1.72,1.0,1.1,0.86)], 0.72, 16, false), glass, Vector3.ZERO)
	part(loft([Vector4(-0.36,1.47,1.515,0.6), Vector4(0.2,1.54,1.595,0.63), Vector4(0.86,1.49,1.545,0.6)], 0.9, 10, false), paint, Vector3.ZERO)
	cube(Vector3(1.55, 0.46, 4.1), black, Vector3(0, 0.55, 0))
	cube(Vector3(1.7, 0.1, 0.3), black, Vector3(0, 0.34, -2.2))
	cube(Vector3(0.82, 0.16, 0.06), black, Vector3(0, 0.56, -2.33))
	cube(Vector3(0.7, 0.025, 0.07), chrome, Vector3(0, 0.66, -2.33))
	cube(Vector3(1.5, 0.05, 0.22), black, Vector3(0, 1.13, 2.12))
	cube(Vector3(0.5, 0.16, 0.04), material(Color("eef0f2"), 0.5), Vector3(0, 0.72, 2.32))
	for x in [-1.0, 1.0]:
		var head := lamp
		if police:  # har headlight alag jhapke
			head = material(Color("fff6dc"), 0.1, 0.1, 1.4)
			heads.append(head)
		cube(Vector3(0.36, 0.09, 0.14), head, Vector3(x * 0.56, 0.7, -2.24)).rotation.y = -x * 0.22
		cube(Vector3(0.46, 0.09, 0.1), tail, Vector3(x * 0.52, 0.86, 2.29))
		cube(Vector3(0.09, 0.09, 1.9), black, Vector3(x * 0.99, 0.34, 0))
		cube(Vector3(0.02, 0.035, 2.3), chrome, Vector3(x * 0.99, 1.01, 0.3))
		var mirror := SphereMesh.new()
		mirror.radial_segments = 12
		mirror.rings = 6
		mirror.radius = 0.5
		mirror.height = 1.0
		part(mirror, paint, Vector3(x * 1.1, 1.08, -0.7)).scale = Vector3(0.24, 0.15, 0.17)
		cube(Vector3(0.14, 0.035, 0.05), black, Vector3(x * 0.99, 1.03, -0.7))
		cube(Vector3(0.03, 0.03, 0.2), chrome, Vector3(x * 1.035, 0.84, 0.35))
		var pipe := CylinderMesh.new()
		pipe.top_radius = 0.07
		pipe.bottom_radius = 0.07
		pipe.height = 0.16
		pipe.radial_segments = 10
		pipe.rings = 1
		part(pipe, chrome, Vector3(x * 0.55, 0.42, 2.27)).rotation.x = PI / 2
		for z in [-1.45, 1.45]:
			wheel(Vector3(x * 0.92, 0.43, z), x, black, chrome)

func wheel(pos: Vector3, side: float, black: Material, chrome: Material) -> void:
	var hub := Node3D.new()
	hub.position = pos
	add_child(hub)
	var spin := Node3D.new()
	hub.add_child(spin)
	wheels.append(spin)
	if pos.z < 0: fronts.append(hub)
	var tyre := TorusMesh.new()
	tyre.inner_radius = 0.25
	tyre.outer_radius = 0.43
	tyre.rings = 20
	tyre.ring_segments = 14
	part(tyre, material(Color("121214"), 0.92), Vector3.ZERO, spin).rotation.z = PI / 2
	var disc := CylinderMesh.new()
	disc.top_radius = 0.28
	disc.bottom_radius = 0.28
	disc.height = 0.12
	part(disc, black, Vector3.ZERO, spin).rotation.z = PI / 2
	var rim := TorusMesh.new()
	rim.inner_radius = 0.24
	rim.outer_radius = 0.29
	part(rim, chrome, Vector3(side * 0.08, 0, 0), spin).rotation.z = PI / 2
	for i in 5:
		var arm := Node3D.new()
		arm.rotation.x = TAU * i / 5.0
		spin.add_child(arm)
		cube(Vector3(0.04, 0.25, 0.065), chrome, Vector3(side * 0.085, 0.12, 0), arm)
	var cap := SphereMesh.new()
	cap.radius = 0.075
	cap.height = 0.1
	part(cap, chrome, Vector3(side * 0.09, 0, 0), spin)

func build_police() -> void:
	var blue := material(Color("12306e"), 0.25, 0.4)
	var black := material(Color("0e0f12"), 0.5)
	for x in [-1.0, 1.0]:
		cube(Vector3(0.03, 0.2, 1.9), blue, Vector3(x * 1.035, 0.7, 0.05))
		for spot in [[Vector3(x * 1.06, 0.72, 0.05), x * PI / 2, "POLICE"], [Vector3(x * 1.06, 0.5, 0.05), x * PI / 2, "पुलिस"]]:
			words(spot[2], spot[0], spot[1])
	words("POLICE  100", Vector3(0, 0.6, 2.36), 0.0)
	cube(Vector3(1.15, 0.07, 0.34), black, Vector3(0, 1.64, 0.25))
	for x in [-1.0, 1.0]:
		beacon(x, Vector3(x * 0.3, 1.74, 0.25), Vector3(0.48, 0.15, 0.28))
	add_siren()

# laal (baayein) / neeli (daayein) batti
func beacon(side: float, pos: Vector3, size: Vector3, parent: Node3D = self) -> void:
	var color := Color(1, 0.05, 0.05) if side < 0 else Color(0.05, 0.25, 1)
	var m := material(color, 0.2, 0.1, 0.3)
	beacons.append([m, 0 if side < 0 else 1])
	cube(size, m, pos, parent)
	var glow := OmniLight3D.new()
	glow.light_color = color
	glow.omni_range = 7.0
	glow.position = pos + Vector3(side * 0.1, 0.26, 0)
	glow.light_energy = 0.0
	glow.visible = false
	parent.add_child(glow)
	glows.append(glow)

func add_siren() -> void:
	siren = AudioStreamPlayer3D.new()
	siren.stream = make_siren()
	siren.unit_size = 6.0
	siren.max_distance = 60.0
	siren.volume_db = -10.0
	add_child(siren)

func words(text: String, pos: Vector3, turn: float) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 48
	l.pixel_size = 0.004
	l.modulate = Color("12306e") if pos.y < 0.65 and pos.z < 1.0 else Color.WHITE
	l.outline_size = 6
	l.position = pos
	l.rotation.y = turn
	add_child(l)

# upar-neeche hoti siren ki awaaz, code se bani hui
func make_siren() -> AudioStreamWAV:
	var rate := 22050
	var count := rate * 2
	var data := PackedByteArray()
	data.resize(count)
	var phase := 0.0
	for i in count:
		var t := float(i) / count
		phase += TAU * (650.0 + 650.0 * (0.5 - 0.5 * cos(TAU * t))) / rate
		data[i] = int(clampf(sin(phase) * 1.8, -1.0, 1.0) * 80.0) & 255
	var wav := AudioStreamWAV.new()
	wav.data = data
	wav.mix_rate = rate
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	return wav

func set_siren(on: bool) -> void:
	if not blink or on == siren_on: return
	siren_on = on
	if on: siren.play()
	else: siren.stop()

# police aur ambulance ki battiyan apne aap jhapakti hain
func _process(delta: float) -> void:
	if not blink: return
	clock += delta
	var red := fmod(clock * 2.6, 1.0) < 0.5
	var flash := fmod(clock * 10.4, 1.0) < 0.6  # do-do baar chamak
	for i in beacons.size():
		var lit: bool = (beacons[i][1] == 0) == red and flash
		beacons[i][0].emission_energy_multiplier = 5.0 if lit else 0.25
		glows[i].light_energy = 2.5 if lit else 0.0
		glows[i].visible = lit and lights
	for i in heads.size():
		heads[i].emission_energy_multiplier = 6.0 if (i == 0) == red else 0.1

# saamne koi khada hai to ruko
func blocked(forward: Vector3) -> bool:
	var things := [world.player] if not world.driving else []
	if push <= 0.0: things += world.cars
	for thing in things:
		if thing == self or not thing.visible: continue
		var d: Vector3 = thing.position - position
		var ahead := d.dot(forward)
		if ahead > 0.0 and ahead < 7.0 and absf(d.x * forward.z - d.z * forward.x) < 1.9: return true
	return false

func roll(forward: Vector3, pace: float, delta: float) -> void:
	push -= delta
	if blocked(forward):
		speed = move_toward(speed, 0.0, 30.0 * delta)
		waited += delta
		if waited > 4.0:  # chauraahe par phans na jayein
			push = 2.0
			waited = 0.0
	else:
		speed = move_toward(speed, pace, 7.0 * delta)
		waited = 0.0
	position += forward * speed * delta
	position.y = 0.05
	for w in wheels: w.rotation.x -= speed / wheel_r * delta

func drive_traffic(delta: float) -> void:
	var forward := Vector3(-sin(rotation.y), 0, -cos(rotation.y))
	forward = forward.snapped(Vector3.ONE)
	roll(forward, 7.0, delta)
	if position.dot(forward) > 45.0:  # sadak khatam: U-turn
		rotation.y += PI
		if absf(forward.z) > 0.5: position.x = -position.x
		else: position.z = -position.z

# sadak-sadak chalkar target tak: pehle chauraaha, phir doosri sadak
func drive_to(target: Vector3, stop: float, delta: float) -> bool:
	var want := target
	if absf(want.x) < absf(want.z): want.x = 0.0
	else: want.z = 0.0
	var on_z := absf(position.x) <= 4.5
	var target_on_z := want.x == 0.0
	var aim := want
	if on_z != target_on_z and absf(position.z if on_z else position.x) > 2.0: aim = Vector3.ZERO
	elif not on_z and not target_on_z: aim = want
	var d := aim - position
	d.y = 0
	if d.length() < (stop if aim == want else 1.5):
		speed = 0.0
		return true
	var turn := atan2(-d.x, -d.z)
	rotation.y = lerp_angle(rotation.y, turn, minf(1.0, delta * 5.0))
	roll(Vector3(-sin(rotation.y), 0, -cos(rotation.y)), 12.0, delta)
	return false

var engine: AudioStreamPlayer

func _physics_process(delta: float) -> void:
	var mine: bool = world != null and world.driving == self and not world.menu.visible
	if mine and engine == null:
		engine = AudioStreamPlayer.new()
		engine.stream = preload("res://scripts/sfx.gd").get_sound("engine")
		engine.volume_db = -14.0
		add_child(engine)
	if engine != null and mine != engine.playing:
		if mine: engine.play()
		else: engine.stop()
	if mine: engine.pitch_scale = 0.8 + absf(speed) / 14.0
	if world and world.driving != self:
		if ai:
			if visible and not world.menu.visible: drive_traffic(delta)
			return
		if police and chasing and not world.menu.visible:
			returning = true
			drive_to(world.player.position, 8.0, delta)
			return
		if police and returning and not chasing:
			if drive_to(home, 1.5, delta) or position.distance_to(home) < 4.0:
				position = home
				rotation.y = home_turn
				returning = false
			return
	var top := nitro_speed if nitro else top_speed
	if braking:
		speed = move_toward(speed, 0.0, 28.0 * delta)
	elif absf(throttle) > 0.08:
		var goal := throttle * (top if throttle > 0 else 7.0)
		speed = move_toward(speed, goal, (accel * 2.0 if signf(goal) != signf(speed) else accel) * delta)
	else:
		speed = move_toward(speed, 0.0, 5.0 * delta)
	rotation.y -= steer * clampf(speed / 6.0, -1.0, 1.0) * turn_rate * delta
	var forward := -global_transform.basis.z
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - 15.0 * delta
	floor_max_angle = deg_to_rad(58.0)
	floor_snap_length = 0.7
	move_and_slide()
	if is_on_wall(): speed = get_real_velocity().dot(forward)
	var big: bool = world.get("br") == true
	var mid := 1200.0 if big else 0.0
	var edge := 955.0 if big else 77.0  # island ka kinara
	position.x = clampf(position.x, mid - edge, mid + edge)
	position.z = clampf(position.z, -edge, edge)
	for w in wheels: w.rotation.x -= speed / wheel_r * delta
	for h in fronts: h.rotation.y = lerp_angle(h.rotation.y, -steer * 0.5, minf(1.0, delta * 10.0))
	tail.emission_energy_multiplier = 3.0 if braking or throttle < -0.1 else 0.5
