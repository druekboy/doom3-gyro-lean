"""Doom Zoom: Draco's golden thread. The boot, sewn into the air: a twisted cord for its outline, satin stitches where it is thick, laces; and
behind it three loose ends, for what it does. thread.py sprites/glean graphics/glean   (A..L: it is being sewn, M..T: a light runs along it)"""
import sys, struct, zlib, numpy as np; from PIL import Image; from scipy.spatial import cKDTree; from scipy.interpolate import splprep, splev; from scipy.ndimage import gaussian_filter
SP, G = sys.argv[1:3]; N = 192; SS = 2; M = N*SS; V = lambda *a: np.array(a, float)
GOLD = np.array([(20, 8, 2), (74, 36, 8), (140, 82, 18), (208, 142, 38), (248, 200, 84), (255, 244, 190)], float)
def ramp(f): f = np.clip(f, 0, .9999)*5; i = f.astype(int); k = (f-i)[..., None]; return GOLD[i]*(1-k)+GOLD[i+1]*k
def save(a, p, off):
    Image.fromarray(np.clip(a, 0, 255).astype('uint8'), 'RGBA').quantize(48, method=Image.FASTOCTREE).save(p, optimize=True)
    b = open(p, 'rb').read(); c = b'grAb'+struct.pack('>ii', *off); open(p, 'wb').write(b[:33]+struct.pack('>I', 8)+c+struct.pack('>I', zlib.crc32(c))+b[33:])
def curve(P, close=False, s=0, corners=()):          # through these points; round, except where it says corner
    P = np.array(P, float); out = []; cs = sorted(corners); parts = [(cs[i], cs[i+1]) for i in range(len(cs)-1)] if cs else [(0, len(P)-1)]
    if cs and close: parts.append((cs[-1], cs[0]+len(P)))
    for a, b in parts:
        Q = P[[k % len(P) for k in range(a, b+1)]]
        if len(Q) == 2: out.append(Q[0]+(Q[1]-Q[0])*np.linspace(0, 1, 90)[:, None]); continue
        t, _ = splprep(Q.T, s=s, k=min(3, len(Q)-1)); out.append(np.array(splev(np.linspace(0, 1, 260), t)).T)
    c = np.concatenate(out); d = np.r_[0, np.cumsum(np.hypot(*np.diff(c, axis=0).T))]; u = np.arange(0, d[-1], .5); return np.stack([np.interp(u, d, c[:, k]) for k in (0, 1)], 1)
yy, xx = np.mgrid[0:M, 0:M]; PX = np.stack([(xx+.5)/SS, (yy+.5)/SS], -1).reshape(-1, 2)
class Cord:
    def __init__(s, path, w, pitch, t0, t1, bright=1., glow=1.):
        s.p, s.w, s.pitch, s.t, s.b, s.g = path, w, pitch, (t0, t1), bright, glow; tr = cKDTree(path); d, i = tr.query(PX, distance_upper_bound=w*2.6); ok = np.isfinite(d); s.ix = np.nonzero(ok)[0]; s.d = d[ok]; s.i = i[ok]
        tan = np.gradient(path, axis=0); tan /= np.maximum(np.hypot(*tan.T), 1e-6)[:, None]; v = PX[s.ix]-path[s.i]; s.side = v[:, 0]*-tan[s.i, 1]+v[:, 1]*tan[s.i, 0]; s.n = np.stack([-tan[s.i, 1], tan[s.i, 0]], 1)
    def draw(s, L, A, now, run):          # L light, A how much of it is there
        q = np.clip((now-s.t[0])/max(s.t[1]-s.t[0], 1e-6), 0, 1)*len(s.p); on = s.i < q
        if q <= 0: return
        ix, d, side, at = s.ix[on], s.d[on], s.side[on]/s.w, s.i[on]*.5; prof = np.sqrt(np.clip(1-(d/s.w)**2, 0, 1)); a = np.clip((s.w-d)*1.2+.5, 0, 1)
        # two strands round each other, and the hair-fine lines in each of them
        ph = at/s.pitch+side*.42; f = ph-np.floor(ph); strand = np.sin(np.pi*f)**.75; hair = .5+.5*np.sin(2*np.pi*(ph*4)); up = -(s.n[on][:, 1]*side+s.n[on][:, 0]*side*.5); lum = (.10+.74*prof*strand+.10*hair*strand+.24*up*prof)*s.b
        tip = np.exp(-((q-s.i[on])*.5/5)**2) if q < len(s.p) else 0; lum = lum+.55*tip*prof
        if run is not None: k = (s.i[on]/len(s.p)*(s.t[1]-s.t[0])+s.t[0]-run); k = (k+.5) % 1-.5; lum = lum+.60*np.exp(-(k/.035)**2)*prof
        better = a > 0; ix, a, lum = ix[better], a[better], lum[better]; L[ix] = L[ix]*(1-a)+lum*a; A[ix] = np.maximum(A[ix], a)
# ---- the boot
OUT = [(66, 18), (88, 14), (112, 20), (112, 52), (114, 84), (120, 102), (138, 112), (160, 121), (175, 136), (177, 152), (176, 160), (128, 161), (122, 154), (108, 154), (103, 161), (54, 161), (52, 146), (58, 124), (64, 92), (67, 54)]
S = [Cord(curve(OUT, True, corners=(0, 2, 10, 11, 12, 13, 14, 15)), 3.5, 7.6, .0, .55)]
line = lambda a, b, n=2, bend=(0, 0): curve([a, (V(*a)+V(*b))/2+V(*bend), b])
S += [Cord(curve([(55, 149), (90, 147), (130, 147), (176, 149)]), 2.3, 5.4, .42, .62)]                                    # the sole
S += [Cord(curve([(67, 31), (88, 27), (111, 33)]), 2.3, 5.4, .30, .40), Cord(curve([(65, 86), (88, 92), (113, 86)]), 1.9, 5, .36, .46)]          # the cuff, the ankle
F = [Cord(line((69+.05*k, 21.5-1.5*np.sin(np.pi*k/40)+(.0)), (69+.05*k, 28.5)), 1, 9, 0, .1) for k in ()]
for k in range(17): x = 70+k*2.45; b = 4*np.sin(np.pi*(x-66)/46); y0, y1 = 19.5-b*.9+(2 if x > 100 else 0), 29.5-b; F.append(Cord(line((x, y0), (x+1.2, y1)), 1.05, 40, .38+.006*k, .44+.006*k, .92))
for k in range(14): F.append(Cord(line((148+k*1.95, 117.5+k*1.35+(k*.09)**2), (143+k*2.35, 143.5)), 1.05, 40, .50+.008*k, .58+.008*k, .88))          # the cap over the toes
for k in range(24): x = 57+k*4.95; F.append(Cord(line((x, 151), (x-1.5, 158.5)), 1.0, 40, .56+.005*k, .62+.005*k, .72)) if not 103 < x < 126 else None          # its profile
for k in range(6):
    y = 42+k*8.6; F.append(Cord(line((94, y), (109, y+6)), 1.35, 4.2, .55+.03*k, .60+.03*k)); F.append(Cord(line((109, y), (94, y+6)), 1.35, 4.2, .57+.03*k, .62+.03*k))          # laces
E_ = []
for k, (y, n) in enumerate(((44, 50), (80, 44), (118, 40))):          # loose ends, blown back
    x = 58-k*3; t = np.linspace(0, 1, 9); P = np.stack([x-n*t, y+5.5*np.sin(t*7+k*2)*t+(k-1)*3*t], 1); E_.append(Cord(curve(P), 1.75, 4.6, .66+.05*k, .84+.05*k))
A_ = F+S+E_
def frame(now, run=None):
    L = np.zeros(M*M); A = np.zeros(M*M)
    for c in A_: c.draw(L, A, now, run)
    L = L.reshape(M, M); A = A.reshape(M, M); box = lambda z: z.reshape(N, SS, N, SS).mean((1, 3)); a = box(A); l = box(L*A)/np.maximum(a, 1e-3); glow = gaussian_filter(a*l, 4.5)*1.5
    # (thread is thread: it is solid, and what it shines on is not)
    on = a > .35; f = np.where(on, l, .62); c = ramp(f); return np.dstack([c, np.where(on, 255, np.clip(glow*330, 0, 120))*(on | (glow > .03))])
if __name__ == '__main__':
    import os; tot = 0
    # a bead of it, to lay cords with in the world; and what flies when one tears
    y, x = np.mgrid[0:10, 0:10]; d = np.hypot(x-4.5, y-4.5)/4.8; f = np.clip(1-d*d, 0, 1)**.5*(.70-.05*(y-3)-.03*(x-4)); save(np.dstack([ramp(np.clip(f+.18, 0, 1)), np.where(d < 1, 255, 0)]), f'{G}/GNTHR.png', (5, 5))
    for k in range(3):
        t = np.linspace(0, 1, 9); P = np.stack([60+72*t, 96+(20, 14, 26)[k]*np.sin(t*(4, 7, 9.5)[k]+k)], 1); c_ = Cord(curve(P), 5.2, 11., 0, 1); L = np.zeros(M*M); A = np.zeros(M*M); c_.draw(L, A, 2, None); L = L.reshape(M, M)[96:288, 96:288]; A = A.reshape(M, M)[96:288, 96:288]
        z = lambda q: q.reshape(24, 8, 24, 8).mean((1, 3)); a = z(A); l = z(L*A)/np.maximum(a, 1e-3); save(np.dstack([ramp(l*1.15), np.where(a > .3, 255, 0)]), f'{G}/GNTHS{k}.png', (12, 12))
    for i in range(20):
        im = frame((i+1)/12*1.02 if i < 12 else 2, None if i < 12 else (i-12)/8); p = f'{SP}/WTHR{"ABCDEFGHIJKLMNOPQRST"[i]}0.png'; save(im, p, (N//2, N//2)); tot += os.path.getsize(p)
    print(tot//1024, 'KB')
