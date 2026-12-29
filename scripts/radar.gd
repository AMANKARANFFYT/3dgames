extends Control
# mini map: safed = car, lal = dushman, neela = police, pila = aap
var game
const REACH := 40.0

func _process(_delta: float) -> void:
	queue_redraw()

func cur_reach() -> float:
	if game.get("br") and (game.get("phase") == "plane" or game.get("phase") == "fall"): return 200.0
	return REACH

func spot(world: Vector3) -> Vector2:
	var d: Vector3 = world - game.player.position
	return size / 2.0 + Vector2(d.x, d.z) / cur_reach() * (size.x / 2.0)

func _draw() -> void:
	var r := size.x / 2.0
	var reach := cur_reach()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.07, 0.11, 0.82))
	if game.get("br"):  # island ka naksha: raaste, pahad, ghar
		var island = preload("res://scripts/island.gd")
		var px: float = island.CHART_PX / (island.HALF * 2.0)
		var at: Vector3 = game.player.position - island.ORIGIN
		var span := reach * 2.0 * px
		var origin := (Vector2(at.x, at.z) + Vector2.ONE * (island.HALF - reach)) * px
		origin.x = clampf(origin.x, 0.0, maxf(0.0, island.CHART_PX - span))
		origin.y = clampf(origin.y, 0.0, maxf(0.0, island.CHART_PX - span))
		draw_texture_rect_region(island.chart(), Rect2(Vector2.ZERO, size), Rect2(origin, Vector2(span, span)))
	else:
		var zero := spot(Vector3.ZERO)
		var road := 10.0 / REACH * r
		draw_rect(Rect2(0, zero.y - road / 2, size.x, road).intersection(Rect2(Vector2.ZERO, size)), Color(0.45, 0.48, 0.54, 0.8))
		draw_rect(Rect2(zero.x - road / 2, 0, road, size.y).intersection(Rect2(Vector2.ZERO, size)), Color(0.45, 0.48, 0.54, 0.8))
	var inside := Rect2(Vector2.ZERO, size).grow(-5)
	for car in game.cars:
		var at := spot(car.position)
		if inside.has_point(at): draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), Color(0.35, 0.65, 1.0) if car.police else Color.WHITE)
	if game.offline():
		var squad = game.get("mates")
		if squad:
			for mate in squad:
				var at := spot(mate.position)
				if inside.has_point(at): draw_circle(at, 4.5, Color(0.3, 1.0, 0.5))
		for bot in game.bots:
			var at := spot(bot.position)
			if not bot.down() and inside.has_point(at): draw_circle(at, 4.5, Color(0.25, 0.6, 1) if bot.police else Color(1, 0.25, 0.2))
	if game.offline() and game.mission != 2 and not game.get("br"):
		var at := spot(game.goal).clamp(Vector2(7, 7), size - Vector2(7, 7))
		draw_circle(at, 6.0, Color(1.0, 0.75, 0.1))
		draw_arc(at, 8.5, 0, TAU, 20, Color.WHITE, 1.5)
	if game.get("br"):
		draw_set_transform(Vector2.ZERO)
		var mid := spot(game.zone_at)
		var far: float = game.zone_r / reach * r
		for i in 64:  # current blue shrinking zone
			var a := mid + Vector2.from_angle(i * TAU / 64.0) * far
			var b := mid + Vector2.from_angle((i + 1) * TAU / 64.0) * far
			if inside.has_point(a) and inside.has_point(b): draw_line(a, b, Color(0.3, 0.7, 1.0), 2.5)
		# white next safe-zone direction line & indicator
		var next_pt := spot(game.zone_next)
		var gap := Vector2(game.player.position.x - game.zone_at.x, game.player.position.z - game.zone_at.z).length()
		if gap > game.zone_r * 0.85 and next_pt.distance_to(size / 2.0) > 1.0:
			var dir := (next_pt - size / 2.0).normalized()
			var edge_pt := (size / 2.0 + dir * (r - 6.0)).clamp(Vector2(6, 6), size - Vector2(6, 6))
			draw_dashed_line(size / 2.0, edge_pt, Color(1, 1, 1, 0.85), 1.5, 4.0)
			draw_circle(edge_pt, 3.0, Color.WHITE)
	var f := Vector2(-sin(game.camera_yaw), -cos(game.camera_yaw))
	var side := Vector2(-f.y, f.x)
	var me := size / 2.0
	draw_colored_polygon(PackedVector2Array([me + f * 10, me - f * 6 + side * 6, me - f * 6 - side * 6]), Color(1, 0.85, 0.3))
	draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.8, 0.4), false, 2.0)
