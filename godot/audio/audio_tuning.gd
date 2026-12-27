class_name AudioTuning
extends Resource
## Every number `Audio` uses. The values are in audio_tuning.tres. The dictionaries are by sound: its id, or else the group it
## lies in (its folder), or else &"" for all the others. What each sound is for: docs/SOUND.md.

@export_group("Players")
@export var flat_players := 0               ## how many flat sounds can play at once
@export var world_players := 0              ## how many sounds in the world can play at once

@export_group("By sound")
@export var heard_to: Dictionary[StringName, float] = {}   ## metres beyond which it isn't heard. 0: everywhere, flat
@export var priority: Dictionary[StringName, float] = {}   ## 3 is never cut, 0 goes first
@export var most: Dictionary[StringName, float] = {}       ## so many of it at once
@export var gap: Dictionary[StringName, float] = {}        ## seconds before it may start again
@export var wobble: Dictionary[StringName, float] = {}     ## each play is up to this much higher or lower (0.05 = 5%)
@export var world_lift := 0.0               ## a sound in the middle of the world is shared by two speakers: this gives back what it loses
@export var near_share := 0.0               ## of heard_to: up to there it is as loud as recorded; from there it falls

@export_group("What hits what")
## For Audio.knock(): what a thing is made of (ThingDef.Stuff, in small letters) -> soft, hard, broken. &"": nothing.
@export var knocks: Dictionary[StringName, PackedStringArray] = {}
@export var knock_hard := 0.0               ## from this strength (0 to 1) it is the hard one
@export var knock_least := 0.0              ## how loud the lightest is

@export_group("Where the ears are")
@export var cab_cutoff := 0.0               ## hertz: in the cab nothing higher comes in from outside
@export var cab_db := 0.0
@export var cab_seconds := 0.0
@export var cab_room := 0.0                 ## metres round the ears that are in the cab too
## Places that echo: how big, how dull (0 to 1), how loud, milliseconds until it comes back.
@export var echoes: Dictionary[StringName, Vector4] = {}
@export var echo_seconds := 0.0             ## to get most of the way there
@export var ducks: Dictionary[StringName, float] = {}      ## dB a bus gives way to a voice
@export var duck_in := 0.0                  ## seconds
@export var duck_out := 0.0

@export_group("Walls")                      ## (Audio.muffle)
@export var wall_cutoff := 0.0              ## hertz
@export var wall_db := 0.0
@export var wall_seconds := 0.0             ## to get there
@export var wall_every := 0.0               ## seconds between two looks
@export var wall_near := 0.0                ## metres: a hit this close to the source is what it stands in

@export_group("Hero sounds")
@export var hero_apart := 0.0               ## seconds from one to the next
@export var hero_always: Array[StringName] = []            ## these don't wait: they cut the one that plays
@export var hero_cut := 0.0                 ## seconds that takes

@export_group("Music")
@export var crossfade := 0.0                ## seconds from one track to the next
@export var tension_fade := 0.0             ## seconds for a layer to come in or go
## How loud each layer of a track is (calm, _sus, _chase), one row per level of tension.
@export var tension_mix: Array[Vector3] = []


## The number of a sound in one of the dictionaries.
func of(which: Dictionary[StringName, float], id: StringName, group: StringName) -> float:
	return which.get(id, which.get(group, which.get(&"", 0.0)))
