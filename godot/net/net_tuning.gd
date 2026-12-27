class_name NetTuning
extends Resource
## The network layer's numbers: net_tuning.tres.

@export_group("Session")
@export var max_players := 4
@export var name_length := 16               ## letters of a player's name that are kept
@export var port := 24680                   ## for joining by address
@export var join_seconds := 12.0            ## give up connecting after this
@export var hello_seconds := 10.0           ## how long the version check may take
@export var goodbye_seconds := 0.5          ## time for "why you're out" to arrive before the line is cut
@export var leaving_seconds := 2.0          ## at most, for the others to answer that they know you left
@export var load_seconds := 60.0            ## a player who takes longer than this to load a place is dropped

@export_group("State")
@export var sends_per_second := 60.0          ## often: a lost packet then leaves a small hole
@export var packet_bytes := 1150            ## most bytes of state in one packet (networks split or drop above about 1,200)
@export var delay_seconds := 0.07            ## how far behind the owner everybody else shows things: three packets may be missing
@export var snap_distance := 3.0            ## a jump longer than this between two packets is shown as a jump, not a glide

@export_group("Steam")
@export var steam_app := 480                ## Steam's free test app, until the game has its own
@export var steam_key := "road-rats-c41e"  ## marks our lobbies among everybody else's on the test app
@export var steam_step_seconds := 15.0      ## give up on one step of opening or joining a lobby after this
@export var steam_search_seconds := 2.0     ## how often "join a friend" looks again
