"""Doom Zoom: what the knight's sword leaves of them, cut out of Doom's own pictures. (Made from the WAD on the spot: nothing of it is kept in here.) gore.py back.png out.png"""
import sys, math, numpy as np; sys.path.insert(0, '/tmp/sw'); from wad import patch, pal; from PIL import Image
PAL = pal.astype(float); rng = np.random.default_rng(7)
RED = [pal[i] for i in (178, 181, 183, 184, 186, 187, 189, 191)]; BONE = [pal[i] for i in (80, 84, 90, 96)]; PINK = [pal[i] for i in (16, 20, 24, 28, 34)]
P = 40           # room round the picture for what hangs off it
def body(k): im, l, t = patch(k); a = np.asarray(im); o = np.zeros((a.shape[0]+2*P, a.shape[1]+2*P, 4), np.uint8); o[P:-P, P:-P] = a; return o, l+P, t+P
def shade(c, k): return np.clip(np.array(c, float)*k, 0, 255)
def near(a):     # back to Doom's colors
    m = a[..., 3] > 0; x = a[m][:, :3].astype(float); a = a.copy(); a[m, :3] = pal[((x[:, None]-PAL[None])**2*np.array([.3, .59, .11])).sum(-1).argmin(1)]; return a
def turn(a, deg, at):
    h, w = a.shape[:2]; c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg)); y, x = np.mgrid[:h, :w]; dx, dy = x-at[0], y-at[1]; u = np.rint(at[0]+c*dx-s*dy).astype(int); v = np.rint(at[1]+s*dx+c*dy).astype(int); ok = (u >= 0)&(v >= 0)&(u < w)&(v < h); o = np.zeros_like(a); o[ok] = a[v[ok], u[ok]]; return o
def rows(a): m = a[..., 3] > 0; return m
def inside(y, top, bot, x, w):   # what you see of the cut, at a height from head (0) to crotch (1), x: 0 at the skin to w at the far rim
    k = (y-top)/max(1, bot-top); e = x/max(1, w-1)
    if x == 0 or x >= w-1: return shade(RED[6], .9)                                    # the skin's edge
    if k < .17: return shade(BONE[1], .95) if x in (1, w-2) or k < .03 else shade(PINK[(y*3+x*5) % 3], .9+.15*math.sin(y*2.1+x*1.7))      # skull and what is in it
    if k < .24: return BONE[2] if abs(x-w//2) < 1 and y % 2 else RED[4]
    if k < .58: return BONE[y//4 % 2+1] if y % 4 == 0 and x < w-2 else RED[3+(x+y//4) % 3]          # ribs
    if k < .86: return PINK[2+int(1.5+1.5*math.sin(y*1.6+x*1.1))] if x < w-2 else RED[5]          # guts
    return RED[5]
def down(a, cx):
    m = rows(a); ys = np.nonzero(m[:, cx-1:cx+2].any(1))[0]; top, bot = ys[0], ys[-1]; cont = [y for y in ys if m[y, cx-1:cx+2].all()]; bot = max(cont) if cont else bot; L, R = a.copy(), a.copy(); L[:, cx:] = 0; R[:, :cx] = 0
    for y in range(top, bot+1):
        k = (y-top)/max(1, bot-top); w = int(round(3+3.2*math.sin(math.pi*min(1, k*1.02))**.6+(1.2 if k < .17 else 0)))
        for x in range(w):
            c = inside(y, top, bot, x, w); L[y, cx+x] = (*np.clip(shade(c, 1.0), 0, 255).astype(np.uint8), 255); R[y, cx-1-x] = (*np.clip(shade(c, .74), 0, 255).astype(np.uint8), 255)
    for h, sg in ((L, 1), (R, -1)):          # it hangs out
        for j in range(5):
            x, y = cx+sg*rng.integers(2, 5), top+int((bot-top)*rng.uniform(.3, .9))
            for q in range(rng.integers(4, 11)): h[min(y+q, a.shape[0]-1), x] = (*RED[5 if q % 3 else 3], 255)
    return near(L), near(R), top, bot
def across(a, cy, r=.30, half=None, mid=0):
    """the cut at a height: what is above it, and what is below with its top open"""
    m = rows(a); xs = np.nonzero(m[cy])[0]; runs = np.split(xs, np.nonzero(np.diff(xs) > 1)[0]+1); run = max(runs, key=len); U, D = a.copy(), a.copy(); X_ = np.arange(a.shape[1]); Y_ = np.arange(a.shape[0])[:, None]
    if half: run = np.arange(mid-half, mid+half+1); up = (Y_ < cy)&(abs(X_-mid) <= half+1); U[~up] = 0; D[up] = 0          # only his head
    else: up = (Y_ < cy)|(Y_ < cy+14)&((X_ < run[0])|(X_ > run[-1])); U[~up] = 0; D[up] = 0          # his arms go with the rest of him
    runs = [run]
    for f, sg in ((D, -1), (U, 1)):
        for rn in runs:
            x0, x1 = rn[0], rn[-1]; c, hw = (x0+x1)/2, (x1-x0)/2+.5; hh = max(1., hw*r)
            for y in range(int(-hh-1), int(hh+2)):
                for x in range(x0, x1+1):
                    e = ((x-c)/hw)**2+(y/hh)**2
                    if e > 1: continue
                    yy = cy+y+(0 if sg < 0 else -1)
                    if e > .72: q = RED[6]
                    elif len(rn) == len(run) and abs(x-c) < 1.1 and abs(y) < .9: q = BONE[1]
                    elif len(rn) < len(run) and e < .2: q = BONE[2]
                    else: q = [RED[3], RED[4], RED[5], RED[3], RED[2], PINK[4], RED[4]][rng.integers(0, 7)]
                    f[yy, x] = (*shade(q, 1. if sg < 0 else .62).astype(np.uint8), 255)
        for j in range(8):
            x = int(rng.integers(run[0]+1, run[-1]))
            for q in range(rng.integers(3, 10)):
                yy = cy+2+q
                if f is U and not half or f[yy, x, 3]: f[yy, x] = (*RED[5 if q % 3 else 3], 255)
    return near(U), near(D)
def chest(a, cy, torso):
    """where the bullets go: his chest, and both arms with it. What is above, what is below, and the two arms"""
    m = rows(a); X_ = np.arange(a.shape[1])[None]; Y_ = np.arange(a.shape[0])[:, None]; x0, x1 = torso; U, D = a.copy(), a.copy(); U[cy:] = 0; D[:cy] = 0; low = Y_ >= cy; ho = Y_ < cy+24; arms = []
    for side in (X_ < x0, X_ > x1): w = low&side&ho; A_ = a.copy(); A_[~w] = 0; D[w] = 0; arms.append(A_)
    def open_(f, r0, r1, up):
        c, hw = (r0+r1)/2, (r1-r0)/2+.5; hh = max(1., min(hw*.30, 3.2))
        for y in range(int(-hh-1), int(hh+2)):
            for x in range(int(r0), int(r1)+1):
                e = ((x-c)/hw)**2+(y/hh)**2
                if e > 1: continue
                q = RED[6] if e > .74 else BONE[1] if hw < 5 and e < .22 else BONE[2] if hw >= 5 and .30 < e < .52 and (x+y) % 3 == 0 else PINK[3] if hw >= 5 and abs(abs(x-c)-hw*.42) < hw*.24 and abs(y) < hh*.6 else [RED[3], RED[4], RED[5], RED[2]][rng.integers(0, 4)]; f[cy+y-up, x] = (*shade(q, .66 if up else 1.).astype(np.uint8), 255)
        for j in range(int(hw)):
            x = int(rng.integers(int(r0), int(r1)+1))
            for q in range(rng.integers(2, 9)):
                if up or f[cy+2+q, x, 3]: f[cy+2+q-up, x] = (*RED[5 if q % 3 else 3], 255)
    xs = np.nonzero(m[cy])[0]; l_ = xs[xs < x0-0]; r_ = xs[xs > x1+0]; open_(D, x0, x1, 0); open_(U, x0, x1, 1)
    for k, e in ((0, l_), (1, r_)):
        if len(e) > 1: open_(arms[k], e[0], e[-1], 0); open_(U, e[0], e[-1], 1)
    return near(U), near(D), [near(q) for q in arms]
def spray(n, x, y, sx, sy, up=0):
    a = np.zeros((140, 160, 4), np.uint8)
    for i in range(n):
        u, v = int(x+rng.normal(0, sx)), int(y+rng.normal(0, sy)-up*rng.random()); s = rng.integers(1, 3)
        if 1 < u < 156 and 1 < v < 136: a[v:v+s, u:u+s] = (*RED[rng.integers(1, 6)], 255)
    return a
class Scene:
    def __init__(s, back, crop): s.im = Image.open(back).convert('RGB').resize((1280, 720)).crop(crop).resize((900, 506), Image.LANCZOS)
    def put(s, a, x, foot, k=5., light=.95):
        """x: where its cx goes, foot: where its feet stand, in the picture; k: a pixel's width"""
        arr, cx, ty = a; im = np.asarray(arr).copy(); im[..., :3] = np.clip(im[..., :3]*light, 0, 255); im = Image.fromarray(im).resize((int(arr.shape[1]*k), int(arr.shape[0]*k*1.2)), Image.NEAREST); s.im.paste(im, (int(x-cx*k), int(foot-ty*k*1.2)), im)
if __name__ == '__main__':
    BACK, OUT = sys.argv[1:3]; C = (190, 130, 1090, 636); a, l, t = body('TROOA1'); m = rows(a); foot = t; out = []
    def shot(): return Scene(BACK, C)
    # 1: whole, for the size of it. 2: the waist. 3: the head. 4: down the middle
    s = shot(); s.put((a, l, foot), 450, 470); out.append((s, 'Before'))
    s = shot(); cy = foot-24; U, D = across(a, cy); s.put((spray(60, 80, 60, 16, 8, 10), 80, 100), 450, 470); s.put((D, l, foot), 450, 470); s.put((turn(U, 38, (l, cy)), l, foot), 385, 448); out.append((s, 'Sideways cut'))
    s = shot(); cy = foot-41; U, D = across(a, cy, .36, 5, l); s.put((spray(50, 80, 46, 6, 10, 22), 80, 100), 450, 470); s.put((D, l, foot), 450, 470); s.put((turn(U, -48, (l, cy-5)), l, foot), 575, 420); out.append((s, 'Sideways cut, high'))
    s = shot(); L, R, top, bot = down(a, l); s.put((spray(70, 80, 60, 7, 20, 14), 80, 100), 450, 470); s.put((turn(L, 17, (l-6, foot)), l, foot), 428, 470); s.put((turn(R, -17, (l+6, foot)), l, foot), 472, 470); out.append((s, 'Overhead, dead center'))
    from PIL import ImageDraw, ImageFont; W, H = 900, 506; o = Image.new('RGB', (2*W+12, 2*H+12), (8, 7, 9)); d = ImageDraw.Draw(o); F = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 28)
    for i, (s, n) in enumerate(out): x, y = i % 2*(W+12), i//2*(H+12); o.paste(s.im, (x, y)); d.text((x+18, y+12), n, (255, 214, 120), font=F, stroke_width=3, stroke_fill=(0, 0, 0))
    o.save(OUT)
