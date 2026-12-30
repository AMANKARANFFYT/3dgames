extends "res://scripts/pass.gd"
# Luck Royale: sirf game ke andar kamaye Coins se spin, asli paisa nahi
const Icon = preload("res://scripts/icon.gd")
const ONE := 100
const FIVE := 450
const PITY := 50  # itne spin mein grand prize pakka
# [naam, kism, qeemat, rang, chance %]
const GRAND := [["Barfani parachute", "chute", "bfeaff", "3fb8ff", 1], ["Royale Raja", "title", "Royale Raja", "f0a11c", 1], ["Barf Samrat bundle", "bundle", "barf", "bfeaff", 1]]
const OTHER := [["Neon parachute", "chute", "39ff88", "1fc47a", 5], ["Lava parachute", "chute", "ff3b1f", "ff7a2e", 5], ["Galaxy parachute", "chute", "4b2bbf", "9a4dff", 5],
	["Jaanbaaz", "title", "Jaanbaaz", "20b8c8", 6], ["500 Coins", "cash", 500, "e8a012", 6], ["150 Coins", "cash", 150, "4a6fa5", 20], ["60 Coins", "cash", 60, "4a6fa5", 25], ["30 Coins", "cash", 30, "4a6fa5", 25]]

func _ready() -> void:
	layer = 15
	draw_page()

func draw_page() -> void:
	if page: page.queue_free()
	var view := get_viewport().get_visible_rect().size
	page = ColorRect.new()
	page.color = Color(0.03, 0.05, 0.14, 0.98)
	page.size = view
	add_child(page)
	sheet = Control.new()
	sheet.position = Vector2((view.x - 920) / 2.0, (view.y - 510) / 2.0)
	page.add_child(sheet)
	words("LUCK ROYALE", Vector2(0, 2), 34, GOLD)
	words("%d Coins" % game.cash, Vector2(700, 14), 20, Color(0.55, 1.0, 0.65))
	button("✕", Vector2(862, 0), Vector2(58, 48), Color(0.45, 0.08, 0.1)).pressed.connect(shut)
	button("JADU CHAKKAR  ▶", Vector2(330, 2), Vector2(240, 46), Color(0.4, 0.1, 0.55)).pressed.connect(func():
		var screen = load("res://scripts/wheel.gd").new()
		screen.game = game
		game.set("event_screen", screen)
		game.add_child(screen)
		shut())
	words("GRAND PRIZE", Vector2(0, 58), 17, GOLD)
	for i in GRAND.size(): prize(GRAND[i], Vector2(i * 188, 84), Vector2(176, 136))
	words("BAAKI INAAM", Vector2(0, 230), 17, Color(0.7, 0.85, 1.0))
	for i in OTHER.size(): prize(OTHER[i], Vector2((i % 4) * 141, 256 + (i / 4) * 94), Vector2(132, 88))
	box(Vector2(580, 58), Vector2(340, 374), Color(0.06, 0.12, 0.3))
	icon(sheet, "chest", Vector2(660, 80), 180)
	var won := words(note if note != "" else "Spin karo aur\napni kismat aazmao!", Vector2(595, 280), 20, Color.WHITE)
	won.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	won.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	won.size = Vector2(310, 130)
	button("1 SPIN   %d Coins" % ONE, Vector2(100, 448), Vector2(220, 52), Color(0.05, 0.4, 0.75)).pressed.connect(spin.bind(1, ONE))
	button("5 SPIN   %d Coins" % FIVE, Vector2(340, 448), Vector2(220, 52), Color(0.85, 0.55, 0.02)).pressed.connect(spin.bind(5, FIVE))
	words("Grand prize pakka:\n%d spin mein" % (PITY - int(game.pref("luck", "count", 0))), Vector2(590, 452), 16, GOLD)

func prize(p: Array, pos: Vector2, size: Vector2) -> void:
	box(pos, size, Color(p[3]).darkened(0.72))
	var side := size.y - 46.0
	var art := TextureRect.new()
	art.texture = Icon.badge({"chute": "chute", "title": "event", "cash": "coin", "bundle": "character"}[p[1]], Color(p[3]), 128)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.position = pos + Vector2((size.x - side) / 2.0, 4)
	art.size = Vector2(side, side)
	sheet.add_child(art)
	for line in [[p[0], size.y - 42, Color.WHITE], ["✓ aapka" if owned(p) else ("" if p.size() > 5 or (p[1] != "cash" and tab == "wheel") else "%d%%" % p[4]), size.y - 22, GOLD]]:
		var l := words(line[0], pos + Vector2(0, line[1]), 13, line[2])
		l.size = Vector2(size.x, 18)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func owned(p: Array) -> bool:
	return p[1] != "cash" and bool(game.pref("luck", str(p[2]), false))

func roll(pool: Array) -> Array:
	var total := 0
	for p in pool: total += p[4]
	var n := randi() % total
	for p in pool:
		n -= p[4]
		if n < 0: return p
	return pool[-1]

func spin(times: int, price: int) -> void:
	if game.cash < price:
		note = "%d Coins chahiye. Match khelkar kamao!" % price
		draw_page.call_deferred()
		return
	game.cash -= price
	var count := int(game.pref("luck", "count", 0))
	var got: Array[String] = []
	for i in times:
		count += 1
		var p := roll(GRAND) if count >= PITY else roll(GRAND + OTHER)
		if p in GRAND: count = 0
		if p[1] == "cash":
			game.cash += p[2]
			got.append(p[0])
		elif owned(p):
			game.cash += 50
			got.append("%s (dobara, 50 Coins)" % p[0])
		else:
			game.keep("luck", str(p[2]), true)
			game.keep("pass", p[1], p[2])
			if p[1] == "bundle": game.wear()
			got.append(p[0])
	game.keep("luck", "count", count)
	game.keep("game", "cash", game.cash)
	game.cash_chip.text = "%d Coins" % game.cash
	note = "Mila: " + ", ".join(got)
	draw_page.call_deferred()
