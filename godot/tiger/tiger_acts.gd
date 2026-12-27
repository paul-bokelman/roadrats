class_name TigerActs
## What the tiger does with its whole body, second by second: an act adds to the pose, on every machine from the same clock.
## Each starts and ends at rest, so one can follow another. s: 1 to its left, -1 to its right.

const FORE_L := TigerPose.Leg.FORE_L
const HIND_L := TigerPose.Leg.HIND_L


static func add(pose: TigerPose, act: Tiger.Act, t: float, s: float, body: TigerBody) -> void:
	match act:
		Tiger.Act.YAWN: _yawn(pose, t)
		Tiger.Act.PAW: _paw(pose, t, s)
		Tiger.Act.LUNGE: _lunge(pose, t, s)
		Tiger.Act.RAM: _ram(pose, t)
		Tiger.Act.ROAR: _roar(pose, t)
		Tiger.Act.SWIPE: _swipe(pose, t, s, smoothstep(1.9, 2.8, body.from_floor(body.watches).y))
		Tiger.Act.CROUCH: _crouch(pose, t)
		Tiger.Act.LEAP: _leap(pose, t / Tiger.TUNING.leap_seconds)
		Tiger.Act.LAND: _land(pose, t)
		Tiger.Act.MAUL: _maul(pose, t)
		Tiger.Act.EAT: _eat(pose, t)
		Tiger.Act.FLINCH: _flinch(pose, t, s)
	if act == Tiger.Act.NONE and body.temper > 0.4:
		var growl := smoothstep(0.55, 1.0, sin(body._time * 0.9) * 0.5 + 0.5) * smoothstep(0.4, 0.7, body.temper)
		pose.snarl = maxf(pose.snarl, growl * 0.8)
		pose.jaw = maxf(pose.jaw, growl * 0.16)


## Between points in time (x) and their values (y), easing in and out of each.
static func curve(t: float, points: PackedVector2Array) -> float:
	if t <= points[0].x:
		return points[0].y
	for i in range(1, points.size()):
		if t < points[i].x:
			return lerpf(points[i - 1].y, points[i].y, smoothstep(points[i - 1].x, points[i].x, t))
	return points[-1].y


## 0, up to 1 between a and b, back to 0 between c and d.
static func over(t: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, t) * (1.0 - smoothstep(c, d, t))


static func _yawn(pose: TigerPose, t: float) -> void:
	var much := over(t, 0.1, 0.9, 1.7, 2.3)
	pose.gaze = 1.0 - over(t, 0.0, 0.4, 2.1, 2.6)
	pose.jaw = much
	pose.lids = over(t, 0.2, 0.8, 1.8, 2.3)
	pose.head = Vector3(-0.42 * much, 0.0, 0.12 * much)
	pose.neck = -0.15 * much
	pose.ears = 0.7 * much
	pose.snarl = 0.35 * over(t, 0.7, 1.1, 1.6, 1.9)


## A fore leg out through the bars beside it, feeling for somebody, twice.
static func _paw(pose: TigerPose, t: float, s: float) -> void:
	var leg := FORE_L if s > 0.0 else FORE_L + 1
	var out := over(t, 0.15, 0.45, 1.35, 1.75)
	var rakes := sin(clampf((t - 0.45) / 0.42, 0.0, 2.0) * TAU)
	pose.move = Vector3(s * 0.05, -0.03, -0.02) * out
	pose.chest_yaw = s * 0.42 * out
	pose.chest_roll = s * -0.14 * out
	var lifted := Vector3(s * 0.24, 0.34, 0.46)
	var reached := Vector3(s * (0.64 + 0.03 * rakes), 0.30 - 0.14 * rakes, 0.42 + 0.10 * rakes)
	pose.hold(leg, Vector3(s * 0.15, 0.0, 0.385).lerp(lifted, smoothstep(0.05, 0.3, t)).lerp(reached, out), over(t, 0.05, 0.15, 1.75, 1.95), 0.5 * out - 0.4 * rakes * out)
	pose.snarl = 0.7 * out
	pose.jaw = 0.25 * out
	pose.ears = maxf(pose.ears, 0.8 * out)
	pose.tail_up = 0.2 * out


## Against the bars beside it with all its weight. It hits at Tiger.TUNING.lunge_hits.
static func _lunge(pose: TigerPose, t: float, s: float) -> void:
	var back := over(t, 0.0, 0.26, 0.3, 0.4)
	var on := over(t, 0.3, 0.42, 0.95, 1.4)
	var shakes := sin(t * 38.0) * over(t, 0.42, 0.46, 0.6, 0.95)
	pose.move = Vector3(s * (0.13 * on - 0.09 * back), -0.09 * back + 0.05 * on, -0.03 * back) + Vector3(s * 0.012 * shakes, 0.0, 0.0)
	pose.hunch = 0.3 * back
	pose.chest_yaw = s * (0.85 * on - 0.2 * back)
	pose.chest_pitch = 0.12 * back - 0.42 * on
	pose.hips_yaw = s * 0.25 * on
	pose.roll = s * -0.10 * on
	pose.head.y = s * 0.5 * on
	var up := over(t, 0.26, 0.42, 0.95, 1.25)
	pose.hold(FORE_L, Vector3(s * 0.40, 0.55 + 0.02 * shakes, 0.40 - s * 0.14), up, -0.9)
	pose.hold(FORE_L + 1, Vector3(s * 0.40, 0.55 - 0.02 * shakes, 0.40 + s * 0.14), up, -0.9)
	pose.snarl = maxf(on, 0.6 * back)
	pose.jaw = on
	pose.ears = maxf(back, on)
	pose.neck = 0.2 * back
	pose.tail_up = 0.5 * on


## The same at the door in front of it.
static func _ram(pose: TigerPose, t: float) -> void:
	var back := over(t, 0.0, 0.26, 0.3, 0.38)
	var on := over(t, 0.3, 0.4, 0.62, 1.05)
	pose.move = Vector3(0.0, -0.10 * back + 0.02 * on, 0.05 * on - 0.12 * back)
	pose.hunch = 0.4 * back - 0.25 * on
	pose.chest_pitch = 0.10 * back - 0.35 * on
	pose.neck = 0.35 * back + 0.25 * on
	pose.head.x = 0.3 * on
	var up := over(t, 0.26, 0.4, 0.62, 0.95)
	pose.hold(FORE_L, Vector3(0.17, 0.52, 0.72), up, -1.0)
	pose.hold(FORE_L + 1, Vector3(-0.17, 0.46, 0.72), up, -1.0)
	pose.snarl = maxf(on, 0.6 * back)
	pose.jaw = 0.8 * on
	pose.ears = maxf(back, on)


static func _roar(pose: TigerPose, t: float) -> void:
	var draws := over(t, 0.0, 0.3, 0.35, 0.55)
	var out := over(t, 0.35, 0.55, 1.35, 1.8)
	var trembles := sin(t * 46.0) * out
	pose.move = Vector3(0.0, 0.02 * draws - 0.05 * out, -0.05 * draws + 0.05 * out)
	pose.chest_pitch = -0.10 * draws + 0.06 * out
	pose.neck = -0.25 * draws + 0.12 * out
	pose.head = Vector3(-0.25 * draws - 0.12 * out + 0.012 * trembles, 0.0, 0.02 * trembles)
	pose.jaw = out * (1.0 + 0.04 * trembles)
	pose.snarl = maxf(out, 0.5 * draws)
	pose.ears = maxf(pose.ears, out)
	pose.lids = 0.3 * out
	pose.tail_up = 0.5 * out


## One fore paw across in front of it. It hits at Tiger.TUNING.swipe_hits. s: the side of the paw, and it goes to the other.
## high: 1 if he stands on something over it. Then it rears up.
static func _swipe(pose: TigerPose, t: float, s: float, high_up: float) -> void:
	var leg := FORE_L if s > 0.0 else FORE_L + 1
	var winds := over(t, 0.0, 0.3, 0.34, 0.46)
	var strikes := over(t, 0.34, 0.47, 0.56, 0.95)
	pose.move = Vector3(-s * 0.05 * winds, -0.05 * winds + 0.02 * strikes, -0.10 * winds + 0.14 * strikes)
	pose.chest_pitch = -0.32 * winds - 0.10 * strikes
	var rears := high_up * over(t, 0.0, 0.3, 0.6, 0.95)
	pose.move += Vector3(0.0, 0.22, -0.05) * rears
	pose.chest_pitch -= 0.55 * rears
	pose.chest_yaw = s * (0.42 * winds - 0.55 * strikes)
	pose.chest_roll = s * (-0.16 * winds + 0.2 * strikes)
	pose.hips_yaw = s * (0.1 * winds - 0.15 * strikes)
	pose.head = Vector3(0.0, -s * 0.2 * winds, s * 0.15 * strikes)
	var high := Vector3(s * 0.44, 0.60 + 0.7 * high_up, 0.40)
	var across := Vector3(-s * 0.22, 0.36 + 0.95 * high_up, 0.86 - 0.1 * high_up)
	var where := Vector3(s * 0.15, 0.0, 0.385).lerp(high, smoothstep(0.0, 0.28, t))
	var goes := smoothstep(0.34, 0.5, t)
	where = where.lerp(across, goes) + Vector3(0.0, 0.0, 0.22 * sin(PI * goes))
	where = where.lerp(Vector3(-s * 0.05, 0.06, 0.55), smoothstep(0.56, 0.85, t))
	pose.hold(leg, where, over(t, 0.02, 0.1, 0.78, 0.95), -0.7 * winds + 0.6 * strikes)
	pose.hold(FORE_L + 1 if s > 0.0 else FORE_L, Vector3(-s * 0.2, 0.62, 0.6), rears, 0.4)
	pose.snarl = maxf(winds, strikes)
	pose.jaw = 0.35 * winds + 0.75 * strikes
	pose.ears = maxf(winds, strikes)
	pose.tail_side = -s * 0.4 * strikes
	pose.tail_up = 0.35 * strikes


## Flat on the floor, its behind wiggling, before it leaps.
static func _crouch(pose: TigerPose, t: float) -> void:
	var low := smoothstep(0.0, 0.3, t)
	var wiggles := sin(t * 21.0) * over(t, 0.25, 0.45, 0.85, 1.0)
	pose.move = Vector3(0.0, -0.17 * low, -0.10 * low)
	pose.chest_pitch = 0.10 * low
	pose.hunch = 0.12 * low
	pose.neck = 0.30 * low
	pose.hips_yaw = 0.13 * wiggles
	pose.hips_roll = 0.12 * wiggles
	pose.tail_side = 0.35 * sin(t * 13.0) * low
	pose.ears = 0.25 * low


## In the air. part: 0 as it leaves the floor, 1 as it lands.
static func _leap(pose: TigerPose, part: float) -> void:
	var out := over(part, 0.0, 0.3, 0.5, 1.0)
	var comes := smoothstep(0.5, 1.0, part)
	pose.pitch = lerpf(-0.42, 0.30, smoothstep(0.1, 0.95, part))
	pose.hunch = -0.42 * out + 0.38 * comes
	pose.neck = -0.1 * out
	pose.tail_up = 0.5 * comes - 0.1
	for side in 2:
		var x := TigerGait.SIDES[side] * 0.15
		var fore := Vector3(x, 0.18, 0.45).lerp(Vector3(x, 0.40, 0.84), smoothstep(0.0, 0.35, part)).lerp(Vector3(x, 0.02, 0.62), comes)
		var hind := Vector3(x, 0.0, -0.62).lerp(Vector3(x, 0.24, -0.98), smoothstep(0.0, 0.3, part)).lerp(Vector3(x * 1.2, 0.16, -0.24), comes)
		pose.hold(FORE_L + side, fore, 1.0, lerpf(0.3, -0.3, comes))
		pose.hold(HIND_L + side, hind, 1.0, lerpf(0.9, 0.0, comes))
	pose.ears = 0.6


static func _land(pose: TigerPose, t: float) -> void:
	var sinks := over(t, 0.0, 0.09, 0.12, 0.42)
	pose.move = Vector3(0.0, -0.15 * sinks, 0.05 * sinks)
	pose.chest_pitch = 0.16 * sinks
	pose.hunch = 0.25 * sinks
	pose.neck = 0.1 * sinks
	pose.tail_up = 0.6 * sinks


## Over somebody who lies under its fore paws.
static func _maul(pose: TigerPose, t: float) -> void:
	var on := over(t, 0.0, 0.12, 1.5, 1.9)
	var bites := over(t, 0.15, 0.3, 1.2, 1.5)
	var tears := sin(t * 17.0) * bites
	pose.gaze = 1.0 - on
	pose.move = Vector3(0.02 * tears, 0.0, 0.04 * on)
	pose.chest_pitch = 0.10 * on
	pose.neck = 0.62 * bites
	pose.head = Vector3(0.45 * bites, 0.30 * tears, 0.18 * tears)
	pose.jaw = 0.35 + 0.3 * sin(t * 24.0) * bites if on > 0.5 else 0.3 * on
	pose.snarl = on
	pose.ears = on
	for side in 2:
		pose.hold(FORE_L + side, Vector3(TigerGait.SIDES[side] * 0.19, 0.24 + 0.03 * tears * TigerGait.SIDES[side], 0.55), over(t, 0.0, 0.1, 1.45, 1.75), 0.25)
	pose.tail_up = 0.4 * on


## Head down to what lies before it: chewing, and a pull every now and then.
static func _eat(pose: TigerPose, t: float) -> void:
	var down := smoothstep(0.0, 0.45, t)
	var pulls := maxf(sin(t * 3.1 + 1.0), 0.0)
	pulls = pulls * pulls * pulls
	pose.gaze = 1.0 - down
	pose.neck = (0.58 - 0.22 * pulls) * down
	pose.head = Vector3((0.5 - 0.35 * pulls) * down, 0.12 * sin(t * 1.7) * down, 0.22 * sin(t * 2.3) * down)
	pose.jaw = down * (0.16 + 0.16 * sin(t * 15.0)) * (1.0 - pulls)
	pose.lids = 0.35 * down
	pose.ears = 0.3 * down


static func _flinch(pose: TigerPose, t: float, s: float) -> void:
	var much := over(t, 0.0, 0.07, 0.12, 0.45)
	pose.move = Vector3(-s * 0.06, -0.06, -0.05) * much
	pose.roll = s * -0.10 * much
	pose.head = Vector3(0.1, -s * 0.3, s * 0.2) * much
	pose.lids = much
	pose.ears = much
	pose.snarl = 0.8 * much
