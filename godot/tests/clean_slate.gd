class_name CleanSlate
extends RefCounted
## Puts everything back as it was before a test. A test that crashes stops where it is and leaves what it built (a place,
## players, an open game): without this every test after it would trip over that.
## Make one before the test, call put_back() after it.

var _tree: SceneTree
var _runner: Node
var _before: Array[Node] = []


func _init(runner: Node) -> void:
	_runner = runner
	_tree = runner.get_tree()
	_before = _nodes()


func put_back() -> void:
	_tree.paused = false
	Engine.time_scale = 1.0
	if App.game != null:
		App.game.free()
	App.game = null
	App.place = App.MENU
	for node: Node in _nodes():
		if is_instance_valid(node) and node not in _before:
			node.free()
	if Net.state != NetSession.State.SOLO or not Net.place.is_empty():
		Net.leave()
	Net.asking = Net.HOST
	Net.kept_slots = {}
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	UiDevice.on_controller = false
	Settings.reset()
	silence()


## No sound playing, and none refused because the same one just played (the pool counts real time, tests run faster).
static func silence() -> void:
	Audio.music(&"")
	for pool: SoundPool in [Audio._flat, Audio._world]:
		pool._last_start.clear()
		for player: Node in pool.get_children():
			player.call(&"stop")


## What a test may have added: under the runner (the suite) and beside it.
func _nodes() -> Array[Node]:
	return _runner.get_children() + _tree.root.get_children()
