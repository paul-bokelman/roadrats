# What makes PEAK's sound work

From two public longplays without commentary (solo 2:09 h, co-op 1:57 h), one compilation with voices, and a little of RV There Yet? and Dear Passengers. 32 clips, cut and measured by `tools/study_clips.py` (the times are in it). The videos and clips stay on this Mac, are never committed and never used in the game.

**How it was heard:** by measurement (level over time, spectrogram, stereo width, tones) beside pictures of the same second. Nobody has listened with ears; what a sound *is* was read from the picture and is a guess where marked (?). The recordings are compressed, so the top end above 10 kHz can't be judged.

## The numbers
| | PEAK solo | PEAK co-op | RV There Yet? |
|---|---|---|---|
| Quiet, middle, loud 5 seconds (dBFS) | -35, -31, -27 | -37, -32, -27 | -48, -38, -24 |
| Sounds a minute over 6 dB above the bed | 36 | 33 | 41 |
| over 10 dB | 8 | 6 | 23 |
| over 15 dB | 1.5 | 1.4 | 12 |
| over 20 dB | 0.3 | 0.3 | 7 |

## Principles
1. **A quiet bed and very few loud things.** Something stands 15 dB over the bed only one and a half times a minute, 20 dB once in three minutes. That is why a fall hurts. (`beach_quiet`, `climb_scrapes`)
2. **The bed is dark.** Three quarters of its energy is under 250 Hz and next to nothing above 3 kHz. It is felt more than heard and leaves the whole voice band empty. (`beach_quiet`, `kiln_quiet`)
3. **The bed breathes.** It rises and falls by 6 to 10 dB over 20 to 30 seconds: waves, gusts. It never sits still, and never changes fast. (`beach_quiet`, `storm_swell`)
4. **Danger comes as weather.** A storm is the same bed swelling by 10 to 15 dB in two seconds, or over ten, then taking 40 to leave. No alarm, no music sting. (`blizzard_start`, `storm_swell`)
5. **A big moment gets one accent:** a soft low thud (under 80 Hz, 60 ms attack, over in a second), and out of it one or two long held notes that swell in *after* it and fade over 5 to 10 seconds. About 10 to 18 dB over the bed, no louder than a fall. (`summit_title`, `caldera_title`, `alpine_title`)
6. **Accents are rare.** Reaching a new region is the only one that always comes: five or six in two hours. Everything else is left to the players. (`summit_title`)
7. **Hurt is short, dry and dull.** 25 to 28 dB over the bed, there in 60 ms, gone in 0.2 to 0.3 s, all body and hardly any top (-25 dB above 3 kHz). No tail, so the silence after it is the joke. (`fall_hurt_1`, `fall_hurt_2`, `fall_coop`)
8. **Only big, far things have tails.** Bursts and booms ring for 2 to 4 s and the high part dies first, so distance and size are heard as darkness and length. (`bursts_two`, `burst_friend`, `low_booms_rain`)
9. **Hands and feet are tiny and constant:** 5 to 10 dB over the bed, 50 to 150 ms, never the same height twice. They carry the rhythm of what you do. (`climb_scrapes`, `slip_fall_small`)
10. **One bright thing at a time.** Highs are saved for what you just did (a case opens, a coconut cracks); nothing else is up there, so it is crisp without being loud. (`coconut_crack`, `luggage_open`)
11. **Voice owns the middle.** 300 Hz to 3 kHz is empty in the world, so voices sit 10 to 15 dB over everything without anything having to duck. (`friend_falls`, `friend_far_voice`)
12. **Beds are wide, things are narrow.** Wind and water are nearly uncorrelated left to right; a fall, a case, a hand is a point. (`beach_quiet` -3 dB of side, `luggage_open` -10)

**What to take from RV There Yet?** Its engine sits at 80 to 250 Hz and moves by 12 dB with the throttle; off the throttle it nearly vanishes (`rv_engine`). Its many loud knocks (12 a minute) are what a loose vehicle needs, and what makes it tiring over an hour. Ours sits between: the truck may knock, the desert may not.

## What it means for us
- Desert and wind at the bottom, dark and slow. Engine 80 to 300 Hz, leaving when the foot does. The tiger is the one thing allowed to be both loud and long.
- Every sound that isn't a hero must work at 5 to 10 dB over the bed.
- Heroes: thud, then a held note. Five in a run, no more.
- When in doubt, take out the top, shorten the tail, or drop the sound.
