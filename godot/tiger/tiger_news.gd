class_name TigerNews
## What is sent of the tiger, and how the other machines show it.

const PUT := 1.5                        ## metres: further off from one state to the next it hasn't gone there, it was put


static func of(tiger: Tiger) -> Array:
	return [tiger._on_number(), tiger._now.origin, tiger.velocity, tiger._now.basis.get_rotation_quaternion(), tiger.bend, tiger.watches, tiger.temper, tiger.low, tiger.lies, tiger.act, tiger._acts, tiger.acted, tiger.act_side, tiger.turning]


static func show(tiger: Tiger, state: Array) -> void:
	var number := state[0] as int
	var at := Transform3D(Basis(state[3] as Quaternion), state[1] as Vector3)
	if number != tiger._on_number() and tiger._known:
		var seen := tiger._slip.on(tiger._really())
		tiger.take_floor(number)
		tiger._before = at
		if seen.origin.distance_to(tiger._really_at(at).origin) < PUT:
			tiger._slip.begin(seen, tiger._really_at(at))
	elif not tiger._known:
		tiger._known = true
		tiger.take_floor(number)
		tiger._before = at
	tiger._now = at
	tiger.velocity = state[2]
	tiger.bend = state[4]
	tiger.watches = state[5]
	tiger.temper = state[6]
	tiger.low = state[7]
	tiger.lies = state[8]
	var begins: bool = tiger._acts != state[10]
	tiger.act = state[9] as Tiger.Act
	if begins:
		tiger._acts = state[10]
		tiger._was_acted = 0.0
	tiger.acted = state[11]
	tiger.act_side = state[12]
	tiger.turning = state[13]
	if begins:
		tiger.acts.emit(tiger.act)


## What it does runs on by the clock: between two states of different acts the old one goes on until the new one began.
static func between(a: Array, b: Array, amount: float, seconds: float) -> Array:
	if a[0] != b[0]:
		return a if amount < 1.0 else b
	var out := StateBuffer.blend_plain(a, b, amount, Net.TUNING.snap_distance)
	out[4] = lerp_angle(a[4] as float, b[4] as float, amount)
	var before_b := (1.0 - amount) * seconds
	if a[10] == b[10] and a[9] == b[9]:
		out[11] = lerpf(a[11] as float, b[11] as float, amount)
	else:
		var newer := (b[11] as float) >= before_b
		var from := b if newer else a
		for i: int in [9, 10, 12]:
			out[i] = from[i]
		out[11] = (b[11] as float) - before_b if newer else (a[11] as float) + amount * seconds
	return out
