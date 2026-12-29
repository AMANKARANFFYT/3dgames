extends Control
# fire button ke chaaron taraf: reload (sunehra) aur heal (hara) ghera
var game
var peak := 0.0

func _init(g) -> void:
	game = g
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	var left: float = maxf(game.reload_time, game.healing)
	peak = maxf(peak, left) if left > 0.0 else 0.0
	queue_redraw()

func _draw() -> void:
	if peak <= 0.0: return
	var left: float = maxf(game.reload_time, game.healing)
	var tone := Color("7dff8a") if game.healing > 0.0 else Color("ffd45a")
	draw_arc(size / 2.0, size.x / 2.0 + 5.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - left / peak), 48, tone, 5.0, true)
