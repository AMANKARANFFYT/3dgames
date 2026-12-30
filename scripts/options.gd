extends RefCounted
# Settings ke naye option: gyro, scope, backup, data mitana
const FILE := "user://settings.cfg"
const BLUE := Color(0.1, 0.18, 0.36)

static func add(game, v: Node) -> void:
	var gyro: Node = preload("res://scripts/gyro.gd").new(game)
	gyro.on = bool(game.pref("control", "gyro", false))
	game.add_child(gyro)
	game.toggle(v, "GYRO NISHANA", gyro.on, func(x: bool):
		gyro.on = x
		game.keep("control", "gyro", x))
	game.scope_sens = float(game.pref("control", "scope", 1.0))
	var scope: Button = game.card(v, "SCOPE SENSITIVITY %d%%" % roundi(game.scope_sens * 100), Vector2(326, 46), BLUE, 15)
	scope.pressed.connect(func():
		game.scope_sens = 1.0 if game.scope_sens <= 0.25 else game.scope_sens - 0.25
		scope.text = "SCOPE SENSITIVITY %d%%" % roundi(game.scope_sens * 100)
		game.keep("control", "scope", game.scope_sens))

	var copy: Button = game.card(v, "BACKUP CODE COPY KARO", Vector2(326, 46), BLUE, 15)
	copy.pressed.connect(func():
		DisplayServer.clipboard_set(Marshalls.utf8_to_base64(FileAccess.get_file_as_string(FILE)))
		copy.text = "COPY HUA (kisi ko mat dena)")

	var restore: Button = game.card(v, "BACKUP CODE SE WAPAS LAO", Vector2(326, 46), BLUE, 15)
	restore.pressed.connect(func():
		if not sure(restore): return
		var text := Marshalls.base64_to_utf8(DisplayServer.clipboard_get().strip_edges())
		var file := ConfigFile.new()
		# Object/Resource wala code khatarnak ho sakta hai
		if "Object" in text or "Resource" in text or file.parse(text) != OK or file.get_sections().is_empty():
			restore.text = "GALAT CODE"
			return
		file.save(FILE)
		game.get_tree().quit())

	var wipe: Button = game.card(v, "MERA DATA MITAO", Vector2(326, 46), Color(0.5, 0.1, 0.12), 15)
	wipe.pressed.connect(func():
		if not sure(wipe): return
		wipe.disabled = true
		if game.pref("online_id", "refresh", "") != "" and not await remove_online(game):
			wipe.disabled = false
			wipe.text = "NET CHECK KARKE DOBARA DABAO"
			return
		DirAccess.remove_absolute(FILE)
		game.get_tree().quit())

# pehli baar sirf poochho
static func sure(b: Button) -> bool:
	if b.has_meta("sure"): return true
	b.set_meta("sure", true)
	b.text = "PAKKA? (app band hogi) DOBARA DABAO"
	return false

static func remove_online(game) -> bool:
	var net: Node = game.get_node("Friends")
	if not net.ready_to_use() or not await net.login(): return false
	net.set_process(false)
	var list: Array = await net.db(HTTPClient.METHOD_GET, "friends/" + net.uid)
	if list[0] != 200:
		net.set_process(true)
		return false
	var paths := []
	if list[1] is Dictionary:
		for other in list[1]:
			paths.append("friends/%s/%s" % [other, net.uid])
			paths.append("friends/%s/%s" % [net.uid, other])
	var guild := str(game.pref("guild", "online", ""))
	if guild != "": paths.append("guilds/%s/%s" % [guild, net.uid])
	for top in ["users/", "inbox/", "sent/", "blocked/"]:
		paths.append(top + net.uid)
	for path in paths:
		var r: Array = await net.db(HTTPClient.METHOD_DELETE, path)
		if r[0] != 200:
			net.set_process(true)
			return false
	return true
