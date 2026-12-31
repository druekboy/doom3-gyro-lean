"""Doom Zoom: from sculpted frames to dots. One palette for all frames of one beast, or it flickers. pack.py graphicsdir spritesdir"""
import sys, glob, struct, zlib; sys.path.insert(0, '/home/claude/uz/sculpt'); import numpy as np
from PIL import Image
from clay import pixels
G, SP = sys.argv[1:3]; N = 160
def strip(names, d, w, colors, sharp, gain, tmp='/tmp/strip.png'):
    im = [Image.open(f'{d}/{k}.png').convert('RGBA') for k in names]; W, H = im[0].size; o = Image.new('RGBA', (W, H*len(im))); [o.paste(q, (0, i*H)) for i, q in enumerate(im)]; o.save(tmp); a = pixels(tmp, w, colors, sharp, gain); h = a.shape[0]//len(im); return {k: a[i*h:(i+1)*h].copy() for i, k in enumerate(names)}
def vivid(q, k): c = q[..., :3].astype(float); g = c.mean(-1, keepdims=True); q[..., :3] = np.clip(g+(c-g)*k, 0, 255)
def eyes(q, box, col=(170, 255, 60)):
    x0, x1, y0, y1 = box; yy, xx = np.indices(q.shape[:2]); c = q.astype(int); m = (c[..., 1] > c[..., 0]*1.2) & (c[..., 1] > c[..., 2]*1.35) & (c[..., 1] > 118) & (xx >= x0) & (xx < x1) & (yy >= y0) & (yy < y1); q[m, :3] = col; return int(m.sum())
def save(a, p, off=None):
    a = a.copy(); a[a[..., 3] == 0] = 0; im = Image.fromarray(a, 'RGBA'); im.quantize(255, method=Image.FASTOCTREE).save(p, optimize=True) if len(np.unique(a.reshape(-1, 4), axis=0)) <= 255 else im.save(p, optimize=True)
    if off: im.save(p, optimize=True); b = open(p, 'rb').read(); c = b'grAb'+struct.pack('>ii', *off); open(p, 'wb').write(b[:33]+struct.pack('>I', 8)+c+struct.pack('>I', zlib.crc32(c))+b[33:])
R = '/tmp/reel'; fr = lambda k, n: [f'{k}{i}' for i in range(n)]
if 'x' in sys.argv[3]:
    for k, a in strip(fr('X', 4), R, N, 44, .85, .80).items(): vivid(a, 1.5); print(k, eyes(a, (40, 80, 50, 76))); save(a, f'{G}/GNZ{k}.png')
if 'g' in sys.argv[3]:
    for k, a in strip(['K0']+fr('A', 6)+fr('T', 4)+fr('B', 6)+fr('G', 8)+fr('C', 6)+fr('W', 12)+fr('H', 6), R, N, 72, .75, 1.06).items(): save(a, f'{G}/GNZ{k}.png')
if 'v' in sys.argv[3]:
    for k, a in strip(fr('V', 4), R, N, 48, .85, .98).items(): print(k, eyes(a, (60, 100, 40, 80))); save(a, f'{G}/GNZ{k}.png')
if 's' in sys.argv[3]:      # out in the room: 150 dots
    for i, (k, a) in enumerate(strip(fr('S', 6)+fr('L', 3), '/tmp/reel2', 116, 44, .8, 1.12).items()): save(a, f'{SP}/WSPR{"ABCDEFGHI"[i]}0.png', (58, 58))
if 'f' in sys.argv[3]:      # along its sides
    for k, a in strip(fr('F', 8), '/tmp/reel2', 132, 32, .8, 1.15).items(): save(a, f'{G}/GNSD{k[1]}.png')
if 'n' in sys.argv[3]:      # he walks in
    for k, a in strip(fr('N', 8), R, N, 40, .75, 1.06).items(): save(a, f'{G}/GNZ{k}.png')
