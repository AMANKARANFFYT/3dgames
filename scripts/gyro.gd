extends Node
# Phone ghumakar nishana
var game
var on := false

func _init(g) -> void:
	game = g

func _process(delta: float) -> void:
	if not on or game.menu.visible: return
	var turn: Vector3 = Input.get_gyroscope()
	var k: float = delta * game.look_scale()
	game.camera_yaw += turn.y * k
	game.camera_pitch = clampf(game.camera_pitch - turn.x * k, -0.15, 0.85)
