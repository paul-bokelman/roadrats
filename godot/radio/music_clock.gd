class_name MusicClock
extends Node
## The time all music goes by: seconds since this place began, the same on every machine. The host's counts.

const TELLS_EVERY := 5.0                ## seconds
const LOST := 3.0                       ## seconds behind ours: no message is that late, so ours is wrong

var seconds := 0.0

var _since := 0.0
var _last := Time.get_ticks_usec()
var _by_frames := "--fixed-fps" in OS.get_cmdline_args()      ## films and tests: their time isn't the wall's


func _ready() -> void:
	if Net.is_host():
		Net.player_ready.connect(func(id: int) -> void: Net.tell(id, self, &"hear", [seconds]))


func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		_last = Time.get_ticks_usec()


## After a hitch Godot leaves time out, but the speakers don't: so by the clock on the wall.
func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	if not _by_frames:
		delta = (now - _last) / 1000000.0
	_last = now
	seconds += delta
	_since += delta
	if _since >= TELLS_EVERY and Net.is_host() and not Net.is_alone():
		_since = 0.0
		Net.tell_all(self, &"hear", [seconds])


## What it says is late by as long as it was on its way, so of all that came the one furthest on is right.
func hear(at: float) -> void:
	if at > seconds or at < seconds - LOST:
		seconds = at
