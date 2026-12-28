extends Node
# Online voice chat: mic -> 12 kHz, 8-bit mu-law -> server -> doston ke speaker
const RATE := 12000
const CHUNK := 720  # 60 ms
var mic_on := false
var speaker_on := true
var source: AudioStreamPlayer
var capture: AudioEffectCapture
var pending := PackedByteArray()
var carry := 0.0
var total := 0.0
var count := 0
var talkers := {}  # id -> {"player", "out", "last"}
var send: Callable
var level := 0.0

func _ready() -> void:
	var bus := AudioServer.get_bus_index("Mic")
	if bus < 0:
		AudioServer.add_bus()
		bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, "Mic")
		AudioServer.add_bus_effect(bus, AudioEffectCapture.new())
		AudioServer.set_bus_mute(bus, true)  # apni awaaz khud ko na sunai de
	capture = AudioServer.get_bus_effect(bus, 0)
	get_tree().on_request_permissions_result.connect(permission_result)

func allowed() -> bool:
	return OS.get_name() != "Android" or "android.permission.RECORD_AUDIO" in OS.get_granted_permissions()

var waiting := false
func set_mic(on: bool) -> void:
	waiting = false
	if on and not allowed():
		waiting = true  # ijazat milte hi chalu
		OS.request_permission("RECORD_AUDIO")
		return
	mic_on = on
	pending.clear()
	if on:
		source = AudioStreamPlayer.new()
		source.stream = AudioStreamMicrophone.new()
		source.bus = "Mic"
		add_child(source)
		source.play()
		capture.clear_buffer()
	elif source:
		source.queue_free()
		source = null

func permission_result(permission: String, granted: bool) -> void:
	if permission.ends_with("RECORD_AUDIO") and waiting and granted: set_mic(true)
	waiting = false

static func pack(v: float) -> int:  # mu-law
	var y := signf(v) * log(1.0 + 255.0 * minf(absf(v), 1.0)) / log(256.0)
	return int(round((y + 1.0) * 127.5))

static func unpack(b: int) -> float:
	var y := b / 127.5 - 1.0
	return signf(y) * (pow(256.0, absf(y)) - 1.0) / 255.0

# phone ke mic ki raftaar se 12 kHz banao
func feed(frames: PackedVector2Array, mix_rate: float) -> void:
	var step := mix_rate / RATE
	for f in frames:
		total += (f.x + f.y) * 0.5
		count += 1
		carry += 1.0
		if carry >= step:
			carry -= step
			var v := total / count
			level = maxf(level * 0.999, absf(v))
			pending.append(pack(v))
			total = 0.0
			count = 0
	while pending.size() >= CHUNK:
		if level > 0.012 and send.is_valid(): send.call(pending.slice(0, CHUNK))  # khamoshi mat bhejo
		pending = pending.slice(CHUNK)

func _process(_delta: float) -> void:
	if not mic_on: return
	var n := capture.get_frames_available()
	if n > 0: feed(capture.get_buffer(n), AudioServer.get_mix_rate())

func receive(id: int, data: PackedByteArray) -> void:
	if not speaker_on or data.is_empty() or data.size() > 4000: return
	if not talkers.has(id):
		var player := AudioStreamPlayer.new()
		var stream := AudioStreamGenerator.new()
		stream.mix_rate = RATE
		stream.buffer_length = 0.6
		player.stream = stream
		player.volume_db = 4.0
		add_child(player)
		player.play()
		talkers[id] = {"player": player, "out": player.get_stream_playback(), "last": 0, "got": 0}
	var t: Dictionary = talkers[id]
	t.last = Time.get_ticks_msec()
	t.got += data.size()
	var out: AudioStreamGeneratorPlayback = t.out
	if not out.can_push_buffer(data.size()): return  # der se aayi awaaz chhod do, lag na bade
	var frames := PackedVector2Array()
	frames.resize(data.size())
	for i in data.size():
		var v := unpack(data[i])
		frames[i] = Vector2(v, v)
	out.push_buffer(frames)

func talking(id: int) -> bool:
	return talkers.has(id) and Time.get_ticks_msec() - talkers[id].last < 350

func drop(id: int) -> void:
	if talkers.has(id):
		talkers[id].player.queue_free()
		talkers.erase(id)

func stop_all() -> void:
	set_mic(false)
	for id in talkers.keys(): drop(id)
