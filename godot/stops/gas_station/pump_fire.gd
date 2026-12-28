class_name PumpFire
extends Node3D
## The fire where the gas pump was: a ball of flame and a black cloud at once, flames and a column of dark smoke while it burns, then
## only smoke, then nothing. Its light is the only one a stop has. Made by Pump when it goes up; gone by itself.

const FLASH := 14.0                  ## the light at the bang, and while it burns
const GLOW := 2.5
const SMOKES_ON := 5.0               ## seconds of smoke after the flames

@onready var _ball := $Ball as CPUParticles3D
@onready var _flames := $Flames as CPUParticles3D
@onready var _smoke := $Smoke as CPUParticles3D
@onready var _soot := $Soot as CPUParticles3D
@onready var _light := $Light as OmniLight3D


func burn(seconds: float) -> void:
	_ball.emitting = true
	_flames.emitting = true
	_smoke.emitting = true
	_light.light_energy = FLASH
	var goes := create_tween()
	goes.tween_interval(0.08)
	goes.tween_property(_light, ^"light_energy", GLOW, 0.17)          # (down before the smoke is out: lit by the flash it was salmon)
	goes.tween_callback(func() -> void: _soot.emitting = true)        # (the black cloud comes out of the ball of flame)
	goes.tween_interval(maxf(seconds - 0.25, 0.1))
	goes.tween_callback(func() -> void: _flames.emitting = false)
	goes.tween_property(_light, ^"light_energy", 0.0, 1.5)
	goes.tween_interval(SMOKES_ON)
	goes.tween_callback(func() -> void: _smoke.emitting = false)
	goes.tween_interval(_smoke.lifetime)
	goes.tween_callback(queue_free)
