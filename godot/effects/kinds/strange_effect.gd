class_name StrangeEffect
extends Effect
## The colours of the world go wrong, one wrong after another, in flat tones that breathe; and everything he hears is too low,
## bends up and down, and echoes. It creeps in, is worst in the middle, and eases off before it is over.


func see(view: Bends.View, _delta: float) -> void:
	view.strange = maxf(view.strange, _felt())
	view.hue += _hue() * _felt()


func _felt() -> float:
	return strength * smoothstep(0.0, TUNING.strange_comes, age) * smoothstep(0.0, TUNING.strange_goes, lasts - age)


## Each stays a while, then slides into the next, by way of the right ones.
func _hue() -> float:
	var hues := TUNING.strange_hues
	var turn := age / TUNING.strange_each
	var number := floori(turn)
	return lerpf(hues[number % hues.size()], hues[(number + 1) % hues.size()], smoothstep(0.65, 1.0, turn - number)) + sin(age * 0.5) * 0.25
