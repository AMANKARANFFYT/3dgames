extends Control
# Rank ka premium badge: shield + pankh + taare, har tier ke saath bhavya
const Rank = preload("res://scripts/rank.gd")
var points := 0

static func index(p: int) -> int:
	return Rank.TIERS.find(Rank.tier(p))

const CRESTS := [preload("res://assets/rank/crest0.png"), preload("res://assets/rank/crest1.png"),
	preload("res://assets/rank/crest2.png"), preload("res://assets/rank/crest3.png"), preload("res://assets/rank/crest4.png")]

static func emblem(ci: CanvasItem, c: Vector2, r: float, i: int) -> void:
	ci.draw_texture_rect(CRESTS[i], Rect2(c - Vector2(r, r) * 1.5, Vector2(r, r) * 3.0), false)

const BANNERS := [preload("res://assets/rank/banner0.png"), preload("res://assets/rank/banner1.png"),
	preload("res://assets/rank/banner2.png"), preload("res://assets/rank/banner3.png"), preload("res://assets/rank/banner4.png")]

const SIGNS := [preload("res://assets/rank/sign0.png"), preload("res://assets/rank/sign1.png"),
	preload("res://assets/rank/sign2.png"), preload("res://assets/rank/sign3.png"), preload("res://assets/rank/sign4.png")]

# Lobby ki naam-patti: shadow, dhaatu jaisi chamak, tick, naam, rank symbol aur bada crest
static func tag(ci: CanvasItem, box: Rect2, i: int, who: String, stars: int, mine: bool) -> void:
	var p := box.position
	var w := box.size.x
	var col := Color(Rank.TIERS[i][2])
	_bar(ci, Rect2(p + Vector2(18, 4), Vector2(w - 18, 26)), Color(0, 0, 0, 0.35), Color(0, 0, 0, 0.35), 0.6)  # shadow
	var top := Color("d9a12c") if mine else Color(0.13, 0.17, 0.25, 0.94)
	var low := Color("6e4708") if mine else Color(0.02, 0.03, 0.07, 0.94)
	_bar(ci, Rect2(p + Vector2(16, 1), Vector2(w - 16, 26)), top, low, 1.0 if mine else 0.55)
	ci.draw_line(p + Vector2(32, 2), p + Vector2(w - 8, 2), Color(1, 0.93, 0.66, 0.9) if mine else Color(0.6, 0.72, 0.95, 0.45), 1.0, true)
	ci.draw_line(p + Vector2(32, 27), p + Vector2(w - 16, 27), col, 2.0, true)
	if mine:  # tirchi chamak
		for x in [w * 0.62, w * 0.70]:
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(x + 10, 3), p + Vector2(x + 16, 3), p + Vector2(x + 4, 25), p + Vector2(x - 2, 25)]), Color(1, 0.96, 0.75, 0.16))
	else:
		var tick := PackedVector2Array([p + Vector2(38, 14), p + Vector2(43, 19), p + Vector2(52, 8)])
		ci.draw_polyline(tick, Color(0, 0, 0, 0.8), 5.5, true)
		ci.draw_polyline(tick, Color("ffc928"), 3.0, true)
	var font := ThemeDB.fallback_font
	var from := 40.0 if mine else 56.0
	var room := w - from - 34.0
	var wide := minf(font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x, room)
	var at := p + Vector2(from + (room - wide) / 2.0, 19)
	ci.draw_string_outline(font, at, who, HORIZONTAL_ALIGNMENT_LEFT, room, 15, 4, Color(0, 0, 0, 0.75))
	ci.draw_string(font, at, who, HORIZONTAL_ALIGNMENT_LEFT, room, 15, Color.WHITE)
	ci.draw_texture_rect(SIGNS[i], Rect2(p + Vector2(w - 32, 3), Vector2(22, 22)), false)
	emblem(ci, p + Vector2(19, 13), 16.0, i)
	for k in stars:
		var c := p + Vector2(19 + (k - (stars - 1) / 2.0) * 11.0, 34 if stars == 3 and k == 1 else 32)
		var star := PackedVector2Array()
		for n in 10: star.append(c + Vector2.from_angle(n * PI / 5 - PI / 2) * (6.5 if n % 2 == 0 else 2.9))
		ci.draw_colored_polygon(star, Color("ffd23f"))
		star.append(star[0])
		ci.draw_polyline(star, Color("6b3d00"), 1.0, true)

# Tirchi patti: upar se neeche rang, daayein sire par halki
static func _bar(ci: CanvasItem, r: Rect2, top: Color, low: Color, tail: float) -> void:
	var p := r.position
	var e := r.end
	ci.draw_polygon(PackedVector2Array([p + Vector2(8, 0), Vector2(e.x, p.y), Vector2(e.x - 9, e.y), Vector2(p.x, e.y)]),
		PackedColorArray([top, Color(top, top.a * tail), Color(low, low.a * tail), low]))

# Poora rank banner: crest, naam, rank, IG ARENA, symbol aur chamak. Sirf beech ka hissa lamba hota hai
static func banner(ci: CanvasItem, box: Rect2, i: int, who: String, title: String) -> void:
	var tex: Texture2D = BANNERS[i]
	var k := box.size.y / 96.0
	var left := 164.0 * k
	var right := 176.0 * k
	var mid := box.size.x - left - right
	ci.draw_texture_rect_region(tex, Rect2(box.position, Vector2(left, box.size.y)), Rect2(0, 0, 164, 96))
	ci.draw_texture_rect_region(tex, Rect2(box.position + Vector2(left, 0), Vector2(mid, box.size.y)), Rect2(165, 0, 62, 96))
	ci.draw_texture_rect_region(tex, Rect2(box.position + Vector2(left + mid, 0), Vector2(right, box.size.y)), Rect2(228, 0, 176, 96))
	var start := 152.0 * k
	var room := left + mid + 2.0 * k - start
	var brand := room * 0.34
	var h := box.size.y
	_text(ci, box.position + Vector2(start, h * 0.47), who, room - brand - 4.0, h * 0.30, Color.WHITE)
	_text(ci, box.position + Vector2(start, h * 0.75), title, room - brand - 4.0, h * 0.27, Color(Rank.TIERS[i][2]).lightened(0.15))
	var x := box.position.x + start + room - brand
	_text(ci, Vector2(x, box.position.y + h * 0.50), "IG ARENA", brand, h * 0.23, Color.WHITE)
	_text(ci, Vector2(x, box.position.y + h * 0.70), "COMPETITIVE SEASON", brand, h * 0.14, Color("6fe4ff"))

static func _text(ci: CanvasItem, at: Vector2, text: String, width: float, want: float, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var px := int(want)
	while px > 5 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width: px -= 1
	ci.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, width, px, color)

# Agle rank tak ki patti
static func bar(ci: CanvasItem, rect: Rect2, p: int) -> String:
	var i := index(p)
	var top := i == Rank.TIERS.size() - 1
	var part := 1.0 if top else clampf(float(p - Rank.TIERS[i][0]) / (Rank.TIERS[i + 1][0] - Rank.TIERS[i][0]), 0.0, 1.0)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0, 0, 0, 0.55)
	st.set_corner_radius_all(int(rect.size.y / 2))
	ci.draw_style_box(st, rect)
	if part > 0.0:
		st.bg_color = Color(Rank.TIERS[i][2])
		ci.draw_style_box(st, Rect2(rect.position, Vector2(maxf(rect.size.y, rect.size.x * part), rect.size.y)))
	return "%d PTS  •  SABSE UNCHA RANK" % p if top else "%d / %d PTS  •  Agla: %s" % [p, Rank.TIERS[i + 1][0], Rank.TIERS[i + 1][1]]

func _draw() -> void:  # result screen: badge ke neeche naam aur patti
	var back := StyleBoxFlat.new()  # peeche gehra panel taaki text saaf dikhe
	back.bg_color = Color(0.04, 0.025, 0.12, 0.88)
	back.border_color = Color(Rank.TIERS[index(points)][2])
	back.set_border_width_all(2)
	back.set_corner_radius_all(18)
	draw_style_box(back, Rect2(Vector2(0, -8), size + Vector2(0, 8)))
	var i := index(points)
	var c := Vector2(size.x / 2, 90)
	emblem(self, c, 55.0, i)
	var font := ThemeDB.fallback_font
	banner(self, Rect2(-25, 162, size.x + 50, 44), i, "RANK", Rank.full(points))
	var info := bar(self, Rect2(20, 205, size.x - 40, 12), points)
	draw_string(font, Vector2(0, 238), info, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color.WHITE)
