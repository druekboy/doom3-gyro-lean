"""Doom Zoom: how Draco thinks to you. An eye that opens in the middle of your head, letters that nobody has written, and a boot made of stars.
make.py graphics/glean sprites/glean"""
import sys, struct, zlib, numpy as np; from PIL import Image, ImageDraw, ImageFont; from scipy.ndimage import gaussian_filter, distance_transform_edt
G, SP = sys.argv[1:3]; rng = np.random.default_rng(7); V = lambda *a: np.array(a, float)
GOLD = V(20, 8, 2), V(74, 36, 8), V(140, 82, 18), V(208, 142, 38), V(248, 200, 84), V(255, 244, 190)
def ramp(f): f = np.clip(f, 0, .9999)*5; i = f.astype(int); k = (f-i)[..., None]; g = np.array(GOLD); return g[i]*(1-k)+g[i+1]*k
B = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]])/16
def save(a, p, off=None):
    im = Image.fromarray(np.clip(a, 0, 255).astype('uint8'), 'RGBA'); im.save(p, optimize=True)
    if off: b = open(p, 'rb').read(); c = b'grAb'+struct.pack('>ii', *off); open(p, 'wb').write(b[:33]+struct.pack('>I', 8)+c+struct.pack('>I', zlib.crc32(c))+b[33:])
W, H = 230, 130; y, x = np.mgrid[0:H, 0:W]; u = (x-W/2+.5)/94; v = y-H/2+.5
def edge(o): c = np.clip(1-np.abs(u)**2.1, 0, 1); return -46*o*c**.72-3*np.clip(1-np.abs(u), 0, 1)*(1-o), 40*o*c**.80+0*u     # its upper and its lower lid
# scales: a net of drops that follows the lid
def scales(d, along): r = d/5.2; row = np.floor(r); a = along/7+.5*(row % 2); fx = a-np.floor(a)-.5; fy = r-row; return np.clip(1.15-(fx*fx*3.2+(fy-.25)**2*1.5), 0, 1)*(.75+.5*((np.sin(np.floor(a)*12.9+row*78.2)*43758.5) % 1))
for n, o in enumerate((.03, .28, .60, .86, 1.)):
    top, low = edge(o); inside = (v > top) & (v < low) & (np.abs(u) < 1); d = distance_transform_edt(~inside); up = v < (top+low)/2; wide = np.where(up, 21, 13)*(1-.45*np.abs(np.clip(u, -1.2, 1.2))**2); f = np.clip(1-d/np.maximum(wide, 1), 0, 1); s = scales(d, np.where(up, x+v*.3, x-v*.3)); lid = .18+.62*s*f**.5+np.where(up, .12, -.02)*(1-np.abs(u)*.6); lid += .42*np.exp(-((d-1.5)/1.3)**2)
    a = np.where(f > B[y % 4, x % 4]*.55, 255, 0)*(f > 0); c = ramp(lid+(B[y % 4, x % 4]-.5)*.10); img = np.dstack([c, a]).astype(float)
    # the corners run out into whiskers
    im = Image.fromarray(np.zeros((H, W, 4), 'uint8'), 'RGBA'); r = ImageDraw.Draw(im)
    for q in (-1, 1):
        for k, (dx, dy) in enumerate(((20, -11), (24, 2), (15, 9))):
            p = [(W/2+q*(92+dx*t), H/2+dy*t+q*0-6*np.sin(t*3.1)*(k-1)) for t in np.linspace(0, 1, 14)]; r.line(p, fill=(*[int(z) for z in GOLD[4 if k == 1 else 3]], 255), width=2 if k == 1 else 1)
    w = np.asarray(im, float); m = (w[..., 3] > 0) & (img[..., 3] == 0) & ~inside; img[m] = w[m]
    # little spikes on the brow
    img[inside] = 0; save(img, f'{G}/GNEL{n}.png')
# the iris: fire that stands still
I = 128; y2, x2 = np.mgrid[0:I, 0:I]; dx, dy = x2-I/2+.5, y2-I/2+.5; r = np.hypot(dx, dy)/(I/2); th = np.arctan2(dy, dx); fib = sum(np.sin(th*k+p)*a for k, p, a in ((23, 0, .5), (41, 2, .35), (67, 1, .3), (11, 4, .4))); f = .34+.55*np.exp(-((r-.42)/.22)**2)+.13*fib*np.clip(r*1.4, 0, 1)-.55*np.clip((r-.80)/.2, 0, 1); a = np.where(r < 1, 255, 0); save(np.dstack([ramp(f+(B[y2 % 4, x2 % 4]-.5)*.09), a]), f'{G}/GNEI.png')
# what lies over a memory: warm, and dark at its rim
e = 1-np.clip((1-np.abs((x-W/2)/94)**2.0)*(1-(v/46)**2), 0, 1); a = np.clip(e**1.7*1.05, 0, 1)*255; save(np.dstack([np.full((H, W), 34.), np.full((H, W), 14.), np.full((H, W), 2.), a]), f'{G}/GNEV.png')
# a star, small and large, for the thread and the boot
def star(n, k, cross): y, x = np.mgrid[0:n, 0:n]; dx, dy = np.abs(x-n/2+.5), np.abs(y-n/2+.5); d = np.hypot(dx, dy)/(n/2); f = np.clip(1-d, 0, 1)**k+cross*(np.exp(-dx*1.6)*np.clip(1-dy/(n/2), 0, 1)**2+np.exp(-dy*1.6)*np.clip(1-dx/(n/2), 0, 1)**2); return np.clip(f, 0, 1)
for name, n, k, c in (('GNES0', 9, 1.3, .3), ('GNES1', 23, 2.6, .55)): f = star(n, k, c); im = np.dstack([ramp(f)*np.clip(f*2.2, 0, 1)[..., None], np.where(f > .03, 255, 0)]); save(im, f'{G}/{name}.png')
f = star(23, 2.6, .55); save(np.dstack([ramp(f)*np.clip(f*2.2, 0, 1)[..., None], np.where(f > .03, 255, 0)]), f'{SP}/WTHSA0.png', (11, 11))
# the boot: a constellation. A = it has just been thought, B, C = it glimmers
def boot(tw):
    W, H = 96, 96; P = [(30, 6), (54, 8), (55, 34), (57, 52), (74, 58), (88, 66), (90, 78), (62, 80), (58, 74), (48, 80), (26, 80), (24, 62), (30, 40)]; E = list(zip(range(len(P)), [*range(1, len(P)), 0]))+[(12, 2), (11, 3)]
    g = np.zeros((H, W)); y, x = np.mgrid[0:H, 0:W]
    for a, b in E: p, q = V(*P[a]), V(*P[b]); d = q-p; t = np.clip(((x-p[0])*d[0]+(y-p[1])*d[1])/(d@d), 0, 1); z = np.hypot(x-p[0]-d[0]*t, y-p[1]-d[1]*t); g = np.maximum(g, .55*np.exp(-(z/.8)**2)+.20*np.exp(-(z/3.2)**2))
    for i, (px, py) in enumerate(P): s = (2.6, 3.6, 3.0)[(i+tw) % 3]; dx, dy = np.abs(x-px), np.abs(y-py); d = np.hypot(dx, dy); g = np.maximum(g, np.exp(-(d/s*1.2)**2)*1.1+.6*(np.exp(-dx*1.5)*np.exp(-dy/s)+np.exp(-dy*1.5)*np.exp(-dx/s)))
    # and what it does: three strokes behind it
    for k, yy in enumerate((22, 42, 62)): m = (np.abs(y-yy) < 1) & (x > 2+3*k) & (x < 17+3*k); g[m] = np.maximum(g[m], .35+.2*((k+tw) % 3 == 0))
    g = np.clip(g, 0, 1); return np.dstack([ramp(g)*np.clip(g*2.4, 0, 1)[..., None], np.where(g > .03, 255, 0)])
for i in range(3): save(boot(i), f'{SP}/WTHB{"ABC"[i]}0.png', (48, 48))
# her letters: soft, all of a word at once
F = ImageFont.truetype('/home/claude/uz/sculpt/fonts/simonetta.ttf', 44); asc, desc = F.getmetrics()
for c in range(33, 127):
    w = max(3, round(F.getlength(chr(c)))); im = Image.new('L', (w+16, asc+desc+8)); ImageDraw.Draw(im).text((8, 4), chr(c), 255, font=F); a = np.asarray(im, float)/255; q = np.asarray(im.resize((round(im.width*.5), round(im.height*.5)), Image.BOX), float)/255; glow = gaussian_filter(q, 2.2); hy = np.linspace(1, .62, q.shape[0])[:, None]
    f = np.clip(q*hy*1.05, 0, 1); g = np.clip(f+glow*.42, 0, 1); save(np.dstack([ramp(g)*np.clip(g*1.9, 0, 1)[..., None], np.where(g > .03, 255, 0)]), f'{G}/GNY{c:02X}.png')
print('letters', asc+desc+8)
