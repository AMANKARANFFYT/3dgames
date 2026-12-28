extends CanvasLayer
# Kill feed: kisne kise giraya
const NAMES := ["Sher", "Toofan", "Baazigar", "Cheetah", "Sultan", "Veer", "Rocky", "Bijli", "Raja", "Shikra"]
var list: VBoxContainer

static func random_name() -> String:
	return "%s_%02d" % [NAMES.pick_random(), randi() % 100]

func _ready() -> void:
	layer = 9
	list = VBoxContainer.new()
	list.position = Vector2(get_viewport().get_visible_rect().size.x - 290, 170)
	list.size = Vector2(270, 0)
	add_child(list)

func push(killer: String, victim: String, mine: bool) -> void:
	var line := Label.new()
	line.text = "  %s  ✕  %s  " % [killer, victim]
	line.add_theme_font_size_override("font_size", 15)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.95, 0.6, 0.05, 0.9) if mine else Color(0.1, 0.05, 0.25, 0.75)
	st.set_corner_radius_all(8)
	line.add_theme_stylebox_override("normal", st)
	list.add_child(line)
	if list.get_child_count() > 4: list.get_child(0).free()
	line.create_tween().tween_property(line, "modulate:a", 0.0, 0.6).set_delay(4.0)
