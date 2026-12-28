"""Every piece of music: where it came from, which part is used, and which speaker it comes out of.

start/end are seconds in the source; fade is (in, out) in seconds.
"""
import re
from dataclasses import dataclass

FMA = "https://freemusicarchive.org/music/"
IA = "https://archive.org/details/"
PD = "Public domain (US recording published {}, 17 U.S.C. 1401; traditional or pre-1931 tune)"
CC0 = "CC0 1.0"
BY3 = "CC BY 3.0"
BY4 = "CC BY 4.0"
BY2FR = "CC BY 2.0 FR"


@dataclass
class Track:
    id: str
    group: str        # old, twang, night: radio stations; diner, stall: places; rare: the pieces from nowhere
    title: str
    author: str
    page: str         # where the licence is stated
    file: str         # what is downloaded: a url, or a name in the archive.org item
    licence: str
    start: float = 0.0
    end: float = 0.0  # 0: to the end
    fade: tuple = (0.02, 3.0)
    speaker: str = "dashboard"
    lufs: float = -18.0


def fma(path):
    return FMA + path, "https://freemusicarchive.org/track/" + path.rstrip("/").split("/")[-1] + "/stream/"


def ia(item, name):
    return IA + item, f"https://archive.org/download/{item}/{name}"


BVW = "Ben von Wildenhaus"
FERERA = "Frank Ferera and Anthony Franchini"
TRACKS = [
    # "Old Hundred": fiddles, a banjo, two singers. The records' own crackle is kept.
    Track("old_1", "old", "Ragtime Annie", "Eck Robertson", *ia("Eck_Robertson_Ragtime_Annie", "?"), PD.format(1923), 0.6, 178),
    Track("old_2", "old", "Don't Let Your Deal Go Down Blues", "Charlie Poole and the North Carolina Ramblers",
          *ia("loc-jukebox-676700-don-t-let-your-deal-go-down-blues", "?"), PD.format(1925), 2.0, 174.5, (0.02, 1.0)),
    Track("old_3", "old", "Arkansaw Traveler", "Henry C. Gilliland and Eck Robertson",
          *ia("Gilliland_and_Robertson-Arkansaw_Traveler", "?"), PD.format(1922), 0.6, 120, (0.02, 5.0)),
    Track("old_4", "old", "Hayseed Rag", "The Dizzy Trio (with Borrah Minevitch, harmonica)",
          *ia("loc-jukebox-70859-hayseed-rag", "?"), PD.format(1924), 0.6, 150.5, (0.02, 0.6)),
    Track("old_5", "old", "Jesse James", "Riley Puckett", *ia("jesse-james_202311", "?"), PD.format(1925), 0.4, 175.5, (0.02, 1.0)),
    Track("old_6", "old", "Done Gone", "Eck Robertson", *ia("loc-jukebox-63079-done-gone", "?"), PD.format(1923), 0.6, 168, (0.02, 2.0)),
    # "Low Sun": electric guitars with a long shadow. Three by one player, one lap steel, two by a garage band.
    Track("twang_1", "twang", "Desert Wind", "Mr Smith", *fma("mr-smith/guitarista/desert-wind/"), BY4, 0, 166, (0.02, 7.0)),
    Track("twang_2", "twang", "Mission Bucharest", "The Pharaos", *ia("krypto002", "01_Mission_Bucharest.flac"), "Public domain (dedicated by the label, Kryptonit)", 1.8, 134, (0.02, 2.0)),
    Track("twang_3", "twang", "Sundown In Twang Town", "Mr Smith", *fma("mr-smith/guitarista/sundown-in-twang-town/"), BY4, 0, 0, (0.02, 2.0)),
    Track("twang_4", "twang", "Lap Steel Blue", "Neil Fernandes", *fma("neil-fernandes/single/lap-steel-blue/"), BY4, 0, 0, (0.02, 2.0)),
    Track("twang_5", "twang", "The Pharaos' Theme", "The Pharaos", *ia("krypto002", "03_The_Pharaos_Theme.flac"), "Public domain (dedicated by the label, Kryptonit)", 1.8, 102, (0.02, 2.0)),
    Track("twang_6", "twang", "Desert Soul", "Mr Smith", *fma("mr-smith/kerplunk/desert-soul/"), BY4, 0, 0, (0.02, 2.0)),
    # "The Night Shift": Hawaiian steel guitars in the middle of a desert, and two very odd guitar pieces.
    Track("night_1", "night", "Bright Moon Waltz", FERERA, *ia("loc-jukebox-36843-bright-moon-waltz", "?"), PD.format(1920), 0.5, 183, (0.02, 1.0)),
    Track("night_2", "night", "Week Seventeen", BVW, *fma("BenWildenhaus/Instrumental_Quaalude_vol_2/07_Week_Seventeen/"), BY3, 15, 160, (1.5, 9.0)),
    Track("night_3", "night", "Palakiko Blues", FERERA, *ia("78_palakiko-blues_ferera-franchini_gbia3019180a", "?"), PD.format(1922), 4.5, 170, (0.02, 1.5)),
    Track("night_4", "night", "Week Twelve", BVW, *fma("BenWildenhaus/Instrumental_Quaalude_vol_2/03_Week_Twelve/"), BY3, 0, 75.5, (0.02, 2.5)),
    Track("night_5", "night", "Monalua Hula", FERERA, *ia("78_monalua-hula_ferera-and-franchini_gbia0331552b", "?"), PD.format(1922), 4.5, 169, (0.02, 1.5)),
    Track("night_6", "night", "Maui Aloha", "Helen Louise and Frank Ferera", *ia("loc-jukebox-17954-maui-aloha", "?"), PD.format(1916), 1.8, 160, (0.02, 1.0)),
    # The jukebox in the diner.
    Track("diner_1", "diner", "En croisière", "Juanitos", *fma("Juanitos/Exotica/juanitos_-_08_-_en_croisiere_1004/"), BY2FR, 0, 0, (0.02, 1.0), "jukebox"),
    Track("diner_2", "diner", "Ranchero", "Mr Smith", *fma("mr-smith/synchromatic/ranchero/"), BY4, 0, 104, (0.02, 6.0), "jukebox"),
    # The pocket radio at the stall: a dance lesson, spoken in French: "nous commençons par l'étude du pas de base".
    Track("stall_1", "stall", "Apprenons le cha-cha-cha", "Juanitos", *fma("Juanitos/Exotica/juanitos_-_11_-_apprenons_le_cha_cha_cha/"), BY2FR, 0, 0, (0.02, 1.0), "transistor"),
    # The rare ones: one guitar, much air. Quieter than everything else. rare_4 is kept for the sunset (radio_tuning.tres).
    Track("rare_1", "rare", "Week Two (first half)", BVW, *fma("BenWildenhaus/Instrumental_Quaalude_vol_1/02_Week_Two/"), BY3, 25.2, 83, (0.05, 5), "open_air", -24),
    Track("rare_2", "rare", "Week Two (second half)", BVW, *fma("BenWildenhaus/Instrumental_Quaalude_vol_1/02_Week_Two/"), BY3, 83.2, 137, (0.05, 5), "open_air", -24),
    Track("rare_3", "rare", "Week Twenty Three (part)", BVW, *fma("BenWildenhaus/Instrumental_Quaalude_vol_3/03_Week_Twenty_Three/"), BY3, 29, 93.5, (0.05, 6), "open_air", -24),
    Track("rare_4", "rare", "Week One (part)", BVW, *fma("BenWildenhaus/Instrumental_Quaalude_vol_1/01_Week_One/"), BY3, 55, 124, (6, 10), "open_air", -24),
    # (Not Lucas Gonze's "Death Valley Waltz", lovely as it is: cars pass by in the recording.)
    Track("rare_5", "rare", "Week Thirteen (part)", BVW, *fma("BenWildenhaus/Instrumental_Quaalude_vol_2/04_Week_Thirteen/"), BY3, 3.5, 69, (0.05, 6), "open_air", -24),
    Track("rare_6", "rare", "I am the Coyote", "Monplaisir", *fma("Monplaisir/American_Dreams_Soundtrack/Monplaisir_-_American_Dreams_Original_Soundtrack_-_11_I_am_the_Coyote/"), CC0, 0, 0, (0.05, 5), "open_air", -24),
]


def credits():
    """The Music part of audio/CREDITS.md: python3 audio/music/tracks.py"""
    seen = []
    for t in TRACKS:
        title = re.sub(r" \((first half|second half|part)\)", "", t.title)
        if (title, t.author) in seen:
            continue
        seen.append((title, t.author))
        files = ", ".join(f"`{o.id}`" for o in TRACKS if o.file == t.file)
        print(f'- "{title}", {t.author}. {t.licence}. <{t.page}> ({files})')


if __name__ == "__main__":
    credits()
