#!/usr/bin/env python3
"""Gyro Lean: the bar of the arcade world: a dragon with the marine's picture in its mouth, and its claw on the ammo.
Pixels with alpha 253 are lit by the engine: red = which colour (times 40), green = 0 plain, 1 bright, 2 dark.
usage: make_dragon_hud.py outdir"""
import sys, os
import numpy as np
from PIL import Image, ImageDraw
W, H = 128, 50
INK = (12, 5, 26); BODY = (22, 178, 158); BACK = (14, 96, 118); GOLD = (255, 196, 36); PINK = (255, 60, 150); BONE = (255, 250, 232); SCREEN = (20, 9, 50)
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
def head(kind):
    c = Art(); roar = kind == 2; X = lambda s, v: 39.5 + s * v
    # neck and back: low, it only frames what is in it
    back = c.mask([(0, 24), (4, 20), (110, 20), (114, 24), (114, 49), (0, 49)]); c.solid(back, BACK, hi=.35); c.scales(back & ~c.edges(back)[0], BACK)
    # the tail comes up at the end, with a tip of light
    c.poly([(110, 49), (112, 40), (117, 34), (119, 28), (117, 24), (121, 23), (124, 29), (122, 37), (118, 43), (117, 49)], BACK, hi=.45)
    c.light(c.mask([(119, 11), (126, 21), (121, 20), (119, 25), (117, 20), (112, 21)]), 5)
    # a mane of light down its spine
    for i, x in enumerate(range(68, 112, 8)): c.light(c.mask([(x - 3, 20), (x - 1, 14 + (i % 2)), (x + 4, 20)]), i)
    # fins behind the cheeks
    for s in (-1, 1): c.poly([(X(s, 21), 20), (X(s, 31), 11), (X(s, 29), 19), (X(s, 33), 23), (X(s, 26), 28), (X(s, 22), 30)], PINK); 
    # mane between the horns
    for i, (x, y) in enumerate(((31, 3), (48, 3), (35, 0), (44, 0), (39.5, -2))): c.light(c.mask([(x - 4, 10), (x + (x - 39.5) * .25, y + (0 if not roar else -1)), (x + 4, 10)]), i + 1)
    # horns, swept back
    for s in (-1, 1): c.poly([(X(s, 13), 11), (X(s, 19), 7), (X(s, 23), 1), (X(s, 24), 7), (X(s, 21), 13), (X(s, 16), 15)], GOLD); y = 6; c.rect(int(X(s, 20)), 8, 3, 1, dim(GOLD, .6)); c.rect(int(X(s, 17)), 11, 3, 1, dim(GOLD, .6))
    # skull and cheeks
    skull = c.mask([(24, 12), (33, 7), (46, 7), (55, 12), (60, 19), (62, 30), (59, 49), (20, 49), (17, 30), (19, 19)]); c.solid(skull, BODY)
    side = skull & (np.indices((H, W))[0] > 19); c.scales(side & ~c.edges(skull)[2] & ~c.edges(skull)[3], BODY)
    # snout
    c.solid(c.mask([(35, 9), (44, 9), (48, 19), (31, 19)]), lit(BODY, .18), ink=False, hi=.6); 
    for x in (34, 43): c.rect(x, 16, 3, 2, INK); c.rect(x, 15, 3, 1, lit(BODY, .55))
    c.rect(38, 10, 4, 1, lit(BODY, .7)); c.rect(38, 12, 4, 1, dim(BODY, .8))
    # eyes: slits of light under heavy brows
    for s in (-1, 1):
        if kind == 1: c.rect(int(X(s, 11)) - (4 if s < 0 else 4), 16, 9, 1, INK)
        else:
            m = c.mask([(X(s, 7), 18), (X(s, 18), 10 - roar), (X(s, 19), 17), (X(s, 11), 19)]); c.ink(m); c.a[m] = (255, 240, 60, 255); c.a[c.edges(m)[0]] = (255, 255, 255, 255); x = int(X(s, 13)) - (1 if s < 0 else 0); c.rect(x, 13 - roar, 1 + (not roar), 6, (150, 16, 40))
        c.poly([(X(s, 5), 16), (X(s, 8), 12), (X(s, 19), 7 - roar), (X(s, 19), 10 - roar), (X(s, 8), 16)], dim(BODY, .7), hi=.35, ink=False)
    # the mouth is a screen
    c.rect(20, 20, 39, 30, INK); c.a[21:50, 21:58] = 0
    for x, n in ((21, 9 if not roar else 11), (53, 9 if not roar else 11)): c.solid(c.mask([(x, 20), (x + 4, 20), (x + (1 if x < 30 else 3), 20 + n)]), BONE, hi=.2, lo=.8)
    for x in (28, 33, 38, 43, 48): c.solid(c.mask([(x, 20), (x + 3, 20), (x + 1.5, 23 + roar)]), BONE, hi=.2, lo=.8)
    for x in (22, 53): c.solid(c.mask([(x, 49), (x + 3, 49), (x + 1.5, 43)]), BONE, hi=.2, lo=.8)
    # sockets
    for i in range(3): c.rect(2, 20 + 10 * i, 14, 10, INK); c.rect(3, 21 + 10 * i, 12, 8, SCREEN)
    for x in (64, 87): c.rect(x - 1, 19, 22, 31, INK); c.a[20:50, x:x + 20] = 0
    c.save(f'GLNDL{kind}')
def claw(kind):
    c = Art()
    arm = c.mask([(8, 49), (9, 34), (13, 24), (19, 19), (66, 19), (127, 17), (127, 49)]); c.solid(arm, BACK, hi=.35); c.scales(arm & ~c.edges(arm)[0], BACK)
    for i, (x, y) in enumerate(((10, 33), (13, 25))): c.light(c.mask([(x + 3, y - 5), (x - 6, y - 4), (x + 1, y + 5)]), 4 - i)
    for i, x in enumerate(range(72, 126, 9)): c.light(c.mask([(x - 3, 17), (x, 12 + i % 2), (x + 3, 17)]), i)
    c.rect(18, 20, 47, 30, INK); c.a[21:50, 20:63] = 0; c.rect(66, 18, 62, 32, INK); c.a[19:50, 68:127] = 0
    for i in range(4):
        x = 21 + 11 * i; up = 1 if kind == 1 and i % 2 == 0 else 0; y = 9 + (1 if i in (0, 3) else 0) - up
        k = c.mask([(x + 1, y), (x + 6, y), (x + 8, y + 3), (x + 7, 20), (x, 20), (x - 1, y + 3)]); c.solid(k, BODY); c.rect(x + 1, y + 4, 5, 1, dim(BODY, .7)); c.rect(x + 1, y + 8, 5, 1, dim(BODY, .7)); c.rect(x + 2, y + 1, 3, 1, lit(BODY, .75))
        c.solid(c.mask([(x + 1, 19 - up), (x + 6, 19 - up), (x + 6, 22 - up), (x + 3, 28 - up)]), GOLD, hi=.6)
    c.save(f'GLNDR{kind}')
os.makedirs(sys.argv[1], exist_ok=True)
for k in (0, 1, 2): head(k)
for k in (0, 1): claw(k)
ICON = dict(BUL=['.yy.', 'yWyy', 'yWyy', 'yyyy', 'oooo'], SHE=['rrrr', 'rWrr', 'rrrr', 'yyyy', 'yyyy'], ROC=['..W.', '.rWr', '.WWW', '.WWW', '.r.r'], CEL=['bbbb', 'bWWb', 'bbbb', 'bWWb', 'bbbb'], FUE=['.kk.', 'oooo', 'oWoo', 'oooo', 'oooo'])
PAL = dict(y=(255, 232, 28), W=(255, 255, 255), o=(255, 132, 0), r=(255, 36, 56), b=(28, 150, 255), k=(150, 150, 170))
for n, r in ICON.items():
    a = np.zeros((5, 4, 4), 'uint8')
    for y in range(5):
        for x in range(4):
            if r[y][x] in PAL: a[y, x] = (*PAL[r[y][x]], 255)
    Image.fromarray(a, 'RGBA').save(f'{sys.argv[1]}/GLNI{n}.png')
