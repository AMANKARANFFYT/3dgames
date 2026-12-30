extends CanvasLayer
# Game kholte hi Event screen: daily inaam, aaj ke mission aur Battle Royale banner
const Pass = preload("res://scripts/pass.gd")
const ArtScreen = preload("res://scripts/art_screen.gd")
const DAILY := [100, 100, 100, 200, 300, 300, 500]
const TASKS := [["play", "1 Battle Royale match khelo", 1, 200, 100], ["kill", "Aaj 3 kill karo", 3, 100, 50], ["win", "1 match jeeto", 1, 100, 50]]  # key, naam, ginti, Coins, badge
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
	var art := ArtScreen.new()
	page = art
	add_child(art)
	art.setup("event", get_viewport().get_visible_rect().size)
	var left := HORIZONTAL_ALIGNMENT_LEFT
	art.words("Jeeto aur har kill par Coins kamao", Rect2(73, 416, 480, 30), 24, Color(0.93, 0.88, 0.75), left)
	art.tap(Rect2(1025, 28, 238, 52), game.open_pass)
	art.tap(Rect2(1286, 24, 60, 60), shut, 30)
	art.tap(Rect2(75, 458, 236, 58), func():
		shut()
		game.start_br())

	art.embers()
	art.shine(Rect2(75, 458, 236, 58))

	# aaj ke mission
	for i in TASKS.size():
		var t: Array = TASKS[i]
		var y := i * 115.7
		var done := mini(progress(game, t[0]), t[2])
		var got: bool = game.pref("event", t[0] + "_got", false)
		art.tap(Rect2(743, 213 + y, 72, 72), func(): art.toast("%s:  %d / %d" % [t[1], progress(game, t[0]), t[2]]))
		art.meter(Rect2(828, 262 + y, 259, 12), float(done) / t[2])
		art.words(str(t[3]), Rect2(1101, 258 + y, 44, 24), 18)
		art.words(str(t[4]), Rect2(1141, 258 + y, 44, 24), 18)
		art.tap(Rect2(1200, 228 + y, 98, 42), func():
			if game.pref("event", t[0] + "_got", false): return
			if progress(game, t[0]) < t[2]:
				art.toast("Pehle mission pura karo:  %d / %d" % [progress(game, t[0]), t[2]])
				return
			game.keep("event", t[0] + "_got", true)
			Pass.earn(game, t[4])
			pay(t[3]))
		if got:
			art.plate(Rect2(1200, 228 + y, 98, 42), Color(0.08, 0.2, 0.1))
			art.words("MIL GAYA", Rect2(1200, 228 + y, 98, 42), 19, Color(0.6, 1.0, 0.65))

	# 7 din ka login inaam
	var count := int(game.pref("event", "logins", 0))
	var claimed: bool = str(game.pref("event", "login_date", "")) == today()
	var now := (count - 1 if claimed else count) % 7
	var spots := [374, 512, 649, 785, 922, 1058, 1194]
	for i in 7:
		var x: int = spots[i]
		var taken := i < now or (i == now and claimed)
		var active := i == now and not claimed
		if active: art.picture(art.stage, "event_day.png", Rect2(x - 2, 592, 127, 139))
		art.words("DIN %d" % (i + 1), Rect2(x, 599, 122, 26), 23, ArtScreen.GOLD if active else Color(0.85, 0.86, 0.88))
		if active:
			art.words("CLAIM", Rect2(x + 10, 694, 102, 28), 21)
			art.tap(Rect2(x, 594, 122, 134), func():
				if progress(game, "play") < 1:
					art.toast("Pehle aaj 1 match khelo")
					return
				game.keep("event", "logins", count + 1)
				game.keep("event", "login_date", today())
				pay(DAILY[i]))
		else:
			art.words(("✓ %d Coins" if taken else "%d Coins") % DAILY[i], Rect2(x, 695, 122, 28), 23, Color(0.6, 1.0, 0.65) if taken else Color.WHITE)
			art.tap(Rect2(x, 594, 122, 134), func(): art.toast("Din %d: %s" % [i + 1, "mil chuka hai" if taken else "apne din par milega"]))
			if taken: art.plate(Rect2(x, 594, 122, 134), Color(0, 0, 0, 0.4))

func pay(amount: int) -> void:
	game.reward_br(amount)
	game.cash_chip.text = "%d Coins" % game.cash
	draw_page.call_deferred()

func shut() -> void:
	var home = game.get_node_or_null("Home")
	if home: home.redraw()  # coins turant naye dikhein
	queue_free()
