"""Builds the review frames from renders/final."""
import os, shutil
H = os.path.dirname(os.path.abspath(__file__)); F = H + '/../renders/final/'
CSS = '*{box-sizing:border-box;margin:0}html,body{height:100%}body{background:#f3bd76;color:#3a1d12;font:500 22px/1.35 L,sans-serif;overflow:hidden}@font-face{font-family:L;src:url(l.ttf)}img{display:block;width:100%;height:100%;object-fit:cover}.g{display:grid;gap:6px;height:100%}figure{position:relative;overflow:hidden;min-height:0}figcaption{position:absolute;left:20px;bottom:16px;background:#fff1d6;border-radius:9px;padding:5px 13px}'
def page(name, body, imgs, extra=''):
    d = f'{H}/{name}'; shutil.rmtree(d, ignore_errors=True); os.makedirs(d); shutil.copy(H + '/../out/LilitaOne-Regular.ttf', d + '/l.ttf')
    for i in imgs: shutil.copy(i if i.startswith('/') else F + i, d + '/' + (i.split('/')[-2] + '_' if '/before/' in i else '') + os.path.basename(i))
    open(d + '/index.html', 'w').write(f'<!doctype html><meta charset=utf-8><title>{name}</title><style>{CSS}{extra}</style>{body}')
fig = lambda i, t='': f'<figure><img src="{i}" alt="">' + (f'<figcaption>{t}</figcaption>' if t else '') + '</figure>'
def grid(name, items, cols, rows): page(name, f'<div class=g style="grid-template:repeat({rows},1fr)/repeat({cols},1fr)">' + ''.join(fig(*x) for x in items) + '</div>', [x[0] for x in items])
page('hero', fig('hero.jpg'), ['hero.jpg'])
grid('views', [('in_eye.jpg', 'Standing beside it'), ('in_above.jpg', 'From above'), ('in_side.jpg', 'From the side'), ('in_angry.jpg', 'Angry in the cage')], 2, 2)
grid('moods', [('stand.jpg', 'Watching'), ('lie.jpg', 'Calm'), ('angry.jpg', 'Angry')], 3, 1)
grid('cage', [('cage.jpg', 'Shut and bolted'), ('cage_open.jpg', 'Door and feeding hatch open')], 2, 1)
# the four eye designs (head.py FACES), then where they came from. Photo credits: refs/eyes/sources.txt
R = os.path.abspath(H + '/..')
IDEAS = {'1': ('The glare', 'A small amber eye cut flat by a heavy brow, with a black stripe driving down to the nose.'),
         '2': ('The slit', 'A narrow, steeply slanted eye with a vertical slit pupil.'),
         '3': ('The poster (backup)', 'Flat plain yellow under one hard black lid line. The simplest, closest to the caged alligator. Kept as the backup.'),
         '4': ('The ghost (chosen)', 'Pale white-gold with a pinprick pupil, deep in a dark socket. This is the tiger now.')}
for v, (n, t) in IDEAS.items():
    I = [f'eye{v}_{x}.jpg' for x in ('stand_front', 'stand_34', 'angry_front', 'angry_34', 'cage')]
    page('eyes_' + v, f'<header><b>{v}</b><h1>{n}</h1><p>{t}</p></header><main>' + ''.join(fig(i, c) for i, c in zip(I, ('Calm', '', 'Angry', '', 'Through the bars'))) + '</main>', I,
      'body{display:flex;flex-direction:column}header{display:flex;align-items:center;gap:22px;padding:16px 28px;background:#fff1d6}b{font-size:64px;line-height:1}h1{font-size:40px;white-space:nowrap}p{font:24px/1.3 sans-serif}main{flex:1;min-height:0;display:grid;gap:6px;padding-top:6px;grid-template:1fr 1fr/9fr 9fr 9fr}figure:last-child{grid-area:1/3/3/4}')
page('before', '<div class=g style="grid-template:1fr 1fr/1fr 1fr">' + fig('before_face_A_stand.jpg', 'First version') + fig('eye4_stand_34.jpg', 'Now: 4, the ghost')
  + fig('front_calm.jpg', 'Real tiger <small>Alias 0591, CC BY 2.0</small>') + fig('front_yellow.jpg', 'Real tiger <small>Юрий Амосов, CC BY-SA 3.0</small>') + '</div>',
  [R + '/renders/before/face_A_stand.jpg', 'eye4_stand_34.jpg', R + '/refs/eyes/front_calm.jpg', R + '/refs/eyes/front_yellow.jpg'],
  'small{font:14px sans-serif;opacity:.75;margin-left:6px}img[src="before_face_A_stand.jpg"]{object-position:50% 25%}img[src="front_calm.jpg"]{object-position:50% 28%}img[src="front_yellow.jpg"]{object-position:50% 10%}')
T = [f'turn_{i:02d}.jpg' for i in range(36)]
page('turn', '<img id=v src="turn_00.jpg" alt="The tiger, drag to turn"><p id=h>Drag to turn</p>' + '''<script>
const im=[...Array(36)].map((_,i)=>{const m=new Image;m.src=`turn_${String(i).padStart(2,'0')}.jpg`;return m}),v=document.getElementById('v');let a=0,x0=null,a0=0,t=null;
const show=()=>{v.src=im[((Math.round(a)%36)+36)%36].src};const play=()=>{if(!t)t=setInterval(()=>{a+=1;show()},110)},stop=()=>{clearInterval(t);t=null};
addEventListener('pointerdown',e=>{x0=e.clientX;a0=a;stop();e.preventDefault()});addEventListener('pointermove',e=>{if(x0!==null){a=a0+(e.clientX-x0)/28;show()}});addEventListener('pointerup',()=>x0=null);
document.addEventListener('visibilitychange',()=>document.hidden?stop():x0===null&&play());new IntersectionObserver(e=>e[0].isIntersecting?play():stop()).observe(v);
</script>''', T, 'body{cursor:grab;touch-action:none;user-select:none}#h{position:absolute;left:20px;bottom:16px;background:#fff1d6;border-radius:9px;padding:5px 13px}')
