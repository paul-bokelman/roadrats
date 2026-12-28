# radio: rules for Claude
All music in a run: the truck's radio, the music of the stops, the rare pieces. What plays when and why: `docs/MUSIC.md`; how it works: `docs/ARCHITECTURE.md` (Music).
- Music comes from a thing (`MusicSource`) or is rare (`RarePieces`: one ordinary piece a run at most, and the one kept for the sunset). Never start any other; big moments are the sound effects' hero sounds.
- What plays follows from `MusicClock` and the run's seed (`Programme`), so only the knobs are sent. Never start a piece from its beginning because somebody arrived.
- Nothing here knows the run: `game/trip/trip_music.gd` tells it about reception, the time of day, crises and voices.
- The files and what plays them are in `audio/music/`; `AudioStreamPlayer`s belong there. New music: `audio/music/tracks.py`, and its credit in `audio/CREDITS.md`.
- `audio/music/own/` holds the owner's tracks. They are in no build and in no commit.
- Numbers: `radio_tuning.tres`.
- Check: `tools/test.sh --only=radio`, `tools/net_smoke.sh radio`, and listen to a film (`radio/film/`).
