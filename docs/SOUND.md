# Sound
What the game sounds like, every sound it has and when it plays. What we learned from other games: `audio/study/NOTES.md`. Music: [MUSIC.md](MUSIC.md). How to play a sound in code: [ARCHITECTURE.md](ARCHITECTURE.md) (Audio).

## The idea
- **Quiet by default.** A dark, soft bed that breathes; voices sit above it. Small dry sounds near you, and now and then one that matters.
- **The truck is a character.** An old six that lopes at idle, gasps for air when it pulls, bangs when the foot comes off and coughs before it runs dry. You hear how it is doing before you see it.
- **What the screen doesn't show, the ear gets.** There is no bar for anything, so:
  - **How loose a part is:** each part has a rattle of its own that grows before it comes off. Whoever rides the bed can say "the left door is going".
  - **How loose the statue is:** ropes creak, then slip; marble knocks on the deck in the slack.
  - **How spent somebody is:** his breath. Easy, hard, ragged, quicker as strength falls, one sharp gasp as his hands open.
  - **What time it is:** dry air and a fly at midday, stiller air and far birds in the golden hour, crickets at dusk, a wide quiet at night with an owl in it.
- **Bumps are real.** A thump is a wheel that hit something, as loud as it hit. Only on smooth road do a few come by chance.
- **One bright thing at a time.** The highs are kept for what just happened: marble cracking, a bolt shearing, a pen on paper.
- **Hero sounds are rare.** A soft thud, then a held steel note arriving after it. Notes A and E only, so they fit the music. Never two at once, at least 20 seconds apart, except `hero_wrong`, `hero_delivered` and `hero_night`. Each one tells the music, which makes way (MUSIC.md, rule 8).
- **Voices keep 300 Hz to 3 kHz.** A bed that is loud there is wrong. While somebody near talks, what goes on and on makes way within 0.2 s and comes back over 2 s: `Bed` 6 dB (the truck's own noise: tyres, rattles, the coasting engine, the ride's wind), `World` and `Ambience` 4, `Music` 9 (`audio_tuning.tres`, `ducks`).
- **Beds are wide, things are narrow.** The winds, the air of each hour and the ride's wind are saved in stereo (above 250 Hz the right side runs half a loop behind the left); everything else is a point in the world.
- **The truck is wide because it is long and has two sides.** Tyres and the trailer's rattle are heard from each side, level with the listener's ears between the axles (beside the driver in his seat, beside whoever rides the bed), as two sounds that start at different places and whose levels wander apart; the engine is in front, and its firing comes again, in step, out of the pipe's end under the bed. What rolls and rattles is put 1.7 times further to its side than a thing that happens once (`wiring_tuning.tres`, `spread`; `audio_tuning.tres`, `panning`), which stays a point: a rope that lets go behind is behind.

## What was wrong (27 December 2026) and what changed
The first version was measured, never listened to. Films of it showed: driving was a flat line (-30 dBFS, 1 dB either way for 18 seconds, nothing 10 dB over the bed); more than half the energy lay in the voices' band, because tyres and ride wind were shaped noise and read as hiss; the engine's firing stood as one steady line (89 Hz, 15 dB out) over an even wash, so it droned and did not fire (the four higher lines seen at first, 221 to 877 Hz, were the opening hero sound's held notes, which is as it should be); nothing at all sounded above 6 kHz; the mix was nearly mono; bumps and creaks were dice, not what the wheels did; and strength, looseness and the hour were not heard because they did not exist. So the engine, tyres and ride wind were remade (dark, uneven, no steady tone), bumps come from the wheels, and parts, marble, rope, breath, the hours of the day and a paper interface were added. Tiger, cage and radiator are gone.

## Loudness
Files are saved at the level they play at: volume 1 is right in the mix, on a bus at 0 dB. Loops are measured whole, single sounds by their loudest tenth of a second (LUFS). Peaks stay under -1.5 dB.

| Level | What |
|---|---|
| -43 to -37 | Rooms, the air of each hour, tyres on tar and sand, a coasting engine |
| -36 to -29 | Tyres on dirt, rock and washboard, the engine, rattles, steps, breath, ticks |
| -28 to -22 | Creaks, knocks, rope, handling, keepers, small impacts, a ragged breath |
| -21 to -16 | Doors, falls, punches, a part back on, a gasp, the horn, hero sounds |
| -15 to -11 | Crash, a part torn off, marble cracking or breaking, the pump: rare |

Friends' voices sit at about -18. The driving bed as a whole sits at about -31 dBFS, and breathes.

## Rules for playing
- **Takes:** never the same one twice running; pitch moves 6% (2% for horn, hero and keepers).
- **Heard to:** near 15 m, middle 40 m, far 150 m, all: everywhere at one level. High notes fade first with distance. Which sound carries how far, and its priority: `godot/audio/audio_tuning.tres`.
- **Priority:** 3 is never cut, 2 cuts 1 and 0, 0 is dropped first. Not more than 3 of one id at once.
- **Inside the cab** everything outside is duller (low-pass at 1.5 kHz) and 6 dB down. What the truck itself does isn't outside; its own loops are 3 dB louder for whoever is out of the cab.
- **Somebody falls off:** nothing is added to his voice but distance. His body is heard only when it lands: short, dull, and then nothing.

## The sounds
**Bold**: the ones that matter most. Takes: how many files; "loop" repeats. Levels and recipes: `audio/tools/build.py` and the `sounds_*.py` beside it.

### Truck
| Id | When | Takes |
|---|---|---|
| **engine_idle, engine_low, engine_mid, engine_high** | Crossfaded by revs; made at 33, 70, 105, 140 firings a second (660 to 2800 rpm), pitch follows revs between them and wanders by 2%; up to 1.4 times as loud under full load. The idle lopes; the top gasps four times a second between 200 and 700 Hz (5 dB up and down there: `engine_high` against `engine_mid`). From under the hood and, in step, from the exhaust's end (there as loud as recorded only within 2.5 m: for whoever rides the bed); 1.6 times as loud with the hood off (`truck.engine_loud()`) | loop |
| engine_coast | Fades in as the foot comes off: burble and popping, out of the pipe's end; the pulling loops drop 9 dB | loop |
| **engine_backfire** | The foot comes off after a hard pull: one time in three, at most once in 8 s | 4 |
| **engine_cough** | Nearly dry, each time it stumbles (`truck.coughed`): it spits three times around 750 Hz, misses (a hole of a quarter to half a second) and catches; the engine dips under it | 4 |
| **engine_start** | The key, when it catches: on Play, and when somebody takes the wheel of a truck left standing | 3 |
| engine_fail | The key, no gas: every 4.5 s while he keeps his foot down (only he hears it) | 3 |
| engine_stop | Switched off, also 2.5 s after the driver has got out at a stop, so that a stop is quiet enough to hear | 1 |
| gear_shift, gear_grind | A change; a change under load, 1 in 8 | 4, 3 |
| handbrake_on, handbrake_off | The lever | 2, 2 |
| brake_squeal | Braking hard below 6 m/s | 3 |
| **horn_tap**, horn | A tap under 0.3 s; held. It carries 150 m: it is how the crew finds each other | 3, loop |
| **truck_door_close**, truck_door_open | A door | 3, 3 |
| **susp_thump** | A wheel takes a hit: as loud as it was hard | 7 |
| **susp_land** | The truck comes down after air; or its deck threw whoever rides it (`ride.tossed`) and no wheel was heard to take the blow: then what lies on the deck jumps too (`load_slide`, `chain_swing`) | 4 |
| frame_groan | The frame twists on uneven ground | 6 |
| wood_creak | The body works: turning, leaning, climbing | 7 |
| body_knock | A small bump goes through the wooden body; on smooth road a few come by chance | 8 |
| load_slide | A big thing slides on the bed | 4 |
| water_pour | Whatever runs out of a can, a jug or a bottle | loop |
| metal_tick | Engine off after a drive: fast, then slower for 40 s | 7 |
| **truck_crash** | A hard hit | 3 |

### Parts (wheels, doors, hood, tailgate, bumper)
| Id | When | Takes |
|---|---|---|
| **rattle_wheel, rattle_door, rattle_hood, rattle_tailgate, rattle_bumper** | One for each loose part, heard from where the part is: louder and higher the looser it is and the faster the truck goes; silent when it is tight or off; on `Bed`, so it makes way for a voice. Each is single knocks with air between them (bodies under 1 kHz, the bright part a click): the wheel knocks twice and ticks once a turn, the door bangs twice in its latch, the hood flutters and slaps, the tailgate claps in twos, the bumper clanks low and buzzes | loop |
| **part_tear** | A part tears off | 4 |
| wheel_off | With it, when the part is a wheel | 3 |
| part_clang, part_wood | The part hits the ground and tumbles: iron; the tailgate's planks | 5, 3 |
| wheel_bounce, wheel_roll | Each bounce of a wheel that got away (a big rubber ball's bounce, an octave down); while it rolls: a low rumble that leans once a turn | 5, loop |
| axle_drag | A wheel is missing and the truck moves: the hub ploughs the ground, low, and grinds over a stone now and then; by speed | loop |
| **part_fit**, wheel_fit | A part goes back on by hand; a wheel | 4, 3 |

### Trailer
| Id | When | Takes |
|---|---|---|
| **hitch_clank** | Slack taken up: pulling off, braking, bumps | 5 |
| hitch_off, hitch_on | It comes loose; hooked up | 2, 1 |
| trailer_rattle | Rolling; level by speed; from the wheels of each side. The box's low drum, a board's knock, the hitch's clunk; nothing in the voices' band but clicks | loop |
| trailer_creak, chain_swing | Leaning; after a jolt | 5, 5 |

### Road (loops: level and pitch by speed, made at 15 m/s)
| Id | When | Takes |
|---|---|---|
| **tyres_road, tyres_dirt**, tyres_sand, tyres_rock | By what is under the wheels (`desert.surface`): tar, dirt, sand, rock; from the wheels of each side, each only while one of its wheels is on the ground | loop |
| **tyres_washboard** | On a stretch of washboard: the judder | loop |
| tyres_soft | In soft sand, by how soft | loop |
| tyres_planks, bridge_groan | On the bridge; when the load on the bridge shifts | loop, 3 |
| tyres_skid, gravel_spit | Wheels slide on tar; a spin or a hard turn off it | loop, 3 |

### The statue and its ropes
| Id | When | Takes |
|---|---|---|
| **marble_knock** | The statue knocks on the deck in slack ropes: as loud as it was hard | 7 |
| marble_scrape | It walks or is dragged: by its speed. It grinds a hand's width and waits (under 1.3 kHz) | loop |
| **marble_crack** | A hard knock cracks it: by how badly | 4 |
| **marble_break** | An arm or the head snaps off | 3 |
| **marble_fall** | It goes over, or off the trailer | 3 |
| **rope_creak** | Rope under load: rare and low while the ropes are tight; as they work loose it comes up to six times as often, 10 dB louder and half an octave higher, and straight after every slip. Standing still, only a rope that is well on its way talks. Heard to 45 m | 7 |
| rope_slip | A rope gives a hand's width: louder and higher the looser it now is | 4 |
| rope_off, rope_tie | A rope lets go or is undone; tied down or pulled tight | 3, 3 |

### People
| Id | When | Takes |
|---|---|---|
| **breath_easy, breath_hard, breath_ragged** | Every breath somebody near draws, in step with his chest (`Player.breath`): easy while lightly tired, hard below 0.6 of his strength, ragged below 0.3, and higher as it runs out. The rate is the meter: one in 2 s when lightly tired, one in 0.67 s with nothing left; none when fresh. Your own easy breath is 4 dB down; once you labour you hear it as plainly as a friend's | 5, 6, 6 |
| **breath_gasp**, breath_relief | Spent: his hands open (heard to 45 m, as ragged breath is to 40: the others must know before he falls; easy breath only to 15). Strength comes back at once (food, water) | 3, 3 |
| **step_ground, step_wood**, step_sand, step_rock, step_tar, step_floor | By what is underfoot; your own 4 dB down | 8, 7, 6, 6, 5, 4 |
| land, land_wood, jump | A jump ends; he pushes off | 3, 3, 4 |
| **fall_ground, fall_wood**, fall_tumble | A body hits, level by speed; off the truck at speed: a hit and a roll | 4, 5, 3 |
| grunt_effort, grunt_hurt | Dragging, lifting or pushing something heavy, every 3.5 to 7 s; hit hard, 1 in 2 | 5, 5 |
| climb, drag_out | Up the side; taking hold of a friend who is out | 4, 1 |
| **keeper_gas, keeper_mechanic, keeper_diner, keeper_stall, keeper_buyer** | A keeper speaks | 5 each |
| keeper_gas_angry and the same for the other four | He shouts: stolen from, hit, or while he is after somebody | 4 each |
| broom_swing, broom_hit | He swings his broom; it lands on somebody (over the punch) | 3 each |

### Hands
| Id | When | Takes |
|---|---|---|
| grip_wood, grip_iron | A hand takes a rail: planks; iron | 5, 5 |
| grip_slip | Fingers slipping, just before the hands open | 3 |
| grab, throw | Taking hold of a thing; letting fly | 4, 4 |
| **punch**, shove | A blow that lands | 5, 3 |

### Things (by what they are made of; soft or hard by speed; nothing under 0.6 m/s)
| Id | When | Takes |
|---|---|---|
| wood_soft, wood_hard; metal_soft, metal_hard | Crates, planks; tools, barrels, cans | 4, 5; 4, 5 |
| stone_soft, stone_hard | A piece of the statue, a rock | 4, 4 |
| wood_break, egg_break, pill_scatter | It breaks: a crate or a plank, an egg, the jar of pills | 3 each |
| glass_clink, glass_break | Jars, bottles | 4, 3 |
| soft_hit, meat_slap, hay_drop | Sacks and seats; meat; bales | 4, 3, 2 |
| jerry_slosh | A gas can or a water jug with something in it, picked up or pouring | 3 |

### The land, by the hour (`DesertAir.day`: 0 midday, 0.6 golden hour, 0.8 sunset, 0.9 dusk, 1 night)
Each hour has a bed of its own; they cross over a tenth of the day or more, and the whole of it rises and falls slowly: it never sits still. At night the wind drops too.

| Id | When | Takes |
|---|---|---|
| **air_midday** | Full to 0.45, gone by 0.62: dry air under 250 Hz, and a fly that comes by twice a loop (no cicadas: there is no recording of one to make them from) | loop |
| wire_hum | By day, for 7 s after a gust, not in the cab: the wind in the telegraph wire | loop |
| air_golden | In from 0.45, full 0.6 to 0.76, gone by 0.86: stiller air, nothing in it (its birds are `bird_evening`) | loop |
| **air_dusk** | In from 0.74, full 0.84 to 0.93: crickets coming in | loop |
| **air_night** | In from 0.88, full from 0.97: a wide quiet, a few far crickets | loop |
| **wind_flats**, wind_canyon, wind_ledge | One of the three, by the kind of road (the ledge's is the ravine's); 6 s crossfade; up to 1.6 times as loud for whoever stands still. In the canyon everything outside echoes | loop |
| **wind_ride** | Air round your ears by speed; louder on the bed, almost none in the cab | loop |
| wind_gust | Every 20 to 60 s in the open | 3 |
| thunder_far, bird_hawk, bird_raven | By day, far off: one of them every 60 to 180 s | 3, 2, 3 |
| bird_evening | The same in the golden hour: a wren, a lark | 3 |
| owl, coyote_far | The same from sunset on (0.78: the raven or the owl) and at night (0.92: the owl or a coyote). The coyote is a wolf's real howl, a little higher, a mile off | 3, 3 |
| dust_devil, stampede, cattle_moo | The events | loop, loop, 4 |
| flies | Round meat and the scrapyard, and at the wrecks: small, from 40 m at most | loop |

### Stops
| Id | When | Takes |
|---|---|---|
| **pump_explode**, pump_fire | The pump is driven into and goes up; what burns afterwards | 2, loop |
| fridge_hum, neon_buzz | The rooms and the signs, from near (60 m) | loop, loop |
| **awning_flap, windpump, camp_fire** | What goes on at a place and carries to the road (`PlaceSounds`, from 170 m; heard to 150 m, falling gently: quiet close by, 14 dB over the land at 80 m with the engine off): the stall's awning and parasol, the buyer's windsock, tents, canvas, washing, a parachute, bed sheets; the pit stop's tank tower and the wind pump; the prospector's fire (small: 100 m) | loop, loop, loop |
| **shack_door**, sign_squeak | What a place says in a gust, one thing every 4 to 10 s (heard to 200-250 m): a door at the shacks, the trailer and the bus; every stop's sign | 4, 3 |
| tin_creak, spanner_chime | Tin roofs, fences, canopies, wrecks and towers working in the wind, at stops and finds (`StopSounds.SPEAKS`, `FindSounds`); the scrapyard besides, anywhere in it, every 8 to 25 s; no music there | 3, 5 |
| **counter_bell** | Somebody slaps the bell on a counter (`Stop.bell_rang`) | 3 |
| plane_engine | The buyer's plane rolls and flies off (`Stop.plane_leaving`): it follows the plane and ends with it; heard to 300 m | loop |
| truck_crash, lower | The scrapyard's wreck comes down off its pole (`Stop.wreck_fell`) | |
| pump_run, pump_ding, nozzle | Filling up; full; hung up | loop, 1, 3 |
| coins, money, till | Paid; earned; a sale closed | 2, 3, 1 |
| wrench | Repairs | 4 |

### Beer and pills
| Id | When | Takes |
|---|---|---|
| bottle_open, gulp | He starts on a bottle; it is empty | 3, 3 |
| burp, hiccup | 1 in 3 after a bottle; drunk, on `beer`'s own moments | 3, 3 |
| pill_rattle, pill_swallow, bite | The jar; one goes down; eating | 3, 3, 4 |
| pill_small_on, pill_small_off, step_small | He shrinks; he grows back; his steps while small, about twice as often | 1, 1, 6 |
| pill_float_on, float_hover, pill_float_off | His feet leave the ground; while he hangs there; he drops, then `fall_*` | 1, loop, 1 |
| pill_strange_on, pill_strange_off | Only he hears them, before and after the filter on everything | 1, 1 |
| pill_legs_on | His legs run off with him; then his own steps, faster and up to 15% higher | 1 |
| pill_places_on | He and somebody near are in each other's place; heard at both ends | 1 |
| pill_swapped_on, pill_swapped_off | Both who swapped | 1, 1 |

A pill's accent is a small hero sound: one steel gesture on A and E that does what the pill does. He hears it flat, friends hear it from him. They don't count towards the hero sounds' 20 seconds.

### Hero sounds and the interface
| Id | When | Takes |
|---|---|---|
| **hero_start** | The truck first pulls out | 1 |
| hero_arrive | The truck has stood at a new stop for 5 s; never over the results | 1 |
| **hero_golden, hero_dusk** | The clock speaking, once each: the golden hour begins (0.6); dusk (0.9). No thud, two held notes | 1, 1 |
| **hero_wrong** | The trailer is loose, somebody is left behind | 1 |
| **hero_delivered** | The statue is handed over | 1 |
| hero_night, hero_lost | Night has fallen and the buyer is gone; the run is lost another way | 1, 1 |
| hero_ghost | You wake as a ghost | 1 |
| photo | The camera | 2 |
| **ui_move, ui_select, ui_back, ui_open, ui_close, ui_tick** | The interface, small and hand-made: a fingertip over paper, a pen's tick, a sheet flipped back, pulled out, folded away, a pencil's tick for sliders and counts. Never a beep | 4, 3, 2, 2, 2, 4 |
| ui_deny | Shut: it knocks twice and stays | 1 |
| outfit_change | Somebody puts something else on, in the start menu | 4 |
| score_tick, score_sum | A line of the receipt comes in; the stamp on the sum | 4, 1 |
| photo_land | The snapshot falls onto the board | 1 |

## Making and checking
- `audio/.venv/bin/python audio/tools/build.py [group or id]` makes them; `check.py` doubts them (clips, seams, late starts, repeated takes, wrong length or pitch for the name, a loop that is constant in 1 to 4 kHz: there more than 60% of the time and louder than -44 dBFS there, unless it is an event's) and draws `audio/src/sheets/`; `credits.py` writes `audio/CREDITS.md`.
- **A made sound that reads as a beep or a burst of noise is worse than silence.** Layer it: several partials and bands of noise, a real attack, body and tail, a body's resonance, a small room, small differences from take to take. Look at its picture on the sheet: one line is a beep, one block is a burst.
- **Beds stay dark:** most of the energy under 250 Hz, next to nothing in 300 Hz to 3 kHz, detail above 4 kHz only as sparse grains. No steady tone.
- **The mix is checked in the game:** the sound films (`ARCHITECTURE.md`, Audio), measured and drawn. While driving: about -31 dBFS, rising and falling, no clipping.
- **The old film tapes begin with a man reading a label, and are often spliced loops.** Look at the sheet before using a new recording.
- Only CC0, public domain, or CC-BY with credit. Never from a game, film or video.

## Not judged
- **The warnings, measured from 10 m beside the truck rolling at 8 m/s** (how far each stands over its own band in the two seconds before; films: `sound_film.tscn --moment=warn_rope|warn_wheel|warn_cough|warn_breath`): the rope's creak 12 dB (5 when tight, 17 nearly off); a wheel's knock 9 dB when quite loose, 7 at 0.6, 4 at 0.2 (its single knocks 7): its first wobble is only just heard from there, and from the driver's seat it was not measured; the cough 14 dB; a hard breath 16 dB, a ragged one 12 to 21, the gasp 12; an easy breath is not heard from there, as it should be.
- **Places from the road:** a stop is heard from 80 m with the engine off (14 dB over the land), not from 40 m with it idling (2 dB); flies carry about 40 m.
- **Voices:** rough ground at full speed lies 10 dB under a voice in the voices' band only while somebody near talks (the beds give way 6 dB, the world 4); single wheel hits and knocks stay louder than that on purpose.
- **Nobody has listened to any of this with ears.** Every sound and the mix are judged by measurements and pictures of sound. Whether the engine has charm, the crack makes anybody wince, the breath reads as tired and not as comic: only a person can say.
