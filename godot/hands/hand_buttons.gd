class_name HandButtons
extends Node
## Punch and throw, as PlayerIntent says them. A script sets those there; `scripted` and the two fields here are only for the
## trip's tests, which still use them: when they set script_intent.punch_held and throw_held, this file goes.

var scripted := false
var punch := false                  ## pressed on this step
var punch_held := false
var throw := false
var throw_held := false

var _punched := false
var _threw := false


func read(intent: PlayerIntent) -> void:
	if not scripted:
		punch_held = intent.punch_held
		throw_held = intent.throw_held
	punch = punch_held and not _punched
	throw = throw_held and not _threw
	_punched = punch_held
	_threw = throw_held
