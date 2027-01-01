"""Doom Zoom: what she gives you. A grip that is as old as she is, and no blade: that is her thread. sword.py out.png a|b|c|d [hilt]
Writes the picture and beside it a json: where the thread goes, in the picture's own pixels."""
import sys, json; sys.path.insert(0, '/home/claude/uz/sculpt'); from clay import *
OUT, KIND = sys.argv[1], sys.argv[2]; BARE = 'hilt' in sys.argv; reset()
lin = lambda h: tuple(((int(h[i:i+2], 16)/255)**2.2) for i in (0, 2, 4)); flat = lambda n, h: np.tile(lin(h), (n, 1))
# the sword stands in the air like this: its own up is away from you and to the left
T = np.array((mathutils.Euler((0, math.radians(-6), 0)) if BARE else mathutils.Euler((math.radians(-20), math.radians(-24), math.radians(-20)), 'XYZ')).to_matrix()); O = V(0, 0, 0); W = lambda p: O+T@V(*p); C = lambda: Clay().at(O, T)
L = 3.7 if KIND == 'c' else 3.25          # how long the grip is
def put(c, name, h, mat, h0, h1=None, by=None):
    v, f, m = c.mesh(h); q = (v-O)@T; n = len(v); col = flat(n, h0)
    if h1: k = np.clip(by(q), 0, 1)[:, None]; col = col*(1-k)+flat(n, h1)*k
    add(name, v, f, col, mat); return q
bronze = lambda nm='bronze', r=.38: skin(nm, r, spec=.9, noise=14.); old = lambda q: .5+.5*np.sin(q[:, 2]*9+q[:, 0]*13)*np.cos(q[:, 1]*11)
cord, leather = skin('cord', .8, spec=.15, noise=26.), skin('leather', .7, spec=.25, noise=18.)
def winding(z0, z1, r, turns, w, h, two=True, squash=1.):          # a cord, round and round
    for s in ((1, -1) if two else (1,)):
        t = np.linspace(0, 1, int(turns*18)); a = s*t*turns*2*math.pi+(math.pi if s < 0 else 0); c = C(); c.tube([(math.cos(x)*r, math.sin(x)*r*squash, z0+(z1-z0)*k, w) for x, k in zip(a, t)], .01, n=1); put(c, 'cord%d' % s, .026, cord, h)
lines = {}
if KIND == 'a':          # her own head, old bronze. The thread comes out of her mouth
    c = C(); c.cone((0, 0, -L), (0, 0, .1), .25, .27, .05); put(c, 'grip', .03, leather, '2a1a14'); winding(-L+.15, -.35, .27, 9, .055, '4a3a30')
    m = skin('bronze', .34, scale=7., bump=.012, spec=.9); iv = skin('ivory', .35, spec=.6, noise=10.); c = C(); c.egg((.02, 0, .16), (.50, .44, .50), k=.15).egg((-.10, -.02, .66), (.50, .42, .44), (0, -14, 0), k=.2)
    c.tube([(-.24, -.02, .70, .32), (-.50, -.03, 1.12, .23), (-.60, -.04, 1.58, .18), (-.52, -.04, 1.92, .15)], .12).egg((-.52, -.06, 1.94), (.20, .20, .15), k=.06).tube([(-.72, -.06, 1.0, .08), (-.80, -.06, 1.35, .07), (-.74, -.06, 1.70, .05)], .06)          # the upper jaw, her nose
    c.tube([(.24, 0, .62, .25), (.50, -.02, .98, .17), (.66, -.03, 1.34, .13), (.62, -.03, 1.64, .10)], .1).egg((.60, -.03, 1.66), (.13, .14, .10), k=.05)                                                    # the lower one
    c.tube([(-.30, -.36, .98, .05), (-.52, -.36, .88, .10), (-.66, -.30, .66, .07), (-.62, -.26, .46, .03)], .05)                                            # her brow
    for s_ in (-1, 1): c.egg((-.60+.0, -.06+s_*.15, 2.02), (.05, .05, .07), k=.02, cut=1)
    c.egg((-.44, -.38, .78), (.13, .09, .11), k=.02, cut=1); put(c, 'head', .02, m, 'c08a3a', '40290f', old)
    c = C()
    for z, l, x in ((1.80, .30, -.42), (1.55, .17, -.42), (1.36, .15, -.38), (1.18, .13, -.30)): c.cone((x, -.13, z), (x+l, -.14, z+.05), .06, .012, .03)
    for z, l, x in ((1.52, .24, .55), (1.28, .14, .52), (1.08, .12, .44)): c.cone((x, -.12, z), (x-l, -.13, z+.06), .05, .012, .03)
    for y in (-.20, .20): c.tube([(-.46, y*1.5, .40, .14), (-.92, y*2.0, .16, .11), (-1.16, y*2.2, -.40, .08), (-1.02, y*2.2, -1.02, .025)], .07).tube([(-1.02, y*2.1, -.02, .07), (-1.38, y*2.4, .12, .05), (-1.50, y*2.4, .44, .012)], .04)
    put(c, 'ivory', .018, iv, 'efe2bc', 'a8875a', old); c = C()
    for i in range(7): a = i/6; c.tube([(.36+.10*a, -.10+.05*i, .62-.62*a, .09), (.72+.10*a, -.14+.06*i, .44-.66*a, .06), (.96-.1*a, -.16+.06*i, .52-.80*a, .012)], .04)
    put(c, 'mane', .02, bronze('mane', .5), '8a5a24', '2a180a', old); e = C(); e.egg((-.45, -.40, .78), (.09, .07, .08)); put(e, 'eye', .018, skin('eye', .2, glow=5.), 'ffb428')
    c = C(); c.egg((0, 0, -L-.1), (.36, .36, .22), k=.1).cone((0, 0, -L-.2), (0, 0, -L-.55), .2, .05, .12); put(c, 'pommel', .03, bronze('b2'), 'b07c34', '3c2a16', old)
    lines = dict(a=(-.02, -.1, .98), b=(.12, -.1, .98), w=.17, z=5.6, bend=0)
if KIND == 'b':          # a scholar's sword: as little as it takes
    c = C(); c.cone((0, 0, -L), (0, 0, 0), .22, .24, .05).egg((0, 0, -L/2), (.28, .27, .9), k=.4); put(c, 'grip', .03, leather, '3a2016'); winding(-L+.2, -.2, .255, 16, .045, '6c5a44', two=False)
    m = bronze(r=.33); c = C(); c.egg((0, 0, .08), (.30, .26, .30), k=.1)
    for s_ in (-1, 1):
        c.egg((s_*.42, 0, .14), (.44, .15, .20), (0, -s_*12, 0), k=.08).egg((s_*.84, 0, .34), (.30, .14, .17), (0, -s_*42, 0), k=.08)
        c.tube([(s_*.96, -.02, .42, .11), (s_*1.10, -.02, .68, .10), (s_*.96, -.02, .88, .085), (s_*.76, -.02, .80, .07), (s_*.78, -.02, .62, .055), (s_*.90, -.02, .62, .04)], .03)          # a cloud, rolled up
        c.tube([(s_*.60, -.02, .06, .07), (s_*.82, -.02, -.06, .065), (s_*.78, -.02, -.24, .05), (s_*.64, -.02, -.18, .035)], .04); c.tube([(s_*.24, -.17, .10, .035), (s_*.52, -.16, .15, .035), (s_*.80, -.14, .30, .03)], .02)
    put(c, 'guard', .024, m, 'b88a3e', '43301a', old); q = C(); q.egg((0, -.24, .13), (.15, .12, .15)); put(q, 'jade', .02, skin('jade', .15, spec=1., sss=.4), '3f9a68')
    t = np.linspace(0, 2*math.pi, 22); c = C(); c.cone((0, 0, -L), (0, 0, -L-.16), .28, .30, .05).tube([(math.sin(a)*.34, 0, -L-.56+math.cos(a)*.34, .085) for a in t], .02); put(c, 'ring', .024, bronze('b2', .33), 'b88a3e', '43301a', old)
    lines = dict(a=(-.09, 0, .30), b=(.09, 0, .30), w=.14, z=5.4, bend=0)
if KIND == 'c':          # a long grip, a guard that is her third eye, and a thread that curves
    c = C(); c.cone((0, 0, -L), (0, 0, 0), .235, .25, .05); put(c, 'grip', .03, skin('ray', .55, scale=9., bump=.02), 'c9b58c'); winding(-L+.12, -.12, .265, 5.5, .085, '1c1822', squash=.95)
    m = bronze(r=.3); n = 44; t = np.linspace(0, 2*math.pi, n); ex = lambda a, s=1.: (math.copysign(abs(math.cos(a))**1.05, math.cos(a))*1.30*s, 0, .62+math.copysign(abs(math.sin(a))**1.35, math.sin(a))*.60*s)
    c = C(); c.egg((0, .16, .62), (1.02, .20, .50), k=.05)
    for q, w_, y in ((1., .115, -.02), (.84, .06, -.10)): c.tube([(ex(a, q)[0], y, ex(a, q)[2], w_) for a in t], .04, n=1)
    for s_ in (-1, 1): c.tube([(s_*1.28, 0, .62, .11), (s_*1.56, 0, .56, .08), (s_*1.74, 0, .72, .05), (s_*1.66, 0, .90, .02)], .06)
    for a in np.linspace(.35, math.pi-.35, 9): x, _, z = ex(a, 1.); c.cone((x, .0, z), (x*1.08, .02, z+.20*math.sin(a)+.02), .065, .014, .04)
    for a in np.linspace(math.pi+.5, 2*math.pi-.5, 6): x, _, z = ex(a, 1.); c.cone((x, .0, z), (x*1.05, .02, z-.10), .06, .02, .04)
    c.cone((0, 0, -.16), (0, 0, .10), .30, .36, .08); put(c, 'guard', .022, m, 'd09a3c', '4a3014', old)
    c = C(); c.egg((0, .0, .62), (.80, .17, .40)); put(c, 'ball', .024, skin('ball', .2, spec=.8), '1a0e06'); c = C(); c.egg((0, -.10, .62), (.37, .12, .37)); put(c, 'iris', .02, skin('iris', .25, glow=3.2), 'f09018', 'ffe27a', lambda q: np.clip(1.25-np.hypot(q[:, 0], q[:, 2]-.62)*3.2, 0, 1)); c = C(); c.egg((0, -.215, .62), (.055, .03, .31)); put(c, 'slit', .012, skin('slit', .3), '060302')
    c = C(); c.egg((0, 0, -L-.02), (.31, .31, .16), k=.05); put(c, 'cap', .026, bronze('b2', .3), 'd09a3c', '4a3014', old)
    lines = dict(a=(-.10, -.2, .9), b=(.10, -.2, .9), w=.15, z=5.5, bend=.9)
if KIND == 'd':          # one of her antlers. The thread is strung in it
    b = skin('bone', .5, spec=.4, noise=9.); c = C(); c.tube([(.0, 0, -L-.35, .24), (.04, 0, -L+.6, .25), (-.03, 0, -1.2, .26), (0, 0, -.3, .30), (-.28, 0, .5, .24), (-.62, .0, 1.3, .18), (-.66, 0, 2.2, .12), (-.44, 0, 2.95, .035)], .12).tube([(.05, 0, -.2, .24), (.42, 0, .35, .18), (.70, 0, .95, .12), (.66, 0, 1.55, .035)], .14).tube([(-.50, 0, 1.0, .14), (-.98, -.05, 1.35, .09), (-1.16, -.08, 1.85, .02)], .08).tube([(.34, 0, .25, .12), (.86, -.08, .22, .07), (1.12, -.1, .46, .02)], .07)
    put(c, 'horn', .026, b, 'e2d2a8', '7a5c38', lambda q: np.clip((.9-q[:, 2])*.36, 0, .85)); winding(-L+.1, -.5, .275, 11, .05, '3a2018', two=False)
    c = C(); c.cone((0, 0, -.42), (0, 0, -.22), .34, .36, .05).cone((.02, 0, -L-.02), (.02, 0, -L+.16), .31, .31, .05); put(c, 'bands', .026, bronze(r=.3), 'c8963c', '4a3014', old)
    lines = dict(a=(-.44, 0, 2.95), b=(.66, 0, 1.55), w=.0, z=6.0, bend=0, strung=1)
if not BARE:          # your hand round it: you see the heel of it, the thumb, and the ends of the fingers
    k = C(); z0 = -.86
    k.egg((.60, .04, z0-.72), (.40, .48, .86), k=.22).egg((.56, -.32, z0-.95), (.34, .30, .56), (0, 16, 0), k=.22).egg((.70, .1, z0-1.35), (.42, .46, .5), k=.25)
    for i, (r, out) in enumerate(((.225, .0), (.24, .04), (.23, .0), (.195, -.07))):
        z = z0-.42*i; k.tube([(.64+out, .32, z-.06, r*1.15), (.32, .66, z+.02, r*1.08), (-.20, .60, z+.05, r*1.02), (-.50-out, .24, z+.02, r*1.06), (-.55-out, -.14, z-.05, r*.94), (-.30, -.42, z-.11, r*.90), (-.06, -.45, z-.13, r*.78)], .035)
    k.tube([(.70, -.26, z0-.86, .30), (.66, -.50, z0-.36, .245), (.40, -.60, z0+.02, .255), (.06, -.58, z0+.20, .225), (-.24, -.50, z0+.28, .19)], .06)
    wrist = O+T@V(.86, -.08, z0-1.62); k.at(V(0, 0, 0)); hi = O+T@V(.66, .0, z0-1.0)
    k.tube([(*hi, .44), (*wrist, .43), *[(*(wrist+d), q) for d, q in ((V(.42, -.75, -.95), .47), (V(.98, -1.9, -2.2), .60), (V(1.75, -3.2, -3.9), .74), (V(2.8, -4.6, -6.2), .86))]], .22); k.at(O, T)
    v, f, m = k.mesh(.032); q = (v-O)@T; warm = sum(np.exp(-((q[:, 0]-x)**2+(q[:, 1]-y)**2+(q[:, 2]-z)**2)/.09) for x, y, z in [(-.12, -.5, z0-.42*i-.1) for i in range(4)]+[(-.20, -.6, z0+.28), (.40, -.75, z0)]+[(-.60, .1, z0-.42*i) for i in range(4)])
    w = np.clip(warm*.5, 0, .65)[:, None]; add('skin', v, f, flat(len(v), 'd6935f')*(1-w)+flat(len(v), 'b85e3a')*w, skin('hand', .55, spec=.35, noise=7., sss=.12))
    n = C(); n.egg((-.20, -.665, z0+.31), (.17, .06, .115), (20, 0, -14), k=.02); v, f, m = n.mesh(.02); add('nail', v, f, flat(len(v), 'd9a27c'), skin('nail', .25, spec=.6))
WIDE, w, h, at = (7.6, 840, 900, (0, -.45)) if BARE else (11.2, 1280, 1040, (1.2, -1.1))
lamp((-6, -9, 9), (0, 0, 0), 1500, 2.5, (1, .95, .88)); lamp((8, -3, 6), (0, 0, 0), 520, 2, (.75, .85, 1)); lamp((-5, -5, -4), (0, 0, 0), 180, 3, (1, .7, .5))
g = W((0, -1.2, 2.2)); lamp(tuple(g), tuple(W((0, 0, 0))), 60, .6, (1, .72, .28))          # and her light on all of it
shoot(OUT, (at[0], -18, at[1]), (at[0], 0, at[1]), WIDE, w, h, 30, ambient=.12, tint=(.6, .6, .7))
px = lambda p: (float((p[0]-at[0])/WIDE*w+w/2), float(h/2-(p[2]-at[1])/WIDE*w))
P = {'grip': [px(W((0, 0, -1.6)))]*2}; A, B, Z, D = V(*lines['a']), V(*lines['b']), lines['z'], lines['bend']; t = np.linspace(0, 1, 60); tip = V(D*.9, 0, Z)
if lines.get('strung'):          # out of one point, up to where they meet, and back into the other: and across, between the two
    P['left'] = [px(W(A*(1-k)+tip*k)) for k in t]; P['right'] = [px(W(B*(1-k)+tip*k)) for k in t]; P['root'] = [px(W(A*(1-k)+B*k)) for k in t]
else:
    for nm, s, q in (('left', -1, A), ('right', 1, B)):
        P[nm] = [px(W((lambda z, x: (x+D*k**2*.9+(s*lines['w']*min(1, k*9)*(1-max(0, (k-.90)/.10))-0) + q[0]*(1-min(1, k*9)), 0, z))(q[2]+(Z-q[2])*k, 0))) for k in t]
json.dump(P, open(OUT[:-3]+'json', 'w'))
