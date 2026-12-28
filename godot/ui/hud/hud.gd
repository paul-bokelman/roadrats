class_name Hud
extends CanvasLayer
## What the player sees while playing. It knows no game rules: the game calls these and it shows them.

@onready var _prompt: HudPrompt = %Prompt
@onready var _crosshair: UiCrosshair = %Crosshair
@onready var _carry: HudCarry = %Carry
@onready var _crew: HudCrew = %Crew
@onready var _notice: UiNotice = %Notice
@onready var _countdown: HudCountdown = %Countdown
@onready var _trip: HudTrip = %Trip
@onready var _title: HudTitle = %Title

const TEACHES := 3                    ## tapes that teach, in one sitting
const TEACH_TIME := 6.0

static var _taught: Dictionary[StringName, bool] = {}       ## what this player has been told since he started the game

var _aim := UiCrosshair.Aim.DOT


func _ready() -> void:
	UiDevice.watch(get_tree())            # (a controller is noticed before the first key is drawn)


## What the buttons do to what he looks at: "E Open", a line each.
func show_prompt(lines: Array[UiKeyLine]) -> void:
	_prompt.show_lines(lines)
	_show_aim()


## What they do with what he holds ("Drop", "Throw"), in the corner above its name. None: nothing.
func show_held(lines: Array[UiKeyLine]) -> void:
	_carry.show_lines(lines)


## The prompt stands beside this thing, with its name and what it is worth. Null: under the middle again.
func name_thing(thing: Node3D, what := "", worth := 0) -> void:
	_prompt.name_thing(thing, what, worth)


func hide_prompt() -> void:
	_prompt.hide()
	_show_aim()


## What his hands could do with what is in front of him, said by the crosshair's shape instead of in words: HAND, a rail or
## a friend is in reach; GRIP, he holds on. DOT: nothing of the kind, and then it is a ring whenever there is a prompt.
func set_aim(how: UiCrosshair.Aim) -> void:
	_aim = how
	_show_aim()


func _show_aim() -> void:
	var ring := UiCrosshair.Aim.RING if _prompt.visible else UiCrosshair.Aim.DOT
	_crosshair.aim = _aim if _aim != UiCrosshair.Aim.DOT else ring


## How far he has wound up for a throw or a punch, 0..1. 0: only the crosshair shows.
func set_power(much: float) -> void:
	_crosshair.value = much


func show_carried(what: String, worth: int) -> void:
	_carry.show_item(what, worth)


func hide_carried() -> void:
	_carry.show_item("", 0)


## One line at the top that goes away by itself: "There is a sandstorm ahead".
func say(message: String, time := UiLook.NOTICE_TIME) -> void:
	_notice.say(message, time)


## Teaching, by the world and once: a tape at the moment it matters ("get in" with its key as he first comes to the truck).
## Each `id` is said once since the game was started, and no more than TEACHES of them altogether. True: it was said.
func teach(id: StringName, words: String, key := &"") -> bool:
	if _taught.has(id) or _taught.size() >= TEACHES:
		return false
	_taught[id] = true
	_notice.say(words, TEACH_TIME, key)
	return true


## The one big moment of a run ("Dead Horse Valley", "Night has fallen"): a few words lettered across the sky a letter at a
## time, a smaller line under them; they go by themselves, and the game goes on meanwhile.
func show_title(words: String, under := "") -> void:
	_title.show_words(words, under)


## Big seconds at the top, until told otherwise. words: what happens then. urgent: he has to do something about it.
func show_countdown(seconds: int, words: String, urgent := false) -> void:
	_countdown.show_left(seconds, words, urgent)


func hide_countdown() -> void:
	_countdown.hide()


## The corner with the trip, until told otherwise. gas and heat: 0 to 1. steams: the heat is too much. next: where to; metres:
## how far, less than 0: not said.
func show_trip(gas: float, heat: float, steams: bool, cash: int, next: String, metres: float) -> void:
	_trip.show_trip(gas, heat, steams, cash, next, metres)


## Adds or updates a crew member. Leave the player themselves out: an empty list shows nothing.
## state: what is wrong with him ("Down"); empty: nothing.
func set_member(id: int, member_name: String, state := "") -> void:
	_crew.set_member(id, member_name, state)


func remove_member(id: int) -> void:
	_crew.remove_member(id)


func set_talking(id: int, talking: bool) -> void:
	_crew.set_talking(id, talking)
