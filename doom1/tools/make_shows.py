#!/usr/bin/env python3
"""Gyro Lean: what the arcade shows when you have earned it: the flying dragon, its coins, big letters and broken neon letters.
Pixels with alpha 253 are lit by the engine (see make_dragon_hud.py). usage: make_shows.py graphics sprites"""
import sys, os, struct, zlib, io, importlib.util
import numpy as np
from PIL import Image
GFX, SPR = sys.argv[1:3]
INK = (12, 5, 26); BODY = (150, 62, 232); GOLD = (255, 196, 36)
lit = lambda c, t: tuple(int(a + (255 - a) * t) for a in c); dim = lambda c, t: tuple(int(a * t) for a in c)
ramp = lambda c: np.array([dim(c, .34), dim(c, .62), c, lit(c, .34), lit(c, .72)], float)
BAY = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.
rng = np.random.default_rng(11)
def save(path, a, off=None):
    b = io.BytesIO(); Image.fromarray(a.astype('uint8'), 'RGBA').save(b, 'PNG'); b = b.getvalue()
    if off: c = b'grAb' + struct.pack('>ii', *off); b = b[:33] + struct.pack('>I', 8) + c + struct.pack('>I', zlib.crc32(c)) + b[33:]
    open(path, 'wb').write(b)
def grow(m):
    o = m.copy(); o[1:] |= m[:-1]; o[:-1] |= m[1:]; o[:, 1:] |= m[:, :-1]; o[:, :-1] |= m[:, 1:]; return o

# ---------------------------------------------------------------- the dragon, from round pieces, in a few hard steps of light
W, H = 124, 112
yy, xx = np.indices((H, W)).astype(float)
class Pic:
    def __init__(s): s.a = np.zeros((H, W, 4), 'uint8')
    def ink(s, m): o = grow(m) & ~m; s.a[o] = (*INK, 255)
    def put(s, m, c, al=255): s.a[m] = np.c_[c[m], np.full(m.sum(), al)] if isinstance(c, np.ndarray) and c.ndim == 3 else (*c, al)
def spline(p, n=14):
    p = np.array(p, float); q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]]); r = []
    for i in range(1, len(q) - 2):
        for t in np.linspace(0, 1, n, endpoint=False):
            a, b, c, d = q[i - 1:i + 3]; r.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(r + [p[-1]])
def tube(p):                    # x, y, radius along a line -> mask, light, how far along, how much it looks down
    best = np.full((H, W), 1e9); L = np.zeros((H, W)); S = np.zeros((H, W)); N = np.zeros((H, W)); s = spline(p)
    for i, (x, y, r) in enumerate(s):
        d = np.hypot(xx - x, yy - y) / max(r, .3); m = d < best
        nx = (xx - x) / max(r, .3); ny = (yy - y) / max(r, .3); nz = np.sqrt(np.clip(1 - nx ** 2 - ny ** 2, 0, 1)); l = -.42 * nx - .66 * ny + .62 * nz
        best[m] = d[m]; L[m] = l[m]; S[m] = i / len(s); N[m] = ny[m]
    return best <= 1, L, S, N
def shade(L, r, soft=.7):
    k = np.clip(np.floor((L * .5 + .5) * 5.2 - 1.25 + (BAY[yy.astype(int) % 4, xx.astype(int) % 4] - .5) * soft), 0, 4).astype(int); return r[k]
def part(pic, p, r, belly=None, scales=True, inked=True):
    m, L, S, N = tube(p)
    if inked: pic.ink(m)
    c = shade(L, r)
    if scales: q = ((xx + yy).astype(int) % 5 == 0) & ((xx - yy).astype(int) % 5 == 0) & (N < .3); c[q] *= .74
    if belly is not None: b = N > .34; k = shade(L + .35, belly); k[(S * 46).astype(int) % 3 == 0] *= .72; c[b] = k[b]
    pic.put(m, np.clip(c, 0, 255)); return m
def poly(pts):
    from PIL import ImageDraw
    im = Image.new('1', (W, H)); ImageDraw.Draw(im).polygon([tuple(p) for p in pts], fill=1, outline=1); return np.array(im)
WING = [((62, 28), [(74, 4), (52, 3), (32, 12), (26, 32)]), ((54, 36), [(44, 10), (24, 14), (12, 28), (20, 48)]), ((47, 56), [(20, 36), (8, 52), (12, 72), (30, 78)]), ((50, 78), [(36, 106), (20, 100), (14, 86), (26, 72)])]
def wing(pic, f, dx, dy, far):
    root = np.array((58 + dx, 56 + dy), float); wrist = np.array(WING[f][0], float) + (dx, dy); tips = [np.array(t, float) + (dx, dy) for t in WING[f][1]] + [root + (-16, 6)]
    allm = np.zeros((H, W), bool); cells = []
    for i in range(4):
        a, b = tips[i], tips[i + 1]; mid = (a + b) / 2 * .72 + wrist * .28         # the skin sags between the fingers
        edge = [(1 - t) ** 2 * a + 2 * t * (1 - t) * mid + t * t * b for t in np.linspace(0, 1, 9)]; m = poly([wrist, *edge] + ([root] if i == 3 else [])); cells.append(m & ~allm); allm |= m
    pic.ink(allm)
    for i, m in enumerate(cells):
        d = np.hypot(xx - wrist[0], yy - wrist[1]); o = np.zeros((H, W, 4), 'uint8'); g = np.where(d + BAY[yy.astype(int) % 4, xx.astype(int) % 4] * 6 > 32, 1, 0)
        if far: pic.a[m] = np.c_[ramp((120, 40, 180))[np.where(g[m] > 0, 1, 0)], np.full(m.sum(), 255)]
        else: pic.a[m] = np.c_[np.full(m.sum(), i * 40), np.where(d[m] < 13, 2, np.where(g[m] > 0, 1, 0) * (((xx + yy)[m].astype(int) % 2) == 0)), np.zeros(m.sum()), np.full(m.sum(), 253)]
    r = ramp(dim(GOLD, .6) if far else GOLD)
    for t in tips[:4]: part(pic, [(*wrist, 1.7), (*((wrist + t) / 2 + (0, -1)), 1.3), (*t, .7)], r, scales=False)
    part(pic, [(*root, 4.4), (*((root + wrist) / 2 + (2, 0)), 3), (*wrist, 2.4)], ramp(dim(BODY, .6) if far else BODY), scales=False)
    part(pic, [(*wrist, 1.5), (*(wrist + (3, -5)), .6)], r, scales=False)
def dragon(f, mouth):
    c = Pic(); V = ramp(BODY); VD = ramp(dim(BODY, .66)); B = ramp((255, 206, 120)); G = ramp(GOLD); bob = (2, 0, -2, -1)[f]
    P = lambda *q: [(x, y + bob * w, r) for x, y, r, w in q]
    wing(c, f, 9, -1 + bob, True)
    # tail with a tip of light
    part(c, P((40, 66, 9, 1), (24, 72, 6, .8), (12, 68, 3.6, .2), (6, 57, 2, -.5)), V, B)
    t = poly([(6, 60 - bob), (0, 50 - bob), (3, 43 - bob), (7, 47 - bob), (11, 41 - bob), (13, 51 - bob)]); c.ink(t); c.a[t] = (120, 0, 0, 253); c.a[t & (xx < 6)] = (120, 1, 0, 253)
    part(c, P((74, 72, 4, 1), (80, 80, 3, 1), (76, 86, 2, 1)), VD, scales=False); part(c, P((44, 74, 5, 1), (40, 84, 3, 1), (46, 90, 2, 1)), VD, scales=False)
    # spines of light down its back, behind the body
    for i, (x, y, s) in enumerate(((20, 64, 5), (30, 60, 6), (40, 55, 7), (50, 52, 7), (72, 46, 6), (79, 40, 6), (83, 32, 5))):
        m = poly([(x - 4, y + 5 + bob), (x - 3, y - s + bob), (x + 4, y + 4 + bob)]); c.ink(m); c.a[m] = (i % 6 * 40, 0, 0, 253); c.a[m & (xx < x - 1)] = (i % 6 * 40, 1, 0, 253)
    part(c, P((34, 66, 11, 1), (50, 64, 13.5, 1), (66, 62, 12, 1), (76, 54, 9, 1), (83, 43, 7.5, 1), (86, 34, 8, 1)), V, B)
    # head
    if mouth:
        part(c, P((90, 38, 4, 1), (99, 44, 3.4, 1), (107, 48, 2.2, 1)), ramp((255, 206, 120)), scales=False)
        m = poly([(93, 36 + bob), (112, 34 + bob), (107, 46 + bob), (94, 41 + bob)]); c.a[m] = (120, 10, 60, 255); m = poly([(97, 39 + bob), (108, 41 + bob), (106, 45 + bob), (98, 42 + bob)]); c.a[m] = (255, 90, 140, 255)
    part(c, P((90, 33, 8.6, 1), (99, 34, 6, 1), (108, 35, 4.6, 1)), V, None if mouth else B)
    for x, y, l in ((97, 39, 3), (102, 39, 3), (107, 38, 4)) if mouth else ((99, 40, 2), (106, 39, 3)): m = poly([(x, y + bob), (x + 2, y + bob), (x + 1, y + l + bob)]); c.a[m] = (255, 250, 232, 255)
    part(c, P((108, 31, 2.2, 1), (110, 30, 1.6, 1)), ramp(lit(BODY, .3)), scales=False); c.a[31 + bob, 110:112] = (*INK, 255)
    for q in (P((86, 28, 3, 1), (78, 21, 2.3, 1), (74, 12, .8, 1)), P((92, 26, 2.6, 1), (88, 17, 2, 1), (88, 8, .7, 1))): part(c, q, G, scales=False)
    m = poly([(84, 38 + bob), (72, 36 + bob), (78, 41 + bob), (74, 47 + bob), (85, 45 + bob)]); c.ink(m); c.a[m] = (40, 0, 0, 253); c.a[m & (yy < 40 + bob)] = (40, 1, 0, 253)
    # an eye that means it
    m = poly([(92, 31 + bob), (98, 28 + bob), (99, 32 + bob), (94, 33 + bob)]); c.ink(m); c.a[m] = (255, 236, 40, 255); c.a[29 + bob:33 + bob, 97] = (170, 10, 40, 255); m = poly([(89, 28 + bob), (99, 25 + bob), (100, 28 + bob), (91, 31 + bob)]); c.put(m, dim(BODY, .5)); 
    part(c, P((66, 74, 5, 1), (73, 84, 3.2, 1), (70, 92, 2.2, 1)), V, scales=False); part(c, P((38, 74, 7, 1), (32, 86, 4, 1), (40, 94, 2.4, 1)), V, scales=False)
    for x, y in ((70, 93), (73, 92), (40, 95), (43, 94)): m = poly([(x, y + bob), (x + 2, y + bob), (x + 2, y + 4 + bob)]); c.ink(m & (yy < H - 1)); c.a[m] = (*GOLD, 255)
    wing(c, f, 0, bob, False)
    return c.a
for f in range(4):
    for k, n in enumerate('AB'): save(f'{GFX}/GNDR{n}{f}.png', dragon(f, k))

# ---------------------------------------------------------------- its breath: the fire of the horns on the bar (make_dragon_hud.py), lying down: ink, three lit layers, white at the mouth
def blaze(w, h, ox, oy, ang, tongues, core, loose, f, F):
    y, x = np.indices((h, w)).astype(float); np.seterr(invalid='ignore'); ca, sa = np.cos(np.radians(ang)), np.sin(np.radians(ang)); al = (x - ox) * ca + (y - oy) * sa; ac = (y - oy) * ca - (x - ox) * sa
    a = np.zeros((h, w, 4)); tau = 2 * np.pi
    def shape(size, long):
        m = np.zeros((h, w), bool)
        for L, R, off, ph, root in tongues:
            L = L * (1 + .10 * np.sin(tau * (f / F + ph))); q = np.clip(al / L, 0, 1.01); u = np.clip(q / long, 0, 1.01); sway = np.sin(tau * (q * 1.15 - f / F + ph)) * R * .42 * q + off * q * (.55 + .45 * size)
            r = R * size * (root + (1 - root) * np.sin(np.pi * np.clip(q * .82 + .06, 0, 1)) ** .9) * np.clip(1 - u, 0, 1) ** .55 * (1 + .16 * np.sin(tau * (q * 2.6 - 2 * f / F + ph * 2)))
            m |= (al >= 0) & (u <= 1) & (np.abs(ac - sway) <= r)
        return m
    for size, long, hue in ((1, 1, 5), (.74, .80, 0), (.50, .60, 1), (.30, .42, 2)):
        m = shape(size, long); a[m] = (hue * 40, 0, 0, 253); a[m & ~np.roll(m, 1, 0)] = (hue * 40, 1, 0, 253)
    a[shape(.22, core)] = (255, 255, 255, 255)
    for i, (d, off, r) in enumerate(loose):                 # what tears off at its end
        k = (f / F + i * .37) % 1; m = np.hypot(al - d * (.92 + .22 * k), (ac - off * (1 + .5 * k)) * 1.25) <= r * (1 - .75 * k); m &= a[..., 3] == 0; a[m] = ((i * 2 + 1) % 6 * 40, 0, 0, 253); a[m & ~np.roll(m, 1, 0)] = ((i * 2 + 1) % 6 * 40, 1, 0, 253)
    o = grow(a[..., 3] > 0) & (a[..., 3] == 0); a[o] = (*INK, 255); return a
for big, k in enumerate((.38, .7, 1)):
    for f in range(6):
        save(f'{GFX}/GNFR{big}{f}.png', blaze(136, 84, 5, 14, 19.5, [(106 * k, 15 * k ** .6, 0, 0, .2), (82 * k, 9 * k ** .6, 19 * k, .4, .16), (88 * k, 8 * k ** .6, -18 * k, .75, .16), (62 * k, 6 * k ** .6, 24 * k, .1, .1), (60 * k, 5 * k ** .6, -22 * k, .3, .1)], .30, [(108 * k, 9 * k, 4.4), (100 * k, -13 * k, 3.6), (94 * k, 22 * k, 3)], f, 6))
for f in range(6):                                          # and where it eats a picture: one flame of the seam
    save(f'{GFX}/GNFW{f}.png', blaze(52, 28, 2, 14, 0, [(40, 10.5, 0, 0, .12), (30, 7, 7, .4, .12), (32, 6, -7, .7, .12)], .40, [(43, 4, 2.2), (39, -6, 1.8)], f, 6))

# ---------------------------------------------------------------- its coin: two arrows stamped into gold
def coin(n, k, frames, plain=False, pure=False):
    c = np.zeros((n, n, 4), 'uint8'); y, x = np.indices((n, n)); m = (n - 1) / 2; R = m - .6; t = k / frames * np.pi; w = np.cos(t); side = abs(np.sin(t)) * n * .10; e = max(abs(w), .06)
    X = (x - m) / R; Y = (y - m) / R; face = (X / e) ** 2 + Y ** 2 <= 1; s = np.sign(w) or 1; rim = ((x - m + s * side) / R / e) ** 2 + Y ** 2 <= 1
    al = face | rim; o = grow(al) & ~al; c[o] = (*INK, 255); g = np.array([(120, 30, 0), (224, 92, 0), (255, 168, 0), (255, 222, 20), (255, 255, 255)], float) if pure else ramp(GOLD); c[rim] = (*g[1], 255); c[rim & (y % 2 == 0)] = (*g[0], 255)
    u = X / e * (1 if w > 0 else -1); r = np.hypot(u, Y); L = np.clip((-.5 * u - .75 * Y) * .5 + .5, 0, 1); b = BAY[y % 4, x % 4]
    k5 = np.clip(np.floor(1.4 + L * 2.2 + b * .7), 0, 4).astype(int); k5[r > .80] = np.clip(np.floor(1.1 + (1 - L)[r > .80] * 1 + (L > .55)[r > .80] * 2.2), 0, 4); k5[(r > .72) & (r <= .80)] = 0
    if plain: k5[r <= .72] = np.clip(np.floor(.2 + b * .9 + (Y + 1) * .35), 0, 1)[r <= .72]          # dark and hollow: a letter goes in there
    for q in () if plain else (-.30, .16): d = np.abs(u - (q + .34 - np.abs(Y) * .72)); z = (d < .125) & (np.abs(Y) < .5); k5[z] = 4; z = (d < .125) & (np.abs(Y) < .5) & (np.roll(z, 1, 0) == 0); sh = np.roll(np.roll(d < .125, 1, 0), 1, 1) & (np.abs(Y) < .56) & ~(d < .125) & (r < .72); k5[sh] = 0
    c[face] = np.c_[g[k5[face]], np.full(face.sum(), 255)]
    if plain: return c
    gl = face & (np.abs(u + Y * .5 - (.5 - k / frames * 1.6)) < .1) & (r < .72); c[gl, :3] = 255
    return c
for k in range(8): save(f'{SPR}/GNOC{"ABCDEFGH"[k]}0.png', coin(34, k, 8, pure=True), (17, 32))        # on the ground: only pure colours get through the arcade's eyes
for k in range(8): save(f'{SPR}/GNOA{"ABCDEFGH"[k]}0.png', coin(34, k, 8), (17, 17)); save(f'{SPR}/GNOB{"ABCDEFGH"[k]}0.png', coin(13, k, 8), (6, 6))

save(f'{GFX}/GNMEDAL.png', coin(38, 0, 8, True))

# ---------------------------------------------------------------- letters
spec = importlib.util.spec_from_file_location('f', os.path.join(os.path.dirname(os.path.abspath(__file__)), 'make_arcade_font.py')); f = importlib.util.module_from_spec(spec); sys.argv = ['', '/tmp/_letters']; spec.loader.exec_module(f)
def three(b):                  # three times as large, with the corners cut
    h, w = b.shape; q = np.pad(b, 1); o = np.zeros((h * 3, w * 3), bool)
    for y in range(h):
        for x in range(w):
            A, B, C, D, E, F, G_, H_, I = q[y:y + 3, x:x + 3].ravel(); k = np.full((3, 3), E)
            if B != H_ and D != F: k[0, 0] = D if D == B else E; k[0, 2] = F if B == F else E; k[2, 0] = D if D == H_ else E; k[2, 2] = F if H_ == F else E
            o[y * 3:y * 3 + 3, x * 3:x * 3 + 3] = k
    return o
GL = {c: np.array([ch == '#' for ch in b]).reshape(6, 5) for c, b in f.G.items()}
GL[','] = np.array([c == '#' for c in '....................' + '..#..' + '.#...']).reshape(6, 5)
for ch, b in GL.items():
    if ch == '!': b = b.copy(); 
    big = np.pad(three(b), ((2, 5), (2, 5))); h, w = big.shape; a = np.zeros((h, w, 4)); y, x = np.indices((h, w))
    deep = big.copy()
    for d in range(1, 4): deep |= np.roll(np.roll(big, d, 0), d, 1)
    o = grow(grow(deep) & (grow(deep) | deep)) & ~deep; a[grow(deep) & ~deep] = (*INK, 255); a[deep] = (74, 20, 140, 255); a[deep & ((x + y) % 2 == 0)] = (52, 12, 104, 255)
    a[big] = np.c_[(np.clip((y - 2) // 6, 0, 2) * 40)[big], np.zeros((big.sum(), 2)), np.full(big.sum(), 253)]
    up = big & ~np.roll(big, 1, 0); lf = big & ~np.roll(big, 1, 1); dn = big & ~np.roll(big, -1, 0); rt = big & ~np.roll(big, -1, 1)
    a[(dn | rt), 1] = np.where(big, 2, a[..., 1])[(dn | rt)]; a[(up | lf), 1] = np.where(big, 1, a[..., 1])[(up | lf)]
    save(f'{GFX}/GNW{ord(ch):02X}.png', a)

