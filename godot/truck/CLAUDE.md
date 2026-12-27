# truck: rules for Claude
The truck, what rides on it, and the test track. Details: `docs/ARCHITECTURE.md` (The truck, Riding).
- `Truck` is moved by one machine: its driver's, or the host's when nobody drives. On the others it is frozen and follows. Change how it drives in `truck_tuning.tres`, never by pushing it from another system.
- Anything that can be on the truck or off it extends `Traveller`. Never parent a body to the truck, and never ask a rider's *body* where it is: it is on the still copy (`Deck`) high above the world. The node itself is where the thing really is.
- What is drawn uses `shown_transform()` of both, never `global_transform`: that jumps 20 cm a step at speed.
- Shapes: the CollisionShape3Ds right under `truck.tscn`'s root are the truck, and the deck copies them by itself. Boxes and convex shapes only.
- The look is one scene (`truck/look/`, a `TruckLook`), named by the Look node in `truck.tscn`. Keep `Truck.wheel_middles`, the shapes and the seats in step with the model (`art/truck`).
- `track/` is for testing: the same loop, the same scripted driver. Its scenes are never part of the game.
- Check: `tools/test.sh --only=truck,characters` (it prints what it measured), `tools/net_smoke.sh truck` (two copies over a bad line; only believe it when the Mac isn't busy), and films: `tools/film.sh /abs/out.mp4 res://truck/track/track_film.tscn --view=ride`.
