extends RefCounted
# Ghane ped: tana + daaliyan + sainkdon patton ke gucchhe, hawa mein hilte hain.
# Mesh code se banta hai (koi nayi file download nahi).

const LEAF := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform sampler2D leaf : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float sway = 0.12;
uniform float snow = 0.0;
varying float shade;
varying vec3 out_normal;
void vertex(){
	vec3 base = MODEL_MATRIX[3].xyz + (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w = sway * COLOR.a;
	VERTEX.x += sin(TIME * 1.6 + base.x * 0.21 + base.y * 0.6) * w;
	VERTEX.z += cos(TIME * 1.2 + base.z * 0.23) * w * 0.7;
	shade = COLOR.r;
	out_normal = NORMAL;
}
void fragment(){
	vec4 t = texture(leaf, UV);
	// door se patte gayab na hon: mipmap level ke saath alpha badhao
	vec2 size = vec2(textureSize(leaf, 0));
	vec2 dx = dFdx(UV * size);
	vec2 dy = dFdy(UV * size);
	float level = max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy))));
	if (t.a * (1.0 + level * 0.45) < 0.4) discard;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(out_normal, 0.0)).xyz);
	vec3 c = t.rgb * tint * shade;
	c = mix(c, vec3(0.9, 0.93, 0.97), snow * smoothstep(0.1, 0.8, out_normal.y));
	ALBEDO = c;
	BACKLIGHT = c * 0.45;
	ROUGHNESS = 0.9;
}
"""

static var cache := {}

static func mesh(id: String, low := false) -> ArrayMesh:
	var key := id + ("_far" if low else "")
	if cache.has(key): return cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var bark := SurfaceTool.new()
	var leaves := SurfaceTool.new()
	bark.begin(Mesh.PRIMITIVE_TRIANGLES)
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tex := "leaves"
	var tint := Color(0.95, 1.0, 0.85)
	var snow := 0.0
	if id.begins_with("pine"):
		tex = "pine"
		tint = Color(0.82, 0.92, 0.85)
		if id == "pine_snow": snow = 0.65
		_limb(bark, Vector3.ZERO, Vector3(0, 8.6, 0), 0.3, 0.04)
		# neeche chaudi, upar patli parten
		var tiers := 5 if low else 9
		var around := 4 if low else 7
		for tier in tiers:
			var k := tier / float(tiers - 1)
			var y := 1.9 + k * 6.2
			var reach := lerpf(2.6, 0.65, k)
			for j in around:
				var a := TAU * j / around + tier * 0.83 + rng.randf_range(-0.2, 0.2)
				var out := Vector3(cos(a), 0, sin(a))
				var side := out.cross(Vector3.UP) * reach * (0.8 if low else 0.46)
				var root := Vector3(0, y + 0.45, 0)
				var tip := root + out * reach + Vector3(0, -reach * 0.42 + rng.randf_range(-0.15, 0.15), 0)
				_quad(leaves, [root - side * 0.5, root + side * 0.5, tip + side, tip - side],
					[Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], (out * 0.6 + Vector3.UP).normalized(), lerpf(0.62, 1.05, k), k)
		for j in 3:
			var side := Vector3(cos(j * PI / 3.0), 0, sin(j * PI / 3.0)) * 0.55
			_quad(leaves, [Vector3(0, 9.4, 0) - side * 0.1, Vector3(0, 9.4, 0) + side * 0.1, Vector3(0, 7.6, 0) + side, Vector3(0, 7.6, 0) - side],
				[Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], Vector3.UP, 1.05, 1.0)
	else:
		var wide := id == "broad_a"
		if not wide:
			tex = "leaves2"
			tint = Color(1.0, 0.98, 0.8)
		if id == "broad_c": tint = Color(1.9, 1.25, 0.45)  # patjhad
		var top := 4.0 if wide else 4.8
		_limb(bark, Vector3.ZERO, Vector3(0.15, top, 0.05), 0.36, 0.18)
		var center := Vector3(0, top + (1.4 if wide else 1.9), 0)
		var radius := Vector3(3.1, 2.1, 3.1) if wide else Vector3(2.2, 3.0, 2.2)
		for j in (0 if low else 5):  # daaliyan
			var a := TAU * j / 5.0 + 0.4
			_limb(bark, Vector3(0.1, top - 1.0 + j * 0.2, 0), center + Vector3(cos(a) * radius.x * 0.55, rng.randf_range(-0.5, 0.9), sin(a) * radius.z * 0.55), 0.14, 0.03)
		var count := 20 if low else 80
		for i in count:
			# gole ke andar barabar phaile gucchhe
			var y := 1.0 - 2.0 * (i + 0.5) / count
			var r := sqrt(1.0 - y * y)
			var a := i * 2.39996
			var dir := Vector3(cos(a) * r, y, sin(a) * r)
			# har disha mein alag ubhaar, taaki ped gend jaisa na lage
			var bulge := 0.85 + 0.35 * sin(a * 2.0 + y * 5.0) * cos(y * 7.0)
			var at := center + dir * radius * bulge * rng.randf_range(0.5, 1.05)
			var face := (dir + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.2, 0.6), rng.randf_range(-0.5, 0.5))).normalized()
			var u := face.cross(Vector3.UP if absf(face.y) < 0.95 else Vector3.RIGHT).normalized()
			var v := face.cross(u)
			var turn := rng.randf() * TAU
			var uu := (u * cos(turn) + v * sin(turn)) * rng.randf_range(0.75, 1.05) * (1.9 if low else 1.0)
			var vv := face.cross(uu)
			var light := clampf(0.82 + dir.y * 0.3 + rng.randf_range(-0.1, 0.1), 0.5, 1.15)
			_quad(leaves, [at - uu - vv, at + uu - vv, at + uu + vv, at - uu + vv],
				[Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], (dir + Vector3.UP * 0.35).normalized(), light, 0.8)

	var out := ArrayMesh.new()
	bark.commit(out)
	leaves.commit(out)
	var wood := StandardMaterial3D.new()
	wood.albedo_texture = load("res://assets/plants/bark.jpg")
	wood.albedo_color = Color(0.82, 0.76, 0.7)
	wood.roughness = 0.95
	out.surface_set_material(0, wood)
	var shader := Shader.new()
	shader.code = LEAF
	var foliage := ShaderMaterial.new()
	foliage.shader = shader
	foliage.set_shader_parameter("leaf", load("res://assets/plants/%s.png" % tex))
	foliage.set_shader_parameter("tint", tint)
	foliage.set_shader_parameter("snow", snow)
	out.surface_set_material(1, foliage)
	cache[key] = out
	return out

static func _quad(tool: SurfaceTool, p: Array, uv: Array, normal: Vector3, light: float, sway: float) -> void:
	for i in [0, 1, 2, 0, 2, 3]:
		tool.set_color(Color(light, light, light, sway))
		tool.set_uv(uv[i])
		tool.set_normal(normal)
		tool.add_vertex(p[i])

static func _limb(tool: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float) -> void:
	var along := (b - a).normalized()
	var u := along.cross(Vector3.RIGHT if absf(along.x) < 0.9 else Vector3.FORWARD).normalized()
	var v := along.cross(u)
	var sides := 7
	var length := a.distance_to(b)
	for j in sides:
		var a0 := TAU * j / sides
		var a1 := TAU * (j + 1) / sides
		var n0 := u * cos(a0) + v * sin(a0)
		var n1 := u * cos(a1) + v * sin(a1)
		var c := [[a + n0 * ra, n0, Vector2(float(j) / sides * 2.0, 0)], [a + n1 * ra, n1, Vector2(float(j + 1) / sides * 2.0, 0)],
			[b + n1 * rb, n1, Vector2(float(j + 1) / sides * 2.0, length * 0.5)], [b + n0 * rb, n0, Vector2(float(j) / sides * 2.0, length * 0.5)]]
		var order := [0, 1, 2, 0, 2, 3]
		if (c[1][0] - c[0][0]).cross(c[2][0] - c[0][0]).dot(n0 + n1) > 0.0: order = [0, 2, 1, 0, 3, 2]
		for i in order:
			tool.set_color(Color.WHITE)
			tool.set_uv(c[i][2])
			tool.set_normal(c[i][1])
			tool.add_vertex(c[i][0])
