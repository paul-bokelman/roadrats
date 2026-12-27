# Sound
What the game sounds like, every sound it needs and when it plays. What we learned from other games: `audio/study/NOTES.md`. Music: [MUSIC.md](MUSIC.md). How to play a sound in code: [ARCHITECTURE.md](ARCHITECTURE.md) (Audio).

## The idea
- **Quiet by default.** A dark, soft bed that breathes; voices sit above it. Small dry sounds near you, and now and then one that matters.
- **The truck is the main instrument.** You hear how it is doing before you see it: pulling, coasting, coughing, creaking.
- **The tiger is always there.** Breath when calm, paws and growls when restless, then the cage. Going silent is its warning.
- **Hero sounds are rare.** A soft thud, then a held steel note arriving after it. Notes A and E only, so they fit the music. Never two at once, at least 20 seconds apart, except `hero_wrong` and `hero_delivered`. Each one tells the music, which makes way (MUSIC.md, rule 8).
- **Voices keep 300 Hz to 3 kHz.** A bed that is loud there is wrong.

## Loudness
Files are saved at the level they play at: volume 1 is right in the mix, on a bus at 0 dB. Loops are measured whole, single sounds by their loudest tenth of a second (LUFS). Peaks stay under -1.5 dB.

| Level | What |
|---|---|
| -43 to -37 | Rooms, air, tyres on tar, a coasting engine |
| -36 to -29 | Tyres on dirt, the engine, steps, breath, ticks |
| -28 to -22 | Creaks, knocks, handling, keepers, small impacts |
| -21 to -16 | Doors, falls, punches, growls, horn, hero sounds |
| -15 to -11 | Crash, roar, lunge, slam, burst: rare |

Friends' voices sit at about -18. The driving bed as a whole sits at about -31 dBFS.

## Rules for playing
- **Takes:** never the same one twice running; pitch moves 6% (2% for horn, hero and keepers).
- **Heard to:** near 15 m, middle 40 m, far 150 m, all: everywhere at one level. High notes fade first with distance.
- **Priority:** 3 is never cut, 2 cuts 1 and 0, 0 is dropped first. Not more than 3 of one id at once.
- **Inside the cab** everything outside is duller (low-pass at 1.5 kHz) and 6 dB down. What the truck itself does isn't outside; its own loops are 3 dB louder for whoever is out of the cab.

## The sounds
**Bold**: the 25 that matter most (a family, like the engine or the keepers, counts as one). Takes: how many files; "loop" repeats. Levels and recipes: `audio/tools/build.py`.

### Truck
| Id | When | Takes | Heard to | Priority |
|---|---|---|---|---|
| **engine_idle, engine_low, engine_mid, engine_high** | Crossfaded by revs; made at 33, 70, 105, 140 firings a second (660 to 2800 rpm), pitch follows revs between them, and wanders by 2%; up to 1.4 times as loud under full load | loop | far | 3 |
| engine_coast | Fades in as the foot comes off; the pulling loops drop 9 dB | loop | middle | 2 |
| **engine_start** | The key, when it catches: on Play, and when somebody takes the wheel of a truck left standing | 3 | far | 3 |
| engine_fail | The key, no gas or too hot: every 4.5 s while he keeps his foot down (only he hears it) | 3 | middle | 3 |
| engine_stop, engine_cough | Switched off, also 2.5 s after the driver has got out at a stop (the rules know nothing of it): so a stop is quiet enough to hear; running dry | 1, 3 | middle | 3 |
| gear_shift, gear_grind | A change; a change under load, 1 in 8 | 4, 3 | near | 1 |
| handbrake_on, handbrake_off | The lever | 2, 2 | near | 2 |
| brake_squeal | Braking hard below 6 m/s | 3 | middle | 1 |
| **horn_tap**, horn | A tap under 0.3 s; held | 3, loop | far | 3 |
| **truck_door_close**, truck_door_open | A door | 3, 3 | middle | 2 |
| **wood_creak** | The body twists: turning, leaning, climbing; every 4 to 12 s | 7 | near | 0 |
| **body_knock** | A wheel hits a bump; level by how hard | 8 | near | 1 |
| load_slide | A big thing slides on the bed | 4 | near | 1 |
| radiator_hiss, radiator_burst | Too hot; it blows | loop, 1 | middle, far | 2, 3 |
| water_pour | Whatever runs out of a can, a jug or a bottle | loop | near | 1 |
| metal_tick | Engine off after a drive: fast, then slower for 40 s | 7 | near | 0 |
| **truck_crash** | A hard hit | 3 | far | 3 |

### Trailer
| Id | When | Takes | Heard to | Priority |
|---|---|---|---|---|
| **hitch_clank** | Slack taken up: pulling off, braking, bumps | 5 | middle | 1 |
| hitch_off, hitch_on | It comes loose; hooked up | 2, 1 | far, middle | 3, 2 |
| trailer_rattle | Rolling; level by speed | loop | middle | 1 |
| trailer_creak, chain_swing | Leaning; after a jolt | 5, 5 | near | 0 |

### Road (loops: level and pitch by speed, made at 15 m/s)
| Id | When | Takes | Heard to | Priority |
|---|---|---|---|---|
| **tyres_road, tyres_dirt**, tyres_sand | By what is under the wheels | loop | middle | 2 |
| tyres_planks, bridge_groan | On the bridge; when the load on the bridge shifts | loop, 3 | far | 2 |
| tyres_skid, gravel_spit | Wheels slide; a spin or a hard turn on dirt | loop, 3 | middle | 1 |

### Tiger
| Id | When | Takes | Heard to | Priority |
|---|---|---|---|---|
| tiger_breath | Calm | loop | near | 1 |
| tiger_chuff | Calm and fed; rare | 4 | near | 1 |
| tiger_step | Pacing; each paw | 4 | near | 1 |
| **tiger_growl** | Restless: every 6 to 15 s, closer together as it worsens | 6 | middle | 3 |
| tiger_hiss, **tiger_snarl** | Somebody too close; angry | 4, 5 | middle | 3 |
| **tiger_lunge** | It leaps, after 2 to 4 s of silence | 4 | far | 3 |
| **tiger_roar** | Out of the cage, or alone at the top of its anger; at most one a minute | 4 | far | 3 |
| tiger_swipe, tiger_eat | A paw through the bars or at somebody; meat | 3, 4 | middle, near | 2 |

### Cage
| Id | When | Takes | Heard to | Priority |
|---|---|---|---|---|
| **cage_rattle, cage_slam** | It shakes the bars; it throws itself at them | 4, 4 | middle, far | 2, 3 |
| cage_bolt, cage_door | Worked by hand | 3, 2 | middle | 2 |
| **cage_burst** | The door gives | 2 | far | 3 |
| **cage_slide** | The cage goes off its place on the trailer: from the first creep, louder and higher as it speeds up | loop | middle | 3 |
| strap_on, strap_off | Ratchet; let go or snapped | 2, 2 | middle | 2 |

### People
| Id | When | Takes | Heard to | Priority |
|---|---|---|---|---|
| **step_ground, step_wood**, step_floor | By what is underfoot; your own 4 dB down | 8, 7, 4 | near | 0 |
| land, land_wood | A jump ends | 3, 3 | near | 1 |
| **fall_ground, fall_wood** | A body hits; level by speed | 4, 5 | middle | 2 |
| grunt_effort, grunt_hurt | Dragging, lifting or pushing something heavy, every 3.5 to 7 s; hit hard, 1 in 2 | 5, 5 | near, middle | 1, 2 |
| climb, drag_out | Up the side; taking hold of a friend who is out | 4, 1 | near | 1 |
| jump | He pushes off: a scuff and his clothes | 4 | near | 0 |
| **keeper_gas, keeper_mechanic, keeper_diner, keeper_stall, keeper_buyer** | A keeper speaks | 5 each | near | 2 |
| keeper_gas_angry and the same for the other four | He shouts: stolen from, or while he is after somebody. The same voice, higher and strained | 4 each | middle | 2 |
| broom_swing, broom_hit | He swings his broom; it lands on somebody (over the punch) | 3 each | middle | 2 |

### Things (by what they are made of; soft or hard by speed; nothing under 0.6 m/s)
| Id | When | Takes | Heard to | Priority |
|---|---|---|---|---|
| wood_soft, wood_hard; metal_soft, metal_hard | Crates, planks; tools, wheels, barrels | 4, 5; 4, 5 | near, middle | 0, 1 |
| wood_break, egg_break, pill_scatter | It breaks: a crate or a bridge plank, an egg, the jar of pills | 3 each | middle, near, near | 2, 1, 1 |
| glass_clink, glass_break | Jars, bottles | 4, 3 | near, middle | 0, 2 |
| soft_hit, meat_slap, hay_drop | Sacks and seats; meat; bales | 4, 3, 2 | near | 0 |
| jerry_slosh | A gas can or a water jug with something in it, picked up or pouring | 3 | near | 0 |

### Hands
| Id | When | Takes | Heard to | Priority |
|---|---|---|---|---|
| grab, throw | Taking hold; letting fly | 4, 4 | near | 0 |
| **punch**, shove | A blow that lands | 5, 3 | middle | 2 |

### World
| Id | When | Takes | Heard to | Priority |
|---|---|---|---|---|
| **wind_flats**, wind_canyon, wind_ledge | One of the three, by the kind of road; 6 s crossfade; up to 1.6 times as loud for whoever stands still | loop | all | 3 |
| **wind_ride** | Air round your ears by speed; louder on the bed, almost none in the cab | loop | all | 2 |
| wind_gust | Every 20 to 60 s in the open | 3 | all | 0 |
| dust_devil, stampede | The events | loop | far | 3 |
| cattle_moo | The herd, standing or running | 4 | far | 1 |
| thunder_far, bird_hawk, bird_raven | Far off; one of them every 60 to 180 s, never while the tiger is angry | 3, 2, 3 | all | 0 |
| insects_dusk, flies | Evening; round meat and the scrapyard | loop | all, near | 0 |

### Stops
| Id | When | Takes | Heard to | Priority |
|---|---|---|---|---|
| shop_bell, shop_door | Not used: the shops have doorways, no doors | 3, 3 | near | 1 |
| fridge_hum, neon_buzz, sign_squeak | The rooms, the signs in the wind | loop, loop, 3 | near | 0 |
| tin_creak, spanner_chime | The scrapyard: every 8 to 25 s, more in a gust; no music there | 3, 5 | middle | 0 |
| pump_run, pump_ding, nozzle | Filling up; full; hung up | loop, 1, 3 | near | 1 |
| coins, money, till | Paid; earned; a sale closed | 2, 3, 1 | near | 1 |
| wrench | Repairs | 4 | middle | 1 |

### Beer and pills
| Id | When | Takes | Heard to | Priority |
|---|---|---|---|---|
| bottle_open, gulp | He starts on a bottle; it is empty | 3, 3 | near | 1 |
| burp, hiccup | 1 in 3 after a bottle; drunk, on `beer`'s own moments | 3, 3 | middle | 1 |
| pill_rattle, pill_swallow, bite | The jar; one goes down; eating | 3, 3, 4 | near | 1 |
| pill_small_on, pill_small_off | He shrinks; he grows back | 1, 1 | near | 2 |
| step_small | His steps while small, instead of the others; about twice as often | 6 | near | 0 |
| pill_float_on, float_hover, pill_float_off | His feet leave the ground; while he hangs there (fade in 2 s); he drops, 1.3 s, then `fall_*` | 1, loop, 1 | near | 2 |
| pill_strange_on, pill_strange_off | Only he hears them, before and after the filter on everything | 1, 1 | flat | 2 |
| pill_legs_on | His legs run off with him; then his own steps, faster and up to 15% higher | 1 | near | 2 |
| pill_places_on | He and somebody near, or the tiger, are in each other's place; heard at both ends. The air is sucked in, a pop, and the note | 1 | near | 2 |
| pill_swapped_on, pill_swapped_off | Both who swapped | 1, 1 | flat | 2 |

A pill's accent is a small hero sound: one steel gesture on A and E that does what the pill does. He hears it flat, friends hear it from him. They don't count towards the hero sounds' 20 seconds.

### Hero sounds and the interface
| Id | When | Takes | Heard to | Priority |
|---|---|---|---|---|
| **hero_start** | The truck first pulls out | 1 | all | 3 |
| hero_arrive | The truck has stood at a new stop for 5 s; never over the results | 1 | all | 3 |
| **hero_wrong** | The cage opens, the trailer is loose, somebody is left behind | 1 | all | 3 |
| **hero_delivered** | The tiger is handed over | 1 | all | 3 |
| hero_lost | The trip is over | 1 | all | 3 |
| hero_ghost | You wake as a ghost | 1 | all | 3 |
| photo | The camera | 2 | near | 2 |
| ui_hover, ui_click, ui_back, ui_open, ui_close, ui_deny | The interface: a fingernail or a knuckle on painted planks, never a beep | 1 to 3 | flat | 0 to 2 |
| outfit_change | Somebody puts something else on, in the start menu | 4 | flat | 2 |
| score_tick, score_sum | A line of the results comes in; the sum | 4, 1 | flat | 2 |
| photo_land | The snapshot falls onto the board | 1 | flat | 2 |

## Making and checking
- `audio/.venv/bin/python audio/tools/build.py [group or id]` makes them; `check.py` doubts them (clips, seams, late starts, repeated takes, wrong length or pitch for the name) and draws `audio/src/sheets/`; `credits.py` writes `audio/CREDITS.md`; `scenes.py` mixes three moments into `docs/pictures/sound/`.
- **The old film tapes begin with a man reading a label, and are often spliced loops.** Look at the sheet before using a new recording.
- Only CC0, public domain, or CC-BY with credit. Never from a game, film or video.

## Not decided yet
- The owner has heard the first mixes and wants no changes (2026-12-27). What was made since, and the mix in the game, are measured, not judged.
