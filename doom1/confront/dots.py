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
# where the barrel ends, from his feet (the numbers go into RGGame.Muzzle)
import math
for i, d in enumerate((90, 45, 0, -45, -72)):
    a = np.load(f'{M}/s{i}.npy')[..., 3] > 0; y, x = np.nonzero(a); u = x*math.cos(math.radians(d))-y*math.sin(math.radians(d)); ok = (y < 50) & ((x > 34) | (d == 90)); u = np.where(ok, u, -1e9); k = u.argmax(); print(d, x[k]-32, y[k]-61, end='  ')
a = np.load(f'{M}/p0.npy')[..., 3] > 0; y, x = np.nonzero(a); k = x.argmax(); print('prone', x[k]-32, y[k]-61, 'left', x.min()-32); print(sum(os.path.getsize(f'{O}/{f}') for f in os.listdir(O)), len(os.listdir(O)))
