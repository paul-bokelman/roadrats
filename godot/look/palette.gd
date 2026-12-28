class_name Palette
## The game's colours. Models made by script take the same ones from tools/kit/palette.py (a test holds the two together).
## Nothing is black or grey: darks are plum, shade is brick, then plum, then blue.

## The land, sunlit: vertex colours of `sand` and `rock`. Five stretches of the valley, each with its own sand and rock
## (which go together: STRETCHES in tools/kit/palette.py and docs/ART.md); what grows is dusty, never lush.
const SAND := Color(0.90, 0.69, 0.46)
const SAND_PALE := Color(0.95, 0.80, 0.58)
const SAND_RED := Color(0.87, 0.57, 0.38)
const SAND_WHITE := Color(0.96, 0.88, 0.74)
const SAND_OCHRE := Color(0.95, 0.75, 0.42)
const SAND_ROSE := Color(0.92, 0.66, 0.50)
const DIRT := Color(0.75, 0.56, 0.43)
const ROCK := Color(0.80, 0.48, 0.29)
const ROCK_RED := Color(0.72, 0.36, 0.25)
const ROCK_PALE := Color(0.93, 0.70, 0.50)
const ROCK_CREAM := Color(0.95, 0.83, 0.66)
const ROCK_CRIMSON := Color(0.52, 0.24, 0.17)
const ROCK_RUST := Color(0.76, 0.38, 0.17)
const ROCK_OCHRE := Color(0.87, 0.62, 0.32)
const ROCK_MAUVE := Color(0.66, 0.52, 0.52)
const ROCK_BONE := Color(0.76, 0.66, 0.55)   # a pale band among the dark ones
const ROCK_VIOLET := Color(0.45, 0.35, 0.42)
const SAGE := Color(0.52, 0.62, 0.42)
const CACTUS := Color(0.36, 0.57, 0.28)
const OLIVE := Color(0.52, 0.48, 0.32)   # old cactus, dry brush
const BRUSH := Color(0.66, 0.62, 0.28)   # yellow-green bushes
const WATER := Color(0.30, 0.56, 0.48)   # the thin line at the bottom of a drop
const STRAW := Color(0.90, 0.74, 0.38)
const BONE := Color(0.93, 0.87, 0.74)

## Things: strong and few. Against warm land the cool ones sing; red, yellow and pink are the accents.
const PLUM := Color(0.17, 0.14, 0.21)   # the darkest: tyres, pupils, print
const CAGE := Color(0.27, 0.25, 0.33)   # dark iron
const CREAM := Color(0.95, 0.90, 0.80)
const WHITE := Color(0.97, 0.94, 0.87)   # whitewash, enamel
const PLASTER := Color(0.94, 0.88, 0.78)
const CONCRETE := Color(0.72, 0.66, 0.64)
const STEEL := Color(0.62, 0.61, 0.66)
const TIN := Color(0.66, 0.72, 0.76)   # roofing, cans: bluer than steel
const RUST := Color(0.68, 0.36, 0.24)
const RED := Color(0.84, 0.23, 0.19)
const BRICK := Color(0.70, 0.30, 0.22)
const ORANGE := Color(0.95, 0.50, 0.16)
const YELLOW := Color(0.97, 0.74, 0.20)
const PINK := Color(0.94, 0.50, 0.58)
const MINT := Color(0.42, 0.74, 0.64)
const TURQUOISE := Color(0.14, 0.70, 0.70)
const AQUA := Color(0.47, 0.81, 0.84)
const TEAL := Color(0.12, 0.55, 0.60)
const NAVY := Color(0.16, 0.22, 0.46)
const WOOD := Color(0.72, 0.51, 0.34)
const WOOD_PALE := Color(0.84, 0.66, 0.47)
const WOOD_DARK := Color(0.50, 0.33, 0.24)
const CARD := Color(0.78, 0.60, 0.42)
const CANVAS := Color(0.82, 0.74, 0.56)
const MARBLE := Color(0.94, 0.92, 0.87)   # the statue: the palest thing in the valley
const MARBLE_SHADE := Color(0.76, 0.75, 0.84)   # its folds and veins: lilac, never grey
const WARM := Color(1.00, 0.80, 0.50)   # lamplight

## The players, by slot. Each reads against sand, rock and sky.
const PLAYERS: Array[Color] = [
	Color(0.10, 0.66, 0.92),   # blue
	Color(0.93, 0.22, 0.22),   # red
	Color(0.36, 0.78, 0.22),   # green
	Color(0.98, 0.78, 0.12),   # yellow
]
