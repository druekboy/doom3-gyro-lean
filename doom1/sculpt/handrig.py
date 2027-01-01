"""Doom Zoom: a hand with bones in it. Millimetres. The grip runs up z through the middle; the hand is a right one, and you look at it from behind (y goes
away from you). Each finger is closed round the grip joint by joint: a bone lies against it, and where it ends the next one begins.
handrig.py out.png bones|armor|both view"""
import sys, json, os; sys.path.insert(0, '/home/claude/uz/sculpt'); from clay import *
un = lambda a: np.asarray(a, float)/np.linalg.norm(a); lin = lambda h: np.array([((int(h[i:i+2], 16)/255)**2.2) for i in (0, 2, 4)])
GRIP = 12.
# lengths of the bones from the knuckle on (near, middle, far), of the one in the palm, and how thick the finger is there
BONE = dict(index=((39.8, 22.4, 15.8), 68.1), middle=((44.6, 26.3, 17.4), 64.6), ring=((41.4, 25.7, 17.3), 58.0), little=((32.7, 18.1, 15.9), 53.7)); NAMES = list(BONE)
THICK = dict(index=(9.6, 8.4, 7.2), middle=(9.8, 8.6, 7.4), ring=(9.2, 8.0, 6.9), little=(8.0, 7.0, 6.1))
# the knuckles: not in a row. The middle one stands highest, the little one is furthest back and folds in the most
KNUCK = dict(index=(28.5, 30, 31.), middle=(30., 25, 10.), ring=(28.5, 18, -11.), little=(25.5, 9, -30.))          # how far from the grip, where round it, how high
LIMIT = dict(near=92, middle=108, far=75)
def finger(nm):
    slack = SLACK[nm]*LOOSE
    L, r = BONE[nm][0], THICK[nm]; d, a, z = KNUCK[nm]; a = math.radians(a); P = [V(d*math.cos(a), d*math.sin(a), z)]; way = None; bends = []
    drop = (-.05 if nm == 'index' else -.02)-.03*slack          # they don't run level: all of them point at the root of the thumb
    for k in range(3):
        p = P[-1]; c = GRIP+slack*(k > 0)+r[k]*(.93 if k else .98); q = p[:2]; dist = np.linalg.norm(q); base = math.atan2(-q[1], -q[0]); off = math.asin(min(1, c/max(dist, c))); w = base-off          # the line that just touches the grip, going round to the left
        u = V(math.cos(w), math.sin(w), drop*(k+1)*.5); u = un(u)
        if way is not None: bends.append(math.degrees(math.acos(np.clip(u@way, -1, 1))))
        way = u; P.append(p+u*L[k])
    return P, bends
THUMB = [V(13, -50, 15), V(-1, -33, 46), V(-27, -20, 38), V(-33, 1.5, 28)]; TTH = (12., 10.4, 9.0)
# (held to what they are: 46, 31.6 and 21.7)
for k, l in enumerate((46.2, 31.6, 21.7)): THUMB[k+1] = THUMB[k]+un(THUMB[k+1]-THUMB[k])*l
WRIST = V(23, -62, -3.)
def palm(nm): i = NAMES.index(nm); return V(20+2.5*i, -45+1.0*i, 12-8.5*i)
BEND = float(os.environ.get('BEND', 139.5)); ROLL = math.radians(float(os.environ.get('ROLL', 0))); LOOSE = float(os.environ.get('LOOSE', 0)); SLACK = dict(index=0., middle=.8, ring=2.6, little=5.)
ARM = un(V(.13, -.63, 0))*math.sin(math.radians(BEND))+V(0, 0, math.cos(math.radians(BEND)))          # the forearm: the grip lies across the palm, not square to it
# ---------------------------------------------------------------- what it is made of
def steel(nm, rough=.30, bev=.9, noise=.35):
    m = skin(nm, rough, spec=.8, noise=noise); n, l = m.node_tree.nodes, m.node_tree.links; b = n['Principled BSDF']; b.inputs['Metallic'].default_value = .82
    w = n.new('ShaderNodeBevel'); w.samples = 6; w.inputs['Radius'].default_value = bev
    if b.inputs['Normal'].links: l.new(b.inputs['Normal'].links[0].from_socket, w.inputs['Normal'])
    l.new(w.outputs['Normal'], b.inputs['Normal']); return m
A, GO = ('dfe4ea', '8f969f', '6a5038'), ('e0a83c', '8a5a1c', '3a2410')
def tone(q, a, b, c=None, f=.085, hard=1.8):
    n = .5+.28*np.sin(q[:, 0]*f*1.7+1.3*np.sin(q[:, 2]*f))+.28*np.cos(q[:, 2]*f*1.3+1.7*np.sin(q[:, 1]*f*1.9)); k = np.clip((n-.5)*hard+.5, 0, 1)[:, None]; o = lin(a)*(1-k)+lin(b)*k
    if c: r = np.clip((.5+.5*np.sin(q[:, 0]*.17+q[:, 2]*.11+2*np.sin(q[:, 1]*.15))-.84)*5, 0, .7)[:, None]; o = o*(1-r)+lin(c)*r
    return o
class Hand:
    """where it is: T turns it, o puts it, s makes it big (units for a millimetre)"""
    def __init__(s, T=np.eye(3), o=(0, 0, 0), size=1/40.): s.T, s.o, s.s = np.array(T), np.array(o, float), size; s.mat = {}
    def W(s, v): return (s.T@(np.asarray(v, float)*s.s).T).T+s.o
    def X(s, v): v = np.asarray(v, float); c, n = math.cos(ROLL), math.sin(ROLL); return s.W(np.stack([-v[..., 1]*c-v[..., 0]*n, v[..., 0]*c-v[..., 1]*n, v[..., 2]], -1))          # the sword's own: the edge looks the way the knuckles do, in one plane with the forearm
    def m(s, nm, f): s.mat.setdefault(nm, f()); return s.mat[nm]
    def hard(s, nm, v, f, col, mat): v = np.array(v, float); add(nm, s.W(v), np.array(f), tone(v, *col) if isinstance(col, tuple) else np.tile(lin(col), (len(v), 1)), mat, False)
    def soft(s, c, h, nm, col, mat): v, f, _ = c.mesh(h); add(nm, s.W(v), f, tone(v, *col) if isinstance(col, tuple) else np.tile(lin(col), (len(v), 1)), mat)
    # a plate over a bone: seven flat faces with a ridge down the middle, and a turned edge where the next one goes under it
    def plate(s, nm, a, b, up, w, h, over=2.2, start=0., point=0., flat=.5, mat=None, col=A):
        a, b = np.array(a, float), np.array(b, float); t = un(b-a); up = un(up-t*(up@t)); sd = np.cross(t, up); L = np.linalg.norm(b-a); mat = mat or s.m('steel', lambda: steel('steel'))
        sec = [(-1., -.55), (-1.02, .18), (-.72, .74), (-.24, 1.), (.24, 1.), (.72, .74), (1.02, .18), (1., -.55)]; cut = ((start, .97, .0), (start+1.2, 1., .02), (L*.5, 1., .03), (L+over-2.0, 1.05, .08), (L+over-.9, 1.13, .22), (L+over, 1.10, .16)); v, f = [], []
        for x, g, lift in cut:
            for j, (p, q) in enumerate(sec): v.append(a+t*(x+(point*max(0, 1-abs(p)*1.5) if x > L*.6 else 0))+sd*p*w*g+up*(q*h*g+lift*2.2+(flat if j in (3, 4) else 0)))
        n, k = len(sec), len(cut); inn = len(v); v += [p-up*1.5 if 0 < j % n < n-1 else p+sd*(1.5 if j % n == 0 else -1.5) for j, p in enumerate(list(v))]
        for i in range(k-1):
            for j in range(n-1): q = (i*n+j, i*n+j+1, (i+1)*n+j+1, (i+1)*n+j); f += [q, tuple(inn+z for z in q[::-1])]
        for j in range(n-1): f += [(j+1, j, inn+j, inn+j+1), ((k-1)*n+j, (k-1)*n+j+1, inn+(k-1)*n+j+1, inn+(k-1)*n+j)]
        for i in range(k-1): f += [(i*n, (i+1)*n, inn+(i+1)*n, inn+i*n), ((i+1)*n+n-1, i*n+n-1, inn+i*n+n-1, inn+(i+1)*n+n-1)]
        s.hard(nm, v, f, col, mat)
    # a joint: a cap with a point to it, like a cut stone
    def cap(s, nm, c, up, t, r, h, mat=None, col=A, n=6):
        up, t = un(up), un(t-up*(t@up)); sd = np.cross(t, up); v, f = [], []
        for g, q in ((1., -.35), (1.02, .25), (.66, .78), (.16, 1.)): v += [np.array(c)+(t*math.cos(z)+sd*math.sin(z)*1.08)*r*g+up*h*q for z in np.linspace(0, 2*math.pi, n, endpoint=False)+math.pi/n]
        for i in range(3): f += [(i*n+j, i*n+(j+1) % n, (i+1)*n+(j+1) % n, (i+1)*n+j) for j in range(n)]
        v.append(np.array(c)+up*h*1.02); e = len(v)-1; f4 = [(3*n+j, 3*n+(j+1) % n, e, e) for j in range(n)]; s.hard(nm, v, f+[(a, b, c_, c_) for a, b, c_, _ in []], col, mat or s.m('steel', lambda: steel('steel'))); s.hard(nm+'t', v, [(a, b, c_) for a, b, c_, _ in f4], col, mat or s.mat['steel'])
    # a ring of flat faces
    def ring(s, nm, a, d, r0, r1, l, n=10, flat=.86, ridge=1.07, mat=None, col=A, twist=0., wall=2.2):
        a, d = np.array(a, float), un(d); u = un(np.cross(d, V(0, 0, 1))); w = np.cross(d, u); v, f = [], []; prof = ((0, r0*.97), (1.5, r0), (l*.5, (r0+r1)/2*1.01), (l-2.2, r1*.995), (l-1., r1*1.05), (l, r1*1.03)); prof += tuple((x, q-wall) for x, q in prof[::-1])
        for x, q in prof:
            for j in range(n): z = 2*math.pi*(j+.5)/n+twist; g = ridge if j in (n//4, ) else 1.; v.append(a+d*x+(u*math.cos(z)+w*math.sin(z)*flat)*q*g)
        k = len(prof); f = [(i*n+j, i*n+(j+1) % n, ((i+1) % k)*n+(j+1) % n, ((i+1) % k)*n+j) for i in range(k) for j in range(n)]; s.hard(nm, v, f, col, mat or s.m('steel', lambda: steel('steel')))
        return [a+d*(l*.72)+(u*math.cos(z)+w*math.sin(z)*flat)*((r0+r1)/2+.6) for z in (2*math.pi*(j+1)/n+twist for j in range(n))]
    def rivet(s, at, r=1.5, col='dfe3e8'): c = Clay(); c.egg(tuple(at), (r, r, r)); s.soft(c, .55, 'rivet', col, s.m('rivet', lambda: steel('rivet', .2, .1)))

    def bones(s):
        iv = s.m('bone', lambda: skin('bone', .55, spec=.35, noise=.4, sss=.05)); B = ('eadcb8', 'b89a6c', None)
        def bone(a, b, r, h0=1.45, h1=1.35):          # a shaft that is thin in the middle, and a head at each end
            c = Clay(); t = un(b-a); l = np.linalg.norm(b-a); c.tube([(*(a+t*l*k), r*q) for k, q in ((.03, 1.25), (.16, .95), (.5, .70), (.84, .88), (.97, 1.15))], .6); sd = un(np.cross(t, V(.2, .1, 1))); [c.egg(tuple(a+t*l*.02+sd*r*.45*z), (r*h0*.72,)*3, k=1.2).egg(tuple(a+t*l*.965+sd*r*.48*z), (r*h1*.70,)*3, k=1.2) for z in (-1, 1)]; s.soft(c, .8, 'bone', B, iv)
        for nm in NAMES:
            P, _ = finger(nm); r = THICK[nm][0]*.50; bone(palm(nm), P[0], r*1.08, 1.3, 1.6)
            for k in range(3): bone(P[k], P[k+1], r*(1., .88, .72)[k], 1.45, 1.3 if k < 2 else .9)
        for k in range(3): bone(THUMB[k], THUMB[k+1], (6.2, 5.4, 4.4)[k])
        rng = np.random.default_rng(3); c = Clay()          # eight small ones in the wrist
        for p in ((20, -52, 12), (22, -51, 3), (25, -50, -6), (27, -49, -14), (19, -62, 8), (23, -62, -1), (27, -60, -10), (30, -57, -17)): c.egg(p, tuple(rng.uniform(5., 6.8, 3)), tuple(rng.uniform(-30, 30, 3)), k=.4)
        s.soft(c, .8, 'carpus', B, iv); u = un(np.cross(ARM, V(1, 0, 0))); bone(WRIST+ARM*8+u*9, WRIST+ARM*190+u*12, 9.5, 1.5, 1.); bone(WRIST+ARM*6-u*11+V(4, 0, 0), WRIST+ARM*190-u*13, 7.2, 1.3, 1.)

    def armor(s):
        hide = s.m('hide', lambda: skin('hide', .75, spec=.18, noise=.5)); HC = ('33231a', '130c08', None); c = Clay()
        # leather inside it: as thick as a finger is, thicker where the joints are, and it ends where the finger ends
        for nm in NAMES:
            P, _ = finger(nm); r = THICK[nm]
            for k in range(3): c.cone(tuple(P[k]), tuple(P[k+1]-(P[k+1]-P[k])*(.0 if k < 2 else .22)), r[k]*.90, r[min(k+1, 2)]*.90 if k < 2 else r[2]*.82, 1.1)
            c.cone(tuple(palm(nm)), tuple(P[0]), 10., 10.5, 5.)
        c.egg((17, -32, 4), (11, 20, 24), (0, 0, 8), k=6).egg((15, -40, -16), (12, 15, 16), k=6).egg((7, -40, 22), (12, 15, 14), (20, 0, 20), k=6)          # the ball of the thumb, the heel
        for k in range(3): c.cone(tuple(THUMB[k]), tuple(THUMB[k+1]-(THUMB[k+1]-THUMB[k])*(0 if k < 2 else .25)), TTH[k]*.95, (TTH[1]*.95, TTH[2]*.95, TTH[2]*.8)[k], 2.)
        c.cone(tuple(WRIST+V(0, 12, 0)), tuple(WRIST+ARM*2), 15, 14, 4); s.soft(c, .9, 'hide', HC, hide); c = Clay(); c.egg(tuple(WRIST), (25, 25, 25)).cone(tuple(WRIST), tuple(WRIST+ARM*40), 25, 28, 3); s.soft(c, .9, 'v9', ('6c7076', '3a3d42', None), s.m('mail', lambda: steel('mail', .5, .5, 1.)))
        out = lambda p: un(V(p[0], p[1], 0))
        # two plates and a cap to each finger bone: the long one is the longest, and where it bends there is a gap with leather in it
        for nm in NAMES:
            P, _ = finger(nm); r = THICK[nm]
            for k in range(3):
                a, b = P[k], P[k+1]; t = un(b-a); md = (a+b)/2; up = un(out(md)-t*(out(md)@t)); w, h = r[k]*1.06, r[k]*1.10; L = np.linalg.norm(b-a)
                if k == 0: s.plate('p', a+t*L*.50, a+t*L*.84, up, w*.96, h*.98, 1.5); s.plate('p', a+t*L*.17, a+t*L*.50, up, w*1.02, h*1.06, 2.4)
                elif k == 1: s.plate('p', a+t*L*.24, a+t*L*.80, up, w, h, 1.8)
                else: s.plate('p', a+t*L*.20, a+t*L*.80, up, w, h*.98, 2.2, point=3.5)
                if k:          # the joint itself, out at the corner
                    u0 = un(out(P[k])); s.cap('c', P[k]+u0*r[k]*.72, u0, t, r[k]*.86, r[k]*.62)
        # the knuckles: one plate for all four of them, with a point on each
        K = [finger(nm)[0][0] for nm in NAMES]; dors = [un(np.cross(K[i]-palm(nm), V(0, 0, 1))*V(1, 1, 0)+V(.25, 0, 0)) for i, nm in enumerate(NAMES)]
        for i, nm in enumerate(NAMES): mc = un(K[i]-palm(nm)); u = un(V(.80, .60, 0)); s.cap('k', K[i]+u*THICK[nm][0]*.70, u, mc, THICK[nm][0]*1.12, THICK[nm][0]*.95, n=4)
        # the back of the hand: three plates across it, each folded over every bone under it
        rows = ((.94, .62, 11.8), (.66, .34, 12.8), (.38, .02, 13.4), (.06, -.34, 13.8))
        for q, (f0, f1, hi) in enumerate(rows):
            v, f = [], []; cols = []
            for i, nm in enumerate(NAMES):
                p0, p1 = palm(nm)+(K[i]-palm(nm))*f0, palm(nm)+(K[i]-palm(nm))*f1; cols += [(p0, p1, hi+2.6)]
                if i < 3: n2 = NAMES[i+1]; g0, g1 = palm(n2)+(K[i+1]-palm(n2))*f0, palm(n2)+(K[i+1]-palm(n2))*f1; cols += [((p0+g0)/2, (p1+g1)/2, hi-.4)]
            e0 = cols[0]; cols = [(e0[0]+V(-7, 0, 11), e0[1]+V(-7, 0, 11), hi-4.)]+cols; e1 = cols[-1]; cols += [(e1[0]+V(-8, 0, -10), e1[1]+V(-8, 0, -10), hi-4.)]; X_ = V(1, .10, 0)
            for g, lift in ((0., 1.6), (.12, .6), (.9, .0), (1., 1.2)): v += [a*(1-g)+b*g+X_*(h+lift) for a, b, h in cols]
            n = len(cols); inn = len(v); v += [p-X_*1.8 for p in v]; f = [(i*n+j, i*n+j+1, (i+1)*n+j+1, (i+1)*n+j) for i in range(3) for j in range(n-1)]; f += [tuple(inn+z for z in g[::-1]) for g in f]; f += [(j+1, j, inn+j, inn+j+1) for j in range(n-1)]+[(3*n+j, 3*n+j+1, inn+3*n+j+1, inn+3*n+j) for j in range(n-1)]+[((i+1)*n, i*n, inn+i*n, inn+(i+1)*n) for i in range(3)]+[(i*n+n-1, (i+1)*n+n-1, inn+(i+1)*n+n-1, inn+i*n+n-1) for i in range(3)]
            s.hard('b', v, f, A, s.m('steel', lambda: steel('steel')))
        # the thumb: it lies across, and has a plate of its own for the ball of it
        for k in range(3):
            a, b = THUMB[k], THUMB[k+1]; t = un(b-a); L = np.linalg.norm(b-a); up = (un(V(-.45, -.80, .42)), un(V(-.55, -.72, .42)), un(V(-.95, -.15, .30)))[k]; r = TTH[k]
            if k == 0: s.plate('t', a+t*L*.52, a+t*L*.88, up, r*1.16, r*1.05, 2.); s.plate('t', a+t*L*.14, a+t*L*.56, up, r*1.34, r*1.18, 2.6); s.plate('t', a-t*L*.22, a+t*L*.18, up, r*1.46, r*1.22, 2.6)
            else: s.plate('t', a+t*L*.20, a+t*L*.80, up, r*1.06, r*1.06, 2.2, point=4. if k == 2 else 0)
            if k: s.cap('tc', a+up*r*.62, up, t, r*.90, r*.62)
        # wrist and cuff
        # a strong man's arm in it: it swells from the wrist on, over the muscle, and goes in again at the elbow
        for i in range(3): s.ring(f'w{i}', WRIST+ARM*(-9+9.5*i), ARM, 29.5+2.2*i, 32.+2.4*i, 13.5, 10)
        R = s.ring('cuff', WRIST+ARM*20, ARM, 34, 56, 76, 10, ridge=1.10); [s.rivet(p, 1.9) for p in R]
        g = s.m('gold', lambda: steel('gold', .28, .8)); s.ring('rim', WRIST+ARM*92, ARM, 56.5, 59, 8, 10, ridge=1.10, mat=g, col=GO)
        for i, (r0, r1) in enumerate(((49, 57), (58, 53))): s.ring(f'v{i}', WRIST+ARM*(84+92*i), ARM, r0, r1, 96, 10, ridge=1.08)

    # the blade: a stump, and six pieces. So many of them are back; and the lines that hold them (for her light)
    def blade(s, have=0, stump=132., part=66., wide=29., grow=1.0):
        m = s.m('blade', lambda: steel('blade', .24, .7, .12)); us = np.array([-1, -.70, -.26, -.13, .13, .26, .70, 1.]); dy = np.array([.25, 4.6, 6.4, 3.0, 3.0, 6.4, 4.6, .25]); whole = stump+6*part; z_ = 62.
        W_ = lambda z: wide*(1-.40*np.clip(z/whole, 0, 1))*np.where(z < whole-58, 1., np.maximum(.03, (whole-z)/58.)**.8)
        rng = np.random.default_rng(12); J = [lambda u: 0*u]+[(lambda u, i=i, a=rng.uniform(-30, 30), b=rng.uniform(5, 14), c=rng.uniform(0, 6), k=rng.uniform(2.5, 5): stump+part*i+a*u+b*np.sin(k*u+c)+7*np.sign(np.sin(7*u+c*2))) for i in range(6)]+[lambda u: whole+0*u]; gaps = []
        for i in range(0, have+1):
            g = 0 if i == 0 else 5.; lo, hi = (lambda u, i=i: J[i](u)+g), (lambda u, i=i: J[i+1](u)-(0 if i == 6 else 2.)); big = 1. if i == 0 else 1.+.10*grow*min(1, have/6); off = (0, 0, 0) if i == 0 else (rng.uniform(-1.6, 1.6), rng.uniform(-1.5, 1.5), 0); ring = []
            for t in np.linspace(0, 1, 26):
                row = []
                for sg in (-1, 1):
                    for u, d in zip(us[::sg] if sg > 0 else us, dy[::sg] if sg > 0 else dy): z = float(lo(u)*(1-t)+hi(u)*t); w = float(W_(z))*big; row.append((u*w+off[0], sg*d*min(1, w/10)+off[1], z_+z))
                ring.append(row)
            r = np.array(ring); k = r.shape[1]; v = r.reshape(-1, 3); n = len(ring); f = [(a*k+j, a*k+(j+1) % k, (a+1)*k+(j+1) % k, (a+1)*k+j) for a in range(n-1) for j in range(k)]; ends = [(e*k+j, e*k+j+1, e*k+k-2-j, e*k+k-1-j)[::1 if e else -1] for e in (0, n-1) for j in range(k//2-1)]
            col = tone(v, 'e2e6ec', 'a2a8b0', '77583c', f=.03, hard=1.1); q = (np.abs(np.tile(np.r_[us, us[::-1]], n)) < .2)[:, None]; add('blade', s.X(v), np.array(f), np.where(q, col*.32, col), m, False); add('broken', s.X(v), np.array(ends), np.tile(lin('b4b9c2'), (len(v), 1)), s.m('broken', lambda: skin('broken', .55, spec=.5, noise=.5)), False)
        L = dict(cracks=[], edge=[[], []])
        for i in range(1, have+1): L['cracks'].append([(float(u*W_(J[i](u))), -6.5, z_+float(J[i](u))+1.5) for u in np.linspace(-1, 1, 9)])
        top = have; end = lambda u: float(J[top+1](u))
        for q, u in enumerate((-1., 1.)): a, b = float(J[1](u))-4, end(u); L['edge'][q] = [(float(u*W_(z)*(1+.10*grow*min(1, have/6))), 0., z_+z) for z in np.linspace(a, b, 30)]
        L['break'] = [(float(u*W_(J[top+1](u))), -6.5, z_+end(u)) for u in np.linspace(-1, 1, 9)]; L['fuller'] = [(0., -4., z_+z) for z in np.linspace(8, max(stump-10, end(0.)), 20)]; return L

    def grip(s, lo=-62, hi=52, sword=True):
        c = Clay(); c.cone((0, 0, lo), (0, 0, hi), GRIP*.86, GRIP*.96, .5); s.soft(c, .9, 'grip', ('7a1e18', '43100e', None), s.m('red', lambda: skin('red', .7, spec=.25, noise=.45)))
        t = np.linspace(0, 1, 300); c = Clay(); n = (hi-lo)/9.5; c.tube([(math.cos(z)*GRIP*.99, math.sin(z)*GRIP*.99, lo+(hi-lo)*k, 1.25) for z, k in zip(t*2*math.pi*n, t)], .2, n=1); g = s.m('gold', lambda: steel('gold', .28, .8)); s.soft(c, .8, 'wire', ('c89a48', '7a5626', None), g)
        if not sword: return
        c = Clay(); c.egg((0, 0, lo-14), (17, 11, 17), k=1).egg((0, 0, lo-14), (8, 13.5, 8), k=.5).cone((0, 0, lo-3), (0, 0, lo+2), 11, 11, .5); s.soft(c, .9, 'pommel', GO, g)
        v, f = [], []          # the guard: square iron, wider at its ends
        for x, w in ((-74, 8.2), (-66, 8.2), (-62, 5.4), (-16, 5.8), (-13, 9), (13, 9), (16, 5.8), (62, 5.4), (66, 8.2), (74, 8.2)): v += [V(x, math.cos(z)*w*1.15, hi+7+math.sin(z)*w) for z in np.linspace(0, 2*math.pi, 8, endpoint=False)+math.pi/8]
        f = [(i*8+j, i*8+(j+1) % 8, (i+1)*8+(j+1) % 8, (i+1)*8+j) for i in range(9) for j in range(8)]+[(e*8+j, e*8+j+1, e*8+6-j, e*8+7-j) for e in (0, 9) for j in range(3)]; v = np.array(v, float); add('guard', s.X(v), np.array(f), tone(v, *GO), g, False)
def lights(k=1.): lamp((-6, -9, 9), (0, 0, 0), 1700*k, 2.5, (1, .95, .88)); lamp((9, -4, 5), (0, 0, 0), 800*k, 3, (.72, .82, 1)); lamp((-5, -6, -4), (0, 0, 0), 240*k, 3, (1, .7, .5)); lamp((-9, 3, 7), (0, 0, 4), 900*k, 5, (.9, .92, 1))
# the hand where you would have it: at arm's length, a little to the right, low. B: where the blade points, F: where the elbow is
def stand(B, F):
    z = V(0, 0, 1); e1, f1 = ARM, un(F); e2, f2 = un(z-e1*(z@e1)), un(np.array(B, float)-f1*(np.array(B, float)@f1)); return np.stack([f1, f2, np.cross(f1, f2)], 1)@np.stack([e1, e2, np.cross(e1, e2)], 1).T
def eyes(path, w, h, fov, samples=30, ambient=.4):
    sc = bpy.context.scene; c = bpy.data.cameras.new('c'); c.type = 'PERSP'; c.angle = math.radians(fov); c.clip_start = .05; c.clip_end = 1000; o = bpy.data.objects.new('c', c); o.location = (0, 0, 0); o.rotation_euler = mathutils.Vector((0, 1, 0)).to_track_quat('-Z', 'Z').to_euler(); sc.collection.objects.link(o); sc.camera = o
    sc.render.engine = 'CYCLES'; sc.cycles.samples = samples; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 4; sc.render.film_transparent = True; sc.render.resolution_x = w; sc.render.resolution_y = h; sc.render.resolution_percentage = 100; sc.view_settings.view_transform = 'Standard'
    sc.world = bpy.data.worlds.new('w'); sc.world.use_nodes = True; b = sc.world.node_tree.nodes['Background']; b.inputs[0].default_value = (.5, .52, .6, 1); b.inputs[1].default_value = ambient; sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'; sc.render.filepath = path; bpy.ops.render.render(write_still=True)
if __name__ == '__main__':
    OUT, WHAT, VIEW = sys.argv[1:4]; reset()
    if VIEW.startswith('eye'):
        n = int(VIEW[3:]); Q = [float(q) for q in os.environ.get('POSE', '96 396 -112 -.16 .36 .92 .8 -.6 .0').split()]; at = V(*Q[:3])/40; B_ = un(V(*Q[3:6])); N_ = V(*Q[6:9]); N_ = un(N_-B_*(N_@B_)); h = Hand(stand(B_, math.cos(math.radians(BEND))*B_+math.sin(math.radians(BEND))*N_), at); small = int(os.environ.get('SMALL', 1))
        if WHAT == 'bones': h.bones()
        else: h.armor()
        h.grip(); L = h.blade(n); o = V(0, 9, 0); [lamp(tuple(V(*p)+o), tuple(o), e*float(os.environ.get('LIGHT', 1)), z, c) for p, e, z, c in (((-7, -11, 9), 1500, 3, (1, .95, .88)), ((9, -8, 5), 1000, 3, (.72, .82, 1)), ((-5, -10, -4), 300, 3, (1, .7, .5)), ((-9, 5, 8), 1100, 5, (.9, .92, 1)))]
        FOV = 78.; W_, H_ = 1708//small, 960//small; eyes(OUT, W_, H_, FOV, 30//small); k = W_/2/math.tan(math.radians(FOV/2)); px = lambda p: [float(W_/2+p[0]/p[1]*k)/W_, float(H_/2-p[2]/p[1]*k)/H_]; g = lambda P: [px(q) for q in h.X(P)]
        json.dump(dict(cracks=[g(c) for c in L['cracks']], edge=[g(e) for e in L['edge']], fuller=g(L['fuller']), **{'break': g(L['break'])}), open(OUT[:-3]+'json', 'w'))
    else:
        E = dict(left=(-14, 0, 62), right=(-14, 0, -78), front=(-12, 0, 168), three=(-16, 0, 205))[VIEW]; h = Hand(np.array(mathutils.Euler([math.radians(q) for q in E]).to_matrix()))
        if WHAT == 'bones': h.bones()
        else: h.armor()
        h.grip(); lights(1.25); c = h.W(V(8, -18, -8)); shoot(OUT, (c[0], -16, c[2]), (c[0], 0, c[2]), 5.6, 900, 760, 36, ambient=.45, tint=(.5, .52, .6))
