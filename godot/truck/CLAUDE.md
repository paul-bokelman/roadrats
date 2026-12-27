# truck: rules for Claude
The truck, the trailer, what rides on them, and the test track. Details: `docs/ARCHITECTURE.md` (Riding, The truck and the trailer).
- `Ride` is what truck and trailer share; `Truck` adds engine, seats and hitch, `Trailer` the drawbar. Something true for both goes into `Ride`, `RideWheels` or `RideNumbers`.
- A Ride is moved by one machine: its driver's, or the host's when nobody drives. On the others it is frozen and follows. Change how it drives in the `*_tuning.tres`, never by pushing it from another system.
- Anything that can be on a Ride or off it extends `Traveller`. Never parent a body to a Ride, and never ask a rider's *body* where it is: it is on a still copy (`Deck`) high above the world. The node itself is where the thing really is.
- What is drawn uses `shown_transform()`, never `global_transform`: that jumps 20 cm a step at speed. For the same reason, whatever compares places within a step uses `place()`.
- The order within a step: truck 1, trailer 2, the copies 3, Travellers 4 (`process_physics_priority`).
- Shapes: the CollisionShape3Ds right under the root are the Ride, and the decks copy them by themselves. Boxes and convex shapes only. No size in code.
- The look is one scene (a `RideLook`), named by the Look node; the models come from `art/truck` by `tools/make_truck.sh`, never edited here. When a size changes there, change shapes, wheels, seats, hitch and eye in `truck.tscn` and `trailer.tscn`.
- `track/` is for testing: the same loop, the same scripted driver, `--truck=box`, `--alone`. Its scenes are never part of the game.
- Check: `tools/test.sh --only=truck,characters` (it prints what it measured), `tools/net_smoke.sh truck` (two copies over a bad line; only believe its worst cases when the Mac isn't busy), and films: `tools/film.sh /abs/out.mp4 res://truck/track/track_film.tscn --view=bed`.
