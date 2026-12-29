extends Control
const Island = preload("res://scripts/island.gd")
# Poora map: sadak, imaaratein, gaadiyan, police, mission aur aap
const Maps = preload("res://scripts/maps.gd")
const GROUND := {"city": Color("2f4a2c"), "desert": Color("8d6f3f"), "snow": Color("8d9db0"), "beach": Color("a8905c")}
var game

func _process(_delta: float) -> void:
	if visible: queue_redraw()

func area() -> Rect2:
	var side := size.y - 90.0
	return Rect2(Vector2((size.x - side) / 2.0, 66), Vector2(side, side))

func spot(world: Vector3) -> Vector2:
	var a := area()
	if game.get("br"):
		world.x -= 1200.0
		return a.position + (Vector2(world.x, world.z) + Vector2.ONE * Island.HALF) / (Island.HALF * 2.0) * a.size
	return a.position + (Vector2(world.x, world.z) + Vector2(80, 80)) / 160.0 * a.size

func _draw() -> void:
	var info: Array = Maps.MAPS[Maps.current()]
	var font := get_theme_default_font()
	var a := area()
	var k := a.size.x / (Island.HALF * 2.0 if game.get("br") else 160.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.02, 0.05, 0.88))
	if game.get("br"):
		var island = preload("res://scripts/island.gd")
		draw_texture_rect(island.chart(), a, false)
		for i in range(1, 8):
			draw_line(a.position + Vector2(i * a.size.x / 8.0, 0), a.position + Vector2(i * a.size.x / 8.0, a.size.y), Color(1, 1, 1, 0.14))
			draw_line(a.position + Vector2(0, i * a.size.y / 8.0), a.position + Vector2(a.size.x, i * a.size.y / 8.0), Color(1, 1, 1, 0.14))
		for place in island.PLACES:
			var at := spot(Vector3(1200 + place[1], 0, place[2])) + Vector2(-60, -8)
			draw_string_outline(font, at, place[0], HORIZONTAL_ALIGNMENT_CENTER, 120, 11, 4, Color.BLACK)
			draw_string(font, at, place[0], HORIZONTAL_ALIGNMENT_CENTER, 120, 11, Color.WHITE)
	else:
		draw_rect(a, GROUND[info[0]])
	if not game.get("br"):
		draw_rect(Rect2(spot(Vector3(-70, 0, -5)), Vector2(140, 10) * k), Color(0.35, 0.37, 0.42))
		draw_rect(Rect2(spot(Vector3(-5, 0, -70)), Vector2(10, 140) * k), Color(0.35, 0.37, 0.42))
	for f: Rect2 in ([] if game.get("br") else game.get_meta("footprints")):
		draw_rect(Rect2(spot(Vector3(f.position.x, 0, f.position.y)), f.size * k).intersection(a), Color(0.78, 0.8, 0.86, 0.75))
	for h in ([] if game.get("br") else game.HOUSES):
		var c: Vector3 = h[0]
		draw_rect(Rect2(spot(c - Vector3(h[1], 0, h[1])), Vector2.ONE * h[1] * 2.0 * k), Color(1.0, 0.75, 0.3))
		draw_string(font, spot(c) + Vector2(-22, 5), h[3], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.BLACK)
	for p in ([] if game.get("br") else game.PLACES):
		draw_string(font, spot(p[1]) + Vector2(-44, -8), p[0], HORIZONTAL_ALIGNMENT_CENTER, 88, 13, Color.WHITE)
	for car in game.cars:
		if not car.visible: continue
		var color := Color(0.25, 0.6, 1.0) if car.police else (Color(0.3, 1.0, 0.5) if car == game.my_ride else Color.WHITE)
		draw_circle(spot(car.position), 4.5 if car.police or car == game.my_ride else 3.0, color)
	if game.offline() and game.mission != 2 and not game.get("br"):
		draw_circle(spot(game.goal), 7.0, Color(1.0, 0.75, 0.1))
		draw_arc(spot(game.goal), 11.0, 0, TAU, 24, Color.WHITE, 2.0)
	if game.get("br"):
		draw_arc(spot(game.zone_at), game.zone_r * k, 0, TAU, 72, Color(0.3, 0.7, 1.0), 3.0)
		if game.zone_step < game.ZONES.size():
			draw_arc(spot(game.zone_next), game.ZONES[game.zone_step][2] * k, 0, TAU, 72, Color.WHITE, 1.5)
	var me := spot(game.player.position)
	var f := Vector2(-sin(game.camera_yaw), -cos(game.camera_yaw))
	var side := Vector2(-f.y, f.x)
	draw_colored_polygon(PackedVector2Array([me + f * 13, me - f * 8 + side * 8, me - f * 8 - side * 8]), Color(1, 0.2, 0.3))
	draw_rect(a, Color(1.0, 0.8, 0.4), false, 2.0)
	draw_string(font, Vector2(0, 40), info[1], HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, Color(1.0, 0.82, 0.4))
	var x := a.end.x + 18.0
	var y := a.position.y + 20.0
	for item in [["Aap", Color(1, 0.2, 0.3)], ["Meri gaadi", Color(0.3, 1.0, 0.5)], ["Police", Color(0.25, 0.6, 1.0)], ["Gaadi", Color.WHITE], ["Mission", Color(1.0, 0.75, 0.1)]]:
		draw_circle(Vector2(x, y - 5), 6, item[1])
		draw_string(font, Vector2(x + 14, y), item[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
		y += 28
	draw_string(font, Vector2(0, size.y - 8), "Band karne ke liye kahin bhi tap karo", HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color(0.7, 0.8, 0.95))
