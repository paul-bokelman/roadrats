"""The colours (sRGB) every model is made from, so the game keeps one palette. They are the same as in
godot/look/palette.gd (a test holds the two together). Nothing is black or grey: darks are plum, pale things are cream."""
# The land. Four stretches of the valley, each a sand, a rock and a rock for its darker strata (docs/ART.md):
SAND = (0.88, 0.68, 0.50)
SAND_PALE = (0.93, 0.79, 0.62)
SAND_RED = (0.83, 0.56, 0.41)
SAND_WHITE = (0.96, 0.88, 0.74)
SAND_OCHRE = (0.91, 0.72, 0.42)
SAND_ROSE = (0.89, 0.63, 0.54)
DIRT = (0.72, 0.53, 0.40)
ROCK = (0.80, 0.49, 0.36)
ROCK_RED = (0.71, 0.38, 0.30)
ROCK_PALE = (0.93, 0.72, 0.54)
ROCK_CREAM = (0.95, 0.83, 0.66)
ROCK_CRIMSON = (0.62, 0.27, 0.25)
ROCK_RUST = (0.78, 0.42, 0.24)
ROCK_OCHRE = (0.87, 0.62, 0.32)
ROCK_MAUVE = (0.66, 0.44, 0.52)
ROCK_VIOLET = (0.47, 0.34, 0.50)
SAGE = (0.52, 0.62, 0.42)
CACTUS = (0.30, 0.55, 0.36)
STRAW = (0.90, 0.74, 0.38)
BONE = (0.93, 0.87, 0.74)
# Things: strong and few. Against warm land the cool ones sing: teal, turquoise, mint, aqua; red, yellow and pink are the accents.
PLUM = (0.17, 0.14, 0.21)      # the darkest: tyres, pupils, print
CAGE = (0.27, 0.25, 0.33)      # dark iron
CREAM = (0.95, 0.90, 0.80)
WHITE = (0.97, 0.94, 0.87)     # whitewash, enamel
PLASTER = (0.94, 0.88, 0.78)
CONCRETE = (0.72, 0.66, 0.64)
STEEL = (0.62, 0.61, 0.66)
TIN = (0.66, 0.72, 0.76)       # roofing, cans: bluer than steel
RUST = (0.68, 0.36, 0.24)
RED = (0.84, 0.23, 0.19)
BRICK = (0.70, 0.30, 0.22)
ORANGE = (0.95, 0.50, 0.16)
YELLOW = (0.97, 0.74, 0.20)
PINK = (0.94, 0.50, 0.58)
MINT = (0.42, 0.74, 0.64)
TURQUOISE = (0.14, 0.70, 0.70)
AQUA = (0.47, 0.81, 0.84)
TEAL = (0.12, 0.55, 0.60)
NAVY = (0.16, 0.22, 0.46)
WOOD = (0.72, 0.51, 0.34)
WOOD_PALE = (0.84, 0.66, 0.47)
WOOD_DARK = (0.50, 0.33, 0.24)
CARD = (0.78, 0.60, 0.42)
CANVAS = (0.82, 0.74, 0.56)
MARBLE = (0.94, 0.92, 0.87)    # the statue: the palest thing in the valley
MARBLE_SHADE = (0.76, 0.75, 0.84) # its folds and veins: lilac, never grey
WARM = (1.00, 0.80, 0.50)      # lamplight
# Which land colours go together, by stretch of the valley: (name, sand, sand in patches, rock, its darker strata, its palest)
STRETCHES = (
    ("flats", SAND_WHITE, SAND_PALE, ROCK_PALE, ROCK, ROCK_CREAM),          # the start: bleached and wide
    ("red canyon", SAND_RED, SAND, ROCK_RED, ROCK_CRIMSON, ROCK),           # walls close in
    ("painted hills", SAND_OCHRE, SAND_PALE, ROCK_OCHRE, ROCK_VIOLET, ROCK_CREAM),   # banded badlands
    ("rose mesas", SAND_ROSE, SAND, ROCK_MAUVE, ROCK_VIOLET, ROCK_PALE),    # the buyer's end, at sunset
)
