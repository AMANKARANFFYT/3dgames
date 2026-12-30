extends CanvasLayer
# MAIL, GUILD aur NEWS (sab isi phone par)
const Icon = preload("res://scripts/icon.gd")
const TAGS := ["MUQABLA", "ROZANA", "SQUAD", "SNIPER"]
const TONES := ["3f6fff", "ff4d6d", "22b573", "e8a012"]
const NEWS := [["Poore bundle", "STYLE mein 5 bundle, kapde ki nayi bunavat aur lehrata cape."], ["Style screen", "Pet, gun skin aur button size chuno."], ["Naye icon", "Match ke button sunehre kinare wale ho gaye."]]
var game
var tab := "mail"
var page: Control
var body: VBoxContainer

func _init(g, start: String) -> void:
	game = g
	tab = start
	layer = 30

func _ready() -> void:
	draw_page()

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
	body.add_theme_constant_override("separation", 10)
	page.add_child(body)
	var tabs := HBoxContainer.new()
	body.add_child(tabs)
	for t in ["mail", "guild", "news"]:
		var b := button(t.to_upper(), tab == t)
		b.icon = Icon.badge(t, Color("4a5fd0"), 96)
		b.add_theme_constant_override("icon_max_width", 34)
		b.pressed.connect(func():
			tab = t
			draw_page.call_deferred())
		tabs.add_child(b)
	var shut := button("✕", false)
	shut.pressed.connect(queue_free)
	tabs.add_child(shut)
	call(tab + "_page")

func style(on: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("8a5a08") if on else Color(0.1, 0.11, 0.26)
	s.border_color = Color("ffd45a")
	s.set_border_width_all(2 if on else 1)
	s.set_corner_radius_all(12)
	s.set_content_margin_all(8)
	return s

func button(text: String, on: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(140, 46)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(state, style(on))
	return b

func card(title: String, text: String) -> HBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", style(false))
	body.add_child(panel)
	var line := HBoxContainer.new()
	panel.add_child(line)
	var words := Label.new()
	words.text = title + "\n" + text
	words.custom_minimum_size = Vector2(540, 0)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_child(words)
	return line

func pay(amount: int) -> void:
	game.cash += amount
	game.keep("game", "cash", game.cash)
	game.cash_chip.text = "%d Coins" % game.cash

const CODES := {"IGARENA100": 100, "AMANKARAN500": 500}

func redeem_row() -> void:
	var line := card("REDEEM CODE", "Code likho aur coins lo.")
	var box := LineEdit.new()
	box.custom_minimum_size = Vector2(200, 46)
	line.add_child(box)
	var go := button("REDEEM", true)
	go.pressed.connect(func():
		var c := box.text.strip_edges().to_upper()
		if not CODES.has(c) or game.pref("redeem", c, false):
			go.text = "GALAT / USED"
			return
		game.keep("redeem", c, true)
		pay(CODES[c])
		go.text = "+%d Coins" % CODES[c])
	line.add_child(go)

func mail_page() -> void:
	redeem_row()
	var today := Time.get_date_string_from_system()
	for m in [["day" + today, "Roz ka tohfa", "Aaj ka inaam le lo.", 100], ["welcome", "IG ARENA mein swagat", "Shuruaat ka tohfa.", 500], ["bundles", "Naye bundle aa gaye", "STYLE mein jaakar pehno.", 200]]:
		var line := card(m[1], m[2])
		var done: bool = game.pref("mail", m[0], false)
		var b := button("MIL GAYA ✓" if done else "LO %d Coins" % m[3], not done)
		b.disabled = done
		b.pressed.connect(func():
			if game.pref("mail", m[0], false): return
			game.keep("mail", m[0], true)
			pay(m[3])
			draw_page.call_deferred())
		line.add_child(b)
	var all := button("SAB LO", true)
	all.pressed.connect(func():
		for m in [["day" + today, 100], ["welcome", 500], ["bundles", 200]]:
			if game.pref("mail", m[0], false): continue
			game.keep("mail", m[0], true)
			pay(m[1])
		draw_page.call_deferred())
	body.add_child(all)

func guild_page() -> void:
	online_guild()
	var points: int = game.pref("guild", "points", 0)
	var tone: int = game.pref("guild", "tone", 0)
	var level: int = points / 500 + 1
	var head := card("GUILD LEVEL %d" % level, "Activity %d / %d" % [points, level * 500])
	(head.get_child(0) as Label).custom_minimum_size = Vector2(450, 0)
	var emblem := button("", false)
	emblem.custom_minimum_size = Vector2(70, 60)
	emblem.icon = Icon.badge("guild", Color(TONES[tone % TONES.size()]), 96)
	emblem.expand_icon = true
	emblem.pressed.connect(func():
		game.keep("guild", "tone", (tone + 1) % TONES.size())
		draw_page.call_deferred())
	head.add_child(emblem)
	var today := Time.get_date_string_from_system()
	var done: bool = game.pref("guild", "day", "") == today
	var mark := button("HAAZRI ✓" if done else "HAAZRI +100", not done)
	mark.disabled = done
	mark.pressed.connect(func():
		game.keep("guild", "day", today)
		game.keep("guild", "points", points + 100)
		pay(50)
		draw_page.call_deferred())
	head.add_child(mark)
	var invite := button("DOST BULAO (WhatsApp)", true)
	invite.pressed.connect(func(): OS.shell_open("https://wa.me/?text=" + "Aao, IG ARENA khelein!".uri_encode()))
	body.add_child(invite)
	var bar := ProgressBar.new()
	bar.max_value = 500
	bar.value = points % 500
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	body.add_child(bar)
	for f in [["name", "Guild ka naam"], ["slogan", "Naara"], ["notice", "Notice"]]:
		var input := LineEdit.new()
		input.placeholder_text = f[1]
		input.text = str(game.pref("guild", f[0], ""))
		input.max_length = 60
		input.text_changed.connect(func(v): game.keep("guild", f[0], v))
		body.add_child(input)
	var tags := HBoxContainer.new()
	body.add_child(tags)
	for tag in TAGS:
		var on: bool = game.pref("guild", tag, false)
		var b := button(tag, on)
		b.pressed.connect(func():
			game.keep("guild", tag, not on)
			draw_page.call_deferred())
		tags.add_child(b)

# asli online guild: ek hi naam likhne wale ek guild mein
func online_guild() -> void:
	var net = game.get_node_or_null("Friends")
	var line := card("ONLINE GUILD", "Guild ka code likho (a-z, 0-9). Dost wahi code likhein.")
	(line.get_child(0) as Label).custom_minimum_size = Vector2(300, 0)
	var box := LineEdit.new()
	box.custom_minimum_size = Vector2(200, 46)
	box.max_length = 16
	box.text = str(game.pref("guild", "online", ""))
	line.add_child(box)
	var join := button("JUDO", true)
	line.add_child(join)
	var leave := button("CHHODO", false)
	line.add_child(leave)
	var list := Label.new()
	list.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.custom_minimum_size = Vector2(740, 0)
	body.add_child(list)
	join.pressed.connect(func():
		var key := ""
		for c in box.text.to_lower():
			if c in "abcdefghijklmnopqrstuvwxyz0123456789": key += c
		if key.length() < 3:
			list.text = "Kam se kam 3 akshar ka code daalo"
			return
		var old := str(game.pref("guild", "online", ""))
		if old != "" and old != key: await leave_guild(net, old)
		game.keep("guild", "online", key)
		show_members(net, key, list))
	leave.pressed.connect(func():
		await leave_guild(net, str(game.pref("guild", "online", "")))
		game.keep("guild", "online", "")
		if is_instance_valid(list): list.text = "Guild chhod diya")
	if box.text != "": show_members(net, box.text, list)

func leave_guild(net, key: String) -> void:
	if net and key != "" and await net.login(): await net.db(HTTPClient.METHOD_DELETE, "guilds/%s/%s" % [key, net.uid])

func show_members(net, key: String, list: Label) -> void:
	list.text = "Jod rahe hain..."
	if not net or not net.ready_to_use() or not await net.login():
		if is_instance_valid(list): list.text = "Internet ya Firebase nahi mila"
		return
	await net.db(HTTPClient.METHOD_PUT, "guilds/%s/%s" % [key, net.uid], {"name": game.name_tag.text.left(14)})
	var r: Array = await net.db(HTTPClient.METHOD_GET, "guilds/" + key)
	if not is_instance_valid(list): return
	if not r[1] is Dictionary:
		list.text = "Guild nahi khula (Firebase rules update karo)"
		return
	var names := []
	for member in r[1].values():
		if member is Dictionary: names.append(str(member.get("name", "?")).left(14))
	list.text = "Members (%d): %s" % [names.size(), ", ".join(names)]

func news_page() -> void:
	for n in NEWS:
		card(n[0], n[1])
	var net = game.get_node_or_null("Friends")
	if net == null or not net.ready_to_use() or not await net.login(): return
	var r: Array = await net.db(HTTPClient.METHOD_GET, "news")
	if tab != "news" or r[0] != 200 or not r[1] is Dictionary: return
	for v in r[1].values(): card("ONLINE NEWS", str(v))
