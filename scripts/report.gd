extends CanvasLayer
# Online khiladi ko report karo: server par darj hota hai, aur uski awaaz aapke liye band
var game
var open: Button
var list: VBoxContainer

func _init(g) -> void:
	game = g
	layer = 35

func _ready() -> void:
	var view := get_viewport().get_visible_rect().size
	open = Button.new()
	open.text = "REPORT"
	open.position = Vector2(view.x / 2 + 90, 8)
	open.size = Vector2(110, 40)
	open.pressed.connect(toggle)
	add_child(open)
	list = VBoxContainer.new()
	list.position = Vector2(view.x / 2 + 40, 54)
	list.hide()
	add_child(list)

func toggle() -> void:
	if list.visible:
		list.hide()
		return
	for c in list.get_children(): c.queue_free()
	for id in game.others:
		var b := Button.new()
		b.text = "Report: %s" % game.others[id].name
		b.custom_minimum_size = Vector2(240, 44)
		b.pressed.connect(send.bind(id))
		list.add_child(b)
	list.show()

func send(id: int) -> void:
	if game.socket and game.socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		game.socket.send_text(JSON.stringify({"t": "report", "id": id}))
		game.muted[id] = true
		game.voice_chat.drop(id)
		game.message.text = "Report bhej di, awaaz band"
		game.flash = 2.0
	list.hide()

func _process(_delta: float) -> void:
	open.visible = game.socket != null and not game.menu.visible and not game.others.is_empty() and not game.big_map.visible
	if not open.visible: list.hide()
