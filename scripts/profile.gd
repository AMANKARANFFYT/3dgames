extends CanvasLayer
# UID profile card + Badge Album
const Pass = preload("res://scripts/pass.gd")
var game
var view := Vector2.ZERO
var page: Control
var album := false

func _ready() -> void:
	layer = 16
	view = get_viewport().get_visible_rect().size
	if str(game.pref("account", "uid2", "")) == "":
		game.keep("account", "uid2", make_uid(OS.get_unique_id()))
	page = Control.new()
	page.size = view
	page.draw.connect(paint)
	add_child(page)
	var close := button("X", Vector2(view.x - 70, 14), Vector2(52, 44), Color("e0364f"))
	close.pressed.connect(shut)
	var uid: String = game.pref("account", "uid2", "")
	var x := view.x * 0.56
	var tab := button("BADGE ALBUM", Vector2(x + 16, view.y - 66), Vector2(170, 44), Color("ff7a18"))
	var copy := button("UID COPY", Vector2(x + 196, view.y - 66), Vector2(150, 44), Color("2f6bff"))
	tab.pressed.connect(func():
		album = not album
		copy.visible = not album
		tab.position.x = 24.0 if album else x + 16
		tab.text = "WAPAS PROFILE" if album else "BADGE ALBUM"
		page.queue_redraw())
	game.lobby_ui.visible = false
	var Rank = preload("res://scripts/rank.gd")
	var skin := button("", Vector2(24, view.y - 66), Vector2(220, 44), Color("5b21b6"))
	var show_skin := func():
		var i := int(game.pref("settings", "skin", 0))
		skin.text = "SKIN: " + Rank.SKINS[i][0]
		skin.add_theme_color_override("font_color", Color(Rank.SKINS[i][1]))
	show_skin.call()
	skin.pressed.connect(func():
		var i: int = (int(game.pref("settings", "skin", 0)) + 1) % Rank.SKINS.size()
		if int(game.pref("stats", "points", 0)) < Rank.SKINS[i][2]: i = 0  # agla abhi lock hai
		game.keep("settings", "skin", i)
		show_skin.call())
	tab.pressed.connect(func(): skin.visible = not album)
	copy.pressed.connect(func():
		DisplayServer.clipboard_set(uid)
		copy.text = "COPY HO GAYA")

static func make_uid(device: String) -> String:
	if device == "": device = Crypto.new().generate_random_bytes(16).hex_encode()
	var digits := ("premiumcity:" + device).sha256_text().left(14).hex_to_int()
	return str(100000000000 + digits % 900000000000)

func rank() -> Array:
	var t: Array = preload("res://scripts/rank.gd").tier(int(game.pref("stats", "points", 0)))
	return [t[1], Color(t[2])]

func shut() -> void:
	game.lobby_ui.visible = true
	queue_free()

func button(text: String, pos: Vector2, size: Vector2, fill: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = size
	var st := StyleBoxFlat.new()
	st.bg_color = fill
	st.set_corner_radius_all(14)
	for s in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(s, st)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	page.add_child(b)
	return b

func words(text: String, pos: Vector2, font: int, color := Color.WHITE, width := -1.0) -> void:
	page.draw_string(ThemeDB.fallback_font, pos + Vector2(0, font), text, HORIZONTAL_ALIGNMENT_CENTER if width > 0 else HORIZONTAL_ALIGNMENT_LEFT, width, font, color)

func panel(rect: Rect2, fill: Color, edge: Color) -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = fill
	st.border_color = edge
	st.set_border_width_all(2)
	st.set_corner_radius_all(18)
	st.shadow_size = 10
	st.shadow_color = Color(edge, 0.25)
	page.draw_style_box(st, rect)

func medal(c: Vector2, r: float, color: Color, mark: int) -> void:
	var hexagon := PackedVector2Array()
	for i in 6: hexagon.append(c + Vector2.from_angle(i * TAU / 6 - PI / 2) * r)
	page.draw_colored_polygon(hexagon, color)
	hexagon.append(hexagon[0])
	page.draw_polyline(hexagon, color.lightened(0.6), 4, true)
	var star := PackedVector2Array()
	var points := 3 + mark % 4
	for i in points * 2: star.append(c + Vector2.from_angle(i * PI / points - PI / 2) * r * (0.62 if i % 2 == 0 else 0.28))
	page.draw_colored_polygon(star, Color.WHITE)

func stat(key: String) -> int:
	if key == "logins": return int(game.pref("event", "logins", 0))
	if key == "level": return Pass.level(game)
	return int(game.pref("stats", key, 0))

func paint() -> void:
	if album:
		paint_album()
		return
	var x := view.x * 0.56
	var w := view.x - x - 14
	words("MERA PROFILE", Vector2(24, 18), 28, Color("ffd23f"))
	panel(Rect2(x, 70, w, view.y - 84), Color(0.07, 0.04, 0.18, 0.95), Color("7b2ff7"))
	# upar ka card: photo, naam, level, UID
	page.draw_rect(Rect2(x + 10, 80, w - 20, 130), Color("ffc21a"))
	words("PREMIUM CITY", Vector2(x + 18, 84), 17, Color("1b1035"))
	page.draw_rect(Rect2(x + 90, 108, w - 100, 74), Color("f4f1ff"))
	page.draw_rect(Rect2(x + 18, 108, 66, 66), Color("2a1466"))
	var who := str(game.pref("online", "name", "Khiladi"))
	words(who.left(1).to_upper(), Vector2(x + 18, 116), 40, Color.WHITE, 66)
	words(who, Vector2(x + 100, 114), 22, Color("1b1035"))
	words("Hindi", Vector2(x + 100, 144), 14, Color("5a5378"))
	words("Lv.%d" % maxi(1, Pass.level(game)), Vector2(x + 18, 182), 17, Color("1b1035"), 66)
	words("UID: " + str(game.pref("account", "uid2", "")), Vector2(x + 100, 187), 15, Color("1b1035"))
	# rank wali patti
	var r := rank()
	var points := stat("points")
	panel(Rect2(x + 10, 220, w - 20, 92), Color("1c1148"), r[1])
	var col := (w - 20) / 4.0
	words("BR RANK", Vector2(x + 10, 240), 15, Color.WHITE, col)
	words("Season 1", Vector2(x + 10, 266), 13, Color("b9a8ff"), col)
	var style := "RUSHER" if stat("kills") >= 10 else "NAYA"
	var cells := [[r[1], str(points), 1], [Color("ff4b3e"), r[0], 3], [Color("e0364f"), style, 2]]
	for k in 3:
		var cx: float = x + 10 + col * (k + 1.5)
		medal(Vector2(cx, 253), 26, cells[k][0], cells[k][2])
		words(cells[k][1], Vector2(cx - col / 2, 284), 13, Color.WHITE, col)
	# badge patti: jeete hue badge
	panel(Rect2(x + 10, 322, w - 20, 86), Color("140c36"), Color("8b4dff"))
	var list := badge_list()
	var earned := list.filter(func(b): return stat(b[2]) >= b[3])
	words("BADGE %d" % earned.size(), Vector2(x + 20, 328), 13, Color("ffd23f"))
	for k in mini(earned.size(), 6):
		var pos := Vector2(x + 40 + k * (w - 60) / 6.0, 370)
		medal(pos, 21, Color(earned[k][4]), list.find(earned[k]))
		words("Lv.1", pos + Vector2(-25, 22), 11, Color.WHITE, 50)
	var cells2 := ["MATCH %d" % stat("matches"), "KILL %d" % stat("kills"), "JEET %d" % stat("wins")]
	for k in 3:
		words(cells2[k], Vector2(x + 10 + k * (w - 20) / 3.0, 424), 18, Color("35e0d6"), (w - 20) / 3.0)

func badge_list() -> Array:  # nayi ID ko pehla badge turant milta hai
	return [["Naya Khiladi", "ID banao", "matches", 0, "35b6ff"]] + Pass.ALBUM + [["Sharpshooter", "10 headshot maaro", "heads", 10, "ff4b3e"], ["Diwar Ustad", "10 gloo wall lagao", "walls", 10, "4fd8ff"]]

func paint_album() -> void:
	page.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(view.x, 0), view, Vector2(0, view.y)]),
		PackedColorArray([Color("1b0b45"), Color("3a0f6e"), Color("0a2a55"), Color("0b1030")]))
	words("BADGE ALBUM", Vector2(24, 40), 22, Color.WHITE)
	var cell := Vector2((view.x - 38) / 3.0, (view.y - 116) / 4.0)
	var list := badge_list()
	for i in list.size():
		var b: Array = list[i]
		var pos := Vector2(24 + (i % 3) * cell.x, 110 + (i / 3) * cell.y)
		var have := mini(stat(b[2]), b[3])
		var open: bool = stat(b[2]) >= b[3]
		var color := Color(b[4]) if open else Color("4a4766")
		panel(Rect2(pos, cell - Vector2(10, 10)), Color("181040"), color)
		medal(pos + Vector2(40, cell.y * 0.45), 27, color, i)
		words(b[0], pos + Vector2(76, 8), 17)
		words(b[1], pos + Vector2(76, 34), 11, Color("b9a8ff"))
		words("MIL GAYA" if open else "%d / %d" % [have, b[3]], pos + Vector2(76, 54), 14, color.lightened(0.4))
