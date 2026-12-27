class_name BeerEffect
extends Effect
## Beer. His feet, the wheel and his eyes answer late and go too far; the horizon rolls and there are two of everything; he
## stumbles and hiccups, and his voice drags and wobbles. As drunk as can be, he passes out on his feet: he walks on with
## his eyes shut, falls over, and wakes up somewhere else.

const NEVER := Vector2(INF, 0)

var bottle_at := INF                ## when he drank the one that made him as drunk as can be; INF: he isn't

var _feet := Slack.new()
var _eyes := Slack.new()
var _eyes_to := Vector2.ZERO
var _drift := Vector2.ZERO
var _stumbled := -1                 ## the last one that is over
var _out := -1                      ## which time he is out now, on his own machine
var _out_for := 0.0
var _out_left := 0.0
var _was_out := -1
var _fell := false                  ## he lies there because of that
var _lids := 0.0
var _heard := -1                   ## the number of the last hiccup that was told


func _init() -> void:
	comes = TUNING.beer_comes
	goes = TUNING.beer_goes


# --- His own machine --------------------------------------------------------------------------------------------------------

func steer(intent: PlayerIntent, delta: float) -> void:
	var drives := player.seat != null
	var answers := TUNING.wheel_answers if drives else TUNING.answers
	var settles := TUNING.wheel_settles if drives else TUNING.settles
	var much := strength if drives else _eased()
	_feet.follow(intent.move, lerpf(answers.x, answers.y, much), lerpf(settles.x, settles.y, much), delta)
	intent.move = _feet.at.limit_length(1.0)
	_stumble(intent)
	_twitch(intent)
	_pass_out(intent, delta)


## The first bottles are felt the most; at the wheel every one is worse than the last.
func _eased() -> float:
	return pow(strength, 0.6)


func _stumble(intent: PlayerIntent) -> void:
	var one := last(&"stumble", TUNING.stumble_every)
	if strength < TUNING.stumbles_from or player.seat != null or player.down or _out >= 0:
		return
	if one.x < TUNING.stumble_seconds:
		var side := -1.0 if chance(&"side", int(one.y)) < 0.5 else 1.0
		var shove := Vector2(side, -0.35 * chance(&"ahead", int(one.y))) * TUNING.stumble_shove * sin(PI * one.x / TUNING.stumble_seconds)
		intent.move = (intent.move * 0.5 + shove).limit_length(1.0)
	elif one.x < TUNING.stumble_seconds * 2.0 and _stumbled != int(one.y):
		_stumbled = int(one.y)
		if chance(&"falls", _stumbled) < TUNING.falls_over * strength:
			player.fall(TUNING.fall_seconds)


## In the cab the wheel wanders off with him, and a hiccup goes into it.
func _twitch(intent: PlayerIntent) -> void:
	if player.seat != null:
		var turn := effects.now() * TAU / TUNING.wheel_seconds
		var wanders := (sin(turn) + 0.6 * sin(turn * 0.57 + 1.3)) / 1.6 * TUNING.wheel_wanders * strength
		intent.move.x = clampf(intent.move.x + wanders, -1.0, 1.0)
	var one := _hiccup()
	if player.seat != null and one.x < TUNING.hiccup_seconds:
		intent.move.x = clampf(intent.move.x + (0.8 if int(one.y) % 2 == 0 else -0.8) * strength, -1.0, 1.0)


## While he is out nobody is at his controls.
func _pass_out(intent: PlayerIntent, delta: float) -> void:
	var time := _time_out()
	if time >= 0 and time != _was_out and _out < 0 and not player.down:
		_out = time
		_was_out = time
		_out_for = TUNING.out_sits if player.seat != null else (TUNING.out_walks_riding if player.ride != null else TUNING.out_walks)
		_out_left = _out_for
	if _out < 0:
		return
	_out_left -= delta
	intent.spend()
	intent.run = false
	intent.crouch = false
	intent.jump_held = false
	intent.reach_held = false
	intent.move = Vector2(0.0, -TUNING.out_pace)
	if player.seat != null:
		intent.move = Vector2(0.45 if chance(&"slumps", _out) < 0.5 else -0.45, 0.0)
	if _out_left <= 0.0:
		_out = -1
		if player.seat == null:
			player.fall(TUNING.out_lies)
			_fell = true


## Which time of passing out it is now, counted from the bottle; -1: he is awake.
func _time_out() -> int:
	for i in TUNING.out_after.size():
		var ago := effects.now() - bottle_at - TUNING.out_after[i]
		if ago >= 0.0 and ago < 1.0:
			return i
	return -1


func aim(turned: Vector2, delta: float) -> Vector2:
	var before := _drift
	var time := effects.now()
	_drift = Vector2(sin(time * 0.61) + sin(time * 1.13 + 2.0), (sin(time * 0.83 + 1.0) + sin(time * 0.47)) * 0.6) * 0.5 * TUNING.aim_drifts * strength
	if _out >= 0:
		_eyes.forget()
		_eyes_to = Vector2.ZERO
		return Vector2(0.5 * sin(_out_left * 2.0 + _out), 0.35 if player.pitch > -0.4 else 0.0) * delta
	_eyes_to += turned
	_eyes.follow(_eyes_to, lerpf(TUNING.look_answers.x, TUNING.look_answers.y, _eased()), lerpf(TUNING.look_settles.x, TUNING.look_settles.y, _eased()), delta)
	var gone := _eyes.at
	_eyes_to -= gone                    # (measured from where he looks now, so the numbers stay small)
	_eyes.at = Vector2.ZERO
	return gone + _drift - before


func see(view: Bends.View, delta: float) -> void:
	var time := effects.now() * PI / TUNING.sway_seconds
	var roll := sin(time) * 0.7 + sin(time * 1.7 + 1.0) * 0.3
	view.turn += Vector3((sin(time * 1.3 + 0.5)) * TUNING.sway_pitch, 0.0, roll * TUNING.sway_roll) * strength
	view.aside += sin(time + 0.8) * TUNING.sway_aside * strength
	view.double += smoothstep(0.15, 1.0, strength) * (0.68 + 0.32 * sin(time * 1.9)) * TUNING.sees_double
	var one := _hiccup()
	if one.x < TUNING.hiccup_seconds * 1.6:
		view.turn.x += 0.05 * strength * sin(PI * one.x / (TUNING.hiccup_seconds * 1.6))
	view.lids = maxf(view.lids, _shut(delta))


func _shut(delta: float) -> float:
	_fell = _fell and player.down
	var out := _out >= 0 or _fell
	var to := 1.0 if out else 0.0
	if _out >= 0 and absf(_out_left - _out_for * 0.4) < 0.16:
		to = 1.0 - TUNING.peep
	_lids = move_toward(_lids, to, delta / (0.35 if to > _lids else (0.14 if out else 1.3)))
	return maxf(smoothstep(0.0, 1.0, _lids), smoothstep(TUNING.lids_from, 1.0, strength) * TUNING.lids_heavy * (0.5 + 0.5 * sin(effects.now() * 1.1)))


# --- Every machine ---------------------------------------------------------------------------------------------------------------

func show(body: Bends.Body) -> void:
	var time := effects.now()
	var much := TUNING.leans * strength * (0.55 if player.seat != null else 1.0)
	body.lean += Vector2(sin(time * 1.25) + 0.45 * sin(time * 2.3 + 1.0), 0.55 * sin(time * 0.9 + 0.6)) * 0.7 * much
	if _is_out():
		body.lean.y += 0.3
	var one := _hiccup()
	if one.x < TUNING.hiccup_seconds and int(one.y) != _heard:
		_heard = int(one.y)
		body.hiccup = strength
		effects.hiccuped.emit(player)


func speak(voice: Bends.Voice) -> void:
	if _is_out():
		voice.pitch *= TUNING.out_pitch
		return
	var wobble := sin(effects.now() * TAU / TUNING.wobble_seconds) * 0.75 + sin(effects.now() * TAU / TUNING.wobble_seconds * 1.6) * 0.25
	voice.pitch *= lerpf(1.0, TUNING.beer_pitch, strength) * (1.0 + TUNING.beer_wobble * wobble * strength)
	if _hiccup().x < TUNING.hiccup_seconds:
		voice.pitch *= TUNING.hiccup_pitch


## As far as every machine can tell.
func _is_out() -> bool:
	var length := TUNING.out_sits if player.seat != null else TUNING.out_walks_riding if player.ride != null else TUNING.out_walks
	for at: float in TUNING.out_after:
		var ago := effects.now() - bottle_at - at
		if ago >= 0.0 and ago < length:
			return true
	return false


func _hiccup() -> Vector2:
	return last(&"hiccup", TUNING.hiccup_every) if strength > 0.2 else NEVER
