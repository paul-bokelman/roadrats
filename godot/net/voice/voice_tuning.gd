class_name VoiceTuning
extends Resource
## Voice chat's numbers: voice_tuning.tres.

@export_group("Sound")
@export var sample_rate := 16000            ## of what travels; about 66 kbit a second per person talking
@export var frame_ms := 20                  ## one packet
@export var gate := 0.02                    ## how loud counts as talking (0 to 1), until the player changes it
@export var worth_a_look := 0.5             ## while nobody talks, sound quieter than this part of the gate is thrown away unread
@export var hold_ms := 350                  ## keeps sending this long after the last loud moment, so words aren't cut
@export var no_sound_seconds := 3.0         ## a microphone with nothing at all for this long is reported as silent

@export_group("Arriving")
@export var wait_ms := 80                   ## gathered before a sentence starts, against uneven arrival
@export var longest_wait_ms := 240          ## more than this waiting: skip ahead
@export var talking_ms := 250               ## how long after their last packet someone counts as talking
@export var buffer_seconds := 0.3

@export_group("In the world")
@export var full_distance := 3.0            ## metres within which a voice is at full volume
@export var max_distance := 26.0            ## beyond this nothing is heard or even sent
