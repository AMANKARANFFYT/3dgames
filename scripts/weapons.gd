extends RefCounted
# Bandook, medkit aur goli ke model (code se bane, koi nayi file nahi). Nali -Z taraf, pakad (0,0,0) par.
static var cache := {}

static func paint(color: Color, metal := 0.0, rough := 0.6, glow := 0.0) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s" % [color, metal, rough, glow]
	if cache.has(key): return cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	cache[key] = m
	return m

# har material ke saare tukde ek mesh mein (draw call kam)
static func build(parts: Array) -> ArrayMesh:
	var tools := {}
	for p in parts:  # [shakl, naap, jagah, material, jhukav (x axis)]
		var m: Material = p[3]
		if not tools.has(m):
			tools[m] = SurfaceTool.new()
			tools[m].begin(Mesh.PRIMITIVE_TRIANGLES)
		var shape: PrimitiveMesh
		var basis := Basis(Vector3.RIGHT, p[4] if p.size() > 4 else 0.0)
		if p[0] == "box":
			shape = BoxMesh.new()
			shape.size = p[1]
		else:  # nali: naap = (radius, lambai, 0)
			shape = CylinderMesh.new()
			shape.top_radius = p[1].x
			shape.bottom_radius = p[1].z if p[1].z > 0.0 else p[1].x
			shape.height = p[1].y
			shape.radial_segments = 10
			shape.rings = 1
			basis = basis * Basis(Vector3.RIGHT, PI / 2.0)
		tools[m].append_from(shape, 0, Transform3D(basis, p[2]))
	var out := ArrayMesh.new()
	for m in tools:
		tools[m].commit(out)
		out.surface_set_material(out.get_surface_count() - 1, m)
	return out

static func mesh(kind: String) -> ArrayMesh:
	if cache.has(kind): return cache[kind]
	var steel := paint(Color("2a2d33"), 0.85, 0.32)
	var black := paint(Color("101114"), 0.3, 0.55)
	var wood := paint(Color("7a4a26"), 0.0, 0.5)
	var tan := paint(Color("8a7a52"), 0.2, 0.55)
	var gold := paint(Color("d9a53a"), 0.9, 0.25)
	var parts: Array = []
	match kind:
		"Pistol":
			var silver := paint(Color("b9bec7"), 0.9, 0.28)
			var grip := paint(Color("5a3720"), 0.0, 0.55)
			parts = [["box", Vector3(0.044, 0.052, 0.24), Vector3(0, 0.062, -0.075), silver],
				["box", Vector3(0.02, 0.008, 0.22), Vector3(0, 0.092, -0.075), steel],
				["box", Vector3(0.038, 0.03, 0.2), Vector3(0, 0.022, -0.065), black],
				["tube", Vector3(0.013, 0.04, 0), Vector3(0, 0.063, -0.208), steel],
				["tube", Vector3(0.018, 0.012, 0), Vector3(0, 0.063, -0.19), gold],
				["box", Vector3(0.026, 0.014, 0.07), Vector3(0, 0.002, -0.125), black],
				["box", Vector3(0.036, 0.13, 0.055), Vector3(0, -0.045, 0.014), black, -0.25],
				["box", Vector3(0.042, 0.09, 0.036), Vector3(0, -0.046, 0.014), grip, -0.25],
				["box", Vector3(0.042, 0.016, 0.062), Vector3(0, -0.11, 0.031), steel, -0.25],
				["box", Vector3(0.012, 0.008, 0.065), Vector3(0, -0.028, -0.052), black],
				["box", Vector3(0.012, 0.035, 0.008), Vector3(0, -0.012, -0.084), black],
				["box", Vector3(0.008, 0.028, 0.008), Vector3(0, -0.006, -0.048), gold, 0.2],
				["box", Vector3(0.012, 0.024, 0.012), Vector3(0, 0.078, 0.048), steel, -0.4],
				["box", Vector3(0.01, 0.018, 0.014), Vector3(0, 0.103, -0.175), gold],
				["box", Vector3(0.01, 0.018, 0.016), Vector3(-0.012, 0.102, 0.028), black],
				["box", Vector3(0.01, 0.018, 0.016), Vector3(0.012, 0.102, 0.028), black]]
			for i in 4: parts.append(["box", Vector3(0.048, 0.04, 0.006), Vector3(0, 0.062, -0.004 + i * 0.012), black])
		"Rifle":
			var red := paint(Color("ff3b30"), 0.0, 0.4, 2.0)
			parts = [["box", Vector3(0.055, 0.06, 0.3), Vector3(0, 0.065, -0.08), steel],
				["box", Vector3(0.05, 0.04, 0.22), Vector3(0, 0.02, -0.07), black],
				["box", Vector3(0.058, 0.022, 0.07), Vector3(0, 0.065, -0.06), black],
				["box", Vector3(0.064, 0.066, 0.21), Vector3(0, 0.05, -0.335), tan],
				["box", Vector3(0.03, 0.014, 0.16), Vector3(0, 0.012, -0.335), black],
				["box", Vector3(0.03, 0.075, 0.036), Vector3(0, -0.032, -0.37), black],
				["tube", Vector3(0.014, 0.2, 0), Vector3(0, 0.055, -0.53), black],
				["tube", Vector3(0.009, 0.14, 0), Vector3(0, 0.089, -0.5), steel],
				["box", Vector3(0.03, 0.055, 0.025), Vector3(0, 0.07, -0.565), steel],
				["box", Vector3(0.012, 0.055, 0.016), Vector3(0, 0.12, -0.565), black],
				["tube", Vector3(0.022, 0.07, 0), Vector3(0, 0.055, -0.655), steel],
				["tube", Vector3(0.025, 0.008, 0), Vector3(0, 0.055, -0.64), black],
				["tube", Vector3(0.025, 0.008, 0), Vector3(0, 0.055, -0.67), black],
				["box", Vector3(0.042, 0.08, 0.075), Vector3(0, -0.035, -0.145), black, 0.1],
				["box", Vector3(0.042, 0.08, 0.074), Vector3(0, -0.105, -0.16), black, 0.3],
				["box", Vector3(0.044, 0.06, 0.072), Vector3(0, -0.162, -0.186), black, 0.52],
				["box", Vector3(0.05, 0.014, 0.08), Vector3(0, -0.192, -0.204), gold, 0.52],
				["box", Vector3(0.038, 0.11, 0.048), Vector3(0, -0.045, 0.025), black, -0.3],
				["box", Vector3(0.012, 0.008, 0.075), Vector3(0, -0.03, -0.04), black],
				["box", Vector3(0.008, 0.03, 0.008), Vector3(0, -0.012, -0.035), gold, 0.2],
				["box", Vector3(0.07, 0.016, 0.02), Vector3(0, 0.085, 0.065), steel],
				["tube", Vector3(0.022, 0.15, 0), Vector3(0, 0.055, 0.14), black],
				["box", Vector3(0.046, 0.075, 0.13), Vector3(0, 0.038, 0.25), tan],
				["box", Vector3(0.04, 0.05, 0.11), Vector3(0, -0.012, 0.255), tan, 0.35],
				["box", Vector3(0.052, 0.13, 0.022), Vector3(0, 0.012, 0.325), black],
				["box", Vector3(0.034, 0.032, 0.09), Vector3(0, 0.12, -0.07), black],
				["tube", Vector3(0.028, 0.1, 0), Vector3(0, 0.158, -0.07), black],
				["tube", Vector3(0.031, 0.012, 0), Vector3(0, 0.158, -0.115), gold],
				["tube", Vector3(0.02, 0.006, 0), Vector3(0, 0.158, -0.123), red]]
			for i in 7: parts.append(["box", Vector3(0.028, 0.012, 0.018), Vector3(0, 0.101, 0.04 - i * 0.032), black])
			for i in 4: parts.append(["box", Vector3(0.068, 0.014, 0.024), Vector3(0, 0.052, -0.262 - i * 0.048), black])
		"Shotgun":
			var dark_wood := paint(Color("4a2a14"), 0.0, 0.55)
			var shell := paint(Color("c4332b"), 0.1, 0.45)
			parts = [["box", Vector3(0.062, 0.095, 0.24), Vector3(0, 0.045, -0.04), steel],
				["box", Vector3(0.04, 0.012, 0.2), Vector3(0, 0.097, -0.04), black],
				["tube", Vector3(0.022, 0.52, 0), Vector3(0, 0.072, -0.41), steel],
				["tube", Vector3(0.019, 0.46, 0), Vector3(0, 0.03, -0.38), black],
				["box", Vector3(0.05, 0.085, 0.022), Vector3(0, 0.052, -0.58), black],
				["tube", Vector3(0.027, 0.03, 0), Vector3(0, 0.072, -0.665), black],
				["box", Vector3(0.068, 0.062, 0.17), Vector3(0, 0.03, -0.35), wood],
				["box", Vector3(0.045, 0.1, 0.06), Vector3(0, -0.032, 0.08), wood, -0.45],
				["box", Vector3(0.012, 0.008, 0.07), Vector3(0, -0.03, 0.01), black],
				["box", Vector3(0.008, 0.03, 0.008), Vector3(0, -0.014, 0.018), gold, 0.2],
				["box", Vector3(0.05, 0.05, 0.08), Vector3(0, 0.015, 0.105), wood, 0.16],
				["box", Vector3(0.052, 0.1, 0.2), Vector3(0, -0.005, 0.22), wood, 0.16],
				["box", Vector3(0.056, 0.125, 0.025), Vector3(0, -0.028, 0.325), black, 0.16],
				["box", Vector3(0.012, 0.018, 0.015), Vector3(0, 0.102, -0.65), gold]]
			for i in 5: parts.append(["box", Vector3(0.072, 0.066, 0.008), Vector3(0, 0.03, -0.29 - i * 0.03), dark_wood])
			for i in 4:  # side mein lage cartridge
				parts.append(["tube", Vector3(0.012, 0.045, 0), Vector3(0.04, 0.055, -0.1 + i * 0.028), shell, PI / 2.0])
				parts.append(["tube", Vector3(0.0128, 0.012, 0), Vector3(0.04, 0.028, -0.1 + i * 0.028), gold, PI / 2.0])
		"Sniper":
			var green := paint(Color("3f5230"), 0.25, 0.5)
			var lens := paint(Color("4fc3ff"), 0.2, 0.2, 1.4)
			parts = [["box", Vector3(0.055, 0.075, 0.34), Vector3(0, 0.048, -0.08), green],
				["box", Vector3(0.05, 0.05, 0.24), Vector3(0, 0.038, -0.36), green],
				["tube", Vector3(0.015, 0.5, 0), Vector3(0, 0.062, -0.62), steel],
				["tube", Vector3(0.019, 0.16, 0), Vector3(0, 0.062, -0.52), black],
				["tube", Vector3(0.025, 0.09, 0), Vector3(0, 0.062, -0.91), black],
				["tube", Vector3(0.024, 0.26, 0), Vector3(0, 0.15, -0.09), black],
				["tube", Vector3(0.026, 0.07, 0.04), Vector3(0, 0.15, -0.235), black],
				["tube", Vector3(0.034, 0.05, 0.026), Vector3(0, 0.15, 0.06), black],
				["tube", Vector3(0.041, 0.008, 0), Vector3(0, 0.15, -0.262), gold],
				["tube", Vector3(0.033, 0.006, 0), Vector3(0, 0.15, -0.269), lens],
				["box", Vector3(0.02, 0.028, 0.02), Vector3(0, 0.182, -0.09), black],
				["box", Vector3(0.03, 0.018, 0.018), Vector3(0.028, 0.15, -0.09), black],
				["box", Vector3(0.016, 0.05, 0.022), Vector3(0, 0.108, -0.17), steel],
				["box", Vector3(0.016, 0.05, 0.022), Vector3(0, 0.108, -0.01), steel],
				["box", Vector3(0.07, 0.012, 0.012), Vector3(0.045, 0.065, 0.045), steel],
				["box", Vector3(0.024, 0.024, 0.024), Vector3(0.088, 0.062, 0.045), black],
				["box", Vector3(0.04, 0.085, 0.07), Vector3(0, -0.03, -0.11), black],
				["box", Vector3(0.038, 0.11, 0.048), Vector3(0, -0.042, 0.035), black, -0.3],
				["box", Vector3(0.012, 0.008, 0.07), Vector3(0, -0.028, -0.03), black],
				["box", Vector3(0.008, 0.028, 0.008), Vector3(0, -0.012, -0.028), gold, 0.2],
				["box", Vector3(0.05, 0.06, 0.24), Vector3(0, 0.04, 0.21), green],
				["box", Vector3(0.045, 0.03, 0.29), Vector3(0, -0.056, 0.2), green, -0.09],
				["box", Vector3(0.044, 0.028, 0.12), Vector3(0, 0.082, 0.22), black],
				["box", Vector3(0.054, 0.135, 0.028), Vector3(0, 0.005, 0.345), black],
				["box", Vector3(0.01, 0.012, 0.2), Vector3(-0.022, 0.008, -0.4), black],
				["box", Vector3(0.01, 0.012, 0.2), Vector3(0.022, 0.008, -0.4), black]]
			for i in 3: parts.append(["box", Vector3(0.058, 0.012, 0.01), Vector3(0, 0.062, -0.885 - i * 0.026), steel])
		"grenade":
			var army := paint(Color("3d4f2a"), 0.35, 0.5)
			parts = [["tube", Vector3(0.075, 0.15, 0), Vector3.ZERO, army, PI / 2.0], ["tube", Vector3(0.08, 0.02, 0), Vector3.ZERO, black, PI / 2.0],
				["tube", Vector3(0.035, 0.05, 0), Vector3(0, 0.1, 0), steel, PI / 2.0], ["box", Vector3(0.02, 0.12, 0.03), Vector3(0.05, 0.07, 0), gold]]
		"helmet":
			var shell := paint(Color("4a5a3a"), 0.4, 0.45)
			parts = [["tube", Vector3(0.13, 0.09, 0), Vector3(0, 0.02, 0), shell, PI / 2.0], ["tube", Vector3(0.11, 0.04, 0), Vector3(0, 0.085, 0), shell, PI / 2.0],
				["tube", Vector3(0.07, 0.025, 0), Vector3(0, 0.115, 0), shell, PI / 2.0], ["tube", Vector3(0.138, 0.018, 0), Vector3(0, -0.025, 0), black, PI / 2.0],
				["box", Vector3(0.16, 0.02, 0.05), Vector3(0, -0.02, -0.135), black]]
		"vest":
			var cloth := paint(Color("2f3a2a"), 0.1, 0.8)
			parts = [["box", Vector3(0.34, 0.34, 0.05), Vector3(0, 0, -0.12), cloth], ["box", Vector3(0.34, 0.34, 0.05), Vector3(0, 0, 0.11), cloth],
				["box", Vector3(0.07, 0.04, 0.25), Vector3(-0.11, 0.18, 0), black], ["box", Vector3(0.07, 0.04, 0.25), Vector3(0.11, 0.18, 0), black]]
			for x in [-0.1, 0.0, 0.1]: parts.append(["box", Vector3(0.08, 0.1, 0.03), Vector3(x, -0.08, -0.16), black])
		"bag":
			var camo := paint(Color("5a6b3c"), 0.1, 0.85)
			var dark := paint(Color("39442a"), 0.1, 0.85)
			parts = [["box", Vector3(0.3, 0.36, 0.17), Vector3.ZERO, camo], ["box", Vector3(0.22, 0.14, 0.06), Vector3(0, -0.07, 0.11), dark],
				["box", Vector3(0.31, 0.07, 0.18), Vector3(0, 0.17, 0), dark], ["tube", Vector3(0.06, 0.34, 0), Vector3(0, 0.24, 0), dark, 0.0],
				["box", Vector3(0.05, 0.3, 0.02), Vector3(-0.08, 0.0, 0.095), gold], ["box", Vector3(0.05, 0.3, 0.02), Vector3(0.08, 0.0, 0.095), gold]]
		"medkit":
			var red := paint(Color("d42a2a"), 0.0, 0.45)
			var white := paint(Color("f4f4f0"), 0.0, 0.5)
			parts = [["box", Vector3(0.6, 0.34, 0.42), Vector3.ZERO, white], ["box", Vector3(0.62, 0.05, 0.44), Vector3(0, 0.07, 0), red],
				["box", Vector3(0.24, 0.012, 0.07), Vector3(0, 0.175, 0), red], ["box", Vector3(0.07, 0.012, 0.24), Vector3(0, 0.175, 0), red],
				["box", Vector3(0.2, 0.05, 0.04), Vector3(0, 0.22, 0.14), black]]
		"ammo":
			var olive := paint(Color("56663a"), 0.3, 0.55)
			parts = [["box", Vector3(0.46, 0.28, 0.28), Vector3.ZERO, olive], ["box", Vector3(0.48, 0.05, 0.3), Vector3(0, 0.16, 0), olive],
				["box", Vector3(0.47, 0.06, 0.02), Vector3(0, 0.02, 0.14), paint(Color("e8c23a"))]]
			for i in 4:
				parts.append(["tube", Vector3(0.028, 0.14, 0), Vector3(-0.14 + i * 0.09, 0.22, 0), gold])
				parts.append(["tube", Vector3(0.016, 0.06, 0), Vector3(-0.14 + i * 0.09, 0.22, -0.095), paint(Color("b06a3a"), 0.8, 0.3)])
	cache[kind] = build(parts)
	return cache[kind]

# nali ka sira (muzzle flash yahan)
static func muzzle(kind: String) -> Vector3:
	return {"Pistol": Vector3(0, 0.063, -0.23), "Rifle": Vector3(0, 0.055, -0.7), "Shotgun": Vector3(0, 0.072, -0.69), "Sniper": Vector3(0, 0.06, -0.96)}.get(kind, Vector3.ZERO)

# zameen par pada saaman: model + chamakta ghera
static func pickup(key: String, color: Color) -> Node3D:
	var root := Node3D.new()
	var gun: bool = key in ["pistol", "rifle", "shotgun", "sniper"]
	var item := MeshInstance3D.new()
	item.mesh = mesh(key.capitalize() if gun else key)
	if gun:
		item.scale = Vector3.ONE * (2.2 if key == "pistol" else 1.35)
		item.rotation = Vector3(0, PI / 2.0, PI / 2.0 - 0.35)
		item.position.y = 0.12
	elif key in ["helmet", "grenade"]:
		item.scale = Vector3.ONE * (2.4 if key == "helmet" else 2.8)
		item.position.y = 0.1
	elif key == "vest":
		item.scale = Vector3.ONE * 1.5
		item.position.y = 0.15
	item.visibility_range_end = 70.0
	root.add_child(item)
	if not cache.has("ring"):
		var torus := TorusMesh.new()
		torus.inner_radius = 0.48
		torus.outer_radius = 0.56
		torus.rings = 24
		torus.ring_segments = 4
		cache["ring"] = torus
	var ring := MeshInstance3D.new()
	ring.mesh = cache["ring"]
	ring.material_override = paint(color, 0.0, 0.5, 1.6)
	ring.position.y = -0.2
	ring.scale.y = 0.25
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.visibility_range_end = 45.0
	root.add_child(ring)
	return root
