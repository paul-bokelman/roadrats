"""Builds the two review frames for cages A and B from renders/cage_new. Touches no other frame."""
import os, shutil
H = os.path.dirname(os.path.abspath(__file__)); F = H + '/../renders/cage_new/'
CSS = '*{box-sizing:border-box;margin:0}html,body{height:100%}body{display:flex;flex-direction:column;background:#f3bd76;color:#3a1d12;overflow:hidden}@font-face{font-family:L;src:url(l.ttf)}header{display:flex;align-items:center;gap:28px;padding:18px 30px;background:#fff1d6}h1{font:40px/1 L,sans-serif;white-space:nowrap}p{font:25px/1.3 sans-serif}main{flex:1;min-height:0;display:grid;gap:6px;padding-top:6px;grid-template:1fr 1fr/1fr 1fr}figure{position:relative;overflow:hidden;min-height:0}img{display:block;width:100%;height:100%;object-fit:cover}figcaption{position:absolute;left:18px;bottom:14px;background:#fff1d6;border-radius:9px;padding:5px 13px;font:24px/1.3 L,sans-serif}'
IDEA = {'B': ('Home-made (not used)', 'Built by these guys last weekend: pallet, scrap timber and rebar, with a shopping trolley for a door, shut with a bike lock and a bungee.'),
        'A': ('Third-hand (chosen)', 'An old goat cage at the end of its life: bent bars, a broom for a missing one, a sagging door, a heavy chain and a tiny padlock.')}
for w, (n, t) in IDEA.items():
    d = f'{H}/cage_{w}'; shutil.rmtree(d, ignore_errors=True); os.makedirs(d); shutil.copy(H + '/../out/LilitaOne-Regular.ttf', d + '/l.ttf'); b = ''
    for i, c in (('hero', 'Shut'), ('eye', 'Standing at the door'), ('open', 'Door and feeding hatch open'), ('angry', 'Angry at the door')): shutil.copy(f'{F}{w}_{i}.jpg', d); b += f'<figure><img src="{w}_{i}.jpg" alt="{c}"><figcaption>{c}</figcaption></figure>'
    open(d + '/index.html', 'w').write(f'<!doctype html><meta charset=utf-8><title>Cage {w}</title><style>{CSS}</style><header><h1>{w}: {n}</h1><p>{t}</p></header><main>{b}</main>')
