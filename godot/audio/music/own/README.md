# Your own tracks
Drop `.ogg` files in here and they play on the truck's radio, on a station of their own: the last one on the dial, in the order of their names. With no files in here, that station does not exist.

- **Ogg Vorbis only.** To convert anything: `uv run audio/music/own.py "/path/to/song.mp3"` makes the .ogg, at the radio's loudness and with its speaker sound, and puts it here.
- A file dropped in without that also plays: its name does not end in `_radio`, so the game gives it the speaker sound itself, but it may be louder or quieter than the rest.
- **They stay on this Mac.** Git ignores them, and a build that goes to other people must leave this folder out. Friends in the same game don't hear them: their radio gives static on that station.
