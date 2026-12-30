extends CharacterBody3D
# Offline bot: gang wale ghoomte hain aur ladte hain, police peechha karti hai
const Avatar = preload("res://scripts/avatar.gd")
var game
var police := false
var home := Vector3.ZERO
var goal := Vector3.ZERO
const MAX_HP := 200.0
const MAX_EP := 200.0
var health := MAX_HP
var angry := false
var down_time := 0.0
var cooldown := 1.5
var think := 0.0
var body: Node3D

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)
	body = Avatar.new()
	body.look = Avatar.POLICE if police else 1 + randi() % 5
	add_child(body)
	body.set_gun("Pistol")
	if police:
		var tag := Label3D.new()
		tag.text = "POLICE"
		tag.position.y = 2.2
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.font_size = 56
		tag.pixel_size = 0.005
		tag.modulate = Color(0.4, 0.7, 1.0)
		add_child(tag)
	respawn()

func respawn() -> void:
	position = home
	goal = home
	health = MAX_HP
	angry = false
	body.busy = 0.0

func down() -> bool:
	return down_time > 0.0

func damage(amount: float) -> void:
	if down(): return
	health -= amount
	angry = true
	if health <= 0.0:
		down_time = 9.0
		body.act("Death01", 9.0)
	else:
		body.act("Hit_Chest", 0.3)

func _physics_process(delta: float) -> void:
	if down_time > 0.0:
		down_time -= delta
		if down_time <= 0.0: respawn()
		return
	var to_player: Vector3 = game.player.position - position
	to_player.y = 0
	var dist := to_player.length()
	var fighting: bool = (game.wanted > 0 if police else angry) and game.dead_time <= 0.0
	var move := Vector3.ZERO
	var pace := 1.1
	if fighting:
		var sees: bool = dist < 24.0 and game.clear_line(position, game.player.position)
		if dist > (8.0 if sees else 1.5):
			move = to_player.normalized()
			pace = 4.2 if police else 3.2
		body.rotation.y = lerp_angle(body.rotation.y, atan2(-to_player.x, -to_player.z), minf(1.0, delta * 8.0))
		cooldown -= delta
		if sees and cooldown <= 0.0:
			cooldown = randf_range(0.8, 1.6)
			game.bot_shoot(self, dist)
		if dist > 45.0 and not police: angry = false
	else:
		think -= delta
		if think <= 0.0 or position.distance_to(goal) < 0.5:
			think = randf_range(4.0, 8.0)
			goal = home + Vector3(randf_range(-1.0, 1.0), 0, randf_range(-8.0, 8.0))
		var step := goal - position
		step.y = 0
		if step.length() > 0.5:
			move = step.normalized()
			body.rotation.y = lerp_angle(body.rotation.y, atan2(-move.x, -move.z), minf(1.0, delta * 6.0))
	velocity.x = move.x * pace
	velocity.z = move.z * pace
	velocity.y = 0.0 if is_on_floor() else velocity.y - 15.0 * delta
	move_and_slide()
