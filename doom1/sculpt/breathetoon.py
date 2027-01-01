"""Doom Zoom: the same fire in the arcade: her head as she breathes it, in those colours (hudpack.py's toon), and flames in big hard dots, grey: the game gives
them their colours. breathetoon.py renderdir graphicsdir palette.npy"""
import sys, os; OUT, G_, PAL = sys.argv[1:4]; import numpy as np; from PIL import Image; from scipy.ndimage import gaussian_filter as G2
src = open('/home/claude/uz/sculpt/hudpack.py').read().replace("G, WHAT = sys.argv[1:3]", "G, WHAT = G_, ''").replace("SRC = '/tmp/hr'; H, W = 72, 130", "SRC = OUT; H, W = 104, 130").replace("os.path.dirname(os.path.abspath(__file__))", "'/home/claude/uz/sculpt'")
exec(src[:src.index('# what she lies on is carved once')]); LEV = {}; pool = {}
for i in range(0, 8, 3): p = f'/tmp/hr/XL{i}.png'; H = 72; c, m = small(p, 1.1, 130, 72); q = ids(p.replace('.png', '_id.png')); l = gaussian_filter(c.max(-1)*m, .55)/np.maximum(gaussian_filter(m.astype(float), .55), .1); [pool.setdefault(a, []).append(l[m & (q == a)]) for a in range(8)]
H = 104
for a, v in pool.items(): v = np.concatenate(v); len(v) and LEV.__setitem__((a, False), (np.percentile(v, 4), np.percentile(v, 97)))
_s = small; small = lambda p, s, w=130, h=104: _s(p, s, 130, 104)
H = 72; b_ = src.index('# what she lies on is carved once'); exec(src[b_:src.index("if 's' in WHAT:")].split("\nif ")[0]); small, _t, NOISE = (lambda p, s: _s(p, s, 130, 72)), small, NOISE[:72]; beds = [cut_toon(np.zeros((72, 130, 4), np.uint8), np.zeros((72, 130), bool), np.zeros((72, 130), int), False, i/4) for i in range(4)]; small = _t; H = 104
for i, k in enumerate(('F1', 'F2', 'F3', 'F4')): o = toon(k, i*2, 8, 0); z = np.zeros_like(o); z[32:] = beds[i]; a = o[..., 3] > 0; z[a] = o[a]; save(z, f'GHX{k}')
pal = np.load(PAL).astype(np.uint8); STEP = [81, 88, 94, 100, 107]; rs = np.random.default_rng(5); N = 13; yy, xx = np.mgrid[:N, :N]-(N-1)/2; tot = 0
for v in range(3):
    no = sum(a/a.std()*w for a, w in zip([G2(rs.normal(size=(N, N)), s) for s in (.7, 1.4)], (.5, .6))); no -= no.mean(); no /= no.std()
    for i in range(8):
        t = i/7; r = np.maximum(abs(xx)*.92, np.hypot(xx, yy))/(2.6+3.2*min(1, t*1.6)); f = 1-r+no*(.10+.20*t)-np.clip((np.hypot(xx, yy)-5.2)/1.2, 0, 9); f -= .04+.7*max(0, t-.3); a = f > 0; heat = np.clip(t*.9-f*.7+.12, 0, .999); o = np.zeros((N, N, 4), np.uint8); o[..., :3] = pal[np.array(STEP)[(heat*5).astype(int)]]; o[..., 3] = a*255; o[~a] = 0; fn = f'{G_}/GFLA{v}{i}.png'; Image.fromarray(o).save(fn, optimize=True); tot += os.path.getsize(fn)
print(tot)
