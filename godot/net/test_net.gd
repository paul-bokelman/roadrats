extends TestSuite

var _order: Array[String] = []


func test_a_different_build_is_refused_in_words() -> void:
	var host_build := NetBuild.new()
	host_build.commit = "aaaaaaaaaa"
	var guest := NetBuild.from_wire(host_build.to_wire())
	eq(host_build.refusal(guest), "", "the same build")
	guest.commit = "bbbbbbbbbb"
	check("aaaaaaa" in host_build.refusal(guest) and "bbbbbbb" in host_build.refusal(guest), "names both versions")
	guest.commit = host_build.commit
	guest.changes = "1234"
	check("local changes" in host_build.refusal(guest), "uncommitted changes")
	guest.changes = ""
	guest.protocol = 0
	check(not host_build.refusal(guest).is_empty(), "another protocol")
	check(not host_build.refusal(NetBuild.from_wire({})).is_empty(), "no build at all")


func test_this_build_knows_its_commit() -> void:
	eq(NetBuild.current().commit.length(), 40, "letters in the commit")


func test_addresses() -> void:
	eq(EnetTransport.split_address("100.64.0.2", 5), ["100.64.0.2", 5], "usual port")
	eq(EnetTransport.split_address(" 10.0.0.1:77 ", 5), ["10.0.0.1", 77], "own port")
	eq(EnetTransport.split_address("fd7a::1", 5), ["fd7a::1", 5], "IPv6")
	eq(EnetTransport.split_address("[fd7a::1]:77", 5), ["fd7a::1", 77], "IPv6 with a port")


func test_the_addresses_a_friend_can_type() -> void:
	eq(EnetTransport.near_addresses(["127.0.0.1", "fe80::1", "192.168.1.20", "169.254.3.3", "100.64.0.2", "100.12.0.1"]),
			PackedStringArray(["100.64.0.2", "192.168.1.20"]), "Tailscale first, and nothing of no use")


func test_command_line() -> void:
	var launch := NetLaunch.read(["--host=7000", "--name=Alex"], [])
	check(launch.hosts and launch.port == 7000 and launch.name == "Alex" and not launch.steam, "host")
	eq(NetLaunch.read(["--join=1.2.3.4:5"], []).target, "1.2.3.4:5", "join")
	var invite := NetLaunch.read([], ["+connect_lobby", "109775"])
	check(invite.target == "steam:109775" and invite.steam, "a Steam invite")


func test_slots_and_names() -> void:
	eq(NetPlayer.free_slot([0, 2], 4), 1, "the lowest free one")
	eq(NetPlayer.free_slot([0, 1, 2, 3], 4), NetPlayer.NOWHERE, "full")
	eq(NetPlayer.clean_name(" \n ", 16), "Player", "an empty name")
	eq(NetPlayer.clean_name("abcdefgh", 4), "abcd", "a long one")


func test_a_slot_is_kept_for_who_had_it() -> void:
	var kept: Dictionary[String, int] = {"name:Ann": 0, "name:Bob": 1, "name:Cy": 2}
	eq(NetPlayer.pick_slot("name:Cy", [0], kept, 4), 2, "his own again")
	eq(NetPlayer.pick_slot("name:Dan", [0], kept, 4), 3, "a stranger sits where nobody did")
	eq(NetPlayer.pick_slot("name:Eve", [0, 3], kept, 4), 1, "or in an absent friend's when there is no other")
	eq(NetPlayer.pick_slot("name:Bob", [0, 1, 3], kept, 4), 2, "whose own is taken takes another")
	eq(NetPlayer.pick_slot("name:Eve", [0, 1, 2, 3], kept, 4), NetPlayer.NOWHERE, "full")


func test_two_players_with_one_name_are_two_people() -> void:
	eq(NetPlayer.own_key("name:Bob", ["name:Ann"]), "name:Bob", "the only one")
	eq(NetPlayer.own_key("name:Bob", ["name:Bob", "name:Bob#2"]), "name:Bob#3", "the third")
	eq(Net.me().key, "name:" + Net.my_name, "without Steam it is the name")


func test_solo_is_a_host_with_nobody_else() -> void:
	check(Net.is_host() and not Net.is_online(), "host, offline")
	eq(Net.me().slot, 0, "slot")
	Net.ask_host(self, &"ask_mark", ["asked"])
	Net.tell_all(self, &"mark", ["told"])
	Net.tell(Net.HOST, self, &"mark", ["told one"])
	eq(_order, ["asked by 1", "told", "told one"] as Array[String], "all run here, in order")


func test_what_an_ask_asks_for_is_still_the_same_players() -> void:
	Net.asking = 77
	Net.ask_host(self, &"ask_twice")
	eq(Net.asking, 77, "and afterwards it is as before")
	Net.asking = Net.HOST
	Net.ask_host(self, &"ask_twice")
	eq(_order, ["twice by 77", "twice by 1"] as Array[String], "who asked")


func test_nodes_travel_inside_arrays() -> void:
	var numbers: Array[int] = [1, 2]
	var args := [self, "a", [2, [self, null]], numbers]
	var packed := Net._pack(args)
	eq(packed, [get_path(), "a", [2, [get_path(), null]], numbers], "as paths")
	eq(Net._unpack(packed), args, "and back")
	check((packed[3] as Array).is_typed(), "a typed array of plain values keeps its type")


func test_solo_changes_place_at_once() -> void:
	var requested := func(place: StringName, data: Dictionary) -> void:
		mark("load %s %s" % [place, data.seed])
		Net.place_ready()
	var started := func(place: StringName) -> void: mark("start %s" % place)
	Net.place_requested.connect(requested)
	Net.place_started.connect(started)
	Net.go_to(&"stop", {"seed": 7}, true)
	eq(_order, ["load stop 7", "start stop"] as Array[String], "order")
	Net.place_requested.disconnect(requested)
	Net.place_started.disconnect(started)
	Net.leave()


func ask_mark(text: String) -> void:
	mark("%s by %d" % [text, Net.asking])


func ask_twice() -> void:
	Net.ask_host(self, &"ask_mark", ["twice"])


func mark(text: String) -> void:
	_order.append(text)
