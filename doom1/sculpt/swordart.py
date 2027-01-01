"""Doom Zoom: the knight's sword in your hand, every picture of it. swordart.py outdir [names...]
Each picture is Doom's own size and has Doom's own colors. points.json says where the blade runs in them: her light is drawn by the game."""
import sys, json, os; sys.path.insert(0, '/home/claude/uz/sculpt'); from clay import *
OUT = sys.argv[1]; ONLY = sys.argv[2:]; os.makedirs(OUT, exist_ok=True)
lin = lambda h: np.array([((int(h[i:i+2], 16)/255)**2.2) for i in (0, 2, 4)]); un = lambda a: a/np.linalg.norm(a)
# where the guard is (units; the middle of the screen is 0 0), where the blade points (right, away, up), and how far it is turned round itself
POSES = dict(
  A=((2.7, -2.75), (-.25, .72, .64), 0),                                                                   # ready
  B=((5.6, -1.0), (.62, .05, .78), 0), C=((2.6, -1.9), (-.50, .74, .45), 20), D=((-1.9, -2.5), (-.90, .36, .12), 35), E=((-4.9, -2.9), (-.93, .05, -.30), 40),         # from the right to the left
  F=((-4.4, -1.7), (-.80, .1, .55), 30), G=((.4, -2.1), (.28, .80, .52), 0), H=((4.2, -2.4), (.84, .48, .20), -25), I=((6.6, -3.2), (.95, .1, -.12), -30),            # and back
  J=((2.9, 1.5), (.05, -.35, .93), 0), K=((1.9, -.3), (-.16, .45, .87), 0), L=((1.0, -3.5), (-.24, .86, .44), 0), M=((.8, -4.3), (-.30, .88, .18), 0),                # over your head, and down
  N=((1.5, -2.9), (-.22, .90, .36), 0),                                                                     # ahead
  O=((4.0, -.9), (-.965, .16, .20), 10),                                                                    # across, before you: nothing gets past
  P=((2.1, -2.0), (-.08, .22, .97), 0))                                                                     # held up
BIG = dict(A=((2.9, -2.9), (-.27, .80, .54), 0), B=((5.2, -1.6), (.50, .66, .56), 0), P=((2.3, -2.6), (-.10, .72, .69), 0), C=((2.6, -2.2), (-.52, .70, .50), -15))          # (the big one is held further out: so that you see all of it)
PX, W_, H_ = 24., 427, 200                # Doom's pixels for one unit
S = V(6.4, -7., -9.5); FORE, UP = 6.6, 7.4
def elbow(w):
    d = S-w; l = min(np.linalg.norm(d), FORE+UP-.05); d = un(d); a = (FORE**2-UP**2+l*l)/(2*l); h = math.sqrt(max(FORE**2-a*a, 0)); n = V(.75, .1, -.5); n = un(n-d*(n@d)); return w+d*a+n*h
def stand(pose):
    (ox, oz), b, tw = pose; O, B = V(ox*.9, 0, oz*.9), un(V(*b)); X = V(.8, -.2, -.5)
    for _ in range(12):
        x = un(X-B*(X@B)); y = np.cross(B, x); T = np.stack([x, y, B], 1); w = O+T@V(.92, -.06, -2.38); X = .4*X+.6*un(elbow(w)-O)
    if tw: a = math.radians(tw); x, y = x*math.cos(a)+y*math.sin(a), y*math.cos(a)-x*math.sin(a); T = np.stack([x, y, B], 1)
    return O, T
def steel(nm, rough=.34, metal=.75, noise=11.): m = skin(nm, rough, spec=.8, noise=noise); m.node_tree.nodes['Principled BSDF'].inputs['Metallic'].default_value = metal; return m
def tone(q, a, b, c=None, f=3.1, hard=2.2):
    n = .5+.28*np.sin(q[:, 0]*f*1.7+1.3*np.sin(q[:, 2]*f))+.28*np.cos(q[:, 2]*f*1.3+1.7*np.sin(q[:, 1]*f*1.9)); k = np.clip((n-.5)*hard+.5, 0, 1)[:, None]; o = lin(a)*(1-k)+lin(b)*k
    if c: r = np.clip((.5+.5*np.sin(q[:, 0]*7.1+q[:, 2]*4.3+2*np.sin(q[:, 1]*6))-.80)*5, 0, .75)[:, None]; o = o*(1-r)+lin(c)*r
    return o
A = ('b4b9c0', '70757d', '5a3e28'); GO = ('e0a83c', '8a5a1c', '3a2410')
us = np.array([-1, -.72, -.30, -.17, .17, .30, .72, 1.]); dy = np.array([0, .085, .13, .065, .065, .13, .085, 0]); JAG = lambda u: np.interp(u, [-1, -.5, 0, .3, 1], [-1.0, .10, -.45, .55, -.35])
L0, WB, END = 9.6, .56, 4.3; width = lambda z, L=L0, w=WB: w*(1-.46*(z/L))*np.where(z < L-1.3, 1., np.maximum(.02, (L-z)/1.3)**.85)
L1, WU = 12.4, 1.22          # what it is once she has put it together again
CR = [(4.3, None), (5.9, (.55, -.3)), (7.3, (-.5, .25)), (8.9, (.6, .2)), (10.4, (-.45, -.3))]
crack = lambda i, u: CR[i][0]+(JAG(u) if CR[i][1] is None else CR[i][1][0]*u+CR[i][1][1]*np.sin(u*4.1))
def draw(name, kind):
    reset(); O, T = stand((BIG if kind else {}).get(name, POSES[name])); C = lambda: Clay().at(O, T); W = lambda p: O+T@V(*p); loc = lambda v: (np.asarray(v)-O)@T; rng = np.random.default_rng(7)
    def put(c, nm, h, mat, *col, **k): v, f, m = c.mesh(h); add(nm, v, f, tone(loc(v), *col, **k), mat)
    def piece(nm, lo, hi, w, n=40, off=(0, 0, 0), tip=False):          # a length of the blade between two edges
        ring = []
        for t in np.linspace(0, 1, n):
            row = []
            for s in (-1, 1):
                for u, d in zip(us[::s] if s > 0 else us, dy[::s] if s > 0 else dy): z = lo(u)*(1-t)+hi(u)*t; ww = float(w(z)); row.append((u*ww+off[0], s*d*min(1, ww/.2)*(1.25 if kind else 1)+off[1], z+off[2]))
            ring.append(row)
        r = np.array(ring); k = r.shape[1]; v = r.reshape(-1, 3); f = [(i*k+j, i*k+(j+1) % k, (i+1)*k+(j+1) % k, (i+1)*k+j) for i in range(n-1) for j in range(k)]+[(e*k+j, e*k+j+1, e*k+k-2-j, e*k+k-1-j) for e in (0, n-1) for j in range(k//2-1)]
        col = tone(v, 'd2d6dc', '959aa2', '6b4a30', f=1.1, hard=1.2); g = (np.abs(np.tile(np.r_[us, us[::-1]], n)) < .2)[:, None]; add(nm, (T@v.T).T+O, f, np.where(g, col*.35, col), steel(nm, .28, .55, 6.), False)
    if not kind: piece('blade', lambda u: 0., lambda u: END+JAG(u), width, 90)
    else:
        wu = lambda z: width(z, L1, WU)*np.interp(z, [0, 3.2, 4.6], [.50, .56, 1.]); piece('blade', lambda u: 0., lambda u: END+JAG(u), lambda z: width(z)*1.08, 90)
        for i in range(1, 6):          # the pieces have come back, and hang in it
            lo = (lambda u, i=i: crack(i-1, u)+.13); hi = (lambda u, i=i: crack(i, u)-.13) if i < 5 else (lambda u: L1-.02); piece(f's{i}', lo, hi, lambda z: wu(z)*.90, 30, (.05*(-1)**i, 0, 0))
    gold = lambda nm: steel(nm, .32, .7, 9.); c = C(); c.cone((-1.62, 0, -.12), (1.62, 0, -.12), .17, .17, .04).egg((0, 0, -.10), (.46, .30, .26), k=.12)
    for s in (-1, 1): c.egg((s*1.66, 0, -.10), (.20, .22, .24), k=.08).cone((s*1.5, 0, -.12), (s*1.28, 0, -.12), .215, .215, .02)
    put(c, 'guard', .03, gold('g'), *GO)
    for s in (-1, 1): c = C(); c.egg((0, s*.27, -.10), (.15, .09, .15)); v, f, m = c.mesh(.02); add('gem', v, f, np.tile(lin('a81418'), (len(v), 1)), skin('gem', .12, spec=1., glow=.25))
    c = C(); c.cone((0, 0, -3.3), (0, 0, -.2), .20, .235, .03); put(c, 'grip', .03, skin('grip', .7, spec=.25, noise=16.), '7a1e18', '43100e')
    c = C(); t = np.linspace(0, 1, 200); c.tube([(math.cos(a)*.235, math.sin(a)*.235, -3.2+2.95*k, .035) for a, k in zip(t*2*math.pi*11, t)], .01, n=1); put(c, 'wire', .025, gold('w'), 'c89a48', '7a5626')
    c = C(); c.egg((0, 0, -3.62), (.46, .30, .46), k=.05).egg((0, 0, -3.62), (.22, .36, .22), k=.03).cone((0, 0, -3.32), (0, 0, -3.2), .27, .27, .03); put(c, 'pommel', .03, gold('p'), *GO)
    # his gauntlet
    z0 = -.72; hide, plates = C(), C()
    for i, (r, out) in enumerate(((.225, .02), (.235, .05), (.225, .02), (.20, -.05))):
        z = z0-.43*i; P = [(.66+out, .34, z-.06), (.30, .72, z+.02), (-.24, .64, z+.05), (-.56-out, .24, z+.02), (-.60-out, -.18, z-.05), (-.34, -.46, z-.11), (-.06, -.48, z-.13)]; F = [(*p, r*s) for p, s in zip(P, (1.1, 1.05, 1., 1.02, .96, .92, .80))]
        hide.tube([(*p[:3], p[3]*.86) for p in F], .03); q = spline(np.array(F), 7); N_ = len(q)-1; cuts = [1, 6, 11, 16, 21, 26, 31, N_]
        for a, b in zip(cuts[:-1], cuts[1:]):
            for m_ in range(a, b): u = (m_-a)/(b-a); plates.cone(q[m_][:3], q[m_+1][:3], q[m_][3]*(.93+.20*u), q[m_+1][3]*(.93+.20*(u+1/(b-a))), .002)
        plates.egg(q[-1][:3], (q[-1][3]*1.02,)*3, k=.03); k_ = q[8]; plates.egg((k_[0]+.02, k_[1]+.06, k_[2]), (.20, .17, .20), k=.06)
    hide.egg((.58, .04, z0-.70), (.38, .46, .84), k=.2).tube([(.70, -.24, z0-.9, .27), (.66, -.50, z0-.38, .225), (.38, -.62, z0+.00, .22), (.04, -.58, z0+.18, .20)], .06)
    TH = spline(np.array([(.74, -.30, z0-.86, .31), (.70, -.54, z0-.36, .255), (.42, -.66, z0+.02, .25), (.06, -.62, z0+.20, .225), (-.24, -.54, z0+.27, .18)]), 6)
    for a in range(0, len(TH)-3, 4): b = min(a+4, len(TH)-1); plates.cone(TH[a][:3], TH[b][:3], TH[a][3]*.95, TH[b][3]*1.10, .002)
    plates.egg(TH[-1][:3], (.20, .20, .20), k=.03); put(hide, 'hide', .035, skin('hide', .75, spec=.2, noise=14.), '4a3424', '20140e'); put(plates, 'plates', .025, steel('pl'), *A)
    b = C(); b.egg((.74, .06, z0-.66), (.36, .50, .86), k=.1).egg((.66, -.28, z0-.98), (.32, .32, .50), (0, 16, 0), k=.15)
    for i in range(4): b.egg((.92, .38-.02*i, z0-.05-.43*i), (.20, .24, .20), k=.06)
    put(b, 'back', .03, steel('bk'), *A)
    # and the rest of his arm: there is no skin to be seen
    wr = O+T@V(.92, -.06, z0-1.66); el = elbow(wr); d = un(el-wr); far = np.linalg.norm(el-wr)
    def lame(at, d, r0, r1, l, nm, rim=False, rivets=True):
        a = V(*at); u = np.cross(d, V(.1, 1, .2)); u = un(u); w = np.cross(d, u); N = 48; prof = [(0, r0), (.15, r0*1.05), (.6, (r0+r1)/2), (1., r1), (1., r1-.07), (.6, (r0+r1)/2-.07), (0, r0-.07)]; vv = np.array([tuple(a+d*l*t+(u*math.cos(p)*1.06+w*math.sin(p)*.94)*r) for t, r in prof for p in np.linspace(0, 2*math.pi, N, endpoint=False)])
        ff = [(i*N+j, i*N+(j+1) % N, (i+1)*N+(j+1) % N, (i+1)*N+j) for i in range(len(prof)-1) for j in range(N)]; add(nm, vv, ff, tone(loc(vv), *A), steel(nm)); ring = lambda k, r: [(*(a+d*l*k+(u*math.cos(p)*1.06+w*math.sin(p)*.94)*r), .065) for p in np.linspace(0, 2*math.pi, 40)]
        if rim: c = Clay(); c.tube(ring(.985, r1-.02), .01, n=2); v, f, m = c.mesh(.03); add('rim', v, f, tone(loc(v), *GO[:2]), gold('r'))
        if rivets:
            for p in np.linspace(.3, 2*math.pi+.3, 7)[:-1]: c = Clay(); c.egg(tuple(a+d*l*.72+(u*math.cos(p)*1.06+w*math.sin(p)*.94)*((r0+r1)/2+.06)), (.06,)*3); v, f, m = c.mesh(.03); add('rivet', v, f, np.tile(lin('d8dce2'), (len(v), 1)), steel('rv', .2))
    for i in range(3): lame(wr+d*(-.42+.27*i), d, .56-.03*i, .60-.02*i, .42, f'w{i}', rivets=i == 1)
    lame(wr+d*1.2, d, .66, 1.08, far-1.5, 'vamb', rivets=False); lame(wr+d*.40, d, .55, 1.04, 1.7, 'cuff', True)
    for i in range(3): lame(el-d*(.95-.34*i), d, 1.06+.03*i, 1.13+.03*i, .48, f'e{i}', rivets=i == 0)
    c = Clay(); c.egg(tuple(el), (1.16, 1.16, 1.16), k=.05); v, f, m = c.mesh(.06); add('cop', v, f, tone(loc(v), *A), steel('cp')); o_ = un(el-(wr+S)/2); c = Clay(); c.cone(tuple(el+o_*.7), tuple(el+o_*1.75), .55, .05, .1); v, f, m = c.mesh(.04); add('spike', v, f, tone(loc(v), *GO[:2]), gold('sp'))
    u_ = un(S-el)
    for i in range(5): lame(el+u_*(.5+1.35*i), u_, 1.10+.05*i, 1.24+.05*i, 1.7, f'u{i}', i == 0, False)
    lamp((-6, -9, 9), (0, 0, 0), 1700, 2.5, (1, .95, .88)); lamp((9, -4, 5), (0, 0, 0), 700, 3, (.72, .82, 1)); lamp((-5, -6, -4), (0, 0, 0), 220, 3, (1, .7, .5)); lamp((-9, 3, 7), (0, 0, 4), 900, 5, (.9, .92, 1))
    if kind: g = W((0, -2.5, 6.)); lamp(tuple(g), tuple(W((0, 0, 1.))), 420, 2., (1, .74, .3))
    WIDE = W_/PX; p_ = f'{OUT}/raw_{name}{kind}.png'; shoot(p_, (0, -30, 0), (0, 0, 0), WIDE, W_*4, 960, 26, ambient=.35, tint=(.5, .52, .6))
    px = lambda p: [round(float(p[0]*PX+160), 2), round(float(100-p[2]*PX*3/3.6), 2)]          # in Doom's 320 by 200
    w = (lambda z: float(width(z))) if not kind else (lambda z: float(wu(z))); L = L1 if kind else L0; g = dict(base=px(W((0, -.12, .15))), tip=px(W((0, 0, L))))
    g['cut'] = [px(W((u*w(END+JAG(u)) if not kind else u*width(END)*1.08, -.05, END+JAG(u)))) for u in (-1, -.5, 0, .3, 1)]
    for nm, s in (('left', -1), ('right', 1)): z1 = END+float(JAG(s)); g[nm] = [px(W((s*w(z), 0, z))) for z in (z1-.1, z1*.5+(L-1.3)*.5, L-1.3)]
    if kind: g['cracks'] = [[px(W((u*w(crack(i, u)), -.05, crack(i, u)))) for u in (-1, 0, 1)] for i in range(1, 5)]
    return g
PTS = json.load(open(f'{OUT}/points.json')) if ONLY and os.path.exists(f'{OUT}/points.json') else {}
for k in ONLY or [n+str(q) for q in (0, 1) for n in POSES]: PTS[k] = draw(k[0], int(k[1])); json.dump(PTS, open(f'{OUT}/points_{"".join(ONLY) or "all"}.json', 'w'))
