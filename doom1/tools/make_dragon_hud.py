#!/usr/bin/env python3
"""Gyro Lean: the bar of the arcade world: a dragon, and its claw on the ammo. It has the very shape of the carved stone
(gleancarve.dat, all six grips), so one turns into the other pixel for pixel.
Pixels with alpha 253 are lit by the engine: red = which colour (times 40), green = 0 plain, 1 bright, 2 dark.
usage: make_dragon_hud.py gleancarve.dat outdir"""
import sys, os
import numpy as np
from PIL import Image
W, H, G = 128, 50, 6
S = np.frombuffer(open(sys.argv[1], 'rb').read(), 'uint8')[:W * H * 4 * G * 2].reshape(2, G, H, W, 4); out = sys.argv[2]; os.makedirs(out, exist_ok=True)
INK = (12, 5, 26)
RAMP = dict(        # five steps from dark to light
    body=[(6, 58, 74), (12, 112, 112), (22, 172, 150), (70, 226, 180), (196, 255, 226)],
    back=[(10, 34, 66), (14, 62, 92), (16, 98, 122), (30, 146, 158), (110, 214, 204)],
    gold=[(112, 48, 10), (196, 104, 14), (255, 176, 30), (255, 226, 92), (255, 252, 214)],
    pink=[(96, 12, 74), (172, 24, 110), (255, 60, 150), (255, 128, 190), (255, 214, 232)],
    bone=[(150, 120, 120), (206, 184, 170), (246, 236, 214), (255, 252, 240), (255, 255, 255)])
yy, xx = np.indices((H, W))
def build(side, g, eyes):
    p = S[side, g].astype(int); on = p[..., 3] >= 128; light = np.clip(p[..., 0] / 100., 0, 1.5)
    if not hasattr(build, 'sh'): build.sh = {}
    # how far the head and the fingers have come down with this grip
    if (side,) not in build.sh: build.sh[(side,)] = [int(np.argmax((S[side, q][..., 3] >= 128)[:, 30:50].any(1))) for q in range(G)]
    down = build.sh[(side,)][g] - build.sh[(side,)][0]; y = yy - down
    kind = np.full((H, W), 'back', dtype=object); hue = np.full((H, W), -1)
    if side == 0:
        dx = np.abs(xx - 39.5)
        kind[(dx < 25) & (yy < 21 + down)] = 'body'; kind[(dx >= 17.5) & (dx < 25) & (yy >= 14)] = 'body'
        kind[(y < 13) & (yy < 13) & (dx > 13.5 + np.maximum(0, y - 6) * .5) & (dx < 34)] = 'gold'
        inside = (xx >= 21) & (xx <= 58) & (yy >= 21 + min(down, 1)); kind[inside & (dx < 18.5)] = 'bone'
        kind[(xx >= 108) & (yy > 20)] = 'pink'
        bead = (yy >= 13) & (yy <= 19) & (xx >= 62); hue[bead] = ((xx - 62) // 7)[bead]
        crest = (dx < 3) & (y < 9); hue[crest] = ((yy // 3) + 1)[crest]
        kind[(xx < 16) & (yy >= 13)] = 'back'
    else:
        finger = (xx >= 20) & (xx <= 63); kind[finger & (y < 24)] = 'body'; nail = finger & (yy > 13 + down) ; kind[nail] = 'gold'
        kind[(xx < 15) & (yy > 19)] = 'pink'; kind[((xx < 20) | (xx > 62)) & (yy > 19) & (xx >= 15)] = 'back'
        bead = (yy >= 13) & (yy <= 19) & ((xx > 65) | (xx < 20)); hue[bead] = (xx // 7)[bead]
    # chunky light: what the carving has, in few steps, brighter on top of everything
    up = on & ~np.roll(on, 1, 0); up[0] = on[0]; dn = on & ~np.roll(on, -1, 0); dn[-1] = False
    lo, hi = np.percentile(light[on], [6, 94]); s = np.clip(np.floor((light - lo) / (hi - lo) * 4.4), 0, 4).astype(int); s[up] = np.minimum(s[up] + 1, 4); s[dn] = np.maximum(s[dn] - 1, 0)
    a = np.zeros((H, W, 4), 'uint8')
    for k, r in RAMP.items(): m = on & (kind == k); a[m, :3] = np.array(r, 'uint8')[s[m]]; a[m, 3] = 255
    # scales on what is flat
    r = yy // 3; u = (xx + (r % 2) * 2) % 4; sc = on & (kind == 'body') & (side == 0) & (yy > 20) & (yy % 3 == 2) & (u < 2); a[sc, :3] = (a[sc, :3] * .72).astype('uint8')
    m = on & (hue >= 0); a[m] = np.c_[(hue[m] % 6) * 40, np.where(s[m] >= 3, 1, np.where(s[m] <= 0, 2, 0)), np.zeros(m.sum(), int), np.full(m.sum(), 253)]
    # a hard ink line around everything: one pixel, that is all it is larger
    o = np.zeros_like(on); o[1:] |= on[:-1]; o[:-1] |= on[1:]; o[:, 1:] |= on[:, :-1]; o[:, :-1] |= on[:, 1:]; a[o & ~on] = (*INK, 255)
    if side == 0:
        # its eyes sit where the demon's did, only wide open
        e = p[..., 2] > 10; big = e.copy()
        for d, ax in ((1, 0), (-1, 0), (1, 1), (-1, 1)): big |= np.roll(e, d, ax)
        big &= on
        # the brow comes down over them, to the middle
        for half in (xx < 40, xx >= 40):
            q = big & half
            if q.any(): t0 = yy[q].min(); near = np.abs(xx - 39.5); big &= ~(half & (yy < t0 + 4.6 - (near - near[q].min()) * .42))
        ring = np.zeros_like(big)
        for d, ax in ((1, 0), (-1, 0), (1, 1), (-1, 1)): ring |= np.roll(big, d, ax)
        a[ring & ~big & on] = (*INK, 255)
        if eyes == 'B': a[big] = (12, 112, 112, 255); q = big & ~np.roll(big, 1, 0); a[q] = (*INK, 255)
        else:
            a[big] = (255, 232, 40, 255) if eyes == 'L' else (255, 255, 255, 255); t = big & ~np.roll(big, 1, 0); a[t] = (255, 255, 200, 255)
            for half in (xx < 40, xx >= 40):
                q = big & half
                if q.any(): cx = int(round(xx[q].mean())); a[q & (xx == cx)] = (150, 10, 40, 255)
        for x in (36, 42): 
            for d in (0, 1): a[17 + down, x + d] = (*INK, 255) if on[17 + down, x + d] else a[17 + down, x + d]
    return a
for g in range(G):
    for e in 'LBW': Image.fromarray(build(0, g, e), 'RGBA').save(f'{out}/GLND{e}{g}.png')
    Image.fromarray(build(1, g, 'L'), 'RGBA').save(f'{out}/GLNDR{g}.png')
