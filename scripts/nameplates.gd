extends Control
# Lobby mein har khiladi ke pairon ke neeche rank badge aur naam
const Badge = preload("res://scripts/rank_badge.gd")
const Rank = preload("res://scripts/rank.gd")
const Recruit = preload("res://scripts/recruit.gd")
var game
var pluses: Array = []
const SPOTS := [Vector3(1.25, 1.1, 0.8), Vector3(-1.25, 1.1, 0.8), Vector3(1.95, 1.1, 1.8)]  # saathiyon wali jagah

func _init(g) -> void:
	game = g
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	var shown: bool = game.open_panel == "" and game.menu.visible and game.stage_fx != null
	for i in pluses.size():
		var on: bool = shown and i >= game.squad_count and i < game.capacity()
		if on:
			var at: Vector3 = game.stage_fx.to_global(SPOTS[i])
			on = not game.camera.is_position_behind(at)
			if on: pluses[i].position = game.camera.unproject_position(at) - pluses[i].size / 2.0
		pluses[i].visible = on
	queue_redraw()

func _draw() -> void:
	if game.rank_sign:  # upar bayein naam ke bagal mein bhi
		game.rank_sign.texture = Badge.SIGNS[Badge.index(int(game.pref("stats", "points", 0)))]
		var used_width: float = ThemeDB.fallback_font.get_string_size(game.name_tag.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		game.rank_sign.position.x = minf(76.0 + used_width, 230.0)
	if game.open_panel != "" or not game.menu.visible or not game.stage_fx: return
	var mine := Badge.index(int(game.pref("stats", "points", 0)))
	var people := [[game.stage_fx.global_position, str(game.pref("online", "name", "Khiladi")), mine]]
	var team: Array = game.team_names()
	for i in mini(game.squad_count, game.stage_mates.size()):
		var tier := 0
		for p in Recruit.PLAYERS:
			if p[0] == team[i]: tier = p[1]
		people.append([game.stage_mates[i].global_position, str(team[i]), tier])
	var used: Array = []
	for k in people.size():
		if game.camera.is_position_behind(people[k][0]): continue
		var foot: Vector2 = game.camera.unproject_position(people[k][0])
		var i: int = people[k][2]
		var who: String = people[k][1]
		var stars := 0
		if i < Rank.TIERS.size() - 1:  # sabse upar wale rank mein taare nahi
			if k == 0:
				var parts := Rank.full(int(game.pref("stats", "points", 0))).split(" ")
				stars = parts[parts.size() - 1].length()
			else: stars = 1 + absi(who.hash()) % 3  # computer saathi
		var width := clampf(ThemeDB.fallback_font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 100.0, 156.0, 200.0)
		var box := Rect2(maxf(foot.x - width / 2.0, 250.0), foot.y + 2, width, 40)
		var view := get_viewport_rect().size
		if box.end.x > view.x - 314: box.position.y = minf(box.position.y, view.y - 218)  # mode card ke upar
		while used.any(func(u): return u.intersects(box)): box.position.y += 41
		used.append(box)
		Badge.tag(self, box, i, who, stars, k == 0)
