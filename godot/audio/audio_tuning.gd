class_name AudioTuning
extends Resource
## Every number `Audio` uses. The values are in audio_tuning.tres.

@export_group("Effects")
@export var flat_players := 0               ## how many flat sounds can play at once
@export var world_players := 0              ## how many sounds in the world can play at once
@export var same_sound_max := 0             ## how many of those may be the same sound
@export var same_sound_gap := 0.0           ## seconds before the same sound may start again
@export var pitch_variation := 0.0          ## each play is up to this much higher or lower (0.05 = 5%)
@export var full_volume_distance := 0.0     ## metres at which a sound in the world is as loud as a flat one
@export var silent_distance := 0.0          ## metres beyond which it isn't heard

@export_group("Music")
@export var crossfade := 0.0                ## seconds from one track to the next
@export var tension_fade := 0.0             ## seconds for a layer to come in or go
## How loud each layer of a track is (calm, _sus, _chase), one row per level of tension.
@export var tension_mix: Array[Vector3] = []
