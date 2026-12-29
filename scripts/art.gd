extends Control
# Rang-birangi original background: aasman, suraj, sheher, hawai jahaz, parachute
var t := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = get_viewport_rect().size

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([Color("2a0a6b"), Color("5b12a8"), Color("ff7a18"), Color("ff2d75")]))
	var sun := Vector2(w * 0.5, h * 0.62)
	for i in 14:
		var a := i * TAU / 14.0 + t * 0.08
		draw_colored_polygon(PackedVector2Array([sun, sun + Vector2.from_angle(a) * w, sun + Vector2.from_angle(a + 0.16) * w]), Color(1, 0.9, 0.4, 0.09))
	draw_circle(sun, h * 0.2, Color("ffd23f"))
	for i in 16:
		var bw := w / 16.0
		var bh := h * (0.16 + 0.05 * ((i * 7) % 5))
		draw_rect(Rect2(i * bw, h - bh, bw - 4, bh), Color("170b3b"))
		for k in 4:
			draw_rect(Rect2(i * bw + 10 + (k % 2) * 18, h - bh + 14 + (k / 2) * 22, 8, 10), Color("35e0d6") if (i + k) % 3 else Color("ffd23f"))
	var p := Vector2(fposmod(t * 70.0, w + 200.0) - 100.0, h * 0.07)
	draw_rect(Rect2(p, Vector2(70, 14)), Color.WHITE)
	draw_colored_polygon(PackedVector2Array([p + Vector2(22, 7), p + Vector2(44, 7), p + Vector2(18, 38)]), Color("35e0d6"))
	draw_colored_polygon(PackedVector2Array([p, p + Vector2(18, 0), p + Vector2(0, -20)]), Color("ff2d75"))
	for i in 3:
		var c := Vector2(w * [0.1, 0.84, 0.93][i], h * [0.34, 0.26, 0.5][i] + sin(t + i * 2.0) * 9.0)
		var col: Color = [Color("35e0d6"), Color("ffd23f"), Color("7cff6b")][i]
		draw_arc(c, 30, PI, TAU, 20, col, 22)
		for x in [-36.0, 36.0]: draw_line(c + Vector2(x, 0), c + Vector2(0, 45), Color.WHITE, 2)
		draw_circle(c + Vector2(0, 50), 7, Color("170b3b"))
