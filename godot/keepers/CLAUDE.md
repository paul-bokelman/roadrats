# Keepers: rules

- **The host decides everything** (`KeeperMind`: where he is, whom he is after, whom he hits); friends see `Keeper.net_state()` through `Synced`, and what passes in a moment (`signs`, `speaks`) by `Net.tell_all`. `KeeperShow` only shows; it never changes anything.
- **Never a fight system:** no health, no weapons for players. A hit is a knock-down through `Hits.strike`, never a death.
- **He never leaves his lot** (`KeeperTuning.lot`): that is what makes "nothing chases you" on the road true.
- He finds his way with `KeeperMap`, one lot as squares: he starts indoors behind a counter. No navigation mesh.
- With nobody within `wakes` he does nothing and costs nothing.
- His body, clothes, broom and wiping are the cast's (`Figure`, `Outfit.for_keeper`): ask there, don't pose arms here.
- **Angry is one state** (`Keepers.anger(stop, by)`), whatever caused it: a theft seen, a punch, a thrown thing, his things broken, the pump. Don't add a second.
- **He sees with `KeeperEyes`**, a cone and one ray, asked when something happens; never every frame. He shouts and points before he comes.
- Numbers are in `keeper_tuning.gd` / `.tres`.
