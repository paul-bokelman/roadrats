# Playing together

Two ways. Both need the same version of the game on both computers.

## First, both of you
1. Install Godot 4.8 and get the project (see [Setup](SETUP.md)).
2. Be on the same branch, run `git pull`, and have no local changes in `godot/`.

The scripts below print your version and warn when something is off. If the versions differ, the game says so and doesn't connect.

## By address, over Tailscale
Tailscale is a free app that puts your computers on one private network.

1. Both install it from [tailscale.com/download](https://tailscale.com/download) and log in.
2. One of you invites the other to their network (Tailscale's website, Users, Invite), or shares their computer with them (Machines, Share).
3. The host runs `tools/play_host.sh`. It prints the line the friend needs.
4. The friend runs that line, for example `tools/play_join.sh 100.64.0.2`.

At home on the same Wi-Fi, it works without Tailscale.

## By Steam
1. Both open Steam and log in, each on their own account. You must be Steam friends.
2. The host runs `tools/play_host.sh steam`.
3. The friend runs `tools/play_join.sh steam`. It waits for a friend who hosts and joins them.

Until the game has its own Steam page it borrows Valve's test app, so Steam says you are playing **Spacewar**. Start the game with the script before accepting an invite: from a closed game, Steam may open the real Spacewar.

## From the game's own menu
Play opens your game to friends by itself: over Steam if it is running, otherwise by address. In the hideout, Pause and then Invite asks Steam friends, or shows the address they type in Join.

## When it doesn't work
| What you see | Try |
|---|---|
| Different versions | `git pull` on both computers |
| Not the same local changes | Commit and push them, or undo them |
| No answer, or couldn't reach that game | Is the host in the game? Is Tailscale on for both? Does the Mac ask to allow incoming connections? |
| Laggy over Tailscale | `tailscale ping <address>`: "via DERP" means a slower detour |
| The picture is broken, or the game won't start after choosing a renderer | Start it once with `--rendering-method forward_plus` (in Steam: Properties, Launch options), then set Renderer to Full in Settings |
| Steam isn't ready | Open Steam and log in first |
| They are in the middle of a level | Wait until they are back in the hideout |
| Nobody hears you | System Settings, Privacy, Microphone: allow Godot (or the Terminal that started it) |

## On one computer
Run `tools/play_host.sh` in one terminal and `tools/play_join.sh 127.0.0.1` in another. Steam can't do this: one account can't be two players.

For checks without windows: `tools/net_smoke.sh` (the network) and `tools/net_smoke.sh game` (two copies play a level).

## Starting somewhere else
Arguments for trying something out go after `--`:

| Argument | Does |
|---|---|
| `--level=<id>` | Straight into that level, alone, without planning. The run is as far as that level |
| `--hideout` | Straight into the hideout, alone, with a new run |
| `--plan=<seconds>` | How long planning in the van takes (0 skips it). Also with the scripts above: `tools/play_host.sh --plan=5`. The host's counts |
| `--name=<name>` | What friends see |

- To play: `godot --path godot -- --level=warehouse`.
- To check without a window: `tools/godot.sh --headless --path godot --quit-after 600 -- --level=warehouse`.
- A picture: `tools/shot.sh /abs/out.png res://core/boot.tscn --level=warehouse --frames=200`.

`--level`, `--hideout`, checks and pictures keep their run and profile in a temporary folder. Hosting, joining and the menu use your real ones.

## Steam: to check together, once
Nobody can test this part alone. In order:
1. Both start with the scripts; Steam shows Spacewar for each.
2. The friend's game finds the host by itself and gets in, with both Steam names showing.
3. Again, but with the friend picking the host from the list on the Join screen.
4. Again, but asked from Pause, Invite in the hideout. The host's pause ends when the friend comes in.
5. Again, but accepting the invite in the Steam chat while the game is open.
6. With different versions: both see why it was refused.
7. Joining during a level is refused; joining in the hideout works.
8. Movement is smooth, and both hear each other, for ten minutes.
9. The friend quits: the host plays on. The host quits: the friend is told within seconds.
10. The host's Wi-Fi is switched off: the friend is told within half a minute.
11. With a third person: the two who joined see and hear each other.
