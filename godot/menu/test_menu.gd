extends TestSuite
## The start menu, the outfit and the credits.

var place: TripPlace
var menu: StartMenu
var wardrobe: Wardrobe


func _open() -> void:
	App.begin()
	App.game.next_seed = 1
	App.to_menu()
	place = App.game.here as TripPlace
	wardrobe = place.get_node(^"Wardrobe") as Wardrobe
	menu = place.get_node(^"Menu") as StartMenu
	await steps(2)


func _button(which: String) -> UiButton:
	return menu.screen.get_node("%" + which) as UiButton


func test_he_sits_on_the_truck_until_play() -> void:
	await _open()
	var me := place.players.me()
	eq(menu.crew.figures.size(), 1, "alone, one sits there")
	check(not me.look.visible and menu.camera.is_current(), "seen from outside")
	check(UiScreen.any_open(), "his buttons wait")
	_button("Play").pressed.emit()
	await seconds(menu.tuning.swings + 0.3)
	check(menu.screen == null and not UiScreen.any_open(), "the menu is gone")
	check(me.local.view.is_current() and me.look.visible, "he looks out of his own eyes")
	var now := place.truck.global_transform.affine_inverse() * me.global_position
	check(me.on_floor and now.distance_to(menu.tuning.stands[0]) < 0.4, "beside the cargo: %s" % now)
	check(place.hud.hud.visible, "and has his HUD")
	Net.player_left.emit(NetPlayer.make(2, 1, "Friend"))
	check(not is_instance_valid(menu.crew), "a friend who leaves now finds nobody sitting there, and nothing breaks")


func test_the_name_and_the_choices_are_painted_on_a_sign_in_the_world() -> void:
	await _open()
	await steps(3)
	var camera := get_viewport().get_camera_3d()
	check(not (menu.screen.get_node(^"%Logo") as Control).visible, "no name over the picture")
	var spot := menu.board.rect_of(0, camera)
	check(get_viewport().get_visible_rect().encloses(spot), "its first line is on the screen: %s" % spot)
	check(_button("Play").get_global_rect().get_center().distance_to(spot.get_center()) < 16.0, "Play lies over it, unseen")
	check(absf(menu.board.global_position.y - place.desert.height(menu.board.global_position.x, menu.board.global_position.z)) < 0.01, "it stands on the ground")
	_button("Settings").grab_focus()
	eq(menu.board.lit, 3, "the highlighter is on the line he is on")
	_button("Play").pressed.emit()
	await seconds(menu.tuning.swings + 0.3)
	check(is_instance_valid(menu.board) and menu.board.lit == -1, "the run begins: the sign stays where it stands, with nothing marked")


func test_every_place_can_be_stood_on() -> void:
	await _open()
	var me := place.players.me()
	for slot in 4:
		var feet := menu.tuning.stands[slot]
		if feet.y > 0.5:
			me.move_to(place.truck, feet, 0.0)
		else:
			me.move_to(null, place.truck.global_transform * feet, 0.0)
		await seconds(0.6)
		var now := place.truck.global_transform.affine_inverse() * me.global_position
		check(me.on_floor and now.distance_to(feet) < 0.35, "place %d: he stands at %s, wanted %s" % [slot + 1, now, feet])


func test_only_the_host_plays() -> void:
	await _open()
	Net.asking = 2
	menu.ask_begin()
	Net.asking = Net.HOST
	check(menu.screen.is_waiting(), "a friend can't start it")
	check(_button("Play").visible, "the host has a Play")
	menu.screen.wait_for("Wolfeschlegelstein")
	await steps(2)
	check(not _button("Play").visible and "Wolfeschlegelstein" in (menu.screen.get_node(^"%Waiting") as Label).text, "a friend reads whom he waits for")
	eq(FitCheck.problems(menu.screen, get_viewport().get_visible_rect()).size(), 0, "and it fits")


func test_the_outfit_shows_at_once() -> void:
	await _open()
	_button("Outfit").pressed.emit()
	await steps(2)
	var outfits := get_tree().get_nodes_in_group(UiScreen.SCREENS).back() as OutfitScreen
	check(outfits != null, "it opens")
	(outfits.get_node(^"%Hat") as UiChoice).grab_focus()
	var right := InputEventAction.new()
	right.action = &"ui_right"
	right.pressed = true
	get_viewport().push_input(right)
	eq(place.players.me().outfit.ids[WearDef.Place.HAT], &"bucket_hat", "the next hat")
	eq(menu.crew.figures[Net.HOST].outfit.ids[WearDef.Place.HAT], &"bucket_hat", "and he wears it")
	menu.crew.show_only(Net.my_id())
	var friend := NetPlayer.make(2, 1, "Friend")
	Net.players[2] = friend
	Net.player_joined.emit(friend)
	check(not menu.crew.figures[2].visible, "a friend who comes meanwhile doesn't sit behind the rows")
	outfits.close()
	await steps(2)
	check(menu.crew.figures[2].visible, "but does afterwards")
	Net.players.erase(2)
	check(menu.screen.visible, "back at the menu")


func test_no_two_have_one_colour() -> void:
	var all := Outfit.choices(WearDef.Place.COLOUR)
	eq(Wardrobe.free_colour(&"red", []), &"red", "free")
	eq(Wardrobe.free_colour(all[0].id, [all[0].id, all[1].id]), all[2].id, "the next free one")
	eq(Wardrobe.free_colour(all[-1].id, [all[-1].id]), all[0].id, "round to the first")
	await _open()
	var friend := NetPlayer.make(2, 1, "Friend")
	Net.players[2] = friend
	place.players._add(friend)
	var his := place.players.of_id[2].outfit.ids[WearDef.Place.COLOUR]
	wardrobe.choose(his)
	check(place.players.me().outfit.ids[WearDef.Place.COLOUR] != his, "a friend's colour isn't given")
	check(his in wardrobe.taken(), "and is known to be taken")
	Net.players.erase(2)


## On his own screen everybody sits nearest to the camera; he gets up where the host puts him.
func test_the_nearest_place_is_his_own() -> void:
	await _open()
	var friend := NetPlayer.make(2, 1, "Friend")
	Net.players[2] = friend
	Net.player_joined.emit(friend)
	eq(menu.crew.place_of(Net.HOST), menu.tuning.place(0), "mine")
	eq(menu.crew.place_of(2), menu.tuning.place(1), "a friend's")
	Net.players.erase(2)


func test_friends_come_in_where_he_is() -> void:
	await _open()
	Net.host(false, 47613)
	check(Net.is_online() and App.game.here == place and menu.screen.is_waiting(), "the same place, the same menu")
	Net.leave()


func test_drive_again_has_no_menu() -> void:
	await _open()
	App.drive_again()
	check(App.game.here != place and App.game.here.get_node_or_null(^"Menu") == null, "straight off")


func test_a_colour_that_is_taken_is_stepped_over() -> void:
	var row := (load("res://ui/kit/ui_swatches.tscn") as PackedScene).instantiate() as UiSwatches
	add_child(row)
	row.colours = PackedColorArray([Color.RED, Color.GREEN, Color.BLUE])
	row.taken = PackedInt32Array([1])
	row.value = 0
	row._step(1)
	eq(row.value, 2, "over the second")
	row._step(1)
	eq(row.value, 0, "round to the first")
	row.queue_free()


func test_the_outfit_is_kept() -> void:
	await _open()
	eq(wardrobe.folder, "", "tests never touch the player's file")
	var folder := OS.get_cache_dir().path_join("roadrats_test_outfit")
	DirAccess.make_dir_recursive_absolute(folder)
	wardrobe.folder = folder
	wardrobe.choose(&"polo")
	wardrobe.choose(&"sunglasses")
	eq(wardrobe._read().packed(), wardrobe.wanted.packed(), "read back")
	Save.new(folder).write(Wardrobe.FILE, Wardrobe.VERSION, {"wears": ["nonsense", 7, {}]})
	eq(wardrobe._read().packed(), Outfit.for_slot(0).packed(), "nonsense is ignored")
	Save.new(folder).erase(Wardrobe.FILE)
	DirAccess.remove_absolute(folder)


## The licences ask for it: whoever adds a track adds its line.
func test_the_credits_name_everybody_they_must() -> void:
	var list := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../audio/CREDITS.md"))
	var shown := "\n".join(CreditsScreen.MUSIC)
	var line := RegEx.create_from_string("(?m)^- \"(.+?)\", (.+?)\\. (CC BY [^.]+\\.\\d(?: \\w\\w)?)\\.")
	var found := line.search_all(list)
	check(found.size() > 10, "there are some: %d" % found.size())
	for each: RegExMatch in found:
		for part in [1, 2, 3]:
			check(each.get_string(part) in shown, "%s: %s" % [each.get_string(1), each.get_string(part)])


func test_the_end_shows_the_score_and_the_crew() -> void:
	await _open()
	for how in 3:
		var ending := RunEnding.delivered(place.run, RunTuning.standard()) if how > 0 \
				else RunEnding.failed(place.run, RunEnding.Loss.STATUE_LOST, RunTuning.standard())
		var end := RunEnd.new()
		place.add_child(end)
		if how == 2:
			place.run.die("0")
		end.begin(place, ending)
		await steps(3)
		check(end.photo != null, "a photo of them, whatever became of the cargo")
		var choices := end.results.get_node(^"%Menu") as UiMenu
		check(choices.button(&"again") != null and choices.button(&"leave") != null, "the host can go on or leave")
		eq(end.results.get_node(^"%Lines").get_child_count(), (ending.lines.size() - (0 if how > 0 else 1)) * 3, "every line; what was lost is the title")
		if end.photo != null:
			eq(end.photo.figures.size(), 1, "who is here is in it")
			eq(end.photo.figures[0].floating, how == 2, "dead, he floats")
			end.photo.queue_free()
		end.queue_free()
		await steps(2)


func test_a_friend_waits_for_the_host_by_name() -> void:
	await _open()
	var results := (load("res://ui/screens/results_screen.tscn") as PackedScene).instantiate() as ResultsScreen
	add_child(results)
	results.show_ending(RunEnding.delivered(place.run, RunTuning.standard()), false, "Wolfeschlegelstein")
	await steps(2)
	eq((results.get_node(^"%Menu") as UiMenu).button(&"again"), null, "he can't start it")
	check((results.get_node(^"%Waiting") as Label).text.begins_with("Wolfeschlegelstein"), "he is told who can")
	eq(FitCheck.problems(results, get_viewport().get_visible_rect(), "Wolfeschlegelstein").size(), 0, "all of it fits")
	results.queue_free()
