"""CONFRONT: the name, in plates of steel, and it burns from below; a belt of bullets under it. And him, large. title.py npy static-dir"""
import sys, re, numpy as np; from PIL import Image, ImageDraw
H_, S = sys.argv[1:3]; O = S+'/textures/glean/rg'; src = open('/home/claude/uz/cy/art.py').read(); hx = lambda c: np.array([int(c[i:i+2], 16) for i in (0, 2, 4)], float)
i = src.index("def plate("); j = src.index("def white(", i); code = src[i:j].replace("        if ch == 'R':", "        if ch == 'F': R_(0, 0, t, h); R_(0, 0, w, t); R_(0, m-k, w-4, m+k)\n        if ch == 'R':", 1).replace("f[2+h*5//8:2+h*5//8+2] = False", "0"); exec(code)
BAY = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]])/16.
f, _ = plate('CONFRONT', 27, 40, 9, 2, 10); h, w = f.shape; P = 5; f = np.pad(f, ((P, P+14), (P, P))); H, W = f.shape; y, x = np.mgrid[0:H, 0:W]; D = np.tile(BAY, (H//4+1, W//4+1))[:H, :W]
grow = lambda m, n: m if n == 0 else grow(m | np.roll(m, 1, 0) | np.roll(m, -1, 0) | np.roll(m, 1, 1) | np.roll(m, -1, 1), n-1)
a = np.zeros((H, W, 4)); put = lambda m, c: a.__setitem__(m, (*hx(c), 255))
put(np.roll(np.roll(grow(f, 2), 3, 0), 2, 1), '300008'); put(grow(f, 2), 'ff3010'); put(grow(f, 1), '000000')
t = (y-P)/40.; lit = f & ~np.roll(f, 1, 0); left = f & ~np.roll(f, 1, 1); low = f & ~np.roll(f, -1, 0); right = f & ~np.roll(f, -1, 1)
st = np.array([hx(c) for c in ('384058', '68789c', 'a0b0cc', 'e0e8f8')]); v = .78-.55*((x+y*1.6) % 27)/27; k = np.clip(np.floor(v*3+D), 0, 3).astype(int); a[f, :3] = st[k][f]; a[f, 3] = 255
# the seams of the plates, and the rivets
seam = f & ((y-P == 13) | (((x+(y > P+13)*9) % 17) == 0) & (t < .62)); put(seam, '202840'); put(f & (np.roll(seam, 1, 0) | np.roll(seam, 1, 1)) & ~seam, 'f8fcff'); put(f & ((y-P) % 13 == 5) & ((x+(y > P+13)*9) % 17 == 4) & (t < .6), '101420')
# it burns from below
fl = .60+.10*np.sin(x*.9)+.08*np.sin(x*.37+1)+.05*np.sin(x*2.1); u = (t-fl)/(1-fl+1e-6); fire = f & (u > D*.5-.1); cols = np.array([hx(c) for c in ('d02000', 'ff6000', 'ffb000', 'fff050')]); k = np.clip(np.floor(np.clip(u, 0, .999)*3+D), 0, 3).astype(int); a[fire, :3] = cols[k][fire]
put(lit, 'ffffff'); put(left & ~fire, 'd0dcf0'); put((low | right) & ~fire, '283048')
# the belt
by = P+40+9
for bx in range(8, W-14, 7):
    a[by:by+9, bx:bx+4] = (*hx('e8a020'), 255); a[by:by+9, bx] = (*hx('fff0a0'), 255); a[by:by+9, bx+3] = (*hx('805010'), 255); a[by-2:by, bx+1:bx+3] = (*hx('c86020'), 255); a[by+3:by+5, bx-2:bx+6] = (*hx('485068'), 255); a[by+3, bx-2:bx+6] = (*hx('a0acc0'), 255)
Image.fromarray(a.astype('uint8')).quantize(40, method=Image.Quantize.FASTOCTREE).save(f'{O}/RGNAME.png', optimize=True); print('name', W, H)
b = np.load(H_).astype(float); ys, xs = np.nonzero(b[..., 3] > 120); m = b[..., 3] > 120; c = b[..., :3]; g = c.mean(2, keepdims=True); c = np.clip((g+(c-g)*1.35)*1.15+(np.tile(BAY, (b.shape[0]//4+1, b.shape[1]//4+1))[:b.shape[0], :b.shape[1], None]-.5)*26, 0, 255)
INK = np.array([hx(q) for q in ('f0e8b0', 'd8c080', 'a88850', '705830', '382c14', '90ff70', '48e038', '189018', '085010', '042808', 'ffb080', 'e08048', '984820', 'e8f0ff', 'a0b0c8', '586880', '283040', '101420', '000000')])
k = ((c[:, :, None]-INK)**2*np.array((1., 1.3, 1.))).sum(3).argmin(2); o = np.zeros(b.shape, 'uint8'); o[m, :3] = INK[k][m]; o[m, 3] = 255; e = grow(m, 1) & ~m; o[e] = (0, 0, 0, 255); Image.fromarray(o).save('/home/claude/uz/rg/kept/RGHERO.png', optimize=True)          # (not on the title for now: there he will come in from Doom); print('hero', o.shape)
