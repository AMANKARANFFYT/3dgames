extends Node3D
# Sheher ke log: footpath par chalte hain, punch khakar girte aur phir uthte hain
const Avatar = preload("res://scripts/avatar.gd")
var look := 0
var from := Vector3.ZERO
var to := Vector3.ZERO
var forward := true
var health := 3
var stunned := 0.0
var body: Node3D

func _ready() -> void:
	body = Avatar.new()
	body.look = look
	add_child(body)

func _process(delta: float) -> void:
	if stunned > 0.0:
		stunned -= delta
		if stunned <= 0.0 and health <= 0: health = 3
		return
	var goal := to if forward else from
	var step := goal - position
	if step.length() < 0.2:
		forward = not forward
		return
	position += step.normalized() * 1.1 * delta
	body.rotation.y = lerp_angle(body.rotation.y, atan2(-step.x, -step.z), minf(1.0, delta * 8.0))

func down() -> bool:
	return health <= 0

func hit() -> void:
	if down(): return
	health -= 1
	if health <= 0:
		stunned = 6.0
		body.act("Death01", 6.0)
	else:
		stunned = 0.8
		body.act("Hit_Chest", 0.8)
