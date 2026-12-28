# Music

What plays, where, when, and why. Files: `godot/audio/music/`. How they are made: `audio/music/` (`tracks.py` is the list). Who made them: `audio/CREDITS.md`. How it works in the game: `docs/ARCHITECTURE.md` (Music). Every number: `godot/radio/radio_tuning.tres`.

**The idea:** the desert is quiet. Music has a place it comes from (a radio, a jukebox), or it is rare enough to be a gift.

## Rules
From measuring a two-hour PEAK run: music 13% of the time, in spells of 20 to 80 seconds, with 2 to 24 minutes between, no louder than the wind. It comes up by about 8 dB over 5 to 10 seconds and leaves over 15 to 20. Minecraft waits 10 to 20 minutes between pieces (its wiki). Over an hour of The Long Drive had almost none.

1. **Silence is the normal state.** With the radio off, about a tenth of a run has music: two pieces at most, and one of them is the sunset's.
2. **Music from a thing beats music from nowhere.** A radio or jukebox playing within earshot: nothing else may start.
3. **A rare piece waits 4 to 7 minutes** after the last music of any kind (a run is 15 to 20 minutes), and a run has one at most. **The sunset has a piece of its own**, which comes once whatever the wait says.
4. **It comes in under the wind and leaves unnoticed:** 8 seconds in, 15 out. Nobody should be able to say when it began.
5. **Quiet:** a rare piece sits level with the wind, 10 dB under a voice. The radio in the cab is 6 dB over the engine at cruise (turned down, just under it), never over a friend. The files are louder than that on purpose: rare pieces are at -24 LUFS and play at about -27, the rest at -18. The world's bed is at -36 to -30, big hits at about -14 (sound effects).
6. **Never over a crisis.** Someone down or left behind, the statue off the rig, the trailer off, the truck on its side: a rare piece leaves within 4 seconds and its wait starts again; the sunset's waits for as long as the sun is there. The radio does not stop: a cheerful tune over a disaster is the joke, and somebody has to reach over and turn it off.
7. **Voices win.** When anybody near you speaks, music drops 9 dB in 0.2 s and comes back over 2 s. Not further: pumping is worse than music.
8. **Never a sting.** Big moments belong to the sound effects' hero sounds. For 20 seconds around one, no rare piece starts, and one that is playing leaves within 4 seconds: the hero sounds are on A and E, most of the rare pieces are not.
9. **Not in every place.** Two of the six places have music. That is why you notice it.
10. **It goes on without you.** Stations and jukebox run on a clock, not from the start each time.

## The radio
Two knobs on the dash. Whoever sits in the cab turns them: look at one and press use. The left one is on, turned down, off; the right one goes to the next station. It is off when a run starts; in the menu, where the crew sits on the parked truck, it plays turned down, and can be turned off there too.

| Station | What it is | Tracks |
|---|---|---|
| **Old Hundred** | Fiddles, a banjo, two singers, a harmonica. Records from 1922 to 1925, with their crackle | 6 |
| **Low Sun** | Twang: slide, lap steel, tremolo, a garage band | 6 |
| **The Night Shift** | Hawaiian steel guitars, 1916 to 1922, in the middle of a desert; between them two uneasy guitar pieces. The host has not slept since Tuesday | 6 |
| *(yours)* | Whatever is in `music/own/` | |

- **Order:** 1 to 6, round and round, with a host (`host_<station>_1`, `_2`) after every second track. He talks nonsense: a public domain reading cut into syllables and shuffled.
- **The clock:** a station's place is worked out from the run's time and a number the host drew, so every machine is at the same bar with nothing sent but "station 2". Retuning lands in the middle of a song.
- **Retuning:** `tune_1..3` at once; the old station gone in 0.2 s; `static` alone for 0.4 to 1 s; the new one up over 1 s as the static goes. Switching on: `switch`, 1 s of static, then the same. Off: `switch`, silence at once.
- **Reception:** a number from 0 to 1. Open flats 1, hills 0.85, canyon 0.2 to 0.6 and moving slowly, the ravine 0. The music falls by up to 14 dB while `static` rises from barely there to level with it. Never the same in two canyons, never a clean cut. No stretch is silent for more than about 20 seconds.
- **Where it is heard:** from the dashboard. Clear in the cab, a murmur on the deck behind it, only the tune on the trailer, nothing at 25 m.
- **The speaker is in the files,** not an effect in the game: mono, nothing under 200 Hz or over 4.6 kHz, a honk at 1.1 kHz, a little overdriven. A speaker distorts what it is fed; an effect on a bus would sit after the distance and change with it. It also costs nothing while playing, and halves the files.

## The places
| Place | Music | Why |
|---|---|---|
| Diner, "Not Bad" | **The jukebox**, two pieces with 20 to 60 s of nothing between them | The one place to sit down. Through the walls you hear only its middle; the bass arrives at the door |
| Stall, "Totally Legal" | **A pocket radio** under the parasol: a cheerful French cha-cha lesson, once every few minutes | One shady man, fireworks, and a dance class |
| Gas station, "Last Drop" | None | Its fridges hum. The first stop should feel empty |
| Scrapyard, "Mostly Fixed" | None: tin creaking, a wind chime made of spanners (sound effects) | Hammering is its music |
| Start, "Scenic View" | None | You hear the desert before anything else |
| Buyer, "Nothing To See Here" | None | It should be too quiet. The score is a hero sound's job |

- About half the time a place's music is already silent when you arrive, and stays so for that visit.
- **Walking up:** full at 4.5 m. Beyond that it falls by about 5 dB each time the distance doubles, more gently than real sound, so that it can be followed from the road. Behind walls it also loses 2 dB, its bass and everything over 900 Hz; the doorway gives them back over the last 3 m. Gone at 45 m.

## The rare pieces
Six, 38 to 67 seconds: one electric or acoustic guitar each, with a lot of air. In stereo, from nowhere. Five are ordinary; one is the sunset's.
- **An ordinary one, once a run:** driving for half a minute or more, over 5 m/s (the road is rough: faster is rare), between a fifth and 0.7 of the day (past half the chance doubles), radio off, nobody speaking for 10 seconds, no place within 300 m. Then one chance in three, asked every half minute. Many runs have none.
- **The sunset's (`rare_4`, the longest, and it comes in slowly):** it begins when the day reaches 0.78, wherever the truck is, whether it drives or stands and whoever talks: the day's end is everybody's. Only a crisis, a radio or jukebox within earshot, or a hero sound in the last 20 seconds make it wait, and at 0.83 it is too late: it must be over before the note of dusk (0.9; `hero_dusk`, SOUND.md). From 0.7 on no ordinary piece starts, so the quiet before it is real.
- **At night, none.** The night is the wide quiet, and the buyer is leaving.
- Every player hears the same piece at the same moment: the host decides.
- The day is what `TripMusic` tells `RarePieces` (`moment.day`: 0 midday, 1 night).

## Not decided yet
- Whether a passenger on the deck should be able to reach the radio through the cab's back window.
