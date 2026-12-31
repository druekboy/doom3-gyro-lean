#!/usr/bin/env python3
"""Doom Zoom: the sign of the place. Straight tubes, no curve in it. sign.py spritesdir"""
import sys, struct, zlib, numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter
OUT = sys.argv[1]; W, H = 250, 84; yy, xx = np.mgrid[0:H, 0:W].astype(float); rng = np.random.default_rng(6)
L = dict(D=[[(0, 0), (0, 1), (.62, 1), (1, .68), (1, .32), (.62, 0), (0, 0)]], R=[[(0, 1), (0, 0), (1, 0), (1, .5), (0, .5)], [(.45, .5), (1, 1)]], A=[[(0, 1), (0, .3), (.5, 0), (1, .3), (1, 1)], [(0, .62), (1, .62)]], C=[[(1, .0), (.35, 0), (0, .3), (0, .7), (.35, 1), (1, 1)]], E=[[(1, 0), (0, 0), (0, 1), (1, 1)], [(0, .5), (.8, .5)]])
def seg(d, a, b): a, b = np.array(a, float), np.array(b, float); v = b-a; t = np.clip(((xx-a[0])*v[0]+(yy-a[1])*v[1])/(v@v+1e-9), 0, 1); return np.minimum(d, np.hypot(xx-a[0]-v[0]*t, yy-a[1]-v[1]*t))
X0, LW, GAP, TOP, LH = 22, 26, 9.6, 21, 38; D = []
for i, ch in enumerate('DRACEA'):
    d = np.full((H, W), 99.); x = X0+i*(LW+GAP)
    for P in L[ch]:
        P = [(x+a*LW, TOP+b*LH) for a, b in P]
        for a, b in zip(P[:-1], P[1:]): d = seg(d, a, b)
    D.append(d)
bar = np.full((H, W), 99.); [bar.__setitem__(slice(None), seg(bar, a, b)) for a, b in (((20, 69), (112, 69)), ((112, 69), (125, 63)), ((125, 63), (138, 69)), ((138, 69), (230, 69)), ((20, 11), (230, 11)))]
def board():
    o = np.zeros((H, W, 4)); m = (xx > 5) & (xx < W-6) & (yy > 4) & (yy < H-5); n = gaussian_filter(rng.normal(size=(H, W)), 2.4); n /= n.std(); a = np.stack([34+5*n, 31+5*n, 38+5*n], -1); a[(yy < 7) | (xx < 8)] += 34; a[(yy > H-8) | (xx > W-9)] *= .5; a[(np.abs((xx-W/2) % 60) < 1)] *= .6
    rust = n > 1.35; a[rust] = a[rust]*.5+np.array((62, 36, 18)); dust = np.clip(1.1-(yy-4)/22, 0, 1)*.5; a = a*(1-dust[..., None])+np.array((116, 108, 98))*dust[..., None]
    for x, y in ((11, 10), (W-12, 10), (11, H-11), (W-12, H-11)): a[np.hypot(xx-x, yy-y) < 2.2] = (128, 124, 118)
    o[..., :3] = a; o[..., 3] = m*255
    for x in (40, W-41): z = (np.abs(xx-x) < 1.2) & (yy <= 5); o[z] = (70, 66, 64, 255)
    return o
def tube(o, d, lit, col):
    a = o[..., :3]
    if lit:
        g = np.exp(-(d/7.)**1.1)[..., None]; a += g*np.array(col)*.62*(o[..., 3:] > 0); z = d < 2.3; a[z] = col; z = d < 1.15; a[z] = np.array(col)*.25+np.array((255, 255, 255))*.75
    else: z = d < 2.3; a[z] = (92, 88, 96); z = d < 1.4; a[z] = (132, 128, 138); z = (d < 2.3) & (np.roll(d, 1, 0) >= 2.3); a[z] = (176, 172, 178); z = (d >= 2.3) & (d < 3.4); a[z] *= .55
    o[..., :3] = a
VI, GR = (196, 60, 255), (120, 255, 60)
def sign(on, line): o = board(); [tube(o, d, i in on, VI) for i, d in enumerate(D)]; tube(o, bar, line, GR); o = np.clip(o, 0, 255); o[..., :3] = np.round(o[..., :3]/9)*9; return np.clip(o, 0, 255).astype('uint8')
def save(name, a, off): p = f'{OUT}/{name}.png'; Image.fromarray(a).save(p, optimize=True); b = open(p, 'rb').read(); c = b'grAb'+struct.pack('>ii', *off); open(p, 'wb').write(b[:33]+struct.pack('>I', 8)+c+struct.pack('>I', zlib.crc32(c))+b[33:])
all_ = range(6); save('WSGNA0', sign((), False), (W//2, H//2)); save('WSGNB0', sign(all_, True), (W//2, H//2)); save('WSGNC0', sign((0, 1, 2, 3, 4), True), (W//2, H//2)); save('WSGND0', sign((1, 4), False), (W//2, H//2))
P = 60; d = np.minimum.reduce(D); z = np.zeros((H+2*P, W+2*P, 3)); z[P:-P, P:-P] = np.exp(-(d/3)**2)[..., None]*np.array(VI)+np.exp(-(bar/3)**2)[..., None]*np.array(GR); g = sum(np.stack([gaussian_filter(z[..., k], s) for k in range(3)], -1)*w for s, w in ((5, .5), (13, .9), (26, 1.1))); g = np.floor(np.clip(g, 0, 255)/8)*8; o = np.zeros((*g.shape[:2], 4), 'uint8'); o[..., :3] = g; o[..., 3] = 255; o = o[::2, ::2]; save('WSGLA0', o, (o.shape[1]//2, o.shape[0]//2))
# from behind it is a box: ribs, a cable, a lid somebody has never screwed on again
def behind():
    o = board(); a = o[..., :3]; a *= .8; a[(np.abs((yy-H/2) % 26) < 1.2) & (o[..., 3] > 0)] *= .45; a[(np.abs((yy-H/2) % 26-2) < .8) & (o[..., 3] > 0)] *= 1.6
    z = (xx > 96) & (xx < 154) & (yy > 26) & (yy < 58); a[z] = np.array((58, 54, 60)); a[z & ((yy < 28) | (xx < 98))] = (104, 98, 104); a[z & ((yy > 56) | (xx > 152))] = (18, 16, 20)
    for x, y in ((101, 31), (149, 31), (101, 53)): a[np.hypot(xx-x, yy-y) < 1.6] = (140, 134, 126)
    c = 42+16*np.sin((xx-154)/30.); z = (np.abs(yy-c) < 1.6) & (xx > 153) & (xx < 238); a[z] = (12, 11, 14); z = (np.abs(yy-c+1.2) < .7) & (xx > 153) & (xx < 238); a[z] = (70, 64, 74); o[..., :3] = np.round(np.clip(a, 0, 255)/9)*9; return np.clip(o, 0, 255).astype('uint8')
save('WSGNE0', behind(), (W//2, H//2))

# it comes on: one letter after the other, then the lines. And what each of these throws into the air
def halo(dl, line):
    z = np.zeros((H+2*P, W+2*P, 3)); z[P:-P, P:-P] = np.exp(-(dl/3)**2)[..., None]*np.array(VI)+(np.exp(-(bar/3)**2)[..., None]*np.array(GR) if line else 0); g = sum(np.stack([gaussian_filter(z[..., k], s) for k in range(3)], -1)*w for s, w in ((5, .5), (13, .9), (26, 1.1))); g = np.floor(np.clip(g, 0, 255)/8)*8; o = np.zeros((*g.shape[:2], 4), 'uint8'); o[..., :3] = g; o[..., 3] = 255; return o[::2, ::2]
for n in range(6): save(f'WSGN{"FGHIJK"[n]}0', sign(range(n+1), False), (W//2, H//2)); o = halo(np.minimum.reduce(D[:n+1]), False); save(f'WSGL{"BCDEFG"[n]}0', o, (o.shape[1]//2, o.shape[0]//2))

# each letter by itself, only its light: what is left of it on bad days
for n in range(6):
    z = np.zeros((H+2*P, W+2*P, 3)); z[P:-P, P:-P] = np.exp(-(D[n]/3)**2)[..., None]*np.array(VI); g = sum(np.stack([gaussian_filter(z[..., k], s) for k in range(3)], -1)*w for s, w in ((5, .4), (13, .8), (26, 1.)))
    q = np.zeros((H, W, 4)); q[..., 3] = 255; tube(q, D[n], True, VI); one = np.zeros_like(g); one[P:-P, P:-P] = np.clip(q[..., :3], 0, 255); o = np.zeros((*g.shape[:2], 4), 'uint8'); o[..., :3] = np.clip(np.floor(one+g*.7), 0, 255)//6*6; o[..., 3] = 255
    k = np.where(o[..., :3].max(2).max(0) > 0)[0]; j = np.where(o[..., :3].max(2).max(1) > 0)[0]; save(f'WSLT{"ABCDEF"[n]}0', o[j[0]:j[-1]+1, k[0]:k[-1]+1], (o.shape[1]//2-int(k[0]), o.shape[0]//2-int(j[0])))
