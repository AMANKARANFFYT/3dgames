extends Node3D
# Quaternius ka insaani model (CC0). Haddiyon ke hisaab se kapdon ka rang chadhta hai.
const MODEL = preload("res://assets/char/human.glb")
var shirt := Color("2f6fb5")
var anim: AnimationPlayer
var last := Vector3.ZERO
var speed := 0.0
var current := ""

func _ready() -> void:
	var model := MODEL.instantiate()
	model.rotation.y = PI  # model ka chehra aage ki taraf
	add_child(model)
	for mi in model.find_children("*","MeshInstance3D",true,false):
		dress(mi)
	anim = model.find_children("*","AnimationPlayer",true,false)[0]
	for name in ["Idle","Walk","Jog_Fwd","Sprint"]:
		anim.get_animation(name).loop_mode = Animation.LOOP_LINEAR
	play("Idle")
	last = global_position

func color_for(bone: String, v: Vector3, top: float) -> Color:
	var skin := Color("c98f66")
	var hair := Color("1d1512")
	if "head" in bone:
		return hair if v.y > top-0.09 or (v.z < -0.03 and v.y > top-0.2) else skin
	if "neck" in bone or "hand" in bone or "f_" in bone or "thumb" in bone or "forearm" in bone:
		return skin
	if "foot" in bone or "toe" in bone:
		return Color("e9e9ea")
	if "thigh" in bone or "shin" in bone or "hips" in bone:
		return Color("27324a")
	return shirt

func dress(mi: MeshInstance3D) -> void:
	var src := mi.mesh as ArrayMesh
	var skin := mi.skin
	var out := ArrayMesh.new()
	var top := src.get_aabb().end.y
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.62
	for s in src.get_surface_count():
		var arrays := src.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var per := bones.size()/verts.size()
		var colors := PackedColorArray()
		colors.resize(verts.size())
		for i in verts.size():
			var best := 0
			for k in per:
				if weights[i*per+k] > weights[i*per+best]: best = k
			var b := bones[i*per+best]
			var bone := String(skin.get_bind_name(b))
			if bone == "": bone = (mi.get_node(mi.skeleton) as Skeleton3D).get_bone_name(skin.get_bind_bone(b))
			colors[i] = color_for(bone, verts[i], top)
		arrays[Mesh.ARRAY_COLOR] = colors
		var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
		out.surface_set_material(s, m)
	mi.mesh = out

func play(name: String) -> void:
	if name != current:
		current = name
		anim.play(name, 0.2)

func _process(delta: float) -> void:
	var d := global_position-last
	last = global_position
	var now := minf(Vector2(d.x,d.z).length()/maxf(delta,0.001), 8.0)
	speed = lerpf(speed, now, minf(1.0,delta*10.0))
	if speed < 0.3:
		play("Idle")
		anim.speed_scale = 1.0
	elif speed < 2.5:
		play("Walk")
		anim.speed_scale = clampf(speed/1.5, 0.6, 1.6)
	elif speed < 5.5:
		play("Jog_Fwd")
		anim.speed_scale = speed/3.8
	else:
		play("Sprint")
		anim.speed_scale = speed/6.5
