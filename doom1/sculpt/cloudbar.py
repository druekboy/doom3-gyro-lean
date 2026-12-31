"""Doom Zoom: what her bar is when it isn't stone. The same carving (frame.py), dot for dot: but what is carved there are clouds, of the kind
that dragons in old pictures fly in, and as long as she is free they drift, and bulge over the edge. cloudbar.py graphicsdir: 8 beats, both halves"""
import sys, math, os; import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates, gaussian_filter, distance_transform_edt
G = sys.argv[1]; W, H, N = 130, 72, 8
RAMP = np.array([(70, 40, 22), (124, 80, 42), (176, 128, 74), (214, 176, 118), (236, 212, 164), (248, 234, 200), (255, 248, 228), (255, 255, 246)], float); INK = np.array((66, 40, 24))
SRC = {r: np.asarray(Image.open(f'/tmp/hrf/fr{"LR"[r]}.png').convert('RGBA'), float)/255 for r in (0, 1)}
def carved(right):
    a = SRC[0][..., :] if not right else SRC[1]; return a[..., :3].mean(-1), a[..., 3]
def half(right, i):
    L_, A_ = carved(right); h, w = L_.shape; F = w/W; f = 2*np.pi*i/N; yy, xx = np.mgrid[0:h, 0:w].astype(float); Fy = h/H; X, Y = xx/F, yy/Fy; go = -1 if right else 1
    # it flows: along the beam, and up in the pillars
    beam = np.clip((46-Y)/3, 0, 1); dx = beam*1.5*np.sin(f-go*X*.23+Y*.1)+(1-beam)*1.25*np.sin(f+Y*.27+X*.05); dy = beam*1.15*np.cos(f-go*X*.31)+(1-beam)*1.2*np.cos(f+Y*.33+X*.1)
    c = [np.clip(yy+dy*Fy, 0, h-1), np.clip(xx+dx*F, 0, w-1)]; l = map_coordinates(L_*A_, c, order=1); a = map_coordinates(A_, c, order=1); l = l/np.maximum(a, .05)
    # it bulges: small heads all along its edges, and each of them swells and sinks
    hd = np.zeros((h, w)); lit = np.zeros((h, w)); g = np.random.default_rng(5+right); top = 35.6
    ps = [(14, 10.5), (54.5, 10), (107, 10)] if not right else [(10.5, 10.5), (61.5, 8)]
    B = [(x, 36.4+g.uniform(-.5, .5), g.uniform(2.4, 4.6), g.uniform(0, 6.28)) for x in np.arange(3 if not right else 17, 112 if not right else 129, 6.6)]
    for px, pw in ps:
        for y in np.arange(47, 74, 5.2): B += [(px+1.2+g.uniform(-.4, .4), y+g.uniform(-1, 1), g.uniform(1.8, 3.), g.uniform(0, 6.28)), (px+pw+g.uniform(-.4, .4), y+2.6+g.uniform(-1, 1), g.uniform(1.8, 3.), g.uniform(0, 6.28))]
    for bx, by, r, p in B:
        r = r*(1+.22*math.sin(f+p)); by = by+.5*math.cos(f+p); d = np.hypot(X-bx, (Y-by)/.92)/r; m = d < 1; z = np.sqrt(np.clip(1-d*d, 0, 1)); s = .34+.44*z-.26*np.clip((Y-by)/r, -1, 1)*.9; new = m & (z*r > hd); hd[new] = (z*r)[new]; lit[new] = s[new]
    v = l[a > .5]; lo, hi = np.percentile(v, 3), np.percentile(v, 97); t = np.clip((l-lo)/(hi-lo), 0, 1)**1.05*.86+.12; body = a > .5
    t = np.where(body & (hd < 1.1), t, np.where(hd > 0, lit, 0)); al = body | (hd > 0)
    e = distance_transform_edt(al)/F; t = np.where(e < .55, .02, t)
    def dn(q): return np.asarray(Image.fromarray(q.astype('f4')).resize((W, H), Image.BOX))
    A = dn(al.astype(float)); T = dn(t*al)/np.maximum(A, .02); T = np.clip(T+(T-gaussian_filter(T, 1.))*.9, 0, 1); k = T*(len(RAMP)-1); j = np.clip(k.astype(int), 0, len(RAMP)-2); u = np.round((k-j)*3)/3; col = RAMP[j]*(1-u[..., None])+RAMP[j+1]*u[..., None]
    o = np.zeros((H, W, 4), 'uint8'); m = A > .5; o[m, :3] = col[m]; o[m, 3] = 255; r = np.zeros_like(m); r[1:] |= m[:-1]; r[:-1] |= m[1:]; r[:, 1:] |= m[:, :-1]; r[:, :-1] |= m[:, 1:]; o[r & ~m] = (*INK, 130)
    if right: q = half(False, i); o[:, :23] = q[:, [127-x for x in range(23)]]          # (the pillar beside the gun is the other one in a mirror, as in stone)
    return o
COOL = [(0, (20, 24, 44)), (70, (60, 74, 110)), (130, (116, 140, 180)), (190, (184, 200, 220)), (235, (232, 234, 232)), (255, (244, 244, 240))]          # white, and blue where it is deep: her gold stands out from it
def cool(a): L = a[..., :3].astype(float)@[.3, .59, .11]; o = a.copy(); [o.__setitem__((..., c), np.interp(L, [p[0] for p in COOL], [p[1][c] for p in COOL])) for c in range(3)]; return o
tot = 0
for s in (0, 1):
    for i in range(N): p = f'{G}/GNCL{"LR"[s]}{i}.png'; Image.fromarray(cool(half(s, i))).save(p, optimize=True); tot += os.path.getsize(p)
print(tot//1024, 'KB')
