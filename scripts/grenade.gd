extends Node3D
# Grenade: hawa mein udta hai, takra kar uchhalta hai, 2 second baad dhamaka
const Weapons = preload("res://scripts/weapons.gd")
const Sfx = preload("res://scripts/sfx.gd")
const RADIUS := 8.0
var game: Node
var velocity := Vector3.ZERO
var fuse := 2.0
var remote := false  # doosre khiladi ka: sirf dhamaka dikhao

func _ready() -> void:
	var m := MeshInstance3D.new()
	m.mesh = Weapons.mesh("grenade")
	add_child(m)

func _physics_process(delta: float) -> void:
	if game.menu.visible:
		queue_free()
		return
	velocity.y -= 14.0 * delta
	var next := position + velocity * delta
	var q := PhysicsRayQueryParameters3D.create(position, next, 1)
	q.exclude = [game.player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		velocity = velocity.bounce(hit.normal) * 0.35
		position = hit.position + hit.normal * 0.1
	else:
		position = next
	rotation.x += delta * 9.0
	fuse -= delta
	if fuse <= 0.0: boom()

func boom() -> void:
	if not remote: game.explode(position)
	Sfx.play(game, "boom", -2.0)
	var blast := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	blast.mesh = ball
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.6, 0.15, 0.85)
	blast.material_override = m
	blast.position = position
	game.add_child(blast)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.2)
	light.light_energy = 6.0
	light.omni_range = 14.0
	blast.add_child(light)
	var t := blast.create_tween().set_parallel()
	t.tween_property(blast, "scale", Vector3.ONE * RADIUS * 0.6, 0.4)
	t.tween_property(m, "albedo_color:a", 0.0, 0.4)
	t.tween_property(light, "light_energy", 0.0, 0.4)
	t.chain().tween_callback(blast.queue_free)
	queue_free()
