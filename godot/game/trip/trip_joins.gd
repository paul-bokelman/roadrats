class_name TripJoins
## Where other systems join a run: the ONE file in game/ that their owners edit. Add your own lines at the end of join(), under a
## comment with your name; leave everybody else's alone, and touch nothing else in game/: ask its owner.
## It is called once, on every machine, when all of the place stands and nothing has moved yet. What it offers:
##   place.desert            Desert: the ground, the road (place.way.road), the seed (place.the_seed)
##   place.way               TripWay: metres(position) along the route, spot(metres)
##   place.stops             Array[Stop], as the rules count them: 0 the start, 5 the buyer
##   place.truck, .trailer   the rig;  place.cargo: the TigerCage;  place.tiger
##   place.run               Run: listen to its signals, never change it on a client;  place.link: how it is sent
##   place.players, .things  Players, Things
##   place.people            TripPeople: knock_down(player, seconds, push), kill(player), on the host
##   place.hud.say(words)    a line on this machine's screen


static func join(place: TripPlace) -> void:
	# music
	place.music.setup(place)
	# effects
	var effects := Effects.create()
	effects.name = "Effects"
	place.add_child(effects)
	effects.setup(place.run, place.players)
	effects.says = place.hud.say
	effects.loudness = Net.voice.loudness_of
	effects.voices.place = Net.voice.speak_from
	effects.voices.route = Net.voice.sound_through
	effects.voices.tiger_mouth = place.tiger
	# sound
	place.add_child(SoundWiring.create(place))
	# road events (world)
	var events := RoadEvents.new()
	events.name = "Events"
	place.add_child(events)
	events.setup(place.desert, place.truck, place.trailer)
	events.cargo_battered.connect(place.run.hit_cage)
	# menu: what everybody wears
	Wardrobe.open(place.players)
	# keepers (player)
	place.add_child(Keepers.create(place))
	# menu: the start menu, when the run begins with it
	if App.game != null and App.game.opens_menu:
		StartMenu.open(place, place.get_node(^"Wardrobe") as Wardrobe)
