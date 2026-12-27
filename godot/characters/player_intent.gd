class_name PlayerIntent
extends RefCounted
## What the person at the controls wants this step. Buttons are true only on the step they are pressed, unless "held".

var move := Vector2.ZERO            ## right, back
var look := Vector2.ZERO            ## radians: to the right, down (scripts; a person's comes with every picture: PlayerInput.take_look)
var run := false                    ## held
var crouch := false                 ## held
var jump := false
var jump_held := false              ## in the cab: the handbrake
var use := false
var steal := false                  ## use, pressed with a hand out: he takes it without paying (use is true as well)
var pause := false
var pace := 1.0                     ## of his usual speed (for modifiers)
var punch := false
var punch_held := false             ## (his hands wind up, drink, pour)
var throw := false
var throw_held := false
var reach_held := false             ## a hand out; in the passenger's seat: on the steering wheel


## The buttons have been dealt with; what is held stays.
func spend() -> void:
	look = Vector2.ZERO
	jump = false
	use = false
	steal = false
	pause = false
	punch = false
	throw = false
