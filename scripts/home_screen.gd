extends CanvasLayer
# Premium lobby: image jaisa hi, saare button asli, saara data game ka
const ArtScreen = preload("res://scripts/art_screen.gd")
const Maps = preload("res://scripts/maps.gd")
const Rank = preload("res://scripts/rank.gd")
const Settings = preload("res://scripts/settings_screen.gd")
var game
var page: Control

func _ready() -> void:
	layer = 14
	draw_page()

func close() -> void:
	queue_free()

func redraw() -> void:
	if is_inside_tree() and not is_queued_for_deletion(): draw_page.call_deferred()

func above(node: Node) -> void:  # upar khuli screen band ho to naye number dikhao
	if node and not node.tree_exited.is_connected(redraw): node.tree_exited.connect(redraw)

static func money(n: int) -> String:
	var s := str(n)
	var i := s.length() - 3
	while i > 0:
		s = s.insert(i, ",")
		i -= 3
	return s

func draw_page() -> void:
	if page: page.queue_free()
	var art := ArtScreen.new()
	page = art
	add_child(art)
	move_child(art, 0)  # "matching" patti upar hi rahe
	art.setup("home", get_viewport().get_visible_rect().size)
	art.embers()
	art.shine(Rect2(1019, 525, 302, 84))
	var g = game
	var who: String = str(g.pref("online", "name", ""))
	if who == "": who = "Khiladi"
	var level: int = 1 + g.cash / 2000
	var points := int(g.pref("stats", "points", 0))
	var gold := ArtScreen.GOLD
	var grey := Color(0.78, 0.79, 0.83)
	var left := HORIZONTAL_ALIGNMENT_LEFT
	art.words(who, Rect2(118, 34, 170, 34), 29, Color.WHITE, left)
	art.words("lvl %d" % level, Rect2(44, 80, 52, 20), 17)
	art.words(money(g.cash), Rect2(611, 23, 76, 28), 23, Color.WHITE, left)
	art.words("DIAMOND:", Rect2(708, 23, 76, 28), 17, grey, left)
	art.words(money(int(g.pref("pass", "diamonds", 0))), Rect2(806, 23, 58, 28), 23, Color.WHITE, left)
	art.words("PYAR: %d/100" % g.love, Rect2(882, 21, 174, 26), 21)
	art.meter(Rect2(889, 49, 160, 6), g.love / 100.0)

	var team: int = g.capacity()
	var mine := 0 if team == 0 else (1 if team == 1 else 3)
	for item in [["tab_solo.png", 0, Rect2(1019, 216, 95, 81), Rect2(1030, 223, 64, 70)], ["tab_duo.png", 1, Rect2(1122, 216, 95, 81), Rect2(1134, 223, 70, 70)], ["tab_squad.png", 3, Rect2(1224, 216, 95, 81), Rect2(1228, 223, 86, 70)]]:
		var on: bool = mine == item[1]
		var area: Rect2 = item[2]
		art.plate(area, Color(0.12, 0.13, 0.17), gold if on else Color(0.24, 0.26, 0.32), 8)
		art.picture(art.stage, item[0], item[3]).modulate = gold if on else Color(0.72, 0.74, 0.8)
		if on: art.plate(Rect2(area.position + Vector2(76, 7), Vector2(12, 12)), gold, Color(0, 0, 0, 0), 6)
		art.tap(area, func():
			g.set_team(item[1])
			g.show_mates()
			g.fill_squad()
			g.show_mode()
			draw_page.call_deferred())

	var tier: Array = Rank.tier(points)
	var next := Rank.TIERS.find(tier) + 1
	var goal: int = Rank.TIERS[next][0] if next < Rank.TIERS.size() else maxi(points, 1)
	art.words(Rank.full(points), Rect2(1108, 327, 140, 28), 23, gold, left)
	art.words("%d RP" % points, Rect2(1214, 327, 92, 28), 21, grey, HORIZONTAL_ALIGNMENT_RIGHT)
	art.meter(Rect2(1108, 362, 198, 9), float(points - tier[0]) / maxf(1.0, goal - tier[0]))
	art.words("Map: %s" % Maps.MAPS[Maps.current()][1], Rect2(1030, 430, 204, 28), 19, Color.WHITE, left)
	art.words("Change", Rect2(1232, 430, 76, 28), 20, gold, HORIZONTAL_ALIGNMENT_RIGHT)
	art.words("30 Khiladi  •  Bots ke saath", Rect2(1030, 468, 280, 28), 19, grey, left)
	art.words("NAME: \"%s\"    LEVEL %d" % [who, level], Rect2(178, 688, 340, 28), 21, Color.WHITE, left)
	var guild := str(g.pref("guild", "online", ""))
	art.words("UID: %s" % g.account_uid(), Rect2(178, 740, 340, 26), 20, Color(1.0, 0.8, 0.35), left)
	art.words("GUILD: %s" % (guild if guild != "" else "Abhi nahi"), Rect2(178, 718, 340, 28), 21, Color.WHITE, left)

	var social := func(key: String):
		var s = preload("res://scripts/social.gd").new(g, key)
		g.add_child(s)
		above(s)
	art.tap(Rect2(30, 14, 260, 88), func():
		g.open_profile()
		above(g.get("event_screen")))
	art.tap(Rect2(1090, 16, 108, 48), social.bind("mail"))
	art.tap(Rect2(178, 718, 300, 30), social.bind("guild"))
	art.tap(Rect2(1208, 16, 148, 48), func(): Settings.open(g))
	art.tap(Rect2(1232, 428, 80, 34), func():
		close()
		g.show_panel.call_deferred("maps"))
	art.tap(Rect2(1019, 525, 302, 84), func():
		g.pick_mode("br")
		g.cs = false
		if not has_node("Matching"):
			var search = preload("res://scripts/matching.gd").new(g)
			search.name = "Matching"
			add_child(search), 16)
	art.tap(Rect2(780, 682, 120, 80), close)
	art.tap(Rect2(928, 682, 132, 80), func():
		var s = preload("res://scripts/locker.gd").new(g)
		g.add_child(s)
		above(s))
	art.tap(Rect2(1086, 682, 120, 80), g.open_events)
	art.tap(Rect2(1234, 682, 120, 80), func():
		g.open_store()
		above(g.get("event_screen")))

	# baaki icon bhi jawab dein
	art.tap(Rect2(500, 16, 188, 48), func():
		g.open_store()
		above(g.get("event_screen")))
	art.tap(Rect2(702, 16, 164, 48), func():
		g.open_pass()
		g.get("event_screen").go("topup", 1)
		above(g.get("event_screen")))
	art.tap(Rect2(880, 16, 176, 48), func(): art.toast("Pyar: %d/100" % g.love))
	art.tap(Rect2(1019, 315, 300, 86), func():
		g.open_profile()
		above(g.get("event_screen")))
	art.tap(Rect2(1025, 464, 200, 34), func(): art.toast("Offline match: bots ke saath"))
	art.tap(Rect2(1019, 135, 300, 70), func():
		close()
		g.open_modes.call_deferred())
	art.tap(Rect2(180, 95, 320, 560), func():
		close()
		g.show_panel.call_deferred("character"))

	# top bar ke neeche membership card
	art.plate(Rect2(704, 80, 150, 46), Color("3a1d66"), gold, 10)
	art.picture(art.stage, "gem.png", Rect2(712, 87, 32, 32))
	art.words("MEMBERSHIP", Rect2(746, 80, 106, 46), 18, Color.WHITE)
	art.tap(Rect2(704, 80, 150, 46), func():
		g.open_pass()
		g.get("event_screen").go("topup", 1))
