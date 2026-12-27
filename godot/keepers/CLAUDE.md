# Keepers: rules

- **The host decides everything** (`KeeperMind`: where he is, whom he is after, whom he hits); friends see `Keeper.net_state()` through `Synced`, and what passes in a moment (`signs`, `speaks`) by `Net.tell_all`. `KeeperShow` only shows; it never changes anything.
- **Never a fight system:** no health, no weapons for players. A hit is a knock-down through `Hits.strike`, never a death.
- **He never leaves his lot** (`KeeperTuning.lot`): that is what makes "nothing chases you" on the road true.
- He finds his way with `KeeperMap`, one lot as squares: he starts indoors behind a counter. No navigation mesh.
- With nobody within `wakes` he does nothing and costs nothing.
- His body, clothes, broom and wiping are the cast's (`Figure`, `Outfit.for_keeper`): ask there, don't pose arms here.
- Numbers are in `keeper_tuning.gd` / `.tres`.
