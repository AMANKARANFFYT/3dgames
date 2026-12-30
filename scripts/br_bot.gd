extends "res://scripts/bot.gd"
# Battle Royale ka khiladi: hathiyar dhoondta hai, zone mein rehta hai, sabse ladta hai
var armed := false
var dead := false
var target: Node3D = null
var scan := 0.0
var stuck := 0.0
var side := 0.0
var side_dir := 1.0
var hide_in := 4.0
var skill := randf_range(0.7, 1.25)  # koi naya, koi pro
var rifle := false
var mag := 0
var burst := 0
var strafe := 0.0
var strafe_dir := 1.0
var tag: String = preload("res://scripts/feed.gd").random_name()
var last_hit_by := ""
var walls := 1
var energy := MAX_EP
var walk_pace := 2.6

func _ready() -> void:
	super._ready()
	body.set_gun("")

func damage(amount: float) -> void:
	hit(amount, true)

func hit(amount: float, by_player: bool) -> void:
	if dead: return
	health -= amount
	if by_player: last_hit_by = "AAP"
	if health > 0.0:
		if walls > 0 and armed and health < 140.0:  # cover ke liye barf ki deewar
			walls -= 1
			shield(game.player.position if by_player or not target else target.position)
		# goli lagte hi mud kar jawab do
		if by_player and armed and game.grace <= 0.0 and target != game.player:
			target = game.player
			scan = 1.2
			cooldown = minf(cooldown, 0.5 / skill)
		body.act("Hit_Chest", 0.25)
		return
	dead = true
	down_time = 1.0
	collision_layer = 0
	body.set_gun("")
	body.act("Death01", 30.0)
	game.br_killed(self, by_player)

func shield(from: Vector3) -> void:
	var dir := from - position
	dir.y = 0
	if dir.length() >= 3.0: make_wall(game, position, dir.normalized())

static func make_wall(parent: Node, at: Vector3, dir: Vector3, tint := Color(0.55, 0.85, 1.0)) -> void:
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 1.7, 0.35)
	shape.shape = box
	var mesh := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = box.size
	var ice := StandardMaterial3D.new()
	ice.albedo_color = Color(tint, 0.75)
	ice.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ice.emission_enabled = true
	ice.emission = tint.darkened(0.6)
	cube.material = ice
	mesh.mesh = cube
	wall.add_child(shape)
	wall.add_child(mesh)
	parent.add_child(wall)
	wall.position = at + dir * 1.4 + Vector3(0, 0.85, 0)
	wall.rotation.y = atan2(dir.x, dir.z)
	parent.get_tree().create_timer(9.0, false).timeout.connect(wall.queue_free)

func arm() -> void:
	armed = true
	rifle = randf() < 0.4
	body.set_gun("Rifle" if rifle else "Pistol")
	mag = 30 if rifle else 12

func pick_goal() -> void:
	think = randf_range(3.0, 7.0)
	if not armed and not game.loot.is_empty():
		var best := 1e9
		for item in game.loot:
			var d: float = position.distance_to(item.pos)
			if d < best:
				best = d
				goal = item.pos
		return
	var a := randf() * TAU
	var r: float = sqrt(randf()) * maxf(1.0, game.zone_r * 0.8)
	goal = game.zone_at + Vector3(cos(a), 0, sin(a)) * minf(r, 890.0)
	if randf() < 0.6: goal = position.lerp(goal, 0.4)

func look_for_enemy() -> void:
	target = null
	if not armed or game.grace > 0.0: return
	var best := 40.0 if game.cs else 22.0
	var d: float = position.distance_to(game.player.position)
	if not game.knocked and d < best and game.clear_line(position, game.player.position):
		best = d
		target = game.player
	for other in (game.mates if game.cs else game.bots + game.mates):
		if other == self or other.dead: continue
		var od: float = position.distance_to(other.position)
		# aapas mein kam door se, taaki match jaldi khatam na ho
		if od < minf(best, 14.0) and game.clear_line(position, other.position):
			best = od
			target = other

func _physics_process(delta: float) -> void:
	if dead:
		hide_in -= delta
		if hide_in <= 0.0:
			visible = false
			process_mode = Node.PROCESS_MODE_DISABLED
		return
	var gap: float = Vector2(position.x - game.zone_at.x, position.z - game.zone_at.z).length()
	var outside: bool = gap > game.zone_r
	if outside:
		hit(game.zone_damage() * delta * 0.7, false)
		if dead: return
	if not target and health < MAX_HP and energy > 0.0:  # chhup kar EP se ilaaj
		var gain := minf(8.0 * delta, minf(energy, MAX_HP - health))
		health += gain
		energy -= gain
	scan -= delta
	if scan <= 0.0:
		scan = randf_range(0.6, 0.9)
		var before := target
		look_for_enemy()
		if before and is_instance_valid(before) and not target and (before == game.player or not before.dead):
			goal = before.position  # aakhri baar jahan dikha, wahan dhoondo
			think = 4.0
		visible = position.distance_to(game.player.position) < 110.0  # door wale draw nahi, phone halka rahe
		if target and target != before: cooldown = randf_range(0.7, 1.3)  # dekhte hi goli nahi
	var move := Vector3.ZERO
	var pace := walk_pace
	var face := Vector3.ZERO
	if target == game.player and game.knocked: target = null
	if target and (target == game.player or not target.dead):
		face = target.position - position
		face.y = 0
		var dist := face.length()
		strafe -= delta
		if strafe <= 0.0:  # ladte waqt daayen-baayen hilo
			strafe = randf_range(0.5, 1.3)
			strafe_dir = [-1.0, 0.0, 1.0].pick_random()
		move = face.normalized().rotated(Vector3.UP, PI / 2) * strafe_dir
		if health < 70.0: move = (move - face.normalized()).normalized()  # kam health: peeche hato
		elif dist > 12.0: move = (move + face.normalized()).normalized()
		cooldown -= delta
		if cooldown <= 0.0:
			if rifle:  # rifle 3 goli ka burst
				burst = (burst + 1) % 3
				cooldown = 0.14 if burst != 0 else randf_range(1.0, 1.7) / skill
			else:
				cooldown = randf_range(0.9, 1.6) / skill
			game.br_shot(self, target, dist)
			mag -= 1
			if mag <= 0:  # reload
				mag = 30 if rifle else 12
				burst = 0
				cooldown = 2.2
	else:
		think -= delta
		if think <= 0.0 or Vector2(goal.x - position.x, goal.z - position.z).length() < 1.0:
			if not armed and Vector2(goal.x - position.x, goal.z - position.z).length() < 1.2: arm()
			pick_goal()
		var step := goal - position
		step.y = 0
		if step.length() > 0.8: move = step.normalized()
	if outside:
		move = (game.zone_at - position).normalized()
		move.y = 0
		pace = 3.6
	if side > 0.0:  # deewar mein atke to side se niklo
		side -= delta
		move = move.rotated(Vector3.UP, PI / 2 * side_dir)
	velocity.x = move.x * pace
	velocity.z = move.z * pace
	velocity.y = 0.0 if is_on_floor() else velocity.y - 15.0 * delta
	move_and_slide()
	if move != Vector3.ZERO and Vector2(get_real_velocity().x, get_real_velocity().z).length() < 0.5:
		stuck += delta
		if stuck > 0.6:
			stuck = 0.0
			side = randf_range(0.6, 1.4)
			side_dir = 1.0 if randf() < 0.5 else -1.0
			think = 0.0
	else:
		stuck = 0.0
	if face == Vector3.ZERO: face = move
	if face.length() > 0.1: body.rotation.y = lerp_angle(body.rotation.y, atan2(-face.x, -face.z), minf(1.0, delta * 8.0))
