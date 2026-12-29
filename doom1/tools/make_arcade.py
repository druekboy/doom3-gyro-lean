#!/usr/bin/env python3
"""Gyro Lean: draws the arcade pixels of the arrows' power, from nothing but sums. usage: make_arcade.py outdir"""
import sys, os, struct, zlib
import numpy as np
from PIL import Image
out = sys.argv[1]; os.makedirs(out, exist_ok=True)
HUES = [(255,36,56),(255,132,0),(255,232,28),(40,236,72),(28,150,255),(196,64,255)]
W = (255,255,255)
def lit(c, t): return tuple(int(a + (255 - a) * t) for a in c)
def dim(c, t): return tuple(int(a * t) for a in c)
def save(name, a, low=False):
    im = Image.fromarray(a.astype('uint8'), 'RGBA'); w, h = im.size; p = f'{out}/{name}.png'; im.save(p); b = open(p, 'rb').read()
    c = b'grAb' + struct.pack('>ii', w // 2, h if low else h // 2)          # from the middle, or standing
    open(p, 'wb').write(b[:33] + struct.pack('>I', 8) + c + struct.pack('>I', zlib.crc32(c)) + b[33:])
def blank(n, m=None): return np.zeros((m or n, n, 4))
def put(a, x, y, c, al=255):
    if 0 <= x < a.shape[1] and 0 <= y < a.shape[0]: a[y, x] = (*c, al)
rng = np.random.default_rng(6)
# BLOCKS, lit from above. A B C: three sizes. D: only light
for i, c in enumerate(HUES):
    for f, n in enumerate((6, 4, 2)):
        a = blank(n)
        for y in range(n):
            for x in range(n):
                put(a, x, y, lit(c, .6) if y == 0 or (x == 0 and y < n - 1) else dim(c, .55) if y == n - 1 or x == n - 1 else c)
        if n == 6: put(a, 1, 1, W)
        save(f'GNB{i}{"ABC"[f]}0', a)
    a = blank(4); a[:] = (*lit(c, .75), 255); save(f'GNB{i}D0', a)
# CHEVRONS: the arrows themselves
def blade(x, y):
    if not (0 <= x < 14 and 0 <= y < 15): return False
    k = abs(y - 7); return (5 - k if k < 6 else 0) <= x < 13 - k
for i, c in enumerate(HUES):
    a = blank(16, 17)
    for y in range(-1, 16):
        for x in range(-1, 15):
            if blade(x, y):
                rim = not (blade(x-1,y) and blade(x+1,y) and blade(x,y-1) and blade(x,y+1))
                put(a, x+1, y+1, (lit(c,.55) if y < 7 else dim(c,.5)) if rim else lit(c,.45) if y < 5 else c if y < 10 else dim(c,.78))
            elif any(blade(x+dx, y+dy) for dx, dy in ((1,0),(-1,0),(0,1),(0,-1))): put(a, x+1, y+1, (8, 4, 14))
    save(f'GNA{i}A0', a)
# from here on once for every number of arrows: that many colours
for AR in range(1, 7):
    rng = np.random.default_rng(6)
    # STARBURST: a hit. A white heart, then sixteen spokes that fly apart
    N = 72; m = N // 2
    for f in range(7):
        a = blank(N); R = [9, 17, 24, 29, 32, 34, 35][f]; hole = [0, 0, 7, 14, 21, 27, 31][f]
        for k in range(16):
            w = k * np.pi / 8 + .09; r1 = R * (1 if k % 2 else .68)
            for s in np.arange(hole, r1, .5):
                t = (s - hole) / max(r1 - hole, 1); wide = max(0, int(round((1 - t) * [5, 5, 4, 3, 3, 2, 1][f])))
                c = W if t < .35 and f < 3 else lit(HUES[k % AR], .5) if t < .6 else HUES[k % AR]
                X, Y = int(m + np.cos(w) * s), int(m + np.sin(w) * s)
                for dy in range(-(wide // 2), (wide + 1) // 2 + 1):
                    for dx in range(-(wide // 2), (wide + 1) // 2 + 1): put(a, X + dx, Y + dy, c)
        if f < 3:
            yy, xx = np.mgrid[0:N, 0:N]; d = np.hypot(xx - m, yy - m); a[d < [9, 8, 4][f]] = (*W, 255)
        save(f'GTS{AR}{"ABCDEFG"[f]}0', a)
    # RING: twelve lit pieces, thinner and thinner, then they go out one by one
    N = 112; m = N / 2; yy, xx = np.mgrid[0:N, 0:N]; d = np.hypot(xx + .5 - m, yy + .5 - m); an = (np.arctan2(yy + .5 - m, xx + .5 - m) / (2 * np.pi)) % 1
    for f in range(8):
        a = blank(N); R = 56 * (1 - (1 - (f + 1) / 8) ** 2) - 1; th = [12, 11, 9, 7, 6, 4, 3, 2][f]
        seg = np.floor(an * 24 + f * .5).astype(int); on = (d < R) & (d > R - th)
        for k in range(24):
            if f >= 5 and (k * 7) % 24 < (f - 4) * 6: continue
            s = on & (seg % 24 == k); c = HUES[(k // 2) % AR]
            a[s] = (*c, 255); a[s & (d > R - 2)] = (*lit(c, .7), 255); a[s & (d < R - th + 2)] = (*dim(c, .6), 255)
            if f < 2: a[s & (d > R - 6)] = (*W, 255)
        save(f'GTR{AR}{"ABCDEFGH"[f]}0', a)
    # BLAST: puffs of flat colour, one shell inside the other, eaten up from the middle
    N = 96; m = N / 2; yy, xx = np.mgrid[0:N, 0:N] + .5
    balls = [(0, 0, 1)] + [(np.cos(k * 2.4) * r, np.sin(k * 2.4) * r * .9, z) for k, (r, z) in enumerate(zip(rng.uniform(.35, .75, 13), rng.uniform(.3, .55, 13)))]
    grain = rng.random((N // 2, N // 2)).repeat(2, 0).repeat(2, 1)
    top = HUES[AR-1]; order = [W, lit(top, .55)] + [[top, dim(top, .86), top, dim(top, .82), dim(top, .75)], None][AR > 1:][0] if AR == 1 else [W, lit(HUES[2 % AR], .5)] + [HUES[(2 + j) % AR] for j in range(5)]
    for f in range(9):
        grow = 1 - (1 - (f + 1.4) / 9.6) ** 2.6; S = 40 * grow; dist = np.full((N, N), 9.)
        for bx, by, z in balls: dist = np.minimum(dist, np.hypot(xx - m - bx * S, (yy - m) - by * S + f * .8) / (S * z * (1 if z == 1 else 1.15) * (.62 if z == 1 else 1)))
        a = blank(N); q = np.floor((dist * 3.2 + f * .62 + (grain - .5) * .7)).clip(0, 6).astype(int)
        for k in range(7): a[(dist < 1) & (q == k)] = (*order[k], 255)
        if f > 4: a[(grain < (f - 4) * .2 * (1.25 - dist))] = 0
        a[dist >= 1] = 0
        save(f'GTX{AR}{"ABCDEFGHI"[f]}0', a)
    # ORB: the BFG's ball, bands running over it
    N = 44; m = N / 2; yy, xx = np.mgrid[0:N, 0:N] + .5; x, y = (xx - m) / 17, (yy - m) / 17; r = np.hypot(x, y); z = np.sqrt(np.clip(1 - r * r, 0, 1))
    for f in range(6):
        a = blank(N); v = np.floor((np.arctan2(x, z + .001) + y * .9) * 2.4 + f).astype(int) % 6
        for k in range(6): a[(r < 1) & (v == k)] = (*(HUES[k % AR] if AR > 1 or k % 2 else lit(HUES[0], .3)), 255)
        a[(r < .62 + .05 * (f % 2))] = (*lit(HUES[f % AR], .7), 255); a[r < .42 + .06 * (f % 3)] = (*W, 255)
        for k in range(12):
            w = k * np.pi / 6 + f * .26; s = 19 + (k * 5 + f * 3) % 4; X, Y = int(m + np.cos(w) * s), int(m + np.sin(w) * s)
            for dx in (0, 1): 
                for dy in (0, 1): put(a, X + dx, Y + dy, HUES[(k + f) % AR])
        save(f'GTO{AR}{"ABCDEF"[f]}0', a)
    # PUFF: where a bullet lands
    N = 22; m = N // 2
    for f in range(5):
        a = blank(N)
        for k in range(8):
            w = k * np.pi / 4 + .3; s = [2, 5, 7, 9, 10][f]; X, Y = int(m + np.cos(w) * s), int(m + np.sin(w) * s); z = [3, 3, 2, 2, 1][f]
            for dx in range(z):
                for dy in range(z): put(a, X + dx - z // 2, Y + dy - z // 2, W if f == 0 else HUES[(k + f) % AR])
        if f < 2: a[m-3+f:m+3-f, m-3+f:m+3-f] = (*W, 255)
        save(f'GTP{AR}{"ABCDE"[f]}0', a)
# SMEAR: what a slide leaves on the ground, a stripe for every arrow. It goes out pixel by pixel, the edges first
for n in range(2, 7):
    w, h = 5 * n, 26; g = np.random.default_rng(n).random((h, w))
    for f in range(7):
        a = blank(w, h)
        for y in range(h):
            for x in range(w):
                k = x // 5; c = HUES[k]; edge = abs(x + .5 - w / 2) / (w / 2)
                if g[y, x] < .10 + .13 * f + .16 * edge * (f > 0) or (f == 0 and edge > .85 and g[y, x] < .5): continue
                put(a, x, y, W if f == 0 and g[y, x] > .82 else lit(c, .45) if x % 5 == 1 and f < 4 else dim(c, .8) if x % 5 == 4 else dim(c, 1 - .06 * f))
        save(f'GNS{n}{"ABCDEFG"[f]}0', a)
