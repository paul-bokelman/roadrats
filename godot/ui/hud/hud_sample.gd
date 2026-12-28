class_name HudSample
extends Node
## The HUD with everything showing, to look at: tools/shot.sh /abs/out.png res://ui/hud/hud_sample.tscn [--ground=sand|sky|night]


func _ready() -> void:
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--ground="):
			RenderingServer.set_default_clear_color(UiLook.GROUNDS[option.trim_prefix("--ground=")])
	fill(%Hud as Hud)


static func fill(hud: Hud) -> void:
	hud.show_prompt([UiKeyLine.make("Hold on", &"use"), UiKeyLine.make("Shove", &"punch")])
	hud.name_thing(null, "Gas can", 0)
	hud.show_held([UiKeyLine.make("Pour", &"punch"), UiKeyLine.make("Drop", &"throw"), UiKeyLine.make("Throw", &"throw", true)])
	hud.show_carried("Plank", 0)
	hud.set_power(0.6)
	hud.show_countdown(7, "Get on the truck!", true)
	hud.say("The statue is working loose", INF)
	hud.set_member(1, "Alex")
	hud.set_member(2, "Sam")
	hud.set_member(3, "Robin", "Left behind")
	hud.show_trip(0.62, 0.8, true, 185, "Mostly Fixed", 1240.0)
	hud.set_talking(1, true)
