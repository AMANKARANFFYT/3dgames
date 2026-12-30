extends CanvasLayer
# Pehli baar: Google (Gmail) se login ya Guest. Password game mein kabhi nahi maangte.
signal done(name: String, email: String)
const GOLD := Color(1.0, 0.8, 0.35)
var server := ""
var secret := ""
var info: Label
var google: Button
var http: HTTPRequest
var wait := 0.0
var left := 0.0
const ART := Vector2(1376, 768)  # tasveer ka size; saari jagah isi ke hisaab se
const FONT := preload("res://assets/fonts/BarlowSemiCondensed-SemiBold.ttf")
const BOLD := preload("res://assets/fonts/BarlowSemiCondensed-Bold.ttf")
const NAMES := ["Toofan", "Sher", "Baazigar", "Cheetah", "Sultan", "Shikari", "Bijli", "Rocky"]
const FADE := "shader_type canvas_item;\nuniform float side = 0.0;\nuniform float top = 0.0;\nvoid fragment() {\n\tif (side > 0.0) COLOR.a *= smoothstep(0.0, side, UV.x) * smoothstep(0.0, side, 1.0 - UV.x);\n\tif (top > 0.0) COLOR.a *= smoothstep(0.0, top, UV.y) * smoothstep(0.0, top, 1.0 - UV.y);\n}"
var stage: Control
var box: LineEdit
var count: Label
var home := Vector2.ZERO
var account_id := ""  # Google/Facebook ki pakki id
var zoom := 1.0

func _ready() -> void:
	layer = 20
	server = FileAccess.get_file_as_string("res://login_server.txt").strip_edges().trim_suffix("/")
	var view := get_viewport().get_visible_rect().size
	var root := Control.new()
	root.size = view
	add_child(root)
	var blur := picture(root, "login_blur", Vector2.ZERO, view)
	blur.mouse_filter = Control.MOUSE_FILTER_STOP  # peeche ke button na dabein
	zoom = minf(view.x / ART.x, view.y / ART.y)
	home = ((view - ART * zoom) / 2.0).floor()
	stage = Control.new()
	stage.size = ART
	stage.scale = Vector2(zoom, zoom)
	stage.position = home
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(stage)
	var art := picture(stage, "login_bg", Vector2.ZERO, ART)
	var shader := Shader.new()
	shader.code = FADE
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("side", 0.045 if home.x > 2.0 else 0.0)
	mat.set_shader_parameter("top", 0.06 if home.y > 2.0 else 0.0)
	art.material = mat
	embers()

	count = words("0/12", 26, Color(0.82, 0.82, 0.86), Rect2(860, 304, 108, 36), HORIZONTAL_ALIGNMENT_RIGHT)
	box = LineEdit.new()
	box.placeholder_text = "Enter nickname"
	box.max_length = 12
	box.position = Vector2(408, 344)
	box.size = Vector2(492, 62)
	box.add_theme_font_override("font", FONT)
	box.add_theme_font_size_override("font_size", 34)
	box.add_theme_color_override("font_color", Color.WHITE)
	box.add_theme_color_override("font_placeholder_color", Color(0.72, 0.72, 0.78))
	box.add_theme_color_override("caret_color", Color(1.0, 0.82, 0.3))
	for state in ["normal", "focus", "read_only"]:
		var clean := StyleBoxEmpty.new()
		clean.content_margin_left = 16
		box.add_theme_stylebox_override(state, clean)
	stage.add_child(box)
	box.text_changed.connect(func(_t): typed())
	box.text_submitted.connect(func(_t): go())

	var dice := hotspot(Rect2(905, 343, 66, 64), 14)
	dice.pressed.connect(func():
		box.text = NAMES.pick_random() + str(randi() % 1000)
		box.caret_column = box.text.length()
		typed())

	var line := RichTextLabel.new()
	line.bbcode_enabled = true
	line.scroll_active = false
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.position = Vector2(400, 424)
	line.size = Vector2(576, 44)
	line.add_theme_font_override("normal_font", FONT)
	line.add_theme_font_size_override("normal_font_size", 27)
	line.text = "[center]You can change it [color=#f5953a]for free[/color] later[/center]"
	stage.add_child(line)

	glow(Rect2(557, 519, 262, 72))
	shine(Rect2(562, 521, 252, 66))
	var play := hotspot(Rect2(556, 518, 264, 74), 12)
	play.pressed.connect(go)

	info = words("", 28, Color(0.95, 0.95, 0.98), Rect2(278, 700, 820, 52), HORIZONTAL_ALIGNMENT_CENTER)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	say("First, tell me what nickname you would like to use.")
	account_popup()

	root.modulate.a = 0.0
	create_tween().tween_property(root, "modulate:a", 1.0, 0.45)
	http = HTTPRequest.new()
	http.timeout = 70.0
	add_child(http)
	http.request_completed.connect(answer)

func picture(parent: Node, file: String, pos: Vector2, size: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load("res://assets/ui/%s.jpg" % file)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.position = pos
	t.size = size
	parent.add_child(t)
	return t

func words(value: String, font_size: int, color: Color, area: Rect2, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.position = area.position
	l.size = area.size
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stage.add_child(l)
	return l

# tasveer ke button ke upar adrishya button; dabane par halki chamak
func hotspot(area: Rect2, corner: int) -> Button:
	var b := Button.new()
	b.position = area.position
	b.size = area.size
	b.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "focus"]:
		var st := StyleBoxFlat.new()
		st.bg_color = Color(1, 1, 1, 0.28 if state == "pressed" else 0.0)
		st.set_corner_radius_all(corner)
		b.add_theme_stylebox_override(state, st)
	stage.add_child(b)
	return b

func glow(area: Rect2) -> void:  # LET'S GO ke chaaron taraf dhadakti roshni
	var p := Panel.new()
	p.position = area.position
	p.size = area.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.draw_center = false
	st.set_corner_radius_all(14)
	st.shadow_color = Color(1.0, 0.78, 0.15, 0.55)
	st.shadow_size = 22
	p.add_theme_stylebox_override("panel", st)
	stage.add_child(p)
	var pulse := p.create_tween().set_loops()
	pulse.tween_property(p, "modulate:a", 0.25, 0.9).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(p, "modulate:a", 1.0, 0.9).set_trans(Tween.TRANS_SINE)

func shine(area: Rect2) -> void:  # button par se guzarti chamak
	var clip := Control.new()
	clip.position = area.position
	clip.size = area.size
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(clip)
	var ray := Polygon2D.new()
	ray.polygon = PackedVector2Array([Vector2(24, 0), Vector2(62, 0), Vector2(38, area.size.y), Vector2(0, area.size.y)])
	ray.color = Color(1, 1, 1, 0.35)
	ray.position.x = -80
	clip.add_child(ray)
	var sweep := ray.create_tween().set_loops()
	sweep.tween_interval(1.8)
	sweep.tween_property(ray, "position:x", area.size.x + 20.0, 0.6).from(-80.0)

func embers() -> void:  # udti hui sunehri chingariyan
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 0.85, 0.5, 1))
	grad.set_color(1, Color(1, 0.55, 0.15, 0))
	var dot := GradientTexture2D.new()
	dot.gradient = grad
	dot.width = 14
	dot.height = 14
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	var p := CPUParticles2D.new()
	p.texture = dot
	p.amount = 45
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.position = Vector2(ART.x / 2.0, ART.y + 10.0)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(ART.x / 2.0, 6)
	p.direction = Vector2(0.25, -1)
	p.spread = 18.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 35.0
	p.initial_velocity_max = 95.0
	p.scale_amount_min = 0.3
	p.scale_amount_max = 1.0
	stage.add_child(p)

func say(value: String) -> void:
	info.text = value

func typed() -> void:
	if info.text.begins_with("Pehle apna"): say("First, tell me what nickname you would like to use.")
	count.text = "%d/12" % box.text.length()
	count.add_theme_color_override("font_color", Color(1.0, 0.75, 0.25) if box.text != "" else Color(0.82, 0.82, 0.86))

func go() -> void:
	var who := box.text.strip_edges()
	if who == "":
		say("Pehle apna nickname likho, ya dice dabao!")
		var shake := box.create_tween()
		for x in [426.0, 392.0, 420.0, 398.0, 408.0]: shake.tween_property(box, "position:x", x, 0.05)
		return
	DisplayServer.virtual_keyboard_hide()
	finish(who, "")

func button(parent: Node, value: String, fill: Color, ink: Color, pos: Vector2) -> Button:
	var b := Button.new()
	b.text = value
	b.position = pos
	var st := StyleBoxFlat.new()
	st.bg_color = fill
	st.set_corner_radius_all(14)
	for state in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(state, st)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(c, ink)
	parent.add_child(b)
	return b

# shuru mein account chunne wala dabba
func account_popup() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.65)
	dim.size = ART
	stage.add_child(dim)
	var panel := Panel.new()
	panel.size = Vector2(520, 390)
	panel.position = (Vector2(ART) - panel.size) / 2.0
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.07, 0.08, 0.12, 0.97)
	st.border_color = Color(1.0, 0.8, 0.3)
	st.set_border_width_all(3)
	st.set_corner_radius_all(18)
	panel.add_theme_stylebox_override("panel", st)
	dim.add_child(panel)
	var title := Label.new()
	title.text = "LOGIN ACCOUNT"
	title.position = Vector2(30, 24)
	title.add_theme_font_override("font", BOLD)
	title.add_theme_font_size_override("font_size", 34)
	panel.add_child(title)
	var rows := [["Google se login", Color.WHITE, Color(0.1, 0.11, 0.14), start.bind("")],
		["Facebook se login", Color("1877f2"), Color.WHITE, start.bind("&p=fb")],
		["Guest (bina login)", Color("2c3140"), Color.WHITE, dim.queue_free]]
	for n in rows.size():
		var b := button(panel, rows[n][0], rows[n][1], rows[n][2], Vector2(70, 106 + n * 88))
		b.size = Vector2(380, 70)
		b.add_theme_font_override("font", BOLD)
		b.add_theme_font_size_override("font_size", 28)
		b.pressed.connect(rows[n][3])
	var x := button(panel, "X", Color("2c3140"), Color.WHITE, Vector2(448, 20))
	x.size = Vector2(52, 52)
	x.pressed.connect(dim.queue_free)
	stage.move_child(info, -1)  # sandesh dabbe ke upar dikhe

func configured() -> bool:  # sirf https (localhost testing ke siwa)
	return server.begins_with("https://") or server.begins_with("http://127.0.0.1")

static func sid_of(value: String) -> String:
	return value.sha256_text()

func start(provider := "") -> void:
	if not configured():
		say("Login abhi set nahi hua hai. Guest se khelo.")
		return
	secret = Crypto.new().generate_random_bytes(32).hex_encode()
	var sid := sid_of(secret)
	info.text = "Browser mein login karo. Wahan yahi code dikhna chahiye:  %s" % sid.left(4).to_upper()
	left = 300.0
	wait = 3.0
	open_page(server + "/auth/start?sid=" + sid + provider)

func open_page(url: String) -> void:
	OS.shell_open(url)

func _process(delta: float) -> void:
	keep_box_visible(delta)
	if left <= 0.0: return
	left -= delta
	wait -= delta
	if left <= 0.0:
		info.text = "Login ka samay khatam. Dobara dabao."
	elif wait <= 0.0 and http.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED:
		wait = 2.0
		http.request(server + "/auth/poll", [], HTTPClient.METHOD_POST, secret)

func answer(result: int, status: int, _headers: PackedStringArray, data: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or status != 200 or left <= 0.0: return
	var profile = JSON.parse_string(data.get_string_from_utf8())
	if typeof(profile) == TYPE_DICTIONARY and profile.has("email"):
		account_id = str(profile.get("id", ""))
		finish(str(profile.get("name", "")), str(profile.email))

func finish(who: String, email: String) -> void:
	left = 0.0
	done.emit(who, email)
	queue_free()

# phone ka keyboard naam wale box ko na dhake
func keep_box_visible(delta: float) -> void:
	var keys := float(DisplayServer.virtual_keyboard_get_height())
	var goal := home.y
	if keys > 0.0:
		var view := get_viewport().get_visible_rect().size
		var top := view.y - keys * view.y / float(DisplayServer.window_get_size().y)
		goal = minf(home.y, top - 12.0 - 412.0 * zoom)
	stage.position.y = lerpf(stage.position.y, goal, minf(1.0, delta * 12.0))
