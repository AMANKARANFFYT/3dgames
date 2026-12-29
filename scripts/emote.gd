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
	var panel := PanelContainer.new()
	panel.name = "EmoteList"
	panel.position = Vector2(242, 108)
	panel.add_theme_stylebox_override("panel", UiSkin.box(Color(0.02, 0.04, 0.09, 0.90), Color("45d6ff"), 6, 1))
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 6)
	panel.add_child(wrap)
	var head := HBoxContainer.new()
	wrap.add_child(head)
	var title := Label.new()
	title.text = "EMOTES"
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color("ffd45a"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := Button.new()
	close.text = "✕"
	close.custom_minimum_size = Vector2(30, 26)
	close.add_theme_font_size_override("font_size", 12)
	close.add_theme_stylebox_override("normal", UiSkin.box(Color(0.25, 0.06, 0.09, 0.9), Color("ff5b6b"), 4, 1))
	close.pressed.connect(func(): panel.queue_free())
	head.add_child(close)
	var list := GridContainer.new()
	list.columns = 3
	list.add_theme_constant_override("h_separation", 6)
	list.add_theme_constant_override("v_separation", 6)
	wrap.add_child(list)
	for item in ["HELLO", "SALAAM", "HERO", "JEET", "NAACH", "BHANGRA", "NAMASTE", "TAALI", "FLEX", "GHOOMO", "KOODO", "STRETCH", "TALWAR", "JADU", "BOXING"]:
		var b := Button.new()
		b.text = item
		b.custom_minimum_size = Vector2(96, 36)
		b.add_theme_font_size_override("font_size", 11)
		b.add_theme_stylebox_override("normal", UiSkin.box(Color(0.05, 0.09, 0.16, 0.88), Color(1, 1, 1, 0.35), 4, 1))
		b.add_theme_stylebox_override("hover", UiSkin.box(Color(0.10, 0.18, 0.30, 0.96), Color("ffd45a"), 4, 1))
		b.add_theme_stylebox_override("pressed", UiSkin.box(Color(0.32, 0.24, 0.06, 0.96), Color("ffe082"), 4, 2))
		b.pressed.connect(func():
			load("res://scripts/emote.gd").play(game.stage_avatar, item.to_lower())
			panel.queue_free())
		list.add_child(b)
	game.lobby_ui.add_child(panel)

# poore sharir wali chaal: animation ka naam, waqt
const CLIPS := {"talwar": ["Sword_Attack", 1.6], "jadu": ["Spell_Simple_Shoot", 1.0], "boxing": ["Punch_Cross", 0.9]}
var home := Transform3D()
var old_gun := ""

# lobby ka hero: bandook rakh kar emote, phir wapas
static func play(av, k: String) -> void:
	if av.has_node("Emote"): return
	var e: Node = load("res://scripts/emote.gd").new(k)
	e.name = "Emote"
	e.old_gun = av.gun_name
	av.set_gun("")
	av.add_child(e)

func _ready() -> void:
	home = get_parent().transform
	if CLIPS.has(kind): get_parent().act(CLIPS[kind][0], CLIPS[kind][1])

func finish() -> void:
	var av = get_parent()
	av.transform = home
	if av.gun_name == "": av.set_gun(old_gun)
	queue_free()

func _process(delta: float) -> void:
	t += delta
	# chalne ya gun badalne par emote turant band
	if get_parent().speed > 0.6 or get_parent().gun_name != "":
		finish()
		return
	if t > (float(CLIPS[kind][1]) if CLIPS.has(kind) else 3.0):
		finish()
		return
	if CLIPS.has(kind): return
	var av = get_parent()
	if kind == "ghoomo": av.rotation.y = home.basis.get_euler().y + t / 3.0 * TAU * 2.0
	if kind == "koodo" or kind == "bhangra": av.position.y = home.origin.y + absf(sin(t * (5.0 if kind == "koodo" else 8.0))) * (0.45 if kind == "koodo" else 0.08)
	var s := sin(t * 8.0)
	for side in ["L ", "R "]:
		var x := -1.0 if side == "L " else 1.0
		var upper := Vector3.ZERO
		var lower := Vector3.ZERO
		if kind == "jeet":
			upper = Vector3(x * 0.8, 0.35, 0)
			lower = Vector3(x * 0.35, 0.85, 0)
		elif kind == "naach":
			upper = Vector3(x, s * x * 0.5, -0.2)
			lower = Vector3(x * 0.2, 0.7 + s * x * 0.5, -0.5)
		elif kind == "bhangra":
			upper = Vector3(x * 0.9, 0.35 + s * 0.3, -0.1)
			lower = Vector3(x * 0.1, 1, -0.1)
		elif kind == "namaste":
			upper = Vector3(x * 0.35, -0.85, -0.3)
			lower = Vector3(-x * 0.7, 0.45, -0.55)
		elif kind == "taali":
			upper = Vector3(x * 0.3, -0.5, -0.8)
			lower = Vector3(-x * (0.45 + 0.35 * sin(t * 14.0)), 0.25, -0.85)
		elif kind == "ghoomo" or kind == "koodo":
			upper = Vector3(x, 0.15, 0)
			lower = Vector3(x, 0.4, 0)
		elif kind == "flex":
			upper = Vector3(x, 0.05, 0)
			lower = Vector3(-x * 0.2, 1, 0)
		elif kind == "kamar":
			upper = Vector3(x * 0.8, -0.6, 0.1)
			lower = Vector3(-x * 0.7, -0.6, -0.1)
		elif kind == "dua":
			upper = Vector3(x * 0.3, -0.8, -0.4)
			lower = Vector3(-x * 0.2, 0.25, -0.9)
		elif kind == "udaan":
			upper = Vector3(x, s * 0.25, 0)
			lower = Vector3(x, s * 0.45, 0)
		elif kind == "stretch":
			upper = Vector3(x * 0.2, 1, 0)
			lower = Vector3(-x * 0.35, 1, 0)
		elif side == "R " and kind == "ishara":
			upper = Vector3(0.25, 0.05, -1)
			lower = Vector3(0.1, 0.05, -1)
		elif side == "R " and kind == "hero":
			upper = Vector3(0.3, 1, 0)
			lower = Vector3(0.05, 1, 0)
		elif side == "R " and (kind == "hello" or kind == "salaam"):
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
	var goal_q := (parent.inverse() * turned).orthonormalized().get_rotation_quaternion()
	var blend := minf(1.0, t / 0.25) * minf(1.0, (3.0 - t) / 0.35)
	blend = clampf(blend, 0.0, 1.0)
	sk.set_bone_pose_rotation(a, sk.get_bone_pose_rotation(a).slerp(goal_q, maxf(0.18, blend)))
