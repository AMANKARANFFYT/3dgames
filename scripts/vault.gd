extends "res://scripts/store.gd"
# Vault: jo aapka hai (store, spin, pass se mila), yahan se pehno
const Wheel = preload("res://scripts/wheel.gd")
var page_no := 0

func _ready() -> void:
	layer = 15
	tab = "kapde"
	draw_page()

func mine() -> Array:
	var all := []
	if tab == "kapde":
		for key in Bundles.FULL:
			var k: Array = Bundles.FULL[key]
			if k.size() > 7: all.append(["kapde", key, k[0], k[1], k[7]])
		return all
	for c in CHUTES: all.append(["chute", c[1], c[0], c[1]])
	for p in GRAND_AND_OTHER() + Wheel.WHEEL:
		if p[1] in ["chute", "title"]: all.append([p[1], str(p[2]), p[0], p[3]])
	# pass ke mile inaam bhi vault mein aayein
	var passed := []
	for lv in FREE: passed.append([FREE[lv], "f%d" % lv])
	for i in PREMIUM.size(): passed.append([PREMIUM[i], "p%d" % (i + 1)])
	for item in passed:
		var r: Array = item[0]
		if r[0] == "cash" or not game.pref("pass", item[1], false): continue
		game.keep("luck", str(r[1]), true)
		all.append([r[0], str(r[1]), r[2] + " parachute" if r[0] == "chute" else r[1], r[1] if r[0] == "chute" else "f0a11c"])
	var out := []
	var seen := {}
	if tab == "bundle":
		for key in Bundles.LIST: all.append(["bundle", key, Bundles.LIST[key][0], Bundles.LIST[key][1]])
	for a in all:
		if a[0] != tab or seen.has(a[1]) or not game.pref("luck", a[1], false): continue
		seen[a[1]] = true
		out.append(a)
	return out

static func GRAND_AND_OTHER() -> Array:
	return load("res://scripts/luck.gd").GRAND + load("res://scripts/luck.gd").OTHER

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
	words("VAULT", Vector2(0, 2), 34, GOLD)
	for item in [["bundle", "BUNDLE", 200], ["chute", "PARACHUTE", 360], ["title", "KHITAB", 520], ["kapde", "KAPDE", 680]]:
		var key: String = item[0]
		button(item[1], Vector2(item[2], 2), Vector2(150, 46), Color(0.5, 0.33, 0.02) if tab == key else Color(0.05, 0.09, 0.17)).pressed.connect(func():
			tab = key
			page_no = 0
			draw_page.call_deferred())
	button("✕", Vector2(862, 0), Vector2(58, 48), Color(0.45, 0.08, 0.1)).pressed.connect(shut)
	words("%d Coins" % game.cash, Vector2(0, 468), 20, Color(0.55, 1.0, 0.65))
	words(note, Vector2(150, 472), 17, GOLD)
	var list := mine()
	var pages := maxi(1, ceili(list.size() / 8.0))
	page_no = page_no % pages
	for i in mini(8, list.size() - page_no * 8):
		var a: Array = list[page_no * 8 + i]
		item_card(i, a[2], a[0], a[1], a[3], a[4] if a.size() > 4 else 0)
	if list.is_empty():
		words("Yahan abhi kuch nahi.\nSTORE ya SPIN se apna pehla item lo!", Vector2(290, 220), 20, Color.WHITE)
	if pages > 1:
		button("AAGE  %d/%d  ▶" % [page_no + 1, pages], Vector2(720, 468), Vector2(200, 42), Color(0.05, 0.09, 0.17)).pressed.connect(func():
			page_no += 1
			draw_page.call_deferred())
