"""Dracea looks out of the D. lettereye.py letter.png out.png"""
import sys, numpy as np; from PIL import Image; from scipy.ndimage import label
im = np.asarray(Image.open(sys.argv[1]).convert('RGBA')).copy(); free = im[..., 3] < 255; L, n = label(free); o = L[0, 0]
k = max((i for i in range(1, n+1) if i != o and not (L[[0, -1]] == i).any() and not (L[:, [0, -1]] == i).any()), key=lambda i: (L == i).sum()); m = L == k; ys, xs = np.nonzero(m)
x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max(); print('hole', x0, x1, y0, y1)
im[m] = (6, 4, 12, 255)                                         # dark in there
cx, cy, w, h = (x0+x1)/2-.4, (y0+y1)/2, (x1-x0)/2+.9, 4.3        # as wide as the hole, a slit from top to bottom
G = [(18, 70, 20), (40, 140, 26), (86, 214, 34), (150, 255, 60), (226, 255, 150)]
for y in range(y0, y1+1):
    for x in range(x0, x1+1):
        if not m[y, x]: continue
        u, v = (x-cx)/w, (y-cy)/h; lim = (1-abs(u)**1.7)
        if abs(v) > lim: 
            if abs(v) < lim+.34: im[y, x, :3] = (16, 44, 22)     # what it throws on its lids
            continue
        if v < -.50-.42*u: im[y, x, :3] = (22, 58, 26) if v > -.86-.42*u else (10, 22, 16); continue      # he frowns
        r = np.hypot(u*1.05, v); c = 3 if r < .45 else 2 if r < .72 else 1
        if v < -lim+.30: c = max(0, c-1)
        im[y, x, :3] = G[c]
px = int(round(cx+.01))
for y in range(y0, y1+1):
    if -h*.45 <= y-cy <= h*.86 and m[y, px]: im[y, px, :3] = (4, 6, 4)
q = im[int(cy)-1, px-1]; q[:3] = G[4]
Image.fromarray(im).save(sys.argv[2])
