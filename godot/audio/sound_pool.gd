class_name SoundPool
extends Node
## A fixed set of players shared by all one-shot sounds, so any number of crashing boxes costs the same. When every
## player is busy the oldest sound makes way for the new one.

var _players: Array[Node] = []                     ## AudioStreamPlayer or AudioStreamPlayer3D, the oldest first
var _playing: Dictionary[Node, StringName] = {}    ## what each player last played
var _last_start: Dictionary[StringName, float] = {}
var _tuning: AudioTuning


func _init(players: Array[Node], tuning: AudioTuning) -> void:
	_players = players
	_tuning = tuning
	for player: Node in players:
		add_child(player)


## The player to use for a sound, or null if enough of the same is playing already.
func take(id: StringName) -> Node:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_start.get(id, -INF) < _tuning.same_sound_gap or playing(id) >= _tuning.same_sound_max:
		return null
	var chosen: Node = _players[0]
	for player: Node in _players:
		if not player.get(&"playing"):
			chosen = player
			break
	_players.erase(chosen)
	_players.append(chosen)
	_playing[chosen] = id
	_last_start[id] = now
	return chosen


## How many players are busy, with one sound or (without an id) with any.
func playing(id: StringName = &"") -> int:
	var count := 0
	for player: Node in _players:
		if player.get(&"playing") and (id == &"" or _playing[player] == id):
			count += 1
	return count
