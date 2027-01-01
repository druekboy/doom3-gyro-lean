"""Doom Zoom: all pictures of the sword for the game. The hand with what it has, in Doom's pixels and colors (KSWC, KSWD); and every one of the six pieces by
itself (K1WC ...), which are not from here: pixels twice as big, in flat steps, grey, and the game gives them their colors (trnslate.glean.txt). And where
the cracks run (gyrolean_swordat.zs). swordpack2.py handdir piecedir staticdir palette.npy"""
import sys, glob, json, os, struct, zlib, numpy as np; from PIL import Image; from scipy.ndimage import gaussian_filter as G, binary_erosion as ER
H_, P_, ST, PAL = sys.argv[1], sys.argv[2], sys.argv[3], np.load(sys.argv[4]).astype(float); LUM = np.array([.3, .59, .11])
PICS = 'rest L1 L2 L3 L4 L5 L6 LX BX T0 T1 T2 R2 R3 R4 R5 R6 RX O1 O2 O3 O4 S1 S2 S3 S4 S5 U1 V0 V1 V2 V3 V4 V5 V6 W0 W1 W2 D0 D1 D2 D3 Q1 Q2 Q3 Y1 Y2 Y3 G0 H1 H2 H3 K1 K2 K3 K4'.split()
ch = lambda t, b: struct.pack('>I', len(b))+t+b+struct.pack('>I', zlib.crc32(t+b) & 0xffffffff)
def png(idx, m, f):          # idx: Doom's colors, m: what is there
    if not m.any(): m = m.copy(); m[0, 0] = True
    yy, xx = np.nonzero(m); x0, x1, y0, y1 = xx.min(), xx.max()+1, yy.min(), yy.max()+1; u = np.unique(idx[m]); lut = np.zeros(256, np.uint8); lut[u] = np.arange(1, len(u)+1); mm = m[y0:y1, x0:x1]; im = np.where(mm, lut[idx[y0:y1, x0:x1]], 0).astype(np.uint8); h, w = im.shape
    b = b'\x89PNG\r\n\x1a\n'+ch(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 3, 0, 0, 0))+ch(b'grAb', struct.pack('>ii', int(53-x0), int(32-y0)))+ch(b'PLTE', bytes(3)+PAL[u].astype(np.uint8).tobytes())+ch(b'tRNS', b'\0')+ch(b'IDAT', zlib.compress(b''.join(b'\0'+r.tobytes() for r in im), 9))+ch(b'IEND', b''); open(f, 'wb').write(b); return len(b)
def small(f, w, h): a = np.asarray(Image.open(f).convert('RGBA'), float)/255; a[..., :3] *= a[..., 3:]; q = np.stack([np.asarray(Image.fromarray(a[..., c].astype(np.float32)).resize((w, h), Image.BOX)) for c in range(4)], -1); return q[..., :3]/np.maximum(q[..., 3], .02)[..., None], q[..., 3]
[os.remove(f) for f in glob.glob(f'{ST}/sprites/glean/KSW[ABCDE]*')+glob.glob(f'{ST}/sprites/glean/K[1-6]W*')]; tot = 0; PT = json.load(open(f'{P_}/points.json')); rows = []
for i, k in enumerate(PICS):
    nm = f"{'CDE'[i//26]}{chr(65+i % 26)}0"; c, al = small(f'{H_}/{k}.png', 427, 200); bl = np.stack([G(c[..., n]*al, .9)/np.maximum(G(al, .9), .02) for n in range(3)], -1); c = np.clip((np.clip(c+(c-bl)*1.15, 0, 1)-.035)*1.13, 0, 1)**1.05; m = al > .5
    yy, xx = np.nonzero(m); bay = np.array([[0, 2], [3, 1]])/4-.375; x = np.clip(c[m]+bay[yy % 2, xx % 2][:, None]*.028, 0, 1)*255; d = (((x[:, None]-PAL[None])*np.sqrt(LUM))**2).sum(-1)+1.2*((x*LUM).sum(1)[:, None]-(PAL*LUM).sum(1)[None])**2; idx = np.zeros((200, 427), int); idx[m] = d.argmin(1); tot += png(idx, m, f'{ST}/sprites/glean/KSW{nm}.png')
    # the pieces: which is which, by the most of it in a big pixel
    q = np.asarray(Image.open(f'{P_}/I_{k}.png').convert('RGBA')); ids = ((q[..., 0] > 127)+2*(q[..., 1] > 127)+4*(q[..., 2] > 127))*(q[..., 3] > 127); c, al = small(f'{P_}/P_{k}.png', 214, 100); cov = np.stack([np.asarray(Image.fromarray((ids == n).astype(np.float32)).resize((214, 100), Image.BOX)) for n in range(1, 7)]); who = cov.argmax(0)+1; there = cov.sum(0) > .42; l = (c*LUM).sum(-1)
    if there.any(): a, b = np.percentile(l[there], [6, 94]); l = np.clip((l-a)/max(b-a, .12), 0, 1)
    lit = there & ~np.roll(there, 1, 0); dark = there & ~np.roll(there, -1, 0); lv = np.clip(np.floor(l*4).astype(int), 0, 3); lv = np.where(lit, 4, np.where(dark, np.maximum(lv-1, 0), lv)); STEP = np.array([107, 101, 95, 89, 81])
    for n in range(1, 7):
        mm = there & (who == n); big = np.repeat(np.repeat(mm, 2, 0), 2, 1)[:, :427]; tot += png(np.repeat(np.repeat(STEP[lv], 2, 0), 2, 1)[:, :427], big, f'{ST}/sprites/glean/K{n}W{nm}.png')
    rows.append(', '.join('-999, 0' if not s else f'{X*427-53.5:.1f}, {Y*200:.1f}' for X, Y, s in PT[k]))
s = '// made by sculpt/swordpack2.py: the pictures of the sword, and where the cracks run in them (320 by 200; -999: behind the hand)\nextend class DoomPlayer\n{\n\tenum ESwordPic { '+', '.join('PIC_'+k for k in PICS)+' }\n\tclearscope static double SwordAt(int pic, int i)\n\t{\n\t\tstatic const double at[] = {\n'+',\n'.join('\t\t\t'+r for r in rows)+'\n\t\t};\n\t\treturn at[pic * 62 + i];\n\t}\n}\n'
open(f'{ST}/zscript/gyrolean_swordat.zs', 'w').write(s); print(tot, 'bytes', len(PICS))
