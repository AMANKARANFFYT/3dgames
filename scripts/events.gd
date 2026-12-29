extends CanvasLayer
# Game kholte hi Event screen: daily inaam, aaj ke mission aur Battle Royale banner
const Pass = preload("res://scripts/pass.gd")
const DAILY := [100, 200, 300, 500, 700, 1000, 2000]
const TASKS := [["play", "1 Battle Royale match khelo", 1, 200], ["kill", "Aaj 3 kill karo", 3, 300], ["win", "1 match jeeto", 1, 1000]]
const GOLD := Color(1.0, 0.8, 0.35)
var game
var page: Control

static func today() -> String:
	return Time.get_date_string_from_system()

# aaj ke mission ki ginti (naye din par apne aap zero)
static func progress(owner_game, key: String) -> int:
	if str(owner_game.pref("event", "date", "")) != today(): return 0
	return int(owner_game.pref("event", key, 0))

static func new_day(owner_game) -> void:
	if str(owner_game.pref("event", "date", "")) == today(): return
	owner_game.keep("event", "date", today())
	for t in TASKS:
		owner_game.keep("event", t[0], 0)
		owner_game.keep("event", t[0] + "_got", false)

static func add(owner_game, key: String, amount: int) -> void:
	if amount <= 0: return
	new_day(owner_game)
	owner_game.keep("event", key, progress(owner_game, key) + amount)

func _ready() -> void:
	layer = 15
	draw_page()

func draw_page() -> void:
	if page: page.queue_free()
	new_day(game)
	var view := get_viewport().get_visible_rect().size
	page = ColorRect.new()
	page.color = Color(0.015, 0.025, 0.055, 0.95)
	page.size = view
	add_child(page)
	var sheet := Control.new()
	sheet.position = Vector2((view.x - 920) / 2.0, (view.y - 510) / 2.0)
	sheet.size = Vector2(920, 510)
	page.add_child(sheet)
	words(sheet, "★  EVENT CENTER", Vector2(0, 4), 30, GOLD)
	var close := button(sheet, "✕", Vector2(862, 0), Vector2(58, 48), Color(0.45, 0.08, 0.1))
	close.pressed.connect(shut)

	var pass_open := button(sheet, "♦ PREMIUM PASS", Vector2(640, 0), Vector2(206, 48), Color(0.35, 0.12, 0.48))
	pass_open.pressed.connect(game.open_pass)
	# banner
	var art := TextureRect.new()
	art.texture = load("res://assets/ui/premium_city_keyart.jpg")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.position = Vector2(0, 62)
	art.size = Vector2(430, 262)
	art.clip_contents = true
	sheet.add_child(art)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.position = Vector2(0, 204)
	shade.size = Vector2(430, 120)
	sheet.add_child(shade)
	words(sheet, "BATTLE ROYALE", Vector2(16, 210), 30, Color.WHITE)
	words(sheet, "Jeeto aur har kill par ₹ kamao", Vector2(16, 248), 14, GOLD)
	var play := button(sheet, "ABHI KHELO  ▶", Vector2(214, 272), Vector2(204, 44), Color(0.9, 0.55, 0.02))
	play.pressed.connect(func():
		shut()
		game.start_br())

	# aaj ke mission
	words(sheet, "AAJ KE MISSION", Vector2(454, 60), 18, GOLD)
	for i in TASKS.size():
		var t: Array = TASKS[i]
		var y := 92.0 + i * 78.0
		box(sheet, Vector2(450, y), Vector2(470, 70), Color(0.05, 0.09, 0.17))
		var done := mini(progress(game, t[0]), t[2])
		var got: bool = game.pref("event", t[0] + "_got", false)
		Pass.icon(sheet, "token", Vector2(458, y + 10), 50)
		words(sheet, t[1], Vector2(518, y + 10), 17, Color.WHITE)
		words(sheet, "%d / %d    ₹%d  +15 badge" % [done, t[2], t[3]], Vector2(518, y + 40), 14, Color(0.55, 1.0, 0.65))
		var take := button(sheet, "MIL GAYA" if got else "LE LO", Vector2(796, y + 13), Vector2(112, 44), Color(0.06, 0.45, 0.22))
		take.disabled = got or done < t[2]
		take.pressed.connect(func():
			game.keep("event", t[0] + "_got", true)
			Pass.earn(game, 15)
			pay(t[3]))

	# 7 din ka login inaam
	words(sheet, "ROZ AAO, INAAM PAO", Vector2(0, 338), 18, GOLD)
	var count := int(game.pref("event", "logins", 0))
	var claimed: bool = str(game.pref("event", "login_date", "")) == today()
	var now := (count - 1 if claimed else count) % 7
	for i in 7:
		var x := i * 132.0
		var taken := i < now or (i == now and claimed)
		var active := i == now and not claimed
		box(sheet, Vector2(x, 368), Vector2(124, 138), Color(0.34, 0.23, 0.03) if active else Color(0.05, 0.09, 0.17))
		words(sheet, "DIN %d" % (i + 1), Vector2(x + 36, 376), 15, Color.WHITE)
		Pass.icon(sheet, "chest" if i == 6 else "coins", Vector2(x + 43, 395) if active else Vector2(x + 34, 394), 38 if active else 56)
		var amount := Label.new()
		amount.text = "₹%d" % DAILY[i]
		amount.position = Vector2(x, 448 if not active else 430)
		amount.size = Vector2(124, 24)
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		amount.add_theme_font_size_override("font_size", 18)
		amount.modulate = GOLD
		sheet.add_child(amount)
		if active:
			var claim := button(sheet, "CLAIM", Vector2(x + 10, 456), Vector2(104, 42), Color(0.9, 0.55, 0.02))
			claim.pressed.connect(func():
				game.keep("event", "logins", count + 1)
				game.keep("event", "login_date", today())
				pay(DAILY[i]))
		else:
			words(sheet, "✓ Mil gaya" if taken else "Aage", Vector2(x + 30, 478), 13, Color(0.55, 1.0, 0.65) if taken else Color(0.6, 0.68, 0.82))

func pay(amount: int) -> void:
	game.reward_br(amount)
	game.cash_chip.text = "₹ %d" % game.cash
	draw_page.call_deferred()

func shut() -> void:
	queue_free()

func words(parent: Node, text: String, pos: Vector2, font: int, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.modulate = color
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font)
	parent.add_child(l)

func box(parent: Node, pos: Vector2, size: Vector2, fill: Color) -> void:
	var p := Panel.new()
	p.position = pos
	p.size = size
	p.add_theme_stylebox_override("panel", game.soft(fill, Color(GOLD, 0.5)))
	parent.add_child(p)

func button(parent: Node, text: String, pos: Vector2, size: Vector2, fill: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = size
	b.add_theme_font_size_override("font_size", 17)
	game.style_button(b, fill)
	b.add_theme_stylebox_override("disabled", game.soft(Color(0.1, 0.12, 0.17), Color(1, 1, 1, 0.15)))
	parent.add_child(b)
	return b
