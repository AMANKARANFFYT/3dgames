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

func _ready() -> void:
	layer = 20
	server = FileAccess.get_file_as_string("res://login_server.txt").strip_edges().trim_suffix("/")
	var view := get_viewport().get_visible_rect().size
	var back := ColorRect.new()
	back.color = Color(0.02, 0.035, 0.075, 0.97)
	back.size = view
	add_child(back)
	back.add_child(preload("res://scripts/art.gd").new())
	text(back, "PREMIUM CITY", 46, GOLD, view.y * 0.12)
	var ready_google := configured()
	text(back, "Khelne se pehle login karo" if ready_google else "Apna naam likho aur khelo", 20, Color.WHITE, view.y * 0.27)
	if ready_google:
		google = button(back, "G   Gmail (Google) se login", Color.WHITE, Color(0.1, 0.11, 0.14), Vector2(view.x / 2 - 190, view.y * 0.40))
		google.pressed.connect(start)
		var guest := button(back, "Guest ke roop mein khelo", Color(0.06, 0.3, 0.55), Color.WHITE, Vector2(view.x / 2 - 190, view.y * 0.55))
		guest.pressed.connect(func(): finish("", ""))
	else:
		var box := LineEdit.new()
		box.placeholder_text = "Tumhara naam"
		box.max_length = 14
		box.position = Vector2(view.x / 2 - 190, view.y * 0.37)
		box.size = Vector2(380, 56)
		box.alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_theme_font_size_override("font_size", 21)
		back.add_child(box)
		var dice := button(back, "🎲", Color("8b4dff"), Color.WHITE, Vector2(view.x / 2 + 200, view.y * 0.37))
		dice.size = Vector2(60, 56)
		dice.text = "?"
		dice.pressed.connect(func(): box.text = ["Toofan", "Sher", "Baazigar", "Cheetah", "Sultan"].pick_random() + str(randi() % 1000))
		var play := button(back, "KHELNA SHURU KARO  ▶", Color(0.9, 0.58, 0.02), Color.WHITE, Vector2(view.x / 2 - 190, view.y * 0.53))
		play.pressed.connect(func(): finish(box.text.strip_edges(), ""))
	info = text(back, "", 17, Color(1.0, 0.82, 0.55), view.y * 0.71)
	info.size = Vector2(view.x - 80, 100)
	info.position.x = 40
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text(back, "Sirf naam aur email liya jaata hai, jo aapke phone mein rehta hai." if ready_google else "Gmail login server judne ke baad yahan aayega.", 13, Color(0.6, 0.7, 0.85), view.y - 34)
	http = HTTPRequest.new()
	http.timeout = 70.0
	add_child(http)
	http.request_completed.connect(answer)

func text(parent: Node, words: String, font: int, color: Color, y: float) -> Label:
	var l := Label.new()
	l.text = words
	l.add_theme_font_size_override("font_size", font)
	l.modulate = color
	l.position.y = y
	l.size = Vector2(get_viewport().get_visible_rect().size.x, font + 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l

func button(parent: Node, words: String, fill: Color, ink: Color, pos: Vector2) -> Button:
	var b := Button.new()
	b.text = words
	b.position = pos
	b.size = Vector2(380, 60)
	b.add_theme_font_size_override("font_size", 21)
	var st := StyleBoxFlat.new()
	st.bg_color = fill
	st.set_corner_radius_all(14)
	for state in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(state, st)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(c, ink)
	parent.add_child(b)
	return b

func configured() -> bool:  # sirf https (localhost testing ke siwa)
	return server.begins_with("https://") or server.begins_with("http://127.0.0.1")

static func sid_of(value: String) -> String:
	return value.sha256_text()

func start() -> void:
	if not configured():
		info.text = "Google login abhi set nahi hua hai. Filhaal Guest se khelo."
		return
	secret = Crypto.new().generate_random_bytes(32).hex_encode()
	var sid := sid_of(secret)
	info.text = "Browser mein Google login karo. Wahan yahi code dikhna chahiye:  %s" % sid.left(4).to_upper()
	left = 300.0
	wait = 3.0
	open_page(server + "/auth/start?sid=" + sid)

func open_page(url: String) -> void:
	OS.shell_open(url)

func _process(delta: float) -> void:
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
		finish(str(profile.get("name", "")), str(profile.email))

func finish(who: String, email: String) -> void:
	left = 0.0
	done.emit(who, email)
	queue_free()
