# Road Rats

A working title. Up to four players online ride an old open-back truck across a desert, in first person, to deliver a caged tiger. Made in Godot for PC. A first version, to try the idea: one whole run, start to delivery, about 15 minutes.

**To play:** open `godot/project.godot` in Godot 4.8 and run it. With friends: [docs/PLAYING_TOGETHER.md](docs/PLAYING_TOGETHER.md).

| Folder | What's in it |
|---|---|
| `docs/` | [`CHARTER.md`](docs/CHARTER.md) (what the game is), [`ARCHITECTURE.md`](docs/ARCHITECTURE.md) (how it is built), the look, the sound, the music; `pictures/` |
| `godot/` | The game |
| `art/` | Sources of the models made in Blender |
| `audio/` | How the sounds and the music are made, and [who made the recordings](audio/CREDITS.md) |
| `tools/` | Scripts: `test.sh`, `check.sh`, `godot.sh`, `shot.sh`, `film.sh`, model and audio makers |

## Rights
The repository can be read by anyone, but it is not open source: no licence is given for the game's code, models, pictures and words. Other people's work in it keeps its own terms:
- **Sounds and music:** each recording with its source and licence (CC0, public domain, CC BY) is in [`audio/CREDITS.md`](audio/CREDITS.md).
- **Fonts:** Fredoka and Lilita One, SIL Open Font License 1.1 (`OFL-*.txt` beside them in `godot/`; the copies in `art/` are the same file).
- **GodotSteam** (`godot/addons/godotsteam/`): MIT (`license.md`). It comes with Valve's Steamworks library, under Valve's terms.
