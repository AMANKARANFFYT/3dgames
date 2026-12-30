extends "res://scripts/world.gd"
# Baat-cheet (bolkar) aur Priya ki kahani: dost -> date -> girlfriend. Sab offline, koi API key nahi.
const PRIYA_HOME := Vector3(-7.0, 0.07, 6.6)
const DATE_SPOT := Vector3(42, 0, 0)  # Station
const GIFT_PRICE := 200
# naam (look ke hisaab se): [pitch, parichay, kaam, shehar ki baat]
var PEOPLE_TALK := {
	"Sheru": [0.8, "Main Sheru. Is gali mein sab mujhe jaante hain.", "Meri chai ki dukaan hai. Adrak wali chai, ekdum kadak.", "Raat ko street light jalti hai na, tab sheher sabse sundar lagta hai."],
	"Rocky": [0.7, "Rocky naam hai. Gym se aa raha hoon.", "Trainer hoon. Roz subah paanch baje uthta hoon.", "Laal kapde wale gundon se door rehna, bhai."],
	"Vicky": [1.0, "Vicky bolte hain mujhe.", "Gaadiyon ka mechanic hoon. NITRO zyada mat dabana.", "Station wali sadak race ke liye mast hai."],
	"Sunny": [1.15, "Hi! Main Sunny.", "College mein padhta hoon aur thoda gaana gaata hoon.", "Purana bazaar ghoom ke aao, maza aayega."],
}
var love := 0
var dated := false
var girlfriend := false
var on_date := false
var following := false
var priya: Node3D
var priya_body: Node3D
var talk_button: TouchScreenButton
var panel: PanelContainer
var name_label: Label
var line_label: Label
var choices: GridContainer
var type_box: LineEdit
var partner := ""  # jisse baat chal rahi hai
var partner_node: Node3D
var voice_on := true
var cooldown := {}
var scene_time := 0.0  # hug / kiss chal raha hai
var scene_kind := ""
var bones := []  # [skeleton, haddi, shuru, aakhri]
var chat_wait := 4.0
var chat_index := 0
var subtitle: Label
var heart_wait := 0.0
const SCENE_LENGTH := 4.5
# Priya khud bolti hai, tumhara character jawab deta hai: [Priya, tum]
const CHAT := {
	"new": [["Excuse me, Station kis taraf hai?", "Seedha jaao, peeli roshni wali jagah."], ["Aaj mausam achha hai na?", "Haan, ghoomne wala din hai."]],
	"friend": [["Kahan busy rehte ho aajkal?", "Bas, sheher ke chakkar."], ["Kabhi Station ghumane le chalo na.", "Pakka, jab tum kaho."], ["Tumse baat karke din achha ho jaata hai.", "Mera bhi."]],
	"love": [["Suno... I love you.", "I love you too, Priya."], ["Khana khaya tumne?", "Abhi nahi. Saath mein khayenge."], ["Tum saath hote ho to sab achha lagta hai.", "Main kahin nahi ja raha."], ["Aaj mujhe bahut yaad aayi tumhari.", "Isliye to aa gaya."], ["Vaada karo, police se panga nahi loge.", "Vaada. Koshish poori karunga."]],
}

func _ready() -> void:
	super._ready()
	var layer: CanvasLayer = punch_button.get_parent()
	var view := get_viewport().get_visible_rect().size
	var saved := ConfigFile.new()
	saved.load("user://settings.cfg")
	love = int(saved.get_value("priya", "love", 0))
	dated = saved.get_value("priya", "dated", false)
	girlfriend = saved.get_value("priya", "girlfriend", false)
	voice_on = saved.get_value("talk", "voice", true)
	priya = Node3D.new()
	priya.position = PRIYA_HOME
	add_child(priya)
	priya_body = make_avatar(5)
	priya.add_child(priya_body)
	var tag := Label3D.new()
	tag.text = "Priya"
	tag.position.y = 2.15
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 56
	tag.pixel_size = 0.005
	tag.modulate = Color(1.0, 0.6, 0.75)
	priya.add_child(tag)
	talk_button = touch_button(layer, "BAAT", Vector2.ZERO)
	talk_button.pressed.connect(open_talk)
	place(talk_button, Vector2(view.x / 2 - 46, view.y - 135), 92)
	talk_button.hide()
	build_panel(layer, view)
	subtitle = hud_label(layer, Vector2(view.x / 2 - 270, view.y - 205), 20)
	subtitle.size = Vector2(540, 60)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.hide()

func build_panel(layer: CanvasLayer, view: Vector2) -> void:
	panel = PanelContainer.new()
	var width := minf(440.0, view.x - 40.0)
	panel.position = Vector2(view.x - width - 14, 14)  # upar, taaki keyboard na dhake
	panel.custom_minimum_size = Vector2(width, 0)
	var st := box(Color(0.035, 0.055, 0.09, 0.92), Color(1.0, 0.8, 0.4), 14)
	st.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", st)
	layer.add_child(panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	panel.add_child(list)
	name_label = Label.new()
	name_label.modulate = Color(1.0, 0.82, 0.45)
	list.add_child(name_label)
	line_label = Label.new()
	line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line_label.custom_minimum_size = Vector2(width - 30, 52)
	line_label.add_theme_font_size_override("font_size", 19)
	list.add_child(line_label)
	choices = GridContainer.new()
	choices.columns = 2
	list.add_child(choices)
	var row := HBoxContainer.new()
	list.add_child(row)
	type_box = LineEdit.new()
	type_box.placeholder_text = "Apni baat likho..."
	type_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	type_box.text_submitted.connect(func(_t): send_typed())
	row.add_child(type_box)
	small_button(row, "BHEJO", send_typed)
	var sound := small_button(row, "AWAAZ: ON" if voice_on else "AWAAZ: OFF", Callable())
	sound.pressed.connect(func():
		voice_on = not voice_on
		sound.text = "AWAAZ: ON" if voice_on else "AWAAZ: OFF"
		if not voice_on: stop_voice()
		save_story())
	small_button(row, "BYE", close_talk)
	panel.hide()

func small_button(parent: Node, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(58, 42)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL if parent is GridContainer else Control.SIZE_FILL
	if action.is_valid(): b.pressed.connect(action)
	parent.add_child(b)
	return b

func save_story() -> void:
	var saved := ConfigFile.new()
	saved.load("user://settings.cfg")
	saved.set_value("priya", "love", love)
	saved.set_value("priya", "dated", dated)
	saved.set_value("priya", "girlfriend", girlfriend)
	saved.set_value("talk", "voice", voice_on)
	saved.set_value("game", "cash", cash)
	saved.save("user://settings.cfg")

# ---------- awaaz (phone ka text-to-speech) ----------
func stop_voice() -> void:
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH): DisplayServer.tts_stop()

func speak(text: String, pitch: float, interrupt := true) -> void:
	if not voice_on or not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH): return
	var voices := DisplayServer.tts_get_voices_for_language("hi")
	if voices.is_empty(): voices = DisplayServer.tts_get_voices_for_language("en")
	if voices.is_empty(): return
	DisplayServer.tts_speak(text, voices[0], 80, pitch, 1.0, 0, interrupt)

func say(text: String) -> void:
	var is_priya := partner == "Priya"
	name_label.text = "PRIYA   %s %d/100" % ["♥ girlfriend" if girlfriend else "dosti", love] if is_priya else partner.to_upper()
	line_label.text = text
	speak(text, 1.3 if is_priya else float(PEOPLE_TALK[partner][0]))

# ---------- baat-cheet ----------
func nearby() -> Node3D:
	if priya.visible and player.position.distance_to(priya.position) < 2.8: return priya
	for npc in npcs:
		if not npc.down() and player.position.distance_to(npc.position) < 2.5: return npc
	return null

func can_talk() -> bool:
	return not menu.visible and offline() and driving == null and dead_time <= 0.0 and wanted == 0

# naye logon ki baatein
func extra_person(who: Node3D) -> void:
	var i := npcs.find(who)
	var female: bool = who.get_meta("female", false)
	var jobs := ["Main photographer hoon.", "Main doctor hoon, aaj chhutti hai.", "Meri kapdon ki dukaan hai.", "Main engineer hoon.", "Main dance class chalati hoon." if female else "Main dance class chalata hoon.", "Abhi college mein padhai chal rahi hai."]
	var tales := ["Tower ki terrace se poora sheher dikhta hai. Lift se jao.", "Shaam ko yahan bahut bheed hoti hai.", "Purana bazaar zaroor ghoomna.", "Station ke paas hawa achhi chalti hai."]
	PEOPLE_TALK[partner] = [1.3 if female else 0.85, "Main %s. Milke achha laga." % partner, jobs[i % jobs.size()], tales[i % tales.size()]]

func open_talk() -> void:
	var who := nearby()
	if not can_talk() or who == null: return
	partner_node = who
	subtitle.hide()
	partner = "Priya" if who == priya else str(who.get_meta("name", Avatar.LOOKS[who.look][0]))
	if partner != "Priya" and not PEOPLE_TALK.has(partner): extra_person(who)
	if not (partner == "Priya" or PEOPLE_TALK.has(partner)): return
	var d: Vector3 = who.position - player.position
	avatar.rotation.y = atan2(-d.x, -d.z)
	var body: Node3D = priya_body if who == priya else who.body
	body.rotation.y = atan2(d.x, d.z)
	if who != priya: who.set_process(false)  # baat karte waqt ruk jao
	stick = Vector2.ZERO
	touch_id = -1
	look_id = -1
	joystick_knob.position = joystick_base - Vector2(22, 22)
	running = false
	fire_held = false
	player.velocity = Vector3.ZERO
	camera_yaw = atan2(-d.x, -d.z) - 0.75  # kinare se dekho, dono nazar aayein
	camera_pitch = 0.2
	leave_button.hide()
	panel.show()
	show_choices()
	if partner != "Priya": say("Haan bhai, bolo?")
	elif girlfriend: say("Aa gaye tum! Main tumhara hi soch rahi thi.")
	elif love >= 40: say("Hey! Achha laga tum aaye.")
	else: say("Hello... kya hum pehle mile hain?")

func close_talk() -> void:
	if is_instance_valid(partner_node) and partner_node != priya: partner_node.set_process(true)
	partner = ""
	panel.hide()
	leave_button.visible = not menu.visible
	type_box.release_focus()
	stop_voice()

func show_choices() -> void:
	for c in choices.get_children():
		choices.remove_child(c)
		c.queue_free()
	var list := [["Tum kaun ho?", "naam"], ["Kya karte ho?", "kaam"], ["Sheher kaisa hai?", "sheher"]]
	if partner == "Priya":
		list = [["Kaisi ho?", "haal"], ["Apne baare mein batao", "kaam"], ["Tum achhi lagti ho", "tareef"], ["Phool do (%d Coins)" % GIFT_PRICE, "gift"]]
		if love >= 40 and not on_date: list.append(["Ghoomne chalein?", "date"])
		if not girlfriend: list.append(["Meri girlfriend banogi?", "propose"])
		else: list += [["Yahin ruko" if following else "Saath chalo", "saath"], ["I love you ♥", "love"], ["Gale lagao ♥", "hug"], ["Kiss ♥", "kiss"]]
		if girlfriend: list = list.filter(func(item): return item[1] != "tareef")
	for item in list:
		var key: String = item[1]
		small_button(choices, item[0], func(): answer(key))

# har baat se pyaar sirf 45 second mein ek baar badhta hai
func gain(key: String, amount: int) -> void:
	var now := Time.get_ticks_msec()
	if cooldown.has(key) and now - int(cooldown[key]) < 45000: return
	cooldown[key] = now
	love = clampi(love + amount, 0, 100)

func answer(key: String) -> void:
	if partner == "": return
	var text := ""
	if partner == "Priya": text = priya_reply(key)
	else:
		var p: Array = PEOPLE_TALK[partner]
		match key:
			"naam": text = p[1]
			"kaam": text = p[2]
			"sheher": text = p[3]
			"haal": text = "Sab badhiya! Tum sunao."
			"tareef": text = "Arre, shukriya!"
			"mission": text = "Upar mission likha hai. Peeli roshni wali jagah jao, paisa milega."
			"police": text = "Police se panga mat lena. Stars lag jayein to chhup jao."
			"propose": text = "Sorry, hum bas dost hi theek hain."
			"gaali": text = "Zara tameez se baat karo."
			"bye": text = "Chalo, phir milte hain."
			_: text = "Hmm... yeh samajh nahi aaya. Kuch aur poochho."
	save_story()
	if partner == "Priya" and girlfriend and key in ["hug", "kiss"]:
		close_talk()
		start_scene(key)
		return
	show_choices()
	say(text)

func priya_reply(key: String) -> String:
	match key:
		"naam":
			return "Main Priya, 22 saal. Architecture ke final year mein hoon."
		"haal":
			gain(key, 8)
			return "Main theek hoon. Tumne poocha, achha laga."
		"kaam":
			gain(key, 8)
			return "Main architecture padhti hoon. Purani imaaratein dekhna mujhe bahut pasand hai."
		"sheher":
			gain(key, 6)
			return "Shaam ko jab aasman naarangi hota hai, mujhe yeh sheher sabse pyara lagta hai."
		"tareef":
			gain(key, 7)
			return "Hehe, baatein achhi karte ho." if love < 60 else "Tum bhi mujhe achhe lagte ho."
		"gift":
			if cash < GIFT_PRICE: return "Koi baat nahi, phool se zyada tumhara time pasand hai."
			cash -= GIFT_PRICE
			love = mini(100, love + 12)
			return "Phool mere liye? Bahut sundar hain, thank you!"
		"date":
			if love < 40: return "Itni jaldi? Pehle thodi dosti to ho jaye."
			on_date = true
			following = true
			return "Chalo Station tak ghoomte hain. Paidal ya gaadi, tumhari marzi."
		"propose":
			if girlfriend: return "Main pehle se hi tumhari girlfriend hoon, buddhu!"
			if love < 80: return "Abhi nahi... thoda aur jaanna hai tumhe."
			if not dated: return "Pehle mujhe kahin ghumane le chalo, phir jawab dungi."
			girlfriend = true
			return "Haan! Main tumhari girlfriend banungi."
		"saath":
			if not girlfriend: return "Kahin chalna hai to pehle poochho na."
			following = not following
			return "Chalo, main saath hoon." if following else "Theek hai, main yahin rukti hoon."
		"love":
			return "I love you too. Hamesha saath rehna." if girlfriend else "Arre! Itni jaldi? Pehle mujhe jaan to lo."
		"hug", "kiss":
			return "" if girlfriend else "Abhi nahi. Pehle dost to banein."
		"khana":
			gain(key, 5)
			return "Mujhe golgappe bahut pasand hain. Khilaoge?"
		"yaad":
			gain(key, 5)
			return "Mujhe bhi tumhari yaad aati hai." if girlfriend else "Aww, yeh sunke achha laga."
		"mission": return "Mission karo, paise kamao, par khayal rakhna apna."
		"police": return "Police ke chakkar mein mat padna, please."
		"gaali":
			love = maxi(0, love - 15)
			return "Mujhse aise baat mat karo."
		"bye": return "Bye! Phir aana."
	return "Hmm, samajh nahi aaya. Thoda aur batao?"

# likhi hui baat ko pehchano
func topic(text: String) -> String:
	var t := " " + text.to_lower() + " "
	for mark in ["?", "!", ".", ","]: t = t.replace(mark, " ")
	for pair in [["gaali", [" pagal ", " bewakoof ", " stupid ", " chup ", " hate "]], ["kiss", ["kiss", "chumm"]], ["hug", [" hug", "gale"]],
			["love" if girlfriend else "propose", ["love you", "pyaar"]], ["khana", ["khana", "bhook", "chai", "golgappe"]], ["yaad", [" yaad ", " miss "]], ["propose", ["girlfriend", " gf ", "love you", "pyaar", "shaadi"]],
			["date", ["ghoom", " date ", "chalein", "chalo"]], ["gift", ["phool", "gift", "flower"]], ["tareef", ["sundar", "achhi", "achha lag", "cute", "beautiful"]],
			["haal", ["kaisi", "kaise", "how are", "haal"]], ["naam", ["naam", "kaun", "name", "who are"]], ["kaam", ["kaam", "karte", "karti", "job", "padh", "baare"]],
			["sheher", ["sheher", "shehar", "city", "jagah"]], ["mission", ["mission", "paisa", "cash", "money"]], ["police", ["police"]],
			["haal", [" hi ", " hello ", " hey ", "namaste"]], ["bye", [" bye ", "alvida"]]]:
		for word in pair[1]:
			if word in t: return pair[0]
	return ""

func send_typed() -> void:
	var text := type_box.text.strip_edges()
	if text == "": return
	type_box.text = ""
	answer(topic(text))

# ---------- har frame ----------
func move_priya(delta: float) -> void:
	priya.visible = offline()
	if not offline(): return
	if driving and following:  # gaadi mein saath baithi hai
		priya.position = driving.position
		priya.visible = false
	elif following:
		var to := player.position - priya.position
		to.y = 0
		if to.length() > 14.0: priya.position = player.position + Vector3(1.2, 0, 1.2)
		elif to.length() > 2.0:
			var pace := 5.2 if to.length() > 5.0 else 1.8
			priya.position += to.normalized() * pace * delta
			priya_body.rotation.y = lerp_angle(priya_body.rotation.y, atan2(-to.x, -to.z), minf(1.0, delta * 8.0))
		priya.position.y = lerpf(priya.position.y, player.position.y, minf(1.0, delta * 8.0))
	if on_date and player.position.distance_to(DATE_SPOT) < 6.0 and not menu.visible:
		on_date = false
		dated = true
		following = girlfriend
		priya.visible = true
		priya.position = player.position + Vector3(0, 0, 1.6)
		love = mini(100, love + 25)
		save_story()
		message.text = "DATE PURI!  ♥ +25"
		flash = 3.0

# ---------- khud se baatein ----------
func chatter(delta: float) -> void:
	chat_wait -= delta
	if chat_wait > 2.0: return
	var free := partner == "" and scene_time <= 0.0 and can_talk() and priya.visible and player.position.distance_to(priya.position) < 7.0
	if not free:
		subtitle.hide()
		chat_wait = maxf(chat_wait, 4.0)
		return
	if chat_wait > 0.0: return
	var lines: Array = CHAT["love" if girlfriend else ("friend" if love >= 40 else "new")]
	var pair: Array = lines[chat_index % lines.size()]
	chat_index += 1
	chat_wait = randf_range(13.0, 20.0)
	subtitle.text = "Priya: " + pair[0]
	subtitle.show()
	speak(pair[0], 1.3)
	get_tree().create_timer(3.5).timeout.connect(func():
		if partner != "" or scene_time > 0.0 or menu.visible or not subtitle.visible: return
		subtitle.text = "Tum: " + pair[1]
		speak(pair[1], 0.85, false)
		get_tree().create_timer(3.5).timeout.connect(subtitle.hide))

# ---------- gale lagna aur kiss ----------
func start_scene(kind: String) -> void:
	scene_kind = kind
	scene_time = SCENE_LENGTH
	heart_wait = 0.8
	var dir := priya.position - player.position
	dir.y = 0
	dir = dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD
	priya.position = player.position + dir * (0.29 if kind == "kiss" else 0.27)
	priya.visible = true
	avatar.rotation.y = atan2(-dir.x, -dir.z)
	priya_body.rotation.y = atan2(dir.x, dir.z)
	leave_button.hide()
	subtitle.hide()
	bones.clear()
	priya.get_child(1).hide()  # naam ka tag
	pose_for_scene(avatar, dir, kind)
	pose_for_scene(priya_body, -dir, kind)

# pehle seedha khada karo, phir haddi-haddi ka aakhri pose nikaalo
func pose_for_scene(body: Node3D, dir: Vector3, kind: String) -> void:
	body.set_process(false)
	body.busy = 0.0
	body.clip = "idle"
	body.frame_time = 0.0
	body.mocap(1.0)
	var skel: Skeleton3D = body.target
	var inv := skel.global_basis.orthonormalized().inverse()
	var front := (inv * dir).normalized()
	var up := (inv * Vector3.UP).normalized()
	var right := front.cross(up).normalized()
	var start := {}
	for i in skel.get_bone_count(): start[i] = skel.get_bone_pose_rotation(i)
	var used := []
	var spine := skel.find_bone("Bip01 Spine1")
	var head := skel.find_bone("Bip01 Head")
	turn_world(skel, spine, Quaternion(right, -0.08 if kind == "kiss" else -0.06))
	used.append(spine)
	# sir thoda aage aur ek taraf jhuka, taaki naak na takraye
	turn_world(skel, head, Quaternion(front, 0.22) * Quaternion(right, (-0.12 if body == avatar else 0.16) if kind == "kiss" else 0.02))
	used.append(head)
	for side in ["L", "R"]:
		var arm := skel.find_bone("Bip01 %s UpperArm" % side)
		var fore := skel.find_bone("Bip01 %s Forearm" % side)
		var hand := skel.find_bone("Bip01 %s Hand" % side)
		var out := right * signf(right.dot(skel.get_bone_global_pose(arm).origin - skel.get_bone_global_pose(spine).origin))
		var lift := 0.45 if kind == "kiss" else 0.9
		aim_bone(skel, arm, fore, front * lift + out * 0.45 - up * (1.0 - lift * 0.4))
		aim_bone(skel, fore, hand, front - out * (0.25 if kind == "kiss" else 0.75) - up * 0.1)
		used += [arm, fore]
	for bone in used:
		bones.append([skel, bone, start[bone], skel.get_bone_pose_rotation(bone)])
	for bone in used: skel.set_bone_pose_rotation(bone, start[bone])

func turn_world(skel: Skeleton3D, bone: int, turn: Quaternion) -> void:
	var parent := skel.get_bone_parent(bone)
	var above := skel.get_bone_global_pose(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion()
	var now := skel.get_bone_global_pose(bone).basis.get_rotation_quaternion()
	skel.set_bone_pose_rotation(bone, (above.inverse() * turn * now).normalized())

func aim_bone(skel: Skeleton3D, bone: int, child: int, want: Vector3) -> void:
	var now := skel.get_bone_global_pose(child).origin - skel.get_bone_global_pose(bone).origin
	turn_world(skel, bone, Quaternion(now.normalized(), want.normalized()))

func run_scene(delta: float) -> void:
	scene_time -= delta
	var passed := SCENE_LENGTH - scene_time
	var k := smoothstep(0.0, 1.2, passed) * smoothstep(0.0, 0.8, scene_time)
	for b in bones: b[0].set_bone_pose_rotation(b[1], b[2].slerp(b[3], k))
	heart_wait -= delta
	if heart_wait <= 0.0 and scene_time > 1.0:
		heart_wait = 0.35
		var heart := Label3D.new()
		heart.text = "♥"
		heart.modulate = Color(1.0, 0.3, 0.45)
		heart.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		heart.font_size = 40
		heart.pixel_size = 0.005
		heart.position = (player.position + priya.position) / 2.0 + Vector3(randf_range(-0.35, 0.35), 1.8, randf_range(-0.35, 0.35))
		add_child(heart)
		var tween := heart.create_tween()
		tween.tween_property(heart, "position:y", heart.position.y + 0.8, 1.4)
		tween.parallel().tween_property(heart, "modulate:a", 0.0, 1.4)
		tween.tween_callback(heart.queue_free)
	if scene_time <= 0.0 or menu.visible or wanted > 0 or dead_time > 0.0: end_scene()

func end_scene() -> void:
	scene_time = 0.0
	bones.clear()
	priya.get_child(1).show()
	for body in [avatar, priya_body]:
		body.last = body.global_position
		body.speed = 0.0
		body.set_process(true)
	priya.position = player.position + (priya.position - player.position).normalized() * 1.2
	leave_button.visible = not menu.visible
	var line := "Tum mere ho." if scene_kind == "kiss" else "Kitna sukoon milta hai tumhare paas."
	subtitle.text = "Priya: " + line
	subtitle.show()
	speak(line, 1.3)
	chat_wait = 10.0
	get_tree().create_timer(4.0).timeout.connect(subtitle.hide)

func update_camera(delta: float) -> void:
	if scene_time <= 0.0:
		super.update_camera(delta)
		return
	var mid := (player.position + priya.position) / 2.0 + Vector3(0, 1.45, 0)
	var line := (priya.position - player.position).normalized()
	var side := Vector3(-line.z, 0, line.x)
	# sadak wali taraf se dekho (udhar ped nahi hain)
	var a := mid + side * 1.7
	var b := mid - side * 1.7
	if minf(absf(b.x), absf(b.z)) < minf(absf(a.x), absf(a.z)): a = b
	a.y += 0.1
	var q := PhysicsRayQueryParameters3D.create(mid, a, 1)
	q.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit: a = hit.position.lerp(mid, 0.1)
	camera.position = camera.position.lerp(a, minf(1.0, delta * 5.0))
	camera.look_at(mid)

func _physics_process(delta: float) -> void:
	if partner != "" and not can_talk(): close_talk()
	super._physics_process(delta)
	if scene_time > 0.0: run_scene(delta)
	else: move_priya(delta)
	chatter(delta)
	var talking := partner != "" or scene_time > 0.0
	talk_button.visible = not talking and can_talk() and nearby() != null
	if on_date and mission_label.visible:
		mission_label.text = "DATE: Priya ke saath Station pahuncho (%d m)" % int(player.position.distance_to(DATE_SPOT))
		beacon.visible = true
		beacon.position = DATE_SPOT + Vector3(0, 7, 0)
	if talking:  # baat ke waqt baaki button chhupao
		for b in [punch_button, jump_button, sit_button, run_button, scope_button, reload_button, car_button, med_button, gun_button, nade_button]:
			b.visible = false
		for slot in slots: slot.button.visible = false
		radar.visible = false
		cash_label.visible = false
		mission_label.visible = false
		ammo_label.visible = false
		hud.visible = false

func _input(event: InputEvent) -> void:
	if partner == "" and scene_time <= 0.0: super._input(event)

func over_action_button(pos: Vector2) -> bool:
	if talk_button.visible and Rect2(talk_button.position, Vector2(92, 92)).has_point(pos): return true
	return super.over_action_button(pos)
