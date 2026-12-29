extends Node
# emote: baahon ko seedha disha dekar ghumate hain
const UiSkin = preload("res://scripts/skin.gd")
var kind := "hello"
var t := 0.0

func _init(k: String) -> void:
	kind = k

static func menu(game) -> void:
	if game.lobby_ui.has_node("EmoteList"):
		game.lobby_ui.get_node("EmoteList").free()
		return
	var list := VBoxContainer.new()
	list.name = "EmoteList"
	list.position = Vector2(244, 230)
	for item in ["HELLO", "SALAAM", "JEET", "NAACH"]:
		var b := Button.new()
		b.text = item
		b.custom_minimum_size = Vector2(130, 44)
		for state in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, UiSkin.box(Color(0.08, 0.1, 0.24), Color("ffd45a"), 12, 2))
		b.pressed.connect(func():
			game.avatar.add_child(load("res://scripts/emote.gd").new(item.to_lower()))
			list.queue_free())
		list.add_child(b)
	game.lobby_ui.add_child(list)

func _process(delta: float) -> void:
	t += delta
	if t > 3.0:
		queue_free()
		return
	var s := sin(t * 8.0)
	for side in ["L ", "R "]:
		var x := -1.0 if side == "L " else 1.0
		var upper := Vector3.ZERO
		var lower := Vector3.ZERO
		if kind == "jeet":
			upper = Vector3(x * 0.6, 0.8, 0)
			lower = Vector3(x * 0.3, 1, 0)
		elif kind == "naach":
			upper = Vector3(x, s * x * 0.5, -0.2)
			lower = Vector3(x * 0.2, 0.7 + s * x * 0.5, -0.5)
		elif side == "R ":
			upper = Vector3(0.8, 0.3, 0) if kind == "hello" else Vector3(0.9, 0.1, -0.3)
			lower = Vector3(s * 0.5, 1, 0) if kind == "hello" else Vector3(-0.8, 0.6, -0.1)
		else:
			continue
		aim(side + "UpperArm", side + "Forearm", upper)
		aim(side + "Forearm", side + "Hand", lower)

func aim(from: String, to: String, dir: Vector3) -> void:
	var av = get_parent()
	var sk: Skeleton3D = av.target
	var a := sk.find_bone("Bip01 " + from)
	var b := sk.find_bone("Bip01 " + to)
	if a < 0 or b < 0: return
	var here := sk.get_bone_global_pose(a)
	var now := (sk.get_bone_global_pose(b).origin - here.origin).normalized()
	var world: Vector3 = av.global_basis.orthonormalized() * dir
	var want := (sk.global_basis.orthonormalized().inverse() * world).normalized()
	var turned := Basis(Quaternion(now, want)) * here.basis.orthonormalized()
	var parent := sk.get_bone_global_pose(sk.get_bone_parent(a)).basis.orthonormalized()
	sk.set_bone_pose_rotation(a, (parent.inverse() * turned).orthonormalized().get_rotation_quaternion())
