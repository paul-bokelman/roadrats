"""Builds the pages of the Twombly canvas "Road Rats Props" from renders/ into canvas/ (not kept). python3 canvas.py"""
import os, subprocess, shutil
H = os.path.dirname(os.path.abspath(__file__)); O = H+'/canvas'; shutil.rmtree(O, ignore_errors=True)
CSS = '''*{margin:0;box-sizing:border-box}body{background:#FBF4E6;color:#3A2430;font:500 25px/1.35 ui-rounded,"SF Pro Rounded",system-ui,sans-serif;padding:44px}
h1{font-size:46px;line-height:1.1;font-weight:700;letter-spacing:-.01em;margin-bottom:28px}img{display:block;width:100%;border-radius:16px}figcaption{margin-top:12px;color:#7A5C5A}.g{display:grid;gap:32px;grid-template-columns:1fr 1fr}.wide{grid-column:1/-1}'''
def page(n, title, shots):
    if not all(os.path.exists(f'{H}/renders/{s[0]}.jpg') for s in shots): return
    os.makedirs(f'{O}/{n}'); b = ''
    for s, cap, *wide in shots: subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', f'{H}/renders/{s}.jpg', '-q:v', '3', f'{O}/{n}/{s}.jpg'], check=True); b += f'<figure class="{"wide" if wide else ""}"><img src="{s}.jpg" alt="{cap}"><figcaption>{cap}</figcaption></figure>'
    open(f'{O}/{n}/index.html', 'w').write(f'<!doctype html><html lang="en"><meta charset="utf-8"><title>{title}</title><style>{CSS}</style><body><h1>{title}</h1><div class="g">{b}</div></body></html>')
page('jar', 'The fun pills', [('dash', 'On the dashboard', 1), ('hold', 'In the hand'), ('pinch', 'One pill, looking back at you'), ('pills', 'The eight: capsule, star, face, button, glowing one, egg, stripes, bitten heart', 1), ('spill', 'Spilled in the back'), ('arm', "At arm's length, as wide as the game sees")])
page('set', 'Everything on the truck', [('bed', 'The whole set, with him for scale', 1), ('lineup', 'In a row', 1)])
page('carry', 'Carried', [('hold_meat', 'The tiger\'s dinner takes two hands', 1), ('hold_beer', 'Beer'), ('hold_cash', 'All the money there is'), ('hold_can', 'Gas'), ('hold_bale', 'A bale')])
page('near', 'Close up: food, drink, money', [('g_food', 'Meat, a cooler of beer, a jug', 1), ('g_beer', 'Full, empty, broken'), ('g_cash', 'The roll and loose notes')])
page('work', 'Close up: the truck\'s things', [('g_load', 'From the truck: bale, socks, eggs, gas can, spare wheel', 1), ('g_tools', 'Rope, shovel, plank, lantern'), ('g_road', 'Off the road: cone, skull, rocks')])
