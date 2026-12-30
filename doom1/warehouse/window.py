#!/usr/bin/env python3
"""Gyro Lean: the picture on Draco's glass. An old game that nobody has seen: a black dragon and a violet one, and between them,
at the bottom, a place for somebody. 80 by 80 dots. Usage: window.py graphicsdir spritesdir"""
import sys, os, math, io, struct, zlib
import numpy as np
from PIL import Image, ImageDraw
OUT, SPR = sys.argv[1:3]
here = os.path.dirname(os.path.abspath(__file__))
src = next(p for p in (here+'/../tools/make_shows.py', '/home/claude/doom3-gyro-lean/doom1/tools/make_shows.py') if os.path.exists(p))
code = open(src).read(); code = code[code.index('INK = '):code.index('WING = [')].replace('W, H = 124, 112', 'W, H = 80, 80'); exec(code)
def write(name, a): Image.fromarray(np.clip(a, 0, 255).astype('uint8'), 'RGBA').save(f'{OUT}/{name}.png')
def shifted(p, dx, dy): return [(x+dx, y+dy, r) for x, y, r in p]
def beast(col, belly, horn, skin, eye, big, head, jaw, look, wingup, reach):
    """upright, seen from the side, looks to the right. head: where it is; look: 0 straight on, 1 bowed down to whoever stands below"""
    c = Pic(); V = ramp(col); VD = ramp(dim(col, .6)); B = ramp(belly); G = ramp(horn); k = big; hx, hy = head
    at = lambda x, y, r: (x, y, r*k)
    # the wing behind it, up along the edge of the picture
    root = np.array((17., 37.)); wrist = np.array((11.+2*wingup, 13.-5*wingup)); tips = [np.array(t, float) for t in ((29+3*wingup, 4-2*wingup), (15, -3), (1, 6), (-3, 26), (1, 44))]
    allm = np.zeros((H, W), bool); cells = []
    for i in range(4):
        a, b = tips[i], tips[i+1]; mid = (a+b)/2*.68+wrist*.32; edge = [(1-t)**2*a+2*t*(1-t)*mid+t*t*b for t in np.linspace(0, 1, 9)]
        m = poly([wrist, *edge]+([root] if i == 3 else [])); cells.append(m & ~allm); allm |= m
    m = poly([wrist, tips[0], root+(6, 0), root]); cells.append(m & ~allm); allm |= m
    c.ink(allm); S = ramp(skin)
    for i, m in enumerate(cells): d = np.hypot(xx-wrist[0], yy-wrist[1]); g = np.where(d+BAY[yy.astype(int) % 4, xx.astype(int) % 4]*9 > 21, 1, 2)-(i % 2); c.a[m] = np.c_[S[np.clip(g[m], 0, 4)], np.full(m.sum(), 255)]
    for t in tips: part(c, [(*wrist, 1.2), (*((wrist+t)/2+(0, -1)), .9), (*t, .6)], G, scales=False)
    part(c, [(*root, 3.2), (*((root+wrist)/2+(2, 0)), 2.4), (*wrist, 1.7)], VD, scales=False)
    # tail, along the ground and up again
    part(c, [at(20, 66, 6.2), at(9, 72, 4.4), at(4, 63, 2.8), at(9, 55, 1.7), at(13, 57, .8)], V, B)
    # the far arm
    part(c, [at(22, 44, 2.8), at(28+4*reach, 45-4*reach, 2.1), at(32+6*reach, 40-6*reach, 1.3)], VD, scales=False)
    # spines
    for x, y, s in ((11, 52, 4), (12, 45, 4), (14, 38, 4), (17, 31, 4)): m = poly([(x-1, y+4), (x-5, y-1), (x+3, y-2)]); c.ink(m); c.put(m, tuple(G[2].astype(int)))
    neck = [at(18, 66, 7.6), at(14, 54, 8.4), at(16, 43, 7), at(17, 32, 4.8), at((17+hx)/2-1, min(24, hy+1)-6*look, 4.1), (hx-3, hy, 4.*k)]
    part(c, neck, V, B)
    # hind leg
    part(c, [at(20, 67, 5.6), at(27, 69, 3.4), at(23, 76, 2.4), at(30, 78, 1.7)], V, scales=False)
    # head: a line from the skull to the nose, turned down by "look"
    a = math.radians(4+62*look); u = np.array((math.cos(a), math.sin(a))); v = np.array((-u[1], u[0])); o = np.array((hx, hy), float); P = lambda l, s: tuple(o+u*l*k+v*s*k)
    if jaw > 0:
        j = math.radians(math.degrees(a)+26*jaw); w = np.array((math.cos(j), math.sin(j))); q = lambda l, s: tuple(o+w*l*k+np.array((-w[1], w[0]))*s*k)
        m = poly([P(1, 0), P(11, 1), q(9.5, 2), q(1, 2)]); c.ink(m); c.a[m] = (120, 14, 40, 255); part(c, [(*q(0, 3), 2.2*k), (*q(6, 2.6), 1.7*k), (*q(10, 2), 1.*k)], V, scales=False)
    part(c, [(*P(-2, 0), 4.6*k), (*P(4, .3), 3.5*k), (*P(10.5, .8), 2.4*k)], V, None if jaw else B, scales=False)
    for l in (6, 9, 11.4): p = P(l, 3.); m = poly([p, (p[0]+u[0]*1.4, p[1]+u[1]*1.4), (p[0]+v[0]*2.2, p[1]+v[1]*2.2)]); c.a[m] = (255, 250, 232, 255)
    for s, l in ((-3.6, 9), (-2.6, 7)): part(c, [(*P(-3, s), 1.7*k), (*P(-3-l*.6, s-2.4), 1.2*k), (*P(-3-l, s-1.4), .5)], G, scales=False)
    e = P(2.6, -1.4); m = np.hypot(xx-e[0], yy-e[1]) < 1.35*k; c.ink(m); c.a[m] = (*eye, 255); m = np.hypot(xx-e[0]-u[0]*.6, yy-e[1]-u[1]*.6) < .55; c.a[m] = (*INK, 255)
    # the near arm, with claws
    hand = (31+6*reach, 48-9*reach); part(c, [at(19, 47, 3.7), at(25+3*reach, 53-5*reach, 2.7), at(*hand, 2.)], V, scales=False)
    for d in (-1.8, 0, 1.8): m = poly([(hand[0], hand[1]+d-.6), (hand[0]+3.6, hand[1]+d*1.5), (hand[0], hand[1]+d+.6)]); c.ink(m); c.a[m] = (*horn, 255)
    return c.a
BLACK = dict(col=(44, 40, 66), belly=(126, 168, 62), horn=(150, 160, 120), skin=(70, 96, 44), eye=(170, 255, 60), big=1.06)
VIOLET = dict(col=(150, 62, 232), belly=(255, 206, 120), horn=(255, 196, 36), skin=(196, 50, 110), eye=(255, 236, 60), big=.94)
#         head      jaw look wing reach
POSES = [((24, 21), .4, 0., .3, .2), ((29, 25), 1., .1, .9, 1.), ((21, 17), .7, -.25, 0., .4), ((25, 24), 0., .45, .2, .1), ((26, 28), 0., .95, .1, 0.)]
for i, p in enumerate(POSES):
    write(f'GNWB{i}', beast(**BLACK, head=p[0], jaw=p[1], look=p[2], wingup=p[3], reach=p[4]))
    write(f'GNWV{i}', beast(**VIOLET, head=(p[0][0], p[0][1]+(3 if i in (0, 3, 4) else 0)), jaw=p[1], look=p[2], wingup=p[3], reach=p[4])[:, ::-1])
# ---- the sky behind them, a ground, and the lead of the window
a = np.zeros((80, 80, 4)); a[..., 3] = 255; t = np.floor((yy/80+BAY[yy.astype(int) % 4, xx.astype(int) % 4]*.12)*7)/7; a[..., 0] = 20+34*t; a[..., 1] = 12+14*t; a[..., 2] = 52+44*t
r = np.random.default_rng(5)
for _ in range(46): x, y = r.integers(0, 80), r.integers(0, 52); a[y, x, :3] = r.choice((120, 170, 230))
hill = 63+3*np.sin(np.arange(80)/7.)+2*np.sin(np.arange(80)/3.1); a[yy > hill[None, :]] = (30, 18, 44, 255); a[(yy > hill[None, :]) & (yy < hill[None, :]+1.5)] = (84, 52, 110, 255); write('GNWSKY', a)
a = np.zeros((80, 80, 4)); im = Image.new('L', (80, 80)); d = ImageDraw.Draw(im)
for l in (((40, 0), (40, 80)), ((0, 40), (28, 30), (40, 34), (52, 30), (80, 40)), ((0, 20), (22, 12), (40, 16), (58, 12), (80, 20)), ((0, 62), (24, 54), (40, 58), (56, 54), (80, 62)), ((20, 0), (16, 30), (26, 80)), ((60, 0), (64, 30), (54, 80))): d.line(l, fill=255, width=1)
d.ellipse((24, 52, 55, 83), outline=255); m = np.array(im) > 0; a[m] = (6, 5, 10, 255); a[np.roll(m, 1, 0) & ~m] = (255, 255, 255, 26); write('GNWLEAD', a)
# ---- a light from above, on the place in the middle
a = np.zeros((80, 80, 4)); half = 3+yy*.19; q = np.clip(1-np.abs(xx-39.5)/half, 0, 1); a[..., :3] = (255, 230, 160); lv = np.floor((q**.5*(.35+.5*yy/80)+BAY[yy.astype(int) % 4, xx.astype(int) % 4]*.14)*5)/5; a[..., 3] = np.where(q > 0, np.clip(lv, 0, 1)*170, 0); write('GNWBEAM', a)
# ---- the hero from behind: a helmet, a cloak, a sword. Nobody can see who that is
STEEL = [(38, 42, 62), (84, 94, 122), (150, 164, 190), (226, 236, 250)]; RED = [(70, 10, 26), (140, 22, 40), (204, 44, 52)]; HILT = (255, 196, 36)
def hero(step, sword, turn):
    im = Image.new('RGBA', (26, 34)); d = ImageDraw.Draw(im); s = (0, 1, 0, -1)[step % 4]; R = lambda x0, y0, x1, y1, c: d.rectangle((x0, y0, x1, y1), fill=c+(255,))
    ink = INK
    # legs
    for x, up in ((9, max(0, s)), (14, max(0, -s))): R(x-1, 24, x+3, 33-up*2, ink); R(x, 24, x+2, 32-up*2, STEEL[1]); R(x, 24, x, 32-up*2, STEEL[2]); R(x, 31-up*2, x+2, 32-up*2, STEEL[0])
    # cloak
    d.polygon([(8, 12), (17, 12), (20, 28+(s == 1)), (13, 30), (5, 28+(s == -1))], fill=RED[1]+(255,), outline=ink+(255,)); d.polygon([(9, 13), (12, 13), (10, 28), (7, 27)], fill=RED[2]+(255,)); d.line((15, 14, 17, 28), fill=RED[0]+(255,))
    # shoulders
    for x in (6, 16): R(x-1, 10, x+4, 15, ink); R(x, 11, x+3, 14, STEEL[2]); R(x, 11, x+3, 11, STEEL[3]); R(x, 14, x+3, 14, STEEL[1])
    # helmet: a crest, and a slit when he turns his head
    R(8, 1, 17, 11, ink); R(9, 2, 16, 10, STEEL[2]); R(9, 2, 10, 10, STEEL[3]); R(15, 3, 16, 10, STEEL[1]); R(9, 9, 16, 10, STEEL[1]); R(12, 0, 13, 6, RED[2])
    if turn: x = 8 if turn < 0 else 14; R(x, 5, x+3, 6, ink); R(x+(1 if turn < 0 else 2), 5, x+(1 if turn < 0 else 2), 5, (255, 240, 170)); R(7 if turn < 0 else 18, 5, 7 if turn < 0 else 18, 8, STEEL[2]) 
    # the sword: up, half, down
    if sword == 0: R(20, 0, 23, 17, ink); R(21, 0, 22, 14, STEEL[3]); R(22, 0, 22, 14, STEEL[2]); R(19, 14, 24, 15, HILT); R(21, 16, 22, 18, (120, 70, 30)); R(19, 15, 22, 17, STEEL[1])
    elif sword == 1:
        d.line((20, 18, 25, 9), fill=ink+(255,), width=4); d.line((20, 18, 25, 9), fill=STEEL[3]+(255,), width=2); R(18, 17, 22, 19, HILT)
    else: R(20, 16, 23, 33, ink); R(21, 20, 22, 33, STEEL[3]); R(22, 20, 22, 33, STEEL[2]); R(19, 19, 24, 20, HILT); R(20, 16, 22, 18, STEEL[1])
    return np.array(im)
for i in range(4): write(f'GNWH{i}', hero(i, 0, 0))
write('GNWH4', hero(0, 0, -1)); write('GNWH5', hero(0, 0, 1)); write('GNWH6', hero(0, 1, 0)); write('GNWH7', hero(0, 2, 0))

# ---- the dragon on the side of the machine, when it is only light: violet where it is dark, gold where it isn't
for i in range(4):
    d = np.array(Image.open(f'{OUT}/GNDRA{i}.png').convert('RGBA')).astype(float); lum = d[..., :3]@(.3, .5, .2)/255; lit_ = d[..., 3] == 253; lum[lit_] = np.array((.16, .42, .7))[np.clip(d[..., 1][lit_].astype(int), 0, 2)]
    k = np.clip(lum*1.25, 0, 1); k = np.floor(k*7)/6.; stops = np.array(((38, 6, 74), (120, 34, 196), (232, 92, 150), (255, 186, 60), (255, 246, 206)), float); q = np.clip(k, 0, 1)*4; j = np.minimum(q.astype(int), 3); f_ = (q-j)[..., None]
    o = np.zeros_like(d); o[..., :3] = stops[j]*(1-f_)+stops[j+1]*f_; o[..., 3] = np.where(d[..., 3] > 0, 255, 0); write(f'GNSD{i}', o)
# ---- and out here, seen from the front, all gold: it rises, and at the top it opens its wings. WSPR A to D
W, H = 176, 150; yy, xx = np.indices((H, W)).astype(float); M = W/2-.5
GOLDEN = np.array([(120, 44, 40), (214, 112, 30), (255, 184, 48), (255, 226, 120), (255, 252, 226)], float); DEEP = np.array([(90, 24, 60), (160, 60, 50), (224, 120, 40), (255, 176, 70), (255, 220, 140)], float)
def twin(m): return m | m[:, ::-1]
def rising(open_):
    c = Pic(); sh = (M-9, 66.)
    # one wing, and the same again on the other side
    spread = [((M-20, 34), [(M-24, 4), (M-34, 18), (M-38, 50), (M-30, 96)]), ((M-32, 32), [(M-46, 4), (M-60, 28), (M-58, 66), (M-38, 100)]), ((M-46, 34), [(M-72, 8), (M-82, 44), (M-70, 84), (M-42, 104)]), ((M-52, 30), [(M-84, 2), (M-87, 48), (M-76, 92), (M-44, 108)])][open_]
    wrist = np.array(spread[0]); root = np.array(sh); tips = [np.array(t, float) for t in spread[1]]+[root+(4, 34)]; half = Pic()
    for i in range(4):
        a, b = tips[i], tips[i+1]; mid = (a+b)/2*.74+wrist*.26; edge = [(1-t)**2*a+2*t*(1-t)*mid+t*t*b for t in np.linspace(0, 1, 9)]; m = poly([wrist, *edge]+([root] if i == 3 else [])); d = np.hypot(xx-wrist[0], yy-wrist[1])+BAY[yy.astype(int) % 4, xx.astype(int) % 4]*12
        half.ink(m); half.a[m] = np.c_[DEEP[np.clip(3-(d[m]/22).astype(int)+(i % 2), 0, 4)], np.full(m.sum(), 255)]
    m = poly([wrist, tips[0], root]); half.a[m & (half.a[..., 3] == 0)] = (*DEEP[2], 255)
    for t in tips[:4]: part(half, [(*wrist, 2.2), (*((wrist+t)/2+(0, -2)), 1.7), (*t, .8)], GOLDEN, scales=False)
    part(half, [(*root, 6), (*((root+wrist)/2+(3, 2)), 4.4), (*wrist, 3)], GOLDEN, scales=False); part(half, [(*wrist, 2), (wrist[0]-2, wrist[1]-8, .7)], GOLDEN, scales=False)
    c.a = np.where(half.a[..., 3:] > 0, half.a, half.a[:, ::-1])
    # tail, body, neck, head
    part(c, [(M, 104, 8), (M+9, 120, 5.4), (M+2, 134, 3.4), (M-9, 142, 1.8), (M-14, 139, .7)], GOLDEN)
    for s in (-1, 1): part(c, [(M+s*9, 98, 7), (M+s*15, 110, 4.4), (M+s*11, 122, 2.6), (M+s*15, 128, 1.4)], GOLDEN, scales=False)
    part(c, [(M, 100, 11), (M, 84, 14.5), (M, 68, 13), (M, 54, 8.5), (M, 42, 7)], GOLDEN)
    for y in range(52, 108, 5): m = (np.abs(xx-M) < 6.5-abs(y-80)*.07) & (yy >= y) & (yy < y+3.6); c.a[m] = (255, 252, 226, 255)
    for s in (-1, 1): part(c, [(M+s*11, 72, 5), (M+s*17, 84, 3.4), (M+s*10, 90, 2.2)], GOLDEN, scales=False)
    for s in (-1, 1): part(c, [(M+s*5, 28, 3), (M+s*11, 18, 2.4), (M+s*10, 7, .8)], GOLDEN, scales=False); part(c, [(M+s*7, 34, 2.6), (M+s*15, 32, 1.6), (M+s*19, 28, .6)], GOLDEN, scales=False)
    part(c, [(M, 31, 8.6), (M, 39, 6.6), (M, 46, 4.8)], GOLDEN, scales=False)
    for s in (-1, 1): m = poly([(M+s*2.5, 34), (M+s*7, 30), (M+s*6.4, 34.6)]); c.ink(m); c.a[m] = (255, 255, 255, 255); c.a[(np.abs(xx-(M+s*2.5)) < .9) & (np.abs(yy-47) < .9)] = (90, 24, 60, 255)
    a = c.a.copy(); ink = (a[..., :3] == INK).all(-1); a[ink] = (150, 60, 20, 255); return a
for i in range(4): save(f'{SPR}/WSPR{"ABCD"[i]}0.png', rising(i), (W//2, H//2))
a = np.zeros((33, 33, 4)); y, x = np.mgrid[0:33, 0:33]-16; k = np.maximum(np.exp(-np.abs(x)/5.)*(np.abs(y) < 1), np.exp(-np.abs(y)/5.)*(np.abs(x) < 1)); k = np.maximum(k, .8*np.exp(-np.hypot(x, y)/1.6)); a[..., :3] = (255, 250, 226); a[..., 3] = np.floor(np.clip(k, 0, 1)*8)/8*255; save(f'{SPR}/WGLIA0.png', a, (16, 16))
