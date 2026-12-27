# net: rules for Claude
Who is connected and how messages travel. Details: `docs/ARCHITECTURE.md` (Network), `docs/PLAYING_TOGETHER.md`.
- Gameplay code never mentions ENet, Steam, peers or RPCs: it uses `Net.ask_host`, `Net.tell_all`, `Net.tell`, a `Synced` child (`Synced.make(player_id)`), and `Net.is_host()`. Keep it that way; transports stay inside `transport/`.
- The host decides. A client only asks; the host checks every request as if it were wrong: who asks (`Net.asking`, kept through whatever that ask asks for in turn), whether it is allowed, and whether they can reach it (`Player.perform`, `Component.distance`). A new `ask_` method makes its own checks.
- States are sent unreliable with a sequence number, about 25 times a second, and must stay small (well under 1,200 bytes a packet). Events are reliable.
- Voice: how loud is the Voice bus (`Audio.set_volume`); the talk key and its setting are read in `voice/voice_chat.gd`.
- A different build must be refused before play: never weaken the version check.
- Steam can't be tested on one machine. Say "untested with Steam" in your report instead of assuming it works.
- Check: `tools/test.sh --only=net`, then `tools/net_smoke.sh 2` and `tools/net_smoke.sh game` (two real copies).
