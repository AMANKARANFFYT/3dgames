extends Node
# Loading screen: pehle yeh dikhta hai, peeche poora sheher banta hai
const TIPS := ["Police ki gaadi ke paas jaoge to siren sunai degi.", "Radar par tap karo, poora map khulega.", "GAADI BULAO se apni gaadi paas aa jaati hai.", "Lobby mein GARAGE se bike, bus ya auto chuno."]

func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	var view := get_viewport().get_visible_rect().size
	var back := ColorRect.new()
	back.color = Color(0.02, 0.035, 0.075)
	back.size = view
	layer.add_child(back)
	for item in [["ig_poster_bg", TextureRect.STRETCH_KEEP_ASPECT_COVERED], ["ig_poster", TextureRect.STRETCH_KEEP_ASPECT_CENTERED]]:
		var pic := TextureRect.new()
		pic.texture = load("res://assets/ui/%s.jpg" % item[0])
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = item[1]
		pic.size = view
		back.add_child(pic)
	var tip := Label.new()
	tip.text = TIPS[randi() % TIPS.size()]
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_font_size_override("font_size", 16)
	tip.position = Vector2(view.x * 0.70, view.y - 120)
	tip.size = Vector2(view.x * 0.27, 60)
	back.add_child(tip)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.size = Vector2(view.x * 0.27, 10)
	bar.position = Vector2(view.x * 0.70, view.y - 44)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(1.0, 0.78, 0.3)
	fill.set_corner_radius_all(5)
	bar.add_theme_stylebox_override("fill", fill)
	bar.value = 25
	back.add_child(bar)
	add_child(layer)
	# Pehle studio splash
	var splash := TextureRect.new()
	splash.texture = load("res://assets/ui/splash.jpg")
	splash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	splash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	splash.size = view
	var bold: Font = load("res://assets/fonts/BarlowSemiCondensed-Bold.ttf")
	for item in [["AK GAMES", 112, Color(1.0, 0.8, 0.35), -70], ["—  P R E S E N T S  —", 24, Color(0.92, 0.92, 0.95), 40]]:
		var logo := Label.new()
		logo.text = item[0]
		logo.size = Vector2(view.x, 140)
		logo.position = Vector2(0, view.y / 2.0 - 70.0 + item[3])
		logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		logo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		logo.add_theme_font_override("font", bold)
		logo.add_theme_font_size_override("font_size", item[1])
		logo.add_theme_color_override("font_color", item[2])
		logo.add_theme_color_override("font_outline_color", Color(0.2, 0.1, 0.0))
		logo.add_theme_constant_override("outline_size", 14 if item[1] > 50 else 6)
		splash.add_child(logo)
	layer.add_child(splash)
	await get_tree().create_timer(1.2).timeout
	await create_tween().tween_property(splash, "modulate:a", 0.0, 0.4).finished
	splash.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	# Threaded load se br.gd parse error aata tha, isliye seedha load
	bar.value = 80
	await get_tree().process_frame
	var game: Node = load("res://main.tscn").instantiate()
	add_child(game)
	bar.value = 100
	await get_tree().create_timer(0.3).timeout
	var fade := create_tween()
	fade.tween_property(back, "modulate:a", 0.0, 0.35)
	await fade.finished
	layer.queue_free()
