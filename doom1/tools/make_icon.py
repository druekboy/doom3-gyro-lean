#!/usr/bin/env python3
"""Gyro Lean: the icon, three of the neon arrows one over the other. usage: make_icon.py out.ico [preview.png]"""
import sys, io, struct
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt as edt
HUES = [(255,36,56),(255,232,28),(28,150,255)]
def draw(n, K, S, T, step, frame, tube, core):
    # K: half its height, S: slope, T: thickness, all in pixels of an n by n picture
    img = np.zeros((n, n, 4)); yy, xx = np.mgrid[0:n, 0:n] + .5; k = abs(yy - n / 2); wide = K * S + T + 2 * step; x0 = (n - wide) / 2
    B = np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]]) / 16.; g = B[yy.astype(int) % 4, xx.astype(int) % 4]
    for i, h in enumerate(HUES):
        h = np.array(h, float); X = xx - x0 - i * step; left = (K - k) * S; on = (k < K) & (X >= left) & (X < left + T)
        dx = 1 / np.hypot(1, S); mid = abs(X - left - T / 2) * dx; deep = edt(on)
        gy, gx = np.gradient(edt(np.pad(on, 2))[2:-2, 2:-2]); light = np.floor(np.clip(.5 + (gx * .45 + gy * .75) * .6, 0, 1) * 6 + g) / 6
        c = np.array([84, 88, 104.]) * (.35 + 1.65 * light[..., None]) + h * .30
        inner = deep > frame; glow = np.floor(np.clip(1 - mid / (T * dx * .62), 0, 1) * 5 + g) / 5; c[inner] = (np.array([20, 16, 30.]) + h * glow[..., None] * .85)[inner]
        end = k / K; t = (mid < tube) & inner & (end < .86); c[t] = h; c[t & (mid < core)] = h * .12 + 255 * .88
        if frame >= 1.5: cap = (mid < tube + .3) & (end >= .80) & (end < .90) & (deep > 1.2); c[cap] = (176, 164, 120)
        out = edt(~on); ink = (~on) & (out <= max(1.01, n / 64)); shade = (~on) & (out <= n / 22) & ~ink
        # a breath of its light on whatever is under it
        a = np.where(shade, .30 * (1 - out / (n / 18)), 0); img[..., :3] = np.where(shade[..., None] & (img[..., 3:] == 0), h, img[..., :3]); img[..., 3] = np.maximum(img[..., 3], a * 255)
        img[ink] = (8, 4, 14, 255); img[on] = np.c_[np.clip(c, 0, 255), np.full(on.shape + (1,), 255).reshape(*on.shape, 1)][on] if False else np.concatenate([np.clip(c, 0, 255), np.full(on.shape + (1,), 255.)], 2)[on]
    return Image.fromarray(np.clip(img, 0, 255).astype('uint8'), 'RGBA')
fine = draw(64, 25, .80, 13.2, 14.6, 1.5, 2.3, 1.1)
SMALL = {16: (7.5, .80, 3.4, 3.2, .4, 1.3, .62), 20: (9.5, .80, 4.2, 3.9, .5, 1.5, .7), 24: (11, .80, 5, 4.9, .9, 1.4, .7), 32: (14, .80, 7, 6.8, 1.1, 1.7, .8), 40: (17, .80, 8.6, 8.5, 1.4, 1.9, .9), 48: (20, .80, 10.4, 10.3, 1.6, 2.1, 1.)}
pics = [draw(n, *p) for n, p in SMALL.items()] + [fine, fine.resize((128, 128), 0), fine.resize((256, 256), 0)]
data, head = [], b''
for p in pics:
    n = p.width
    if n == 256: b = io.BytesIO(); p.save(b, 'PNG'); data.append(b.getvalue()); continue
    a = np.asarray(p)[::-1]; mask = np.zeros((n, (n + 31) // 32 * 4), 'uint8')
    data.append(struct.pack('<IiiHHIIiiII', 40, n, n * 2, 1, 32, 0, n * n * 4 + mask.size, 0, 0, 0, 0) + a[..., [2, 1, 0, 3]].tobytes() + mask.tobytes())
at = 6 + 16 * len(pics)
for p, d in zip(pics, data): head += struct.pack('<BBBBHHII', p.width % 256, p.height % 256, 0, 0, 1, 32, len(d), at); at += len(d)
open(sys.argv[1], 'wb').write(struct.pack('<HHH', 0, 1, len(pics)) + head + b''.join(data))
if len(sys.argv) > 2:
    sheet = Image.new('RGBA', (900, 560), (32, 32, 36, 255)); x = 10
    for p in pics[-1:] + pics[:7]: sheet.alpha_composite(p, (x, 12)); x += p.width + 14
    x = 10
    for n in (0, 2, 3, 5): q = pics[n].resize((220, 220), 0); sheet.alpha_composite(q, (x, 310)); x += 222
    sheet.save(sys.argv[2])
