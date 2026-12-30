extends CanvasLayer
# Premium settings: khelte waqt bhi yahin khulta hai, lobby mein nahi bhejta. Offline match ruk jata hai.
const ArtScreen = preload("res://scripts/art_screen.gd")
const BOLD := preload("res://assets/fonts/BarlowSemiCondensed-Bold.ttf")
var game
var list: Control
var list_home: Node
var list_spot := 0
var hidden_rows: Array = []
var hud: CanvasLayer
var playing := false
var paused_here := false

static func open(g) -> void:
	if g.has_node("Settings"): return
	var screen = load("res://scripts/settings_screen.gd").new()
	screen.name = "Settings"
	screen.game = g
	g.add_child(screen)

func _ready() -> void:
	layer = 18
	process_mode = Node.PROCESS_MODE_ALWAYS
	var view := get_viewport().get_visible_rect().size
	playing = not game.menu.visible
	if playing:  # chalna, goli sab roko aur game ke button chhupao
		game.touch_id = -1
		game.look_id = -1
		game.stick = Vector2.ZERO
		if game.joystick_knob: game.joystick_knob.position = game.joystick_base - Vector2(22, 22)
		game.fire_held = false
		game.run_lock = false
		hud = game.punch_button.get_parent()
		hud.visible = false
		var live: bool = game.obr if game.br else game.online_mode
		if not live:
			get_tree().paused = true
			paused_here = true

	var back := TextureRect.new()
	back.texture = load("res://assets/ui/event_blur.jpg")
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.size = view
	back.modulate = Color(0.4, 0.4, 0.43, 0.97)
	add_child(back)
	var panel := Panel.new()
	var w := minf(780.0, view.x - 24.0)
	panel.size = Vector2(w, view.y - 24.0)
	panel.position = Vector2((view.x - w) / 2.0, 12)
	panel.add_theme_stylebox_override("panel", box(Color(0.08, 0.085, 0.095, 0.98), Color(0.75, 0.57, 0.26), 16))
	add_child(panel)
	text(panel, "SETTINGS", Rect2(24, 8, 300, 44), 32, ArtScreen.GOLD)
	button(panel, "✕", Rect2(w - 64, 10, 52, 42), Color(0.38, 0.09, 0.09), close)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(24, 62)
	scroll.size = Vector2(w - 316, panel.size.y - 76)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 12
	panel.add_child(scroll)
	list = game.panels["settings"]  # lobby wali hi list: har button pehle jaisa kaam karta hai
	list_home = list.get_parent()
	list_spot = list.get_index()
	list_home.remove_child(list)
	scroll.add_child(list)
	list.visible = true
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pass_touch(list)
	if playing:
		for c in list.get_children():
			if c == game.account_label or c == game.account_button or (c is Label and c.text == "▍ACCOUNT"):
				c.visible = false
				hidden_rows.append(c)

	var x := w - 266
	button(panel, "▶  WAPAS KHELO" if playing else "✓  HO GAYA", Rect2(x, 70, 242, 66), Color(0.72, 0.47, 0.08), close)
	if playing:
		text(panel, "Game ruka hua hai" if paused_here else "Online match chal raha hai", Rect2(x, 146, 242, 30), 18, Color(0.75, 0.78, 0.85))
		var out := button(panel, "LOBBY MEIN JAO", Rect2(x, panel.size.y - 76, 242, 56), Color(0.45, 0.1, 0.1), Callable())
		out.pressed.connect(func():
			if out.has_meta("sure"): leave_match()
			else:
				out.set_meta("sure", true)
				out.text = "PAKKA? DOBARA DABAO")

func box(fill: Color, edge: Color, corner: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(2)
	s.set_corner_radius_all(corner)
	return s

func text(parent: Node, value: String, area: Rect2, font: int, color: Color) -> void:
	var l := Label.new()
	l.text = value
	l.add_theme_font_override("font", BOLD)
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", color)
	l.position = area.position
	l.size = area.size
	parent.add_child(l)

func button(parent: Node, value: String, area: Rect2, fill: Color, action: Callable) -> Button:
	var b := Button.new()
	b.text = value
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", BOLD)
	b.add_theme_font_size_override("font_size", 22)
	for state in ["normal", "hover"]: b.add_theme_stylebox_override(state, box(fill, Color(1.0, 0.82, 0.4, 0.8), 10))
	b.add_theme_stylebox_override("pressed", box(fill.lightened(0.25), Color.WHITE, 10))
	b.position = area.position
	b.size = area.size
	if action.is_valid(): b.pressed.connect(action)
	parent.add_child(b)
	return b

func pass_touch(node: Node) -> void:  # button par ungli ghaseet kar bhi scroll ho
	for c in node.get_children():
		if c is Button: c.mouse_filter = Control.MOUSE_FILTER_PASS
		pass_touch(c)

func restore() -> void:
	if paused_here:
		get_tree().paused = false
		paused_here = false
	if is_instance_valid(hud): hud.visible = true
	hud = null
	if is_instance_valid(list) and list.get_parent() != list_home and is_instance_valid(list_home):
		for c in hidden_rows: c.visible = true
		list.get_parent().remove_child(list)
		list_home.add_child(list)
		list_home.move_child(list, list_spot)
		list.visible = game.open_panel == "settings"

func close() -> void:
	if is_queued_for_deletion(): return
	restore()
	var home = game.get_node_or_null("Home")
	if home: home.redraw()
	queue_free()

func leave_match() -> void:
	var g = game
	close()
	g.disconnect_online("")
	g.open_home.call_deferred()

func _process(_delta: float) -> void:
	if playing and (game.menu.visible or game.phase == "over"): close()
