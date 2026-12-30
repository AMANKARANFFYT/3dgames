extends CanvasLayer
# ID card: nickname aur pakki UID
const BOLD := preload("res://assets/fonts/BarlowSemiCondensed-Bold.ttf")
const GOLD := Color(1.0, 0.8, 0.3)
var who := ""
var uid := ""
signal closed

static func uid_of(key: String) -> String:
	return str(10000000000 + key.sha256_text().left(12).hex_to_int() % 90000000000)

static func random_uid() -> String:
	return uid_of(Crypto.new().generate_random_bytes(32).hex_encode())

func _init(nick: String, id: String) -> void:
	who = nick
	uid = id

const SPEAKER := "Priya"
const SIZE := Vector2(1344, 756)
var stage: Control

func _ready() -> void:
	layer = 40
	var view := get_viewport().get_visible_rect().size
	var art: Texture2D = load("res://assets/ui/id_bg.jpg")
	var back := picture(self, art, view, TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	back.modulate = Color(0.35, 0.35, 0.4)
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	stage = Control.new()
	stage.size = SIZE
	var zoom := minf(view.x / SIZE.x, view.y / SIZE.y)
	stage.scale = Vector2(zoom, zoom)
	stage.position = (view - SIZE * zoom) / 2.0
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	picture(stage, art, SIZE, TextureRect.STRETCH_SCALE)
	words(who, Rect2(440, 330, 464, 66), 58, Color(1.0, 0.82, 0.45))
	words("UID: " + uid, Rect2(440, 402, 464, 32), 24, GOLD)
	var copy := hotspot(Rect2(770, 404, 84, 28))
	copy.text = "COPY"
	copy.pressed.connect(func():
		DisplayServer.clipboard_set(uid)
		copy.text = "COPIED")
	hotspot(Rect2(520, 588, 304, 50)).pressed.connect(func():
		closed.emit()
		queue_free())
	# niche ki line apne aap likhi jaati hai
	var line := RichTextLabel.new()
	line.bbcode_enabled = true
	line.scroll_active = false
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.position = Vector2(255, 678)
	line.size = Vector2(834, 40)
	line.add_theme_font_override("normal_font", BOLD)
	line.add_theme_font_size_override("normal_font_size", 26)
	line.text = "[center][color=#ffc83d]%s:[/color] This is your ID card. Keep it safe.[/center]" % SPEAKER
	line.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	line.visible_characters = 0
	stage.add_child(line)
	var total := line.get_total_character_count()
	create_tween().tween_property(line, "visible_characters", total, total * 0.05).set_delay(0.8)

func picture(parent: Node, art: Texture2D, dim: Vector2, mode: int) -> TextureRect:
	var t := TextureRect.new()
	t.texture = art
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = mode
	t.size = dim
	parent.add_child(t)
	return t

func words(value: String, area: Rect2, font: int, color: Color) -> void:
	var t := Label.new()
	t.text = value
	t.position = area.position
	t.size = area.size
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.add_theme_font_override("font", BOLD)
	t.add_theme_font_size_override("font_size", font)
	t.add_theme_color_override("font_color", color)
	t.add_theme_color_override("font_outline_color", Color(0.25, 0.08, 0.0))
	t.add_theme_constant_override("outline_size", 6)
	stage.add_child(t)

func hotspot(area: Rect2) -> Button:
	var b := Button.new()
	b.position = area.position
	b.size = area.size
	for state in ["normal", "hover", "focus"]: b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var down := StyleBoxFlat.new()
	down.bg_color = Color(1, 1, 1, 0.25)
	b.add_theme_stylebox_override("pressed", down)
	b.add_theme_font_override("font", BOLD)
	b.add_theme_font_size_override("font_size", 18)
	stage.add_child(b)
	return b
