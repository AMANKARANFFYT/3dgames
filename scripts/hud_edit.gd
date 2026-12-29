extends CanvasLayer
# match ke button ungli se kheench kar jagah badlo
var game
var view := Vector2.ZERO

func _init(g) -> void:
	game = g
	layer = 30

func _ready() -> void:
	view = get_viewport().get_visible_rect().size
	var back := ColorRect.new()
	back.color = Color(0.03, 0.04, 0.12, 0.96)
	back.size = view
	add_child(back)
	for key in game.placed:
		add_handle(key)
	top_button("HO GAYA ✓", view.x / 2.0 - 150).pressed.connect(queue_free)
	top_button("RESET", view.x / 2.0 + 10).pressed.connect(func():
		var saved := ConfigFile.new()
		saved.load("user://settings.cfg")
		if saved.has_section("hudpos"): saved.erase_section("hudpos")
		saved.save("user://settings.cfg")
		for key in game.placed: game.placed[key][0].position = game.placed[key][1]
		queue_free())

func top_button(text: String, x: float) -> Button:
	var b := Button.new()
	b.text = text
	b.position = Vector2(x, 8)
	b.size = Vector2(140, 46)
	add_child(b)
	return b

func add_handle(key: String) -> void:
	var button = game.placed[key][0]
	if not is_instance_valid(button) or not button.visible: return
	var handle := TextureRect.new()
	handle.texture = button.texture_normal
	handle.position = button.position
	handle.mouse_filter = Control.MOUSE_FILTER_STOP
	var tag := Label.new()
	tag.text = key
	tag.size = handle.texture.get_size()
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	handle.add_child(tag)
	handle.gui_input.connect(func(e):
		if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			handle.position = (handle.position + e.relative).clamp(Vector2.ZERO, view - handle.size)
			button.position = handle.position
		elif e is InputEventMouseButton and not e.pressed:
			game.keep("hudpos", key, handle.position))
	add_child(handle)
