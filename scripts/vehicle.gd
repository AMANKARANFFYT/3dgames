extends "res://scripts/car.gd"
# Saari gaadiyan: car, police, sports, jeep, bike, scooter, police bike, auto, bus, truck, ambulance
const Avatar = preload("res://scripts/avatar.gd")
const Batch = preload("res://scripts/batch.gd")
# [naam, takkar ka size, top, nitro, pakad(accel), mod, camera doori, chadhne ki doori, utarne: side, peeche, pahiya]
const SPECS := {
	"car": ["Sedan", Vector3(2.1,1.3,4.5), 15.0, 24.0, 9.0, 1.9, 7.5, 3.6, 1.9, 3.1, 0.43],
	"sports": ["Sports Car", Vector3(2.1,1.1,4.5), 22.0, 34.0, 14.0, 2.1, 7.5, 3.6, 1.9, 3.1, 0.43],
	"jeep": ["Jeep", Vector3(2.2,1.7,3.9), 16.0, 23.0, 10.0, 2.0, 7.5, 3.4, 1.9, 3.0, 0.5],
	"bike": ["Bike", Vector3(0.8,1.3,2.2), 20.0, 30.0, 13.0, 2.4, 5.5, 2.6, 1.2, 2.0, 0.36],
	"scooter": ["Scooter", Vector3(0.8,1.3,1.9), 11.0, 16.0, 8.0, 2.5, 5.0, 2.5, 1.2, 1.8, 0.27],
	"auto": ["Auto Rickshaw", Vector3(1.6,1.9,2.8), 11.0, 16.0, 7.0, 2.4, 6.5, 3.0, 1.6, 2.4, 0.3],
	"bus": ["Bus", Vector3(2.5,3.0,9.0), 12.0, 17.0, 5.0, 1.1, 12.5, 5.6, 2.2, 5.5, 0.55],
	"truck": ["Truck", Vector3(2.5,2.9,7.4), 12.0, 17.0, 5.0, 1.2, 11.5, 4.8, 2.2, 4.7, 0.55],
	"ambulance": ["Ambulance", Vector3(2.2,2.3,4.8), 17.0, 25.0, 9.0, 1.8, 8.5, 3.8, 2.0, 3.3, 0.43],
	"police": ["Police Car", Vector3(2.1,1.3,4.5), 18.0, 28.0, 11.0, 2.0, 7.5, 3.6, 1.9, 3.1, 0.43],
	"police_bike": ["Police Bike", Vector3(0.8,1.3,2.2), 21.0, 31.0, 13.0, 2.4, 5.5, 2.6, 1.2, 2.0, 0.36],
}
const TWO := ["bike", "scooter", "police_bike"]
# jinme driver dikhta hai: kamar kahan baithegi
const SEATS := {"bike": Vector3(0, 0.93, 0.28), "police_bike": Vector3(0, 0.93, 0.28), "scooter": Vector3(0, 0.93, 0.28),
	"jeep": Vector3(-0.42, 1.37, 0.3), "auto": Vector3(0, 1.18, -0.12)}
var frame: Node3D  # do-pahiya: yeh mod par jhukta hai
var rider: Node3D

func setup(what: String) -> void:
	kind = what
	var s: Array = SPECS[what]
	box_size = s[1]
	top_speed = s[2]
	nitro_speed = s[3]
	accel = s[4]
	turn_rate = s[5]
	cam_dist = s[6]
	reach = s[7]
	exit_side = s[8]
	exit_back = s[9]
	wheel_r = s[10]
	police = what == "police" or what == "police_bike"
	blink = police or what == "ambulance"

func build() -> void:
	make_parts()
	optimize()

# build ke baad saare tukde jod do; pahiye, handle aur jhukne wala hissa alag ghoomte rahein
func optimize() -> void:
	var moving: Array = []
	moving.append_array(wheels)
	moving.append_array(fronts)
	var keep: Array = [tail]
	keep.append_array(heads)
	for b in beacons: keep.append(b[0])
	var homes: Array = [self]
	if frame: homes.append(frame)
	homes.append_array(moving)
	for home in homes:
		var list := []
		gather(home, homes, list)
		Batch.merge(home, list, keep)
	for mi in find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = 120.0

func gather(node: Node, stop: Array, list: Array) -> void:
	for child in node.get_children():
		if child in stop: continue
		if child is MeshInstance3D: list.append(child)
		gather(child, stop, list)

func make_parts() -> void:
	match kind:
		"car":
			build_body()
			details(kit_tail())
		"police":
			paint_color = Color("f2f3f5")
			build_body()
			details(kit_tail())
			build_police()
		"sports": build_sports()
		"jeep": build_jeep()
		"bike", "police_bike": build_bike()
		"scooter": build_scooter()
		"auto": build_auto()
		"bus": build_bus()
		"truck": build_truck()
		"ambulance": build_ambulance()

# ---------- chhote helper ----------
func kit_tail() -> Dictionary:  # body ban chuki hai, usi ki tail light rakhni hai
	var keep := tail
	var k := kit()
	tail = keep
	return k

func kit() -> Dictionary:
	tail = material(Color("d51d18"), 0.2, 0.2, 0.5)
	return {"paint": material(paint_color, 0.14, 0.5), "black": material(Color("0e0f12"), 0.55), "glass": material(Color("16232f"), 0.05, 0.9),
		"chrome": material(Color("d9dde3"), 0.18, 0.95), "lamp": material(Color("fff6dc"), 0.1, 0.1, 1.4), "white": material(Color("eef0f2"), 0.5)}

func tube(radius: float, length: float, m: Material, pos: Vector3, parent: Node3D = self) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.radial_segments = 8 if radius < 0.06 else 16
	c.rings = 1
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = length
	return part(c, m, pos, parent)

# a se b tak ek dandi
func rod(a: Vector3, b: Vector3, radius: float, m: Material, parent: Node3D = self) -> void:
	var n := tube(radius, a.distance_to(b), m, (a + b) / 2.0, parent)
	n.quaternion = Quaternion(Vector3.UP, (b - a).normalized())

func ball(size: Vector3, m: Material, pos: Vector3, parent: Node3D = self) -> MeshInstance3D:
	var s := SphereMesh.new()
	var small := maxf(size.x, maxf(size.y, size.z)) < 0.12
	s.radial_segments = 8 if small else 16
	s.rings = 4 if small else 8
	s.radius = 0.5
	s.height = 1.0
	var n := part(s, m, pos, parent)
	n.scale = size
	return n

func roller(pos: Vector3, side: float, k: Dictionary, front: bool, parent: Node3D = self) -> void:
	wheel(pos, side, k.black, k.chrome)
	var hub: Node3D = get_child(get_child_count() - 1)
	hub.scale = Vector3.ONE * (wheel_r / 0.43)
	if front and not hub in fronts: fronts.append(hub)
	if not front: fronts.erase(hub)
	if parent != self: hub.reparent(parent, false)

func writing(text: String, pos: Vector3, turn: float, color: Color, px := 0.004) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = px
	l.modulate = color
	l.outline_size = 8
	l.double_sided = false
	l.position = pos
	l.rotation.y = turn
	add_child(l)

# chikni gol body. keys: [z, neeche, upar, aadhi chaudai], e = kinare kitne chaukor
func hull(keys: Array, m: Material, e := 2.6, parent: Node3D = self, pos := Vector3.ZERO) -> MeshInstance3D:
	var rings := []
	var sides := 20
	for i in keys.size() - 1:
		var p0: Array = keys[maxi(i - 1, 0)]
		var p1: Array = keys[i]
		var p2: Array = keys[i + 1]
		var p3: Array = keys[mini(i + 2, keys.size() - 1)]
		for step in (4 if i < keys.size() - 2 else 5):
			var t := step / 4.0
			var v := []
			for c in 4: v.append(cubic_interpolate(p1[c], p2[c], p0[c], p3[c], t))
			var ring := []
			for k in sides:
				var a := -PI / 2.0 + TAU * k / sides
				var x := signf(cos(a)) * pow(absf(cos(a)), 2.0 / e) * maxf(v[3], 0.002)
				var y := signf(sin(a)) * pow(absf(sin(a)), 2.0 / e) * maxf((v[2] - v[1]) / 2.0, 0.002)
				ring.append(Vector3(x, (v[1] + v[2]) / 2.0 + y, v[0]))
			rings.append(ring)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in rings.size() - 1:
		for k in sides:
			var j := (k + 1) % sides
			for v in [rings[i][k], rings[i + 1][k], rings[i + 1][j], rings[i][k], rings[i + 1][j], rings[i][j]]:
				st.add_vertex(v)
	st.set_smooth_group(-1)
	for end in [0, rings.size() - 1]:
		var mid := Vector3.ZERO
		for v in rings[end]: mid += v
		mid /= sides
		for k in sides:
			var a: Vector3 = rings[end][k]
			var b: Vector3 = rings[end][(k + 1) % sides]
			for v in ([mid, a, b] if end == 0 else [mid, b, a]): st.add_vertex(v)
	st.generate_normals()
	return part(st.commit(), m, pos, parent)

# mud wali pipe (silencer, handle, frame)
func pipe(points: Array, radius: float, m: Material, parent: Node3D = self) -> void:
	for i in points.size() - 1:
		rod(points[i], points[i + 1], radius, m, parent)
		if i > 0: ball(Vector3.ONE * radius * 2.0, m, points[i], parent)

# pahiye ke upar gol patti (mudguard / fender). kon: 0 = aage, 90 = upar, 180 = peeche
func arc(center: Vector3, radius: float, from: float, to: float, width: float, m: StandardMaterial3D, parent: Node3D = self) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var pts := []
	for i in 21:
		var a := deg_to_rad(lerpf(from, to, i / 20.0))
		var row := []
		for j in [[-0.5, -0.035], [-0.3, 0.0], [0.3, 0.0], [0.5, -0.035]]:
			var r: float = radius + j[1]
			row.append(center + Vector3(j[0] * width, sin(a) * r, -cos(a) * r))
		pts.append(row)
	for i in 20:
		for j in 3:
			for v in [pts[i][j], pts[i + 1][j], pts[i + 1][j + 1], pts[i][j], pts[i + 1][j + 1], pts[i][j + 1]]:
				st.add_vertex(v)
	st.generate_normals()
	var two := m.duplicate() as StandardMaterial3D
	two.cull_mode = BaseMaterial3D.CULL_DISABLED
	part(st.commit(), two, Vector3.ZERO, parent)

# alloy pahiya: chauda tyre, rim, teeliyan, brake disc aur caliper
func wheel(pos: Vector3, side: float, black: Material, chrome: Material) -> void:
	var two := kind in TWO
	var hub := Node3D.new()
	hub.position = pos
	add_child(hub)
	var spin := Node3D.new()
	hub.add_child(spin)
	wheels.append(spin)
	if pos.z < 0: fronts.append(hub)
	var width := 0.15 if two else 0.27
	var rubber := material(Color("101012"), 0.86)
	var alloy := material(Color("c9ced6") if kind != "sports" else Color("2a2c31"), 0.22, 0.95)
	var tyre := TorusMesh.new()
	tyre.inner_radius = 0.29
	tyre.outer_radius = 0.43
	tyre.rings = 24
	tyre.ring_segments = 10
	var t := part(tyre, rubber, Vector3.ZERO, spin)
	t.rotation.z = PI / 2
	t.scale = Vector3(1, width / 0.14, 1)
	var lip := TorusMesh.new()
	lip.inner_radius = 0.265
	lip.outer_radius = 0.305
	lip.rings = 24
	lip.ring_segments = 6
	for x in ([-1.0, 1.0] if two else [side]):
		part(lip, alloy, Vector3(x * width * 0.34, 0, 0), spin).rotation.z = PI / 2
	var face := 0.0 if two else side * width * 0.3
	for i in (6 if two else 5):
		var arm := Node3D.new()
		arm.rotation.x = TAU * i / (6.0 if two else 5.0)
		spin.add_child(arm)
		for d in [-0.035, 0.035]:
			rod(Vector3(face, 0.04, d * 0.5), Vector3(face, 0.28, d * 1.5), 0.017, alloy, arm)
	tube(0.075, width * 0.9, alloy, Vector3.ZERO, spin).rotation.z = PI / 2
	var disc := material(Color("7d828b"), 0.35, 0.9)
	if two:
		if pos.z < 0:
			var rotor := TorusMesh.new()
			rotor.inner_radius = 0.13
			rotor.outer_radius = 0.22
			rotor.rings = 16
			rotor.ring_segments = 4
			var r := part(rotor, disc, Vector3(0.075, 0, 0), spin)
			r.rotation.z = PI / 2
			r.scale.y = 0.12
			cube(Vector3(0.05, 0.11, 0.09), material(Color("c4121a"), 0.3, 0.5), Vector3(0.095, 0.05, 0.17), hub)
	else:
		tube(0.27, 0.04, black, Vector3(-side * 0.02, 0, 0), spin).rotation.z = PI / 2
		tube(0.21, 0.03, disc, Vector3(side * 0.015, 0, 0), spin).rotation.z = PI / 2
		cube(Vector3(0.04, 0.12, 0.17), material(Color("c4121a"), 0.3, 0.5), Vector3(side * 0.05, 0.14, 0.1), hub)

# gaadi ke pahiye ke upar ubhra hua fender
func fenders(x: float, y: float, zs: Array, radius: float, m: StandardMaterial3D) -> void:
	for side in [-1.0, 1.0]:
		for z in zs:
			arc(Vector3(side * x, y, z), radius, 8.0, 172.0, 0.2, m)

# sedan / police / sports par baariki: grille, DRL, peeche ki laal patti, darwaze, number plate
func details(k: Dictionary) -> void:
	var dark := material(Color("08090b"), 0.4, 0.3)
	var drl := material(Color("dff4ff"), 0.1, 0.0, 2.2)
	fenders(0.955, 0.43, [-1.45, 1.45], 0.5, dark)
	for i in 4: cube(Vector3(0.74 - i * 0.07, 0.018, 0.04), k.chrome, Vector3(0, 0.62 - i * 0.045, -2.35))
	cube(Vector3(1.3, 0.035, 0.05), tail, Vector3(0, 0.9 if kind != "sports" else 0.86, 2.31))
	for x in [-1.0, 1.0]:
		cube(Vector3(0.32, 0.025, 0.05), drl, Vector3(x * 0.6, 0.62, -2.32)).rotation.y = -x * 0.22
		for z in [-0.55, 0.65]:
			cube(Vector3(0.012, 0.5, 0.015), dark, Vector3(x * 1.036, 0.66, z))
		cube(Vector3(0.035, 0.04, 0.18), k.chrome, Vector3(x * 1.04, 0.9, 0.95))
		cube(Vector3(0.025, 0.09, 2.2), dark, Vector3(x * 1.01, 0.38, 0))
		if kind != "sports":
			rod(Vector3(x * 0.79, 1.0, 0.28), Vector3(x * 0.64, 1.52, 0.2), 0.035, dark)
	plate(Vector3(0, 0.62, 2.345), 0.0)
	plate(Vector3(0, 0.44, -2.355), PI)

func plate(pos: Vector3, turn: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = turn
	add_child(n)
	cube(Vector3(0.56, 0.15, 0.02), material(Color("f5f6f2"), 0.5), Vector3.ZERO, n)
	var l := Label3D.new()
	l.text = "PC 01 AB 2026"
	l.font_size = 40
	l.pixel_size = 0.0021
	l.modulate = Color("111216")
	l.outline_size = 0
	l.double_sided = false
	l.position.z = 0.013
	n.add_child(l)

# ---------- gaadiyan ----------
func build_sports() -> void:
	var k := kit()
	var carbon := material(Color("121316"), 0.3, 0.6)
	part(loft([Vector4(-2.35,0.34,0.5,0.72), Vector4(-2.1,0.25,0.6,0.99), Vector4(-1.45,0.25,0.84,1.07), Vector4(-0.6,0.25,0.8,0.98),
		Vector4(0.6,0.25,0.86,1.0), Vector4(1.45,0.25,1.02,1.1), Vector4(2.1,0.28,0.96,1.03), Vector4(2.3,0.45,0.86,0.86)], 0.8, 40, true), k.paint, Vector3.ZERO)
	hull([[-0.95, 0.72, 0.84, 0.5], [-0.3, 0.74, 1.14, 0.72], [0.35, 0.78, 1.28, 0.74], [1.0, 0.8, 1.2, 0.68], [1.75, 0.84, 0.96, 0.4]], k.glass, 2.4)
	hull([[-0.1, 1.2, 1.245, 0.3], [0.4, 1.255, 1.3, 0.48], [1.0, 1.17, 1.225, 0.36]], k.paint, 2.4)
	cube(Vector3(1.6, 0.34, 4.0), k.black, Vector3(0, 0.42, 0))
	cube(Vector3(2.05, 0.05, 0.45), carbon, Vector3(0, 0.27, -2.2))  # aage ka splitter
	hull([[1.95, 1.26, 1.32, 1.02], [2.15, 1.27, 1.34, 1.04], [2.38, 1.3, 1.33, 1.0]], carbon, 4.0)  # spoiler
	for x in [-1.0, 1.0]:
		cube(Vector3(0.05, 0.36, 0.22), carbon, Vector3(x * 0.6, 1.11, 2.14))
		cube(Vector3(0.03, 0.2, 0.4), carbon, Vector3(x * 1.02, 1.3, 2.17))
		cube(Vector3(0.44, 0.07, 0.14), k.lamp, Vector3(x * 0.6, 0.6, -2.23)).rotation.y = -x * 0.3
		cube(Vector3(0.05, 0.22, 0.6), carbon, Vector3(x * 1.04, 0.6, 0.75))  # side vent
		cube(Vector3(0.6, 0.07, 0.08), tail, Vector3(x * 0.5, 0.78, 2.31))
		tube(0.1, 0.2, k.chrome, Vector3(x * 0.45, 0.42, 2.27)).rotation.x = PI / 2
		tube(0.07, 0.21, k.black, Vector3(x * 0.45, 0.42, 2.28)).rotation.x = PI / 2
		ball(Vector3(0.28, 0.13, 0.18), k.paint, Vector3(x * 1.12, 1.0, -0.6))
		rod(Vector3(x * 0.95, 0.9, -0.6), Vector3(x * 1.1, 0.99, -0.6), 0.025, carbon)
		for z in [-1.45, 1.45]:
			roller(Vector3(x * 0.95, 0.43, z), x, k, z < 0)
	for i in 5: cube(Vector3(0.03, 0.16, 0.24), carbon, Vector3(-0.56 + i * 0.28, 0.34, 2.2))
	details(k)

func build_jeep() -> void:
	var k := kit()
	hull([[-1.85, 0.62, 1.1, 0.9], [-1.7, 0.6, 1.14, 0.95], [1.7, 0.6, 1.14, 0.95], [1.85, 0.64, 1.1, 0.9]], k.paint, 7.0)
	hull([[-1.82, 1.05, 1.36, 0.62], [-1.5, 1.05, 1.47, 0.72], [-0.6, 1.05, 1.52, 0.8]], k.paint, 4.5)
	cube(Vector3(1.0, 0.38, 0.06), k.black, Vector3(0, 1.18, -1.86))
	for i in 7: cube(Vector3(0.055, 0.36, 0.03), k.chrome, Vector3(-0.39 + i * 0.13, 1.18, -1.9))
	for x in [-1.0, 1.0]:
		rod(Vector3(x * 0.86, 1.1, -0.55), Vector3(x * 0.84, 2.0, -0.42), 0.05, k.black)
		rod(Vector3(x * 0.87, 1.1, 0.75), Vector3(x * 0.84, 2.0, 0.75), 0.07, k.black)
		pipe([Vector3(x * 0.84, 2.0, -0.42), Vector3(x * 0.84, 2.02, 0.75), Vector3(x * 0.84, 1.55, 1.45), Vector3(x * 0.87, 1.1, 1.75)], 0.05, k.black)
		hull([[0.12, 1.1, 1.24, 0.26], [0.45, 1.08, 1.26, 0.26]], k.black, 4.0, self, Vector3(x * 0.42, 0, 0))
		hull([[0.42, 1.2, 1.78, 0.25], [0.56, 1.2, 1.74, 0.23]], k.black, 4.0, self, Vector3(x * 0.42, 0, 0))
		ball(Vector3(0.24, 0.24, 0.1), k.chrome, Vector3(x * 0.68, 1.18, -1.84))
		ball(Vector3(0.18, 0.18, 0.1), k.lamp, Vector3(x * 0.68, 1.18, -1.88))
		cube(Vector3(0.16, 0.2, 0.06), tail, Vector3(x * 0.76, 0.98, 1.86))
		pipe([Vector3(x * 1.05, 0.55, -0.7), Vector3(x * 1.12, 0.45, -0.55), Vector3(x * 1.12, 0.45, 0.55), Vector3(x * 1.05, 0.55, 0.7)], 0.055, k.chrome)
		rod(Vector3(x * 0.95, 1.5, -0.55), Vector3(x * 1.14, 1.55, -0.62), 0.02, k.black)
		cube(Vector3(0.1, 0.2, 0.05), k.black, Vector3(x * 1.16, 1.58, -0.62))
		for z in [-1.25, 1.25]:
			arc(Vector3(x * 1.02, 0.5, z), 0.62, 15.0, 165.0, 0.42, k.black)
			roller(Vector3(x * 1.0, 0.5, z), x, k, z < 0)
		for i in 2:
			ball(Vector3(0.2, 0.2, 0.12), k.lamp, Vector3(x * (0.2 + i * 0.34), 2.14, -0.45))
	cube(Vector3(1.75, 0.07, 0.07), k.black, Vector3(0, 2.0, -0.42))
	hull([[-0.45, 2.02, 2.09, 0.84], [0.75, 2.04, 2.12, 0.86]], k.black, 6.0)
	var wind := material(Color(0.5, 0.75, 0.9, 0.3), 0.05, 0.3)
	wind.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cube(Vector3(1.66, 0.5, 0.03), wind, Vector3(0, 1.74, -0.48)).rotation.x = 0.14
	var steer_wheel := TorusMesh.new()
	steer_wheel.inner_radius = 0.15
	steer_wheel.outer_radius = 0.19
	steer_wheel.rings = 20
	steer_wheel.ring_segments = 6
	part(steer_wheel, k.black, Vector3(-0.42, 1.55, -0.28)).rotation.x = 1.1
	var spare := TorusMesh.new()
	spare.inner_radius = 0.22
	spare.outer_radius = 0.45
	spare.rings = 20
	spare.ring_segments = 10
	part(spare, material(Color("101012"), 0.9), Vector3(0, 1.05, 1.98)).rotation.x = PI / 2
	tube(0.22, 0.16, k.chrome, Vector3(0, 1.05, 1.98)).rotation.x = PI / 2
	pipe([Vector3(-0.8, 0.55, -1.9), Vector3(-0.55, 0.6, -2.06), Vector3(0.55, 0.6, -2.06), Vector3(0.8, 0.55, -1.9)], 0.06, k.chrome)
	pipe([Vector3(-0.4, 0.6, -2.06), Vector3(-0.35, 1.2, -2.0), Vector3(0.35, 1.2, -2.0), Vector3(0.4, 0.6, -2.06)], 0.04, k.black)
	plate(Vector3(0, 0.78, -1.87), PI)
	plate(Vector3(0, 0.75, 1.87), 0.0)

func build_bike() -> void:
	var k := kit()
	var police_one := kind == "police_bike"
	if police_one:
		paint_color = Color("f2f3f5")
		k.paint = material(paint_color, 0.18, 0.4)
	var accent := material(Color("12306e") if police_one else Color("f1f2f4"), 0.2, 0.5)
	var gold := material(Color("d6a43a"), 0.2, 0.95)
	var metal := material(Color("8b9098"), 0.3, 0.9)
	var seat := material(Color("141416"), 0.75)
	frame = Node3D.new()
	add_child(frame)
	var r := wheel_r
	roller(Vector3(0, r, -0.76), 1.0, k, true, frame)
	roller(Vector3(0, r, 0.72), 1.0, k, false, frame)
	for x in [-1.0, 1.0]:
		rod(Vector3(x * 0.11, r, -0.76), Vector3(x * 0.11, 0.72, -0.6), 0.028, k.chrome, frame)  # sunehra USD fork
		rod(Vector3(x * 0.11, 0.7, -0.61), Vector3(x * 0.11, 1.06, -0.45), 0.045, gold, frame)
		rod(Vector3(x * 0.1, r, 0.72), Vector3(x * 0.11, 0.52, 0.08), 0.04, metal, frame)  # swingarm
		pipe([Vector3(x * 0.1, 0.98, -0.42), Vector3(x * 0.19, 0.72, -0.05), Vector3(x * 0.15, 0.55, 0.22), Vector3(x * 0.12, 0.82, 0.6)], 0.028, k.black, frame)
		ball(Vector3(0.14, 0.2, 0.2), metal, Vector3(x * 0.15, 0.45, -0.04), frame)
		ball(Vector3(0.1, 0.12, 0.12), k.chrome, Vector3(x * 0.2, 0.45, -0.04), frame)
		rod(Vector3(x * 0.12, 0.48, 0.2), Vector3(x * 0.27, 0.47, 0.2), 0.022, k.chrome, frame)  # footrest
	# engine: do cylinder, hawa wale fin
	hull([[-0.3, 0.32, 0.5, 0.1], [-0.15, 0.28, 0.6, 0.15], [0.14, 0.3, 0.6, 0.15], [0.24, 0.38, 0.52, 0.1]], k.black, 3.0, frame)
	for i in 6:
		cube(Vector3(0.32, 0.014, 0.24 - i * 0.012), metal, Vector3(0, 0.56 + i * 0.032, -0.14 - i * 0.012), frame)
	tube(0.085, 0.24, k.black, Vector3(0, 0.66, -0.16), frame).rotation.x = -0.35
	# tanki
	hull([[-0.48, 0.82, 0.95, 0.09], [-0.34, 0.74, 1.08, 0.2], [-0.12, 0.73, 1.11, 0.215], [0.06, 0.76, 1.0, 0.16], [0.18, 0.77, 0.87, 0.1]], k.paint, 2.3, frame)
	hull([[-0.4, 1.02, 1.085, 0.02], [-0.15, 1.09, 1.125, 0.05], [0.02, 1.0, 1.04, 0.03]], accent, 2.0, frame)
	tube(0.045, 0.025, k.chrome, Vector3(0, 1.12, -0.2), frame)
	# aage ki fairing, headlight aur sheesha
	hull([[-0.86, 0.84, 0.96, 0.05], [-0.76, 0.76, 1.08, 0.15], [-0.6, 0.7, 1.13, 0.2], [-0.45, 0.72, 1.08, 0.21], [-0.34, 0.78, 0.98, 0.18]], k.paint, 2.4, frame)
	hull([[-0.885, 0.87, 0.94, 0.04], [-0.82, 0.85, 0.99, 0.11], [-0.78, 0.86, 0.98, 0.09]], k.lamp, 2.2, frame)
	var visor := material(Color(0.25, 0.4, 0.55, 0.45), 0.05, 0.6)
	visor.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hull([[-0.72, 1.07, 1.1, 0.13], [-0.58, 1.1, 1.24, 0.12], [-0.5, 1.12, 1.28, 0.07]], visor, 2.2, frame)
	# side panel aur neeche ka cowl
	for x in [-1.0, 1.0]:
		hull([[-0.58, 0.72, 0.94, 0.012], [-0.4, 0.5, 0.98, 0.03], [-0.18, 0.62, 0.86, 0.022], [0.0, 0.72, 0.8, 0.01]], k.paint, 3.0, frame, Vector3(x * 0.2, 0, 0))
		cube(Vector3(0.012, 0.035, 0.34), accent, Vector3(x * 0.233, 0.82, -0.34), frame).rotation.x = -0.25
		hull([[0.14, 0.62, 0.86, 0.012], [0.4, 0.68, 0.9, 0.03], [0.62, 0.8, 0.92, 0.01]], k.paint, 3.0, frame, Vector3(x * 0.13, 0, 0))
	hull([[-0.34, 0.24, 0.34, 0.03], [-0.16, 0.2, 0.34, 0.14], [0.14, 0.22, 0.34, 0.13], [0.26, 0.28, 0.36, 0.05]], k.paint, 3.0, frame)
	# seat aur uthi hui poonch
	hull([[0.08, 0.76, 0.87, 0.11], [0.28, 0.74, 0.85, 0.16], [0.46, 0.79, 0.9, 0.13], [0.56, 0.84, 0.96, 0.11]], seat, 3.0, frame)
	hull([[0.48, 0.79, 0.95, 0.13], [0.72, 0.85, 1.05, 0.14], [0.96, 0.95, 1.06, 0.08], [1.08, 1.0, 1.04, 0.02]], k.paint, 2.6, frame)
	hull([[0.58, 0.98, 1.075, 0.08], [0.76, 1.02, 1.09, 0.08], [0.92, 1.03, 1.075, 0.03]], seat, 3.0, frame)
	cube(Vector3(0.12, 0.05, 0.04), tail, Vector3(0, 0.99, 1.08), frame)
	rod(Vector3(0, 0.92, 0.95), Vector3(0, 0.62, 1.17), 0.018, k.black, frame)
	cube(Vector3(0.22, 0.12, 0.012), k.white, Vector3(0, 0.62, 1.18), frame).rotation.x = -0.3
	var orange := material(Color("ff8a10"), 0.2, 0.1, 1.2)
	# mudguard
	arc(Vector3(0, r, -0.76), r + 0.055, 35.0, 135.0, 0.19, k.paint, frame)
	arc(Vector3(0, r, 0.72), r + 0.07, 55.0, 125.0, 0.2, k.black, frame)
	# handle, sheeshe, indicator
	for x in [-1.0, 1.0]:
		pipe([Vector3(x * 0.1, 1.07, -0.44), Vector3(x * 0.24, 1.11, -0.4), Vector3(x * 0.38, 1.1, -0.36)], 0.022, k.chrome, frame)
		rod(Vector3(x * 0.3, 1.107, -0.38), Vector3(x * 0.42, 1.098, -0.35), 0.033, seat, frame)
		pipe([Vector3(x * 0.16, 1.08, -0.56), Vector3(x * 0.3, 1.2, -0.52), Vector3(x * 0.36, 1.25, -0.5)], 0.012, k.black, frame)
		hull([[-0.53, 1.22, 1.3, 0.045], [-0.48, 1.21, 1.32, 0.075]], k.black, 2.5, frame, Vector3(x * 0.39, 0, 0))
		ball(Vector3(0.07, 0.045, 0.11), orange, Vector3(x * 0.22, 0.9, -0.68), frame)
		ball(Vector3(0.06, 0.04, 0.08), orange, Vector3(x * 0.15, 0.9, 0.95), frame)
	# silencer: engine se ghoom kar peeche upar
	pipe([Vector3(0.06, 0.45, -0.28), Vector3(0.14, 0.27, -0.24), Vector3(0.18, 0.25, 0.15), Vector3(0.21, 0.42, 0.55)], 0.033, k.chrome, frame)
	rod(Vector3(0.21, 0.42, 0.55), Vector3(0.23, 0.62, 1.0), 0.075, metal, frame)
	rod(Vector3(0.229, 0.615, 0.99), Vector3(0.233, 0.65, 1.06), 0.06, k.black, frame)
	rod(Vector3(-0.09, 0.45, 0.06), Vector3(-0.09, r + 0.06, 0.72), 0.012, k.black, frame)  # chain
	rod(Vector3(-0.09, 0.34, 0.06), Vector3(-0.09, r - 0.07, 0.72), 0.012, k.black, frame)
	if police_one:
		for x in [-1.0, 1.0]:
			beacon(x, Vector3(x * 0.2, 1.17, 0.88), Vector3(0.13, 0.12, 0.13), frame)
			rod(Vector3(x * 0.14, 0.95, 0.85), Vector3(x * 0.2, 1.11, 0.88), 0.018, k.black, frame)
			hull([[0.45, 0.58, 0.86, 0.06], [0.55, 0.54, 0.9, 0.1], [0.92, 0.58, 0.9, 0.09], [1.0, 0.66, 0.84, 0.04]], k.paint, 4.0, frame, Vector3(x * 0.27, 0, 0))
		writing("POLICE", Vector3(0.375, 0.73, 0.73), PI / 2, Color("12306e"), 0.0022)
		writing("POLICE", Vector3(-0.375, 0.73, 0.73), -PI / 2, Color("12306e"), 0.0022)
		add_siren()

func build_scooter() -> void:
	var k := kit()
	var seat := material(Color("2a1a12"), 0.7)
	frame = Node3D.new()
	add_child(frame)
	var r := wheel_r
	roller(Vector3(0, r, -0.68), 1.0, k, true, frame)
	roller(Vector3(0, r, 0.6), 1.0, k, false, frame)
	hull([[-0.5, 0.27, 0.36, 0.16], [-0.3, 0.26, 0.35, 0.22], [0.1, 0.26, 0.36, 0.22]], k.black, 5.0, frame)
	hull([[0.0, 0.3, 0.52, 0.14], [0.2, 0.3, 0.76, 0.24], [0.55, 0.36, 0.82, 0.27], [0.85, 0.48, 0.8, 0.19], [1.0, 0.6, 0.72, 0.05]], k.paint, 2.4, frame)
	for x in [-1.0, 1.0]:
		hull([[0.25, 0.53, 0.56, 0.005], [0.55, 0.57, 0.61, 0.012], [0.85, 0.62, 0.64, 0.004]], k.chrome, 2.0, frame, Vector3(x * 0.265, 0, 0))
	var front := Node3D.new()
	front.position = Vector3(0, 0.3, -0.5)
	front.rotation.x = 0.24
	frame.add_child(front)
	hull([[-0.09, 0.02, 0.62, 0.08], [-0.03, 0.0, 0.74, 0.22], [0.04, 0.02, 0.72, 0.21]], k.paint, 3.0, front)
	rod(Vector3(0, 0.45, -0.1), Vector3(0, 0.66, -0.1), 0.02, k.chrome, front)
	hull([[0.1, 0.8, 0.86, 0.1], [0.3, 0.79, 0.88, 0.17], [0.62, 0.8, 0.9, 0.16], [0.78, 0.83, 0.89, 0.07]], seat, 3.0, frame)
	for x in [-1.0, 1.0]:
		rod(Vector3(x * 0.07, r, -0.68), Vector3(x * 0.07, 0.62, -0.56), 0.03, k.chrome, frame)
		pipe([Vector3(x * 0.05, 1.1, -0.47), Vector3(x * 0.34, 1.13, -0.42)], 0.022, k.chrome, frame)
		rod(Vector3(x * 0.25, 1.125, -0.433), Vector3(x * 0.37, 1.133, -0.415), 0.032, seat, frame)
		rod(Vector3(x * 0.2, 1.12, -0.45), Vector3(x * 0.29, 1.3, -0.46), 0.01, k.chrome, frame)
		ball(Vector3(0.13, 0.1, 0.035), k.chrome, Vector3(x * 0.3, 1.32, -0.46), frame)
		pipe([Vector3(x * 0.12, 0.85, 0.82), Vector3(x * 0.14, 0.93, 0.97), Vector3(0, 0.93, 1.02)], 0.018, k.chrome, frame)
	rod(Vector3(0, 0.62, -0.56), Vector3(0, 1.06, -0.47), 0.045, k.paint, frame)
	hull([[-0.64, 1.04, 1.16, 0.07], [-0.55, 0.99, 1.2, 0.15], [-0.43, 1.02, 1.18, 0.13]], k.paint, 2.4, frame)
	ball(Vector3(0.17, 0.15, 0.08), k.lamp, Vector3(0, 1.09, -0.64), frame)
	arc(Vector3(0, r, -0.68), r + 0.045, 25.0, 155.0, 0.18, k.paint, frame)
	ball(Vector3(0.18, 0.1, 0.07), tail, Vector3(0, 0.66, 1.0), frame)
	rod(Vector3(0.17, r, 0.45), Vector3(0.2, r + 0.1, 0.95), 0.055, k.chrome, frame)

func build_auto() -> void:
	var k := kit()
	var yellow := material(Color("f4bd16"), 0.22, 0.35)
	var green := material(Color("116d34"), 0.22, 0.35)
	hull([[-0.55, 0.36, 0.98, 0.68], [-0.45, 0.34, 1.0, 0.73], [1.28, 0.34, 1.0, 0.73], [1.36, 0.4, 0.94, 0.68]], green, 6.0)
	hull([[-1.33, 0.56, 0.8, 0.14], [-1.2, 0.46, 0.98, 0.3], [-0.95, 0.4, 1.08, 0.4], [-0.55, 0.38, 1.04, 0.56]], green, 2.8)
	hull([[-0.98, 1.72, 1.82, 0.45], [-0.8, 1.76, 1.96, 0.7], [0.2, 1.8, 2.04, 0.78], [1.15, 1.76, 2.0, 0.76], [1.36, 1.68, 1.9, 0.68]], yellow, 3.5)
	hull([[1.2, 0.95, 1.8, 0.7], [1.34, 0.98, 1.78, 0.68]], yellow, 6.0)
	cube(Vector3(0.62, 0.32, 0.03), k.glass, Vector3(0, 1.5, 1.35))
	var wind := material(Color(0.4, 0.65, 0.85, 0.4), 0.05, 0.4)
	wind.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cube(Vector3(0.98, 0.62, 0.03), wind, Vector3(0, 1.43, -0.88)).rotation.x = 0.1
	hull([[0.62, 0.98, 1.14, 0.62], [1.02, 1.0, 1.16, 0.62]], material(Color("7a1f16"), 0.6), 4.0)
	hull([[1.0, 1.1, 1.62, 0.62], [1.14, 1.12, 1.6, 0.6]], material(Color("7a1f16"), 0.6), 4.0)
	hull([[-0.28, 1.0, 1.1, 0.24], [0.02, 1.0, 1.1, 0.24]], k.black, 4.0)  # driver seat
	ball(Vector3(0.28, 0.24, 0.12), k.chrome, Vector3(0, 0.86, -1.31))
	ball(Vector3(0.21, 0.18, 0.12), k.lamp, Vector3(0, 0.86, -1.35))
	rod(Vector3(-0.28, 1.15, -0.7), Vector3(0.28, 1.15, -0.7), 0.022, k.black)
	for x in [-1.0, 1.0]:
		rod(Vector3(x * 0.5, 0.98, -0.82), Vector3(x * 0.48, 1.8, -0.9), 0.03, k.black)
		rod(Vector3(x * 0.71, 0.98, 0.28), Vector3(x * 0.72, 1.84, 0.28), 0.028, k.black)
		rod(Vector3(x * 0.71, 0.98, 1.26), Vector3(x * 0.72, 1.82, 1.26), 0.035, k.black)
		cube(Vector3(0.012, 0.07, 1.8), yellow, Vector3(x * 0.732, 0.82, 0.4))
		cube(Vector3(0.14, 0.2, 0.05), tail, Vector3(x * 0.55, 0.65, 1.37))
		pipe([Vector3(x * 0.5, 1.42, -0.86), Vector3(x * 0.8, 1.45, -0.9)], 0.014, k.black)
		cube(Vector3(0.1, 0.14, 0.035), k.chrome, Vector3(x * 0.83, 1.46, -0.9))
		arc(Vector3(x * 0.7, wheel_r, 0.85), wheel_r + 0.07, 15.0, 165.0, 0.22, k.black)
		roller(Vector3(x * 0.68, wheel_r, 0.85), x, k, false)
	roller(Vector3(0, wheel_r, -1.05), 1.0, k, true)
	arc(Vector3(0, wheel_r, -1.05), wheel_r + 0.06, 30.0, 150.0, 0.24, green)
	writing("AUTO", Vector3(0, 1.62, 1.39), 0.0, Color("116d34"))
	plate(Vector3(0, 0.6, 1.385), 0.0)

func build_bus() -> void:
	var k := kit()
	var body := material(paint_color, 0.18, 0.5)
	var roof := material(Color("eef0f4"), 0.25, 0.3)
	hull([[-4.5, 0.62, 1.65, 1.1], [-4.38, 0.52, 1.72, 1.23], [4.38, 0.52, 1.72, 1.23], [4.5, 0.62, 1.65, 1.12]], body, 9.0)
	hull([[-4.46, 1.66, 2.74, 1.08], [-4.3, 1.66, 2.8, 1.2], [4.32, 1.66, 2.8, 1.2], [4.44, 1.66, 2.74, 1.1]], k.glass, 10.0)
	hull([[-4.48, 2.74, 2.96, 1.06], [-4.25, 2.74, 3.08, 1.23], [4.3, 2.74, 3.08, 1.23], [4.48, 2.74, 2.98, 1.1]], roof, 5.0)
	hull([[-1.5, 3.04, 3.22, 0.7], [-1.2, 3.04, 3.26, 0.8], [1.6, 3.04, 3.26, 0.8], [1.9, 3.04, 3.22, 0.7]], roof, 4.0)  # AC
	for x in [-1.0, 1.0]:
		for i in 7: cube(Vector3(0.03, 1.1, 0.09), k.black, Vector3(x * 1.215, 2.22, -3.3 + i * 1.12))
		cube(Vector3(0.02, 0.1, 8.7), k.chrome, Vector3(x * 1.24, 1.66, 0))
		cube(Vector3(0.015, 0.12, 8.6), material(Color("ffd24a"), 0.3, 0.5), Vector3(x * 1.238, 0.8, 0))
		writing("IG ARENA TRANSPORT", Vector3(x * 1.25, 1.3, 0), x * PI / 2, Color.WHITE, 0.005)
		cube(Vector3(0.4, 0.16, 0.06), k.lamp, Vector3(x * 0.78, 1.0, -4.52))
		cube(Vector3(0.18, 0.45, 0.06), tail, Vector3(x * 0.96, 1.15, 4.51))
		pipe([Vector3(x * 1.15, 2.55, -4.4), Vector3(x * 1.42, 2.55, -4.66), Vector3(x * 1.42, 2.15, -4.68)], 0.03, k.black)
		cube(Vector3(0.14, 0.4, 0.08), k.black, Vector3(x * 1.42, 2.02, -4.68))
		for z in [-3.0, 2.2, 3.4]:
			arc(Vector3(x * 1.2, wheel_r, z), wheel_r + 0.06, 8.0, 172.0, 0.12, k.black)
			roller(Vector3(x * 1.13, wheel_r, z), x, k, z < 0)
	for z in [-3.75, -2.75]: cube(Vector3(0.02, 2.1, 0.06), k.chrome, Vector3(-1.245, 1.65, z))
	cube(Vector3(0.03, 0.06, 2.1), k.chrome, Vector3(0, 1.65, -4.5)).rotation.y = PI / 2
	cube(Vector3(0.06, 1.05, 0.02), k.black, Vector3(0, 2.22, -4.47))
	cube(Vector3(1.7, 0.28, 0.05), k.black, Vector3(0, 2.86, -4.5))
	writing("CITY BUS  42", Vector3(0, 2.86, -4.54), PI, Color("ffd24a"))
	for i in 5: cube(Vector3(1.0, 0.035, 0.03), k.chrome, Vector3(0, 0.9 + i * 0.09, -4.52))
	plate(Vector3(0, 0.7, -4.53), PI)
	plate(Vector3(0, 0.85, 4.53), 0.0)

func build_truck() -> void:
	var k := kit()
	var cargo := material(Color("c65a14"), 0.45, 0.15)
	var deco := material(Color("126b5b"), 0.3, 0.3)
	var gold := material(Color("ffc83a"), 0.22, 0.8)
	hull([[-3.66, 0.9, 1.6, 1.08], [-3.55, 0.85, 1.66, 1.2], [-1.75, 0.85, 1.66, 1.2]], k.paint, 7.0)
	hull([[-3.55, 1.6, 2.3, 1.05], [-3.38, 1.6, 2.42, 1.17], [-1.75, 1.6, 2.44, 1.18]], k.glass, 8.0)
	hull([[-3.62, 2.34, 2.52, 1.05], [-3.4, 2.34, 2.66, 1.21], [-1.72, 2.34, 2.68, 1.21]], k.paint, 4.5)
	hull([[-3.3, 2.64, 2.8, 0.9], [-1.75, 2.66, 3.02, 1.15]], deco, 5.0)
	writing("★ PREMIUM GOODS ★", Vector3(0, 2.72, -3.36), PI, Color("ffe27a"), 0.0035)
	cube(Vector3(0.07, 0.8, 0.03), k.paint, Vector3(0, 2.0, -3.57))
	cube(Vector3(1.6, 0.25, 6.9), k.black, Vector3(0, 0.75, 0))
	cube(Vector3(2.42, 1.75, 4.8), cargo, Vector3(0, 1.8, 1.1))
	for y in [0.98, 1.72, 2.66]: cube(Vector3(2.5, 0.09, 4.86), gold, Vector3(0, y, 1.1))
	for x in [-1.0, 1.0]:
		for i in 7: cube(Vector3(0.06, 1.75, 0.07), deco, Vector3(x * 1.23, 1.8, -1.25 + i * 0.78))
		cube(Vector3(0.02, 0.5, 3.4), deco, Vector3(x * 1.25, 2.18, 1.1))
		writing("★  JAI HIND  ★", Vector3(x * 1.27, 2.18, 1.1), x * PI / 2, Color("ffe27a"), 0.006)
		cube(Vector3(0.02, 0.1, 1.4), gold, Vector3(x * 1.21, 1.45, -2.65))
		ball(Vector3(0.3, 0.3, 0.12), k.chrome, Vector3(x * 0.82, 1.12, -3.66))
		ball(Vector3(0.22, 0.22, 0.12), k.lamp, Vector3(x * 0.82, 1.12, -3.7))
		cube(Vector3(0.24, 0.18, 0.06), tail, Vector3(x * 0.9, 0.9, 3.52))
		pipe([Vector3(x * 1.17, 2.2, -3.4), Vector3(x * 1.45, 2.2, -3.62), Vector3(x * 1.45, 1.75, -3.64)], 0.03, k.black)
		cube(Vector3(0.14, 0.36, 0.08), k.black, Vector3(x * 1.45, 1.65, -3.64))
		for z in [-2.6, 1.6, 2.8]:
			arc(Vector3(x * 1.18, wheel_r, z), wheel_r + 0.09, 10.0, 170.0, 0.28, k.black)
			roller(Vector3(x * 1.1, wheel_r, z), x, k, z < 0)
	cube(Vector3(1.1, 0.5, 0.05), k.black, Vector3(0, 1.18, -3.66))
	for i in 5: cube(Vector3(1.05, 0.035, 0.03), k.chrome, Vector3(0, 0.99 + i * 0.1, -3.7))
	pipe([Vector3(-1.2, 0.72, -3.4), Vector3(-1.0, 0.72, -3.78), Vector3(1.0, 0.72, -3.78), Vector3(1.2, 0.72, -3.4)], 0.11, k.chrome)
	writing("HORN OK PLEASE", Vector3(0, 1.4, 3.56), 0.0, Color("ffe27a"), 0.0045)
	plate(Vector3(0, 0.75, 3.53), 0.0)
	plate(Vector3(0, 0.72, -3.9), PI)

func build_ambulance() -> void:
	var k := kit()
	var white := material(Color("f4f5f7"), 0.16, 0.35)
	var red := material(Color("d0211c"), 0.3, 0.2)
	hull([[-0.95, 0.6, 2.2, 1.0], [-0.8, 0.55, 2.3, 1.08], [2.22, 0.55, 2.3, 1.08], [2.32, 0.65, 2.22, 1.0]], white, 8.0)
	hull([[-2.36, 0.62, 0.98, 0.8], [-2.2, 0.55, 1.14, 0.98], [-1.5, 0.55, 1.34, 1.05], [-0.9, 0.55, 1.38, 1.06]], white, 4.5)
	hull([[-1.68, 1.28, 1.4, 0.86], [-1.3, 1.28, 1.98, 0.93], [-0.9, 1.28, 2.14, 0.96]], k.glass, 6.0)
	hull([[-1.42, 1.86, 1.96, 0.8], [-1.15, 2.02, 2.18, 0.94], [-0.9, 2.14, 2.28, 0.98]], white, 5.0)
	cube(Vector3(2.19, 0.2, 3.1), red, Vector3(0, 1.1, 0.7))
	for x in [-1.0, 1.0]:
		cube(Vector3(0.03, 0.62, 0.2), red, Vector3(x * 1.09, 1.72, 0.7))
		cube(Vector3(0.03, 0.2, 0.62), red, Vector3(x * 1.09, 1.72, 0.7))
		cube(Vector3(0.03, 0.4, 0.55), k.glass, Vector3(x * 1.085, 1.82, -0.35))
		writing("AMBULANCE  102", Vector3(x * 1.11, 0.85, 0.75), x * PI / 2, Color("d0211c"), 0.0045)
		cube(Vector3(0.34, 0.14, 0.08), k.lamp, Vector3(x * 0.64, 0.93, -2.33))
		cube(Vector3(0.14, 0.45, 0.06), tail, Vector3(x * 0.92, 1.1, 2.33))
		beacon(x, Vector3(x * 0.45, 2.38, -0.6), Vector3(0.55, 0.16, 0.3))
		rod(Vector3(x * 1.05, 1.5, -1.15), Vector3(x * 1.27, 1.55, -1.25), 0.025, k.black)
		cube(Vector3(0.12, 0.28, 0.08), k.black, Vector3(x * 1.3, 1.57, -1.26))
		for z in [-1.5, 1.5]:
			arc(Vector3(x * 1.03, 0.43, z), 0.5, 8.0, 172.0, 0.2, k.black)
			roller(Vector3(x * 0.97, 0.43, z), x, k, z < 0)
	cube(Vector3(0.03, 1.5, 0.02), k.black, Vector3(0, 1.4, 2.33))
	for i in 3: cube(Vector3(0.7, 0.03, 0.04), k.chrome, Vector3(0, 0.72 + i * 0.08, -2.36))
	writing("AMBULANCE", Vector3(0, 2.0, 2.35), 0.0, Color("d0211c"), 0.004)
	plate(Vector3(0, 0.75, 2.34), 0.0)
	plate(Vector3(0, 0.62, -2.38), PI)
	add_siren()

# ---------- do-pahiya par baitha sawaar ----------
func set_rider(look: int) -> void:
	if rider:
		rider.free()
		rider = null
		if frame: frame.rotation.z = 0.0
	if look < 0 or not SEATS.has(kind): return
	var on: Node3D = frame if kind in TWO else self
	rider = Avatar.new()
	rider.look = look
	on.add_child(rider)
	rider.set_process(false)
	rider.shade.hide()  # gaadi ke andar zameen wali parchhai nahi
	rider.clip = "idle"
	rider.mocap(1.0)
	var skel: Skeleton3D = rider.target
	var inv := skel.global_basis.orthonormalized().inverse()
	var turn := global_basis.orthonormalized()
	var front := (inv * (turn * Vector3.FORWARD)).normalized()
	var up := (inv * Vector3.UP).normalized()
	var right := front.cross(up).normalized()
	var spine := skel.find_bone("Bip01 Spine")
	turn_world(skel, spine, Quaternion(right, -0.3 if kind.ends_with("bike") else -0.1))
	var head := skel.find_bone("Bip01 Head")
	turn_world(skel, head, Quaternion(right, 0.24 if kind.ends_with("bike") else 0.08))
	var middle: Vector3 = skel.get_bone_global_pose(spine).origin
	for s in ["L", "R"]:
		var thigh := skel.find_bone("Bip01 %s Thigh" % s)
		var calf := skel.find_bone("Bip01 %s Calf" % s)
		var foot := skel.find_bone("Bip01 %s Foot" % s)
		var arm := skel.find_bone("Bip01 %s UpperArm" % s)
		var fore := skel.find_bone("Bip01 %s Forearm" % s)
		var hand := skel.find_bone("Bip01 %s Hand" % s)
		var out := right * signf(right.dot(skel.get_bone_global_pose(arm).origin - middle))
		var flat := not kind.ends_with("bike")
		aim_bone(skel, thigh, calf, front * 0.9 + out * (0.12 if flat else 0.3) - up * (0.1 if flat else 0.35))
		aim_bone(skel, calf, foot, front * (0.25 if flat else -0.15) + out * 0.04 - up)
		aim_bone(skel, arm, fore, front * 0.65 + out * 0.22 - up * 0.65)
		aim_bone(skel, fore, hand, front * 0.9 - out * 0.05 - up * 0.15)
	# kamar seat par
	var hips := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("Bip01 Pelvis")).origin
	var seat: Vector3 = on.global_transform * (SEATS[kind] as Vector3)
	rider.global_position += seat - hips

func turn_world(skel: Skeleton3D, bone: int, turn: Quaternion) -> void:
	var parent := skel.get_bone_parent(bone)
	var above := skel.get_bone_global_pose(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion()
	var now := skel.get_bone_global_pose(bone).basis.get_rotation_quaternion()
	skel.set_bone_pose_rotation(bone, (above.inverse() * turn * now).normalized())

func aim_bone(skel: Skeleton3D, bone: int, child: int, want: Vector3) -> void:
	var now := skel.get_bone_global_pose(child).origin - skel.get_bone_global_pose(bone).origin
	turn_world(skel, bone, Quaternion(now.normalized(), want.normalized()))

func _process(delta: float) -> void:
	super._process(delta)
	if rider and frame: frame.rotation.z = lerpf(frame.rotation.z, -steer * clampf(speed / 14.0, -1.0, 1.0) * 0.38, minf(1.0, delta * 6.0))
