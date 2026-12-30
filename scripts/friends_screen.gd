extends "res://scripts/social.gd"
const Rank = preload("res://scripts/rank.gd")
const Badge = preload("res://scripts/rank_badge.gd")
var note := ""

func _init(g) -> void:
	super(g, "dost")

func draw_page() -> void:
	if page: page.queue_free()
	var back := ColorRect.new()
	back.color = Color(0.04, 0.03, 0.12, 0.98)
	back.size = get_viewport().get_visible_rect().size
	page = back
	add_child(page)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2((back.size.x - 760) / 2.0, 18)
	scroll.size = Vector2(770, back.size.y - 30)
	page.add_child(scroll)
	body = VBoxContainer.new()
	body.custom_minimum_size.x = 760
	scroll.add_child(body)
	var tabs := HBoxContainer.new()
	body.add_child(tabs)
	for t in ["dost", "request", "top"]:
		var b := button(t.to_upper(), tab == t)
		b.pressed.connect(func():
			tab = t
			note = ""
			draw_page.call_deferred())
		tabs.add_child(b)
	var shut := button("✕", false)
	shut.pressed.connect(queue_free)
	tabs.add_child(shut)
	var net: Node = game.get_node("Friends")
	if not net.ready_to_use():
		card("Online setup baaki hai", "firebase.txt mein API key aur database link daalo.")
		return
	var wait := card("Jud rahe hain...", "")
	var mine := page
	var ok: bool = await net.beat()
	if mine != page: return
	wait.get_parent().queue_free()
	if not ok:
		card("Server se jud nahi paye", net.why)
		return
	card("Tumhari ID: " + net.code, note)
	await call(tab + "_page", net, mine)

func crest(line: Node, user: Dictionary) -> void:
	var points := int(user.get("points", 0))
	var icon := TextureRect.new()
	icon.texture = Badge.CRESTS[Badge.index(points)]
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(52, 44)
	icon.tooltip_text = Rank.full(points)
	line.add_child(icon)
	line.move_child(icon, 0)

func act(text: String, row: Node, job: Callable) -> void:
	var b := button(text, true)
	b.custom_minimum_size.x = 100
	b.pressed.connect(func():
		b.disabled = true
		var said = await job.call()
		note = said if said is String else ""
		draw_page.call_deferred())
	row.add_child(b)

func dost_page(net: Node, mine: Control) -> void:
	var input := LineEdit.new()
	input.placeholder_text = "Dost ki 8 ank wali ID"
	body.add_child(input)
	act("ADD", body, func(): return await net.request(input.text.strip_edges()))
	var list: Array = await net.db(HTTPClient.METHOD_GET, "friends/" + net.uid)
	if not list[1] is Dictionary: return
	for other in list[1]:
		var u: Array = await net.db(HTTPClient.METHOD_GET, "users/" + other)
		if mine != page: return
		if not u[1] is Dictionary: continue
		var online: bool = net.now - float(u[1].get("seen", 0)) < 60000.0
		var line := card(str(u[1].get("name", "")), ("● Online" if online else "Offline") + "  |  " + Rank.full(int(u[1].get("points", 0))))
		(line.get_child(0) as Label).custom_minimum_size.x = 500
		act("BULAO", line, func(): return await net.invite(other))
		act("BLOCK", line, func(): await net.block(other))
		crest(line, u[1])

func request_page(net: Node, mine: Control) -> void:
	var r: Array = await net.db(HTTPClient.METHOD_GET, "inbox/" + net.uid)
	var friends: Array = await net.db(HTTPClient.METHOD_GET, "friends/" + net.uid)
	if mine != page or not r[1] is Dictionary: return
	for from in r[1]:
		var mail: Dictionary = r[1][from]
		var team: bool = mail.get("type") == "team"
		if team and not (friends[1] is Dictionary and friends[1].has(from)): continue
		var line := card(str(mail.get("name", "")), "Team mein bula raha hai" if team else "Dost banna chahta hai")
		(line.get_child(0) as Label).custom_minimum_size.x = 500
		if team: act("JUDO", line, func():
			await net.join(from, mail)
			queue_free())
		else: act("HAAN", line, func(): await net.answer(from, true))
		act("NAHI", line, func(): await net.answer(from, false))

func top_page(net: Node, mine: Control) -> void:
	var r: Array = await net.db(HTTPClient.METHOD_GET, "users", null, "&orderBy=%22kills%22&limitToLast=10")
	if mine != page or not r[1] is Dictionary: return
	var all: Array = r[1].values()
	all.sort_custom(func(a, b): return a.get("kills", 0) > b.get("kills", 0))
	for i in all.size():
		crest(card("#%d  %s" % [i + 1, all[i].get("name", "")], "Kills: %d  |  %s" % [all[i].get("kills", 0), Rank.full(int(all[i].get("points", 0)))]), all[i])
