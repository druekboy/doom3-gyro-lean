"""the trooper's pictures, with few colors, in his two suits. pack.py npy-dir static-dir"""
import sys, os, glob, numpy as np; from PIL import Image
I, S = sys.argv[1:3]; F = {os.path.basename(f)[:-4]: np.load(f) for f in glob.glob(I+'/*.npy')}; names = [f'run{k}' for k in range(6)]+['jump', 'hit', 'lie']+[f'aim{k}' for k in range(5)]
def red(a):          # the other suit: what was blue is red
    o = a.copy(); r, g, b = a[..., 0], a[..., 1], a[..., 2]; m = (b > r*1.18) & (b > g*1.12) & (b-np.minimum(r, g) > 14); o[m, 0] = (b*1.06)[m]; o[m, 1] = (np.minimum(r, g)*.42)[m]; o[m, 2] = (np.minimum(r, g)*.40)[m]
    v = (r > g*1.5) & (b > g*1.3) & ~m; o[v, 0] = (g*.3+60)[v]; o[v, 1] = np.clip(r*.95, 0, 255)[v]; o[v, 2] = np.clip(r*.98, 0, 255)[v]; return o
al = np.concatenate([np.concatenate([F[n], red(F[n])], 0) for n in names], 1); n = 0
q = Image.fromarray(np.clip(al[..., :3]*1.0, 0, 255).astype('uint8')).quantize(40, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert('RGB'); q = np.dstack([np.asarray(q), al[..., 3].astype('uint8')])
for s, c in enumerate('AB'):
    for k, nm in enumerate(names): p = q[s*64:s*64+64, k*64:k*64+64]; g = dict(run='R', jump='J', hit='H', lie='L', aim='A')[nm.rstrip('0123456789')]+(nm[-1] if nm[-1].isdigit() else '0'); Image.fromarray(p).save(f'{S}/textures/glean/rg/RGTR{c}{g}.png', optimize=True)
