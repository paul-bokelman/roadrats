# audio: rules for Claude
Sound and music. Details: `docs/ARCHITECTURE.md` (Audio).
- Everything audible except voice goes through `Audio.play`, `Audio.loop`, `Audio.music`. No `AudioStreamPlayer` anywhere else.
- A sound is a file in `assets/audio/` made by `tools/make_audio.py`, found by its file name. A test fails if code plays an id that doesn't exist.
- Only this machine hears a call: play it where the event reaches every machine.
- Don't add a sound nothing plays: a test (`test_conventions.gd`) fails for a file no code plays. Its list of exceptions waits for the player: it only gets shorter. Numbers: `audio_tuning.tres`; mix: `bus_layout.tres`.
- Check: `tools/test.sh --only=audio`.
