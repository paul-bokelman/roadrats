extends TestSuite

const FRAME := 320


func _tone(count: int, rate := 16000.0) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in count:
		out.append(sin(TAU * 440.0 * i / rate) * 0.5)
	return out


func test_a_tone_survives_the_codec() -> void:
	var track := VoiceCodec.Track.new()
	var tone := _tone(FRAME * 5)
	var error := 0.0
	for number in 5:
		var frame := tone.slice(number * FRAME, (number + 1) * FRAME)
		var packet := VoiceCodec.encode(track, frame, number)
		eq(packet.size(), VoiceCodec.HEADER + FRAME / 2, "bytes per packet")
		eq(VoiceCodec.number_of(packet), number, "number")
		var back := VoiceCodec.decode(packet)
		eq(back.size(), FRAME, "samples back")
		if number > 0:
			for i in FRAME:
				error = maxf(error, absf(back[i] - frame[i]))
	check(error < 0.08, "off by at most %s" % error)


func test_numbers_go_round() -> void:
	eq(VoiceCodec.ahead(65535, 0), 1, "after the last comes the first")
	eq(VoiceCodec.ahead(3, 1), -2, "earlier")


func test_the_microphone_rate_is_evened_out() -> void:
	var mic := VoiceMic.new(16000)
	mic.set_input_rate(48000)
	var tone := _tone(48000, 48000.0)
	for i in 100:
		mic.feed(tone.slice(i * 480, (i + 1) * 480))
	var all := mic.take(15990)
	eq(all.size(), 15990, "a second in is a second out")
	var crossings := 0
	for i in range(1, all.size()):
		if all[i - 1] < 0.0 and all[i] >= 0.0:
			crossings += 1
	near(crossings, 440, "still the same tone", 2)


func test_quiet_sound_is_only_glanced_at() -> void:
	var mic := VoiceMic.new(16000)
	mic.set_input_rate(48000)
	var loud := PackedVector2Array()
	for sample: float in _tone(960, 48000.0):
		loud.append(Vector2(sample, sample))
	var quiet := PackedVector2Array()
	for frame: Vector2 in loud:
		quiet.append(frame * 0.01)
	mic.hear(quiet, 0.01)
	near(mic.loudness, 0.0035, "how loud, at a glance", 0.0005)
	eq(mic.take(100).size(), 0, "thrown away")
	mic.hear(loud, 0.01)
	near(mic.loudness, 0.354, "loud", 0.03)
	eq(mic.take(310).size(), 310, "kept, from its first moment")
	mic.hear(quiet, 0.0)
	eq(mic.take(310).size(), 310, "while talking even silence is kept")


func test_jitter_waits_orders_and_covers() -> void:
	var jitter := VoiceJitter.new(2, 3, 6)
	jitter.put(11, [0.2, 0.2])
	jitter.put(10, [0.1, 0.1])
	check(jitter.take().is_empty(), "two aren't enough to start")
	jitter.put(13, [0.4, 0.4])
	near(jitter.take()[0], 0.1, "first")
	near(jitter.take()[0], 0.2, "second")
	near(jitter.take()[0], 0.1, "the missing one is a fading copy")
	near(jitter.take()[0], 0.4, "third")
	eq(jitter.covered, 1, "covered")
	check(jitter.take().is_empty(), "the end")
	check(not jitter.playing, "sentence over")


func test_jitter_skips_ahead_and_drops_late_ones() -> void:
	var jitter := VoiceJitter.new(2, 2, 4)
	for number in 8:
		jitter.put(number, [number, number])
	near(jitter.take()[0], 6, "skipped to the newest two")
	jitter.put(3, [3, 3])
	eq(jitter.late, 1, "late")


func test_talking_goes_by_loudness() -> void:
	var chat := VoiceChat.new()
	add_child(chat)
	chat.say(_tone(FRAME))
	check(chat.is_talking(Net.my_id()), "loud enough")
	var silence := PackedFloat32Array()
	silence.resize(FRAME)
	chat.say(silence)
	check(chat.is_talking(Net.my_id()), "a short pause doesn't cut it")
	for i in 30:
		chat.say(silence)
	check(not chat.is_talking(Net.my_id()), "stopped")
	chat.push_to_talk = true
	chat.say(_tone(FRAME))
	check(not chat.is_talking(Net.my_id()), "push to talk, key up")
	chat.queue_free()


func test_the_setting_and_the_key_make_push_to_talk() -> void:
	check(not Settings.push_to_talk, "off to begin with")
	var chat := VoiceChat.new()
	add_child(chat)
	eq(chat._worth_hearing(), chat.gate * chat.TUNING.worth_a_look, "by loudness: quiet sound isn't worth much")
	Settings.push_to_talk = true
	check(chat.push_to_talk and Net.voice.push_to_talk, "the setting reaches the voice")
	eq(chat._worth_hearing(), INF, "key up: nothing is")
	_talk_key(true)
	check(chat.talk_held, "key down")
	eq(chat._worth_hearing(), 0.0, "everything is")
	chat.say(_tone(FRAME))
	check(chat.is_talking(Net.my_id()), "talking")
	_talk_key(false)
	chat.say(_tone(FRAME))
	check(not chat.talk_held and not chat.is_talking(Net.my_id()), "let go")
	_talk_key(true)
	chat.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not chat.talk_held, "another window came in front")
	_talk_key(false)
	Settings.push_to_talk = false
	check(not chat.push_to_talk, "off again")
	chat.queue_free()


func _talk_key(down: bool) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KeyBindings.code_of(&"push_to_talk").to_int() as Key
	key.pressed = down
	get_viewport().push_input(key)


func test_a_voice_can_go_through_a_bus_of_its_own() -> void:
	var chat := VoiceChat.new()
	add_child(chat)
	var talker := VoiceTalker.new().setup(chat.TUNING, chat.BUS)
	chat.add_child(talker)
	chat._talkers[7] = talker
	var head := Node3D.new()
	add_child(head)
	chat.speak_from(7, head)
	chat.sound_through(7, &"Music")
	eq([talker._flat.bus, talker._placed.bus], [&"Music", &"Music"], "both of its speakers")
	chat.speak_from(7, null)
	chat.speak_from(7, head)
	eq(talker._placed.bus, &"Music", "out of another mouth too")
	chat.sound_through(7)
	eq([talker._placed.bus, chat._buses.size()], [chat.BUS, 0], "as everybody again")
	near(chat.loudness_of(7), 0.0, "silent")
	talker._play(_tone(FRAME))
	check(chat.loudness_of(7) > 0.1, "he talks: %.2f" % chat.loudness_of(7))
