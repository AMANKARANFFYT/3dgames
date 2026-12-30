extends "res://scripts/luck.gd"
# Jadu Chakkar: jo inaam mil gaya wo hat jaata hai, har spin mehenga. Sirf game ke Coins
const COST := [20, 40, 70, 110, 160, 230, 320, 430, 560, 700]
# [naam, kism, qeemat, rang, wazan, pehchaan]
const WHEEL := [["Barf Samrat", "bundle", "barf", "bfeaff", 2], ["300 Coins", "cash", 300, "e8a012", 12, "w1"], ["Toofani parachute", "chute", "00e5ff", "20b8c8", 8], ["Jadugar", "title", "Jadugar", "9a4dff", 9],
	["Agni Yoddha", "bundle", "agni", "ff5a36", 5], ["100 Coins", "cash", 100, "4a6fa5", 15, "w2"],
	["Raat parachute", "chute", "101a4a", "3f5bff", 10], ["50 Coins", "cash", 50, "4a6fa5", 18, "w3"], ["Sitara parachute", "chute", "fff06a", "f0c11c", 9], ["Ustaad", "title", "Ustaad", "1fc47a", 12]]
const SPOTS := [Vector2(0, 0), Vector2(1, 0), Vector2(2, 0), Vector2(3, 0), Vector2(0, 1), Vector2(3, 1), Vector2(0, 2), Vector2(1, 2), Vector2(2, 2), Vector2(3, 2)]
const RING := [0, 1, 2, 3, 5, 9, 8, 7, 6, 4]  # ghadi ki disha
var busy := false
var glow: Panel

func gone(p: Array) -> bool:
	return bool(game.pref("wheel", p[5], false)) if p[1] == "cash" else owned(p)

func left() -> Array:
	return WHEEL.filter(func(p): return not gone(p))

func draw_page() -> void:
	tab = "wheel"
	if page: page.queue_free()
	var view := get_viewport().get_visible_rect().size
	page = ColorRect.new()
	page.color = Color(0.05, 0.02, 0.13, 0.98)
	page.size = view
	add_child(page)
	sheet = Control.new()
	sheet.position = Vector2((view.x - 920) / 2.0, (view.y - 510) / 2.0)
	page.add_child(sheet)
	words("JADU CHAKKAR", Vector2(0, 2), 34, Color("e7a6ff"))
	words("%d Coins" % game.cash, Vector2(700, 14), 20, Color(0.55, 1.0, 0.65))
	button("✕", Vector2(862, 0), Vector2(58, 48), Color(0.45, 0.08, 0.1)).pressed.connect(shut)
	var pool := left()
	var total := 0
	for p in pool: total += p[4]
	for i in WHEEL.size():
		var p: Array = WHEEL[i]
		var pos := cell(i)
		prize(p, pos, Vector2(170, 132))
		if gone(p):
			box(pos, Vector2(170, 132), Color(0, 0, 0, 0.8))
			words("HAT GAYA", pos + Vector2(44, 54), 17, Color(0.75, 0.75, 0.8))
		else:
			words("%.0f%%" % (p[4] * 100.0 / total), pos + Vector2(8, 4), 13, GOLD)
	var spins := WHEEL.size() - pool.size()
	var go_button := button("SPIN\n%d Coins" % COST[mini(spins, 9)] if pool else "SAB MIL GAYA", Vector2(180, 199), Vector2(346, 126), Color(0.85, 0.55, 0.02))
	go_button.add_theme_font_size_override("font_size", 30)
	go_button.disabled = pool.is_empty()
	go_button.pressed.connect(turn)
	glow = Panel.new()
	glow.size = Vector2(170, 132)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.add_theme_stylebox_override("panel", game.soft(Color(1, 0.85, 0.3, 0.18), Color("ffe27a"), 12, 5))
	glow.hide()
	sheet.add_child(glow)
	var l := words(note if note != "" else "Mila hua inaam dobara nahi aata.\nHar spin ke saath daam badhta hai.", Vector2(730, 180), 18, Color.WHITE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size = Vector2(190, 200)
	button("◀  LUCK ROYALE", Vector2(0, 468), Vector2(220, 42), Color(0.05, 0.09, 0.17)).pressed.connect(func():
		if not busy: swap("luck"))

func cell(i: int) -> Vector2:
	return Vector2(SPOTS[i].x * 178.0, 62.0 + SPOTS[i].y * 134.0)

func turn() -> void:
	var pool := left()
	if busy or pool.is_empty(): return
	var price: int = COST[mini(WHEEL.size() - pool.size(), 9)]
	if game.cash < price:
		note = "%d Coins chahiye. Match khelkar kamao!" % price
		draw_page.call_deferred()
		return
	busy = true
	var p := roll(pool)
	# inaam pehle hi de do: beech mein band karne par bhi na kho jaaye
	game.cash -= price
	if p[1] == "cash":
		game.cash += p[2]
		game.keep("wheel", p[5], true)
	else:
		game.keep("luck", str(p[2]), true)
		game.keep("pass", p[1], p[2])
		if p[1] == "bundle": game.wear()
	game.keep("game", "cash", game.cash)
	game.cash_chip.text = "%d Coins" % game.cash
	var stop: int = 30 + RING.find(WHEEL.find(p))
	glow.show()
	var t := glow.create_tween()
	for step in stop + 1:
		var at := cell(RING[step % 10])
		t.tween_callback(func(): glow.position = at)
		t.tween_interval(0.04 + 0.22 * pow(float(step) / stop, 4))
	t.tween_interval(0.7)
	t.tween_callback(func():
		busy = false
		note = "Mubarak! Mila:\n" + str(p[0])
		draw_page())

func swap(to: String) -> void:
	var screen = load("res://scripts/%s.gd" % to).new()
	screen.game = game
	game.set("event_screen", screen)
	game.add_child(screen)
	shut()
