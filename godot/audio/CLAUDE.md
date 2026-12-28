# audio: rules for Claude
Sound and music. Details: `docs/ARCHITECTURE.md` (Audio), `docs/SOUND.md` (every sound), `docs/MUSIC.md`.
- Everything audible except voice goes through `Audio`. No `AudioStreamPlayer` anywhere else.
- Less is more: a sound that isn't in `docs/SOUND.md` isn't needed yet. Beds stay quiet, dark and without a steady tone, and out of 300 Hz to 3 kHz, where the voices are.
- **What the screen doesn't show is heard:** how loose a part is (its rattle), how loose the statue is (rope, marble on the deck), how spent somebody is (his breath), the hour (the air). Before taking one of these away or making it quieter, ask what tells the player now.
- What happens in a system is made audible in `wiring/`: one part for each system, which listens to signals and never changes the game. If a signal is missing, ask the system's owner for it, and until it is there ask for it with `has_signal` and stay silent.
- A bump, a knock or a rattle is as loud as what really happened (a wheel's hit, a part's looseness), never dice where the game knows better.
- Only this machine hears a call: play it where the event reaches every machine.
- Levels are in the files. Change a file's recipe (`audio/tools/build.py`, `sounds_*.py`) before turning a sound up or down in code. Other numbers: `audio_tuning.tres`, `wiring/wiring_tuning.tres`.
- A made sound that reads as a beep or a burst of noise is worse than none: layer it and look at its picture (`audio/tools/check.py`, `audio/src/sheets/`).
- After a change to the mix, record it (`wiring/sound_film.tscn`: `--moment=drive|rough|stop`, `--day=`) and measure it. While driving: about -31 dBFS, rising and falling, no clipping. Nobody has ears here: say so in what you report.
- Check: `tools/test.sh --only=audio`.
