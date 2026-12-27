class_name Palette
## The game's colours. Models made by script take the same ones from tools/kit/palette.py (a test holds the two together).
## Nothing is black or grey: darks are plum, shadows lean violet.

## The land, sunlit. Vertex colours of `sand` and `rock`.
const SAND := Color(0.90, 0.63, 0.44)
const SAND_PALE := Color(0.95, 0.76, 0.58)
const SAND_RED := Color(0.85, 0.48, 0.33)
const DIRT := Color(0.74, 0.50, 0.35)
const ROCK := Color(0.84, 0.47, 0.32)
const ROCK_RED := Color(0.74, 0.35, 0.26)
const ROCK_PALE := Color(0.93, 0.72, 0.54)
## What grows: dusty, never lush.
const SAGE := Color(0.52, 0.62, 0.42)
const CACTUS := Color(0.30, 0.55, 0.36)
const STRAW := Color(0.90, 0.74, 0.38)

## The players, by slot. Each reads against sand, rock and sky, and none is the tiger's orange.
const PLAYERS: Array[Color] = [
	Color(0.10, 0.66, 0.92),   # blue
	Color(0.93, 0.22, 0.22),   # red
	Color(0.36, 0.78, 0.22),   # green
	Color(0.98, 0.78, 0.12),   # yellow
]
