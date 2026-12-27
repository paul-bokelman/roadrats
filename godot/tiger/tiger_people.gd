class_name TigerPeople
## Who is there for the tiger to watch and to go for.


## The nearest to a place in the world, within this far; null: nobody.
static func nearest(to: Vector3, within: float) -> Player:
	var best: Player = null
	for who: Player in Player.everyone:
		var far := who.place().origin.distance_to(to)
		if far < within:
			within = far
			best = who
	return best


## Where to look at him: his face.
static func face(who: Player) -> Vector3:
	return who.place().origin + who.frame().basis.y * (who.eye_height() * (0.3 if who.down else 1.0))


## On something it can get to, on his feet or off them, and not shut in the cab.
static func can_be_hunted(tiger: Tiger, who: Player) -> bool:
	return is_instance_valid(who) and who.is_inside_tree() and who.seat == null and who.ride != null and tiger.hunts.call(who)
