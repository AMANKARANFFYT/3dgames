extends CanvasLayer
# Marne ke baad bache hue khiladiyon ko dekho
var game
var back: Control
var cam := Camera3D.new()
var old: Camera3D
var index := 0

func _init(g, screen: Control) -> void:
	game = g
	back = screen
	layer = 31

func _ready() -> void:
	old = get_viewport().get_camera_3d()
	cam.far = old.far
	cam.fov = old.fov
	add_child(cam)
	cam.make_current()
	back.hide()
	for b in game.bots + game.mates:
		if not b.dead: b.process_mode = Node.PROCESS_MODE_INHERIT
	var view := get_viewport().get_visible_rect().size
	var next: Button = game.card(self, "AGLA  ▶", Vector2(220, 60), Color(0.1, 0.18, 0.36), 20)
	next.position = Vector2(view.x / 2 - 230, view.y - 80)
	next.pressed.connect(func(): index += 1)
	var leave: Button = game.card(self, "WAPAS", Vector2(220, 60), Color(0.1, 0.18, 0.36), 20)
	leave.position = Vector2(view.x / 2 + 10, view.y - 80)
	leave.pressed.connect(stop)

func targets() -> Array:
	var list := []
	if game.obr:
		for o in game.others.values():
			if o.node.visible and not o.get("out", false): list.append(o.node)
	else:
		for b in game.bots + game.mates:
			if not b.dead: list.append(b)
	return list

func _process(_delta: float) -> void:
	var list := targets()
	if list.is_empty(): return
	var who: Node3D = list[index % list.size()]
	cam.global_position = who.global_position + Vector3(0, 3.0, 5.5)
	cam.look_at(who.global_position + Vector3(0, 1.2, 0))

func stop() -> void:
	if is_instance_valid(old): old.make_current()
	for b in game.bots + game.mates: b.process_mode = Node.PROCESS_MODE_DISABLED
	back.show()
	queue_free()
