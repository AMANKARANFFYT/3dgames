extends Control
# Match dhoondhne ka screen: timer, cancel, phir match shuru (saamne computer khiladi)
var game
var passed := 0.0
var wait := randf_range(3.0, 5.0)
var clock: Label

func _init(g) -> void:
	game = g

func _ready() -> void:
	size = get_viewport_rect().size  # poori screen: peeche ke button band
	box(Rect2(size.x / 2 - 150, 0, 300, 74), Color("f5b400"))
	label("MATCH DHOONDH RAHE HAIN", Rect2(size.x / 2 - 150, 6, 250, 22), 14, Color("241600"))
	clock = label("", Rect2(size.x / 2 - 150, 28, 250, 40), 30, Color("241600"))
	var cancel := Button.new()
	cancel.text = "✕"
	cancel.flat = true
	cancel.position = Vector2(size.x / 2 + 96, 12)
	cancel.size = Vector2(52, 52)
	cancel.add_theme_font_size_override("font_size", 30)
	cancel.add_theme_color_override("font_color", Color("241600"))
	cancel.pressed.connect(queue_free)
	add_child(cancel)
	box(Rect2(size.x - 314, size.y - 110, 296, 94), Color("8a6a10"))
	label("MATCHING...", Rect2(size.x - 314, size.y - 110, 296, 94), 38, Color("2a1800"))

func box(r: Rect2, fill: Color) -> void:
	var p := Panel.new()
	var st := StyleBoxFlat.new()
	st.bg_color = fill
	st.border_color = Color("fff3b0")
	st.set_border_width_all(3)
	st.set_corner_radius_all(14)
	st.shadow_size = 10
	st.shadow_color = Color(1.0, 0.75, 0.1, 0.4)
	p.add_theme_stylebox_override("panel", st)
	p.position = r.position
	p.size = r.size
	add_child(p)

func label(text: String, r: Rect2, font: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = r.position
	l.size = r.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", color)
	add_child(l)
	return l

func _process(delta: float) -> void:
	passed += delta
	clock.text = "00:%02d / 00:05" % mini(int(passed), 59)
	if passed >= wait and not is_queued_for_deletion():
		queue_free()
		game.load_br()
