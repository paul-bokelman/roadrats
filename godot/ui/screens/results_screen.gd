class_name ResultsScreen
extends UiScreen
## How the run ended, as the buyer's receipt: what he found and what he paid for each, line by line, the sum, what that
## makes of you, and PAID banged across it in red. After a run that failed there is no money on it, and the stamp says
## NO SALE. The group photo lands beside it.

signal line_came(last: bool)          ## one more is there to read; last: the sum, or how it was lost
signal again
signal leave

const PAID := "PAID"
const NO_SALE := "NO SALE"
const FIRST := 0.5                    ## seconds until the first line
const EVERY := 0.32
const STAMPED := 0.45                 ## after the sum

var _rows: Array[Array] = []

@onready var _lines: Node = %Lines
@onready var _menu: UiMenu = %Menu


## decides: he can start the next one. The others wait for him, by name.
func show_ending(ending: RunEnding, decides: bool, host_name := "") -> void:
	var delivered := ending.is_delivered()
	(%Title as Label).text = title_of(ending)
	for line: RunEnding.Line in ending.lines.slice(0 if delivered else 1):      # (the title says what was lost)
		var paid := _amount(line)
		_rows.append([_say(line.label + "  ", &"QuietText"), _say(line.value, &"", true),
				_say(UiText.money(paid) if paid != 0 else "", &"")])
	if delivered:
		_rows.append([%Rule as Control, %Sum as Control, %Rank as Control])
	(%Rule as Control).visible = delivered
	(%Sum as Control).visible = delivered
	(%Rank as Label).visible = delivered
	(%Rank as Label).text = ending.rank
	(%Stamp as Label).text = PAID if delivered else NO_SALE
	(%Total as Label).text = UiText.money(ending.total)
	if decides:
		_menu.items = {&"again": "Drive again", &"leave": "Leave"}
	(%Waiting as Label).visible = not decides
	(%Waiting as Label).text = "%s starts the next one." % host_name
	_menu.chosen.connect(func(id: StringName) -> void: (again if id == &"again" else leave).emit())
	_tell_lines()


## What happened, in a few words: the photo says it too when there is no rank.
static func title_of(ending: RunEnding) -> String:
	match ending.loss:
		RunEnding.Loss.NONE: return "Delivered"
		RunEnding.Loss.STATUE_LOST: return "Lost the statue"
		RunEnding.Loss.NIGHT: return "Too late"
	return "Lost the truck"


func arriving() -> Array[Control]:
	return super().filter(func(part: Control) -> bool: return part not in [%Sum, %Rule, %Rank])


## What the buyer paid for it. (The rules call it an amount; before the statue they were points.)
static func _amount(line: RunEnding.Line) -> int:
	var paid: Variant = line.get(&"amount")
	return (paid if paid != null else line.get(&"points")) as int


func _tell_lines() -> void:
	for row: Array in _rows:
		UiLively.hold_back(Array(row, TYPE_OBJECT, &"Control", null))
	UiLively.hold_back([%Stamp as Control])
	await get_tree().create_timer(FIRST, true, true).timeout
	for i in _rows.size():
		UiLively.arrive(Array(_rows[i], TYPE_OBJECT, &"Control", null))
		Audio.play(&"ui_tick")
		line_came.emit(i == _rows.size() - 1)
		await get_tree().create_timer(EVERY, true, true).timeout
	await get_tree().create_timer(STAMPED, true, true).timeout
	UiLively.stamp(%Stamp as Control)
	Audio.play(&"ui_select")


func _say(words: String, kind: StringName, takes_room := false) -> Label:
	var label := Label.new()
	label.text = words
	label.theme_type_variation = kind
	if takes_room:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if kind.is_empty() else HORIZONTAL_ALIGNMENT_LEFT
	_lines.add_child(label)
	return label
