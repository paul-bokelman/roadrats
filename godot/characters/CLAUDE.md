# characters: rules for Claude
The players. Details: `docs/ARCHITECTURE.md` (The player, Riding).
- `Player` is the same on every machine; `LocalPlayer` (controls, movement, view) exists only for this machine's own, `PuppetPlayer` only for friends. A puppet decides nothing.
- The player's buttons are read in `player_input.gd` and nowhere else; everybody else asks `player.local.intent`.
- `velocity`, `yaw` and `in_frame()` are measured from what the player stands on (the world, or a Ride: the truck, the trailer). For the world use `global_position`, `true_velocity()`, `facing()`, `eyes()`.
- To find what somebody looks at, use `PlayerReach`: a plain ray misses whoever and whatever rides.
- Something new that friends must see goes into `Player.net_state()` as a flag; keep it short.
- The look is one scene, `Player.LOOK`, with a `PlayerLook`. Numbers: `player_tuning.gd` (the `.tres` holds only what differs); read them from `player.tuning`, which is as big as he is.
- What the host decides about him (ghost, size, lift, place) goes through the calls on `Player`; his own machine carries it out. A new one that lasts must reach late joiners: in the state, or `_tell_newcomer`.
- Check: `tools/test.sh --only=characters,truck`, `tools/net_smoke.sh player`; on film: `characters/film/player_film.tscn` (`--do=body|ghost|small|lift|steps|side`).
- **Never set `mover.global_position` yourself:** go through `_set_body()` or `shift_to()`. A jump with something loose against his legs throws it off at 150 m/s; `PlayerContact` stops that there. (`PlayerLedge` moves him in small steps.)
