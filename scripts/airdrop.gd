extends Node3D
# Air drop: parachute wala crate, laal dhuan, andar achha saaman
const Sky = preload("res://scripts/sky_drop.gd")
const Para = preload("res://scripts/para.gd")
var game
var born := Time.get_ticks_msec()  # match shuru se ginti: sab phones par ek sath
var made := 0
var box: Node3D
var top: Node3D
var mark: Label3D
var ground := 0.0

func _physics_process(delta: float) -> void:
	if not game.br or game.phase == "over": return
	if is_instance_valid(box):
		if box.position.y > ground:
			box.position.y = maxf(ground, box.position.y - 9.0 * delta)
			if box.position.y == ground: open()
		mark.text = "AIR DROP  %dm" % roundi(box.position.distance_to(game.player.position))
	if made < 3 and (Time.get_ticks_msec() - born) / 1000.0 >= 15.0 + made * 80.0: drop()

func drop() -> void:
	made += 1
	if is_instance_valid(box): box.queue_free()
	var at: Vector3 = game.drop_spots[made - 1] if game.obr else game.open_spot(minf(260.0, game.zone_r * 0.6), Vector3(game.zone_at.x, 0, game.zone_at.z))
	ground = game.Island.height(at.x, at.z)
	box = Node3D.new()
	box.position = Vector3(at.x, ground + 130.0, at.z)
	add_child(box)
	Sky.part(box, Sky.block(Vector3(1.6, 1.1, 1.6)), Vector3(0, 0.55, 0), Color("c92f2f"))
	Sky.part(box, Sky.block(Vector3(1.7, 0.35, 1.7)), Vector3(0, 1.2, 0), Color("2457c5"))
	for x in [-0.5, 0.5]:  # patti
		Sky.part(box, Sky.block(Vector3(0.14, 1.5, 1.74)), Vector3(x, 0.7, 0), Color("e0ac2c"))
	top = Para.canopy(Color("e23b3b"), true)
	box.add_child(top)
	var smoke := CPUParticles3D.new()
	var puff := SphereMesh.new()
	puff.radius = 0.8
	puff.height = 1.6
	puff.radial_segments = 8
	puff.rings = 4
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(1.0, 0.16, 0.1, 0.45)
	red.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = red
	smoke.mesh = puff
	smoke.amount = 40
	smoke.lifetime = 5.0
	smoke.local_coords = false
	smoke.direction = Vector3.UP
	smoke.spread = 8.0
	smoke.gravity = Vector3(0.6, 0.8, 0)
	smoke.initial_velocity_min = 3.0
	smoke.initial_velocity_max = 5.0
	smoke.scale_amount_min = 0.7
	smoke.scale_amount_max = 2.6
	smoke.position.y = 1.4
	box.add_child(smoke)
	mark = Label3D.new()
	mark.font_size = 48
	mark.outline_size = 16
	mark.fixed_size = true
	mark.pixel_size = 0.0007
	mark.no_depth_test = true
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.modulate = Color("ffd45a")
	mark.position.y = 7.5
	box.add_child(mark)
	game.message.text = "AIR DROP aa raha hai! Laal dhuan dekho"
	game.flash = 3.5

func open() -> void:
	top.queue_free()
	var items := ["sniper", "helmet", "vest", "medkit", "grenade", "ammo"]
	for i in items.size():
		var turn := TAU * i / items.size()
		var x := box.position.x + cos(turn) * 2.4
		var z := box.position.z + sin(turn) * 2.4
		var kind: String = "rifle" if game.obr and items[i] == "grenade" else items[i]
		game.put_loot(kind, Vector3(x, game.Island.height(x, z), z), 1500 + made * 10 + i)
