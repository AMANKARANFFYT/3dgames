extends Control
# RECRUIT: rank range chuno, apne saathi (computer khiladi) chuno. BR mein pehle 2, Clash Squad mein 3
const Rank = preload("res://scripts/rank.gd")
const Badge = preload("res://scripts/rank_badge.gd")
const PLAYERS := [["Sheru", 3], ["Rocky", 2], ["Vicky", 1], ["Sunny", 0], ["Simran", 4], ["Kabir", 4], ["Neha", 2],
	["Arjun", 3], ["Riya", 1], ["Imran", 0], ["Meera", 3], ["Dev", 2]]
var game: Node
var low := 0
var high := 4
var team: Array = []
var body: Control

func _ready() -> void:
	team = game.team_names().duplicate()
	size = get_viewport_rect().size
	var back := ColorRect.new()
	back.color = Color(0.01, 0.03, 0.09, 0.97)
	back.size = size
	add_child(back)
	draw_page()

func draw_page() -> void:
	if body: body.queue_free()
	body = Control.new()
	body.position = Vector2((size.x - 700.0) / 2.0, (size.y - 440.0) / 2.0)
	add_child(body)
	game.text_at(body, "RECRUIT TEAMMATES", Vector2(0, 0), 26, game.GOLD)
	button("RANK SE: %s" % Rank.TIERS[low][1], Vector2(0, 46), Vector2(220, 44), false, func():
		low = (low + 1) % (high + 1))
	button("RANK TAK: %s" % Rank.TIERS[high][1], Vector2(232, 46), Vector2(220, 44), false, func():
		high = low + (high - low + 1) % (Rank.TIERS.size() - low))
	var n := 0
	for p in PLAYERS:
		if p[1] < low or p[1] > high: continue
		var who: String = p[0]
		button("%s%s  •  %s" % ["✔ " if who in team else "", who, "MYTHIC" if p[1] == 4 else Rank.TIERS[p[1]][1]], Vector2((n % 3) * 234.0, 104.0 + (n / 3) * 56.0), Vector2(224, 48), who in team, func():
			if who in team: team.erase(who)
			elif team.size() < 3: team.append(who), Badge.CRESTS[p[1]])
		n += 1
	game.text_at(body, "Chune hue %d/3 (computer saathi)" % team.size(), Vector2(0, 342), 15, Color.WHITE)
	button("TEAM PAKKI ✓", Vector2(240, 376), Vector2(220, 52), true, func():
		game.keep("br", "team", team)
		if team.is_empty(): game.set_team(0)
		else: game.set_team(maxi(game.capacity(), 1 if team.size() == 1 else 3))
		game.fill_squad.call_deferred()
		queue_free())

func button(text: String, pos: Vector2, dim: Vector2, on: bool, action: Callable, crest: Texture2D = null) -> void:
	var b: Button = game.card(body, text, dim, game.BLUE if on else game.NAVY, 15)
	b.position = pos
	if crest:
		b.icon = crest
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 40)
	b.pressed.connect(func():
		action.call()
		if not is_queued_for_deletion(): draw_page.call_deferred())
