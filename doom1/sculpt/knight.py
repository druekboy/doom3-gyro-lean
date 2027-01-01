"""Doom Zoom: the knight's sword, and his gauntlet round it. knight.py out.png hold|lie whole|broken
Writes the picture, and beside it where the edges and the groove of the blade run."""
import sys, json; sys.path.insert(0, '/home/claude/uz/sculpt'); from clay import *
OUT, POSE, KIND = sys.argv[1:4]; reset(); LIE = POSE == 'lie'; rng = np.random.default_rng(7)
lin = lambda h: np.array([((int(h[i:i+2], 16)/255)**2.2) for i in (0, 2, 4)])
E_ = mathutils.Euler((math.radians(98), math.radians(12), math.radians(68)), 'XYZ') if LIE else mathutils.Euler((math.radians(-37), math.radians(-19), math.radians(-24)), 'XYZ')
T = np.array(E_.to_matrix()); O = V(0, 0, 0); W = lambda p: O+T@V(*p); C = lambda: Clay().at(O, T); loc = lambda v: (np.asarray(v)-O)@T
def steel(nm, rough=.34, metal=.75, noise=11.):
    m = skin(nm, rough, spec=.8, noise=noise); m.node_tree.nodes['Principled BSDF'].inputs['Metallic'].default_value = metal; return m
def tone(q, a, b, c=None, f=3.1, hard=2.2):          # clean, and dirty, and rust where it has been wet
    n = .5+.28*np.sin(q[:, 0]*f*1.7+1.3*np.sin(q[:, 2]*f))+.28*np.cos(q[:, 2]*f*1.3+1.7*np.sin(q[:, 1]*f*1.9)); k = np.clip((n-.5)*hard+.5, 0, 1)[:, None]; o = lin(a)*(1-k)+lin(b)*k
    if c: r = np.clip((.5+.5*np.sin(q[:, 0]*7.1+q[:, 2]*4.3+2*np.sin(q[:, 1]*6))-.80)*5, 0, .75)[:, None]; o = o*(1-r)+lin(c)*r
    return o
def put(c, nm, h, mat, *col, **k): v, f, m = c.mesh(h); add(nm, v, f, tone(loc(v), *col, **k), mat)
# ---- the blade: flat, a ridge, and a groove down the middle
L = 9.6; WB = .56; END = 4.3 if KIND == 'broken' else L; taper = lambda z: WB*(1-.46*(z/L))*(1 if z < L-1.3 else max(.02, (L-z)/1.3)**.85)
us = np.array([-1, -.72, -.30, -.17, .17, .30, .72, 1.]); dy = np.array([0, .085, .13, .065, .065, .13, .085, 0]); jag = np.interp(us, [-1, -.5, 0, .3, 1], [-1.1, .10, -.45, .55, -.35]) if KIND == 'broken' else us*0
Z = np.linspace(0, 1, 170); ring = []; nick = {s: np.ones(len(Z)) for s in (-1, 1)}
for s in nick:
    for z in rng.random(7): nick[s] -= np.exp(-((Z-z)/.006)**2)*rng.uniform(.05, .17)
for iz, t in enumerate(Z):
    row = []
    for sgn in (-1, 1):
        for u, d, j in zip(us[::sgn] if sgn > 0 else us, dy[::sgn] if sgn > 0 else dy, jag[::sgn] if sgn > 0 else jag):
            z = t*END+j*t**9; w = taper(z); row.append((u*w*(nick[1 if u > 0 else -1][iz] if abs(u) == 1 else 1), sgn*d*min(1, w/.2), z))
    ring.append(row)
ring = np.array(ring); n = ring.shape[1]; v = ring.reshape(-1, 3); f = [(i*n+j, i*n+(j+1) % n, (i+1)*n+(j+1) % n, (i+1)*n+j) for i in range(len(Z)-1) for j in range(n)]+[((len(Z)-1)*n+j, (len(Z)-1)*n+j+1, (len(Z)-1)*n+n-2-j, (len(Z)-1)*n+n-1-j) for j in range(n//2-1)]
col = tone(v, 'c8ccd2', '8d9299', '6b4a30', f=1.1, hard=1.2); gro = (np.abs(np.tile(np.r_[us, us[::-1]], len(Z))) < .2)[:, None]; col = np.where(gro, col*.35, col)
add('blade', (T@v.T).T+O, f, col, steel('blade', .30, .55, 6.), False)
# ---- guard, grip, pommel
gold = lambda nm: steel(nm, .32, .7, 9.); c = C(); c.cone((-1.62, 0, -.12), (1.62, 0, -.12), .17, .17, .04).egg((0, 0, -.10), (.46, .30, .26), k=.12)
for s in (-1, 1): c.egg((s*1.66, 0, -.10), (.20, .22, .24), k=.08).cone((s*1.5, 0, -.12), (s*1.28, 0, -.12), .215, .215, .02)
put(c, 'guard', .022, gold('g'), 'e0a83c', '8a5a1c', '3a2410'); c = C(); c.egg((0, -.27, -.10), (.15, .09, .15)); v, f, m = c.mesh(.015); add('gem', v, f, np.tile(lin('a81418'), (len(v), 1)), skin('gem', .12, spec=1., glow=.25))
c = C(); c.cone((0, 0, -3.3), (0, 0, -.2), .20, .235, .03); put(c, 'grip', .025, skin('grip', .7, spec=.25, noise=16.), '6a1a16', '3a0e0c')
c = C(); t = np.linspace(0, 1, 220); c.tube([(math.cos(a)*.235, math.sin(a)*.235, -3.2+2.95*k, .035) for a, k in zip(t*2*math.pi*11, t)], .01, n=1); put(c, 'wire', .02, gold('w'), 'c89a48', '7a5626')
c = C(); c.egg((0, 0, -3.62), (.46, .30, .46), k=.05).egg((0, 0, -3.62), (.22, .36, .22), k=.03).cone((0, 0, -3.32), (0, 0, -3.2), .27, .27, .03); put(c, 'pommel', .022, gold('p'), 'e0a83c', '8a5a1c', '3a2410')
# ---- his gauntlet: plates over leather, one over the other like the tail of a crab. The fist is closed
z0 = -.72; A = ('b4b9c0', '70757d', '5a3e28'); hide = C()
def finger(i, r, out):
    z = z0-.43*i; P = [(.66+out, .34, z-.06), (.30, .72, z+.02), (-.24, .64, z+.05), (-.56-out, .24, z+.02), (-.60-out, -.18, z-.05), (-.34, -.46, z-.11), (-.06, -.48, z-.13)]; return [(*p, r*s) for p, s in zip(P, (1.1, 1.05, 1., 1.02, .96, .92, .80))]
plates = C()
for i, (r, out) in enumerate(((.225, .02), (.235, .05), (.225, .02), (.20, -.05))):
    F = finger(i, r, out); hide.tube([(*p[:3], p[3]*.86) for p in F], .03); q = spline(np.array(F), 7); k = 0
    N_ = len(q)-1; cuts = [1, 6, 11, 16, 21, 26, 31, N_]          # two to each bone, and the next one goes under it
    for a, b in zip(cuts[:-1], cuts[1:]):
        if b <= a: continue
        for m_ in range(a, b): u = (m_-a)/(b-a); plates.cone(q[m_][:3], q[m_+1][:3], q[m_][3]*(.93+.20*u), q[m_+1][3]*(.93+.20*(u+1/(b-a))), .002)
    plates.egg(q[-1][:3], (q[-1][3]*1.02,)*3, k=.03)
    k_ = q[8]; plates.egg((k_[0]+.02, k_[1]+.06, k_[2]), (.20, .17, .20), k=.06)          # a knuckle
hide.egg((.58, .04, z0-.70), (.38, .46, .84), k=.2).tube([(.70, -.24, z0-.9, .27), (.66, -.50, z0-.38, .225), (.38, -.62, z0+.00, .22), (.04, -.58, z0+.18, .20)], .06)
TH = spline(np.array([(.74, -.30, z0-.86, .31), (.70, -.54, z0-.36, .255), (.42, -.66, z0+.02, .25), (.06, -.62, z0+.20, .225), (-.24, -.54, z0+.27, .18)]), 6)
for a in range(0, len(TH)-3, 4): b = min(a+4, len(TH)-1); plates.cone(TH[a][:3], TH[b][:3], TH[a][3]*.95, TH[b][3]*1.10, .002)
plates.egg(TH[-1][:3], (.20, .20, .20), k=.03)
put(hide, 'hide', .03, skin('hide', .75, spec=.2, noise=14.), '4a3424', '20140e'); put(plates, 'plates', .02, steel('pl'), *A)
# the back of it, the wrist, and the bell of the cuff
wr = O+T@V(.92, -.06, z0-1.66); back = O+T@V(.66, .02, z0-.62); d = (V(.34, -.62, -1.) if not LIE else T@V(.25, -.15, -1.)); d = d/np.linalg.norm(d)
b = Clay(); b.egg(tuple(back), (.01, .01, .01)); b.p = []; b.at(O, T); b.egg((.74, .06, z0-.66), (.36, .50, .86), k=.1).egg((.66, -.28, z0-.98), (.32, .32, .50), (0, 16, 0), k=.15)
for i in range(4): b.egg((.92, .38-.02*i, z0-.05-.43*i), (.20, .24, .20), k=.06)
put(b, 'back', .024, steel('bk'), *A)
def lame(at, r0, r1, l, nm, rim=False):          # one ring, open at the far end: a cup turned over the next one
    a = V(*at); u = np.cross(d, V(0, 1, .2)); u /= np.linalg.norm(u); w = np.cross(d, u); N = 64; prof = [(0, r0), (.15, r0*1.05), (.6, (r0+r1)/2), (1., r1), (1., r1-.07), (.6, (r0+r1)/2-.07), (0, r0-.07)]; vv = [tuple(a+d*l*t+(u*math.cos(p)*1.06+w*math.sin(p)*.94)*r) for t, r in prof for p in np.linspace(0, 2*math.pi, N, endpoint=False)]
    ff = [(i*N+j, i*N+(j+1) % N, (i+1)*N+(j+1) % N, (i+1)*N+j) for i in range(len(prof)-1) for j in range(N)]; vv = np.array(vv); add(nm, vv, ff, tone(loc(vv), *A), steel(nm))
    if rim: c = Clay(); c.tube([(*(a+d*l*.985+(u*math.cos(p)*1.06+w*math.sin(p)*.94)*(r1-.02)), .065) for p in np.linspace(0, 2*math.pi, 40)], .01, n=2); v, f, m = c.mesh(.022); add('rim', v, f, tone(loc(v), 'e0a83c', '8a5a1c'), gold('r'))
    for p in np.linspace(.3, 2*math.pi+.3, 7)[:-1]:
        c = Clay(); c.egg(tuple(a+d*l*.72+(u*math.cos(p)*1.06+w*math.sin(p)*.94)*((r0+r1)/2+.06)), (.055,)*3); v, f, m = c.mesh(.02); add('rivet', v, f, np.tile(lin('d8dce2'), (len(v), 1)), steel('rv', .2))
for i in range(3): lame(wr+d*(-.42+.27*i), .56-.03*i, .60-.02*i, .42, f'w{i}')
lame(wr+d*.40, .55, 1.02, 1.55, 'cuff', True)
if not LIE: a = Clay(); a.tube([(*(wr+d*1.2), .56), (*(wr+d*2.8), .68), (*(wr+d*6.5), .95)], .1); v, f, m = a.mesh(.05); add('arm', v, f, tone(loc(v), 'd89a68', 'b87044', f=5.), skin('arm', .55, spec=.35, noise=22.))
# ---- what is left of her machine, round it: boards with a yellow edge, glass, the stick with its ball
if LIE:
    def board(x, y, z, l, b, t_, turn, col, edge=None, tri=False):
        R = np.array(mathutils.Euler([math.radians(q) for q in turn]).to_matrix()); cn = [(-l, -b*.8), (l*.9, -b), (l, b*.5), (l*.3, b)] if not tri else [(-l, -b), (l, -b*.6), (-l*.2, b)]; cn = [(p[0]*rng.uniform(.8, 1.1), p[1]*rng.uniform(.8, 1.1)) for p in cn]; n_ = len(cn)
        v = np.array([R@V(p[0], p[1], h)+V(x, y, z) for h in (-t_, t_) for p in cn]); add('b', np.vstack([v]), [(i, (i+1) % n_, n_+(i+1) % n_, n_+i) for i in range(n_)], tone(v, edge or col, '2a1a10', f=3.), skin('be%.2f' % x, .6, spec=.3), False)
        for h in (0, 1): i = n_*h; add('bf', v, [(i, i+1, i+2, i+(3 if n_ > 3 else 2))] if n_ > 3 else [(i, i+1, i+2)], tone(v, col, '3a2212', f=2.), skin('bf%.2f%d' % (x, h), .55, spec=.35, noise=6.), False)
    G0 = -1.15          # the floor
    board(-5.0, 2.6, G0+.2, 1.9, 1.1, .09, (7, -4, 30), '7a4a22', 'f0b418'); board(4.9, 2.9, G0+.2, 2.1, 1.2, .09, (5, 4, -24), '8a5a28', 'f0b418'); board(1.2, 3.8, G0+.22, 1.5, 1.3, .09, (9, 3, 8), '1a1614', 'f0b418'); board(6.6, .4, G0+.15, 1.0, .7, .08, (4, -6, 60), '7a4a22', 'f0b418'); board(-6.2, -.6, G0+.12, .9, .6, .08, (3, 5, -40), '1a1614', 'e0a020'); board(-2.2, 3.4, G0+.16, 1.1, .7, .08, (5, -6, 80), '8a5a28', 'f0b418')
    for i in range(26): x, y = rng.uniform(-7, 7.4), rng.uniform(-2.6, 3.6); q_ = rng.uniform(.10, .38); board(x, y, G0+.06, q_, q_*.8, .02, (rng.uniform(-14, 14), rng.uniform(-14, 14), rng.uniform(0, 360)), ('5a6a70', '30383c', 'f0b418', '6a4020')[i % 4], tri=True)
    c = Clay(); c.cone((3.3, -1.7, G0+.10), (4.3, -2.0, G0+.16), .07, .07, .01); v, f, m = c.mesh(.03); add('stick', v, f, np.tile(lin('a8acb2'), (len(v), 1)), steel('st')); c = Clay(); c.egg((4.5, -2.06, G0+.28), (.30, .30, .30)); v, f, m = c.mesh(.03); add('knob', v, f, np.tile(lin('e02820'), (len(v), 1)), skin('kn', .2, spec=.9))
# ---- lamps, and the picture
if LIE: WIDE, w, h, cam, to = 17.5, 1400, 760, (.3, -15, 8.6), (.3, .5, -.4)
else: WIDE, w, h, cam, to = 13., 1200, 1560, (0, -18, 1.5), (0, 0, 1.5)
lamp((-6, -9, 9), (0, 0, 0), 1700, 2.5, (1, .95, .88)); lamp((9, -4, 5), (0, 0, 0), 700, 3, (.72, .82, 1)); lamp((-5, -6, -4), (0, 0, 0), 220, 3, (1, .7, .5)); lamp((-9, 3, 7), (0, 0, 4), 900, 5, (.9, .92, 1))
shoot(OUT, cam, to, WIDE, w, h, 40, ambient=.35, tint=(.5, .52, .6))
cam, to = V(*cam), V(*to); fw = (to-cam)/np.linalg.norm(to-cam); rt = np.cross(fw, V(0, 0, 1)); rt /= np.linalg.norm(rt); up = np.cross(rt, fw); big = max(w, h)
px = lambda p: (float((p-to)@rt/WIDE*big+w/2), float(h/2-(p-to)@up/WIDE*big)); t = np.linspace(0, 1, 90); g = {}
g['guard'] = [px(W((0, 0, -.1)))]*2; g['grip'] = [px(W((0, 0, -1.6)))]*2; g['groove'] = [px(W((0, -.12, .15+k*(min(END, L)-.4)))) for k in t]
if KIND == 'broken':
    for nm, s, j in (('left', -1, jag[0]), ('right', 1, jag[-1])): g[nm] = [px(W((s*taper(z), 0, z))) for z in END+j-.15+(L-END-j+.15)*t]
    g['break'] = [px(W((u*taper(END), -.03, END+j))) for u, j in zip(us, jag)]
json.dump(g, open(OUT[:-3]+'json', 'w'))
