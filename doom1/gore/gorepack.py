"""Doom Zoom: what the knight's sword leaves of them, for the game. Nothing of Doom's is in what this writes: the pieces are rules (TEXTURES: that part of that
picture), and the flesh on top is painted here, in Doom's colors. gorepack.py staticdir [sheet.png]"""
import sys, os, io, glob, numpy as np; sys.path[:0] = ['/home/claude/uz/gore', '/tmp/sw']; A = sys.argv; sys.argv = ['x']; import gore; from gore import body, shade, near, inside, RED, BONE, PINK, P; from PIL import Image; sys.argv = A
ST = sys.argv[1]; rng = gore.rng
def face(f, src, x0, x1, cy, up, big=True, r=.30, hmax=3.2):          # the open end at a cut: a flat ring of skin, fat, flesh, and bone in it. What runs out of it
    c, hw = (x0+x1)/2, (x1-x0)/2+.5; hh = max(1., min(hw*r, hmax))
    for y in range(int(-hh-1), int(hh+2)):
        for x in range(int(x0), int(x1)+1):
            e = ((x-c)/hw)**2+(y/hh)**2
            if e > 1: continue
            q = RED[6] if e > .74 else BONE[1] if hw < 6 and e < .22 else BONE[2] if hw >= 6 and .30 < e < .52 and (x+y) % 3 == 0 else PINK[3] if hw >= 6 and abs(abs(x-c)-hw*.42) < hw*.24 and abs(y) < hh*.6 else [RED[3], RED[4], RED[5], RED[2]][rng.integers(0, 4)]; f[cy+y-up, x] = (*shade(q, .66 if up else 1.).astype(np.uint8), 255)
    for j in range(max(3, int(hw))):
        x = int(rng.integers(int(x0), int(x1)+1))
        for q in range(rng.integers(2, 10)):
            if up or src[min(cy+2+q, src.shape[0]-1), x, 3]: f[cy+2+q-up, x] = (*RED[5 if q % 3 else 3], 255)
class Part:
    def __init__(s, kind): s.kind, s.rects, s.ov = kind, [], None
def crop(a, rects): o = np.zeros_like(a); [o.__setitem__((slice(y0, y1), slice(x0, x1)), a[y0:y1, x0:x1]) for x0, y0, x1, y1 in rects]; return o
def flat(a, foot, cut, xs, arms=(), loose=False, near_=7):
    """level, at a height. xs: where the trunk is there. arms: (from, to, how low they hang, left or right): with what is above, or by themselves (loose)"""
    H, W = a.shape[:2]; cy = foot-cut; U, D = Part('over'), Part('legs'); U.rects = [(0, 0, W, cy)]; D.rects = [(xs[0]-1, cy, xs[1]+2, H)]; out = [U, D]; low = 0
    for x0, x1, down in arms: low = max(low, down)
    if arms or True: D.rects.append((0, cy+max(low, near_), W, H))
    U.ov, D.ov = np.zeros_like(a), np.zeros_like(a); face(D.ov, a, *xs, cy, 0); face(U.ov, a, *xs, cy, 1)
    for x0, x1, down in arms:
        if loose:
            q = Part('arm'); q.rects = [(x0, cy, x1+1, cy+down)]; q.ov = np.zeros_like(a); m = np.nonzero(a[cy, x0:x1+1, 3])[0]
            if len(m) > 1: face(q.ov, a, x0+m[0], x0+m[-1], cy, 0); face(U.ov, a, x0+m[0], x0+m[-1], cy, 1)
            out.append(q)
        else: U.rects.append((x0, cy, x1+1, cy+down))
    return out
def head(a, foot, cut, xs):
    H, W = a.shape[:2]; cy = foot-cut; U, D = Part('head'), Part('legs'); U.rects = [(xs[0], 0, xs[1]+1, cy)]; D.rects = [(0, cy, W, H), (0, 0, xs[0], cy), (xs[1]+1, 0, W, cy)]; U.ov, D.ov = np.zeros_like(a), np.zeros_like(a); c = (xs[0]+xs[1])//2; face(D.ov, a, c-4, c+4, cy, 0); face(U.ov, a, c-4, c+4, cy, 1); return [U, D]
def half(a, foot, cx):
    m = a[..., 3] > 0; ys = np.nonzero(m[:, cx-1:cx+2].any(1))[0]; cont = [y for y in ys if m[y, cx-1:cx+2].all()]; top, bot = ys[0], (max(cont) if cont else ys[-1]); H, W = a.shape[:2]; L, R = Part('left'), Part('right'); L.rects, R.rects = [(0, 0, cx, H)], [(cx, 0, W, H)]; L.ov, R.ov = np.zeros_like(a), np.zeros_like(a); import math
    for y in range(top, bot+1):
        k = (y-top)/max(1, bot-top); w = int(round(3+3.2*math.sin(math.pi*min(1, k*1.02))**.6+(1.2 if k < .17 else 0)))
        for x in range(w): c = inside(y, top, bot, x, w); L.ov[y, cx+x] = (*np.clip(shade(c, 1.), 0, 255).astype(np.uint8), 255); R.ov[y, cx-1-x] = (*np.clip(shade(c, .8), 0, 255).astype(np.uint8), 255)
    for h, sg in ((L.ov, 1), (R.ov, -1)):
        for j in range(5):
            x, y = cx+sg*rng.integers(2, 5), top+int((bot-top)*rng.uniform(.3, .85))
            for q in range(rng.integers(4, 11)): h[min(y+q, H-1), x] = (*RED[5 if q % 3 else 3], 255)
    return [L, R]
SETS = []
for k, nm in (('P', 'POSSA1'), ('S', 'SPOSA1'), ('T', 'TROOA1'), ('D', 'SARGA1')):
    a, l, t = body(nm)
    if k in 'PS': cuts = dict(H=head(a, t, 39, (l-9, l+3)), C=flat(a, t, 32, (l-10, l+6)), W=flat(a, t, 23, (l-11, l+6)), S=half(a, t, l-2))
    elif k == 'T': cuts = dict(H=head(a, t, 38, (l-4, l+7)), C=flat(a, t, 34, (l-7, l+11), ((l-20, l-8, 20), (l+12, l+22, 20)), True), W=flat(a, t, 24, (l-6, l+10), ((l-20, l-7, 11), (l+11, l+22, 10))), S=half(a, t, l+1))
    else: cuts = dict(H=flat(a, t, 38, (l-16, l+17)), C=flat(a, t, 31, (l-17, l+12), ((l+13, l+22, 13),), True), W=flat(a, t, 21, (l-9, l+13), ((l+15, l+22, 4),)), S=half(a, t, l+2))
    for c in 'HCWS': SETS.append((k, c, nm, a, l, t, cuts[c]))
def png(im): b = io.BytesIO(); Image.fromarray(im).save(b, 'PNG'); return b.getvalue()
os.makedirs(f'{ST}/graphics/glean/gore', exist_ok=True); [os.remove(f) for f in glob.glob(f'{ST}/graphics/glean/gore/*')]
T = '// made by gore/gorepack.py: what the sword leaves of them, cut out of the game\'s own pictures\n'; rows = []; show = Image.new('RGB', (4*4*150, 4*170), (70, 70, 80)); KIND = dict(over=0, legs=1, arm=2, head=3, left=4, right=5)
for i, (k, c, nm, a, l, t, parts) in enumerate(SETS):
    row = [len(parts)]; big = np.zeros_like(a)
    for j, q in enumerate(parts):
        im = crop(a, q.rects); ov = near(q.ov); m = ov[..., 3] > 0; im[m] = ov[m]; ys, xs = np.nonzero(im[..., 3]); x0, x1, y0, y1 = xs.min(), xs.max()+1, ys.min(), ys.max()+1; w, h = x1-x0, y1-y0; o = f'GO{k}{c}{chr(65+j)}'; body_ = ''
        for n, (rx0, ry0, rx1, ry1) in enumerate(q.rects):
            rx0, ry0, rx1, ry1 = max(rx0, x0), max(ry0, y0), min(rx1, x1), min(ry1, y1)
            if rx1 <= rx0 or ry1 <= ry0: continue
            T += f'Graphic {o}{n}X, {rx1-rx0}, {ry1-ry0}\n{{\n\tPatch {nm}, {-(rx0-P)}, {-(ry0-P)}\n}}\n'; body_ += f'\tPatch {o}{n}X, {rx0-x0}, {ry0-y0}\n'
        ys, xs = np.nonzero(m); ox0, ox1, oy0, oy1 = xs.min(), xs.max()+1, ys.min(), ys.max()+1; open(f'{ST}/graphics/glean/gore/{o.lower()}.png', 'wb').write(png(ov[oy0:oy1, ox0:ox1]))
        T += f'Sprite GC{k}{c}{chr(65+j)}0, {w}, {h}\n{{\n\tOffset {w//2}, {h//2}\n{body_}\tPatch {o}, {ox0-x0}, {oy0-y0}\n}}\n'; row += [KIND[q.kind], x0+w//2-l, t-(y0+h//2), w, h]
        g = Image.fromarray(im).resize((im.shape[1], im.shape[0])); show.paste(g, ((i % 4)*600+j*140-10, (i//4)*170), g)
    rows.append(row+[0]*(21-len(row)))
open(f'{ST}/textures.glean.gore.txt', 'w').write(T); S = '// made by gore/gorepack.py: for each of them (zombie, sergeant, imp, demon) and each way to be cut (head, chest, waist, down the middle): how many pieces, and\n// of each its kind, where its middle is (to the right of him, and up from his feet), and how wide and high it is\nextend class GleanGore\n{\n\tstatic int At(int set, int i)\n\t{\n\t\tstatic const int at[] = {\n'+',\n'.join('\t\t\t'+', '.join(map(str, r)) for r in rows)+'\n\t\t};\n\t\treturn at[set * 21 + i];\n\t}\n}\n'
open(f'{ST}/zscript/gyrolean_goreat.zs', 'w').write(S)
if len(sys.argv) > 2: show.save(sys.argv[2])
print(sum(os.path.getsize(f) for f in glob.glob(f'{ST}/graphics/glean/gore/*')), 'bytes', len(SETS), 'sets')
