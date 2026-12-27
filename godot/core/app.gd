extends Node
## Autoload `App`: where the game is. A contract, not a place for work: it passes requests on to Game (game/game.gd), which
## boot starts. A scene started on its own has no Game, and then these do nothing. Owner: game flow.

const MENU := &"menu"

var place := MENU                         ## MENU, or the id of a place (Game.PLACES)
var game: Game                            ## null until begin()
var run: Run                              ## the run that is on, the same on every machine; null: none. Read it, listen to it


func begin() -> void:
	game = Game.new()
	game.name = "Game"
	add_child(game)
	game.setup()


## Alone, in the first place.
func play_solo() -> void:
	if game != null:
		game.play_solo()


## target: an address ("100.64.0.2", "192.168.1.20:7777") or a Steam lobby.
func join(target: String) -> void:
	if game != null:
		game.join(target)


## menu: friends can come in, where he is. Alone until then.
func open_to_friends() -> void:
	if game != null:
		game.open_to_friends()


## The host takes everybody back to the start, for another run.
func drive_again() -> void:
	if game != null:
		game.drive_again()


## Leaves whatever is going on.
func to_menu() -> void:
	if game != null:
		game.to_menu()
