"""CONFRONT at 256 by 240: every picture of ours at half its size, each of its dots a dot, and only a few colours in each. dots.py marine-npy-dir static-dir"""
import sys, glob, os, numpy as np; from PIL import Image
M, S = sys.argv[1:3]; O = S+'/textures/glean/rg'; F = os.path.dirname(os.path.abspath(__file__))+'/full'
def half(a, n=12, sat=1.3, gain=1.12, cut=.5, edge=False):
    a = a.astype(float); h, w = a.shape[0]//2*2, a.shape[1]//2*2; a = a[:h, :w]; A = a[..., 3:]/255; b = (a[..., :3]*A).reshape(h//2, 2, w//2, 2, 3).sum((1, 3)); s = A.reshape(h//2, 2, w//2, 2, 1).sum((1, 3)); c = b/np.maximum(s, .01); m = s[..., 0]/4 >= cut
    g = c.mean(2, keepdims=True); c = np.clip((g+(c-g)*sat)*gain, 0, 255).astype('uint8'); o = np.zeros((h//2, w//2, 4), 'uint8')
    if not m.any(): return o
    p = Image.fromarray(c[m][None]).quantize(n, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert('RGB'); o[m, :3] = np.asarray(p)[0]; o[m, 3] = 255; return o
def rim(o):          # black round him: then he stands before anything
    m = o[..., 3] > 0; e = m.copy()
    e[1:] |= m[:-1]; e[:-1] |= m[1:]; e[:, 1:] |= m[:, :-1]; e[:, :-1] |= m[:, 1:]
    o = o.copy(); o[e & ~m] = (0, 0, 0, 255); return o
def save(n, o): im = Image.fromarray(o); im = im.convert('RGB') if (o[..., 3] == 255).all() else im; im.save(f'{O}/{n}.png', optimize=True)
DROP = ('RGLOGO', 'RGBUSH1', 'RGLEAF1', 'RGLEAF2', 'RGFALL', 'RGTURF', 'RGRIM', 'RGSNOW', 'RGFLESH', 'RGWAVE0', 'RGWAVE1', 'RGWAVE2', 'RGWAVE3', 'RGDECK')
for f in sorted(glob.glob(F+'/*.png')):
    n = os.path.basename(f)[:-4]
    if n in DROP: os.path.exists(f'{O}/{n}.png') and os.remove(f'{O}/{n}.png'); continue
    a = np.asarray(Image.open(f).convert('RGBA')); small = a.shape[0]*a.shape[1] < 900; save(n, (rim if n[:4] == 'RGTR' else lambda q: q)(half(a, gain=1.45 if n[:4] == 'RGTR' else 1.12, n=16 if a.shape[0]*a.shape[1] > 9000 else 10, cut=.34 if small else .5)))
# him: only these, and nothing in between
INK = np.array([[int(q[i:i+2], 16) for i in (0, 2, 4)] for q in ('f0c080', 'c08850', '7c5030', '60f048', '20b020', '0c7018', '083c10', 'f8a068', 'c06830', 'c8d0e0', '788098', '343c50')], float)
for f in sorted(glob.glob(M+'/*.npy')):
    n = os.path.basename(f)[:-4].upper(); a = np.load(f); a = a[8:] if n == 'B0' else a; o = half(a, 200, 1.15, 1.25, .42); m = o[..., 3] > 0; c = o[m, :3].astype(float); k = ((c[:, None]-INK[None])**2*np.array((1., 1.3, 1.))).sum(2).argmin(1); o[m, :3] = INK[k]; save('RGM'+n, rim(o))
# she, and the gate she keeps
def inked(f, n, cols, gain, sat=1.25, d=14):
    b = np.load(f).astype(float); m = b[..., 3] > 120; c = b[..., :3]; g = c.mean(2, keepdims=True); BY = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]])/16.; h, w = m.shape; c = np.clip((g+(c-g)*sat)*gain+(np.tile(BY, (h//4+1, w//4+1))[:h, :w, None]-.5)*d, 0, 255); P = np.array([[int(q[i:i+2], 16) for i in (0, 2, 4)] for q in cols], float); k = ((c[:, :, None]-P)**2).sum(3).argmin(2); o = np.zeros(b.shape, 'uint8'); o[m, :3] = P[k][m]; o[m, 3] = 255; return rim(o)
if os.path.exists(M+'/../h/mum0.npy'):
    for i in range(3): save(f'RGMUM{i}', inked(f'{M}/../h/mum{i}.npy', 0, ('fff8e0', 'f0d8a0', 'c09858', '806038', '483018', '180804', '701018', 'b82020', 'ff6010', 'ffb030', 'fff080'), 1.1))
    r = np.random.default_rng(7); W_, H_ = 104, 76; a = np.zeros((H_, W_)); xs = np.arange(W_)          # fire: it is hot below, and above it is a little cooler and a little beside
    env = np.clip(1-np.abs((xs-W_/2+.5)/(W_/2-4))**2.6, 0, 1); n_ = 0
    for t in range(150):
        a[-3:] = (r.uniform(.45, 1.25, (3, W_))*env); up = a.copy(); up[:-1] = (a[1:]*2+np.roll(a[1:], 1, 1)+np.roll(a[1:], -1, 1))/4; up[:-2] = (up[:-2]+a[2:])/2; a = np.clip(up-r.uniform(.002, .030, a.shape), 0, 2)
        if t > 118 and t % 8 == 0 and n_ < 4:
            yy, xx = np.mgrid[0:H_, 0:W_]; sh = (yy < 42) | ((xx-W_/2+.5)**2/50**2+(yy-42)**2/(31+3*np.sin(xx*.9+n_*2))**2 < 1); o = np.zeros((H_, W_, 4), 'uint8')
            for lo, c_ in ((.16, (120, 10, 4)), (.28, (220, 50, 8)), (.44, (255, 140, 20)), (.64, (255, 230, 90))): m = (a > lo) & sh; o[m, :3] = c_; o[m, 3] = 255
            save(f'RGMUF{n_}', o); n_ += 1
# where the barrel ends, from his feet (the numbers go into RGGame.Muzzle)
import math
for i, d in enumerate((90, 45, 0, -45, -72)):
    a = np.load(f'{M}/s{i}.npy')[..., 3] > 0; y, x = np.nonzero(a); u = x*math.cos(math.radians(d))-y*math.sin(math.radians(d)); ok = (y < 50) & ((x > 34) | (d == 90)); u = np.where(ok, u, -1e9); k = u.argmax(); print(d, x[k]-32, y[k]-61, end='  ')
a = np.load(f'{M}/p0.npy')[..., 3] > 0; y, x = np.nonzero(a); k = x.argmax(); print('prone', x[k]-32, y[k]-61, 'left', x.min()-32); print(sum(os.path.getsize(f'{O}/{f}') for f in os.listdir(O)), len(os.listdir(O)))
