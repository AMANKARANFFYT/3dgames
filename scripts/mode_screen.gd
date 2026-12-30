extends Control
# Mode chunne ka parda: bade card
const MODES := [
	["br", "BATTLE ROYALE", "30 khiladi • squad", "beach", "ff3b5c"],
	["cs", "CLASH SQUAD", "4 vs 4 • 4 round jeeto", "snow", "9a4dff"],
	["city", "CITY GHOOMO", "Gaadi, mission aur kamai", "city", "ffb800"],
	["online", "DOSTON KE SAATH", "Room code se online", "desert", "2fa8ff"],
	["obr", "ONLINE BR", "Asli khiladi", "beach", "22b573"]]
var game: Node

static func info(key: String) -> Array:
	for m in MODES:
		if m[0] == key: return m
	return MODES[0]

func _ready() -> void:
	var view := get_viewport_rect().size
	size = view
	var back := ColorRect.new()
	back.color = Color(0.01, 0.03, 0.09, 0.94)
	back.size = view
	add_child(back)
	var head: Label = game.text_at(self, "MODE CHUNO", Vector2(0, 30), 28, game.GOLD)
	head.size = Vector2(view.x, 40)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var wide := minf(300.0, (view.x - 100.0) / MODES.size())
	var high := view.y - 150.0
	var left := (view.x - wide * MODES.size() - 20.0 * (MODES.size() - 1)) / 2.0
	for i in MODES.size():
		var m: Array = MODES[i]
		var on: bool = game.mode == m[0]
		var b: Button = game.card(self, "", Vector2(wide, high), game.NAVY, 14)
		b.position = Vector2(left + i * (wide + 20.0), 96)
		if on: game.style_button(b, game.BLUE, game.GOLD)
		var pic := TextureRect.new()
		var path := "res://assets/thumbs/%s.png" % m[3]
		if ResourceLoader.exists(path): pic.texture = load(path)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.position = Vector2(8, 8)
		pic.size = Vector2(wide - 16, high - 96)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pic)
		var strip := ColorRect.new()
		strip.color = Color(m[4])
		strip.position = Vector2(8, high - 88)
		strip.size = Vector2(wide - 16, 4)
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(strip)
		game.text_at(b, m[1], Vector2(12, high - 76), 15, Color.WHITE)
		game.text_at(b, m[2], Vector2(16, high - 44), 13, Color(0.75, 0.85, 1.0))
		if on: game.text_at(b, "✔ CHUNA HUA", Vector2(16, 16), 14, game.GOLD)
		var key: String = m[0]
		b.pressed.connect(func():
			game.pick_mode(key)
			queue_free())
	var close: Button = game.card(self, "✕", Vector2(52, 44), game.NAVY, 20)
	close.position = Vector2(view.x - 70, 24)
	close.pressed.connect(queue_free)
