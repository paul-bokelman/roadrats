class_name MusicClock
extends Node
## The time all music goes by: seconds since this place began, the same on every machine. The host's counts.

const TELLS_EVERY := 20.0               ## seconds
const LETS_BE := 0.15                   ## seconds off that nobody hears

var seconds := 0.0

var _since := 0.0


func _ready() -> void:
	if Net.is_host():
		Net.player_ready.connect(func(id: int) -> void: Net.tell(id, self, &"hear", [seconds]))


func _physics_process(delta: float) -> void:
	seconds += delta
	_since += delta
	if _since >= TELLS_EVERY and Net.is_host() and not Net.is_alone():
		_since = 0.0
		Net.tell_all(self, &"hear", [seconds])


func hear(at: float) -> void:
	if absf(at - seconds) > LETS_BE:
		seconds = at
