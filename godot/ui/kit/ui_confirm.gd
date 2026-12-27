class_name UiConfirm
extends UiScreen
## "Are you sure?" The question is a few words, in big letters; what it costs goes in `more`. The highlight starts on the safe answer. Open it with `UiConfirm.ask(...)`.

signal confirmed

const SCENE := "res://ui/kit/ui_confirm.tscn"

@onready var _menu: UiMenu = %Menu


## Asks on top of a screen; `yes` runs if the player agrees. more: what it will cost him, if that isn't plain.
static func ask(over: UiScreen, question: String, yes_text: String, yes: Callable, more := "") -> UiConfirm:
	var asked := over.push(load(SCENE) as PackedScene) as UiConfirm
	(asked.get_node(^"%Title") as Label).text = question
	(asked.get_node(^"%Title") as Label).show()
	(asked.get_node(^"%More") as Label).text = more
	(asked.get_node(^"%More") as Label).visible = more != ""
	asked._menu.items = {&"no": "Cancel", &"yes": yes_text}
	asked.confirmed.connect(yes)
	return asked


func _ready() -> void:
	super()
	_menu.chosen.connect(_answered)


func _answered(id: StringName) -> void:
	close()
	if id == &"yes":
		confirmed.emit()
