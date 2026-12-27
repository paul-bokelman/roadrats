# Road Rats: Architecture

How the code is organised and how things get added. The [charter](CHARTER.md) says what the game is; this says how it is built. Only what exists is described: whoever adds a system adds its section, and keeps it true and short.

## Principles
1. **One system per job.** Everything shares it. Extend the shared system; never build a second one beside it.
2. **Content is data.** One file per thing. No balance number lives in code.
3. **Multiplayer first.** Every system works for 1 to 4 players, with the host deciding.
4. **Performance is a requirement**, on a basic laptop.
5. **Delete what isn't used.** Git remembers it.

## Folders (`godot/`)
| Folder | Holds |
|---|---|
| `core/` | `App`, settings, saves, content registry, building blocks |
| `game/` | Joins the systems into the game: the session, going from place to place. For now one empty place |
| `rules/` | A run's rules: the way, the crew, the truck, the tiger, money, the score. No scenes |
| `net/` | Who is connected and how messages travel; voice. `addons/godotsteam/` is the Steam plug-in |
| `kit/` | Models and ready-made pieces |
| `look/` | The look: light, sky, haze, materials, palette, and the lab to judge them in |
| `sets/` | `SetKit`, for places drawn by hand in code, and `Gfx`, their light by graphics level |
| `ui/` | The UI kit, the theme, screens and HUD |
| `audio/` | Sound and music. The files are in `assets/audio/` |
| `tests/` | The test runner, pictures and films (tests themselves sit next to the code they test) |

Outside the game: `tools/` (scripts), `art/` (sources of models), `docs/`.

**A new folder** in `godot/` needs a `CLAUDE.md` with its rules (a test asks for it) and a line above. The tests then check its code by themselves; what it alone may do gets a line in `tests/test_boundaries.gd`:
- reads the player's buttons: `READS_INPUT`
- builds meshes in code: `BUILDS_MESHES`, with the reason
- owns a group: a line in `test_groups_belong_to_one_class`

## Conventions
- **Names:** `snake_case` files and folders, `PascalCase` classes and nodes. A scene and its script share a name and a folder.
- **Types:** every variable, parameter and return value is typed.
- **Size:** a script over about 400 lines is doing two jobs. Split it.
- **Wiring:** children emit signals, parents call down. Nothing reaches across the tree by path.
- **Autoloads:** only `Settings`, `Audio`, `Net`, `App`, in that order. Shared helpers are static functions on a named class.
- **Comments:** say what a thing is for, briefly. No history.

## Physics layers
`Layers` (`core/layers.gd`) names them: `WORLD`, `PEOPLE`, `THINGS`, `TRUCK`, `DECK`, `ANIMALS`, `PEOPLE_ONLY`. Use the names, never a bare number.

## Content
Every piece of content is a `Def`: one `.tres` file named after its id, in its kind's `defs/` folder. `Content.all(&"stop")` and `Content.find(&"stop", &"gas_station")` find them by folder; there is nothing to register per piece. **A new kind** is one line in `Content.KINDS` and a class `<Kind>Def` extending `Def` in its own system's folder. There are no kinds yet.

**Numbers** that aren't content (speeds, costs, timings) live in a typed `*_tuning.tres` next to the feature that uses them.

## Building blocks (`core/components/`)
Small nodes added as children of the thing they describe. `Component.of(hit, Interactable)` finds one from wherever a ray landed; `Component.distance(from, block)` is how far the nearest part of the thing is.

| Block | Means |
|---|---|
| `Interactable` | A player can use it (door, switch, wheel) |
| `Carryable` | A player can pick it up, carry and throw it; `drag_only`: only dragged and shoved |
| `Punchable` | A player with empty hands can hit it |
| `Ladder` | It can be climbed: where its foot is, how high, how wide |
| `Synced` | Its parent's state is sent to the other machines (`net/`) |

`Glow.on(thing)` puts a warm sheen on what this machine's player could take. **They only describe:** the player who looks, carries and climbs isn't there yet.

## Game flow
- `App` holds where the game is (`App.place`) and passes requests on (`play_solo`, `join`, `to_menu`); `Game` (`game/game.gd`) does the work. Boot and tests call `App.begin()`. A scene started on its own has no `Game`, and then the `App` calls do nothing.
- `Game.PLACES` lists the places by id. The host calls `Game.go(id)`; every machine builds the same scene, named `Place`, and says it is ready.
- **To plug in the real flow:** a start menu in `to_menu()` and boot; players in or after `_on_place_requested`; news in `_tell` (now the log, unless a screen is open) goes to the HUD.
- Boot goes straight into `empty_place`, alone, unless the command line hosts or joins.

## Run rules (`rules/`)
`Run` holds one delivery and decides everything the charter states. It knows no scene, no physics and no network. It isn't wired into `App` yet.
- **Start:** `Run.start(route, ids, seed, RunTuning.standard())`. The road makes the `RunRoute`: a list of `RunRoute.Place.stop(kind, title, metres)` and `.event(...)`, in order, from the start stop at 0 to the buyer.
- **Only the host changes it**, by its calls. One the rules don't allow returns false and changes nothing. On `changed` the host sends `to_data()`; the others `apply_data()` it. Every signal comes on both: listen there, never compare states yourself.
- **Read** `stage`, `cash`, `last_stop`, `run.truck` (`gas`, `heat`, `engine_runs()`, `lost_parts()`), `run.tiger` (`mood()`, `door_open`, `straps`, `cage`), `run.person(id)` (`state`, `is_left`, `toughness()`, `drunk()`, `pill`) on any machine. Never change them.
- **Report**, about ten times a second: `advance(delta, throttle, metres, on_foot)`. `metres` is where the truck is along the route; `on_foot` is {id: metres} for everybody not on the truck. From this come gas, heat, hunger, the stops, who is left behind, and the delivery.

| What happened | Call |
|---|---|
| Somebody is floored, dies | `knock_down(id, seconds)`, `die(id)` |
| Somebody comes, goes | `join(id)`, `leave(id)`. The record belongs to the id: the dead come back dead |
| The truck crashes, is poured into, falls | `hit_truck(speed)`, `pour_can()`, `pour_water()`, `truck_in_ravine()` |
| Meat lands in the cage | `throw_meat()`: feeds it, or lures it back in through an open door |
| Hands on the cage | `set_latch(on)`, `open_door()`, `shut_door()`, `undo_strap()`, `fasten_strap()` |
| The cage is knocked, slides off, is loaded, falls | `hit_cage(speed)`, `drop_cage(metres)`, `load_cage()`, `cage_in_ravine()`; the tiger alone: `tiger_in_ravine()` |
| Shopping | `buy(stop, item)`, `steal(stop, item)`: `gas` and `repair` work on the truck at once, the rest is a thing to hand over |
| Something is used up | `drink_beer(id)`, `swallow_pill(id)`, `eat(id)` |

- **Not kept here:** the things people carry. Whoever hands them out makes them, and takes one away when its call returns true.
- `turned_up(id)`: put his body beside the truck, before the next `advance`. It comes for somebody new, at the next stop, and when the whole crew was dead.
- `ended(ending)`: `RunEnding` has the `lines` (label, value, points), `total` and `rank`; after a failed run `loss` and lines without points.
- `keeper_angered(stop)` and `is_angry(stop)`: what the keeper does about it is his own system's work. The same goes for what a pill looks like.
- Numbers: `rules/run_tuning.tres`. `test_run_balance.gd` plays a whole run on them.

## Settings and saves
- `Settings` holds typed values that apply when they change. To add one: a variable with a setter, its name in `KEYS`, how it applies in `_apply`, and a row in the settings screen whose `key` is that name.
- `Save` writes versioned JSON; when the data changes, bump the version and add an upgrade. Tests use their own files, never the player's.
- What Low, Medium and High set: `core/graphics_tuning.tres` (a place's sun and air too: `apply_air`). The renderer is Forward+; a new player with integrated graphics that aren't Apple's starts in Godot's Mobile renderer ("Basic") after one restart, and anyone can switch (`core/renderer_choice.gd`). Basic lights a mesh with at most 8 spots and 8 omnis.

## Network
The host decides; clients ask. Solo is a host with nobody else. Gameplay code never mentions ENet or Steam.
- `Net.ask_host(self, &"ask_open")` runs on the host; the host answers with `Net.tell_all(self, &"open")`. `Net.asking` is who asked. Arguments are plain values, nodes, and arrays of these. Node paths must match on every machine: name whatever is created while playing.
- Things that move carry a `Synced` child (`Synced.make(player_id)`; without an id the host owns it); the parent has `net_state()` and `net_apply(state)`. Its owner sends changes 25 times a second; the others show them 0.1 s behind, gliding by an even clock: don't ease them again.
- `Net.go_to(place, data, joinable)` → each machine builds the place and calls `Net.place_ready()` → `place_started`. On `player_ready(id)`, tell a late joiner what has changed.
- A different build is refused before play: the commit and the uncommitted changes must match.
- Slots count from 0. `NetPlayer.key` says who somebody is each time they play (Steam id, or name).
- Voice: `Net.voice.speak_from(id, head)`. Its volume is the Voice bus.
- Lobbies are marked with `steam_key` (`net/net_tuning.gd`), this game's own.
- Test: `tools/net_smoke.sh [clients]`. With a friend: [Playing together](PLAYING_TOGETHER.md).

## Audio
Everything audible except voice goes through `Audio`.
- A sound is a file in `assets/audio/`, found by id (its file name): `sfx/` plays on the Effects bus, `ambience/` on Ambience, `music/` on Music. `name_1.ogg`, `name_2.ogg` are takes of `name`, picked at random.
- `Audio.play(&"land", position)` plays once; without a position it is flat. `Audio.loop(&"engine", truck)` repeats until its parent is freed: a loop needs a file of its own, which nothing else plays once.
- `Audio.music(&"road")` crossfades. A track with `_sus` and `_chase` files beside it has layers, brought in by `Audio.music_tension(0..2)`.
- Only this machine hears a call: in co-op, play the sound where the event reaches everyone.
- Numbers: `audio/audio_tuning.tres`; mix: `audio/bus_layout.tres`.
- There are only steps, landings, impacts and the interface's sounds; no music and no ambience.
- **To add a sound:** a builder and a table line in `tools/make_audio.py` or `audio_sfx.py` (loops also in `LOOPS`), `python3 tools/make_audio.py <name>`, `python3 tools/check_audio.py <name>`, `tools/check.sh --import`, then its id in `audio/test_audio.gd`. A test fails for a sound no code plays, and for an id played that doesn't exist.

## The look (`look/`)
What things should look like is in [ART.md](ART.md); this is how it works.
- **The air:** put one `look/desert_air.tscn` in a place: sun, sky, haze, tone mapping. `DesertAir.evening` goes from 0 (midday) to 1 (golden hour) and may change while playing. The two ends are `midday.tres` and `golden.tres` (`AirMood`). Never add another sun or `WorldEnvironment`.
- **Fill light** comes from the sky's shader: what it gives off (blue above, warm sand below) is not what is seen. It is redrawn only when `evening` changes.
- **Things** use `toy`, `cloth`, `rubber`, `paint`, `steel`, `chrome`, `wood`, `plaster`, `eye`, `glass`, `glow`, `wire` in `look/materials/`: one shader (`soft.gdshader`), colour from the vertices. `toy` also takes a colour per instance: `mesh.set_instance_shader_parameter(&"tint", Palette.PLAYERS[slot])`. `wood` needs UVs in metres, u along the grain; nothing else needs any.
- **Models from `art/`:** import with `import_script/path="res://look/dress.gd"`. A Blender material named `paint_door` gets `paint` with its own colour and picture.
- **The lab:** `tools/shot.sh /abs/out.png res://look/lab.tscn --from=.. --at=..`, with `--golden`, `--evening=0.5`, `--graphics=0`; `--day` and `--drive` for films; `--costs` for the graphics card's time.

**Land materials.** Vertex colours are plain sRGB (`Palette.SAND` as it is), normals smooth, sizes in metres. All are painted in world space: pieces join without a seam, and they are never for things that move.

| Material | Vertex colour | Alpha | UV |
|---|---|---|---|
| `sand` | The ground's colour there: `SAND`, `SAND_PALE`, `SAND_RED`, blended freely | 1 plain, 0 gritty | none |
| `rock` | `ROCK`, `ROCK_RED`, `ROCK_PALE` | 1 plain, 0 a paler worn edge | none. Layers lie level, flat tops get dust by themselves |
| `asphalt` | **What the sand beside it has**, alpha too | as `sand` | x: metres from the centre line (minus = left); y: metres along, running on from piece to piece |
| `dirt` | the same | the same | the same |

A road is one ribbon, 6 m to each side of its centre: 3.5 m of tarmac (`half_width`), a crumbling edge, then a shoulder that has turned into the sand by 5.3 m. So its outer edge is the terrain, if colour, height and normal agree there. `dirt` is hard for 2.6 m.

**What it costs** (graphics card, the lab at 1920x1080, Apple M5; a basic laptop is several times slower and starts on Low):

| | Low | Medium | High |
|---|---|---|---|
| Forward+ | 1.5 ms | 3.4 ms | 6.3 ms |
| Mobile ("Basic") | 1.0 ms | 2.2 ms | 2.8 ms |

Of Medium in Forward+: the sun's shadow 1.0, contact shade 0.4, bloom 0.35.

Low drops contact shade (SSAO), bloom, all but one piece of shadow, shadows past 45 m, and draws at 720 lines. The sun's shadow, the colours, sky and haze are the same everywhere.

## Models and the kit
Every model is a file made by a script, never drawn by game code. (The exception is `sets/`, drawn with `SetKit`.)
- **Source:** `tools/kit/<group>.py`, one `@piece("group")` function per model, built with `look.py` (shapes, bevels) and `palette.py` (colours); `m.solid(...)` adds collision. Blender writes the `.glb` and its piece `kit/<group>/<name>.tscn`, which is overwritten on every build: change the script. A piece that does something is declared with `scene=None` and its scene made by hand.
- **Look:** colour is in the vertices (alpha 1 plain, 0 on bevels, where edges wear); the materials are `look/materials/`, by name. What to make: [ART.md](ART.md).
- **Sizes:** metres, origin at the bottom centre, +Z is the front.
- **Budget:** `kit/kit_budget.tres`, held by the tests: triangles per group, at most 4 materials and 12 simple collision shapes, no shadows on small things, nothing per frame.

**To add a piece**, for example in `tools/kit/props.py`:
```python
from look import piece
from palette import ORANGE

@piece("props")
def barrel(m):
    m.cyl(0.3, 0.9, (0, 0, 0), ORANGE)
    m.solid_round(0.3, 0.9)
```
Then `tools/make_kit.sh barrel`, `tools/check.sh --import`, `tools/test.sh --only=kit`, and look: `tools/shot.sh /abs/out.png res://kit/props/barrel.tscn` (all of them: `res://kit/catalogue.tscn`). A new group is a new file there, a name in `Kit.GROUPS` and a line in the budget.

## UI (`ui/`)
1. **One kit.** Every screen is built from the kit's parts. No screen makes its own buttons, lists, sliders or panels.
2. **One theme.** Colours, fonts, sizes and spacing come from the theme, by name (`theme_type_variation`).
3. **Every input.** Every screen works fully with mouse, keyboard and controller, and shows the hints for the one in use.
4. **Quiet in play.** The HUD shows only what the player needs right now, as plain lettering without boxes.
5. **Readable** at 1280×720, over the darkest and the brightest place there is.

**The look** is painted signs: chunky capitals on brushed strips of matte paint. It is the foundation's until the owner decides on this game's own. It is kept in `ui/theme/`: `sign_painter.tres` (colours, lettering, shapes, movement), `ui_look.gd` (measures, timings), `ui_theme_maker.gd` (makes the four themes from them). After a change run `tools/godot.sh --headless --path godot --script res://ui/theme/save_theme.gd`.

| Part (`ui/kit/`) | For |
|---|---|
| `UiScreen` | The base of every screen: title, `content`, key hints, `push(scene)`, `say(message)`, `close()`, `closed` |
| `UiConfirm` | `UiConfirm.ask(screen, question, yes_text, yes, more)`. Starts on Cancel |
| `UiMenu`, `UiButton` | A list of choices: `items` is {id: text}, `chosen(id)`; one button |
| `UiSlider`, `UiToggle`, `UiChoice`, `UiKeyRow` | Rows of a settings list: `text`, `value`, `changed(value)` |
| `UiTextField`, `UiPanel`, `UiTabs` | A line to type in; what content sits in; pages of a long list |
| `UiHints`, `UiKey`, `UiKeyList` | What the buttons do, drawn for the device in use |
| `UiNotice`, `UiFade`, `UiLively`, `UiText` | Short messages, showing for a moment, how parts move, how values are written |

Names for `theme_type_variation`: labels `CountText`, `TitleText`, `HeadingText`, `QuietText`, `SmallText`, `KeyText`, `GoodText`, `WarningText`, `BadText`; panels `Shade`, `Cover`, `ScreenPanel`, `HudPanel`, `Row`, `RowLit`, `KeyCap`, `Dot`; spacing `TightColumn`, `WideColumn`, `WideLine`, `ScreenEdge`.

- `UiScreen.any_open()` says when the player's movement and looking should wait.
- **Screens there are:** pause, settings, join, invite. No start menu and no results yet.
- **Adding a screen:** a scene in `ui/screens/` that inherits `ui/kit/ui_screen.tscn`, with a script that extends `UiScreen`; kit parts under `Content`; always a way back for the mouse. `tools/test.sh --only=ui` opens it, walks it with the keys and tries every control; its longest words get a line in `ui/test_fit.gd`.
- **The HUD** (`ui/hud/`) knows no game rules; the game calls it: `show_prompt`, `hide_prompt`, `name_thing`, `show_held`, `show_carried`, `hide_carried`, `set_power`, `show_countdown`, `hide_countdown`, `say`, `set_member`, `remove_member`, `set_talking`. See it all in `hud_sample.tscn`. `LoadingCover` hides the game while a place loads.
- What a button does is one verb, a line each (`UiKeyLine.make("Drop", &"throw")`), always under each other.

## Tests and tools
- `tools/godot.sh <args>`: **always** start Godot through this. No window, never takes the keyboard, never more than four at once, counted together with the other game on this Mac (`~/.cache/ratz/godot_slots`).
- `tools/check.sh [--import] [scene]`: prints script errors. Use `--import` after adding a class, a model or any asset. The very first import of a fresh copy complains about files it is about to make: run it twice.
- `tools/test.sh [--only=part,part]`: runs the tests. `--only` matches file paths.
- `tools/net_smoke.sh [1-3 clients]`: real copies of the game play together over ENet.
- `tools/shot.sh /abs/out.png <scene>`: a picture of a scene. One without a camera is framed and lit; `--from=x,y,z --at=x,y,z` places the camera.
- `tools/film.sh /abs/out.mp4 <scene> [--seconds=4]`: the same as a film, 60 pictures a second of game time, with sound; beside it `/abs/out.png` shows eight moments of it, in order. For a closer look: `ffmpeg -ss 1.5 -i out.mp4 -frames:v 1 frame.png`.
- `tools/make_kit.sh`, `tools/make_audio.py`, `tools/check_audio.py`: models and sounds.
- `tools/play_host.sh`, `tools/play_join.sh`: for a person, with a window: see [Playing together](PLAYING_TOGETHER.md).
- A test is `test_<name>.gd` next to the code it tests and extends `TestSuite` (`check`, `eq`, `near`, `steps`, `seconds`, `until`). Every test starts clean (`CleanSlate`: put back there whatever new global state you add) and with the same random numbers. Wait in steps, never in real time.
- `sets/` is skipped by the convention tests, and tests in it aren't run: they go in `tests/`.
