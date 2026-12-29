extends CanvasLayer
# Battle Royale se pehle 4 step card
const Art = preload("res://scripts/art.gd")
const STEPS := [["1. KOODO", "Jahaz se apni jagah chuno", "2f9bff"], ["2. DHOONDHO", "Hathiyar aur saaman lo", "ff7a18"],
	["3. BACHO", "Safe zone ke andar raho", "8b4dff"], ["4. JEETO", "Aakhri khiladi bano", "12b76a"]]

func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	var view := get_viewport().get_visible_rect().size
	add_child(Art.new())
	get_tree().paused = true
	for i in STEPS.size():
		var card := Label.new()
		card.text = STEPS[i][0] + "\n\n" + STEPS[i][1]
		card.position = Vector2(view.x * (0.03 + i * 0.24), view.y * 0.3)
		card.size = Vector2(view.x * 0.22, view.y * 0.4)
		card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_theme_font_size_override("font_size", 20)
		var st := StyleBoxFlat.new()
		st.bg_color = Color(STEPS[i][2])
		st.set_corner_radius_all(18)
		st.set_border_width_all(3)
		st.border_color = Color.WHITE
		card.add_theme_stylebox_override("normal", st)
		card.modulate.a = 0.0
		add_child(card)
		create_tween().tween_property(card, "modulate:a", 1.0, 0.3).set_delay(i * 0.35)
	await get_tree().create_timer(3.5, true).timeout
	get_tree().paused = false
	queue_free()
