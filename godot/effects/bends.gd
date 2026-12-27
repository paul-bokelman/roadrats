class_name Bends
## What effects may change about one player. Every effect adds its own to the same three; Affected then applies them once.


## His own sight, on his own machine: added to the camera by EffectControls.
class View:
	var turn := Vector3.ZERO        ## radians: up, left, and rolled to the left
	var aside := 0.0                ## metres to the right
	var up := 0.0                   ## metres
	var double := 0.0               ## the second picture: how far off, of the screen's width
	var strange := 0.0              ## 0 to 1: the wrong colours, and the wrong sounds
	var hue := 0.0                  ## radians round the colour wheel
	var lids := 0.0                 ## 0 open, 1 shut

	func clear() -> void:
		turn = Vector3.ZERO
		aside = 0.0
		up = 0.0
		double = 0.0
		strange = 0.0
		hue = 0.0
		lids = 0.0


## His body, on every machine: added to his look after he has been posed.
class Body:
	var lean := Vector2.ZERO        ## radians, over his feet: to his right, forward
	var treads := 0.0               ## metres a second: his legs run at least this fast, wherever he is
	var hiccup := 0.0               ## more than 0: he has one now
	var taller := 0.0               ## a jolt: this share of his height

	func clear() -> void:
		lean = Vector2.ZERO
		treads = 0.0
		hiccup = 0.0
		taller = 0.0


## His voice, on every machine that hears it.
class Voice:
	var pitch := 1.0
	var others := 1.0               ## the pitch of everybody else, to him

	func clear() -> void:
		pitch = 1.0
		others = 1.0
