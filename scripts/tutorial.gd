extends CanvasLayer
# Pehli baar chhota tutorial (GUIDE se dobara dekh sakte ho)
const STEPS := [
	["CHALNA", "Baayein taraf ungli rakho aur chalao. Poora aage = daudna."],
	["CAMERA", "Daayein taraf ungli ghumao."],
	["LADAI", "Hathiyar uthao, GOLI button se chalao. SCOPE se door ka nishana, RELOAD se goli bharo."],
	["BATTLE ROYALE", "Plane se KOODO, saaman uthao aur neele gole ke andar raho."],
	["SQUAD", "Saathi gire to uske paas khade raho. Aap giro to saathi ke aane ka intezaar karo."],
	["GAADI", "Gaadi ke paas CAR dabao. UTRO se bahar niklo."]]
var at := 0
var title: Label
var words: Label
var next: Button

func _ready() -> void:
	layer = 60
	var view := get_viewport().get_visible_rect().size
	var back := ColorRect.new()
	back.color = Color(0.02, 0.035, 0.075, 0.96)
	back.size = view
	add_child(back)
	title = label(back, Vector2(0, view.y * 0.2), Vector2(view.x, 50), 34)
	title.modulate = Color(1.0, 0.8, 0.35)
	words = label(back, Vector2(view.x * 0.15, view.y * 0.38), Vector2(view.x * 0.7, 110), 22)
	next = button(back, Vector2(view.x / 2 + 10, view.y * 0.72))
	next.pressed.connect(func():
		at += 1
		if at >= STEPS.size(): queue_free()
		else: draw_step())
	var skip := button(back, Vector2(view.x / 2 - 210, view.y * 0.72))
	skip.text = "CHHODO"
	skip.pressed.connect(queue_free)
	draw_step()

func label(parent: Node, pos: Vector2, dim: Vector2, font: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = dim
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font)
	parent.add_child(l)
	return l

func button(parent: Node, pos: Vector2) -> Button:
	var b := Button.new()
	b.position = pos
	b.size = Vector2(200, 60)
	b.add_theme_font_size_override("font_size", 22)
	parent.add_child(b)
	return b

func draw_step() -> void:
	title.text = "%s  (%d/%d)" % [STEPS[at][0], at + 1, STEPS.size()]
	words.text = STEPS[at][1]
	next.text = "KHELO ▶" if at == STEPS.size() - 1 else "AAGE ▶"
