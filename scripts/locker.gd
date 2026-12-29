extends "res://scripts/social.gd"
# WEAPON, PRESET, LAB aur hafte ki report
const PARTS := [["player", "look", 0], ["pet", "id", 0], ["skin", "gun", 0], ["pass", "bundle", ""]]

func _init(g) -> void:
	super(g, "weapon")

static func week() -> int:
	return int((Time.get_unix_time_from_system() / 86400.0 + 3.0) / 7.0)

static func record(g, won: bool, kills: int) -> void:
	g.keep("stats", "online_kills", int(g.pref("stats", "online_kills", 0)) + kills)
	var now := week()
	var data: Array = g.pref("week", "data", [0, 0, 0, 0])
	if data[0] != now: data = [now, 0, 0, 0]
	g.keep("week", "data", [now, data[1] + 1, data[2] + int(won), data[3] + kills])

func draw_page() -> void:
	if page: page.queue_free()
	var back := ColorRect.new()
	back.color = Color(0.04, 0.03, 0.12, 0.98)
	back.size = get_viewport().get_visible_rect().size
	page = back
	add_child(page)
	body = VBoxContainer.new()
	body.position = Vector2((back.size.x - 760) / 2.0, 18)
	body.size = Vector2(760, 0)
	body.add_theme_constant_override("separation", 8)
	page.add_child(body)
	var tabs := HBoxContainer.new()
	body.add_child(tabs)
	for t in ["weapon", "preset", "lab", "report"]:
		var b := button(t.to_upper(), tab == t)
		b.pressed.connect(func():
			tab = t
			draw_page.call_deferred())
		tabs.add_child(b)
	var shut := button("✕", false)
	shut.pressed.connect(queue_free)
	tabs.add_child(shut)
	call(tab + "_page")

func weapon_page() -> void:
	for gun in game.GUNS.slice(1):
		var line := card(gun[0].to_upper(), "Magazine %d   Reload %.1f s" % [gun[3], gun[4]])
		(line.get_child(0) as Label).custom_minimum_size.x = 280
		var stats := VBoxContainer.new()
		line.add_child(stats)
		for s in [["DAMAGE", gun[1] / 100.0], ["SPEED", 0.13 / gun[2]], ["RANGE", gun[5] / 80.0]]:
			var row := HBoxContainer.new()
			stats.add_child(row)
			var label := Label.new()
			label.text = s[0]
			label.custom_minimum_size.x = 90
			label.add_theme_font_size_override("font_size", 12)
			row.add_child(label)
			var bar := ProgressBar.new()
			bar.max_value = 1.0
			bar.value = s[1]
			bar.show_percentage = false
			bar.custom_minimum_size = Vector2(340, 10)
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(bar)

func preset_page() -> void:
	for i in 3:
		var saved: Array = game.pref("preset", str(i), [])
		var line := card("PRESET %d" % (i + 1), "Khaali" if saved.is_empty() else "Hero, pet, gun skin aur bundle saved")
		(line.get_child(0) as Label).custom_minimum_size.x = 440
		var save := button("SAVE", false)
		save.pressed.connect(func():
			game.keep("preset", str(i), PARTS.map(func(p): return game.pref(p[0], p[1], p[2])))
			draw_page.call_deferred())
		line.add_child(save)
		var use := button("PEHNO", not saved.is_empty())
		use.disabled = saved.is_empty()
		use.pressed.connect(func():
			for n in PARTS.size(): game.keep(PARTS[n][0], PARTS[n][1], saved[n])
			game.look_index = saved[0]
			game.wear()
			if game.has_node("Pet"): game.get_node("Pet").build(saved[1])
			queue_free())
		line.add_child(use)

func lab_page() -> void:
	var info := card("NISHANA LAB", "20 second mein jitne target maar sako. Best: %d" % game.pref("lab", "best", 0))
	var start := button("SHURU", true)
	info.add_child(start)
	var field := Control.new()
	field.custom_minimum_size = Vector2(760, 380)
	body.add_child(field)
	var target := button("◎", true)
	target.custom_minimum_size = Vector2(72, 72)
	target.visible = false
	field.add_child(target)
	var score := [0]
	var move := func(): target.position = Vector2(randf() * 680.0, randf() * 300.0)
	target.button_down.connect(func():
		score[0] += 1
		start.text = "SCORE %d" % score[0]
		move.call())
	var clock := Timer.new()
	clock.one_shot = true
	field.add_child(clock)
	clock.timeout.connect(func():
		if score[0] > int(game.pref("lab", "best", 0)): game.keep("lab", "best", score[0])
		draw_page.call_deferred())
	start.pressed.connect(func():
		if not clock.is_stopped(): return
		start.text = "SCORE 0"
		target.visible = true
		move.call()
		clock.start(20.0))

func report_page() -> void:
	var data: Array = game.pref("week", "data", [0, 0, 0, 0])
	if data[0] != week(): data = [week(), 0, 0, 0]
	card("WEEKLY REPORT", "Is hafte ke Battle Royale match")
	card("MATCH", str(data[1]))
	card("JEET", str(data[2]))
	card("KILLS", str(data[3]))
