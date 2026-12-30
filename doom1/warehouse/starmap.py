#!/usr/bin/env python3
"""Doom Zoom: the arcade's world map. The stars stand where they really stand in Draco; the dragon around them is ours."""
import numpy as np, math, importlib.util, sys
from PIL import Image
from scipy.interpolate import splprep, splev
from scipy.ndimage import distance_transform_edt, gaussian_filter
W, H = 480, 270; rng = np.random.default_rng(3000)
sp = importlib.util.spec_from_file_location('f', '/home/claude/doom3-gyro-lean/doom1/tools/make_arcade_font.py'); f = importlib.util.module_from_spec(sp); a_ = sys.argv; sys.argv = ['', '/tmp/_letters']; sp.loader.exec_module(f); sys.argv = a_
G = {c: np.array([ch == '#' for ch in b]).reshape(6, 5) for c, b in f.G.items()}
#        name on Drue's map, right ascension (h), declination, magnitude
ST = [('GLAUZAR', 11.523, 69.331, 3.8), ('', 12.558, 69.788, 3.9), ('THUBAN', 14.073, 64.376, 3.65), ('EDASICH', 15.416, 58.966, 3.3), ('', 16.031, 58.565, 4.0), ('ALDHIBAIN', 16.400, 61.514, 2.7), ('', 17.146, 65.715, 3.2), ('', 17.615, 68.758, 4.8), ('', 18.351, 72.733, 3.6), ('', 19.803, 70.268, 3.8), ('ALAIS', 19.209, 67.661, 3.1), ('GRUMIUN', 17.892, 56.873, 3.7), ('', 17.538, 55.18, 4.9), ('RASTABAN', 17.507, 52.301, 2.8), ('ELTANIN', 17.943, 51.489, 2.2)]
POL = (2.53, 89.264)
def proj(ra, de, ra0=16.4, de0=66):
    a, d, a0, d0 = (ra-ra0)*math.pi/12, math.radians(de), math.radians(0), math.radians(de0); c = math.sin(d0)*math.sin(d)+math.cos(d0)*math.cos(d)*math.cos(a); k = 2/(1+c); return k*math.cos(d)*math.sin(a), k*(math.cos(d0)*math.sin(d)-math.sin(d0)*math.cos(d)*math.cos(a))
P = np.array([proj(r, d) for _, r, d, _ in ST]); Q = np.array(proj(*POL))
rot = math.radians(-118); M = np.array(((math.cos(rot), -math.sin(rot)), (math.sin(rot), math.cos(rot)))); P = P@M.T; Q = M@Q
lo, hi = P.min(0), P.max(0); k = min(300/(hi[0]-lo[0]), 180/(hi[1]-lo[1])); off = np.array((104, 56)); f_ = lambda p: (p-lo)*k+off; P, Q = f_(P), f_(Q)
if '-v' in sys.argv: print(P.round(), Q.round())
P = P.round(); y, x = np.mgrid[0:H, 0:W].astype(float)
B = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]])/16.; dit = B[y.astype(int) % 4, x.astype(int) % 4]
def nz(s): q = rng.random((H//s+3, W//s+3)); i, j = (y//s).astype(int), (x//s).astype(int); u, v = y/s-i, x/s-j; u = u*u*(3-2*u); v = v*v*(3-2*v); return (q[i, j]*(1-v)+q[i, j+1]*v)*(1-u)+(q[i+1, j]*(1-v)+q[i+1, j+1]*v)*u
# the sky, in a few steps of blue
band = np.exp(-(((x*.55+y*.84)-250)/70)**2); n = nz(48)*.5+nz(20)*.3+nz(8)*.2; v = .10+.34*band*n+.10*n; lv = np.floor(v*9+dit*.9).clip(0, 5).astype(int)
ramp = np.array([(4, 3, 12), (8, 6, 24), (14, 10, 40), (24, 16, 62), (38, 22, 88), (58, 30, 112)]); a = ramp[lv].astype(float)
for _ in range(620):
    i, j = rng.integers(0, H), rng.integers(0, W); c = rng.choice((70, 100, 140, 200), p=(.45, .3, .18, .07)); a[i, j] = np.maximum(a[i, j], np.array((c, c, min(255, c*1.15))))
# ---- the dragon: a body along the stars, thin at the tail
path = P.copy(); path[-4:] = [P[11]+(P[12]-P[11])*.2, P[11]+(P[13]-P[11])*.45, (P[13]+P[14])/2*.75+P[11]*.25, (P[13]+P[14])/2]
tck, u = splprep(P[:12].T, s=60, k=3); T = np.linspace(0, 1, 900); C = np.array(splev(T, tck)).T
def radius(t): return np.interp(t, (0, .06, .3, .55, .78, .92, 1), (1.2, 3, 7.5, 12.5, 15, 10.5, 9))
D = np.full((H, W), 1e9); A = np.zeros((H, W)); SD = np.zeros((H, W)); dC = np.gradient(C, axis=0); dC /= np.linalg.norm(dC, axis=1)[:, None]
for i in range(0, 900, 2):
    cx, cy = C[i]; r = radius(T[i]); d = np.hypot(x-cx, y-cy)/r; m = d < D; D[m] = d[m]; A[m] = T[i]; SD[m] = ((x-cx)*-dC[i, 1]+(y-cy)*dC[i, 0])[m]/r
body = D < 1
def poly(pts):
    m = np.zeros((H, W), bool); p = np.array(pts, float); j = len(p)-1
    for i in range(len(p)): (x0, y0), (x1, y1) = p[i], p[j]; c = ((y0 > y) != (y1 > y)) & (x < (x1-x0)*(y-y0)/(y1-y0+1e-9)+x0); m ^= c; j = i
    return m
nrm = lambda i: np.array((-dC[i, 1], dC[i, 0]))
back = 1        # the outside of the bend
spikes = np.zeros((H, W), bool)
for i in range(60, 880, 26): r = radius(T[i]); n_ = nrm(i)*back; b0, b1 = C[i]+n_*r*.7-dC[i]*3.4, C[i]+n_*r*.7+dC[i]*3.4; tip = C[i]+n_*(r+3+r*.32)-dC[i]*4; spikes |= poly((b0, b1, tip))
# the head: the four stars are in it
h = (P[11]+P[12]+P[13]+P[14])/4; fw = (P[13]+P[14])/2-P[11]; fw /= np.linalg.norm(fw); sd = np.array((-fw[1], fw[0])); E = (P[14]-P[13])@sd; sd = sd*(1 if E > 0 else -1)
hp = lambda a_, b_: h+fw*a_+sd*b_
head = poly([hp(*q) for q in ((-24, -11), (-10, -17), (8, -15), (24, -11), (40, -9), (47, -3), (45, 5), (30, 9), (12, 16), (-8, 17), (-24, 11))]); jaw = poly([hp(*q) for q in ((-6, 15), (12, 17), (30, 13), (42, 12), (38, 18), (18, 24), (-2, 22))])
horn = [poly([hp(*q) for q in s]) for s in (((-10, -15), (-2, -16), (-26, -34), (-52, -38), (-28, -26)), ((-18, 12), (-10, 16), (-34, 30), (-58, 28), (-34, 22)))]
frill = [poly([hp(*q) for q in s]) for s in (((-20, -12), (-22, -2), (-46, -14)), ((-22, -2), (-22, 8), (-48, 4)))]
# wings, from where he is widest
i = 676; root = C[i]+nrm(i)*4; U = np.array((1., 0.)); V = np.array((0., -1.))
def wing(s, far):
    tips = [root+U*u_*s+V*v_*s for u_, v_ in ((20, 47), (58, 45), (92, 28), (100, 0), (80, -28), (48, -43))] if not far else [root+U*u_*s+V*v_*s for u_, v_ in ((-30, 42), (-6, 50), (30, 51), (58, 40))]
    pts = [root]; pts.append(tips[0])
    for t0, t1 in zip(tips, tips[1:]): mid = (t0+t1)/2; pts += [mid+(root-mid)*.20, t1]
    pts.append(root-V*(20 if not far else 4)*s-U*(0 if not far else 10)); return poly(pts), [(root, t) for t in tips]
w1, b1 = wing(1., False); w2, b2 = wing(.92, True)
leg = lambda i, s: [poly([C[i]+nrm(i)*-back*q0*s+dC[i]*q1*s for q0, q1 in L]) for L in (((6, -6), (6, 6), (24, 12), (22, 2)), ((20, 2), (25, 12), (34, -4), (30, -8)), ((29, -8), (35, -3), (40, -12), (34, -8), (38, -17), (31, -10), (31, -18)))]
legs = [m for i, s in ((800, .85), (400, .7)) for m in leg(i, s)]
parts = [('w2', w2, .50), ('leg', np.any(legs, 0), .62), ('w1', w1, .70), ('spk', spikes, .9), ('body', body, 1.), ('hrn', np.any(horn+frill, 0), .85), ('jaw', jaw, .7), ('head', head, 1.)]
won = int(sys.argv[2])                                             # how many stars are yours: tail, a small one, Thuban
lit = np.zeros((H, W)); prog = u[min(won, 12)-1] if won < len(ST) else 2; ALL = won == len(ST)
def grow(m): q = m.copy(); q[1:] |= m[:-1]; q[:-1] |= m[1:]; q[:, 1:] |= m[:, :-1]; q[:, :-1] |= m[:, 1:]; return q
allm = np.zeros((H, W), bool)
for nm, m, br in parts:
    allm |= m; depth = distance_transform_edt(m); edge = m & (depth <= 1.05); sh = np.clip(depth/7, 0, 1)*.35
    if nm == 'body': scale = ((A*240 % 5 < 1.1) & (np.abs(SD) < .8)) | (np.abs(SD*back+.55) < .07); sh = .30*np.sqrt(np.clip(1-D, 0, 1))+.10*scale+.12*(SD*back > .15)
    if nm in ('w1', 'w2'): sh = .10+.10*np.clip(depth/20, 0, 1)
    yours = np.ones((H, W), bool) if ALL else (nm in ('body', 'spk')) & (A < prog+.01)
    dim, hot = np.array((66, 56, 140.)), np.array((255, 196, 84.)) if not ALL else np.array({'w1': (255, 90, 60.), 'w2': (190, 40, 60.), 'body': (176, 84, 255.), 'head': (190, 100, 255.), 'jaw': (150, 70, 220.), 'leg': (130, 56, 200.)}.get(nm, (255, 200, 80.))); tone = np.where(yours[..., None] if isinstance(yours, np.ndarray) else False, hot, dim)
    base = tone*(sh*br*1.0)[..., None]; q = np.where(yours[..., None], .62, 1.) if isinstance(yours, np.ndarray) else 1.
    a[m] = (a*(.45 if ALL else .55)+base*q*(2.4 if ALL else 1.25))[m]; col = np.where(yours[..., None], np.array((255, 170, 60.)) if not ALL else hot*.55+np.array((255, 236, 180.))*.45, np.array((112, 98, 204.))) if isinstance(yours, np.ndarray) else np.array((104, 92, 190.))*np.ones((H, W, 3)); a[edge] = (col*br*.92)[edge]
def line(p, q, fn):
    N = int(max(abs(q[0]-p[0]), abs(q[1]-p[1]))*1.0)+1
    for t in range(N+1): X_, Y_ = p[0]+(q[0]-p[0])*t/N, p[1]+(q[1]-p[1])*t/N; fn(int(round(X_)), int(round(Y_)), t, N)
def put(X_, Y_, c, al=1.):
    if 0 <= X_ < W and 0 <= Y_ < H: a[Y_, X_] = a[Y_, X_]*(1-al)+np.array(c, float)*al
for bs, al in ((b2, .5), (b1, .8)):
    for p, q in bs: line(p, q, lambda X_, Y_, t, N: put(X_, Y_, (120, 104, 210), al*.8))
ey = (h+fw*13-sd*5).round(); eyes = [(hp(3, -3), hp(13, -1))]
if not ALL: line(*eyes[0], lambda X_, Y_, t, N: put(X_, Y_, (150, 130, 230)))
else:
    c_ = (eyes[0][0]+eyes[0][1])/2; q_ = np.abs((x-c_[0])*fw[0]+(y-c_[1])*fw[1])/7.5+np.abs((x-c_[0])*sd[0]+(y-c_[1])*sd[1])/4.5; a[q_ < 1.35] = (30, 6, 20); a[q_ < 1] = (255, 236, 90); a[(q_ < 1) & (np.abs((x-c_[0])*fw[0]+(y-c_[1])*fw[1]) < 1.3)] = (60, 8, 10)
# ---- the way
HUES = [(255, 36, 56), (255, 132, 0), (255, 232, 28), (40, 236, 72), (28, 150, 255), (196, 64, 255)]
order = list(range(len(ST)))
glow = np.zeros((H, W, 3)); acc = 0
if ALL: glow[(a_eye := q_ < 1)] += (60, 50, 12)
for i in range(len(ST)-1):
    def seg(X_, Y_, t, N, i=i):
        global acc
        if i < won-1:
            c = HUES[(acc//7) % 6]; acc += 1
            for dx, dy in ((0, 0), (1, 0), (0, 1)): put(X_+dx, Y_+dy, c)
            put(X_, Y_, tuple(min(255, v_+110) for v_ in c)); glow[max(0, Y_), min(W-1, X_)] += np.array(c)*1.3
        elif i == won-1:
            if t < N*.36: put(X_, Y_, (255, 246, 214)); glow[Y_, X_] += (255, 230, 150)
            elif t % 5 < 2: put(X_, Y_, (190, 176, 255), .9)
        elif t % 7 < 2: put(X_, Y_, (120, 108, 200), .75)
    line(P[i], P[i+1], seg)
def star(p, r, c, rays):
    X_, Y_ = int(p[0]), int(p[1])
    for dy in range(-r, r+1):
        for dx in range(-r, r+1):
            if dx*dx+dy*dy <= r*r+.6*r: put(X_+dx, Y_+dy, (255, 255, 255) if dx*dx+dy*dy <= (r-1)**2+.3 else c)
    for k_ in range(r+1, r+1+rays):
        for dx, dy in ((k_, 0), (-k_, 0), (0, k_), (0, -k_)): put(X_+dx, Y_+dy, c, max(.15, 1-(k_-r)/(rays+1)))
    glow[Y_, X_] += np.array(c)*(r+1)*9
def text(s, X_, Y_, c, k_=1):
    for dy, dx, cc in [(j, i, (8, 5, 20)) for j in (-1, 0, 1, 2) for i in (-1, 0, 1)]+[(0, 0, c)]:
        q = X_
        for ch in s:
            if ch in G:
                for j, i in zip(*np.nonzero(G[ch])):
                    for jj in range(k_):
                        for ii in range(k_): put(int(q+i*k_+ii+dx), int(Y_+j*k_+jj+dy), cc)
            q += 6*k_
LAB = dict(GLAUZAR=(-18, 12), THUBAN=(-16, 13), EDASICH=(-52, 6), ALDHIBAIN=(-66, -3), ALAIS=(-40, 2), GRUMIUN=(9, 6), RASTABAN=(-54, 6), ELTANIN=(-40, -17))
for i, (nm, _, _, mg) in enumerate(ST):
    mine = i < won; big = bool(nm); r = (4 if i == len(ST)-1 else 3) if big else 1; c = (255, 214, 96) if mine else (178, 166, 255) if big else (150, 140, 230); star(P[i], r, c, (7 if mine else 4) if big else 2)
    if nm: text(nm, int(P[i][0]+LAB[nm][0]), int(P[i][1]+LAB[nm][1]), (255, 226, 140) if mine else (172, 164, 232))
# you are here: a coin, turning, over the next one
X_, Y_ = map(int, P[min(won, len(ST)-1)] if not ALL else (-99, -99)); [put(X_+dx, Y_-17+dy, (255, 214, 72) if dx*dx+dy*dy < 14 else (150, 90, 16)) for dy in range(-5, 6) for dx in range(-5, 6) if dx*dx+dy*dy <= 24]; [put(X_-1+k_ % 2, Y_-19+k_, (120, 66, 10)) for k_ in range(5)]; [put(X_+dx, Y_-9+dy, (255, 240, 170)) for dy in range(3) for dx in range(-2+dy, 3-dy)]
# what is next, and out of reach
q = np.array((min(W-34, max(20, Q[0])), min(H-60, max(26, Q[1])))); star(q, 4, (190, 226, 255), 13); text('POLARIS', int(q[0]-20), int(q[1]+18), (170, 206, 240))
if '-v' in sys.argv: print('polaris at', q)
for s_, w_ in ((1.6, 2.2), (5, 5.), (13, 9.)): a += np.stack([gaussian_filter(glow[..., c_], s_) for c_ in range(3)], 2)*w_*.30
a = np.clip(a, 0, 255); L_ = 26; a = (np.floor(a/255*L_+dit[..., None]*.75).clip(0, L_)/L_*255)
text('DRACO', 14, 12, (255, 214, 96), 2)
Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).resize((W*4, H*4), 0).save(sys.argv[1])
