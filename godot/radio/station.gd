class_name Station
extends RefCounted
## One station on the truck's dial.

var group: StringName                  ## its files (docs/MUSIC.md)
var programme := Programme.new()


## The dial. The owner's tracks are the last station, on the machine that has them.
static func all(draw: int, tuning: RadioTuning) -> Array[Station]:
	var out: Array[Station] = []
	for of: StringName in [&"old", &"twang", &"night"]:
		out.append(_make(of, MusicFiles.numbered(of), MusicFiles.numbered(StringName("host_%s" % of)), draw, tuning))
	var owners := MusicFiles.own()
	if not owners.is_empty():
		out.append(_make(&"own", owners, [] as Array[AudioStream], draw, tuning))
	return out


## Its host talks after every second track.
static func _make(of: StringName, tracks: Array[AudioStream], host: Array[AudioStream], draw: int, tuning: RadioTuning) -> Station:
	var station := Station.new()
	station.group = of
	for i in tracks.size():
		station.programme.add(tracks[i], tuning.between)
		if i % 2 == 1 and not host.is_empty():
			station.programme.add(host[(i / 2) % host.size()], tuning.between)
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([draw, of])
	station.programme.starts_at = dice.randf() * station.programme.length
	return station
