class_name SoundPool
extends Node
## A fixed set of players shared by all one-shot sounds, so any number of crashing boxes costs the same. When every player
## is busy, the oldest of the least important makes way; if nothing is less or as important, the new one isn't heard.

var now := 0.0                                     ## seconds of game time (Audio counts them)

var _players: Array[Node] = []                     ## AudioStreamPlayer or AudioStreamPlayer3D, the oldest first
var _playing: Dictionary[Node, StringName] = {}    ## what each player last played
var _priority: Dictionary[Node, int] = {}
var _last_start: Dictionary[StringName, float] = {}


func _init(players: Array[Node]) -> void:
	_players = players
	for player: Node in players:
		add_child(player)


## The player to use for a sound, or null if enough of the same is playing already or all that plays matters more.
func take(id: StringName, priority := 1, most := 3, gap := 0.035) -> Node:
	if now - _last_start.get(id, -INF) < gap or playing(id) >= most:
		return null
	var chosen: Node = null
	for player: Node in _players:
		if not player.get(&"playing"):
			chosen = player
			break
		if _priority[player] <= priority and (chosen == null or _priority[player] < _priority[chosen]):
			chosen = player
	if chosen == null:
		return null
	_players.erase(chosen)
	_players.append(chosen)
	_playing[chosen] = id
	_priority[chosen] = priority
	_last_start[id] = now
	return chosen


## How many players are busy, with one sound or (without an id) with any.
func playing(id: StringName = &"") -> int:
	var count := 0
	for player: Node in _players:
		if player.get(&"playing") and (id == &"" or _playing[player] == id):
			count += 1
	return count
