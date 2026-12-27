class_name TruckControls
extends RefCounted
## What somebody does with the truck's controls. Whoever sits in it fills one in; so may a script (Truck.script_controls).

var go := 0.0                ## 1: forward; -1: brake, then backwards
var steer := 0.0             ## 1: right; -1: left
var handbrake := false
var horn := false            ## held: it sounds
var holds_wheel := false     ## the passenger has a hand on the wheel: then only his steering counts


func clear() -> void:
	go = 0.0
	steer = 0.0
	handbrake = false
	horn = false
	holds_wheel = false
