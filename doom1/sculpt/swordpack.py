"""Doom Zoom: the pictures of the sword, in Doom's colors, with where they belong. swordpack.py rawdir staticdir palette.npy"""
import sys, glob, json, struct, zlib, io, numpy as np; from PIL import Image; from scipy.ndimage import gaussian_filter as G
R, ST, PAL = sys.argv[1], sys.argv[2], np.load(sys.argv[3]).astype(float); LUM = np.array([.3, .59, .11]); tot = 0; PT = {}
for f in glob.glob(f'{R}/points_*.json'): PT.update(json.load(open(f)))
for k in sorted(PT):
    a = np.asarray(Image.open(f'{R}/raw_{k}.png').convert('RGBA'), float)/255; a[..., :3] *= a[..., 3:]; q = np.stack([np.asarray(Image.fromarray(a[..., c].astype(np.float32)).resize((427, 200), Image.BOX)) for c in range(4)], -1); al = q[..., 3]; c = q[..., :3]/np.maximum(al, .02)[..., None]
    bl = np.stack([G(c[..., n]*al, 1.)/np.maximum(G(al, 1.), .02) for n in range(3)], -1); c = np.clip((np.clip(c+(c-bl), 0, 1)-.03)*1.12, 0, 1)**1.04; m = al > .5
    e = m & ~(np.roll(m, 1, 0) & np.roll(m, -1, 0) & np.roll(m, 1, 1) & np.roll(m, -1, 1)); e[0] = e[-1] = False; c[e] *= .55
    yy, xx = np.nonzero(m); bay = np.array([[0, 2], [3, 1]])/4-.375; x = np.clip(c[m]+bay[yy % 2, xx % 2][:, None]*.03, 0, 1)*255; w = np.sqrt(LUM); d = (((x[:, None]-PAL[None])*w)**2).sum(-1)+1.2*((x*LUM).sum(1)[:, None]-(PAL*LUM).sum(1)[None])**2; idx = np.full(m.shape, 255, np.uint8); idx[m] = d[:, :].argmin(1); x0, x1, y0, y1 = xx.min(), xx.max()+1, yy.min(), yy.max()+1
    u = np.unique(idx[m]); lut = np.zeros(256, np.uint8); lut[u] = np.arange(1, len(u)+1); im = np.zeros((y1-y0, x1-x0), np.uint8); mm = m[y0:y1, x0:x1]; im[mm] = lut[idx[y0:y1, x0:x1][mm]]; im[~mm] = 0
    ch = lambda t, b: struct.pack('>I', len(b))+t+b+struct.pack('>I', zlib.crc32(t+b) & 0xffffffff); h, wd = im.shape; raw = b''.join(b'\0'+r.tobytes() for r in im); pl = bytes([0, 0, 0])+PAL[u].astype(np.uint8).tobytes()
    off = (int(53-x0), int(32-y0))          # (160 is the middle; 32 is where a gun stands)
    png = b'\x89PNG\r\n\x1a\n'+ch(b'IHDR', struct.pack('>IIBBBBB', wd, h, 8, 3, 0, 0, 0))+ch(b'grAb', struct.pack('>ii', *off))+ch(b'PLTE', pl)+ch(b'tRNS', b'\0')+ch(b'IDAT', zlib.compress(raw, 9))+ch(b'IEND', b'')
    open(f"{ST}/sprites/glean/{'KSWA' if k[1] == '0' else 'KSWB'}{k[0]}0.png", 'wb').write(png); tot += len(png)
# where the blade runs, for the game: base, five points of the break, the two edges, the tip, and in the big one the four cracks
def row(k): g = PT[k]; P = [g['base'], *g['cut'], *g['left'], *g['right'], g['tip']]+[p for c in g.get('cracks', []) for p in c]; return ', '.join(f'{v:g}' for p in P for v in p)
N = [chr(65+i) for i in range(16)]; s = '// made by sculpt/swordpack.py: where the blade runs in every picture of the sword (320 by 200)\nextend class DoomPlayer\n{\n'
for q, nm, n in ((0, 'SwordAt0', 13), (1, 'SwordAt1', 25)): s += f'	clearscope static double {nm}(int pic, int i)\n	{{\n		static const double at[] = {{\n'+',\n'.join('			'+row(k+str(q)) for k in N)+f'\n		}};\n		return at[pic * {2*n} + i];\n	}}\n'
open(f'{ST}/zscript/gyrolean_swordat.zs', 'w').write(s+'}\n'); print(tot, 'bytes', len(PT))
