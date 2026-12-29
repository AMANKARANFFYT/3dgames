extends Node3D
# saathi: khiladi ke saath udne wala chhota robot
const PETS := [["KOI NAHI", "000000"], ["TUKTUK", "ffb02e"], ["NEELU", "35c8ff"], ["GULABO", "ff5fa2"], ["HARIYA", "5cf08a"]]
var game
var clock := 0.0

func _init(g) -> void:
	game = g

func _ready() -> void:
	build(int(game.pref("pet", "id", 0)))

func build(pick: int) -> void:
	for c in get_children(): c.queue_free()
	visible = pick > 0
	if pick <= 0: return
	var tone := Color(PETS[pick % PETS.size()][1])
	ball(0.2, tone, Vector3.ZERO)
	for side in [-1.0, 1.0]:
		ball(0.07, tone.lightened(0.4), Vector3(side * 0.13, 0.19, 0))
		ball(0.045, Color(0.02, 0.02, 0.05), Vector3(side * 0.07, 0.03, -0.18))

func ball(radius: float, tone: Color, at: Vector3) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tone
	mat.emission_enabled = true
	mat.emission = tone
	mat.emission_energy_multiplier = 0.25
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.material = mat
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	add_child(part)

func _process(delta: float) -> void:
	if not visible or not is_instance_valid(game.player): return
	clock += delta
	var who: Node3D = game.player
	var goal := who.global_position + Vector3(0.9, 1.6 + sin(clock * 3.0) * 0.1, 0.5)
	global_position = global_position.lerp(goal, minf(1.0, delta * 5.0))
	rotation.y = who.rotation.y
