#!/usr/bin/env python3
"""Gyro Lean: scorched ground with embers in its cracks, five steps from white hot to char. usage: make_hell.py outdir"""
import sys
import numpy as np
from PIL import Image
import struct, zlib, io
W, H = 48, 44; g = np.random.default_rng(7)
def noise(s):
    a = g.random((H // s + 3, W // s + 3)); y = np.arange(H) / s; x = np.arange(W) / s; i = y.astype(int); j = x.astype(int); v = (y - i)[:, None]; u = (x - j)[None]; v = v * v * (3 - 2 * v); u = u * u * (3 - 2 * u)
    p = lambda a, b: a[np.ix_(i, j)] if not b else 0
    A = a[np.ix_(i, j)]; B = a[np.ix_(i, j + 1)]; C = a[np.ix_(i + 1, j)]; D = a[np.ix_(i + 1, j + 1)]
    return (A * (1 - u) + B * u) * (1 - v) + (C * (1 - u) + D * u) * v
rough = .5 * noise(9) + .3 * noise(4) + .2 * noise(2); crack = np.minimum(np.abs(noise(7) - .5), np.abs(noise(5) - .5)) * 6
x = np.abs(np.arange(W) - (W - 1) / 2) / (W / 2); y = np.abs(np.arange(H) - (H - 1) / 2) / (H / 2)
r = np.sqrt(x[None] ** 2 + (y[:, None] * .92) ** 2); edge = 1 - r - .75 * (rough - .5)
body = np.clip(edge * 3.2, 0, 1)
RAMP = np.array([(9, 6, 5), (34, 11, 6), (104, 18, 6), (190, 52, 8), (250, 118, 20), (255, 196, 80), (255, 240, 190)], float)
def save(name, a):          # with its middle where the actor is
    b = io.BytesIO(); Image.fromarray(a, 'RGBA').save(b, 'PNG'); b = b.getvalue(); c = b'grAb' + struct.pack('>ii', W // 2, H // 2)
    open(name, 'wb').write(b[:33] + struct.pack('>I', 8) + c + struct.pack('>I', zlib.crc32(c)) + b[33:])
grain = g.random((H, W))      # hard pixels: it is drawn before the flames then
line = np.clip(1 - crack * 1.6, 0, 1)
for f, heat in enumerate((.95, .74, .52, .28, 0)):
    glow = np.clip(line * heat * (.55 + .8 * np.clip(edge, 0, 1)) + np.clip(edge - .25, 0, 1) * (heat - .45) * .9, 0, 1) * 6
    k = np.clip(glow.astype(int), 0, 5); t = (glow - k)[..., None]; c = RAMP[k] * (1 - t) + RAMP[np.minimum(k + 1, 6)] * t
    save(f'{sys.argv[1]}/GNHS{"ABCDE"[f]}0.png', np.dstack([np.clip(c, 0, 255), np.where(body > .15 + .7 * grain, 255, 0)]).astype('uint8'))
