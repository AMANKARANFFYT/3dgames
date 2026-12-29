extends Node3D
# Quaternius ka insaani model (CC0). Haddiyon ke hisaab se kapdon ka rang chadhta hai.
const MODEL = preload("res://assets/char/human.glb")
# [naam, file]
const LOOKS = [["Aman","aman"],["Sheru","sheru"],["Rocky","rocky"],["Vicky","vicky"],["Sunny","sunny"],["Priya","priya"],["Police","police"],["Anjali","anjali"],["Kavya","kavya"],["Simran","simran"],["Riya","riya"],["Meera","meera"],["Neha","neha"],["Arjun","arjun"],["Kabir","kabir"],["Imran","imran"],["Raj","raj"],["Dev","dev"],["Sam","sam"]]
const FEMALE = ["priya","anjali","kavya","simran","riya","meera","neha"]
const PEOPLE = "res://assets/people/"
# purani animation wali haddi -> asli model ki haddi, aur uska agla jod
const BONES = [
	["hips","Pelvis",""], ["spine.001","Spine",""], ["spine.002","Spine1",""], ["spine.003","Spine2",""], ["neck","Neck",""], ["head","Head",""],
	["shoulder.S","S Clavicle","upper_arm.S"], ["upper_arm.S","S UpperArm","forearm.S"], ["forearm.S","S Forearm","hand.S"], ["hand.S","S Hand",""],
	["thigh.S","S Thigh","shin.S"], ["shin.S","S Calf","foot.S"], ["foot.S","S Foot","toe.S"],
	["thumb.01.S","S Finger0",""], ["thumb.02.S","S Finger01",""], ["f_index.01.S","S Finger1",""], ["f_index.02.S","S Finger11",""],
	["f_middle.01.S","S Finger2",""], ["f_middle.02.S","S Finger21",""], ["f_ring.01.S","S Finger3",""], ["f_ring.02.S","S Finger31",""],
	["f_pinky.01.S","S Finger4",""], ["f_pinky.02.S","S Finger41",""],
]
var source: Skeleton3D
var target: Skeleton3D
var links := []
var hip_ratio := 1.0
static var motion := {}
var motion_bones := PackedInt32Array()
var clip := "idle"
var crouching := false
var frame_time := 0.0
var skip := 0.0
static var detail := true
const POLICE = 6  # sirf police ke liye
var gun_name := ""
var gun_node: Node3D
var worn := {}  # helmet, vest
var recoil := 0.0
const Weapons = preload("res://scripts/weapons.gd")
var hand: BoneAttachment3D
var look := 0
var mine := false  # sirf player ka hero bundle pehanta hai
static var bundle := ""
const Bundles = preload("res://scripts/bundles.gd")
var busy := 0.0
var anim: AnimationPlayer
var last := Vector3.ZERO
var speed := 0.0
var current := ""

func _ready() -> void:
	var model := MODEL.instantiate()
	model.rotation.y = PI  # model ka chehra aage ki taraf
	add_child(model)
	for mi in model.find_children("*","MeshInstance3D",true,false):
		mi.visible = false  # sirf animation ke liye
	anim = model.find_children("*","AnimationPlayer",true,false)[0]
	for name in ["Idle","Walk","Jog_Fwd","Sprint","Pistol_Idle","Crouch_Idle","Crouch_Fwd"]:
		anim.get_animation(name).loop_mode = Animation.LOOP_LINEAR
	play("Idle")
	last = global_position
	source = model.find_children("*","Skeleton3D",true,false)[0]
	build_person()
	hand = BoneAttachment3D.new()
	target.add_child(hand)
	hand.bone_idx = target.find_bone("Bip01 R Hand")
	gun_node = null
	set_gun(gun_name)

func build_person() -> void:
	var key: String = LOOKS[look][1]
	var person: Node3D = load(PEOPLE+key+".fbx").instantiate()
	person.rotation.y = PI
	add_child(person)
	target = person.find_children("*","Skeleton3D",true,false)[0]
	for mi in person.find_children("*","MeshInstance3D",true,false):
		for i in mi.mesh.get_surface_count():
			var label: String = mi.mesh.surface_get_material(i).resource_name.to_lower()
			var m := StandardMaterial3D.new()
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			if "opacity" in label:
				m.albedo_texture = load(PEOPLE+key+"_opacity.png")
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				m.alpha_scissor_threshold = 0.35
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
				m.roughness = 0.45
				m.metallic_specular = 0.55
				if detail:
					m.rim_enabled = true
					m.rim = 0.30
					m.rim_tint = 0.40
			else:
				var is_head := "head" in label
				var piece := "_head" if is_head else "_body"
				m.albedo_texture = load(PEOPLE+key+piece+".jpg")
				m.roughness = 0.56 if is_head else 0.82
				m.metallic_specular = 0.42 if is_head else 0.28
				m.normal_enabled = detail
				m.normal_scale = 1.2 if is_head else 1.35
				if not detail: m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
				m.normal_texture = load(PEOPLE+key+piece+"_n.jpg")
				if detail:
					m.rim_enabled = true
					m.rim = 0.24 if is_head else 0.16
					m.rim_tint = 0.65 if is_head else 0.35
			if mine and Bundles.LIST.has(bundle) and not "opacity" in label and not "head" in label:
				var b: Array = Bundles.LIST[bundle]
				m.albedo_color = Color(b[1])
				m.metallic = b[2]
				m.emission_enabled = b[2] > 0.0
				m.emission = Color(b[1]) * b[2] * 0.35
			mi.set_surface_override_material(i, m)
	links.clear()
	for entry in BONES:
		for side in (["L","R"] if ".S" in entry[0] else [""]):
			var from := source.find_bone("DEF-" + entry[0].replace(".S","."+side))
			var to := target.find_bone("Bip01 " + entry[1].replace("S ",side+" ") if entry[1].begins_with("S ") else "Bip01 " + entry[1])
			if from < 0 or to < 0: continue
			# dono model ke aaram wale pose ka farak (baahen alag kon par hoti hain)
			var fix := Quaternion()
			if entry[2] != "":
				var next_from := source.find_bone("DEF-" + entry[2].replace(".S","."+side))
				var next_to := -1
				for child in target.get_bone_children(to):
					next_to = child
					var want: String = {"upper_arm":"UpperArm","forearm":"Forearm","hand":"Hand","shin":"Calf","foot":"Foot","toe":"Toe0"}[entry[2].replace(".S","")]
					if target.get_bone_name(child).ends_with(want): break
				var a := source.get_bone_global_rest(next_from).origin - source.get_bone_global_rest(from).origin
				var b := target.get_bone_global_rest(next_to).origin - target.get_bone_global_rest(to).origin
				fix = Quaternion(b.normalized(), a.normalized())
			elif entry[1] == "S Hand" or "Finger" in entry[1]:
				for link in links:
					if target.get_bone_name(link[1]) == "Bip01 %s Forearm" % side: fix = link[2]
			links.append([from, to, fix])
	links.sort_custom(func(a,b): return a[1] < b[1])  # pehle maa-haddi
	var hips: Array = links[0]
	hip_ratio = target.get_bone_global_rest(hips[1]).origin.y / source.get_bone_global_rest(hips[0]).origin.y
	if motion.is_empty():
		motion = FileAccess.open("res://assets/motion.bin", FileAccess.READ).get_var()
	motion_bones.clear()
	for bone in motion.bones: motion_bones.append(target.find_bone(bone))
	frame_time = randf() * 10.0  # sab ek saath kadam na milayein
	if mine and Bundles.FULL.has(bundle): person.add_child(preload("res://scripts/outfit.gd").new(self, person))

# dheere se ek pose se doosre me jao (jhatka nahi lagta)
func turn_bone(bone: int, q: Quaternion, k: float) -> void:
	target.set_bone_pose_rotation(bone, target.get_bone_pose_rotation(bone).slerp(q, k))

# purani animation (punch, gun, girna) ko asli model par utaro
func retarget(k: float, only_arms := false) -> void:
	for link in links:
		var from: int = link[0]
		var to: int = link[1]
		var label := target.get_bone_name(to)
		if only_arms and not ("Arm" in label or "Clavicle" in label or "Hand" in label or "Finger" in label):
			continue
		var turn := source.get_bone_global_pose(from).basis.get_rotation_quaternion() * source.get_bone_global_rest(from).basis.get_rotation_quaternion().inverse()
		var wanted: Quaternion = turn * link[2] * target.get_bone_global_rest(to).basis.get_rotation_quaternion()
		var parent := target.get_bone_parent(to)
		var above := target.get_bone_global_pose(parent) if parent >= 0 else Transform3D()
		turn_bone(to, above.basis.get_rotation_quaternion().inverse() * wanted, k)
		if link == links[0]:
			var move := source.get_bone_global_pose(from).origin - source.get_bone_global_rest(from).origin
			var spot := above.affine_inverse() * (target.get_bone_global_rest(to).origin + move * hip_ratio)
			target.set_bone_pose_position(to, target.get_bone_pose_position(to).lerp(spot, k))

# asli insaan se record ki hui chaal
func mocap(k: float) -> void:
	var data: Dictionary = motion.clips[("f_" if LOOKS[look][1] in FEMALE else "m_") + clip]
	var at: float = fposmod(frame_time / data.length, 1.0) * data.frames
	var first := int(at) % int(data.frames)
	var second: int = (first + 1) % int(data.frames)
	var blend: float = at - floorf(at)
	var rot: PackedFloat32Array = data.rot
	var count := motion_bones.size()
	for i in count:
		var bone := motion_bones[i]
		if bone < 0: continue
		var a := (first * count + i) * 4
		var b := (second * count + i) * 4
		var q := Quaternion(rot[a], rot[a+1], rot[a+2], rot[a+3]).slerp(Quaternion(rot[b], rot[b+1], rot[b+2], rot[b+3]), blend)
		turn_bone(bone, q, k)
	var root := motion_bones[0]
	var rest := target.get_bone_rest(root).origin
	var height: float = rest.y * lerpf(data.y[first], data.y[second], blend)
	target.set_bone_pose_position(root, target.get_bone_pose_position(root).lerp(Vector3(rest.x, height, rest.z), k))
	var pelvis := links[0][1] as int
	target.set_bone_pose_position(pelvis, target.get_bone_pose_position(pelvis).lerp(target.get_bone_rest(pelvis).origin, k))

func pose(delta: float) -> void:
	# door wale log kam baar update hote hain (phone tez chale)
	if not is_visible_in_tree(): return  # chhupe log par mehnat nahi
	skip += delta
	var camera := get_viewport().get_camera_3d()
	if camera and camera.global_position.distance_to(global_position) > (35.0 if detail else 12.0) and skip < 0.1: return
	var step := skip
	skip = 0.0
	var k := minf(1.0, step * 14.0)
	var armed_still := gun_name != "" and speed < 0.3
	if busy > 0.0 or armed_still or crouching:
		var root := motion_bones[0]
		target.set_bone_pose_position(root, target.get_bone_pose_position(root).lerp(target.get_bone_rest(root).origin, k))
		turn_bone(root, target.get_bone_rest(root).basis.get_rotation_quaternion(), k)
		retarget(k)
		return
	var next := "idle" if speed < 0.25 else ("walk" if speed < 2.3 else "run")
	if next != clip:
		clip = next
		if next != "idle": frame_time = 0.0
	var data: Dictionary = motion.clips[("f_" if LOOKS[look][1] in FEMALE else "m_") + clip]
	# pair zameen par na phislein: animation ki raftaar = chalne ki raftaar
	frame_time += step * (clampf(speed / data.speed, 0.6, 1.9) if clip != "idle" else 1.0)
	mocap(k)
	if gun_name != "": retarget(k, true)

func act(name: String, time: float) -> void:
	busy = time
	current = name
	anim.speed_scale = 1.0
	anim.stop()
	anim.play(name, 0.1)

func set_look(index: int) -> void:
	worn.clear()
	look = index
	for child in get_children():
		child.free()
	current = ""
	_ready()

func set_gun(kind: String) -> void:
	gun_name = kind
	if not hand: return
	if gun_node: gun_node.queue_free()
	gun_node = null
	current = ""
	if kind == "": return
	gun_node = Node3D.new()
	gun_node.top_level = true
	add_child(gun_node)
	var model := MeshInstance3D.new()
	model.mesh = Weapons.mesh(kind)
	gun_node.add_child(model)

func set_armor(helmet: bool, vest: bool, bag := false) -> void:
	if not hand: return
	for item in [["helmet", "Bip01 Head", helmet], ["vest", "Bip01 Spine1", vest], ["bag", "Bip01 Spine1", bag]]:
		var key: String = item[0]
		if item[2] == worn.has(key): continue
		if not item[2]:
			worn[key].node.queue_free()
			worn.erase(key)
			continue
		var bone := BoneAttachment3D.new()
		target.add_child(bone)
		bone.bone_idx = target.find_bone(item[1])
		var node := MeshInstance3D.new()
		node.mesh = Weapons.mesh(key)
		node.top_level = true
		add_child(node)
		worn[key] = {"node": node, "bone": bone}

func wear() -> void:
	var turn := global_basis.orthonormalized()
	for key in worn:
		var item: Dictionary = worn[key]
		var lift: Vector3 = {"helmet": Vector3(0, 0.11, 0), "vest": Vector3(0, 0.04, 0), "bag": Vector3(0, 0.0, 0.2)}[key]  # +z = peeth
		item.node.visible = is_visible_in_tree()
		item.node.global_transform = Transform3D(turn, item.bone.global_position + turn * lift)

# goli chalte hi jhatka aur aag ki chamak
func kick() -> void:
	if not gun_node: return
	recoil = 1.0
	var flash := MeshInstance3D.new()
	var star := SphereMesh.new()
	star.radius = 0.05
	star.height = 0.1
	star.radial_segments = 6
	star.rings = 3
	flash.mesh = star
	flash.material_override = Weapons.paint(Color(1.0, 0.72, 0.2), 0.0, 1.0, 4.0)
	flash.position = Weapons.muzzle(gun_name)
	flash.scale = Vector3(1.0, 1.0, 2.6)
	flash.rotation.z = randf() * TAU
	gun_node.add_child(flash)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.65, 0.25)
	light.light_energy = 2.5
	light.omni_range = 4.0
	flash.add_child(light)
	get_tree().create_timer(0.05).timeout.connect(func():
		if is_instance_valid(flash): flash.queue_free())

func play(name: String) -> void:
	if name != current:
		current = name
		anim.play(name, 0.2)

func _process(delta: float) -> void:
	wear()
	if gun_node:
		gun_node.visible = is_visible_in_tree()
		var turn := global_basis.orthonormalized()
		recoil = move_toward(recoil, 0.0, delta * 9.0)
		gun_node.global_transform = Transform3D(turn * Basis(Vector3.RIGHT, recoil * 0.22), hand.global_position + turn*Vector3(0,0.02,-0.05 + recoil * 0.07))
	var d := global_position-last
	last = global_position
	var now := minf(Vector2(d.x,d.z).length()/maxf(delta,0.001), 8.0)
	speed = lerpf(speed, now, minf(1.0,delta*10.0))
	pose(delta)
	if busy > 0.0:
		busy -= delta
		return
	if crouching: play("Crouch_Fwd" if speed > 0.3 else "Crouch_Idle")
	elif gun_name != "": play("Pistol_Idle")
	else: play("Idle")
