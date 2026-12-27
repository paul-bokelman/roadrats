extends TestSuite
## Steam itself can't be tested without two accounts. This checks that the plug-in loads and still has everything
## SteamTransport calls by name, with as many arguments as it passes.

const SOURCE := "res://net/transport/steam_transport.gd"


func test_everything_we_call_exists_in_the_plugin() -> void:
	if not SteamTransport.available():
		return                                          # a computer the plug-in has no library for
	var code := FileAccess.get_file_as_string(SOURCE)
	var calls := RegEx.create_from_string("(_steam|steam|peer|_peer)\\.call\\(\"(\\w+)\"")
	var found := calls.search_all(code)
	check(found.size() > 20, "calls found: %d" % found.size())
	for call_found: RegExMatch in found:
		var type := "Steam" if "steam" in call_found.get_string(1) else "SteamMultiplayerPeer"
		var method := call_found.get_string(2)
		check(ClassDB.class_has_method(type, method), "%s.%s doesn't exist" % [type, method])
		if ClassDB.class_has_method(type, method):
			eq(_arguments(code, call_found.get_end()), _expected(type, method), "arguments of %s" % method)
	var signals := RegEx.create_from_string("_steam\\.connect\\(\"(\\w+)\", (\\w+)")
	for connection: RegExMatch in signals.search_all(code):
		check(ClassDB.class_has_signal("Steam", connection.get_string(1)), "no signal %s" % connection.get_string(1))
		var handler := RegEx.create_from_string("func %s\\(([^)]*)\\)" % connection.get_string(2)).search(code)
		eq(handler.get_string(1).split(",").size(),
			(ClassDB.class_get_signal("Steam", connection.get_string(1)).args as Array).size(), "arguments of %s" % connection.get_string(1))


func test_the_numbers_we_use_are_steams() -> void:
	if not SteamTransport.available():
		return
	var ours: Dictionary[String, int] = {
		"STEAM_API_INIT_RESULT_OK": SteamTransport.INIT_OK,
		"RESULT_OK": SteamTransport.RESULT_OK,
		"LOBBY_TYPE_FRIENDS_ONLY": SteamTransport.LOBBY_FRIENDS_ONLY,
		"FRIEND_FLAG_IMMEDIATE": SteamTransport.FRIENDS,
		"PERSONA_STATE_OFFLINE": SteamTransport.OFFLINE,
		"CHAT_ROOM_ENTER_RESPONSE_SUCCESS": SteamTransport.ENTERED,
		"CHAT_ROOM_ENTER_RESPONSE_DOESNT_EXIST": SteamTransport.LOBBY_GONE,
		"CHAT_ROOM_ENTER_RESPONSE_FULL": SteamTransport.LOBBY_FULL,
	}
	for constant: String in ours:
		check(ClassDB.class_has_integer_constant("Steam", constant), "no constant %s" % constant)
		eq(ClassDB.class_get_integer_constant("Steam", constant), ours[constant], constant)


func _expected(type: String, method: String) -> int:
	for info: Dictionary in ClassDB.class_get_method_list(type):
		if info.name == method:
			return (info.args as Array).size()
	return -1


## Counts what is passed after the method's name, up to the call's closing bracket.
func _arguments(code: String, from: int) -> int:
	var depth := 0
	var count := 0
	for i in range(from, code.length()):
		match code[i]:
			"(":
				depth += 1
			")":
				if depth == 0:
					return count
				depth -= 1
			",":
				count += 1 if depth == 0 else 0
	return -1
