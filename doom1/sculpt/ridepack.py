"""Doom Zoom: her back, in the dots and colours of the game. ridepack.py graphicsdir"""
import sys, glob, os; import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.cluster.vq import kmeans2
G = sys.argv[1]; W, H, TOP = 427, 240, 22
from scipy.ndimage import map_coordinates
# not all of the screen, only as much as a big gun; and through a lens that is far too wide: what is under you is broad and near, and her head a
# long way off
CX, SS = 213.5, 3; v = np.linspace(0, 1, 2001); scale_ = np.interp(v, (0, .40, .62, 1), (.40, .46, .62, 1.02)); dest = np.r_[0, np.cumsum((scale_[1:]+scale_[:-1])/2*np.diff(v))]*H; HIGH = dest[-1]; TOP = int(H-HIGH)-1
def small(p):
    im = np.asarray(Image.open(p).convert('RGBA'), float)/255; h, w = im.shape[:2]; pm = im.copy(); pm[..., :3] *= im[..., 3:]; Y, X = np.mgrid[0:H*SS, 0:W*SS]; y = (Y+.5)/SS-(H-HIGH); vv = np.interp(y, dest, v); sc = np.interp(vv, v, scale_); src = [vv*h-.5, (CX+((X+.5)/SS-CX)/sc)*w/W-.5]
    q = np.stack([map_coordinates(pm[..., k], src, order=1, cval=0)*(y >= 0) for k in range(4)], -1).reshape(H, SS, W, SS, 4).mean((1, 3)); al = q[..., 3]; c = q[..., :3]/np.maximum(al, 1e-3)[..., None]
    from scipy.ndimage import gaussian_filter as gf; bl = np.stack([gf(c[..., k]*al, .8)/np.maximum(gf(al, .8), .02) for k in range(3)], -1); return np.clip((c+(c-bl)*.7)*1.14, 0, 1), al > .5
F = sorted(glob.glob('/tmp/ride/[MLR][0-7].png')); S = {os.path.basename(f)[:2]: small(f) for f in F}
x = np.concatenate([c[m][::7] for c, m in S.values()]); np.random.seed(3); sat = x[(x.max(1)-x.min(1)) > .42]; cc, _ = kmeans2(np.vstack([x, sat, sat]), 46, minit='++', iter=22); tot = 0
for k, (c, m) in S.items():
    o = np.zeros((H, W, 4), 'uint8'); y = c[m]; g = cc[((y[:, None]-cc)**2).sum(-1).argmin(-1)]*255; g = g+(g-g.mean(-1, keepdims=True))*.18; o[m, :3] = np.clip(np.round(g/6)*6, 0, 255); o[m, 3] = 255
    r = np.zeros_like(m); r[1:] |= m[:-1]; r[:-1] |= m[1:]; r[:, 1:] |= m[:, :-1]; r[:, :-1] |= m[:, 1:]; o[r & ~m] = (34, 16, 6, 255); im = Image.fromarray(o[TOP:]); im = im.quantize(64, method=Image.FASTOCTREE); p = f'{G}/GNRID{k}.png'; im.save(p, optimize=True); tot += os.path.getsize(p)
print(len(S), 'pictures', tot//1024, 'KB')
