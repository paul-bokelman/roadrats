extends TestSuite
## The bare flow: into the first place, out again, and what the App calls do.


func test_every_place_can_be_built() -> void:
	App.begin()
	for id: StringName in Game.PLACES:
		App.game.go(id)
		eq(App.place, id, "where the game is")
		check(App.game.here != null and App.game.here.is_inside_tree(), "%s is built" % id)
		check(Net.is_place_ready(), "%s is ready" % id)


func test_a_new_place_takes_the_old_ones_room() -> void:
	App.begin()
	App.play_solo()
	var old := App.game.here
	App.play_solo()
	await get_tree().process_frame
	check(not is_instance_valid(old), "the old one is gone")
	eq(String(App.game.here.name), "Place", "the new one has its name: the network finds things by path")


func test_failing_to_join_leaves_him_alone_in_the_first_place() -> void:
	App.begin()
	App.play_solo()
	Net.state = NetSession.State.CONNECTING
	Net._fail("No answer.")
	eq(App.place, Game.FIRST, "where he is")
	check(Net.is_host() and not Net.is_online(), "alone")


func test_without_a_game_the_calls_do_nothing() -> void:
	App.play_solo()
	App.to_menu()
	eq(App.place, App.MENU, "nothing started")
