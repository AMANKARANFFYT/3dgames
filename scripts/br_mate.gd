extends "res://scripts/br_bot.gd"
# Squad saathi: saath chalta hai, dushman se ladta hai, gire to utha sakte ho
var slot := 0
var down_left := 0.0  # gire hue saathi ke paas itne second
var helping := 0.0
var label: Label3D
const Badge = preload("res://scripts/rank_badge.gd")
const Recruit = preload("res://scripts/recruit.gd")

func _ready() -> void:
	super._ready()
	skill = 1.0
	label = Label3D.new()
	label.position.y = 2.25
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 26
	label.pixel_size = 0.0018
	label.fixed_size = true  # paas aane par naam bada nahi hoga
	add_child(label)
	var tier := 0
	for p in Recruit.PLAYERS:
		if p[0] == tag: tier = p[1]
	var crest := Sprite3D.new()  # naam ke upar rank
	crest.texture = Badge.CRESTS[tier]
	crest.position.y = label.position.y
	crest.offset = Vector2(0, 170)
	crest.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	crest.no_depth_test = true
	crest.fixed_size = true
	crest.pixel_size = 0.00022
	add_child(crest)
	arm()
	show_name()

func show_name() -> void:
	label.text = "▼ %s" % tag
	label.modulate = Color(0.35, 1.0, 0.55)

func hit(amount: float, _by_player: bool) -> void:
	if dead: return
	health -= amount
	if health > 0.0:
		body.act("Hit_Chest", 0.25)
		return
	dead = true  # gira hua: dushman ab nishana nahi lagate
	target = null
	down_left = 40.0
	helping = 0.0
	collision_layer = 0
	body.set_gun("")
	body.act("Death01", 45.0)

func rise() -> void:
	dead = false
	down_left = 0.0
	health = 120.0
	collision_layer = 2
	body.busy = 0.0
	arm()
	show_name()

func look_for_enemy() -> void:
	target = null
	if game.grace > 0.0: return
	var best := 40.0 if game.cs else 24.0
	for other in game.bots:
		if other.dead: continue
		var d: float = position.distance_to(other.position)
		if d < best and game.clear_line(position, other.position):
			best = d
			target = other

func follow_spot() -> Vector3:
	var side := Vector3(cos(game.camera_yaw), 0, -sin(game.camera_yaw))
	var back := Vector3(sin(game.camera_yaw), 0, cos(game.camera_yaw))
	return game.player.position + side * [2.2, -2.2, 0.0][slot] + back * (3.0 if slot == 2 else 1.5)

func pick_goal() -> void:
	think = 0.5
	goal = follow_spot()

func _physics_process(delta: float) -> void:
	if dead:
		if down_left <= 0.0: return
		down_left -= delta
		var near: bool = position.distance_to(game.player.position) < 2.5 and not game.driving
		helping = helping + delta if near else 0.0
		label.modulate = Color(1.0, 0.5, 0.25)
		label.text = "UTHA RAHE HO %d%%" % int(helping / 3.0 * 100.0) if near else "%s GIRA HAI (%d)" % [tag, ceili(down_left)]
		if helping >= 3.0: rise()
		elif down_left <= 0.0: visible = false
		return
	var gap: float = position.distance_to(game.player.position)
	if game.knocked and game.helper() == self:  # ladai chhod kar uthane jao
		target = null
		scan = 0.5
		goal = game.player.position
		think = 0.5
		walk_pace = 5.0
		if gap < 2.0: goal = position
		super._physics_process(delta)
		visible = true
		return
	if gap > 30.0:  # peeche reh gaya (ya tum gaadi mein nikal gaye)
		position = follow_spot() + Vector3(0, 0.5, 0)
		velocity = Vector3.ZERO
		target = null
	walk_pace = 6.0 if gap > 6.0 else 2.6
	if not target:
		goal = follow_spot()
		think = 0.5
	super._physics_process(delta)
	visible = true
