extends Node
## The HUD with everything showing, to look at: tools/shot.sh /abs/out.png res://ui/hud/hud_sample.tscn


func _ready() -> void:
	var hud := %Hud as Hud
	hud.show_prompt([UiKeyLine.make("Open", &"use"), UiKeyLine.make("Grab", &"reach")])
	hud.show_held([UiKeyLine.make("Honk", &"punch"), UiKeyLine.make("Drop", &"throw"), UiKeyLine.make("Throw", &"throw", true)])
	hud.show_carried("Water can", 0)
	hud.set_power(0.6)
	hud.show_countdown(7, "Get on the truck!", true)
	hud.say("There is a sandstorm ahead")
	hud.set_member(1, "Alex")
	hud.set_member(2, "Sam")
	hud.set_member(3, "Robin")
	hud.set_talking(1, true)
