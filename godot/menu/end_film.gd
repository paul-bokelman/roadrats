extends Node
## The end of a run to look at: the results and the group photo, with friends who aren't there.
##   tools/film.sh /abs/out.mp4 res://menu/end_film.tscn --seconds=8 [--crew=4] [--down=2] [--dead=3] [--escaped] [--lost=truck|tiger]
## --escaped: the tiger got out. --lost: nothing was delivered.

const NAMES: Array[String] = ["You", "Bartholomew the Third", "Sam", "Mo"]


func _ready() -> void:
	var args: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	App.begin()
	App.game.next_seed = args.get("seed", "1").to_int()
	App.play_solo()
	if App.game.here == null:
		await Net.place_started
	var place := App.game.here as TripPlace
	for slot in range(1, args.get("crew", "4").to_int()):
		var friend := NetPlayer.make(slot + 1, slot, NAMES[slot])
		Net.players[friend.id] = friend
		place.players._add(friend)
		place.run.join(TripPlace.who_is(friend))
	place.link.set_physics_process(false)          # (the rules don't see it arrive: this film ends the run itself)
	place.put_rig(place.run.route.buyer().metres - 6.0)
	place.desert.prepare(place.stops[-1].global_position)
	if args.has("escaped"):
		place.tiger.change_cage(false)
	if args.has("down"):
		place.run.knock_down(args["down"], 60.0)
	if args.has("dead"):
		place.run.die(args["dead"])
	for i in 60:
		await get_tree().physics_frame
	place.run.stage = Run.Stage.STOP              # (as after 12 minutes on the road)
	place.run.truck.metres = place.run.route.buyer().metres - 700.0
	place.run.now = place.run.set_off_at + 754.0
	if args.get("lost", "") == "tiger":
		place.cargo.put_at(place.way.spot(place.run.route.buyer().metres - 400.0))
	var end := RunEnd.new()
	place.add_child(end)
	var how := RunEnding.failed(place.run, RunEnding.Loss.TIGER_LEFT if args["lost"] == "tiger" else RunEnding.Loss.TRUCK_IN_RAVINE, RunTuning.standard()) if args.has("lost") \
			else RunEnding.delivered(place.run, RunTuning.standard())
	end.begin(place, how)
