extends "res://scripts/art_screen.gd"
# Match ke baad premium screen: jeet (confetti ke saath) ya haar
const Rank = preload("res://scripts/rank.gd")

func build(game, back: Control, won: bool, place: int, kills: int, prize: int, badges: int, change: int, points: int) -> void:
	setup("win" if won else "lose", game.get_viewport().get_visible_rect().size)
	var total: int = game.ENEMIES + 1
	if not won:
		var title := words("AAP HAAR GAYE", Rect2(238, 34, 900, 116), 112, Color(1.0, 0.42, 0.34))
		title.add_theme_color_override("font_outline_color", Color(0.18, 0.02, 0.0))
		title.add_theme_constant_override("outline_size", 18)
	if not won or total != 30:
		plate(Rect2(564, 177, 248, 52), Color(0.08, 0.08, 0.09))
		words("RANK #%d / %d" % [place, total], Rect2(564, 177, 248, 52), 38, GOLD)
	var up := change > 0 and Rank.full(points) != Rank.full(maxi(0, points - change))
	words("%s  %+d" % ["RANK UP!" if up or won else "BR RANKED", change], Rect2(232, 461, 236, 40), 32, Color(0.13, 0.11, 0.24))
	var tier: Array = Rank.tier(points)
	var next := Rank.TIERS.find(tier) + 1
	var last := next >= Rank.TIERS.size()
	var goal: int = points if last else Rank.TIERS[next][0]
	meter(Rect2(193, 531, 324, 15), 1.0 if last else float(points - tier[0]) / maxf(1.0, goal - tier[0]), Color(0.82, 0.86, 0.96))
	words("(%d PTS  ·  %s)" % [points, Rank.full(points)] if last else "(%d/%d PTS  ·  Agla: %s)" % [points, goal, Rank.TIERS[next][1]], Rect2(172, 558, 368, 28), 23, Color(0.9, 0.9, 0.92))
	words(str(kills), Rect2(643, 480, 100, 42), 40, GOLD)
	words(str(prize), Rect2(884, 480, 92, 42), 40, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	words("+%d" % badges, Rect2(1060, 480, 100, 42), 40, GOLD)

	for item in [[Rect2(172, 285, 368, 320), "Rank points: %d" % points], [Rect2(600, 330, 190, 210), "Kills: %d" % kills], [Rect2(812, 330, 190, 210), "Inaam: %d Coins" % prize], [Rect2(1020, 330, 180, 210), "Badge: +%d" % badges]]:
		tap(item[0], toast.bind(item[1]))
	var again := tap(Rect2(406, 653, 290, 75), func():
		var g = game
		g.end_br()
		g.start_br(), 14)
	if not game.obr: shine(Rect2(406, 653, 290, 75))
	embers()
	if game.obr:
		again.disabled = true
		plate(Rect2(404, 650, 294, 80), Color(0.05, 0.05, 0.05, 0.92))
	tap(Rect2(722, 653, 248, 73), func():
		var g = game
		g.disconnect_online("")
		g.open_home.call_deferred(), 14)
	if not won:
		plate(Rect2(1010, 655, 260, 70), Color(0.09, 0.1, 0.12, 0.94), Color(0.62, 0.5, 0.28), 12)
		words("DEKHO (SPECTATE)", Rect2(1010, 655, 260, 70), 27)
		tap(Rect2(1010, 655, 260, 70), func(): game.end_screen.add_child(preload("res://scripts/spectate.gd").new(game, back)), 12)
		return

	var paper := CPUParticles2D.new()
	paper.amount = 90
	paper.lifetime = 5.0
	paper.preprocess = 1.5
	paper.position = Vector2(ART.x / 2.0, -20)
	paper.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	paper.emission_rect_extents = Vector2(ART.x / 2.0, 8)
	paper.direction = Vector2(0, 1)
	paper.spread = 25.0
	paper.gravity = Vector2(0, 40)
	paper.initial_velocity_min = 80.0
	paper.initial_velocity_max = 180.0
	paper.angle_max = 360.0
	paper.angular_velocity_min = -220.0
	paper.angular_velocity_max = 220.0
	paper.scale_amount_min = 4.0
	paper.scale_amount_max = 11.0
	var colors := Gradient.new()
	colors.set_color(0, Color(1.0, 0.82, 0.3))
	colors.set_color(1, Color(1.0, 0.45, 0.15))
	paper.color_initial_ramp = colors
	stage.add_child(paper)
	var flash := plate(Rect2(Vector2.ZERO, ART), Color(1.0, 0.9, 0.6, 0.85), Color(0, 0, 0, 0), 0)
	flash.create_tween().tween_property(flash, "modulate:a", 0.0, 0.7)
