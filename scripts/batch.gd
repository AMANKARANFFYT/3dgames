extends RefCounted
# Speed: ek rang/material ke saare chhote tukde ek mesh mein jod do (phone par draw call bahut kam)

static func sign_of(m: Material, keep: Array) -> String:
	var s := m as StandardMaterial3D
	if s == null or s in keep: return str(m.get_instance_id())  # jhapakne wali battiyan alag rahein
	return "%s|%.2f|%.2f|%s|%s|%.2f|%d|%d" % [s.albedo_color.to_html(), s.roughness, s.metallic, s.emission_enabled,
		s.emission.to_html(), s.emission_energy_multiplier, s.transparency, s.cull_mode]

# list ke MeshInstance3D ko 'into' ke andar material ke hisaab se jodo
static func merge(into: Node3D, list: Array, keep: Array = []) -> void:
	var groups := {}
	var back := into.global_transform.affine_inverse()
	for node in list:
		var mi := node as MeshInstance3D
		var material: Material = mi.material_override
		if material == null or mi.mesh == null: continue
		var key := sign_of(material, keep)
		if not groups.has(key):
			groups[key] = {"m": material, "v": PackedVector3Array(), "n": PackedVector3Array(), "i": PackedInt32Array()}
		var g: Dictionary = groups[key]
		var at: Transform3D = back * mi.global_transform
		var turn := at.basis.inverse().transposed()
		for s in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var base: int = g.v.size()
			for i in verts.size():
				g.v.append(at * verts[i])
				g.n.append((turn * normals[i]).normalized())
			var index = arrays[Mesh.ARRAY_INDEX]
			if index == null or index.is_empty():
				for i in verts.size(): g.i.append(base + i)
			else:
				for i in index: g.i.append(base + i)
		mi.get_parent().remove_child(mi)
		mi.free()
	for g in groups.values():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = g.v
		arrays[Mesh.ARRAY_NORMAL] = g.n
		arrays[Mesh.ARRAY_INDEX] = g.i
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var out := MeshInstance3D.new()
		out.mesh = mesh
		out.material_override = g.m
		into.add_child(out)
