class_name RarePieces
extends Node
## Now and then, after a long quiet, a guitar from nowhere: at most `rare_most` in a run, and one more that is kept for the
## sunset. The host waits for the right moment; everybody hears the same piece at once. The rules are in docs/MUSIC.md;
## whoever knows the run says what it is like now (moment) and tells of hero sounds.

class Moment:
	var speed := 0.0                    ## of the truck, metres a second
	var day := 0.0                      ## Run.day(): 0 midday, 0.6 golden hour, 0.8 sunset, 1 night
	var evening: float:                 ## (the old name of it, until TripMusic says `day`)
		set(value): day = value
		get: return day
	var to_place := INF                 ## metres to the nearest place
	var other_music := false            ## a radio or a jukebox plays
	var crisis := false
	var voices := false                 ## somebody speaks


var moment := Moment.new()
var played: Array[int] = []             ## in this run
var chance: Callable = randf            ## (tests)

var _tuning := RadioTuning.standard()
var _pieces := Audio.tracks(&"rare")
var _air := MusicAir.new()
var _wait := 0.0
var _quiet := 0.0                       ## seconds without any music
var _calm := 0.0                        ## seconds of calm driving
var _unspoken := 0.0
var _since_hero := INF
var _until_asked := 0.0
var _left := 0.0                        ## seconds of the one that plays; 0: none
var _now := -1
var _sunset := _tuning.sunset_piece - 1 ## which of the pieces is kept for the sunset


func _ready() -> void:
	add_child(_air)
	_wait = _draw_wait()
	if Net.is_host():
		Net.player_ready.connect(_tell_newcomer)


func is_playing() -> bool:
	return _left > 0.0


## A hero sound begins.
func make_way() -> void:
	_since_hero = 0.0
	_stop()


func _physics_process(delta: float) -> void:
	if Net.is_host():
		step(delta)


## Host. Time passes.
func step(delta: float) -> void:
	_since_hero += delta
	_until_asked -= delta
	_unspoken = 0.0 if moment.voices else _unspoken + delta
	_calm = _calm + delta if moment.speed > _tuning.rare_speed and not moment.crisis else 0.0
	if is_playing():
		_left -= delta
		if _left <= 0.0:
			_begin_waiting()
		elif moment.crisis or moment.other_music:
			_stop()
		return
	if moment.other_music or moment.crisis:
		_begin_waiting()
	_quiet += delta
	if _is_sunset():
		_start(_sunset)
	elif _quiet >= _wait and _until_asked <= 0.0 and _may():
		_until_asked = _tuning.rare_asks
		if (chance.call() as float) < _tuning.rare_chance * (2.0 if moment.day > _tuning.rare_likes else 1.0):
			_start()


## A moment for one of the ordinary pieces.
func _may() -> bool:
	var had := played.size() - (1 if _sunset in played else 0)
	return had < _tuning.rare_most and _calm >= _tuning.rare_calm and _unspoken >= _tuning.rare_no_voice \
			and _since_hero >= _tuning.rare_hero and moment.to_place >= _tuning.rare_place \
			and moment.day >= _tuning.rare_not_before and moment.day < _tuning.rare_not_after


## The sun is going: its piece comes wherever the truck is and whoever talks, once. Only a crisis, a radio or a hero sound
## keeps it away, and then it waits for as long as the sun is still there.
func _is_sunset() -> bool:
	return _sunset not in played and _sunset >= 0 and _sunset < _pieces.size() and _since_hero >= _tuning.rare_hero \
			and not moment.crisis and not moment.other_music \
			and moment.day >= _tuning.sunset_day.x and moment.day <= _tuning.sunset_day.y


## which: the piece; none given: any of the ordinary ones that hasn't played in this run.
func _start(which := -1) -> void:
	if which < 0:
		var left: Array[int] = []
		for i in _pieces.size():
			if i not in played and i != _sunset:
				left.append(i)
		which = left[mini(int((chance.call() as float) * left.size()), left.size() - 1)]
	_now = which
	played.append(_now)
	_left = _pieces[_now].get_length()
	Net.tell_all(self, &"begin", [_now, 0.0])


func _stop() -> void:
	if is_playing():
		_begin_waiting()
		Net.tell_all(self, &"leave")


func _begin_waiting() -> void:
	_left = 0.0
	_quiet = 0.0
	_wait = _draw_wait()


func _draw_wait() -> float:
	return randf_range(_tuning.rare_waits.x, _tuning.rare_waits.y)


func _tell_newcomer(id: int) -> void:
	if is_playing():
		Net.tell(id, self, &"begin", [_now, _pieces[_now].get_length() - _left])


# --- On every machine ------------------------------------------------------------------------------------------------------------

func begin(which: int, from: float) -> void:
	_air.play(_pieces[which], _tuning.rare_level, _tuning.rare_in, _tuning.rare_out, from)


func leave() -> void:
	_air.leave(_tuning.rare_flees)
