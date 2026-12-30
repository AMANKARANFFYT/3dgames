extends CanvasLayer
# Premium Pass: match khelkar badge kamao, level par inaam lo, aur Badge Album bharo
const GOLD := Color(1.0, 0.8, 0.35)
const PER_LEVEL := 20
const LEVELS := 20
const PREMIUM_PRICE := 3000  # sirf game ke andar ke Coins, asli paisa nahi
# inaam: ["cash", Coins] / ["chute", rang, naam] / ["title", naam]
const FREE := {1: ["cash", 100], 3: ["cash", 150], 5: ["chute", "2f9bff", "Neela"], 7: ["cash", 200], 9: ["cash", 250], 10: ["title", "Yoddha"],
	12: ["cash", 300], 14: ["chute", "2fc46b", "Hara"], 16: ["cash", 400], 18: ["cash", 500], 20: ["title", "Sher"]}
const PREMIUM := [["cash", 300], ["chute", "ffc83d", "Sunehra"], ["cash", 300], ["title", "Toofan"], ["cash", 400], ["chute", "8b4dff", "Jamuni"],
	["cash", 400], ["cash", 500], ["title", "Baazigar"], ["chute", "15171d", "Kaala"], ["cash", 500], ["cash", 600], ["chute", "ff6a13", "Aag"],
	["cash", 700], ["title", "Sultan"], ["cash", 700], ["chute", "ff4fa3", "Gulabi"], ["cash", 800], ["cash", 1000], ["title", "Baadshah"]]
# album: [naam, kya karna hai, ginti, kitni, rang]
const ALBUM := [["Pehla Kadam", "1 match khelo", "matches", 1, "3fbf7f"], ["Khiladi", "10 match khelo", "matches", 10, "2f9bff"],
	["Nishanebaaz", "10 kill karo", "kills", 10, "ff7a3d"], ["Shikari", "50 kill karo", "kills", 50, "e0364f"],
	["Vijeta", "1 match jeeto", "wins", 1, "ffc83d"], ["Champion", "10 match jeeto", "wins", 10, "ffe27a"],
	["Wafadaar", "7 din login inaam lo", "logins", 7, "8b4dff"], ["Pass Master", "Pass level 10", "level", 10, "35d6d0"],
	["Legend", "Pass level 20", "level", 20, "ff4fa3"]]
const Events = preload("res://scripts/events.gd")
# season mission: [id, kya karna hai, ginti, kitni, badge]
const SEASON := [["s1", "5 match khelo", "matches", 5, 40], ["s2", "25 kill karo", "kills", 25, 60], ["s3", "3 match jeeto", "wins", 3, 80],
	["s4", "20 match khelo", "matches", 20, 100], ["s5", "100 kill karo", "kills", 100, 150]]
var game
var page: Control
var sheet: Control
var tab := "pass"
var first := 1
var note := ""

static func icon(parent: Node, name: String, pos: Vector2, size: float, tint := Color.WHITE) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load("res://assets/pass/%s.png" % name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.position = pos
	t.size = Vector2(size, size)
	t.modulate = tint
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t

static func badges(g) -> int:
	return int(g.pref("pass", "badges", 0))

static func level(g) -> int:
	return mini(LEVELS, badges(g) / PER_LEVEL)

static func earn(g, amount: int) -> void:
	g.keep("pass", "badges", badges(g) + amount)

# har Battle Royale match ke baad
static func match_done(g, kills: int, won: bool) -> int:
	var got := 10 + kills * 5 + (30 if won else 0)
	earn(g, got)
	for item in [["matches", 1], ["kills", kills], ["wins", 1 if won else 0]]:
		g.keep("stats", item[0], int(g.pref("stats", item[0], 0)) + item[1])
	return got

func stat(key: String) -> int:
	if key == "logins": return int(game.pref("event", "logins", 0))
	if key == "level": return level(game)
	return int(game.pref("stats", key, 0))

func _ready() -> void:
	layer = 15
	first = clampi((level(game) - 1) / 5 * 5 + 1, 1, LEVELS - 4)
	draw_page()

func shut() -> void:
	queue_free()

func draw_page() -> void:
	if page: page.queue_free()
	var view := get_viewport().get_visible_rect().size
	page = ColorRect.new()
	page.color = Color(0.015, 0.025, 0.055, 0.97)
	page.size = view
	add_child(page)
	sheet = Control.new()
	sheet.position = Vector2((view.x - 920) / 2.0, (view.y - 510) / 2.0)
	sheet.size = Vector2(920, 510)
	page.add_child(sheet)
	words("TOOFAN PASS", Vector2(0, 4), 32, Color("b6ff3c"))
	for item in [["pass", "INAAM", 232], ["mission", "MISSION", 386], ["album", "BADGE ALBUM", 540], ["topup", "TOP-UP", 694]]:
		var key: String = item[0]
		var b := button(item[1], Vector2(item[2], 2), Vector2(144, 46), Color(0.5, 0.33, 0.02) if tab == key else Color(0.05, 0.09, 0.17))
		b.pressed.connect(func(): go(key, first))
	button("✕", Vector2(862, 0), Vector2(58, 48), Color(0.45, 0.08, 0.1)).pressed.connect(shut)
	if tab == "pass": draw_pass()
	elif tab == "mission": draw_missions()
	elif tab == "topup": draw_topup()
	else: draw_album()

func go(to: String, start: int) -> void:
	tab = to
	first = clampi(start, 1, LEVELS - 4)
	note = ""
	draw_page.call_deferred()

func draw_pass() -> void:
	var now := level(game)
	var have := badges(game)
	var premium: bool = game.pref("pass", "premium", false)
	words("Level %d / %d" % [now, LEVELS], Vector2(0, 64), 22, Color.WHITE)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.position = Vector2(150, 74)
	bar.size = Vector2(240, 12)
	bar.max_value = PER_LEVEL
	bar.value = PER_LEVEL if now >= LEVELS else have % PER_LEVEL
	bar.add_theme_stylebox_override("fill", game.box(GOLD, GOLD, 5))
	sheet.add_child(bar)
	icon(sheet, "token", Vector2(400, 62), 34)
	words("%d badge" % have, Vector2(440, 67), 16, GOLD)
	if premium:
		words("✓ PREMIUM CHALU", Vector2(690, 67), 17, Color(0.55, 1.0, 0.65))
	else:
		var buy := button("PREMIUM KHOLO  %d Coins" % PREMIUM_PRICE, Vector2(660, 58), Vector2(260, 44), Color(0.85, 0.5, 0.02))
		buy.pressed.connect(unlock)
		icon(sheet, "crown", Vector2(608, 54), 50)
	words("FREE", Vector2(0, 176), 16, Color(0.7, 0.85, 1.0))
	words("PREMIUM", Vector2(0, 326), 16, GOLD)
	for i in 5:
		var lv := first + i
		var x := 92.0 + i * 166.0
		box(Vector2(x, 106), Vector2(154, 28), Color("5f8f12") if lv <= now else Color("26324f"))
		words("LV %d" % lv, Vector2(x + 54, 109), 16, Color.WHITE)
		card_for(FREE.get(lv, []), "f%d" % lv, lv <= now, true, Vector2(x, 138))
		card_for(PREMIUM[lv - 1], "p%d" % lv, lv <= now, premium, Vector2(x, 288))
	var back := button("◀  PICHHE", Vector2(92, 442), Vector2(160, 46), Color(0.05, 0.09, 0.17))
	back.disabled = first <= 1
	back.pressed.connect(func(): go("pass", first - 5))
	var more := button("AAGE  ▶", Vector2(750, 442), Vector2(160, 46), Color(0.05, 0.09, 0.17))
	more.disabled = first >= LEVELS - 4
	more.pressed.connect(func(): go("pass", first + 5))
	words(note if note != "" else "Badge: match 10, har kill 5, jeet 30, mission 15", Vector2(276, 454), 14, Color(0.75, 0.82, 0.95))

func card_for(reward: Array, id: String, reached: bool, open: bool, pos: Vector2) -> void:
	box(pos, Vector2(154, 138), Color("7a1f55") if id.begins_with("p") else Color(0.05, 0.09, 0.17))
	if reward.is_empty():
		words("—", pos + Vector2(68, 50), 24, Color(0.4, 0.46, 0.6))
		return
	var kind: String = reward[0]
	var art := "coins" if kind == "cash" else ("crown" if kind == "title" else "chute_" + str(reward[1]))
	icon(sheet, art, pos + Vector2(43, 4), 68, Color.WHITE if reached else Color(0.75, 0.75, 0.8))
	var label: String = "%d Coins" % reward[1] if kind == "cash" else ("%s parachute" % reward[2] if kind == "chute" else "Khitab: " + str(reward[1]))
	var l := words(label, pos + Vector2(0, 72), 14, GOLD if kind == "cash" else Color.WHITE)
	l.size = Vector2(154, 20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var got: bool = game.pref("pass", id, false)
	var at := pos + Vector2(14, 97)
	var size := Vector2(126, 34)
	if not got:
		var take := button("CLAIM" if reached and open else "", at, size, Color(0.85, 0.5, 0.02))
		take.disabled = not (reached and open)
		take.pressed.connect(claim.bind(reward, id))
		if take.disabled: icon(sheet, "lock", at + Vector2(48, 2), 30)
	elif kind == "cash":
		words("✓ Mil gaya", at + Vector2(26, 8), 15, Color(0.55, 1.0, 0.65))
	else:
		var key := "chute" if kind == "chute" else "title"
		var worn: bool = str(game.pref("pass", key, "")) == reward[1]
		var use := button("LAGA HAI ✓" if worn else "LAGAO", at, size, Color(0.06, 0.4, 0.22))
		use.disabled = worn
		use.pressed.connect(func():
			game.keep("pass", key, reward[1])
			draw_page.call_deferred())

func claim(reward: Array, id: String) -> void:
	if game.pref("pass", id, false): return
	game.keep("pass", id, true)
	if reward[0] == "cash":
		game.reward_br(reward[1])
		game.cash_chip.text = "%d Coins" % game.cash
	else:
		game.keep("pass", "chute" if reward[0] == "chute" else "title", reward[1])
	draw_page.call_deferred()

func unlock() -> void:
	if game.pref("pass", "premium", false): return
	if game.cash < PREMIUM_PRICE:
		note = "Abhi %d Coins hain, %d Coins chahiye. Match jeeto!" % [game.cash, PREMIUM_PRICE]
	else:
		game.cash -= PREMIUM_PRICE
		game.keep("game", "cash", game.cash)
		game.cash_chip.text = "%d Coins" % game.cash
		game.keep("pass", "premium", true)
		note = "Premium Pass khul gaya!"
	draw_page.call_deferred()

# ---------- mission ----------
# hafte ke mission: [naam, stat, ginti, coins, badge, sirf premium]
const WEEK := [["3 Battle Royale match khelo", "matches", 3, 100, 20, false], ["5 kill karo", "kills", 5, 150, 30, false],
	["1 match jeeto", "wins", 1, 150, 30, false], ["2 din login inaam lo", "logins", 2, 100, 20, false],
	["10 match khelo", "matches", 10, 400, 60, true], ["25 kill karo", "kills", 25, 600, 80, true]]

static func diamonds(g) -> int:
	return int(g.pref("pass", "diamonds", 0))

func week_progress(key: String) -> int:
	var week := int((Time.get_unix_time_from_system() / 86400.0 + 3.0) / 7.0)
	if int(game.pref("pass", "week", 0)) != week:
		game.keep("pass", "week", week)
		for k in ["matches", "kills", "wins", "logins"]: game.keep("pass", "base_" + k, stat(k))
		for i in WEEK.size(): game.keep("pass", "w%d" % i, false)
	return maxi(0, stat(key) - int(game.pref("pass", "base_" + key, 0)))

func picture(name: String, pos: Vector2, side: float) -> void:
	var t: TextureRect = icon(sheet, "token", pos, side)
	t.texture = load("res://assets/ui/%s.png" % name)

# ---------- diamond top-up ----------
const PACKS := [100, 300, 500, 1000]

# [key, naam, din, turant diamond, roz diamond, rang]
const CARDS := [["weekly", "WEEKLY MEMBERSHIP", 7, 100, 20, "1d3f7a"], ["monthly", "MONTHLY MEMBERSHIP", 30, 500, 40, "5a2a80"]]

func day_number() -> int:
	return int(Time.get_unix_time_from_datetime_dict(Time.get_datetime_dict_from_system()) / 86400.0)

# sirf Play se payment pakka hone ke baad bulao
func activate(i: int) -> void:
	var c: Array = CARDS[i]
	var until := maxi(int(game.pref("pass", c[0] + "_until", 0)), day_number()) + int(c[2])
	game.keep("pass", c[0] + "_until", until)
	game.keep("pass", "diamonds", diamonds(game) + c[3])

func draw_topup() -> void:
	words("DIAMOND TOP-UP", Vector2(0, 64), 24, GOLD)
	picture("gem", Vector2(760, 60), 34)
	words("%d" % diamonds(game), Vector2(802, 64), 22, Color("e3aaff"))
	var day := day_number()
	for i in CARDS.size():
		var c: Array = CARDS[i]
		var x := 0.0 + i * 466.0
		var left := int(game.pref("pass", c[0] + "_until", 0)) - day
		box(Vector2(x, 102), Vector2(454, 164), Color(c[5]))
		words(c[1], Vector2(x + 20, 112), 22, GOLD)
		picture("gem", Vector2(x + 20, 154), 64)
		words("Turant %d + roz %d\n%d din, kul %d Diamond" % [c[3], c[4], c[2], c[3] + c[2] * c[4]], Vector2(x + 100, 156), 17, Color.WHITE)
		if left > 0:
			var done: bool = int(game.pref("pass", c[0] + "_claim", 0)) == day
			words("%d din baaki" % left, Vector2(x + 20, 230), 16, Color.WHITE)
			var claim := button("AAJ MIL GAYA" if done else "ROZ KA %d LO" % c[4], Vector2(x + 250, 218), Vector2(188, 40), Color(0.05, 0.4, 0.2))
			claim.disabled = done
			claim.pressed.connect(func():
				game.keep("pass", c[0] + "_claim", day)
				game.keep("pass", "diamonds", diamonds(game) + c[4])
				draw_page.call_deferred())
		else:
			button("KHAREEDO", Vector2(x + 250, 218), Vector2(188, 40), Color(0.85, 0.55, 0.02)).pressed.connect(buy_pack.bind(c[3]))
	for i in PACKS.size():
		var x := 0.0 + i * 233.0
		box(Vector2(x, 278), Vector2(221, 180), Color("2a1650"))
		var side := 46.0 + i * 10.0
		picture("gem", Vector2(x + 110 - side / 2.0, 326 - side / 2.0), side)
		words("%d Diamond" % PACKS[i], Vector2(x + 50, 370), 19, Color.WHITE)
		button("KHAREEDO", Vector2(x + 30, 406), Vector2(160, 40), Color(0.85, 0.55, 0.02)).pressed.connect(buy_pack.bind(PACKS[i]))
	words(note if note != "" else "Diamond sirf top-up aur membership se milte hain", Vector2(230, 474), 15, Color.WHITE)

# Play Billing yahin judega. Payment pakka hone se pehle diamond kabhi mat do.
func buy_pack(_amount: int) -> void:
	note = "Top-up abhi chalu nahi hua, jaldi aa raha hai"
	draw_page.call_deferred()

func draw_missions() -> void:
	var premium: bool = game.pref("pass", "premium", false)
	box(Vector2(0, 62), Vector2(280, 444), Color("2a1650"))
	words("HAFTA MISSION", Vector2(20, 72), 26, GOLD)
	icon(sheet, "crown", Vector2(80, 112), 120)
	icon(sheet, "chest", Vector2(70, 222), 140)
	picture("coin", Vector2(18, 372), 30)
	words("Coins: %d" % game.cash, Vector2(52, 376), 18, GOLD)
	picture("gem", Vector2(18, 405), 30)
	words("Diamond: %d" % diamonds(game), Vector2(52, 408), 18, Color("8fe9ff"))
	if premium:
		words("✓ PREMIUM CHALU", Vector2(20, 462), 18, Color(0.55, 1.0, 0.65))
	else:
		button("UNLOCK  100 Diamond", Vector2(16, 450), Vector2(248, 46), Color(0.85, 0.55, 0.02)).pressed.connect(func():
			if diamonds(game) < 100:
				go("topup", 1)
				return
			game.keep("pass", "diamonds", diamonds(game) - 100)
			game.keep("pass", "premium", true)
			draw_page.call_deferred())
	for i in WEEK.size():
		var t: Array = WEEK[i]
		var y := 62.0 + i * 75.0
		var have := mini(week_progress(t[1]), t[2])
		var got: bool = game.pref("pass", "w%d" % i, false)
		var locked: bool = t[5] and not premium
		box(Vector2(292, y), Vector2(628, 69), Color("4a2a08") if t[5] else Color("17213d"))
		words(t[0], Vector2(308, y + 10), 18, Color.WHITE)
		words("PREMIUM" if t[5] else "FREE", Vector2(308, y + 40), 13, GOLD if t[5] else Color("8fb4ff"))
		picture("coin", Vector2(604, y + 17), 36)
		words("%d" % t[3], Vector2(644, y + 23), 16, GOLD)
		icon(sheet, "token", Vector2(692, y + 15), 38)
		words("+%d" % t[4], Vector2(732, y + 23), 16, GOLD)
		words("%d/%d" % [have, t[2]], Vector2(832, y + 5), 14, Color.WHITE)
		var label := "MIL GAYA" if got else ("LOCK" if locked else ("LE LO" if have >= t[2] else "GO"))
		var b := button(label, Vector2(794, y + 27), Vector2(114, 36), Color(0.05, 0.4, 0.2) if label == "LE LO" else Color(0.5, 0.33, 0.02))
		b.disabled = got or locked
		b.pressed.connect(func():
			if have < t[2]:
				var g = game
				shut()
				g.start_br()
				return
			game.keep("pass", "w%d" % i, true)
			game.reward_br(t[3])
			game.cash_chip.text = "%d Coins" % game.cash
			earn(game, t[4])
			draw_page.call_deferred())

# ---------- album ----------
func draw_album() -> void:
	var total := 0
	for i in ALBUM.size():
		var a: Array = ALBUM[i]
		var pos := Vector2((i % 3) * 310.0, 62.0 + (i / 3) * 148.0)
		var done: bool = stat(a[2]) >= a[3]
		if done: total += 1
		box(pos, Vector2(300, 138), Color(0.08, 0.12, 0.2) if done else Color(0.04, 0.06, 0.11))
		icon(sheet, "medal%d" % i, pos + Vector2(4, 12), 112, Color.WHITE if done else Color(0.28, 0.32, 0.42))
		if not done: icon(sheet, "lock", pos + Vector2(84, 88), 34)
		words(a[0], pos + Vector2(120, 28), 19, Color.WHITE if done else Color(0.6, 0.68, 0.82))
		words(a[1], pos + Vector2(120, 62), 13, Color(0.75, 0.82, 0.95))
		words("✓ Mil gaya" if done else "%d / %d" % [mini(stat(a[2]), a[3]), a[3]], pos + Vector2(120, 92), 15, Color(0.55, 1.0, 0.65) if done else GOLD)
	words("Badge mile: %d / %d" % [total, ALBUM.size()], Vector2(710, 12), 15, Color.WHITE)

func words(text: String, pos: Vector2, font: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.modulate = color
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font)
	sheet.add_child(l)
	return l

func box(pos: Vector2, size: Vector2, fill: Color) -> void:
	var p := Panel.new()
	p.position = pos
	p.size = size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", game.soft(fill, Color(GOLD, 0.5)))
	sheet.add_child(p)

func button(text: String, pos: Vector2, size: Vector2, fill: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = size
	b.add_theme_font_size_override("font_size", 16)
	game.style_button(b, fill)
	b.add_theme_stylebox_override("disabled", game.soft(Color(0.1, 0.12, 0.17), Color(1, 1, 1, 0.15)))
	sheet.add_child(b)
	return b
