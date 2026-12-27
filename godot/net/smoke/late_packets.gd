class_name LatePackets
extends Node
## For smoke tests in which friends leave over a bad line. The host passes on a friend's movements (unreliable, a channel of
## their own) and the news that he left (reliable, another channel); the line may swap them. The engine then finds no sender for
## his last packet, drops it, and prints two errors. Nothing of ours has run yet at that point, so nothing of ours can prevent it.
## This says of every such error whose packet it was: tools/net_smoke.sh lets it pass only if he had left moments before.

const DROPPED := "Requested node was not found"
const MOMENTS := 1000               ## milliseconds


class Ear extends Logger:
	var api: MultiplayerAPI
	var left: Dictionary[int, int] = {}      ## who, and when we heard of it
	var heard: Array[String] = []

	func _log_error(_function: String, _file: String, _line: int, _code: String, rationale: String, _editor_notify: bool,
			_error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if not DROPPED in rationale:
			return
		var from := api.get_remote_sender_id()
		var ago := Time.get_ticks_msec() - left.get(from, -1000000) as int
		var is_his_last := left.has(from) and not from in api.get_peers() and ago <= MOMENTS
		heard.append("%s: from %d, who left %s; here are %s" % ["[late] a leaver's last packet" if is_his_last else "[lost] a packet nobody can explain",
				from, "%d ms before" % ago if left.has(from) else "never", api.get_peers()])


var _ear := Ear.new()


func _ready() -> void:
	_ear.api = multiplayer
	multiplayer.peer_disconnected.connect(func(id: int) -> void: _ear.left[id] = Time.get_ticks_msec())
	OS.add_logger(_ear)


func _exit_tree() -> void:
	OS.remove_logger(_ear)
	_say()


func _process(_delta: float) -> void:
	_say()


## (Not from inside the logger: it would hear itself.)
func _say() -> void:
	for line: String in _ear.heard:
		print(line)
	_ear.heard.clear()
