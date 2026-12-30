extends Node
# Online dost: Firebase (anonymous login + Realtime Database, REST)
const SV := {".sv": "timestamp"}
var game
var auth_host := "https://identitytoolkit.googleapis.com"
var token_host := "https://securetoken.googleapis.com"
var key := ""
var base := ""
var token := ""
var uid := ""
var code := ""
var now := 0.0
var born := 0.0
var clock := 0.0
var busy := false
var why := ""
var seen := {}

func _init(g) -> void:
	game = g
	name = "Friends"
	var lines := []
	for l in FileAccess.get_file_as_string("res://firebase.txt").split("\n"):
		if l.strip_edges() != "" and not l.begins_with("#"): lines.append(l.strip_edges())
	if lines.size() >= 2:
		for l in lines:
			if l.begins_with("http"): base = l.trim_suffix("/")
			else: key = l

func ready_to_use() -> bool:
	return key != "" and base != ""

func api(method: int, url: String, body := "", type := "application/json") -> Array:
	var http := HTTPRequest.new()
	http.timeout = 12.0
	add_child(http)
	if http.request(url, ["Content-Type: " + type], method, body) != OK:
		http.queue_free()
		return [0, null]
	var r: Array = await http.request_completed
	http.queue_free()
	var json := JSON.new()  # khaali/kharab jawab par error na aaye
	return [r[1], json.data if json.parse(r[3].get_string_from_utf8()) == OK else null]

func db(method: int, path: String, data = null, query := "") -> Array:
	var r := await api(method, "%s/%s.json?auth=%s%s" % [base, path, token, query], "" if data == null else JSON.stringify(data))
	if r[0] == 401: token = ""
	return r

func fail(step: String, r: Array) -> bool:
	var e = r[1].get("error", "") if r[1] is Dictionary else "internet?"
	if e is Dictionary: e = e.get("message", "")
	why = "%s: %d %s" % [step, r[0], e]
	return false

func login() -> bool:
	if token != "" and code != "" and Time.get_ticks_msec() / 1000.0 - born < 3000.0: return true
	var old: String = game.pref("online_id", "refresh", "")
	var r: Array
	if old == "": r = await api(HTTPClient.METHOD_POST, auth_host + "/v1/accounts:signUp?key=" + key, '{"returnSecureToken":true}')
	else: r = await api(HTTPClient.METHOD_POST, token_host + "/v1/token?key=" + key, "grant_type=refresh_token&refresh_token=" + old.uri_encode(), "application/x-www-form-urlencoded")
	if r[0] != 200 or not r[1] is Dictionary: return fail("Login", r)
	token = r[1].get("idToken", r[1].get("id_token", ""))
	uid = r[1].get("localId", r[1].get("user_id", ""))
	born = Time.get_ticks_msec() / 1000.0
	game.keep("online_id", "refresh", r[1].get("refreshToken", r[1].get("refresh_token", "")))
	code = game.pref("online_id", "code", "")
	while code == "":
		var pick := str(randi_range(10000000, 99999999))
		var put := await db(HTTPClient.METHOD_PUT, "codes/" + pick, uid)
		if put[0] != 200: return fail("Database", put)
		code = pick
		game.keep("online_id", "code", code)
	return true

func beat() -> bool:
	if not ready_to_use() or not await login(): return false
	var r := await db(HTTPClient.METHOD_PATCH, "users/" + uid, {"name": game.name_tag.text.left(14), "code": code, "seen": SV, "kills": int(game.pref("stats", "online_kills", 0)), "points": int(game.pref("stats", "points", 0))})
	if r[0] != 200 or not r[1] is Dictionary: return fail("Database", r)
	now = float(r[1].seen)
	return true

func request(other_code: String) -> String:
	if not other_code.is_valid_int() or other_code == code: return "Sahi ID daalo"
	var r := await db(HTTPClient.METHOD_GET, "codes/" + other_code)
	if not r[1] is String: return "ID nahi mili"
	await db(HTTPClient.METHOD_PUT, "sent/%s/%s" % [uid, r[1]], true)
	var put := await db(HTTPClient.METHOD_PUT, "inbox/%s/%s" % [r[1], uid], {"type": "friend", "name": game.name_tag.text.left(14)})
	return "Request bhej di" if put[0] == 200 else "Request nahi gayi"

func answer(from: String, yes: bool) -> void:
	if yes:
		await db(HTTPClient.METHOD_PUT, "friends/%s/%s" % [uid, from], true)
		await db(HTTPClient.METHOD_PUT, "friends/%s/%s" % [from, uid], true)
	await db(HTTPClient.METHOD_DELETE, "inbox/%s/%s" % [uid, from])

func block(other: String) -> void:
	await db(HTTPClient.METHOD_PUT, "blocked/%s/%s" % [uid, other], true)
	await db(HTTPClient.METHOD_DELETE, "friends/%s/%s" % [uid, other])
	await db(HTTPClient.METHOD_DELETE, "friends/%s/%s" % [other, uid])

func invite(other: String) -> String:
	var url: String = game.url_box.text.strip_edges()
	if url == "": return "Pehle ROOM mein server link daalo"
	if game.room_box.text == "": game.room_box.text = "PC%04d" % (randi() % 10000)
	var r := await db(HTTPClient.METHOD_PUT, "inbox/%s/%s" % [other, uid], {"type": "team", "name": game.name_tag.text.left(14), "room": game.room_box.text, "url": url, "map": game.Maps.current()})
	return "Bulaya. Ab ROOM MEIN JUDO dabao" if r[0] == 200 else "Invite nahi gaya"

func join(from: String, mail: Dictionary) -> void:
	await db(HTTPClient.METHOD_DELETE, "inbox/%s/%s" % [uid, from])
	game.url_box.text = str(mail.url)
	game.room_box.text = str(mail.room)
	if int(mail.map) == game.Maps.current():
		game.join_online()
		return
	game.keep("online", "url", str(mail.url))
	game.keep("online", "room", str(mail.room))
	game.keep("online_id", "auto", true)
	game.choose_map(int(mail.map))

func _ready() -> void:
	if game.pref("online_id", "auto", false):
		game.keep("online_id", "auto", false)
		game.url_box.text = game.pref("online", "url", "")
		game.room_box.text = game.pref("online", "room", "")
		game.join_online.call_deferred()

func _process(delta: float) -> void:
	clock -= delta
	if clock > 0.0 or busy or not ready_to_use() or not game.menu.visible: return
	clock = 20.0
	busy = true
	if await beat():
		var r := await db(HTTPClient.METHOD_GET, "inbox/" + uid)
		if r[1] is Dictionary:
			for from in r[1]:
				if not seen.has(from):
					seen[from] = true
					game.status.text = "%s ka bulawa aaya, DOST kholo" % r[1][from].name
					OS.alert(game.status.text, "IG ARENA")
	busy = false
