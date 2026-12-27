class_name Effect
extends RefCounted
## One thing that beer or a pill does to one player. A new one is a file in kinds/ that overrides what it needs, and for a pill
## its PillDef in defs/. What it does must follow from the rules (who has it, since when) and from chance(), so that every
## machine shows the same; only steer() may decide something, because only his own machine moves him.

static var TUNING: EffectsTuning = preload("res://effects/effects_tuning.tres")

var player: Player
var effects: Effects
var strength := 0.0                 ## 0 to 1, as it is felt now
var wanted := 0.0                   ## where that goes
var comes := 1.5                    ## seconds from 0 to 1
var goes := 1.5
var lasts := INF                    ## seconds from its beginning until the rules end it (a pill)
var age := 0.0                      ## seconds since it began, by the run's clock

var _began := 0.0


## since: seconds ago, for whoever comes late.
func begin(since: float) -> void:
	_began = effects.now() - since
	age = since
	strength = clampf(since / comes, 0.0, 1.0) * wanted


func step(delta: float) -> void:
	age = effects.now() - _began
	strength = move_toward(strength, wanted, delta / (comes if wanted > strength else goes))


func is_over() -> bool:
	return wanted <= 0.0 and strength <= 0.0


## It is over, or he is gone.
func end() -> void:
	pass


# --- His own machine --------------------------------------------------------------------------------------------------------

## Every physics step: what he wants, on its way to his feet and the wheel.
func steer(_intent: PlayerIntent, _delta: float) -> void:
	pass


## Every picture: how far he turned (radians to the right and down), on its way to his eyes.
func aim(turned: Vector2, _delta: float) -> Vector2:
	return turned


func see(_view: Bends.View, _delta: float) -> void:
	pass


# --- Every machine, every picture ----------------------------------------------------------------------------------------------

func show(_body: Bends.Body) -> void:
	pass


func speak(_voice: Bends.Voice) -> void:
	pass


# --- Chance that is the same everywhere ----------------------------------------------------------------------------------------------

## 0 to 1, for this player, this matter and this number.
func chance(matter: StringName, number: int) -> float:
	return float(posmod(hash([player.slot, String(matter), number]), 10007)) / 10007.0


## Something that happens once in every so many seconds, at an uneven moment. Returns how long ago it last began, in seconds,
## and its number: Vector2(ago, number). INF: not yet.
func last(matter: StringName, every: float) -> Vector2:
	var now := effects.now()
	var turn := floori(now / every)
	for number: int in [turn, turn - 1]:
		var at := (number + chance(matter, number) * 0.7) * every
		if at <= now:
			return Vector2(now - at, number)
	return Vector2(INF, 0)
