extends RefCounted
# Saari awaazein code se: goli, reload, nishana lagna, saaman uthana, jahaz, hawa
const RATE := 22050
static var cache := {}

static func wav(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var out := AudioStreamWAV.new()
	out.format = AudioStreamWAV.FORMAT_16_BITS
	out.mix_rate = RATE
	out.data = data
	if loop:
		out.loop_mode = AudioStreamWAV.LOOP_FORWARD
		out.loop_end = samples.size()
	return out

static func get_sound(id: String) -> AudioStreamWAV:
	if cache.has(id): return cache[id]
	var s := PackedFloat32Array()
	var low := 0.0
	match id:
		"Pistol", "Rifle", "Shotgun":
			# [lambai, dhamaake ka bhaari-pan, gunj]
			var p: Array = {"Pistol": [0.35, 150.0, 0.25], "Rifle": [0.3, 110.0, 0.3], "Shotgun": [0.6, 70.0, 0.45]}[id]
			var n := int(RATE * p[0])
			for i in n:
				var t := float(i) / RATE
				var noise := randf_range(-1.0, 1.0)
				low = lerpf(low, noise, 0.12)
				var v: float = noise * exp(-t * 60.0) * 0.9 + sin(TAU * p[1] * t * (1.0 - t)) * exp(-t * 22.0) * 0.7 + low * exp(-t * 9.0) * p[2] * 2.0
				s.append(tanh(v * 1.6) * (1.0 - float(i) / n))
		"Sniper":
			var n := int(RATE * 0.9)
			for i in n:
				var t := float(i) / RATE
				var noise := randf_range(-1.0, 1.0)
				low = lerpf(low, noise, 0.08)
				var v: float = noise * exp(-t * 45.0) + sin(TAU * 62.0 * t) * exp(-t * 9.0) * 0.8 + low * exp(-t * 4.0) * 1.3
				s.append(tanh(v * 1.8) * (1.0 - float(i) / n))
		"boom":
			var n := int(RATE * 1.3)
			for i in n:
				var t := float(i) / RATE
				low = lerpf(low, randf_range(-1.0, 1.0), 0.06)
				var v: float = low * exp(-t * 2.8) * 3.0 + sin(TAU * 48.0 * t * (1.0 - t * 0.2)) * exp(-t * 5.0)
				s.append(tanh(v * 1.7) * (1.0 - float(i) / n))
		"reload":
			for i in int(RATE * 0.55):
				var t := float(i) / RATE
				var v := 0.0
				for click in [0.02, 0.24, 0.42]:
					if t >= click: v += randf_range(-0.6, 0.6) * exp(-(t - click) * 120.0) + sin(TAU * 1900.0 * t) * exp(-(t - click) * 90.0) * 0.25
				s.append(v)
		"hit", "kill", "pickup":
			var notes: Array = {"hit": [1400.0], "kill": [660.0, 990.0, 1320.0], "pickup": [520.0, 780.0]}[id]
			var each := 0.05 if id == "hit" else 0.09
			for note: float in notes:
				for i in int(RATE * each):
					var t := float(i) / RATE
					s.append(sin(TAU * note * t) * (1.0 - t / each) * 0.45)
		"music":  # 8 second ka halka loop: 4 chord aur upar dheemi dhun
			var chords := [[220.0, 261.6, 329.6], [174.6, 220.0, 261.6], [261.6, 329.6, 392.0], [196.0, 246.9, 293.7]]
			for bar in 4:
				for i in RATE * 2:
					var t := float(i) / RATE
					var v := 0.0
					for note: float in chords[bar]: v += sin(TAU * note * t) * 0.07
					v *= minf(1.0, t * 6.0) * minf(1.0, (2.0 - t) * 6.0)
					var beat := fmod(t, 0.25)
					var lead: float = chords[bar][int(t * 4.0) % 3] * 2.0
					v += sin(TAU * lead * t) * exp(-beat * 14.0) * minf(1.0, beat * 200.0) * 0.12
					s.append(v)
			return _keep(id, wav(s, true))
		"click":
			for i in int(RATE * 0.06):
				var t := float(i) / RATE
				s.append((sin(TAU * 1500.0 * t) + sin(TAU * 2250.0 * t) * 0.5) * exp(-t * 90.0) * 0.5)
		"step":
			for i in int(RATE * 0.12):
				var t := float(i) / RATE
				low = lerpf(low, randf_range(-1.0, 1.0), 0.18)
				s.append(low * exp(-t * 38.0) * 1.8)
		"punch":
			for i in int(RATE * 0.2):
				var t := float(i) / RATE
				low = lerpf(low, randf_range(-1.0, 1.0), 0.25)
				s.append(tanh(sin(TAU * 90.0 * t) * exp(-t * 28.0) + low * exp(-t * 35.0) * 2.0))
		"engine":
			for i in RATE:
				var t := float(i) / RATE
				low = lerpf(low, randf_range(-1.0, 1.0), 0.08)
				s.append((sin(TAU * 55.0 * t) * 0.45 + sin(TAU * 110.0 * t) * 0.25 + low * 0.4) * (0.75 + 0.25 * sin(TAU * 28.0 * t)))
			return _keep(id, wav(s, true))
		"plane":  # 1 second ka loop
			for i in RATE:
				var t := float(i) / RATE
				low = lerpf(low, randf_range(-1.0, 1.0), 0.05)
				s.append((sin(TAU * 62.0 * t) * 0.3 + sin(TAU * 93.0 * t) * 0.18 + low * 0.9) * (0.8 + 0.2 * sin(TAU * 14.0 * t)))
			return _keep(id, wav(s, true))
		"wind":
			for i in RATE * 2:
				low = lerpf(low, randf_range(-1.0, 1.0), 0.09)
				s.append(low * (1.4 + 0.5 * sin(TAU * i / float(RATE))))
			return _keep(id, wav(s, true))
	return _keep(id, wav(s))

static func _keep(id: String, value: AudioStreamWAV) -> AudioStreamWAV:
	cache[id] = value
	return value

static func play(parent: Node, id: String, db := -6.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = get_sound(id)
	p.volume_db = db
	p.autoplay = true
	p.finished.connect(p.queue_free)
	parent.add_child(p)
