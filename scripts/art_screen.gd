extends Control
# Premium tasveer wali screen: art 1376x768, uske upar asli button aur game ka asli data
const ART := Vector2(1376, 768)
const BOLD := preload("res://assets/fonts/BarlowSemiCondensed-Bold.ttf")
const GOLD := Color(1.0, 0.82, 0.4)
var stage: Control

func setup(file: String, view: Vector2) -> void:
	size = view
	mouse_filter = Control.MOUSE_FILTER_STOP
	picture(self, file + "_blur.jpg", Rect2(Vector2.ZERO, view)).modulate = Color(0.55, 0.55, 0.55)
	var zoom := minf(view.x / ART.x, view.y / ART.y)
	stage = Control.new()
	stage.size = ART
	stage.scale = Vector2(zoom, zoom)
	stage.position = ((view - ART * zoom) / 2.0).floor()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	picture(stage, file + ".jpg", Rect2(Vector2.ZERO, ART))

func picture(parent: Node, file: String, area: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load("res://assets/ui/" + file)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.position = area.position
	t.size = area.size
	parent.add_child(t)
	return t

func words(value: String, area: Rect2, font: int, color := Color.WHITE, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_override("font", BOLD)
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.clip_text = true
	l.position = area.position
	l.size = area.size
	stage.add_child(l)
	return l

func style(fill: Color, edge := Color(0, 0, 0, 0), corner := 8, width := 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(width if edge.a > 0.0 else 0)
	s.set_corner_radius_all(corner)
	return s

func plate(area: Rect2, fill: Color, edge := Color(0, 0, 0, 0), corner := 8) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", style(fill, edge, corner))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.position = area.position
	p.size = area.size
	stage.add_child(p)
	return p

func meter(area: Rect2, ratio: float, fill := Color(0.93, 0.68, 0.25)) -> void:
	plate(area, Color(0.07, 0.07, 0.08), Color(0, 0, 0, 0), 6)
	if ratio > 0.0:
		plate(Rect2(area.position, Vector2(maxf(area.size.y, area.size.x * minf(ratio, 1.0)), area.size.y)), fill, Color(0, 0, 0, 0), 6)

# tasveer ke button par adrishya button: dabate hi chamak, band ho to andhera
func tap(area: Rect2, action: Callable, corner := 10) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "focus"]: b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.add_theme_stylebox_override("pressed", style(Color(1, 1, 1, 0.25), Color(0, 0, 0, 0), corner))
	b.add_theme_stylebox_override("disabled", style(Color(0, 0, 0, 0.5), Color(0, 0, 0, 0), corner))
	b.position = area.position
	b.size = area.size
	b.pressed.connect(action)
	stage.add_child(b)
	return b

func toast(value: String) -> void:  # chhota sandesh, apne aap gayab
	var p := plate(Rect2(388, 340, 600, 74), Color(0.05, 0.05, 0.06, 0.95), GOLD, 14)
	var l := words(value, Rect2(388, 340, 600, 74), 30, GOLD)
	for node in [p, l]:
		var t: Tween = node.create_tween()
		t.tween_interval(1.4)
		t.tween_property(node, "modulate:a", 0.0, 0.3)
		t.tween_callback(node.queue_free)

# sunehre button par chalti chamak
func shine(area: Rect2) -> void:
	var box := Control.new()
	box.clip_contents = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.position = area.position + Vector2(10, 8)
	box.size = area.size - Vector2(20, 16)
	stage.add_child(box)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 0.85, 0.55), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	var light := TextureRect.new()
	light.texture = tex
	light.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	light.size = Vector2(70, box.size.y)
	light.position.x = -70
	box.add_child(light)
	var t := light.create_tween().set_loops()
	t.tween_property(light, "position:x", box.size.x, 0.8).from(-70.0)
	t.tween_interval(1.6)

# neeche se udti chingariyan
func embers() -> void:
	var p := CPUParticles2D.new()
	p.amount = 35
	p.lifetime = 6.0
	p.preprocess = 4.0
	p.position = Vector2(ART.x / 2.0, ART.y)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(ART.x / 2.0, 6)
	p.direction = Vector2(0.3, -1)
	p.spread = 20.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 110.0
	p.scale_amount_min = 1.5
	p.scale_amount_max = 4.0
	p.color = Color(1.0, 0.62, 0.2, 0.7)
	stage.add_child(p)
