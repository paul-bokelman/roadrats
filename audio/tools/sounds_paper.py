"""The interface: paper, a pen, a stamp (group ui). Small and hand-made, never a beep. Recipes as in build.py, which reads this file."""
from recipe import *
PAGES = "R17_54"                                   # a magazine's pages turned
SHEET = "R17_42"                                   # a sheet of paper handled
PEN = "R09_64"                                     # a pen's scratches
def leaf(pat, k, sec, rate=1., low=500, top=8000, more=0.): x = ev(pat, k, tail=.05, gate=22, more=more)[0]; return peak(bp(short(pitch(x, rate), sec, sec * .6), low, top))
def nib(k, sec, rate=1., top=9000):
    """The pen coming down: the first of a scratch."""
    x = pitch(ev(PEN, k, tail=.03, gate=22)[0], rate); a = max(0, int(np.argmax(np.abs(x) > .5 * np.abs(x).max()) - .002 * SR)); x = x[a:a + int(sec * SR)]
    return peak(lp(hp(x * np.exp(-np.arange(len(x)) / SR * 5 / sec), 1200), top, 4))

@sound("ui", -37, kind=(.03, .2, 800, 7000))
def ui_move(): return [fade(leaf(PAGES, k, .07, 1.2 + .05 * i, 900, 7500), .012, .04) for i, k in enumerate((1, 4, 8, 15))]         # a fingertip brushing paper
@sound("ui", -28, kind=(.04, .3, 300, 5000))
def ui_select(): return [mix((nib(k, .06, 1 + .06 * i), 0, -2), (tap((5, 9, 15)[i], 1.25, .05, 2600), .004, -4), (thump(175, 120, .04), .004, -11)) for i, k in enumerate((0, 5, 2))]   # a pen's firm tick, the desk under the paper
@sound("ui", -30, kind=(.08, .5, 500, 7000))
def ui_back(): return [fade(leaf(PAGES, k, .2, r), .006, .1) for k, r in ((3, 1.), (17, .92))]                                  # a sheet flipped back
@sound("ui", -29, kind=(.2, .8, 400, 7000))
def ui_open():                                     # a sheet pulled out, and laid down
    out = []
    for i, (k, lay) in enumerate(((0, 10), (1, 11))):
        pull = ev("R20_03", k, tail=.05, gate=22)[0]; pull = peak(bp(pitch(pull, 1.25), 400, 8000)[:int(.24 * SR)]) * env(int(.24 * SR), (0, .2), (.16, 1), (.24, 0))[:len(pull)]
        out.append(mix((pull, 0, -3), (leaf(SHEET, lay, .14, 1., 400), .25, 0), (tap((9, 5)[i], .95, .06, 1500), .26, -11)))
    return out
@sound("ui", -30, kind=(.15, .7, 300, 7000))
def ui_close(): return [mix((fade(leaf(SHEET, k, .26, r, 400, 6500), .01, .12), 0, 0), (thump(120, 80, .07), .21, -9), (tap(15, .8, .07, 1200), .21, -12)) for k, r in ((9, 1.), (8, .9))]    # folded, and put away
@sound("ui", -34, kind=(.02, .15, 600, 6000))
def ui_tick(): return [mix((nib(k, .035, 1.2 + .08 * i, 6000), 0, 0), (tap((7, 15, 20, 9)[i], 1.7, .03, 4000), .002, -5)) for i, k in enumerate((1, 3, 0, 5))]    # a pencil's small tick: sliders, counts
@sound("ui", -22, kind=(.15, .9, 60, 2500))
def score_sum():                                   # the rubber stamp comes down on the results: the thud, the pad's give, and it lifts off
    pad = ev("R28_56", 5)[0]; return mix((tap(5, .72, .15, 1700), 0, 0), (thump(96, 50, .17), 0, -2), (peak(lp(short(pad, .2, .14), 900)), .004, -6), (leaf(SHEET, 10, .06, 1.3, 1500), .3, -19), (nib(2, .03, .8), .31, -20))
@sound("ui", -27, kind=(.1, .5, 200, 4000))
def ui_deny(): return mix((nib(1, .09, .8, 5000), 0, -3), (tap(5, .7, .08, 1400), .004, 0), (nib(3, .1, .74, 5000), .13, -4), (tap(15, .62, .1, 1200), .134, -1))      # no: the pencil's blunt end, twice
@sound("ui", -30, kind=(.04, .3, 300, 5500))
def score_tick(): return [mix((nib(k, .09, 1. + .05 * i, 7000), 0, 0), (tap((5, 9, 15, 20)[i], 1.15, .05, 3000), .003, -6)) for i, k in enumerate((1, 2, 3, 0))]    # a line of the results is written in: one short stroke
