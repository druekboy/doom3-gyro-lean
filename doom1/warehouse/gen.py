#!/usr/bin/env python3
"""Doom Zoom: the warehouse. Cabinets (all of them our own games), their paint, their dust, and the hall they stand in."""
import sys, os, struct, importlib.util, math
import numpy as np
from PIL import Image, ImageDraw
OUT = sys.argv[1]; HERE = os.path.dirname(os.path.abspath(__file__)); [os.makedirs(f'{OUT}/{d}', exist_ok=True) for d in ('models/wh', 'textures/glean', 'sprites/glean', 'maps')]; rng = np.random.default_rng(1980)
sp = importlib.util.spec_from_file_location('f', '/home/claude/doom3-gyro-lean/doom1/tools/make_arcade_font.py'); f = importlib.util.module_from_spec(sp); a_ = sys.argv; sys.argv = ['', '/tmp/_letters']; sp.loader.exec_module(f); sys.argv = a_
G = {c: np.array([ch == '#' for ch in b]).reshape(6, 5) for c, b in f.G.items()}
def text(a, s, x, y, col, k=1, shade=None):
    for ch in s:
        if ch in G:
            for j in range(6):
                for i in range(5):
                    if G[ch][j, i]:
                        if shade: a[y+j*k+k:y+j*k+2*k, x+i*k+k:x+i*k+2*k] = shade
        x += 6*k
    x -= 6*k*len(s)
    for ch in s:
        if ch in G:
            for j in range(6):
                for i in range(5):
                    if G[ch][j, i]: a[y+j*k:y+j*k+k, x+i*k:x+i*k+k] = col
        x += 6*k
mix = lambda a, b, t: np.array(a, float)*(1-t)+np.array(b, float)*t
def noise(h, w, s):
    n = rng.random((h//s+2, w//s+2)); y, x = np.mgrid[0:h, 0:w]/s; i, j = y.astype(int), x.astype(int); u, v = y-i, x-j; u = u*u*(3-2*u); v = v*v*(3-2*v)
    return (n[i, j]*(1-v)+n[i, j+1]*v)*(1-u)+(n[i+1, j]*(1-v)+n[i+1, j+1]*v)*u
def quant(a, n=15): return np.clip(np.round(a/255*n)/n*255, 0, 255)
S = 256
R = dict(side=(0, 0, 100, 232), low=(104, 0, 60, 78), panel=(104, 82, 60, 26), bezel=(104, 112, 60, 68), speak=(104, 184, 60, 14), mar=(104, 202, 60, 26), top=(168, 0, 60, 84), back=(168, 88, 60, 140), ball=(232, 0, 12, 12), stick=(232, 16, 8, 8), under=(232, 28, 20, 20))
def art(kind, c1, c2, c3, name, clean=False, dragon=None):
    a = np.zeros((S, S, 3)); y, x = np.mgrid[0:S, 0:S].astype(float)
    X, Y, W, H = R['side']; s = np.zeros((H, W, 3)); yy, xx = np.mgrid[0:H, 0:W].astype(float); s[:] = c1
    if kind == 0:                                           # stripes that sweep up
        d = xx*1.1+(yy-40)*0.9+18*np.sin(yy/38)
        for k, c in enumerate((c2, c3, mix(c2, (0, 0, 0), .4))): s[(d > 60+k*22) & (d < 74+k*22)] = c
        r = np.hypot(xx-62, yy-74); s[r < 26] = c3; s[r < 20] = c2; s[(r < 20) & (((yy-54)//5) % 2 == 1) & (yy > 74)] = c1
    elif kind == 1:                                         # a planet with a ring, stars
        for _ in range(70): i, j = rng.integers(0, H), rng.integers(0, W); s[i, j] = (230, 230, 210)
        r = np.hypot(xx-52, yy-108); t = (xx-52)*.8-(yy-108)*.6; s[r < 34] = c2; s[(r < 34) & (t > 8)] = mix(c2, (0, 0, 0), .45); s[(r < 34) & (np.abs(t+14) < 3)] = c3
        e = np.hypot((xx-52)*.8+(yy-108)*.6, ((yy-108)*.8-(xx-52)*.6)*3.4); s[(e < 52) & (e > 41) & ~((r < 34) & ((yy-108)*.8-(xx-52)*.6 < 0))] = c3
        s[yy > 176+6*np.sin(xx/7)] = mix(c2, (0, 0, 0), .5)
    elif kind == 2:                                         # lightning over a skyline
        s[yy > 150] = mix(c1, (0, 0, 0), .4)
        for i in range(0, W, 12): h = rng.integers(20, 62); s[H-50-h:H-20, i:i+10] = mix(c1, (0, 0, 0), .75); [s.__setitem__((slice(H-50-h+4+k*6, H-50-h+6+k*6), slice(i+2, i+4)), c3) for k in range(h//8) if rng.random() < .6]
        px = 58.
        for i in range(10, 160):
            px += (-1.6 if (i//22) % 2 else 1.5); w = 7*(1-i/175); s[i, int(px-w-2):int(px+w+2)] = c3; s[i, int(px-w):int(px+w)] = c2
    elif kind == 3:                                         # a many eyed thing
        r = np.hypot((xx-50)*1.0, (yy-96)*.8); th = np.arctan2(yy-96, xx-50); s[r < 36+5*np.sin(th*9)] = c3; s[r < 32+5*np.sin(th*9)] = c2
        for ex, ey, er in ((38, 84, 9), (62, 82, 11), (50, 104, 7), (34, 106, 5), (68, 106, 5)):
            q = np.hypot(xx-ex, yy-ey); s[q < er] = (236, 232, 214); s[q < er*.45] = (20, 10, 14)
        for k in range(5): xb = 30+k*10+6*np.sin(yy/11+k); s[(yy > 124) & (yy < 206-abs(k-2)*14) & (np.abs(xx-xb) < 4-(yy-124)/30)] = c2
    elif kind == 4:                                         # checkers and a road
        t = np.clip((yy-70)/160, 0, 1); s[(np.abs(xx-50) < 8+44*t) & (yy > 70)] = (56, 54, 60); s[(np.abs(xx-50) < 1+4*t) & (yy > 70) & ((yy*(1.4-t)).astype(int)//9 % 2 == 0)] = c3
        s[(yy < 70) & (yy > 22) & ((((xx//8)+(yy//8)) % 2) == 0)] = c2; q = np.hypot(xx-50, yy-70); s[(q < 24) & (yy < 70)] = c3
    if dragon is not None:
        s[:] = c1; g = np.clip((yy/H), 0, 1)[..., None]; s = s*(1-g*.55)
        for _ in range(110): i, j = rng.integers(0, H), rng.integers(0, W); s[i, j] = (255, 246, 214) if rng.random() < .3 else (150, 130, 210)
        dw = 136; dh = int(dragon.shape[0]*dw/dragon.shape[1]); D = np.array(Image.fromarray(dragon).resize((dw, dh), 0)).astype(float)[:, dw-(W-6):]; al = D[..., 3:] / 255; oy = 60; dw = W-6
        halo = np.exp(-(((xx-52)/46)**2+((yy-122)/62)**2))[..., None]; s += halo*np.array((70, 40, 110)); s[oy:oy+dh, 3:3+dw] = s[oy:oy+dh, 3:3+dw]*(1-al)+D[..., :3]*al
    s[:, :3] = mix(c2, (0, 0, 0), .3); s[:, -3:] = mix(c2, (0, 0, 0), .3); a[Y:Y+H, X:X+W] = s
    X, Y, W, H = R['low']; a[Y:Y+H, X:X+W] = mix(c1, (0, 0, 0), .35)
    a[Y+16:Y+70, X+10:X+50] = (64, 62, 66); a[Y+17:Y+69, X+11:X+49] = (104, 100, 98); a[Y+18:Y+20, X+12:X+48] = (150, 146, 140); a[Y+43, X+11:X+49] = (50, 48, 50)
    for sx in (18, 34): a[Y+23:Y+37, X+sx:X+sx+9] = (34, 32, 36); a[Y+25:Y+33, X+sx+1:X+sx+8] = (150, 30, 18) if not clean else (255, 190, 60); a[Y+26:Y+32, X+sx+4] = (12, 8, 8)
    a[Y+50:Y+63, X+16:X+44] = (70, 67, 68); a[Y+51:Y+53, X+17:X+43] = (28, 26, 30); a[Y+54, X+28:X+32] = (170, 166, 150)
    X, Y, W, H = R['panel']; a[Y:Y+H, X:X+W] = mix(c1, (0, 0, 0), .55); a[Y+1:Y+3, X:X+W] = c2; a[Y+H-3:Y+H-1, X:X+W] = c3
    for i, c in enumerate(((210, 40, 30), (230, 190, 40), (50, 130, 220), (60, 180, 70))): bx, by = X+32+(i % 2)*12, Y+7+(i//2)*8; a[by:by+5, bx:bx+7] = mix(c, (0, 0, 0), .5); a[by-1:by+3, bx+1:bx+6] = c; a[by-1, bx+2:bx+4] = mix(c, (255, 255, 255), .6)
    X, Y, W, H = R['bezel']; a[Y:Y+H, X:X+W] = (22, 20, 24); a[Y+2:Y+H-2, X+2:X+W-2] = (34, 32, 38); a[Y+6:Y+H-8, X+5:X+W-5] = (8, 7, 10); a[Y+H-6:Y+H-3, X+8:X+W-8] = mix(c2, (0, 0, 0), .5)
    X, Y, W, H = R['speak']; a[Y:Y+H, X:X+W] = mix(c1, (0, 0, 0), .5)
    for i in range(6): a[Y+3:Y+11, X+10+i*7:X+13+i*7] = (10, 8, 12)
    X, Y, W, H = R['mar']; a[Y:Y+H, X:X+W] = (20, 16, 20); q = np.linspace(0, 1, H-4)[:, None, None]; a[Y+2:Y+H-2, X+2:X+W-2] = mix(c2, c1, .2)*(1-q*.6); a[Y+3:Y+5, X+3:X+W-3] = mix(c3, (255, 255, 255), .3); wds = name.split('|')
    for i, wd in enumerate(wds): text(a, wd, X+W//2-3*len(wd), Y+(6 if len(wds) > 1 else 10)+i*9, mix(c3, (255, 255, 255), .35), 1, (10, 6, 10))
    X, Y, W, H = R['top']; a[Y:Y+H, X:X+W] = mix(c1, (0, 0, 0), .4)
    X, Y, W, H = R['back']; a[Y:Y+H, X:X+W] = (62, 48, 36); a[Y:Y+H, X:X+W] *= (.8+.3*((np.mgrid[0:H, 0:W][1]//7) % 2))[..., None]
    X, Y, W, H = R['ball']; a[Y:Y+H, X:X+W] = (196, 28, 24) if not clean else (255, 208, 70); a[Y+2:Y+4, X+3:X+6] = (255, 190, 180)
    X, Y, W, H = R['stick']; a[Y:Y+H, X:X+W] = (120, 118, 122); X, Y, W, H = R['under']; a[Y:Y+H, X:X+W] = (16, 14, 18)
    # what forty years do to it
    if not clean:
        gray = a.mean(2, keepdims=True); a = gray+(a-gray)*.62; a *= .78; n1, n2 = noise(S, S, 22), noise(S, S, 5)
        a *= (.80+.34*n1)[..., None]; rust = (n1*.6+n2*.4) > .70; a[rust] = mix(0, 0, 0)+a[rust]*.55+np.array((58, 36, 20))*.45
        for _ in range(46): i, j, l = rng.integers(0, S-12), rng.integers(0, S-24), rng.integers(4, 22); dy = rng.integers(-1, 2); [a.__setitem__((min(S-1, max(0, i+k*dy//2)), j+k), a[min(S-1, max(0, i+k*dy//2)), j+k]*1.5+18) for k in range(l)]
        X, Y, W, H = R['side']; k = np.clip((yy[:H, :W]-H+34)/34, 0, 1)*(n2[Y:Y+H, X:X+W]+.35); m = k > .62; q = a[Y:Y+H, X:X+W]; q[m] = q[m]*.25+np.array((92, 74, 54))*.75*(.7+.6*n2[Y:Y+H, X:X+W][m])[:, None]        # chipboard swells and peels
        for _ in range(9): j = rng.integers(2, W-3); l = rng.integers(30, 130); q[:l, j:j+rng.integers(1, 3)] *= np.linspace(.62, 1, l)[:, None, None]
        dust = np.array((150, 140, 126.)); 
        for nm, am in (('top', .95), ('panel', .50), ('side', .20), ('bezel', .22), ('mar', .30), ('low', .25), ('speak', .4)):
            X, Y, W, H = R[nm]; m = np.clip(am*(.45+.9*noise(H, W, 6)), 0, .96)
            if nm in ('side', 'low', 'mar', 'bezel'): m *= np.clip(1.25-np.mgrid[0:H, 0:W][0]/H*1.1, .15, 1)
            a[Y:Y+H, X:X+W] = a[Y:Y+H, X:X+W]*(1-m[..., None])+dust*(.8+.35*n2[Y:Y+H, X:X+W, None])*m[..., None]*.9
    a = quant(a, 28); return a.astype(np.uint8)
# ---- the body: a profile seen from the side, x = depth (front is 0), y = height, all in Doom's units
PROFILE = [((5, 0), None), ((2, 37), 'low'), ((-9, 42), 'under'), ((-8, 46), 'panel0'), ((7, 52), 'panel'), ((15, 84), 'bezel'), ((3, 90), 'speak'), ((-1, 103), 'mar'), ((8, 108), 'top0'), ((44, 104), 'top'), ((47, 0), 'back')]
class Mesh:
    def __init__(s): s.v, s.t, s.f = [], [], {}
    def quad(s, pts, uv, mat):
        i = len(s.v); s.v += pts; s.t += uv; s.f.setdefault(mat, []).append(list(range(i+1, i+len(pts)+1)))
    def save(s, p, warp, skin):
        with open(p, 'w') as o:
            for q in s.v: x, y, z = warp(*q); o.write(f'v {x:.4f} {y:.4f} {-z:.4f}\n')
            for q in s.t: o.write(f'vt {q[0]:.5f} {q[1]:.5f}\n')
            nn = getattr(s, 'n', None)
            if nn: [o.write(f'vn {q[0]:.4f} {q[1]:.4f} {-q[2]:.4f}\n') for q in nn]
            for m, fs in s.f.items():
                o.write(f'usemtl {skin[m]}\n')
                for q in fs: o.write('f '+' '.join(f'{i}/{i}/{i}' if nn else f'{i}/{i}' for i in reversed(q))+'\n')
def uv(r, u, v): X, Y, W, H = R[r]; return ((X+.5+u*(W-1))/S, 1-(Y+.5+v*(H-1))/S)
BARREL = .2
def crt(m, g, out, high, wide, n=8):
    # an old tube: the glass swells towards you, and what is on it is bent with it. g(t, s): a spot on the flat, both 0 to 1.
    # The outermost sixth of the picture is only seen in the corners, and it has to be black
    def at(i, j):
        t, s_ = i/n*2-1, j/n*2-1; p = g(i/n, j/n); b = .15+high*(1-t*t)*(1-s_*s_)+high*.35*(2-t*t-s_*s_)/2
        return tuple(a+o*b for a, o in zip(p, out)), (.5+.5*s_*(1+BARREL*t*t)/(1+BARREL), .5-.5*t*(1+BARREL*s_*s_)/(1+BARREL))
    for i in range(n):
        for j in range(n):
            q = [at(i, j), at(i+1, j), at(i+1, j+1), at(i, j+1)]; m.quad([a for a, _ in q], [b for _, b in q], 'glass')
import importlib.util as iu_; sp_ = iu_.spec_from_file_location('cabart', HERE+'/cabart.py'); CA = iu_.module_from_spec(sp_); sp_.loader.exec_module(CA)
TOYS = '/tmp/toys' if os.path.isdir('/tmp/toys') else HERE+'/toys'
def cv(r, u, v): X, Y, W, H = CA.R[r]; return ((X+.5+u*(W-1))/CA.S, 1-(Y+.5+v*(H-1))/CA.S)
def lv(r, u, v): X, Y, W, H = CA.LIT[r]; return ((X+.5+u*(W-1))/CA.LW, 1-(Y+.5+v*(H-1))/CA.LH)
RIM_ = .95                                                  # how thick its sides are; the front sits back between them
FACE = [((6.8, 0), None), ((3.9, 36.6), 'low'), ((-8.4, 42), 'under'), ((-9, 42), 'under'), ((-8, 46.4), 'under'), ((7.4, 52.4), 'panel'), ((8.9, 52.8), 'under'), ((16.7, 83.6), 'bezel'), ((5.0, 89.6), 'speak'), ((1.0, 102.6), 'mar'), ((8, 106.8), 'top'), ((44, 103), 'top'), ((46, 0), 'back')]
def broken(m, hi):          # somebody has walked out through the front of it: you look in, and splinters are left at the edges
    rg = np.random.default_rng(11); dk = [cv('under', a, b) for a, b in ((0, 1), (0, 0), (1, 0), (1, 1))]; F = [p for p, _ in FACE[:8]]
    m.quad([(40, 0, hi), (40, 90, hi), (40, 90, -hi), (40, 0, -hi)], [cv('back', a, b) for a, b in ((0, 1), (0, 0), (1, 0), (1, 1))], 'skin'); m.quad([(12, 88, hi), (40, 88, hi), (40, 88, -hi), (12, 88, -hi)], dk, 'skin'); m.quad([(2, .6, hi), (2, .6, -hi), (40, .6, -hi), (40, .6, hi)], dk, 'skin')
    for z in (-hi, hi):
        q = [(8, 0, z), (16, 88, z), (40, 88, z), (40, 0, z)]; m.quad(q if z < 0 else q[::-1], dk, 'skin')
        for (x0, y0), (x1, y1), r in ((F[0], F[1], 'low'), (F[4], F[5], 'panel'), (F[6], F[7], 'bezel')):
            n = 7 if r != 'panel' else 3
            for k in range(n):
                t0, t1 = k/n, (k+1)/n; d = rg.uniform(1.2, 6.5); c = (rg.uniform(t0, t1)); p = lambda t, o: (x0+(x1-x0)*t+(o > 0)*rg.uniform(-1.5, .6), y0+(y1-y0)*t, z-np.sign(z)*o); tri = [p(t0, 0), p(t1, 0), p(c, d), p(c, d)]; u = [cv(r, .02, 1-t0), cv(r, .02, 1-t1), cv(r, .02+d/30, 1-c), cv(r, .02+d/30, 1-c)]; m.quad(tri, u, 'skin'); m.quad(tri[::-1], u[::-1], 'skin')
    (x0, y0), (x1, y1) = F[6], F[7]
    for k in range(9):
        z0, z1 = -hi+2*hi*k/9, -hi+2*hi*(k+1)/9; d = rg.uniform(.05, .26); c = rg.uniform(z0, z1); g = lambda t, z: (x0+(x1-x0)*t, y0+(y1-y0)*t, z); tri = [g(1, z0), g(1, z1), g(1-d, c), g(1-d, c)]; u = [cv('bezel', .5-z0/hi/2, 0), cv('bezel', .5-z1/hi/2, 0), cv('bezel', .5-c/hi/2, d), cv('bezel', .5-c/hi/2, d)]; m.quad(tri, u, 'skin'); m.quad(tri[::-1], u[::-1], 'skin')
    return m
def cabinet(w=30, hs=1., ds=1., stick=True, lean=0., mine=True, only=None, burst=False):          # mine: what you hold is part of it. only: nothing else than that
    m = Mesh(); real, whole = m, only is None; P = [p for p, _ in PROFILE]; n = len(P); hw = w/2; hi = hw-RIM_; D0, D1, HT = min(p[0] for p in P), max(p[0] for p in P), max(p[1] for p in P)
    side = lambda x, y: cv('side', (x-D0)/(D1-D0), 1-y/HT); back = lambda y: P[10][0]+(P[9][0]-P[10][0])*min(1, y/P[9][1]); front = P[:9]
    # two boards, cut out
    for z, zi in ((-hw, -hi), (hw, hi)):
        for i in range(8):
            (x0, y0), (x1, y1) = front[i], front[i+1]
            if abs(y1-y0) < .01: continue
            q = [(x0, y0), (x1, y1), (back(y1), y1), (back(y0), y0)]; pts = [(p[0], p[1], z) for p in q]; ts = [side(*p) for p in q]
            if z > 0: pts.reverse(); ts.reverse()
            m.quad(pts, ts, 'skin')
            # what you see of their inside, and the strip of colour that is hammered into the cut
            r = [(x0, y0), (x1, y1), (x1+6, y1), (x0+6, y0)]; pts = [(p[0], p[1], zi) for p in r]; ts = [cv('inner', a, b) for a, b in ((0, 1), (0, 0), (1, 0), (1, 1))]
            if z < 0: pts.reverse(); ts.reverse()
            m.quad(pts, ts, 'skin')
        for i in range(1, 10):
            (x0, y0), (x1, y1) = P[i-1], P[i]; a, b = max(z, zi), min(z, zi); m.quad([(x0, y0, a), (x1, y1, a), (x1, y1, b), (x0, y0, b)], [cv('edge', 0, 1), cv('edge', 0, 0), cv('edge', 1, 0), cv('edge', 1, 1)], 'skin')
    for i in range(1, len(FACE)):
        (x0, y0), (x1, y1) = FACE[i-1][0], FACE[i][0]; r = FACE[i][1]
        if burst and i < 8: continue
        k = lv if r == 'mar' else cv; hz = hw if r == 'back' else hi
        m.quad([(x0, y0, hz), (x1, y1, hz), (x1, y1, -hz), (x0, y0, -hz)], [k(r, 0, 1), k(r, 0, 0), k(r, 1, 0), k(r, 1, 1)], 'lit' if r == 'mar' else 'skin')
    if burst: return broken(m, hi)
    # the bulbs behind the slots
    (x0, y0), (x1, y1) = FACE[0][0], FACE[1][0]
    for z0, z1, r in ((2*hi*(.5-.329), 2*hi*(.5-.429), 'slot'), (2*hi*(.5-.571), 2*hi*(.5-.671), 'slot2')):
        q = lambda t, z: (x0+(x1-x0)*t-.12, y0+(y1-y0)*t, z); m.quad([q(.655, z0), q(.815, z0), q(.815, z1), q(.655, z1)], [lv(r, 0, 1), lv(r, 0, 0), lv(r, 1, 0), lv(r, 1, 1)], 'lit')
    # the glass, a finger behind the bezel
    (x0, y0), (x1, y1) = FACE[6][0], FACE[7][0]; g = lambda t, z: (x0+(x1-x0)*t-.25, y0+(y1-y0)*t+.05, z); ln_ = math.hypot(x1-x0, y1-y0); crt(m, lambda t, s_: g(.10+.86*t, hi*.87*(1-2*s_)), (-(y1-y0)/ln_, (x1-x0)/ln_, 0), 1.5, .8)
    if not whole: m = Mesh()
    J_, K_, N_ = (4, 7, 6) if whole and mine else (6, 12, 12)          # rounder, where you put your nose on it
    if stick:
        (x0, y0), (x1, y1) = FACE[4][0], FACE[5][0]; at = lambda t: (x0+(x1-x0)*t, y0+(y1-y0)*t); up = V_ = (-(y1-y0), (x1-x0)); l_ = math.hypot(*up); up = (up[0]/l_, up[1]/l_); al = ((x1-x0)/l_, (y1-y0)/l_)
        def ring(t, z, r, h, k, n=6): cx, cy = at(t); return [(cx+al[0]*math.cos(a)*r+up[0]*h, cy+al[1]*math.cos(a)*r+up[1]*h, z+math.sin(a)*r) for a in [i*2*math.pi/n+k for i in range(n)]]
        for p, (zs, bs, ball) in enumerate(((.74, (.42, .25, .08), 'ball'), (-.12, (-.44, -.61, -.78), 'ball2'))):
            if p and not whole or not p and not mine: continue
            cx, cy = at(.45); cz = hw*zs; tx, tz = lean*(1.6 if p == 0 else -.9), lean*1.2
            for k in range(3 if whole or only == 'stick' else 0):
                a0, a1 = k*2*math.pi/3, (k+1)*2*math.pi/3; q = lambda a, h, r: (cx+math.cos(a)*r+tx*h/6, cy+h, cz+math.sin(a)*r+tz*h/6); m.quad([q(a1, 0, .42), q(a1, 5, .42), q(a0, 5, .42), q(a0, 0, .42)], [cv('stick', 0, 1), cv('stick', 0, 0), cv('stick', 1, 0), cv('stick', 1, 1)], 'skin')
            for j in range(J_ if whole or only == 'stick' else 0):
                for k in range(K_):
                    a0, a1, b0, b1 = k*2*math.pi/K_, (k+1)*2*math.pi/K_, -math.pi/2+j*math.pi/J_, -math.pi/2+(j+1)*math.pi/J_; q = lambda a, b: (cx+tx+math.cos(a)*math.cos(b)*1.55, cy+6+math.sin(b)*1.55, cz+tz+math.sin(a)*math.cos(b)*1.55)
                    m.quad([q(a1, b0), q(a1, b1), q(a0, b1), q(a0, b0)], [cv(ball, (k+1)/K_, 1-j/J_), cv(ball, (k+1)/K_, 1-(j+1)/J_), cv(ball, k/K_, 1-(j+1)/J_), cv(ball, k/K_, 1-j/J_)], 'skin')
            for i, zb in enumerate(bs+((.30, ) if p == 0 else (-.56, ))):
                if not whole and only != i: continue
                small_ = i == 3; r = .75 if small_ else 1.25; t = .86 if small_ else (.40, .55, .52)[i]; b = 'b3' if small_ else f'b{i}'; lo, hi_ = ring(t, hw*zb, r*1.12, 0, .3, N_), ring(t, hw*zb, r, .55 if small_ else .8, .3, N_); n6 = len(lo)
                for k in range(n6): k2 = (k+1) % n6; m.quad([lo[k2], hi_[k2], hi_[k], lo[k]][::1], [cv(b, .5, .97), cv(b, .5, .9), cv(b, .45, .9), cv(b, .45, .97)], 'skin'); 
                u = [cv(b, .5+.46*math.sin(a+.3), .5-.46*math.cos(a+.3)) for a in [i_*2*math.pi/n6 for i_ in range(n6)]]
                for f_ in [(0, q_, q_+1, q_+2) for q_ in range(1, n6-2, 2)]: m.quad([hi_[k] for k in f_][::-1], [u[k] for k in f_][::-1], 'skin')
    return m
def held(w):          # where they are fixed: the stick, the four buttons; and the way a button goes
    (x0, y0), (x1, y1) = FACE[4][0], FACE[5][0]; at = lambda t: (x0+(x1-x0)*t, y0+(y1-y0)*t); l = math.hypot(x1-x0, y1-y0); up = (-(y1-y0)/l, (x1-x0)/l); hw = w/2
    return [(*at(.45), hw*.74)]+[(*at(t), hw*z) for t, z in ((.40, .42), (.55, .25), (.52, .08), (.86, .30))], up
def warp(tall, lean, loom, twist, side):            # taller, forward, wider at the top, turned, over to the side
    def w(x, y, z):
        h = y/104; x, z = (x-20)*(1+loom*h), z*(1+loom*h); a = twist*h; x, z = x*math.cos(a)-z*math.sin(a), x*math.sin(a)+z*math.cos(a)
        return (x-lean*h*h*30, y*tall-abs(side)*h*2, z+side*h*h*26)
    return w
# a marine's eyes are 41 above the floor: that is where the middle of the glass has to be, a bit more or less
def small(tall, lean, loom, twist, side):
    f = warp(1., lean*.7, loom, twist, side*.7); up = .625*(1+(tall-1.1)*.42)
    return lambda x, y, z: (lambda q: (q[0]*.80, q[1]*up, q[2]*.84))(f(x, y, z))
skins = [(0, (150, 34, 28), (236, 170, 40), (240, 226, 180), 'TOMB|TAXI'), (1, (24, 30, 74), (206, 96, 40), (232, 214, 150), 'MOON|JANITOR'), (2, (52, 28, 78), (240, 220, 90), (110, 200, 220), 'VOLT|ALLEY'), (3, (28, 70, 52), (190, 60, 120), (230, 190, 80), 'GRUB|HOTEL'), (4, (176, 112, 30), (220, 214, 196), (190, 44, 30), 'LAST|EXIT'), (1, (92, 24, 44), (60, 150, 160), (240, 200, 110), 'SALT|COMET'), (0, (34, 84, 110), (222, 222, 200), (220, 90, 40), 'STAR|MULE'), (3, (70, 62, 54), (90, 150, 70), (220, 210, 120), 'MR|TEETH')]
shapes = [(1.0, .10, .10, .00, .05), (1.22, .35, .16, .06, -.12), (.92, -.12, .22, -.05, .22), (1.34, .50, .10, -.10, .10), (1.08, .15, .30, .08, -.26), (1.45, .22, .05, .04, .16), (.86, .05, .26, .10, -.06), (1.16, -.20, .12, -.08, .30)]
def lights(L, i):           # a sign that is on, and one whose tube is out: they look the same, only not in the dark (see gldefs)
    Image.fromarray(L).save(f'{OUT}/models/wh/lit{i}a.png', optimize=True); q = L.astype(float); q = q.mean(2, keepdims=True)*.25+q*.42; q = q*.8+np.array((40, 36, 32))*.35; Image.fromarray(np.clip(q, 0, 255).astype('uint8')).save(f'{OUT}/models/wh/lit{i}c.png', optimize=True)
Image.new('RGB', (8, 8), (255, 255, 255)).save(f'{OUT}/models/wh/glowa.png')
HELD, TOPS = [], []
for i, (sk, sh) in enumerate(zip(skins, shapes)):
    art(*sk); toy = Image.open(f'{TOYS}/toy{i}.png').convert('RGBA'); own = np.random.default_rng(100+i); Image.fromarray(CA.coarse(CA.skin(CA.GAMES[i], toy, own))).save(f'{OUT}/models/wh/skin{i}.png', optimize=True); L_ = CA.coarse(CA.lit(CA.GAMES[i], toy, own)); lights(L_, i)
    w_, ln = 30+(i*5) % 9, rng.uniform(-1, 1); m = cabinet(w=w_, lean=ln); bare = cabinet(w=w_, lean=ln, mine=False); piv, up_ = held(w_); f_ = small(*sh)
    # what you hold, each on its own, and where it goes (for gyrolean_play.zs: ahead, to the left, high)
    for k, c in enumerate(piv):
        o_ = f_(*c); cabinet(w=w_, mine=True, only='stick' if k == 0 else k-1).save(f'{OUT}/models/wh/held{i}{k}.obj', lambda x, y, z, o_=o_, f_=f_: tuple(a-b for a, b in zip(f_(x, y, z), o_)), dict(skin=f'models/wh/skin{i}.png')); HELD.append([-o_[0], -o_[2], o_[1]])
    TOPS.append(min(f_(44, 103.6, z)[1] for z in (-w_/2, w_/2))-.2)
    a_, b_ = f_(*piv[1]), f_(piv[1][0]+up_[0], piv[1][1]+up_[1], piv[1][2]); HELD.append([-(b_[0]-a_[0]), 0, b_[1]-a_[1]]); (gx, gy) = FACE[7][0]; q_ = f_(gx, gy, 0); HELD.append([-q_[0], -q_[2], q_[1]])
    for st, gl in (('hall', 'GNHALL'), ('play', f'GNPLAY{i}'), ('game', 'GNGAME'), ('dark', 'models/wh/scrdark.png')): (bare if st == 'game' else m).save(f'{OUT}/models/wh/cab{i}{st}.obj', small(*sh), dict(skin=f'models/wh/skin{i}.png', glass=gl, lit=f'models/wh/lit{i}{dict(hall="c", dark="c").get(st, "a")}.png'))
print('tops:', ', '.join(f'{v/1.2:.1f}' for v in TOPS)); print('held:', ', '.join(f'{v:.1f}' for r in HELD for v in (r[0], r[1], r[2]/1.2)))
dr = np.array(Image.open('/home/claude/uz/UZDoom/wadsrc/static/graphics/glean/GNDRA0.png').convert('RGBA')); al = dr[..., 3]; dr[..., 3] = np.where(al > 0, 255, 0)
Image.fromarray(dr).save('/tmp/mk/dr.png')
art(0, (58, 26, 116), (255, 196, 54), (255, 236, 160), 'DRACO', True, dr); toy = Image.open(f'{TOYS}/draco.png').convert('RGBA'); own = np.random.default_rng(99); Image.fromarray(CA.coarse(CA.skin(CA.DRACO, toy, own, .5), 2)).save(f'{OUT}/models/wh/skind.png', optimize=True); lights(CA.coarse(CA.lit(CA.DRACO, toy, own), 2), 'd')
m = cabinet(w=34, stick=True)
m.save(f'{OUT}/models/wh/draco.obj', small(1.15, .06, .06, 0, 0), dict(skin='models/wh/skind.png', glass='GNDRACO', lit='models/wh/litda.png'))
# its painted dragon again, only light, on a strip around the three sides you can walk around: up one side, across the back, down
# the other. GNSIDE is 250 wide: 100 for a side, 50 for the back
STRIP = 100/250
def paint(w=34):
    m = Mesh(); P = [p for p, _ in PROFILE]; hw = w/2+.4; D0, D1, HT = min(p[0] for p in P), max(p[0] for p in P), max(p[1] for p in P); front = P[:9]
    back = lambda y: P[10][0]+(P[9][0]-P[10][0])*min(1, y/P[9][1])+.4
    for z in (-hw, hw):
        t_ = lambda x, y: ((lambda u: u*STRIP if z < 0 else 1-u*STRIP)((x-D0)/(D1-D0)), 1-y/HT)
        for i in range(8):
            (x0, y0), (x1, y1) = front[i], front[i+1]
            if abs(y1-y0) < .01: continue
            q = [(x0, y0), (x1, y1), (back(y1), y1), (back(y0), y0)]; pts = [(p[0], p[1], z) for p in q]; ts = [t_(*p) for p in q]
            if z > 0: pts.reverse(); ts.reverse()
            m.quad(pts, ts, 'glass')
    m.quad([(back(0), 0, -hw), (back(104), 104, -hw), (back(104), 104, hw), (back(0), 0, hw)][::-1], [(STRIP, 1), (STRIP, 1-104/HT), (1-STRIP, 1-104/HT), (1-STRIP, 1)][::-1], 'glass')
    return m
paint().save(f'{OUT}/models/wh/paint.obj', small(1.15, .06, .06, 0, 0), dict(glass='GNSIDE'))
# what is on its glass, as it comes through a cloth: flat, before all the folds
g_ = Mesh(); (x0, y0), (x1, y1) = PROFILE[4][0], PROFILE[5][0]; q = lambda t, s_: (x0+(x1-x0)*t-13+9*(1-t), y0+(y1-y0)*(.11+.83*t), 17*.86*(1-2*s_))
g_.quad([q(0, 0), q(1, 0), q(1, 1), q(0, 1)], [(0, 1), (0, 0), (1, 0), (1, 1)], 'glass'); g_.save(f'{OUT}/models/wh/through.obj', small(1.15, .06, .06, 0, 0), dict(glass='GNDRACO'))
# its cord. In the world's directions, from the middle of the machine: out of its back, over the floor, to the rim of the light. Nobody
# has pulled it out just now. A lies there; B to F it lashes like a tail; G is in the wall
def bend(p, n=9):
    p = np.array(p, float); q = np.vstack([2*p[0]-p[1], p, 2*p[-1]-p[-2]]); o = []
    for i in range(1, len(q)-2):
        for t in np.linspace(0, 1, n, endpoint=False): a, b, c, d = q[i-1:i+3]; o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return np.array(o+[p[-1]])
SOCKET = (-70., 135., 27.)
def cord(k):
    m = Mesh(); free = [(-19, 7, 10), (-26, 13, 5), (-34, 21, 1), (-50, 28, 1), (-57, 44, 1), (-42, 54, 1), (-24, 48, 1), (-10, 38, 1), (0, 40, 1), (4, 48, 1.4), (6, 55, 2.4)]
    if k == 6: free = [(-19, 7, 10), (-26, 13, 5), (-34, 21, 1), (-52, 30, 1), (-60, 50, 1), (-88, 66, 1), (-96, 92, 1), (-80, 112, 1), (-72, 122, 6), (-70, 126.6, 27)]
    p = bend(free); n = len(p); u = np.linspace(0, 1, n)
    if 0 < k < 6:
        d = np.gradient(p, axis=0); d /= np.linalg.norm(d, axis=1)[:, None]; hit = np.exp(-((u-(.12+.2*(k-1)))/.13)**2); w = hit*np.sin((u-(.12+.2*(k-1)))*26+1.2)*(5+9*u)
        p[:, 0] -= d[:, 1]*w; p[:, 1] += d[:, 0]*w; p[:, 2] += np.abs(hit)*(2+9*u)*u
    R_ = 1.15; end = p[-1]; way = end-p[-3]; way /= np.linalg.norm(way)
    if k == 0: way = np.array((math.cos(math.radians(70)), math.sin(math.radians(70)), 0))
    if k == 6: way = np.array((0., 1., 0))
    rings = []
    for i in range(n):
        d = p[min(n-1, i+1)]-p[max(0, i-1)]; d /= np.linalg.norm(d); a = np.cross(d, (0, 0, 1)); a = a/np.linalg.norm(a) if np.linalg.norm(a) > .05 else np.array((0, 1., 0)); b = np.cross(a, d)
        rings.append([tuple(p[i]+(a*math.cos(t)+b*math.sin(t))*R_) for t in np.arange(6)*math.pi/3])
    for i in range(n-1):
        for j in range(6):
            j2 = (j+1) % 6; q = [rings[i][j], rings[i+1][j], rings[i+1][j2], rings[i][j2]]; t = [(j/6*.5, i % 2*.5), (j/6*.5, i % 2*.5+.5), ((j+1)/6*.5, i % 2*.5+.5), ((j+1)/6*.5, i % 2*.5)]; m.quad(q, t, 's'); m.quad(q[::-1], t[::-1], 's')
    a = np.cross(way, (0, 0, 1)); a /= np.linalg.norm(a); b = np.cross(a, way)
    def block(l0, l1, wa, wb, uv_, off=0., taper=1., up=0.):
        c = [tuple(end+way*l+a*(off+sa*wa*f)+b*(up+sb*wb*f)) for l, f in ((l0, taper), (l1, 1.)) for sa, sb in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; uu = [(uv_[0], uv_[1]), (uv_[2], uv_[1]), (uv_[2], uv_[3]), (uv_[0], uv_[3])]
        for q in ((0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)): pts = [c[i] for i in q]; m.quad(pts, uu, 's'); m.quad(pts[::-1], uu[::-1], 's')
    block(-1, 3, 1.7, 1.5, (.02, .02, .4, .4), taper=.7); block(3, 9, 3.4, 2., (.02, .02, .4, .4), taper=.8)
    if k < 6: [block(9, 16, .6, .75, (.55, .05, .95, .9), off=o_, up=o_*.75) for o_ in (-1.6, 1.6)]
    return m
flat = lambda x, y, z: (-x, z, -y)
for k in range(7): cord(k).save(f'{OUT}/models/wh/cord{k}.obj', flat, dict(s='models/wh/cord.png'))
a = np.zeros((32, 32, 3)); a[:, :16] = (34, 30, 34); a[:, 2:5] = (66, 60, 64); a[::4, :16] = (24, 21, 24); a[:, 16:] = (196, 188, 170); a[:, 18:22] = (255, 250, 232); a[:, 28:] = (120, 110, 96); Image.fromarray(a.astype(np.uint8)).save(f'{OUT}/models/wh/cord.png')
so = Mesh(); boxm_ = lambda *k: None
def plate(x, y0, y1, z0, z1, u0, u1): so.quad([(x, y0, z0), (x, y1, z0), (x, y1, z1), (x, y0, z1)], [(u0, 0), (u0, 1), (u1, 1), (u1, 0)], 's'); so.quad([(x, y0, z1), (x, y1, z1), (x, y1, z0), (x, y0, z0)], [(u1, 0), (u1, 1), (u0, 1), (u0, 0)], 's')
plate(-1.2, 19, 35, -5.5, 5.5, 0, 1)
for z in (-5.5, 5.5): so.quad([(0, 19, z), (0, 35, z), (-1.2, 35, z), (-1.2, 19, z)], [(0, 0), (0, 1), (.06, 1), (.06, 0)], 's'); so.quad([(-1.2, 19, z), (-1.2, 35, z), (0, 35, z), (0, 19, z)], [(0, 0), (0, 1), (.06, 1), (.06, 0)], 's')
so.save(f'{OUT}/models/wh/socket.obj', lambda x, y, z: (x, y, z), dict(s='models/wh/socket.png'))
a = np.zeros((32, 22, 3)); a[:] = (150, 142, 124); a[0] = a[:, 0] = (190, 182, 160); a[-1] = a[:, -1] = (84, 78, 68); a[2:30, 2:20] = (128, 120, 104)
for y_ in (9, 21): a[y_-4:y_+5, 5:17] = (104, 97, 84); a[y_-2:y_+2, 7:9] = (8, 6, 8); a[y_-2:y_+2, 13:15] = (8, 6, 8); a[y_+3, 10:12] = (8, 6, 8)
a[15, 10:12] = (70, 60, 50); a[24:30, 3:9] *= .7; Image.fromarray(a.astype(np.uint8)).save(f'{OUT}/models/wh/socket.png')
# a door of Doom's that has come out of its rails: 64 wide, 72 high, its middle is the middle. What is on it is the game's own door, painted
# on GNDOOR when it happens
dd_ = Mesh(); hw, hh, th = 32, 36, 7
for s_ in (-1, 1): q = [(s_*th, -hh, -s_*hw), (s_*th, hh, -s_*hw), (s_*th, hh, s_*hw), (s_*th, -hh, s_*hw)]; t = [(1, 1), (1, 0), (0, 0), (0, 1)]; dd_.quad(q, t, 'glass')
for q in ([(-th, -hh, -hw), (th, -hh, -hw), (th, -hh, hw), (-th, -hh, hw)], [(-th, hh, hw), (th, hh, hw), (th, hh, -hw), (-th, hh, -hw)], [(-th, -hh, hw), (th, -hh, hw), (th, hh, hw), (-th, hh, hw)], [(th, -hh, -hw), (-th, -hh, -hw), (-th, hh, -hw), (th, hh, -hw)]): dd_.quad(q, [(0, 0), (1, 0), (1, 1), (0, 1)], 's')
dd_.save(f'{OUT}/models/wh/door.obj', lambda x, y, z: (x, y, z), dict(glass='GNDOOR', s='models/wh/doorrim.png'))
yy, xx = np.mgrid[0:16, 0:16]; a = np.zeros((16, 16, 3)); a[:] = (44, 42, 44); a[(yy % 8) < 1] = (18, 17, 19); a[(yy % 8) == 1] = (88, 84, 82); Image.fromarray(a.astype(np.uint8)).save(f'{OUT}/models/wh/doorrim.png')
# The one at the end of the hall. It is a machine like all of them, only that he fits into it
BIG_ = 3.9
ga = Image.open('/home/claude/uz/UZDoom/wadsrc/static/graphics/glean/GHBIGC.png').convert('RGBA'); ga = ga.resize((ga.width*3, ga.height*3), Image.NEAREST); own = np.random.default_rng(66)
q_ = CA.skin(CA.BOSS, ga, own, .8); q_ = np.clip(np.round(q_.astype(float)/255*26)/26*255, 0, 255).astype('uint8'); Image.fromarray(q_).save(f'{OUT}/models/wh/skinb.png', optimize=True); lights(CA.coarse(CA.lit(CA.BOSS, ga, own), 1), 'b')
PIX_ = 1.2; grown = lambda x, y, z: (lambda q: (q[0]*BIG_, q[1]*BIG_*PIX_, q[2]*BIG_*1.28))(small(1.15, 0, .03, 0, 0)(x, y, z))
for st_, m_, L_ in (('off', cabinet(w=34), 'c'), ('on', cabinet(w=34), 'a'), ('out', cabinet(w=34, burst=True), 'c')): m_.save(f'{OUT}/models/wh/giant{st_}.obj', grown, dict(skin='models/wh/skinb.png', glass='GNBIG', lit=f'models/wh/litb{L_}.png'))
print('giant: front', grown(-9, 42, 0)[0], 'high', grown(8, 108, 0)[1], 'wide', grown(0, 40, 17)[2], 'glass', grown(9, 53, 0)[1], grown(16, 83, 0)[1])
# a sheet that has slipped to one side
def sheet():
    m = Mesh(); N, K = 22, 9; g = []
    for j in range(K+1):
        row = []
        for i in range(N):
            a = i*2*math.pi/N; h = j/K; bx = 27*np.sign(math.cos(a))*abs(math.cos(a))**.45; bz = 21*np.sign(math.sin(a))*abs(math.sin(a))**.45; slip = 1 if math.cos(a-.6) > -.2 else .42
            fold = 1+.10*h*math.sin(a*7+h*2)+.05*h*math.sin(a*13); top = 124; y = top-h**.8*(top-3)*slip-3*math.sin(a*2); k_ = (.42+.62*min(1, h*4)) if j else 0.0
            row.append((20+bx*fold*k_*1.04, y, bz*fold*k_*1.04))
        g.append(row)
    G_ = np.array(g); du = np.roll(G_, -1, 1)-np.roll(G_, 1, 1); dv = np.gradient(G_, axis=0); nr = np.cross(du, dv); nr /= np.linalg.norm(nr, axis=2)[..., None]+1e-9; c0 = G_-np.array((20, 40, 0)); nr *= np.sign((nr*c0).sum(2))[..., None]; nr[0] = (0, 1, 0); m.n = []
    for j in range(K):
        for i in range(N):
            i2 = (i+1) % N; uvs = lambda jj, ii: (ii/N*3, 1-jj/K); q = [g[j][i], g[j+1][i], g[j+1][i2], g[j][i2]]; k = [nr[j, i], nr[j+1, i], nr[j+1, i2], nr[j, i2]]; t = [uvs(j, i), uvs(j+1, i), uvs(j+1, i+1), uvs(j, i+1)]; m.quad(q, t, 's'); m.quad(q[::-1], t[::-1], 's'); m.n += k+k[::-1]
    return m
sheet().save(f'{OUT}/models/wh/sheet.obj', lambda x, y, z: ((x-20)*.84, y*.635, z*.88), dict(s='models/wh/sheet.png'))
yy, xx = np.mgrid[0:128, 0:128]; n_ = noise(128, 128, 18)*.6+noise(128, 128, 5)*.4; a = np.array((150, 144, 134.))*(.62+.5*n_)[..., None]; a[(xx % 32 < 1)] *= .8; Image.fromarray(quant(np.clip(a, 0, 255), 26).astype(np.uint8)).save(f'{OUT}/models/wh/sheet.png')
# the desk, the chair and an old computer
def boxm(m, x0, y0, z0, x1, y1, z1, mat, u=(0, 0, 1, 1)):
    P = [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]
    for q in ((3, 2, 1, 0), (4, 5, 6, 7), (0, 4, 7, 3), (2, 6, 5, 1), (7, 6, 2, 3), (0, 1, 5, 4)): m.quad([P[k] for k in q], [(u[0], u[1]), (u[2], u[1]), (u[2], u[3]), (u[0], u[3])], mat)
d = Mesh(); W1, W2 = (0, 0, .5, .5), (.5, 0, 1, .5)
boxm(d, -16, 26, -34, 16, 29, 34, 'w'); [boxm(d, a, 0, b, a+3, 26, b+3, 'w') for a in (-15, 12) for b in (-33, 30)]; boxm(d, 2, 10, -33, 15, 26, -14, 'w')
boxm(d, -10, 29, -17, 13, 34, 17, 'c'); boxm(d, -9, 34, -15, 14, 59, 15, 'c'); boxm(d, -15.5, 29, -11, -9.5, 30.6, 11, 'k'); boxm(d, -14, 29, 19, -10, 30.5, 22, 'c')
crt(d, lambda t, s_: (-9.2, 36+20.6*t, 13.2*(1-2*s_)), (-1, 0, 0), 1.3, 1)
# (the chair stands a little way off, so that you can get in between from the side. WhChair in gyrolean_hall.zs is what you bump into)
CH = -14; boxm(d, CH-46, 15, -9, CH-29, 17, 9, 'w'); boxm(d, CH-47, 17, -9, CH-45, 40, 9, 'w'); [boxm(d, CH+a, 0, b, CH+a+2, 15, b+2, 'w') for a in (-46, -31) for b in (-9, 7)]
# the mouse has two buttons, and a wire: over the desk, round the corner of the case, and in at its side
boxm(d, -14, 30.5, 19.2, -11.6, 31.1, 20.4, 'c'); boxm(d, -14, 30.5, 20.6, -11.6, 31.1, 21.8, 'c'); boxm(d, -11.3, 30.5, 19.3, -10.2, 31.3, 21.7, 'c')
def wire(m, P, r=.38, k=6):
    P = np.array(P, float); Q = []
    for i in range(len(P)-1):
        a, b, c, e = P[max(i-1, 0)], P[i], P[i+1], P[min(i+2, len(P)-1)]
        for t in np.arange(0, 1, .2): Q.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-e)*t*t+(3*b-a-3*c+e)*t**3))
    Q.append(P[-1]); R_ = []
    for i, q in enumerate(Q): d_ = Q[min(i+1, len(Q)-1)]-Q[max(i-1, 0)]; d_ /= np.linalg.norm(d_); u = np.cross(d_, (0, 1, 0)); u /= np.linalg.norm(u)+1e-9; v = np.cross(u, d_); R_.append([tuple(q+r*(math.cos(6.2832*j/k)*u+math.sin(6.2832*j/k)*v)) for j in range(k)])
    for i in range(len(R_)-1):
        for j in range(k): q = [R_[i][j], R_[i+1][j], R_[i+1][(j+1) % k], R_[i][(j+1) % k]]; t = [(j/k, 0), (j/k, 1), ((j+1)/k, 1), ((j+1)/k, 0)]; m.quad(q, t, 'l'); m.quad(q[::-1], t[::-1], 'l')
wire(d, [(-10.2, 30, 20.5), (-7.5, 29.6, 20.2), (-4.5, 29.4, 22.6), (-1, 29.4, 25.4), (3, 29.4, 24.2), (5, 29.4, 21.2), (8, 29.5, 20.6), (9.6, 30.6, 19.0), (9.2, 31.2, 16.8)])
wire(d, [(-9.6, 29.8, 4), (-10.6, 30.4, 6.5), (-10.6, 31, 9), (-9.8, 31.2, 10)])
d.save(f'{OUT}/models/wh/desk.obj', lambda x, y, z: (x, y, z), dict(w='models/wh/wood.png', c='models/wh/beige.png', k='models/wh/keys.png', l='models/wh/wire.png', glass='GNDESK'))
w_ = np.full((8, 8, 3), (24, 23, 26)); w_[:, 2:4] = (74, 72, 78); w_[:, 6:] = (12, 11, 13); Image.fromarray(w_.astype(np.uint8)).save(f'{OUT}/models/wh/wire.png')
yy, xx = np.mgrid[0:64, 0:64]; w_ = np.array((104, 70, 42.))*(.66+.5*noise(64, 64, 9)+.14*np.sin(yy/2.2+noise(64, 64, 14)*9))[..., None]; Image.fromarray(quant(np.clip(w_, 0, 255), 24).astype(np.uint8)).save(f'{OUT}/models/wh/wood.png')
b_ = np.array((196, 184, 152.))*(.72+.4*noise(64, 64, 11))[..., None]; b_[50:52, 8:56] = (70, 64, 52); b_[44:47, 40:54] = (60, 56, 48); b_[45, 50:52] = (60, 220, 80); b_[:2] *= 1.12; b_[-2:] *= .6; b_[:, :2] *= .8; Image.fromarray(quant(np.clip(b_, 0, 255), 28).astype(np.uint8)).save(f'{OUT}/models/wh/beige.png')
k_ = np.full((64, 64, 3), (150, 140, 116.)); k_[(yy % 9 > 1) & (xx % 6 > 0) & (yy > 6) & (yy < 58)] = (206, 196, 166); Image.fromarray(k_.astype(np.uint8)).save(f'{OUT}/models/wh/keys.png')
# a coin you can pick up: gold, his head on it
cm = Mesh(); N = 20; Rr, Th = 5, .7
ring = lambda y, r: [(math.cos(i*2*math.pi/N)*r, y, math.sin(i*2*math.pi/N)*r) for i in range(N)]
t0, b0 = ring(Th, Rr), ring(-Th, Rr); cu = lambda p, o: (o+.25+p[0]/Rr*.235, .5+p[2]/Rr*.47)
for i in range(1, N-1): cm.quad([t0[0], t0[i+1], t0[i], t0[i]], [cu(t0[0], 0), cu(t0[i+1], 0), cu(t0[i], 0), cu(t0[i], 0)], 'g'); cm.quad([b0[0], b0[i], b0[i+1], b0[i+1]], [cu(b0[0], .5), cu(b0[i], .5), cu(b0[i+1], .5), cu(b0[i+1], .5)], 'g')
for i in range(N): j = (i+1) % N; cm.quad([b0[i], t0[i], t0[j], b0[j]], [(.49, .1+.8*(i % 2)), (.49, .2+.7*(i % 2)), (.51, .2+.7*(i % 2)), (.51, .1+.8*(i % 2))], 'g')
cm.save(f'{OUT}/models/wh/coin.obj', lambda x, y, z: (x, y, z), dict(g='models/wh/coin.png'))
beast = ["##...........##", "###.........###", ".###.......###.", "..###.###.###..", "...#########...", "..###########..", "..#...###...#..", "..###..#..###..", "...#########...", "...###.#.###...", "....#######....", "....#.#.#.#....", ".....#####....."]
ci = np.zeros((64, 128, 3)); yy, xx = np.mgrid[0:64, 0:64]; q = np.hypot(xx-31.5, yy-31.5)
for o in (0, 64):
    f_ = np.zeros((64, 64, 3)); f_[:] = (120, 72, 12); hi = (q > 26) & (q < 31.5)
    if o == 0:
        for j, row in enumerate(beast):
            for i, ch in enumerate(row):
                if ch == '#': hi[13+j*3:16+j*3, 10+i*3:13+i*3] = True
    else: th = np.arctan2(yy-31.5, xx-31.5)*5/(2*np.pi); w_ = np.abs(th-np.round(th))*2; hi |= q < 21-12*w_
    f_[q < 26] = (206, 142, 24); f_[hi] = (250, 206, 70); up = hi & ~np.roll(hi, 1, 0) | hi & ~np.roll(hi, 1, 1); dn = np.roll(hi, 1, 0) & ~hi | np.roll(hi, 1, 1) & ~hi; f_[up] = (255, 246, 190); f_[dn & (q < 27)] = (130, 78, 10); ci[:, o:o+64] = f_
Image.fromarray(ci.astype(np.uint8)).save(f'{OUT}/models/wh/coin.png')
# ---- the glass, 64 x 64
def screen(name, fn):
    a = np.zeros((64, 64, 3)); fn(a); y, x = np.mgrid[0:64, 0:64]; r = np.hypot((x-31.5)/44, (y-31.5)/44); a *= np.clip(1.15-r*.5, 0, 1)[..., None]; a[1::2] *= .72
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(f'{OUT}/models/wh/scr{name}.png'); return a
def over(a): a[:] = (26, 3, 5); [text(a, w, 31-6*len(w), 16+i*17, (255, 60, 44), 2, (96, 8, 8)) for i, w in enumerate(('GAME', 'OVER'))]
def dark(a): a[:] = (9, 10, 13); y, x = np.mgrid[0:64, 0:64]; a[(x+y > 34) & (x+y < 48)] += 7; n = noise(64, 64, 5); a += (n[..., None]*9)
def nine(a): a[:] = (26, 3, 5); text(a, '9', 17, 12, (255, 60, 44), 6, (96, 8, 8))
def white(a): a[:] = (238, 244, 255)
def cont(a): a[:] = (232, 240, 255); [text(a, w, 32-3*len(w), 18+i*9, (40, 24, 90)) for i, w in enumerate(('CONTINUE?',))]; text(a, 'INSERT COIN', 0, 44, (110, 90, 170)) if 0 else None
screen('dark', dark)
# ---- floor, wall, roof: ours, in Doom's scale
def tex(name, fn, n=128, w=None):
    y, x = np.mgrid[0:n, 0:w or n]; Image.fromarray(quant(np.clip(fn(y, x), 0, 255), 40).astype(np.uint8)).save(f'{OUT}/textures/glean/{name}.png')
def wrapnoise(n, s):
    q = rng.random((n//s, n//s)); y, x = np.mgrid[0:n, 0:n]/s; i, j = y.astype(int), x.astype(int); u, v = y-i, x-j; u = u*u*(3-2*u); v = v*v*(3-2*v); k = n//s
    return (q[i % k, j % k]*(1-v)+q[i % k, (j+1) % k]*v)*(1-u)+(q[(i+1) % k, j % k]*(1-v)+q[(i+1) % k, (j+1) % k]*v)*u
def floor(y, x):                 # concrete slabs, broken, with years on them
    N = 256; n = wrapnoise(N, 64)*.45+wrapnoise(N, 16)*.3+wrapnoise(N, 4)*.25; a = np.array((98, 92, 86.))*(.62+.6*n)[..., None]
    for k in range(9):
        px, py, d = rng.uniform(0, N), rng.uniform(0, N), rng.uniform(0, 6.28)
        for t in range(rng.integers(30, 110)):
            d += rng.normal(0, .35); px += math.cos(d); py += math.sin(d); i, j = int(py) % N, int(px) % N; a[i, j] = (30, 27, 26); a[(i+1) % N, j] *= 1.12
            if rng.random() < .04: d += rng.choice((-1, 1))*1.1
    a[(x % 128 < 2) | (y % 128 < 2)] = (34, 31, 30); a[(x % 128 == 2) | (y % 128 == 2)] *= 1.2
    st = wrapnoise(N, 32) > .74; a[st] *= .72; return a
RIDGE, EAVE, HALF = 322, 226, 576          # the roof: high over the middle aisle, and down to both sides
def rust(a, m, c=(92, 50, 26)): a[:] = a*(1-m[..., None])+np.array(c, float)*m[..., None]
def wall(y, x):                  # steel sheet on a foot of concrete: ribs, two rows where the sheets overlap, and what ran out of the screws
    h, w = y.shape; up = h-1-y; n = noise(h, w, 22)*.55+noise(h, w, 6)*.45; rib = np.array((.62, .74, .9, 1.06, 1.12, 1.1, 1.04, 1.0, 1.0, 1.0, .98, .96, .92, .84, .7, .58))[x % 16]
    a = np.array((74, 80, 76.))*(rib*(.66+.5*n))[..., None]; a *= (.72+.28*np.clip(up/210, 0, 1))[..., None]*(.94+.12*((x//64*37) % 5)/5)[..., None]
    for j in (128, 226):
        a[(up <= j) & (up > j-2)] *= .45; a[(up == j+1)] *= 1.35; q = np.clip(1-(j-up)/56, 0, 1)*(up <= j); s_ = np.zeros(w)
        for k in range(8, w, 32): a[(np.abs(up-j-5) < 2) & (np.abs(x-k) < 2)] = (120, 116, 106); a[(up == j+3) & (np.abs(x-k) < 2)] = (30, 28, 28); s_ += np.exp(-((np.arange(w)-k-rng.uniform(-1, 1))/rng.uniform(1.5, 4.5))**2)*rng.uniform(0, .8)
        rust(a, np.clip(q*s_*(.5+.8*n), 0, .8))
    m = np.clip((noise(h, w, 30)*.6+noise(h, w, 7)*.5-.66)*3.4, 0, .75)*np.clip(1.25-up/150, .1, 1); rust(a, m)
    z = up < 40; c = np.array((92, 88, 84.))*(.6+.6*noise(h, w, 26)*.6+.5*noise(h, w, 4)*.4)[..., None]; c *= (.55+.45*np.clip(up/26, 0, 1))[..., None]; c[(x % 128 < 2)] *= .5; c[noise(h, w, 9)*.7+noise(h, w, 3)*.3 > .74] *= .72; a[z] = c[z]
    a[(up >= 40) & (up < 45)] = np.array((66, 62, 62)); a[up == 44] = (118, 112, 106); a[up == 40] = (22, 20, 22); a[up == 39] *= .5; return a*.92
def roof(y, x):                  # the same sheet from below, the ribs run down to the eaves
    h, w = y.shape; n = wrapnoise(128, 32)*.6+wrapnoise(128, 8)*.4; rib = np.array((.55, .7, .88, 1.0, 1.06, 1.02, .98, .96, .96, .95, .93, .9, .84, .76, .64, .54))[x % 16]; a = np.array((70, 68, 72.))*(rib*(.62+.55*n))[..., None]
    a[y % 128 < 2] *= .45; a[y % 128 == 2] *= 1.3; m = np.clip((wrapnoise(128, 16)*.6+wrapnoise(128, 4)*.4-.66)*4, 0, .7); rust(a, m, (84, 48, 28)); return a
tex('WHFLOOR', floor, 256); tex('WHWALL', wall, 336, 256); tex('WHROOF', roof)
# ---- what holds it up. One of these every 240: two posts at the walls, a chord under the roof, one straight across, and a zigzag between them; and
# from each to the next what the roof lies on
def steel():
    a = np.zeros((64, 64, 3)); y, x = np.mgrid[0:64, 0:64]; n = noise(64, 64, 9)*.6+noise(64, 64, 3)*.4
    for i, (c, k) in enumerate((((96, 88, 82), 1.), ((70, 64, 62), 1.), ((40, 37, 38), 1.), ((120, 110, 100), 1.))): z = slice(i*16, i*16+16); a[z] = np.array(c)*(k*(.68+.5*n[z]))[..., None]
    a[0:2] *= 1.5; a[14:16] *= .5; a[16:18] *= 1.6; a[30:32] *= .45; a[18:20] *= .6; m = np.clip((noise(64, 64, 12)*.6+noise(64, 64, 4)*.4-.56)*4, 0, .85); rust(a, m, (104, 54, 28)); return a
Image.fromarray(quant(np.clip(steel(), 0, 255), 30).astype(np.uint8)).save(f'{OUT}/models/wh/steel.png')
def beam(m, p, q, h, w):          # a length of it: h high, w wide. Lit side, dark side, under and over
    p, q = np.array(p, float), np.array(q, float); d = q-p; L = np.linalg.norm(d); d /= L; a = np.cross(d, (0, 0, 1)) if abs(d[2]) < .95 else np.array((1., 0, 0)); a /= np.linalg.norm(a); b = np.cross(a, d); C = [(a*i*w/2+b*j*h/2) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; u = L/64
    for k, t in ((0, 2), (1, 1), (2, 3), (3, 1)):
        k2 = (k+1) % 4; v0, v1 = t*.25+.01, t*.25+.24; Q = [tuple(p+C[k]), tuple(q+C[k]), tuple(q+C[k2]), tuple(p+C[k2])]; uv_ = [(0, 1-v1), (u, 1-v1), (u, 1-v0), (0, 1-v0)]; m.quad(Q, uv_, 's')
PIX = 1.2          # (the engine draws whatever a model is high by this much lower: Doom's dots are not square)
world = lambda x, y, z: (-x, z*PIX, -y)          # (x: along the hall, y: across, z: up)
TIE = 214
def truss():
    m = Mesh(); top = lambda y: RIDGE-(RIDGE-EAVE)*abs(y)/HALF-6; ys = [-HALF+4]+[-432, -288, -144, 0, 144, 288, 432]+[HALF-4]
    for s_ in (-1, 1): beam(m, (0, 0, top(0)), (0, s_*(HALF-2), top(HALF-2)), 9, 7); beam(m, (0, s_*(HALF-6), 0), (0, s_*(HALF-6), top(HALF)+2), 9, 9); beam(m, (0, s_*(HALF-10), TIE-52), (0, s_*(HALF-70), TIE), 5, 5)
    beam(m, (0, -HALF+4, TIE), (0, HALF-4, TIE), 8, 6)
    for i, y in enumerate(ys[1:-1]): beam(m, (0, y, TIE), (0, y, top(y)), 4, 4); y2 = y+(144 if y < 0 else -144); y != 0 and beam(m, (0, y, TIE+2), (0, y2, top(y2)-2), 3.4, 3.4)
    for y in ys[1:-1]: beam(m, (-1.2, y-9, TIE+3), (-1.2, y+9, TIE+3), 15, 6.8)          # the plates they are riveted to
    for y in (-500, -360, -216, -72, 72, 216, 360, 500): beam(m, (0, y, top(y)+3.4), (240, y, top(y)+3.4), 5, 4)
    beam(m, (0, 0, RIDGE-4.5), (240, 0, RIDGE-4.5), 6, 6); return m
truss().save(f'{OUT}/models/wh/truss.obj', world, dict(s='models/wh/steel.png'))
def trussb():          # over the end of the hall it stands higher: there is something there that needs the room
    m = Mesh(); top = lambda y: RIDGE-(RIDGE-EAVE)*abs(y)/HALF-6; Z = 283
    for s_ in (-1, 1):
        beam(m, (0, 0, top(0)), (0, s_*(HALF-2), top(HALF-2)), 11, 7); beam(m, (0, s_*(HALF-6), 0), (0, s_*(HALF-6), top(HALF)+2), 9, 9); beam(m, (0, s_*(HALF-10), 120), (0, s_*(HALF-150), top(HALF-150)-3), 7, 5); beam(m, (0, s_*100, Z), (0, s_*100, top(100)), 4, 4); beam(m, (0, s_*100, Z+2), (0, 0, top(0)-3), 3.4, 3.4)
        beam(m, (-1.2, s_*(HALF-164), top(HALF-150)-2), (-1.2, s_*(HALF-136), top(HALF-150)-6), 15, 6.8)
    beam(m, (0, -206, Z), (0, 206, Z), 7, 6); beam(m, (0, 0, Z), (0, 0, top(0)), 4, 4)
    for y in (-500, -360, -216, -72, 72, 216, 360, 500): beam(m, (0, y, top(y)+3.4), (240, y, top(y)+3.4), 5, 4)
    beam(m, (0, 0, RIDGE-4.5), (240, 0, RIDGE-4.5), 6, 6); return m
trussb().save(f'{OUT}/models/wh/trussb.obj', world, dict(s='models/wh/steel.png'))
def chains(z0, z1, ys):
    m = Mesh(); k = 0; z = z1
    while z > z0:
        for y in ys: w = 1.5; a, b = ((0, y-w, z), (0, y+w, z)) if k % 2 else ((-w, y, z), (w, y, z)); a2, b2 = [(p[0], p[1], z-5) for p in (a, b)]; [beam(m, p, q, .8, .8) for p, q in ((a, a2), (b, b2), (a, b), (a2, b2))]
        z -= 4.2; k += 1
    return m
SIGN_Z = 152
chains(SIGN_Z+53, TIE-2, (-72, 74)).save(f'{OUT}/models/wh/chain.obj', world, dict(s='models/wh/steel.png'))
# dust heaps, a web, the light and a speck
def sprite(name, a, off): p = f'{OUT}/sprites/glean/{name}.png'; Image.fromarray(a.astype(np.uint8)).save(p); b = open(p, 'rb').read(); import zlib; c = b'grAb'+struct.pack('>ii', *off); open(p, 'wb').write(b[:33]+struct.pack('>I', 8)+c+struct.pack('>I', zlib.crc32(c))+b[33:])
for i in range(3):
    h, w = 96, 96; y, x = np.mgrid[0:h, 0:w]; r = np.hypot(x-48, y-48)/46; n = noise(h, w, 9)*.6+noise(h, w, 3)*.4; m = np.clip((1-r)*1.5*n*1.7-.18, 0, .85); a = np.zeros((h, w, 4)); a[..., :3] = np.array((146, 138, 126))*(.75+.4*n)[..., None]; a[..., 3] = np.floor(m*6)/6*255; sprite(f'WDUS{"ABC"[i]}0', a, (48, 48))
h, w = 64, 64; a = np.zeros((h, w, 4)); y, x = np.mgrid[0:h, 0:w]; r = np.hypot(x, y); th = np.arctan2(y, x)
for k in range(6): a[np.abs(th-k*math.pi/10) < .9/np.maximum(r, 1)] = (190, 188, 184, 120)
for k in range(1, 6): sag = k*11-5*np.abs(np.sin(th*5)); a[(np.abs(r-sag) < .6)] = (190, 188, 184, 95)
a[r > 62] = 0; sprite('WWEBA0', a, (0, 0))
h, w = 24, 120; a = np.zeros((h, w, 4)); y, x = np.mgrid[0:h, 0:w]
for i, (y0, x0, x1) in enumerate(((3, 4, 104), (6, 14, 116), (12, 0, 88), (17, 22, 112), (21, 8, 70))): q = np.abs(y-y0-2.2*np.sin(x/38+i)); m = (q < .8) & (x > x0) & (x < x1) & (rng.random((h, w)) < .86); a[m] = (196, 186, 168, 150); a[np.roll(m, 1, 0) & ~m] = (30, 26, 24, 120)
sprite('WSCRA0', a, (60, 12))
a = np.zeros((4, 4, 4)); a[1:3, 1:3] = (255, 250, 230, 255); sprite('WSPKA0', a, (2, 2))
a = np.zeros((1, 1, 4)); [sprite(f'{s}{c}0', a, (0, 0)) for s, cs in (('WCAB', 'ABCDEFGH'), ('WCBD', 'ABCDEFGH'), ('WCBP', 'ABCDEFGH'), ('WCBG', 'ABCDEFGH'), ('WHE0', 'ABCDEFGH'), ('WHE1', 'ABCDEFGH'), ('WHE2', 'ABCDEFGH'), ('WHE3', 'ABCDEFGH'), ('WHE4', 'ABCDEFGH'), ('WBIG', 'ABC'), ('WDRC', 'A'), ('WCON', 'A'), ('WSHT', 'A'), ('WDSK', 'A'), ('WCOI', 'A'), ('WPNT', 'A'), ('WTHR', 'A'), ('WCRD', 'ABCDEFG'), ('WSOC', 'A'), ('WDOR', 'A'), ('WTRS', 'AB'), ('WCHN', 'A')) for c in cs]
# the cone of light: a texture that fades, on a mesh
y, x = np.mgrid[0:64, 0:64]; a = np.zeros((64, 64, 3)); k = (1-y/64)**1.0*(.35+.65*(y/64))*2.0; a[:] = np.array((255, 190, 84))*(k*.11)[..., None]; Image.fromarray(a.astype(np.uint8)).save(f'{OUT}/models/wh/cone.png')
with open(f'{OUT}/models/wh/cone.obj', 'w') as o:
    N = 28; i = 1; SH = np.linspace(1.08, .12, 16)
    for sh in SH:
        for k in range(N):
            a0, a1 = k*2*math.pi/N, (k+1)*2*math.pi/N
            for a, r, h, v in ((a0, 78*sh, 0, 0), (a0, 5*sh, 330, 1), (a1, 5*sh, 330, 1), (a1, 78*sh, 0, 0)): o.write(f'v {math.cos(a)*r:.3f} {h} {math.sin(a)*r:.3f}\nvt {(k+(a == a1))/N:.4f} {v}\n')
    o.write('usemtl models/wh/cone.png\n')
    for q in range(N*len(SH)): o.write(f'f {q*4+1}/{q*4+1} {q*4+2}/{q*4+2} {q*4+3}/{q*4+3} {q*4+4}/{q*4+4}\n')
# ---- MODELDEF, lights, map
one = lambda cls, spr, fr, obj, fl='': f'Model "{cls}" {{\n Path "models/wh"\n Scale 1 1 1\n AngleOffset 180\n Model 0 "{obj}.obj"\n USEACTORPITCH\n USEACTORROLL\n FrameIndex {spr} {fr} 0 0\n}}\n'
md = ''.join(one('WhCab', spr, 'ABCDEFGH'[i], f'cab{i}{st}') for spr, st in (('WCAB', 'hall'), ('WCBD', 'dark'), ('WCBP', 'play'), ('WCBG', 'game')) for i in range(8))+''.join(one('WhHeld', f'WHE{k}', 'ABCDEFGH'[i], f'held{i}{k}') for k in range(5) for i in range(8))
md += ''.join(one('WhBig', 'WBIG', 'ABC'[i], f'giant{n}') for i, n in enumerate(('off', 'on', 'out')))+one('WhDraco', 'WDRC', 'A', 'draco')+one('WhSheet', 'WSHT', 'A', 'sheet')+one('WhDesk', 'WDSK', 'A', 'desk')+one('WhCoin', 'WCOI', 'A', 'coin')+one('WhCone', 'WCON', 'A', 'cone')+one('WhPaint', 'WPNT', 'A', 'paint')+one('WhThrough', 'WTHR', 'A', 'through')+''.join(one('WhCord', 'WCRD', 'ABCDEFG'[i], f'cord{i}') for i in range(7))+one('WhSocket', 'WSOC', 'A', 'socket')+one('WhDoor', 'WDOR', 'A', 'door')+one('WhTruss', 'WTRS', 'A', 'truss')+one('WhTruss', 'WTRS', 'B', 'trussb')+one('WhChain', 'WCHN', 'A', 'chain')
open(f'{OUT}/modeldef.txt', 'w').write('// Gyro Lean: made by doom1/warehouse/gen.py\n'+md)
# ---- the map: one hall, four walls. What stands in blocks is walled off, and the machines are put along the walls by gyrolean_hall.zs. The
# roof is two sectors, one for each side of the ridge
X0, X1 = -1480, 3500
BL = [(X0+4, -88, -1380, 88), (X0+4, -HALF+4, 2250, -92), (X0+4, 92, 2250, 328), (X0+4, 332, 1000, HALF-4), (1580, 332, 2190, 392), (2100, 396, 2190, 417), (2100, 463, 2190, HALF-4), (1580, 508, 2096, HALF-4), (2254, -HALF+4, 3382, -490), (2330, 490, 3382, HALF-4), (3386, -HALF+4, X1-4, HALF-4), (3272, -78, 3384, 78), (2738, -46, 2776, 46)]
V, Ld, Sd = [], [], []
def ln(a, b, two, extra='', sec=None):
    i = len(V); V.extend((a, b)); s0 = len(Sd); k = sec if sec is not None else (0, 0) if (a[1]+b[1])/2 < 0 else (1, 1); Sd.append(f'sector = {k[0]};' if two else f'sector = {k[0]}; texturemiddle = "WHWALL";')
    if two: Sd.append(f'sector = {k[1]};')
    Ld.append(f'linedef {{ v1 = {i}; v2 = {i+1}; sidefront = {s0};'+(f' sideback = {s0+1}; twosided = true;' if two else ' blocking = true; dontpegbottom = true;')+f'{extra} }}')
def cut(a, b, *k):          # nothing may cross the ridge
    if a[1]*b[1] < 0: t = a[1]/(a[1]-b[1]); c = (a[0]+(b[0]-a[0])*t, 0); ln(a, c, *k); ln(c, b, *k)
    else: ln(a, b, *k)
for a, b in (((X0, -HALF), (X0, HALF)), ((X0, HALF), (X1, HALF)), ((X1, HALF), (X1, -HALF)), ((X1, -HALF), (X0, -HALF))): cut(a, b, False)
ends = sorted([X0, X1]+[v for x0, y0, x1, y1 in BL if y0 < 0 < y1 for v in (x0, x1)])
for x0, y0, x1, y1 in BL:
    for a, b in (((x0, y0), (x0, y1)), ((x0, y1), (x1, y1)), ((x1, y1), (x1, y0)), ((x1, y0), (x0, y0))): cut(a, b, True, ' blocking = true;'+(' id = 90;' if (x0, y0) not in ((3272, -78), (2738, -46)) else ''))
for a, b in zip(ends[:-1], ends[1:]): ln((a, 0), (b, 0), True, '', (0, 1))          # the ridge (its right side looks south)
ln((2146, 417), (2146, 463), True, ' blockmonsters = true; blockprojectiles = true; blocksight = true;')          # nobody follows you in here
t = 'namespace = "zdoom";\n'+''.join(f'vertex {{ x = {a:.1f}; y = {b:.1f}; }}\n' for a, b in V)+'\n'.join(Ld)+'\n'+''.join(f'sidedef {{ {q} }}\n' for q in Sd)
for k in (1, -1): t += f'sector {{ heightfloor = 0; heightceiling = {RIDGE}; texturefloor = "WHFLOOR"; textureceiling = "WHROOF"; lightlevel = 104; ceilingplane_a = 0.0; ceilingplane_b = {k*(RIDGE-EAVE)/HALF:.6f}; ceilingplane_c = -1.0; ceilingplane_d = {RIDGE:.1f}; }}\n'
t += 'thing { x = -1240.0; y = 0.0; angle = 0; type = 1; skill1 = true; skill2 = true; skill3 = true; skill4 = true; skill5 = true; single = true; }\n'
L = [('GLWH', b''), ('TEXTMAP', t.encode()), ('ENDMAP', b'')]; data = b''; dire = b''; off = 12
for n, d in L: dire += struct.pack('<ii8s', off+len(data), len(d), n.encode()); data += d
open(f'{OUT}/maps/glwh.wad', 'wb').write(b'PWAD'+struct.pack('<ii', len(L), 12+len(data))+data+dire)
