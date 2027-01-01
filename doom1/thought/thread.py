"""Doom Zoom: Draco's thread. It is no thread, it is light, hardly thicker than what it is made of. The boot: a few filaments that run round it
together and cross each other, and photons that run along them. thread.py sprites/glean graphics/glean   (A..L: it is being drawn, M..T: it runs)"""
import sys, struct, zlib, os, numpy as np; from PIL import Image; from scipy.interpolate import splprep, splev
SP, G = sys.argv[1:3]; N = 224; K = N/192; V = lambda *a: np.array(a, float)
GOLD = np.array([(0, 0, 0), (52, 24, 3), (120, 66, 10), (204, 132, 30), (255, 206, 92), (255, 250, 222)], float); LEV = 60
def ramp(f): f = np.clip(f, 0, .9999)*5; i = f.astype(int); k = (f-i)[..., None]; return GOLD[i]*(1-k)+GOLD[i+1]*k
PAL = ramp(np.linspace(0, 1, LEV)).round().astype('uint8')
def save(f, p, off):          # nothing but light: it is added to what is there
    f = np.clip(f, 0, 1); n = f.shape[0]; B = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]])/16-.47; y, x = np.mgrid[0:n, 0:n]; i = np.clip(np.round(f*(LEV-1)+B[y % 4, x % 4]*.9*(f < .25)), 0, LEV-1).astype('uint8')
    im = Image.fromarray(i, 'P'); im.putpalette(PAL.tobytes()); im.info['transparency'] = 0; im.save(p, optimize=True, transparency=0)
    b = open(p, 'rb').read(); c = b'grAb'+struct.pack('>ii', *off); open(p, 'wb').write(b[:33]+struct.pack('>I', 8)+c+struct.pack('>I', zlib.crc32(c))+b[33:])
def curve(P, close=False, corners=()):
    P = np.array(P, float); out = []; cs = sorted(corners); parts = [(cs[i], cs[i+1]) for i in range(len(cs)-1)] if cs else [(0, len(P)-1)]
    if cs and close: parts.append((cs[-1], cs[0]+len(P)))
    for a, b in parts:
        Q = P[[k % len(P) for k in range(a, b+1)]]
        if len(Q) == 2: out.append(Q[0]+(Q[1]-Q[0])*np.linspace(0, 1, 90)[:, None]); continue
        t, _ = splprep(Q.T, s=0, k=min(3, len(Q)-1)); out.append(np.array(splev(np.linspace(0, 1, 260), t)).T)
    c = np.concatenate(out); d = np.r_[0, np.cumsum(np.hypot(*np.diff(c, axis=0).T))]; u = np.arange(0, d[-1], .12); return np.stack([np.interp(u, d, c[:, k]) for k in (0, 1)], 1)
def normal(p): t = np.gradient(p, axis=0); t /= np.maximum(np.hypot(*t.T), 1e-6)[:, None]; return np.stack([-t[:, 1], t[:, 0]], 1)
from scipy.ndimage import gaussian_filter
def splat(im, p, w):          # light on a film: it adds up
    x, y = p[:, 0]*K-.5, p[:, 1]*K-.5; i, j = np.floor(x).astype(int), np.floor(y).astype(int); fx, fy = x-i, y-j
    for a, b, q in ((0, 0, (1-fx)*(1-fy)), (1, 0, fx*(1-fy)), (0, 1, (1-fx)*fy), (1, 1, fx*fy)):
        ii, jj = i+a, j+b; ok = (ii >= 0) & (jj >= 0) & (ii < N) & (jj < N); np.add.at(im, (jj[ok], ii[ok]), (q*w)[ok])
class Ray:
    def __init__(s, path, t0, t1, bright, fade=0): s.p, s.t, s.b, s.n = path, (t0, t1), bright, len(path); u = np.linspace(0, 1, s.n); s.f = np.ones(s.n) if not fade else (1-u)**fade; s.u = u
    def draw(s, thin, hot, now, run):
        q = np.clip((now-s.t[0])/max(s.t[1]-s.t[0], 1e-6), 0, 1); on = s.u <= q
        if q <= 0: return
        w = s.b*s.f*(.86+.14*np.sin(s.u*s.n*.012)); splat(thin, s.p[on], w[on]*.12*K)
        if q < 1: k = min(int(q*s.n), s.n-1); splat(hot, s.p[k:k+1], V(26*s.b)); t = np.arange(max(0, k-90), k); splat(hot, s.p[t], np.linspace(0, .5, len(t))*s.b)
        if run is not None and s.n > 700:
            for m in range(max(1, s.n//1500)):          # photons
                k = int(((run+m/max(1, s.n//1500)+s.t[0]*3.7) % 1)*(s.n-1)); splat(hot, s.p[k:k+1], V(20*s.b*s.f[k])); t = np.arange(max(0, k-140), k); splat(hot, s.p[t], np.linspace(0, .42, len(t))*s.b*s.f[k])
# what it leaves on a door: the print of his sole. Her line comes down from above (gyrolean_still.zs draws the way to it), runs round it once, and
# then the treads are there. OUT is what flies apart when he has done it (the same points are in gyrolean_thought.zs)
OUT = [(84, 20), (64, 27), (55, 52), (57, 78), (67, 100), (70, 116), (114, 116), (118, 100), (126, 74), (126, 48), (115, 27), (99, 19), (84, 20)]; HEEL = [(69, 127), (115, 127), (117, 154), (110, 173), (93, 178), (76, 173), (68, 152), (69, 127)]
R = [Ray(curve(OUT), 0, .50, 1.55), Ray(curve(HEEL, corners=(0, 1, 7)), .46, .74, 1.45)]
R += [Ray(curve([(91.5-w, y+6), (91.5, y-4), (91.5+w, y+6)], corners=(0, 1, 2)), .62+.045*k, .74+.045*k, 1.0) for k, (y, w) in enumerate(((39, 22), (55, 29), (71, 29), (87, 24), (102, 18), (141, 16), (158, 15)))]
def frame(now, run=None):
    thin = np.zeros((N, N)); hot = np.zeros((N, N)); [r.draw(thin, hot, now, run) for r in R]; g = thin+hot
    return 1-np.exp(-(1.9*gaussian_filter(thin, .55)+.9*gaussian_filter(hot, .6)+1.6*gaussian_filter(g, 2.2)+1.9*gaussian_filter(g, 6.)))
if __name__ == '__main__':
    tot = 0
    for i in range(20): p = f'{SP}/GBOT{"ABCDEFGHIJKLMNOPQRST"[i]}0.png'; save(frame((i+1)/12*1.05 if i < 12 else 2, None if i < 12 else (i-12)/8), p, (N//2, N//2)); tot += os.path.getsize(p)
    y, x = np.mgrid[0:16, 0:16]; d = np.hypot(x-7.5, y-7.5); save(np.clip(1.15*np.exp(-(d/1.7)**2)+.34*np.exp(-(d/3.6)**2)-.004, 0, 1)*(d < 8), f'{G}/GNPHO.png', (8, 8))          # one of them
    print(tot//1024, 'KB')
