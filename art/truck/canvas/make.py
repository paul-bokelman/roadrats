"""Builds the pages of the canvas "Road Rats Rig" from ../renders into out/. python3 make.py"""
import os, subprocess, shutil
H = os.path.dirname(os.path.abspath(__file__)); O = H+'/out'; shutil.rmtree(O, ignore_errors=True); os.makedirs(O)
def img(n, w=1600, alt='', crop=''):
    f = n.replace('/', '_')+'.jpg'; subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', f'{H}/../renders/{n}.jpg', '-vf', f'{crop}scale={w}:-1:flags=lanczos', '-q:v', '3', f'{O}/{f}'], check=True); return f'<img src="{f}" alt="{alt}">'
def fig(n, cap, w=1200, crop=''): return f'<figure>{img(n+"_turquoise" if "/" not in n and "_" not in n else n, w, cap, crop)}<figcaption>{cap}</figcaption></figure>'
CSS = '''*{margin:0;box-sizing:border-box}body{background:#FBF4E6;color:#3A2430;font:500 25px/1.35 ui-rounded,"SF Pro Rounded",system-ui,sans-serif;padding:44px}
h1{font-size:46px;line-height:1.1;font-weight:700;letter-spacing:-.01em;margin-bottom:28px}img{display:block;width:100%;border-radius:16px}figcaption{margin-top:12px;color:#7A5C5A}
.g{display:grid;gap:32px}.two{grid-template-columns:1fr 1fr}.three{grid-template-columns:1fr 1fr 1fr}.wide{grid-column:1/-1}b{color:#3A2430}.s{display:flex;gap:10px;margin-top:12px}.s i{width:56px;height:56px;border-radius:50%;display:block}'''
def page(n, t, body): open(f'{O}/{n}.html', 'w').write(f'<!doctype html><html lang="en"><meta charset="utf-8"><title>{t}</title><style>{CSS}</style><body><h1>{t}</h1>{body}</body></html>')
page('hero', 'The farm truck and its trailer', '<div class="g">'+fig('hero', 'Golden hour, all four aboard', 1600)+fig('heroback', 'The open back, the drawbar and the trailer are one path', 1600)+'</div>')
page('turn', 'All round', '<div class="g two">'+f'<div class="wide">{fig("side", "12.7 m long, 2.6 m wide", 1600)}</div>'+fig('q1', 'Front left')+fig('q2', 'Front right: a wing from another truck')+fig('front', 'Front')+fig('back', 'Back')+fig('q3', 'Back right')+fig('nose', 'The face')+'</div>')
page('bed', 'The back and its things', '<div class="g two">'+f'<div class="wide">{fig("inside", "Standing by the cab, looking back at the tiger", 1600)}</div>'+fig('bedfwd', 'Looking forward: the stacked bales lead up to the cab roof')+fig('bed', 'Floor 4.6 x 2.36 m, walls 1.28 m')+f'<div class="wide">{fig("things", "Loose, so they slide about: hay, eggs, a cooler, gas, a rope, a spare wheel", 1600)}</div></div>')
page('cab', 'The cab', '<div class="g two">'+f'<div class="wide">{fig("driver", "The driver turns round: no glass in the back window", 1600)}</div>'+fig('cab', 'Two seats, a radio with two knobs, a handbrake between them')+fig('hood', 'The bonnet and doors open')+'</div>')
page('hitch', 'The hitch and the crossing', '<div class="g two">'+f'<div class="wide">{fig("cross", "Tailgate, toolbox, trailer: two short steps with the road below", 1600)}</div>'+fig('hitch', 'The toolbox is the stepping stone')+fig('gateup', 'Tailgate up; the pin with the red ring uncouples')+'</div>')
page('four', 'Where four people fit', '<div class="g">'+fig('four', 'All four in the back, with floor to spare', 1600)+fig('above', 'From above', 1600)+'</div>')
def sw(*c): return '<div class="s">'+''.join(f'<i style="background:{x}"></i>' for x in c)+'</div>'
def col(p, t, c): return f'<figure>{img("hero_"+p, 1600, t)}<figcaption><b>{t}</b></figcaption>{sw(*c)}</figure>'
page('colours', 'Three colours', '<div class="g">'+col('turquoise', 'Faded turquoise (my pick)', ('#6db8aa', '#eedfbf', '#9c6456'))+col('blue', 'Powder blue', ('#83adca', '#eedfbf', '#c9a96d'))+col('cream', 'Cream and turquoise', ('#e8d8ae', '#6db8aa', '#9c6456'))+'</div>')
def lay(k, t): return f'<figure>{img("blockout/s"+k, 1600, t)}<figcaption>{t}</figcaption></figure>'
page('layouts', 'The layouts in boxes', '<div class="g">'+lay('A', '<b>A: chosen.</b> Open to the sky. You see everyone from outside, and he looks out over the boards.')+lay('B', '<b>B: tarp over the front half.</b> Dropped: it hides the crew and shuts the way onto the cab roof.')+lay('C', '<b>C: high plank walls, four-wheeled wagon.</b> Dropped: nobody can see in or out, and the tiger is too far away.')+'</div>')
