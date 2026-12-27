# audio: rules for Claude
Sound and music. Details: `docs/ARCHITECTURE.md` (Audio), `docs/SOUND.md` (every sound), `docs/MUSIC.md`.
- Everything audible except voice goes through `Audio`. No `AudioStreamPlayer` anywhere else.
- Less is more: a sound that isn't in `docs/SOUND.md` isn't needed yet. Beds stay quiet, and out of 300 Hz to 3 kHz, where the voices are.
- What happens in a system is made audible in `wiring/`: one part for each system, which listens to signals and never changes the game. If a signal is missing, ask the system's owner for it.
- Only this machine hears a call: play it where the event reaches every machine.
- Levels are in the files. Change a file's recipe (`audio/tools/build.py`) before turning a sound up or down in code. Other numbers: `audio_tuning.tres`, `wiring/wiring_tuning.tres`.
- After a change to the mix, record it (`wiring/sound_film.tscn`) and measure it. While driving: about -31 dBFS, no clipping.
- Check: `tools/test.sh --only=audio`.
