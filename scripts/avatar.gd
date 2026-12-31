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
var backward := false  # nishana aage, chaal peeche
var airborne := false  # jahaz se koodte waqt: na daud, na parchhai
var frame_time := 0.0
var phase := randf()  # chaal ka chakkar (0-1); walk se run mein kadam nahi tootta
var person: Node3D
var lean := Vector2.ZERO  # x = aage jhukna, y = mod par jhukna
var last_yaw := 0.0
var last_speed := 0.0
var shade: MeshInstance3D
static var shade_mesh: QuadMesh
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
	ground_shadow()
	hand = BoneAttachment3D.new()
	target.add_child(hand)
	hand.bone_idx = target.find_bone("Bip01 R Hand")
	gun_node = null
	set_gun(gun_name)

func build_person() -> void:
	var key: String = LOOKS[look][1]
	person = load(PEOPLE+key+".fbx").instantiate()
	person.rotation.y = PI
	add_child(person)
	target = person.find_children("*","Skeleton3D",true,false)[0]
	for mi in person.find_children("*","MeshInstance3D",true,false):
		for i in mi.mesh.get_surface_count():
			var label: String = mi.mesh.surface_get_material(i).resource_name.to_lower()
			var m := StandardMaterial3D.new()
			m.roughness = 0.55 if "head" in label else 0.68
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			if not "opacity" in label:  # kinare par dhoop ki halki chamak: kirdaar ubhar kar dikhe
				m.rim_enabled = true
				m.rim = 0.4 if mine else 0.22
				m.rim_tint = 0.6
			if "opacity" in label:
				m.albedo_texture = load(PEOPLE+key+"_opacity.png")
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				m.alpha_scissor_threshold = 0.4
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
			else:
				var piece := "_head" if "head" in label else "_body"
				m.albedo_texture = load(PEOPLE+key+piece+".jpg")
				m.normal_enabled = detail
				if not detail: m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
				m.normal_texture = load(PEOPLE+key+piece+"_n.jpg")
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
	var cycle: float = frame_time / data.length if clip == "idle" else phase
	var at: float = fposmod(cycle, 1.0) * data.frames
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
	var run_at := 1.9 if clip == "run" else 2.3  # beech mein baar baar na badle
	clip = "idle" if speed < 0.2 else ("walk" if speed < run_at else "run")
	var data: Dictionary = motion.clips[("f_" if LOOKS[look][1] in FEMALE else "m_") + clip]
	# pair zameen par na phislein: animation ki raftaar = chalne ki raftaar
	frame_time += step
	if clip != "idle": phase = fposmod(phase + step * clampf(speed / data.speed, 0.7, 1.4) / data.length * (-1.0 if backward else 1.0), 1.0)
	mocap(k)
	if gun_name != "": retarget(k, true)

# tez daudte waqt aage aur mod par andar ki taraf halka jhukao
func body_lean(delta: float) -> void:
	if not person or delta <= 0.0: return
	var turn := wrapf(global_rotation.y - last_yaw, -PI, PI) / delta
	last_yaw = global_rotation.y
	var push := (speed - last_speed) / delta
	last_speed = speed
	var want := Vector2.ZERO
	if busy <= 0.0 and not crouching and speed > 0.3:
		want.x = clampf(speed * 0.012 + push * 0.008, -0.05, 0.12)
		want.y = clampf(turn * speed * 0.012, -0.10, 0.10)
	lean = lean.lerp(want, minf(1.0, delta * 7.0))
	person.basis = Basis(Vector3.BACK, lean.y) * Basis(Vector3.RIGHT, -lean.x) * Basis(Vector3.UP, PI)
	if shade: shade.visible = not airborne and absf(global_position.y - floor_y()) < 0.3

func floor_y() -> float:
	var body := get_parent() as CharacterBody3D
	return global_position.y + 1.0 if body and mine and not body.is_on_floor() else global_position.y

# pair ke neeche halki parchhai: banda zameen se juda dikhta hai
func ground_shadow() -> void:
	if not shade_mesh:
		var fade := Gradient.new()
		fade.set_color(0, Color(0, 0, 0, 0.5))
		fade.set_color(1, Color(0, 0, 0, 0.0))
		var tex := GradientTexture2D.new()
		tex.gradient = fade
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = tex
		shade_mesh = QuadMesh.new()
		shade_mesh.size = Vector2(0.85, 0.85)
		shade_mesh.orientation = PlaneMesh.FACE_Y
		shade_mesh.material = m
	shade = MeshInstance3D.new()
	shade.mesh = shade_mesh
	shade.position.y = 0.04
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shade)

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

# goli chalte hi jhatka, aag ki chamak aur khali khokha bahar
static var shell_mesh: CylinderMesh

func kick() -> void:
	if not gun_node: return
	recoil = {"Pistol": 1.0, "Rifle": 0.7, "Shotgun": 2.0, "Sniper": 2.2}.get(gun_name, 1.0)
	var big: float = 1.6 if gun_name in ["Shotgun", "Sniper"] else 1.0
	var glow := Weapons.paint(Color(1.0, 0.72, 0.2), 0.0, 1.0, 4.0)
	var flash := MeshInstance3D.new()
	var core := SphereMesh.new()
	core.radius = 0.035
	core.height = 0.07
	core.radial_segments = 6
	core.rings = 3
	flash.mesh = core
	flash.material_override = glow
	flash.position = Weapons.muzzle(gun_name)
	flash.scale = Vector3(1.0, 1.0, 3.0) * big
	flash.rotation.z = randf() * TAU
	gun_node.add_child(flash)
	for i in 3:  # sitare jaisi lapat
		var ray := MeshInstance3D.new()
		var blade := BoxMesh.new()
		blade.size = Vector3(0.2, 0.012, 0.012)
		ray.mesh = blade
		ray.material_override = glow
		ray.rotation.z = i * PI / 3.0
		flash.add_child(ray)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.65, 0.25)
	light.light_energy = 2.5 * big
	light.omni_range = 4.0
	flash.add_child(light)
	get_tree().create_timer(0.05).timeout.connect(flash.queue_free)
	if gun_name != "Sniper": eject_shell()

func eject_shell() -> void:
	if not shell_mesh:
		shell_mesh = CylinderMesh.new()
		shell_mesh.top_radius = 0.008
		shell_mesh.bottom_radius = 0.008
		shell_mesh.height = 0.035
		shell_mesh.radial_segments = 6
		shell_mesh.rings = 1
	var shell := MeshInstance3D.new()
	shell.mesh = shell_mesh
	shell.material_override = Weapons.paint(Color("c4332b") if gun_name == "Shotgun" else Color("d9a53a"), 0.8, 0.3)
	shell.top_level = true
	add_child(shell)
	var turn := global_basis.orthonormalized()
	var start := hand.global_position + turn * Vector3(0.04, 0.09, -0.08)
	shell.global_position = start
	var side := turn * Vector3(randf_range(0.3, 0.5), 0.0, randf_range(0.0, 0.15))
	var fly := shell.create_tween()
	fly.tween_property(shell, "global_position", start + side * 0.5 + Vector3(0, 0.18, 0), 0.14)
	fly.tween_property(shell, "global_position", start + side + Vector3(0, -0.9, 0), 0.3)
	fly.parallel().tween_property(shell, "rotation", Vector3(8.0, 3.0, 6.0), 0.3)
	fly.tween_callback(shell.queue_free)

# gun ki nali duniya mein kahan hai (goli ki lakeer yahin se)
func muzzle_point(fallback: Vector3) -> Vector3:
	if not gun_node or not is_visible_in_tree(): return fallback
	return hand.global_position + global_basis.orthonormalized() * (Vector3(0, 0.02, -0.05) + Weapons.muzzle(gun_name))

func play(name: String) -> void:
	if name != current:
		current = name
		anim.play(name, 0.2)

# kadmon ki awaaz (3D, isliye disha pata chalti hai)
var walked := 0.0
var steps: AudioStreamPlayer3D

func step_sound() -> void:
	if not is_instance_valid(steps):
		steps = AudioStreamPlayer3D.new()
		steps.stream = preload("res://scripts/sfx.gd").get_sound("step")
		steps.max_distance = 28.0
		steps.unit_size = 4.0
		add_child(steps)
	steps.volume_db = -12.0 if crouching else -2.0
	steps.pitch_scale = randf_range(0.85, 1.15)
	steps.play()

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
	if airborne: speed = 0.0
	if Vector2(d.x, d.z).length() > 0.005:
		var front := -global_basis.z
		backward = Vector2(front.x, front.z).normalized().dot(Vector2(d.x, d.z).normalized()) < -0.35
	if is_visible_in_tree() and absf(d.y) < 0.1 and d.length() < 1.0 and speed > 1.0 and now < 7.5:
		walked += Vector2(d.x, d.z).length()
		if walked > 1.5:
			walked = 0.0
			step_sound()
	body_lean(delta)
	pose(delta)
	if busy > 0.0:
		busy -= delta
		return
	if crouching: play("Crouch_Fwd" if speed > 0.3 else "Crouch_Idle")
	elif gun_name != "": play("Pistol_Idle")
	else: play("Idle")
