extends Control
# Match ke andar: compass, squad ki health, HP ke ank
var game: Node

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	var on: bool = not game.menu.visible and game.offline() and game.phase != "over" and not game.big_map.visible
	visible = on
	if on: queue_redraw()

func words(at: Vector2, text: String, font_size: int, color: Color, wide := -1.0) -> void:
	var font := ThemeDB.fallback_font
	var align := HORIZONTAL_ALIGNMENT_CENTER if wide > 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	draw_string_outline(font, at, text, align, wide, font_size, 5, Color(0, 0, 0, 0.75))
	draw_string(font, at, text, align, wide, font_size, color)

func _draw() -> void:
	var view := get_viewport_rect().size
	# compass
	var mid := view.x / 2.0
	var facing := fposmod(-rad_to_deg(game.camera_yaw), 360.0)
	draw_rect(Rect2(mid - 125, 80, 250, 24), Color(0.02, 0.05, 0.12, 0.5))
	var names := {0: "N", 45: "NE", 90: "E", 135: "SE", 180: "S", 225: "SW", 270: "W", 315: "NW"}
	for step in 24:
		var deg := step * 15
		var off := wrapf(deg - facing, -180.0, 180.0)
		if absf(off) > 58.0: continue
		var x := mid + off * 2.0
		if names.has(deg): words(Vector2(x - 18, 97), names[deg], 14, Color.WHITE, 36)
		else: draw_line(Vector2(x, 86), Vector2(x, 98), Color(1, 1, 1, 0.5), 1.5)
	draw_colored_polygon(PackedVector2Array([Vector2(mid - 6, 74), Vector2(mid + 6, 74), Vector2(mid, 83)]), game.GOLD)
	words(Vector2(mid - 30, 118), "%d°" % roundi(facing), 12, game.GOLD, 60)
	if not game.br or game.phase != "ground": return
	# squad
	var team: Array = [["AAP", game.health, false]]
	for m in game.mates: team.append([m.tag, m.health, m.dead])
	for i in team.size():
		var y := 206.0 + i * 30.0
		var down: bool = team[i][2]
		draw_rect(Rect2(14, y, 160, 26), Color(0.02, 0.05, 0.12, 0.58))
		draw_rect(Rect2(14, y, 22, 26), [Color("21b7d8"), Color("e89b16"), Color("d94fa0")][i % 3])
		words(Vector2(14, y + 19), str(i + 1), 13, Color.WHITE, 22)
		words(Vector2(42, y + 15), team[i][0] + ("  GIRA" if down else ""), 12, Color(1, 0.45, 0.35) if down else Color.WHITE)
		draw_rect(Rect2(42, y + 20, 126, 3), Color(0, 0, 0, 0.6))
		if not down: draw_rect(Rect2(42, y + 20, 126 * clampf(team[i][1] / 100.0, 0, 1), 3), Color("7dff8a"))
	words(Vector2(mid - 125, view.y - 12), "HP %d / 100" % ceili(game.health), 12, Color.WHITE, 250)
	# Dynamic hip-fire crosshair (turns red on target)
	if not game.scoped and not game.driving and game.dead_time <= 0.0 and game.gun > 0:
		var c := view / 2.0
		var aim_col := Color(1.0, 0.25, 0.22, 0.95) if game.find_target() != null else Color(1.0, 1.0, 1.0, 0.85)
		var gap := 5.0
		var len := 6.0
		for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			draw_line(c + d * gap, c + d * (gap + len), Color(0, 0, 0, 0.5), 3.2)
			draw_line(c + d * gap, c + d * (gap + len), aim_col, 1.6)
		draw_circle(c, 1.6, aim_col)
	# Low-HP pulsing red screen vignette
	if game.health < 35.0 and game.dead_time <= 0.0:
		var pulse := 0.14 + 0.12 * absf(sin(Time.get_ticks_msec() / 220.0))
		var red := Color(0.9, 0.05, 0.05, pulse)
		draw_rect(Rect2(0, 0, view.x, 22), red)
		draw_rect(Rect2(0, view.y - 22, view.x, 22), red)
		draw_rect(Rect2(0, 22, 22, view.y - 44), red)
		draw_rect(Rect2(view.x - 22, 22, 22, view.y - 44), red)
