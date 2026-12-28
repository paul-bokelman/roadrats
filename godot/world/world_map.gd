extends SceneTree
## A map of one run's valley, drawn from the numbers alone (no window): heights shaded, the road, its troubles, tracks and
## finds. tools/godot.sh --headless --path godot --script res://world/world_map.gd -- --seed=1,3,7 --out=/abs/map (then 1.png..) [--cell=5]

func _init() -> void:
	var args: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		var parts := arg.trim_prefix("--").split("=", true, 1)
		args[parts[0]] = parts[1] if parts.size() > 1 else ""
	for number: String in args.get("seed", "1").split(","):
		_draw(int(number), args)
	quit()


func _draw(number: int, args: Dictionary[String, String]) -> void:
	const KINDS: Array[String] = ["flats", "canyon", "climb", "hills", "ravine", "slot"]
	var road := Road.make(number)
	if args.has("list"):
		_say(road, KINDS)
		return
	var land := Land.new(road)
	if args.has("probe"):
		# the land across the road at some places, against the road's own height
		for text: String in str(args["probe"]).split(","):
			var place := road.at(float(text))
			var line := "  %s m (%s):" % [text, KINDS[road.kind_at(float(text))]]
			for out: float in [-90.0, -60.0, -40.0, -24.0, -16.0, -12.0, -9.0, -7.8, -5.0, 0.0, 5.0, 7.8, 9.0, 12.0, 16.0, 24.0, 40.0, 60.0, 90.0]:
				var at := place * Vector3(out, 0.0, 0.0)
				line += " %+.1f" % (land.height(at.x, at.z) - place.origin.y)
			print(line, "  room ", road.room_left[int(float(text) / Road.STEP)], " ", road.room_right[int(float(text) / Road.STEP)],
					" rim ", road.rim_left[int(float(text) / Road.STEP)], " ", road.rim_right[int(float(text) / Road.STEP)])
		return
	var cell := float(args.get("cell", "5"))
	var bounds := Rect2(road.points[0].x, road.points[0].z, 0.0, 0.0)
	for point: Vector3 in road.points:
		bounds = bounds.expand(Vector2(point.x, point.z))
	bounds = bounds.grow(float(args.get("margin", "380")))
	var wide := int(bounds.size.x / cell)
	var tall := int(bounds.size.y / cell)
	var picture := Image.create(wide, tall, false, Image.FORMAT_RGB8)
	var all := PackedFloat32Array()
	all.resize(wide * tall)
	const TILE := 48
	for tile_y in range(0, tall, TILE):
		for tile_x in range(0, wide, TILE):
			var from := bounds.position + Vector2(tile_x, tile_y) * cell
			var patch := land.patch(from, cell, TILE + 1)
			for y in mini(TILE, tall - tile_y):
				for x in mini(TILE, wide - tile_x):
					var at := y * patch.side + x
					var height := patch.heights[at]
					var here := patch.from + Vector2(x, y) * cell
					all[(tile_y + y) * wide + tile_x + x] = -1000.0 if road.gashes.any(func(gash: Gash) -> bool: return gash.bounds.has_point(here) and gash.outside(here) < 1.0) else height
					var slope := Vector2(patch.heights[at + 1] - height, patch.heights[at + patch.side] - height) / cell
					var normal := Vector3(-slope.x, 1.0, -slope.y).normalized()
					var colour := land.colour(from.x + x * cell, from.y + y * cell, normal.y, patch.away[at], patch.out[at], patch.track[at], patch.dune[at], patch.wash[at])
					if slope.length() > LandMesh.STEEP:
						colour = land.rock_colour(from.x + x * cell, height, from.y + y * cell)
					var light := clampf(0.35 + 0.75 * normal.dot(Vector3(-0.5, 0.6, -0.6).normalized()), 0.0, 1.3) * (0.8 + 0.2 * clampf((height + 80.0) / 200.0, 0.0, 1.0))
					picture.set_pixel(tile_x + x, tile_y + y, Color(colour.r * light, colour.g * light, colour.b * light))
	if args.has("flood"):
		# where somebody could get to from the start, over anything less steep than a scramble: tinted
		var reached := PackedByteArray()
		reached.resize(wide * tall)
		var front: Array[int] = []
		for i in range(20, road.points.size(), 50):
			var begin := Vector2i(((Vector2(road.points[i].x, road.points[i].z) - bounds.position) / cell).round())
			if all[begin.y * wide + begin.x] > -500.0:
				front.append(begin.y * wide + begin.x)
				reached[front[-1]] = 1
		var parents := PackedInt32Array()
		parents.resize(wide * tall)
		var head := 0
		var farthest := -1
		var most := 0.0
		while head < front.size():
			var at: int = front[head]
			head += 1
			picture.set_pixel(at % wide, at / wide, picture.get_pixel(at % wide, at / wide).lerp(Color(0.1, 0.8, 0.9), 0.45))
			var out := land.valley.read(bounds.position.x + (at % wide) * cell, bounds.position.y + (at / wide) * cell).x
			if out > most:
				most = out
				farthest = at
			for step: int in [1, -1, wide, -wide]:
				var next := at + step
				if next < 0 or next >= wide * tall or reached[next] == 1 or absi(next % wide - at % wide) > 1:
					continue
				# (a person stands on up to 45 degrees and slides off anything steeper, whichever way they walk)
				var x := clampi(next % wide, 1, wide - 2)
				var y := clampi(next / wide, 1, tall - 2)
				var steep := Vector2(all[y * wide + x + 1] - all[y * wide + x - 1], all[(y + 1) * wide + x] - all[(y - 1) * wide + x]).length() / (2.0 * cell)
				if absf(all[next] - all[at]) < cell * 1.2 and steep < (float(args["flood"]) if args["flood"] != "" else 1.2):
					reached[next] = 1
					parents[next] = at
					front.append(next)
		# the shortest way to the place farthest outside, and where it leaves the valley's floor
		print("  reached: %d ha; the farthest is %d m outside" % [front.size() * cell * cell / 10000.0, most])
		var way: Array[int] = []
		while farthest > 0 and most > 60.0 and way.size() < 100000:
			way.append(farthest)
			if parents[farthest] == 0:
				break
			farthest = parents[farthest]
		way.reverse()
		var said := 0.0
		for at: int in way:
			picture.set_pixel(at % wide, at / wide, Color(1.0, 0.0, 1.0))
			var where := bounds.position + Vector2(at % wide, at / wide) * cell
			var out := land.valley.read(where.x, where.y).x
			if out > said and said < 80.0:
				said = out + 8.0
				print("    out %d m at %s, %d m along the road, %d m off it, height %.1f (road %.1f)" % [out, where, road.nearest(Vector3(where.x, 0.0, where.y)),
						road.distance(Vector3(where.x, 0.0, where.y)), all[at], road.at(road.nearest(Vector3(where.x, 0.0, where.y))).origin.y])
	for i in road.points.size():
		var colour := Color(0.15, 0.15, 0.17) if road.paved[i] == 1 else Color(0.45, 0.3, 0.2)
		var trouble := road.trouble_at(i * Road.STEP)
		if trouble != null:
			colour = Color.from_hsv(RoadTrouble.KINDS.find(trouble.kind) / 6.0, 0.9, 1.0)
		_dot(picture, bounds, cell, road.points[i], colour, 1)
	for stop: RoadSlot in road.stops:
		_dot(picture, bounds, cell, stop.place.origin, Color.WHITE, 3)
	for find: RoadSlot in road.finds():
		_dot(picture, bounds, cell, find.place.origin, Color.CYAN, 2)
	for event: RoadSlot in road.events:
		_dot(picture, bounds, cell, event.place.origin, Color.MAGENTA, 2)
	picture.save_png(args.get("out", "user://map") + "%d.png" % number)
	_say(road, KINDS)


func _say(road: Road, kinds: Array[String]) -> void:
	print("seed %d: %d m, %d tries; stretches %s" % [road.seed_, road.length, road.tries,
			road.stretches.map(func(s: RoadStretch) -> String: return "%s %d" % [kinds[s.kind], s.from])])
	print("  troubles: ", road.troubles().map(func(t: RoadTrouble) -> String: return "%s %d-%d" % [t.kind, t.from, t.to]))
	print("  squeezes: ", Array(road.squeezes).map(func(q: Vector3) -> String: return "%d %s" % [q.x, ["left", "both", "right"][int(q.y) + 1]]))
	print("  finds: ", road.finds().map(func(f: RoadSlot) -> String: return "%s %d m, %d off" % [f.kind, f.metres, road.distance(f.place.origin)]))


func _dot(picture: Image, bounds: Rect2, cell: float, at: Vector3, colour: Color, half: int) -> void:
	var x := int((at.x - bounds.position.x) / cell)
	var y := int((at.z - bounds.position.y) / cell)
	for dx in range(-half, half + 1):
		for dy in range(-half, half + 1):
			if x + dx >= 0 and y + dy >= 0 and x + dx < picture.get_width() and y + dy < picture.get_height():
				picture.set_pixel(x + dx, y + dy, colour)
