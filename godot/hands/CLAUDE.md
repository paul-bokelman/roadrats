# hands: rules for Claude
What a player does with his hands, and blows. Details: `docs/ARCHITECTURE.md` (Hands, Blows and knockouts).
- His machine asks, the host does it (`Hands.perform` checks that he may and can reach), everybody is told. A new act is a line in `perform` and one in `HandsActs`.
- `HandsActs` and `HandsAim` exist only for this machine's own player.
- Anything that hits anything calls `Hits.strike` on the host. Never knock somebody down any other way, or he keeps what he holds.
- How a thing is held comes from its shape (`HoldGrip`, `HoldPose`). Correct one with the `hold_*` lines of its def; never write code for one thing. A test holds that his drawn palms are on it, within 3 cm.
- `HandsMotion` only says where the palms are; how the arms get there is the `Figure`'s. Its poses are seen from his eyes, for the right hand.
- The order of a picture: he turns (-4), his view (-3), hands and what they hold (-2), his body (0). Of a step: after every Traveller (5).
- What is heavy is moved only by the host, reckoned from what the *thing* stands on. A friend is moved only by his own machine.
- Punch and throw come from `PlayerIntent` (scripts set `script_intent.punch_held`, `throw_held`).
- What one can hold on to is his Ride or a body in `HandRail.GROUP`. Only his own machine reckons how he hangs from it (`HandsActs._hold_on`).
- Something wide is held over its near edge and low, so that he sees his hands and the road; something broad and small lies on his flat hand.
- Check: `tools/test.sh --only=things,hands`, `tools/net_smoke.sh things`, and look: `things/things_film.tscn`, `--eyes=me` too; in a real run `hands/film/play_film.tscn`, on the bridge's rope `rope_film.tscn`.
- **Spent (`player.spent`), his hands are open:** the host drops what he has, and until he has a third of his strength back he gets no rail, nothing heavy, no friend and nothing that takes two hands; what fits in one hand he still takes, so he can drink. Before that his fingers slip (`HandsMotion.slips()`): what he holds sinks and shakes in his own eyes, his hand creeps open on the rail. That is the only warning there is: keep it clear. What tires him is `PlayerStrength`'s; a blow takes a chunk in `Hits`; food gives it back in `Hands._fed`.
- He may be put elsewhere, shrunk or floating at any moment: a new hold has to survive all three or let go (`test_hauling.gd`, `test_hands.gd`).
- On a rail he has the hand of that side (`HandsMotion._rail_hand`), his other hand comes down, and the figure stands wide and low (`figure.holds_on`): friends read "he holds on" from across the bed. A film that looks at this machine's own player from outside sets `hands.motion.from_outside`, or his hands are drawn where his own eyes have them.
- `hands.ledge` is the edge he pulls himself up on (his own machine sets it from `movement.edge()`, the others hear it): both palms are on it until it is an arm's length under his eyes.
- `HandsStrength` (host): spent, the hands open; what he eats or drinks up gives strength back (`ThingDef.food`).
