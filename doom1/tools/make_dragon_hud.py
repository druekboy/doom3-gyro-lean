#!/usr/bin/env python3
"""Gyro Lean: the bar of the arcade world: a dragon with the marine's picture in its mouth, and its claw on the ammo.
Pixels with alpha 253 are lit by the engine: red = which colour (times 40), green = 0 plain, 1 bright, 2 dark.
usage: make_dragon_hud.py outdir"""
import sys, os
import numpy as np
from PIL import Image, ImageDraw
W, H = 128, 50
INK = (12, 5, 26); BODY = (150, 62, 232); BACK = (84, 30, 140); BELLY = (255, 200, 120); GOLD = (255, 196, 36); PINK = (255, 60, 150); BONE = (255, 250, 232); SCREEN = (20, 9, 50)
lit = lambda c, t: tuple(int(a + (255 - a) * t) for a in c); dim = lambda c, t: tuple(int(a * t) for a in c)
class Art:
    def __init__(s): s.a = np.zeros((H, W, 4), 'uint8')
    def mask(s, *p):
        im = Image.new('1', (W * 1, H)); d = ImageDraw.Draw(im)
        for q in p: d.polygon(q, fill=1, outline=1)
        return np.array(im)
    def ink(s, m):
        o = np.zeros_like(m)
        o[1:] |= m[:-1]; o[:-1] |= m[1:]; o[:, 1:] |= m[:, :-1]; o[:, :-1] |= m[:, 1:]; s.a[o & ~m] = (*INK, 255)
    def edges(s, m):
        z = np.zeros_like(m); up, dn, lf, rt = z.copy(), z.copy(), z.copy(), z.copy()
        up[1:] = m[1:] & ~m[:-1]; up[0] = m[0]; dn[:-1] = m[:-1] & ~m[1:]; lf[:, 1:] = m[:, 1:] & ~m[:, :-1]; rt[:, :-1] = m[:, :-1] & ~m[:, 1:]; return up, dn, lf, rt
    def solid(s, m, c, hi=.5, lo=.6, ink=True):
        if ink: s.ink(m)
        up, dn, lf, rt = s.edges(m); s.a[m] = (*c, 255); s.a[rt] = (*dim(c, .78), 255); s.a[dn] = (*dim(c, lo), 255); s.a[lf] = (*lit(c, hi * .55), 255); s.a[up] = (*lit(c, hi), 255)
    def light(s, m, phase):          # a piece that the engine lights
        s.ink(m); up, dn, lf, rt = s.edges(m); s.a[m] = (phase % 6 * 40, 0, 0, 253); s.a[rt | dn] = (phase % 6 * 40, 2, 0, 253); s.a[lf | up] = (phase % 6 * 40, 1, 0, 253)
    def poly(s, p, c, **k): s.solid(s.mask(p), c, **k)
    def rect(s, x, y, w, h, c): s.a[max(y, 0):y + h, max(x, 0):x + w] = (*c, 255)
    def scales(s, m, c):             # little arches
        yy, xx = np.indices((H, W)); r = yy // 3; u = (xx + (r % 2) * 3) % 6; v = yy % 3
        arch = m & (((v == 2) & (u >= 2) & (u <= 3)) | ((v == 1) & ((u == 1) | (u == 4))) | ((v == 0) & ((u == 0) | (u == 5))))
        s.a[arch] = (*dim(c, .72), 255); s.a[m & (v == 1) & (u >= 2) & (u <= 3)] = (*lit(c, .16), 255)
    def save(s, name): Image.fromarray(s.a, 'RGBA').save(f'{sys.argv[1]}/{name}.png')
def beam(c, x0, x1, y, first):    # what runs along the top: a row of cabinet bulbs on a dark rail
    c.solid(c.mask([(x0, y), (x1, y), (x1, y + 6), (x0, y + 6)]), (44, 24, 104), hi=.45, lo=.5)
    for i, x in enumerate(range(x0 + 2, x1 - 3, 6)): c.light(c.mask([(x, y + 2), (x + 3, y + 2), (x + 3, y + 4), (x, y + 4)]), i + first)
def window(c, x, y, w, h=60):     # a little screen with a bright rim
    c.rect(x - 3, y - 2, w + 6, h, INK); c.rect(x - 2, y - 1, w + 4, h, GOLD); c.rect(x - 2, y - 1, w + 4, 1, lit(GOLD, .6)); c.rect(x + w + 1, y, 1, h, dim(GOLD, .6)); c.rect(x - 1, y, w + 2, h, INK); c.a[y + 1:50, x:x + w] = 0
def stamp(c, x, y, rows, pal):
    for j, r in enumerate(rows):
        for i, k in enumerate(r):
            if k in pal: c.a[y + j, x + i] = (*pal[k], 255)
HEART = ['.kk.kk.', 'krrkrrk', 'krWrrrk', 'krrrrrk', '.krrrk.', '..krk..', '...k...']
SHIELD = ['kkkkkkk', 'kWWWWWk', 'kWbbbok', 'kWbWbok', 'kWbbbok', '.kWbok.', '..kok..']
def head(kind, grip):          # grip 0 to 5: the worse you feel the further its jaws have closed on you
    c = Art(); roar = kind == 2; down = (0, 1, 2, 2, 3, 4)[grip]; X = lambda s, v: 39.5 + s * v; P = lambda s, p: c.mask([(X(s, x), y) for x, y in p])
    # the cabinet it sits on
    back = c.mask([(0, 15), (116, 15), (118, 18), (118, 49), (0, 49)]); c.solid(back, BACK, hi=.35); c.scales(back & ~c.edges(back)[0], BACK)
    beam(c, 62, 114, 13, 0)
    # its tail hangs over the end
    c.solid(c.mask([(110, 13), (118, 13), (124, 18), (126, 26), (123, 34), (117, 40), (119, 32), (120, 26), (117, 21), (110, 20)]), BODY)
    c.light(c.mask([(122, 32), (127, 38), (122, 40), (119, 48), (116, 40), (111, 39), (117, 34)]), 4)
    for i in range(3): c.rect(3, 19 + 10 * i, 12, 10, INK); c.rect(4, 20 + 10 * i, 11, 8, SCREEN); c.rect(4, 20 + 10 * i, 11, 1, (70, 40, 140))
    for x in (65, 88): window(c, x, 21, 18)
    stamp(c, 71, 13, HEART, dict(k=INK, r=(255, 36, 56), W=(255, 255, 255))); stamp(c, 94, 13, SHIELD, dict(k=INK, b=(28, 150, 255), W=(255, 236, 130), o=(224, 140, 20)))
    base = c; c = Art()
    # fire for a mane: three tongues to a side and one on top, all lit
    for s in (-1, 1):
        c.light(P(s, [(19, 15), (25, 14), (31, 17), (24, 18), (24, 23), (20, 27)]), 5)
        c.light(P(s, [(16, 12), (24, 10), (32, 12), (28, 16), (24, 17), (20, 22)]), 4)
        c.light(P(s, [(4, 9), (5, 2), (8, 5), (11, 1), (13, 6), (15, 11)]), 2)
    c.light(c.mask([(35, 8), (37, 3), (39, 0), (40, 0), (42, 3), (44, 8)]), 0)
    # horns with a branch
    for s in (-1, 1):
        c.solid(P(s, [(13, 8), (20, 6), (26, 5), (30, 3), (33, -1), (35, 3), (33, 8), (28, 11), (21, 13), (15, 14)]), GOLD, hi=.7)
        for x, y in ((21, 7), (25, 6), (29, 5)): c.rect(int(X(s, x)), y, 1, 4, dim(GOLD, .6))
    # skull, cheeks down both sides of the picture
    skull = c.mask([(25, 11), (33, 6), (46, 6), (54, 11), (60, 18), (62, 27), (60, 49), (19, 49), (17, 27), (19, 18)]); c.solid(skull, BODY)
    side = skull & (np.indices((H, W))[0] > 22); c.scales(side & ~c.edges(skull)[2] & ~c.edges(skull)[3], BODY)
    # belly plates of the snout
    c.solid(c.mask([(36, 7), (43, 7), (47, 14), (49, 21), (30, 21), (32, 14)]), lit(BODY, .3), ink=False, hi=.7)
    for y, w in ((9, 2), (12, 3)): c.rect(39 - w, y, 2 * w + 2, 1, dim(BODY, .72))
    for x in (33, 43): c.rect(x, 16, 4, 3, INK); c.rect(x, 15, 4, 1, lit(BODY, .8)); 
    if roar:
        for x in (34, 44): c.rect(x, 17, 2, 2, (255, 132, 0))
    # great angry eyes
    for s in (-1, 1):
        if kind == 1:
            m = P(s, [(9, 18), (20, 14), (20, 15), (9, 19)]); c.a[m] = (*INK, 255)
        else:
            m = P(s, [(8, 17), (12, 12), (20, 10), (20, 16), (15, 19), (9, 19)]); c.ink(m); u, d, *_ = c.edges(m); c.a[m] = (255, 255, 255, 255) if roar else (255, 240 - 38 * grip, 40, 255); c.a[d] = (255, 150 - 26 * grip, 0, 255)
            x = int(X(s, 13)) - (0 if s < 0 else 1); c.rect(x, 13, 2, 5, (170, 10, 40)); c.rect(x + (s < 0), 14, 1, 1, (255, 255, 255))
        c.solid(P(s, [(6, 17), (8, 12), (20, 7), (22, 9), (21, 11), (12, 13), (8, 18)]), dim(BODY, .55), hi=.45, ink=False)
    # its mouth is a screen
    c.rect(20, 21, 39, 29, INK); c.a[22:50, 21:58] = 0
    c.rect(20, 20, 39, 2, (214, 40, 92)); c.rect(20, 20, 39, 1, (255, 120, 160))
    for x, n in ((21, 12 if roar else 9), (52, 12 if roar else 9)): c.solid(c.mask([(x, 21), (x + 5, 21), (x + (1 if x < 30 else 4), 21 + n + grip)]), BONE, hi=.2, lo=.75)
    for x in (28, 33, 38, 43, 48): c.solid(c.mask([(x, 21), (x + 3, 21), (x + 1.5, 24 + roar + grip * .9 * (1 if x in (28, 48) else .6))]), BONE, hi=.2, lo=.75)
    # whiskers of light, curling out under the eyes
    for s in (-1, 1):
        for i, (x, y) in enumerate(((17, 22), (18, 22), (19, 23), (20, 24), (21, 25), (21, 26), (22, 27), (22, 28), (21, 29), (20, 29))): c.a[y, int(X(s, x) - (s > 0) * 0)] = (40, 1, 0, 253)
    # the head comes down over the cabinet, the lower jaw comes up
    base.a[22 + down:50, 21:58] = 0; top = np.zeros_like(c.a); top[down:] = c.a[:H - down]; m = top[..., 3] > 0; base.a[m] = top[m]; c = base
    for x in (22, 53): c.solid(c.mask([(x, 49), (x + 3, 49), (x + 1.5, 42 - 1.3 * grip)]), BONE, hi=.2, lo=.75)
    for x, h in ((27, 2.2), (49, 2.2), (32, 1.5), (44, 1.5)):
        if grip > 1: c.solid(c.mask([(x, 49), (x + 3, 49), (x + 1.5, 49 - h * (grip - 1))]), BONE, hi=.2, lo=.75)
    c.save(f'GLND{"ABC"[kind]}{grip}')
def claw(kind, grip):
    c = Art(); down = (0, 1, 1, 2, 3, 4)[grip]
    arm = c.mask([(10, 49), (10, 18), (13, 15), (127, 15), (127, 49)]); c.solid(arm, BACK, hi=.35); c.scales(arm & ~c.edges(arm)[0], BACK)
    beam(c, 64, 127, 13, 3)
    # fire off its elbow
    c.light(c.mask([(13, 14), (4, 13), (8, 18), (0, 21), (7, 24), (3, 31), (10, 29), (14, 26)]), 4); c.light(c.mask([(13, 30), (6, 34), (9, 37), (5, 43), (13, 41)]), 5)
    window(c, 20, 21, 43); window(c, 69, 21, 57)
    c.a[20:50, 69:126] = 0; c.rect(68, 19, 59, 1, INK)
    for i in range(4):
        x = 21 + 11 * i; up = 1 if kind == 1 and i % 2 == 0 else 0; y = 6 + (2 if i in (0, 3) else 0) - up + down
        k = c.mask([(x + 1, y), (x + 6, y), (x + 8, y + 3), (x + 7, 19), (x, 19), (x - 1, y + 3)]); c.solid(k, BODY); c.rect(x + 1, y + 5, 5, 1, dim(BODY, .66)); c.rect(x + 1, y + 9, 5, 1, dim(BODY, .66)); c.rect(x + 2, y + 1, 3, 2, lit(BODY, .8))
        n = 18 - up + down // 2; c.solid(c.mask([(x + 1, n), (x + 6, n), (x + 6, n + 3), (x + 3, n + 9 + grip * 1.4)]), GOLD, hi=.75); c.rect(x + 2, n, 1, 5 + grip, (255, 255, 220))
    c.save(f'GLND{"XY"[kind]}{grip}')
# the keys: a card and a skull, in their own colour. A gleam runs over them
CARD = ['kkkkkkkkk', 'kLcccccLk', 'kcWWWcyck', 'kcWWWcyck', 'kcccccyck', 'kdDDDDcdk', 'kkkkkkkkk']
SKUL = ['..kkkkk..', '.kLLccck.', '.kLccccck', '.kkkckkdk', '.kkkckkdk', '.kccWccdk', '..kWkWkk.']
def keys():
    for n, col in enumerate(((44, 120, 255), (255, 214, 24), (255, 44, 62))):
        pal = dict(k=INK, c=col, L=lit(col, .6), d=dim(col, .62), D=dim(col, .62), W=(255, 255, 255), y=(255, 236, 120) if n != 1 else (255, 140, 0))
        for name, art in (('C', CARD), ('S', SKUL)):
            for f in range(6):
                a = np.zeros((8, 11, 4), 'uint8')
                for y, row in enumerate(art):
                    for x, k in enumerate(row):
                        if k in pal:
                            v = pal[k]
                            if k != 'k' and 0 < f < 5 and x + y in (f * 4 - 3, f * 4 - 2): v = lit(v, .8)
                            a[y, x] = (*v, 255)
                Image.fromarray(a, 'RGBA').save(f'{sys.argv[1]}/GLNK{name}{n}{f}.png')
# fire for its horns: three lit layers around a white core
def fire():
    w, h = 17, 26
    for big in range(3):
     for f in range(4):
        a = np.zeros((h, w, 4), 'uint8'); yy, xx = np.indices((h, w)); up = h - 1 - yy; np.seterr(invalid='ignore')
        def tongue(size, tall):
            m = np.zeros((h, w), bool)
            for cx, t, r, ph in ((8, tall, 6.2, 0), (4.5, tall * .62, 3.6, 1), (12, tall * .7, 3.8, 2)):
                t = t * (1 + .14 * np.sin((f + ph * 1.3) * np.pi / 2)); u = np.clip(up / t, 0, 1.2); sway = np.sin((f / 4 + u * .8 + ph * .3) * 2 * np.pi) * 1.7 * u
                m |= (up <= t) & (np.abs(xx - cx - sway) <= r * size * (1 - u) ** .7 * (1 + .25 * np.sin(np.pi * np.clip(u * 2, 0, 1)))) & (up >= 0)
            return m
        for size, tall, ph in ((1, 24, 5), (.72, 17, 1), (.44, 11, 2)): m = tongue(size * (.76 + .12 * big), tall * (.62 + .19 * big)); a[m] = (ph * 40, 0, 0, 253); a[m & ~np.roll(m, 1, 1)] = (ph * 40, 1, 0, 253)
        a[tongue(.24, 4 + big)] = (255, 255, 255, 255); m = a[..., 3] > 0
        o = np.zeros_like(m); o[:-1] |= m[1:]; o[:, 1:] |= m[:, :-1]; o[:, :-1] |= m[:, 1:]; a[o & ~m] = (*INK, 255)
        for x, y in (((3, 3), (13, 6)), ((13, 2), (2, 8)), ((4, 6), (11, 1)), ((12, 5), (5, 1)))[f]: a[y:y + 2, x:x + 2] = (((x + f) % 6) * 40, 1, 0, 253)
        Image.fromarray(a, 'RGBA').save(f'{sys.argv[1]}/GLNF{big}{f}.png')
os.makedirs(sys.argv[1], exist_ok=True)
for g in range(6):
    for k in (0, 1, 2): head(k, g)
    for k in (0, 1): claw(k, g)
keys(); fire()
ICON = dict(BUL=['.yy.', 'yWyy', 'yWyy', 'yyyy', 'oooo'], SHE=['rrrr', 'rWrr', 'rrrr', 'yyyy', 'yyyy'], ROC=['..W.', '.rWr', '.WWW', '.WWW', '.r.r'], CEL=['bbbb', 'bWWb', 'bbbb', 'bWWb', 'bbbb'], FUE=['.kk.', 'oooo', 'oWoo', 'oooo', 'oooo'])
PAL = dict(y=(255, 232, 28), W=(255, 255, 255), o=(255, 132, 0), r=(255, 36, 56), b=(28, 150, 255), k=(150, 150, 170))
for n, r in ICON.items():
    a = np.zeros((5, 4, 4), 'uint8')
    for y in range(5):
        for x in range(4):
            if r[y][x] in PAL: a[y, x] = (*PAL[r[y][x]], 255)
    Image.fromarray(a, 'RGBA').save(f'{sys.argv[1]}/GLNI{n}.png')
