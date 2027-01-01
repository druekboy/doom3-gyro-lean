"""Doom Zoom: the pieces her machine flies into, and the sword as it lies among them. wreck.py outdir static palette.npy"""
import sys, os, struct, zlib; sys.path.insert(0, '/home/claude/uz/sculpt'); OUT, ST, PAL = sys.argv[1:4]; os.makedirs(OUT, exist_ok=True)
from clay import *; from PIL import Image; from scipy.ndimage import gaussian_filter as G
lin = lambda h: np.array([((int(h[i:i+2], 16)/255)**2.2) for i in (0, 2, 4)]); pal = np.load(PAL).astype(float); LUM = np.array([.3, .59, .11])
def doom(raw, out, w, foot=None):
    a = Image.open(raw).convert('RGBA'); a = a.crop(a.getbbox()); h = max(1, round(a.height*w/a.width/1.2)); a = np.asarray(a, float)/255; a[..., :3] *= a[..., 3:]; q = np.stack([np.asarray(Image.fromarray(a[..., c].astype(np.float32)).resize((w, h), Image.BOX)) for c in range(4)], -1); al = q[..., 3]; c = q[..., :3]/np.maximum(al, .02)[..., None]
    bl = np.stack([G(c[..., n]*al, 1.)/np.maximum(G(al, 1.), .02) for n in range(3)], -1); c = np.clip(c+(c-bl)*.9, 0, 1); m = al > .45; x = c[m]*255; d = (((x[:, None]-pal[None])*np.sqrt(LUM))**2).sum(-1)+1.2*((x*LUM).sum(1)[:, None]-(pal*LUM).sum(1)[None])**2; i = d.argmin(1); u = np.unique(i); lut = np.zeros(256, np.uint8); lut[u] = np.arange(1, len(u)+1); im = np.zeros((h, w), np.uint8); im[m] = lut[i]
    ch = lambda t, b: struct.pack('>I', len(b))+t+b+struct.pack('>I', zlib.crc32(t+b) & 0xffffffff); off = (w//2, h//2 if foot is None else h-foot)
    open(f'{ST}/sprites/glean/{out}.png', 'wb').write(b'\x89PNG\r\n\x1a\n'+ch(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 3, 0, 0, 0))+ch(b'grAb', struct.pack('>ii', *off))+ch(b'PLTE', bytes(3)+pal[u].astype(np.uint8).tobytes())+ch(b'tRNS', b'\0')+ch(b'IDAT', zlib.compress(b''.join(b'\0'+r.tobytes() for r in im), 9))+ch(b'IEND', b'')); print(out, w, h)
def light(): lamp((-6, -9, 9), (0, 0, 0), 1500, 2.5, (1, .95, .88)); lamp((9, -4, 5), (0, 0, 0), 600, 3, (.72, .82, 1)); lamp((-5, -6, -4), (0, 0, 0), 250, 3, (1, .7, .5))
if os.path.exists('/tmp/sw/klb.png'): doom('/tmp/sw/klb.png', 'KSWLA0', 104, 6)
rng = np.random.default_rng(5); V_ = np.array
K = [('7a4a22', 'f0b418', 5), ('16120f', 'f0b418', 6), ('8a5a28', 'f0b418', 4), ('5c3418', 'd8941c', 5), ('1b1a22', 'f0b418', 5), ('9fb4bc', 'dfeef2', 3), ('7a4a22', '2a1a10', 3), ('d8a018', 'f8d860', 4)]
for i, (c, e, n) in enumerate(K):
    reset(); a = np.sort(rng.uniform(0, 2*np.pi, n)+np.linspace(0, .01, n)); a = np.linspace(0, 2*np.pi, n, endpoint=False)+rng.uniform(-.38, .38, n); r = rng.uniform(.9, 2.1, n); P = np.stack([np.cos(a)*r*1.35, np.sin(a)*r], 1); th = .03 if i == 5 else .13; R = np.array(mathutils.Euler([math.radians(v) for v in (62+rng.uniform(-14, 14), rng.uniform(-18, 18), rng.uniform(0, 90))]).to_matrix()); v = np.array([R@V_((*p, z)) for z in (-th, th) for p in P])
    tn = lambda q, col: lin(col)*(1+.35*np.sin(q[:, 0]*5+q[:, 1]*3)*np.cos(q[:, 2]*4))[:, None]
    add('e', v, [(k, (k+1) % n, n+(k+1) % n, n+k) for k in range(n)], tn(v, e), skin('e', .5, spec=.4), False)
    for h in (0, 1):
        o = n*h; cen = v[o:o+n].mean(0); q = np.vstack([v[o:o+n], cen]); add('f', q, [(k, (k+1) % n, n) for k in range(n)], tn(q, c), skin('f', .15 if i == 5 else .5, spec=.9 if i == 5 else .35, noise=7.), False)
    if i in (1, 4):          # a strip of the gold print on it
        q = np.array([R@V_((x, y, s)) for s in (-th-.02, th+.02) for x, y in ((-.8, -.18), (.9, -.05), (.85, .16), (-.85, .1))]); add('g', q, [(0, 1, 2, 3), (4, 5, 6, 7)], np.tile(lin('f0b030'), (8, 1)), skin('g', .4), False)
    if i == 2:          # of the desk: two buttons
        for x, y, cc in ((-.4, .2, 'e02820'), (.5, -.1, '2878e0')): k = Clay(); k.at(V_((0, 0, 0.)), R); k.cone((x, y, -th-.10), (x, y, -th), .26, .28, .03); q, f, _ = k.mesh(.05); add('b', q, f, np.tile(lin(cc), (len(q), 1)), skin('b', .2, spec=.9))
    light(); shoot(f'{OUT}/s{i}.png', (0, -14, 0), (0, 0, 0), 6.4, 400, 400, 20, ambient=.35, tint=(.5, .52, .6)); doom(f'{OUT}/s{i}.png', f'KSHD{chr(65+i)}0', (34, 40, 32, 26, 30, 18, 15, 14)[i])
