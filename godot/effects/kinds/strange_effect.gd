class_name StrangeEffect
extends SecondTigerEffect
## The desert is violet, the sky is green, everything he hears bends up and down; and there is a tiger that nobody else sees.


func _init() -> void:
	comes = TUNING.strange_seconds
	goes = TUNING.strange_seconds


func see(view: Bends.View, delta: float) -> void:
	super(view, delta)
	view.strange = maxf(view.strange, strength)
