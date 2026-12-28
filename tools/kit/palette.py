"""The colours (sRGB) every model is made from, so the game keeps one palette. They are the same as in
godot/look/palette.gd (a test holds the two together). Nothing is black or grey: darks are plum, pale things are cream."""
# The land. Five stretches of the valley, each a sand, a rock and a rock for its darker strata (docs/ART.md):
SAND = (0.90, 0.69, 0.46)
SAND_PALE = (0.95, 0.80, 0.58)
SAND_RED = (0.87, 0.57, 0.38)
SAND_WHITE = (0.96, 0.88, 0.74)
SAND_OCHRE = (0.95, 0.75, 0.42)
SAND_ROSE = (0.92, 0.66, 0.50)
DIRT = (0.75, 0.56, 0.43)
ROCK = (0.80, 0.48, 0.29)
ROCK_RED = (0.72, 0.36, 0.25)
ROCK_PALE = (0.93, 0.70, 0.50)
ROCK_CREAM = (0.95, 0.83, 0.66)
ROCK_CRIMSON = (0.52, 0.24, 0.17)
ROCK_RUST = (0.76, 0.38, 0.17)
ROCK_OCHRE = (0.87, 0.62, 0.32)
ROCK_MAUVE = (0.66, 0.52, 0.52)
ROCK_BONE = (0.76, 0.66, 0.55)   # a pale band among the dark ones
ROCK_VIOLET = (0.45, 0.35, 0.42)
SAGE = (0.52, 0.62, 0.42)
CACTUS = (0.36, 0.57, 0.28)
OLIVE = (0.52, 0.48, 0.32)       # old cactus, dry brush
BRUSH = (0.66, 0.62, 0.28)       # yellow-green bushes
WATER = (0.30, 0.56, 0.48)       # the thin line at the bottom of a drop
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
# Which land colours go together, by stretch of the valley: (name, sand, sand in patches, rock, its darker strata, its palest).
# The rock stays in one family (orange to rust to wine) the whole way; the second colour is what changes. At most three bands a stretch.
STRETCHES = (
    ("flats", SAND_PALE, SAND_RED, ROCK_PALE, ROCK, ROCK_CREAM),            # the start: red earth, wide, far walls in haze
    ("wash and dunes", SAND_OCHRE, SAND_WHITE, ROCK, ROCK_RUST, ROCK_PALE), # gold sand piled at the foot of the walls
    ("striped hills", SAND_PALE, SAND, ROCK_BONE, ROCK_VIOLET, ROCK_MAUVE), # the one lilac stretch; a single ROCK_RUST band
    ("canyon", SAND_RED, SAND, ROCK_RUST, ROCK_CRIMSON, ROCK),              # also the ravine and the climb: the strongest rock
    ("high mesa", SAND_WHITE, SAND_ROSE, ROCK_PALE, ROCK_RED, ROCK_CREAM),  # the buyer's end, at dusk: pale and flat
)
