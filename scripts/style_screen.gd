extends CanvasLayer
# STYLE: pet, gun skin aur match ke button ka size
const Icon = preload("res://scripts/icon.gd")
const Pet = preload("res://scripts/pet.gd")
const SKINS := [["ASLI", "ffffff"], ["LAVA", "ff6a3d"], ["ZEHER", "8dff5a"], ["GULAAB", "ff7ab0"], ["BARF", "8fe6ff"]]
var game
var root: Control

func _init(g) -> void:
	game = g
	layer = 30

func _ready() -> void:
	draw_page()

func draw_page() -> void:
	if root: root.queue_free()
	var back := ColorRect.new()
	back.color = Color(0.03, 0.04, 0.12, 0.98)
	back.size = get_viewport().get_visible_rect().size
	root = back
	add_child(root)
	var box := VBoxContainer.new()
	box.position = Vector2(40, 24)
	box.add_theme_constant_override("separation", 6)
	root.add_child(box)
	var close := chip("✕  BAND KARO", false)
	close.pressed.connect(queue_free)
	box.add_child(close)
	var full: Dictionary = preload("res://scripts/bundles.gd").FULL
	row(box, "FULL BUNDLE", ["UTAARO"] + full.values().slice(0, 5).map(func(x): return x[0]), "pass", "bundle", [""] + full.keys().slice(0, 5), 0)
	row(box, "PET", Pet.PETS.map(func(p): return p[0]), "pet", "id", [0, 1, 2, 3, 4], 0)
	row(box, "GUN SKIN", SKINS.map(func(s): return s[0]), "skin", "gun", [0, 1, 2, 3, 4], 0)
	row(box, "BUTTON SIZE", ["CHHOTA", "NORMAL", "BADA"], "hud", "size", [0.85, 1.0, 1.2], 1)
	var note := Label.new()
	note.text = "Gun skin aur button size game dobara kholne par lagenge."
	box.add_child(note)

func row(box: VBoxContainer, title: String, names: Array, section: String, key: String, values: Array, start: int) -> void:
	var head := Label.new()
	head.text = title
	head.add_theme_font_size_override("font_size", 22)
	head.add_theme_color_override("font_color", Color("ffd45a"))
	box.add_child(head)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	box.add_child(line)
	var now = game.pref(section, key, values[start])
	for i in values.size():
		var v = values[i]
		var b := chip(names[i], str(now) == str(v))
		if key == "gun":
			b.icon = Icon.texture("rifle", 48)
			for state in ["icon_normal_color", "icon_hover_color", "icon_pressed_color"]:
				b.add_theme_color_override(state, Color(SKINS[i][1]))
		b.pressed.connect(func():
			game.keep(section, key, v)
			if section == "pet" and game.has_node("Pet"): game.get_node("Pet").build(v)
			if section == "pass" and game.has_method("wear"): game.wear()
			draw_page.call_deferred())
		line.add_child(b)

func chip(text: String, on: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(136, 46)
	var s := StyleBoxFlat.new()
	s.bg_color = Color("8a5a08") if on else Color(0.07, 0.11, 0.24)
	s.border_color = Color("ffd45a") if on else Color(1, 1, 1, 0.2)
	s.set_border_width_all(2)
	s.set_corner_radius_all(12)
	for state in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, s)
	return b
