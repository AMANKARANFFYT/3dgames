extends "res://scripts/pass.gd"
# Store: bundle aur parachute, sirf game ke andar kamaye Coins se
const Icon = preload("res://scripts/icon.gd")
const Bundles = preload("res://scripts/bundles.gd")
const CHUTES := [["Aasmani parachute", "35d6d0", 600], ["Laal parachute", "e0364f", 600], ["Safed parachute", "f4f6fa", 900], ["Baingani parachute", "6a2fd0", 900], ["Narangi parachute", "ff8c1a", 1200], ["Heera parachute", "7df9ff", 2500]]

func _ready() -> void:
	layer = 15
	tab = "bundle"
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
	words("STORE", Vector2(0, 2), 34, GOLD)
	for item in [["bundle", "BUNDLE", 200], ["chute", "PARACHUTE", 360]]:
		var key: String = item[0]
		button(item[1], Vector2(item[2], 2), Vector2(150, 46), Color(0.5, 0.33, 0.02) if tab == key else Color(0.05, 0.09, 0.17)).pressed.connect(func():
			tab = key
			note = ""
			draw_page.call_deferred())
	words("%d Coins" % game.cash, Vector2(700, 14), 20, Color(0.55, 1.0, 0.65))
	button("✕", Vector2(862, 0), Vector2(58, 48), Color(0.45, 0.08, 0.1)).pressed.connect(shut)
	var i := 0
	if tab == "bundle":
		for key in Bundles.LIST:
			var b: Array = Bundles.LIST[key]
			item_card(i, b[0], "bundle", key, b[1], b[3])
			i += 1
	else:
		for c in CHUTES:
			item_card(i, c[0], "chute", c[1], c[1], c[2])
			i += 1
	words(note, Vector2(0, 478), 17, GOLD)

func item_card(i: int, title: String, kind: String, key: String, tone: String, price: int) -> void:
	var pos := Vector2((i % 4) * 232.0, 66.0 + (i / 4) * 204.0)
	box(pos, Vector2(222, 194), Color(tone).darkened(0.7))
	var art := TextureRect.new()
	art.texture = Icon.badge({"kapde": "character", "bundle": "character", "chute": "chute", "title": "event"}[kind], Color(tone), 128)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.position = pos + Vector2(63, 8)
	art.size = Vector2(96, 96)
	sheet.add_child(art)
	var l := words(title, pos + Vector2(0, 112), 16, Color.WHITE)
	l.size = Vector2(222, 22)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var has: bool = game.pref("luck", key, false)
	var on: bool = str(game.pref("pass", "bundle" if kind == "kapde" else kind, "")) == key
	var text := "PEHNA HAI ✓" if on else ("PEHNO" if has else ("%d Coins" % price if price > 0 else "LUCK ROYALE"))
	var b := button(text, pos + Vector2(16, 144), Vector2(190, 40), Color(0.06, 0.4, 0.22) if has else Color(0.85, 0.5, 0.02))
	b.disabled = not has and price == 0
	b.pressed.connect(take.bind(kind, key, price))

# kharido / pehno; pehna hua dobara dabao to utar jaata hai
func take(kind: String, key: String, price: int) -> void:
	if not game.pref("luck", key, false):
		if game.cash < price:
			note = "%d Coins chahiye, match khelkar kamao!" % price
			draw_page.call_deferred()
			return
		game.cash -= price
		game.keep("game", "cash", game.cash)
		game.keep("luck", key, true)
		game.cash_chip.text = "%d Coins" % game.cash
	var slot := "bundle" if kind == "kapde" else kind
	game.keep("pass", slot, "" if slot == "bundle" and str(game.pref("pass", slot, "")) == key else key)
	if slot == "bundle": game.wear()
	draw_page.call_deferred()
