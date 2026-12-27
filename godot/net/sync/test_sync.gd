extends TestSuite


func test_a_state_survives_packing() -> void:
	var state := [true, false, 5, -3, 100000, 1.5, Vector2(1, 2), Vector3(1.5, -2.25, 300), "hat", [1, 2]]
	eq(StateCodec.decode(StateCodec.encode(state)), state, "state")


func test_rotations_survive_packing() -> void:
	var turns: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion(1, 0, 0, 0), Quaternion(0.5, -0.5, 0.5, -0.5)]
	for i in 20:
		turns.append(Quaternion.from_euler(Vector3(i * 0.7, i * 1.3, -i * 0.4)))
	for turn: Quaternion in turns:
		var back: Quaternion = StateCodec.decode(StateCodec.encode([turn]))[0]
		check(absf(back.dot(turn)) > 0.999999, "%s came back as %s" % [turn, back])


func test_a_prop_is_small() -> void:
	eq(StateCodec.encode([Vector3.ONE, Quaternion.IDENTITY]).size(), 21, "bytes")


func test_broken_packets_do_no_harm() -> void:
	eq(StateCodec.decode(PackedByteArray()), [], "empty")
	eq(StateCodec.decode(PackedByteArray([9])), [], "only a length")


func test_old_and_double_packets_are_ignored() -> void:
	var buffer := StateBuffer.new()
	check(buffer.push(1.0, [1.0]), "first")
	check(buffer.push(1.2, [3.0]), "newer")
	check(not buffer.push(1.1, [9.0]), "older")
	check(not buffer.push(1.2, [9.0]), "twice")
	eq(buffer.at(5.0), [3.0], "the newest stays")


func test_states_glide() -> void:
	var buffer := StateBuffer.new()
	buffer.push(1.0, [Vector3.ZERO, 0.0, false])
	buffer.push(1.04, [Vector3(2, 0, 0), 1.0, true])
	near((buffer.at(1.02)[0] as Vector3).x, 1.0, "halfway")
	near(buffer.at(1.02)[1], 0.5, "numbers too")
	eq(buffer.at(1.02)[2], false, "a yes/no waits for its moment")
	eq(buffer.at(1.04)[2], true, "and then changes")
	eq(buffer.at(0.5)[0], Vector3.ZERO, "before the first")
	check(not buffer.is_settled(1.02) and buffer.is_settled(1.04), "settled at the last one")


func test_far_jumps_and_long_rests() -> void:
	var buffer := StateBuffer.new()
	buffer.push(1.0, [Vector3.ZERO])
	buffer.push(1.04, [Vector3(50, 0, 0)])
	eq(buffer.at(1.01)[0], Vector3(50, 0, 0), "a teleport isn't a glide")
	buffer.clear()
	buffer.push(1.0, [Vector3.ZERO])
	buffer.push(9.0, [Vector3(1, 0, 0)])
	eq(buffer.at(8.0)[0], Vector3.ZERO, "still at rest just before it moves")
	near((buffer.at(8.96)[0] as Vector3).x, 0.5, "then moves at a normal speed")


func test_the_other_clock_follows_the_quickest_packets() -> void:
	var clock := RemoteClock.new()
	clock.hear(100.0, 5.05)
	clock.hear(100.1, 5.35)
	near(clock.theirs(5.05), 100.0, "one late packet hardly matters", 0.005)
	clock.hear(100.2, 5.22)
	near(clock.theirs(5.22), 100.2, "a quicker one counts at once")


func test_things_move_evenly_however_steps_and_frames_fall() -> void:
	var hub := SyncHub.new()
	var most := 0.0
	var least := INF
	var now := 50.0
	hub._tick(1.0 / 120.0, now)
	eq(hub._clock, now, "starts at the real time")
	for frame in 300:
		now += 1.0 / 58.0                            # a drawn frame, with its two steps right after each other
		for i in 2:
			var before := hub._clock
			hub._tick(1.0 / 120.0, now)
			most = maxf(most, hub._clock - before)
			least = minf(least, hub._clock - before)
	check(least > 0.0075 and most < 0.0095, "steps from %.2f to %.2f ms" % [least * 1000.0, most * 1000.0])
	near(hub._clock, now, "and it keeps to the real time", 0.02)
	hub._tick(1.0 / 120.0, now + 3.0)
	near(hub._clock, now + 3.0, "also after a long stop")
	now = hub._clock + 0.11                          # a hitch: the engine makes it up in one picture
	for i in 12:
		var before := hub._clock
		hub._tick(1.0 / 120.0, now)
		check(hub._clock > before and hub._clock - before < 0.012, "a hitch is made up evenly")
	hub.free()


func test_lost_packets_do_not_make_it_wait() -> void:
	var buffer := StateBuffer.new()
	buffer.push(1.0, [0.0])
	buffer.push(1.12, [3.0])
	near(buffer.at(1.06)[0], 1.5, "two packets lost: still halfway at half time")


func test_a_late_packet_is_bridged() -> void:
	var buffer := StateBuffer.new()
	buffer.after = func(last: Array, seconds: float) -> Array: return [last[0] + 25.0 * seconds]
	buffer.push(1.0, [10.0])
	near(buffer.at(1.1)[0], 12.5, "it goes on")
	check(not buffer.is_settled(1.1) and buffer.is_settled(1.3), "for a moment")
	near(buffer.at(9.0)[0], 10.0 + 25.0 * StateBuffer.COAST, "and no further")


func test_the_shown_clock_never_jumps() -> void:
	var clock := RemoteClock.new()
	clock.hear(100.0, 5.10)
	clock.follow(1.0 / 120.0)
	var before := clock.theirs_evenly(5.10)
	clock.hear(100.1, 5.17)                           # 30 ms quicker than any before
	clock.follow(1.0 / 120.0)
	near(clock.theirs_evenly(5.10), before, "hardly moved", 0.001)
	for i in 120:
		clock.follow(1.0 / 120.0)
	near(clock.theirs_evenly(5.17), clock.theirs(5.17), "but gets there")
