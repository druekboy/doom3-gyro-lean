"""The sword as Draco hands it over, as a body of its own (like the coins): the same one you hold (handrig.py, blade and grip), with few faces, and every point of its skin
painted sixteen times, once for each side it turns to the light. So steel flashes when it comes round.   giftmodel.py static-dir palette.npy"""
import sys, math, numpy as np; from PIL import Image
ST, PAL = sys.argv[1:3]; pal = np.load(PAL).astype(float); rng = np.random.default_rng(5); K = .24; DEEP = 1.55; MID = 27.; AW, AH = 128, 64
V = lambda *a: np.array(a, float); un = lambda v: v/np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9); hx = lambda s: np.array([int(s[i:i+2], 16)/255 for i in (0, 2, 4)])
quads = []          # 4 corners, 4 places in the picture (texels), what it is
# ---- the blade
us = np.array([-1, -.70, -.26, -.13, .13, .26, .70, 1.]); dy = np.array([.25, 4.6, 6.4, 3.0, 3.0, 6.4, 4.6, .25]); STUMP, wide, z_ = 132., 29., 62.
r2 = np.random.default_rng(12); a, b, c, k = r2.uniform(-30, 30), r2.uniform(5, 14), r2.uniform(0, 6), r2.uniform(2.5, 5)
J = lambda u: STUMP+a*u+b*np.sin(k*u+c)+7*np.sign(np.sin(7*u+c*2)); W = lambda z: wide*(1-.40*np.clip(z/528, 0, 1))
ring = [(u, -d) for u, d in zip(us, dy)]+[(u, d) for u, d in zip(us[::-1], dy[::-1])]; P = np.cumsum([0]+[math.hypot((ring[(i+1) % 16][0]-ring[i][0])*wide, ring[(i+1) % 16][1]-ring[i][1])+1.2 for i in range(16)]); P = P/P[-1]*48
L = 11; pt = lambda i, t: (lambda u, d: (lambda z: V(u*W(z), d*DEEP, z_+z))(t*float(J(u))))(*ring[i % 16])
for i in range(16):
    for n in range(L-1): t0, t1 = n/(L-1), (n+1)/(L-1); quads.append(([pt(i, t0), pt(i+1, t0), pt(i+1, t1), pt(i, t1)], [(P[i], 50*(1-t0)), (P[i+1], 50*(1-t0)), (P[i+1], 50*(1-t1)), (P[i], 50*(1-t1))], 'fuller' if i in (3, 11) else 'blade'))
for i in range(7): A = [pt(i, 1), pt(i+1, 1), pt(14-i, 1), pt(15-i, 1)]; quads.append((A, [(74+2*i, 46), (76+2*i, 46), (76+2*i, 52), (74+2*i, 52)], 'broken'))
# ---- the guard
G = [(-74, 8.2), (-66, 8.2), (-62, 5.4), (-16, 5.8), (-13, 9), (13, 9), (16, 5.8), (62, 5.4), (66, 8.2), (74, 8.2)]; g = lambda x, w, j: V(x, math.cos(j*math.pi/4+math.pi/8)*w*1.25, 59+math.sin(j*math.pi/4+math.pi/8)*w); gx = lambda x: 74+(x+74)/148*54
for (x0, w0), (x1, w1) in zip(G, G[1:]):
    for j in range(8): quads.append(([g(x0, w0, j), g(x1, w1, j), g(x1, w1, j+1), g(x0, w0, j+1)], [(gx(x0), 3*j), (gx(x1), 3*j), (gx(x1), 3*j+3), (gx(x0), 3*j+3)], 'gold'))
for x, w in (G[0], G[-1]):
    for j in range(3): quads.append(([g(x, w, j), g(x, w, j+1), g(x, w, 6-j), g(x, w, 7-j)], [(100, 46+2*j), (100, 48+2*j), (106, 48+2*j), (106, 46+2*j)], 'gold'))
# ---- what you hold it by, and the knob
def turned(prof, n, u0, v0, uw, vh, what):
    for m, ((z0, q0, s0), (z1, q1, s1)) in enumerate(zip(prof, prof[1:])):
        for j in range(n):
            A = lambda z, q, s, e: V(math.cos(e*2*math.pi/n)*q, math.sin(e*2*math.pi/n)*s, z); tv = lambda z: v0+vh*(prof[-1][0]-z)/(prof[-1][0]-prof[0][0]); tu = lambda e: u0+uw*e/n
            quads.append(([A(z0, q0, s0, j), A(z0, q0, s0, j+1), A(z1, q1, s1, j+1), A(z1, q1, s1, j)], [(tu(j), tv(z0)), (tu(j+1), tv(z0)), (tu(j+1), tv(z1)), (tu(j), tv(z1))], what))
turned([(-62, 10.5, 12.5), (-5, 12.2, 14), (52, 11.5, 13.5)], 10, 50, 0, 22, 42, 'grip')
turned([(-76+17*math.sin(q), max(.4, 17*math.cos(q)), max(.4, 14.5*math.cos(q))) for q in np.linspace(-math.pi/2, math.pi/2, 7)], 10, 74, 26, 24, 14, 'gold')
# ---- what every texel sees: where it is, and which way it looks
pos = np.zeros((AH, AW, 3)); nor = np.zeros((AH, AW, 3)); kind = np.full((AH, AW), '', object); fin = []
cen = lambda q: np.mean(q, 0)
for q, t, w in quads:
    q = np.array(q); t = np.array(t, float); n = np.cross(q[2]-q[0], q[3]-q[1]); n = n/max(np.linalg.norm(n), 1e-9); ax = {'blade': V(0, 0, cen(q)[2]), 'fuller': V(0, 0, cen(q)[2]), 'grip': V(0, 0, cen(q)[2]), 'broken': V(0, 0, 0)}.get(w, V(cen(q)[0], 0, 59) if cen(q)[2] > 40 else V(0, 0, -76))
    if abs(cen(q)[0]) > 73.9 and w == 'gold': ax = V(0, 0, 59)
    if w == 'fuller': n = V(0, np.sign(cen(q)[1]), 0)*(1 if True else 0)
    elif n@(cen(q)-ax) < 0: n = -n
    nn = np.cross(q[2]-q[0], q[3]-q[1]); order = [0, 1, 2, 3] if nn@n > 0 else [3, 2, 1, 0]; fin.append((q[order], t[order]))
    x0, x1 = int(math.floor(t[:, 0].min()+1e-6)), int(math.ceil(t[:, 0].max()-1e-6)); y0, y1 = int(math.floor(t[:, 1].min()+1e-6)), int(math.ceil(t[:, 1].max()-1e-6))
    for y in range(max(0, y0), min(AH, max(y1, y0+1))):
        for x in range(max(0, x0), min(AW, max(x1, x0+1))):
            u = np.clip((x+.5-t[:, 0].min())/max(np.ptp(t[:, 0]), 1e-6), 0, 1); v = np.clip((y+.5-t[:, 1].min())/max(np.ptp(t[:, 1]), 1e-6), 0, 1)
            i00 = np.argmin(t[:, 0]+t[:, 1]); pos[y, x] = q[0]*(1-u)*(v)+q[1]*u*v+q[2]*u*(1-v)+q[3]*(1-u)*(1-v); nor[y, x] = n; kind[y, x] = w
M = kind != ''; z = pos[..., 2]; X = pos[..., 0]; noise = rng.random((AH, AW)); streak = np.repeat(rng.random((1, AW)), AH, 0)
al = np.zeros((AH, AW, 3)); S = np.zeros((AH, AW)); k = kind == 'blade'; al[k] = hx('b9bfca')*(.80+.14*noise[k]+.10*streak[k])[:, None]; S[k] = 1.; edge = k & (np.abs(X)/W(np.maximum(z-62, 0)) > .80); al[edge] *= 1.18; nick = k & (rng.random((AH, AW)) > .965); al[nick] *= .62
k = kind == 'fuller'; al[k] = hx('34363e')*(.8+.4*noise[k])[:, None]; S[k] = .25
k = kind == 'broken'; al[k] = hx('dfe4ec')*(.6+.4*noise[k])[:, None]; S[k] = .8
k = kind == 'gold'; al[k] = hx('c89a48')*(.82+.25*noise[k])[:, None]; S[k] = .9
k = kind == 'grip'; yy, xx = np.mgrid[0:AH, 0:AW]; wire = (yy*2+(xx-50)*8/22.) % 8 < 2; al[k] = hx('7a1e18')*(.75+.4*noise[k])[:, None]; al[k & wire] = hx('b8893c'); S[k] = .15; S[k & wire] = .8
# ---- sixteen times: who looks stands at -y. The lamp is up there on the left, hers comes from below, and the sky behind it cuts out the rim
lamp, hers, rim = un(V(-.62, -.62, .48)), un(V(.55, -.60, -.45)), un(V(.75, .55, .30)); eye = V(0, -1, 0)
def pix(c):
    x = c*255; lum = np.array([.3, .59, .11]); d = (((x[:, None]-pal[None])*np.sqrt(lum))**2).sum(-1)+1.2*((x*lum).sum(1)[:, None]-(pal*lum).sum(1)[None])**2; return d.argmin(1)
for f in range(16):
    e = 2*math.pi*f/16; R = np.array([[math.cos(e), -math.sin(e), 0], [math.sin(e), math.cos(e), 0], [0, 0, 1]]); n = nor@R.T; bend = un(n+(z[..., None]-60)*V(0, 0, .0032))          # (what is long doesn't flash all at once)
    dif = lambda l: np.clip(bend@l, 0, 1); spec = lambda l, p: np.clip(bend@un(l+eye), 0, 1)**p
    lit = (.26+.74*dif(lamp))[..., None]*V(1, .97, .92)+(.34*dif(hers))[..., None]*V(1, .78, .36)+(.40*dif(rim))[..., None]*V(.72, .84, 1)
    c = al*lit*1.15+(S*(1.15*spec(lamp, 14)+.25*spec(lamp, 4)))[..., None]*V(1, .98, .92)+(S*.75*spec(hers, 16))[..., None]*V(1, .80, .38); c = np.clip(c, 0, 1)
    j = pix(c[M]); u = np.unique(j); im = Image.new('P', (AW, AH)); q = np.zeros((AH, AW), np.uint8); lut = np.zeros(256, np.uint8); lut[u] = np.arange(len(u)); q[M] = lut[j]; im = Image.fromarray(q, 'P'); im.putpalette(pal[u].astype(np.uint8).tobytes()); im.save(f'{ST}/models/wh/gift{f:02d}.png', optimize=True)
with open(f'{ST}/models/wh/gift.obj', 'w') as o:
    for q, t in fin:
        for p, (x, y) in zip(q, t): o.write(f'v {p[0]*K:.3f} {(p[2]-MID)*K:.3f} {p[1]*K:.3f}\n')
    for q, t in fin:
        mx, my = t.mean(0)
        for x, y in t: o.write(f'vt {(x+(mx-x)*.04)/AW:.4f} {1-(y+(my-y)*.04)/AH:.4f}\n')
    o.write('usemtl models/wh/gift00.png\n')
    for i in range(len(fin)): o.write('f '+' '.join(f'{4*i+k}/{4*i+k}' for k in (1, 2, 3, 4))+'\n')
print(len(fin), 'faces')
