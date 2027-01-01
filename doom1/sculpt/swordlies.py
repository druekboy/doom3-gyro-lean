"""Doom Zoom: how you find the knight's sword: on the floor, and his gauntlet still holds it. He himself has been digested: poison leaves nothing but metal,
and not all of that. And the gauntlet by itself, once you have shaken it off; and other pieces of him. swordlies.py outdir [staticdir palette.npy]   (env FLIP=1: the other side up, EL: how steep you look down)"""
import sys, os; sys.path.insert(0, '/home/claude/uz/sculpt'); from handrig import *; import handrig
OUT = sys.argv[1]; EL = math.radians(float(os.environ.get('EL', 33))); FLIP = int(os.environ.get('FLIP', 0)); SPIN = float(os.environ.get('SPIN', 0))
def frame(D, flip, lift=0.):
    c, n = math.cos(handrig.ROLL), math.sin(handrig.ROLL); D = un(V(*D)); U = V(0, 0, 1)*(-1 if flip else 1); a = math.radians(SPIN); S = np.cross(D, U); U = U*math.cos(a)+S*math.sin(a); S = np.cross(U, D)
    hand = np.stack([V(-n, c, 0), V(-c, -n, 0), V(0, 0, 1)], 1); world = np.stack([S, U, D], 1)
    if np.linalg.det(hand)*np.linalg.det(world) < 0: world[:, 0] *= -1
    return world@hand.T
def waves(p, f=.11, seed=0.):          # a lumpy field, about -1 to 1: where it has been eaten through
    x, y, z = (np.asarray(p, float)*f).T+np.array([[1.7], [.6], [2.9]])*(seed+1); return (np.sin(x*1.3+1.1*np.sin(y*.9+z*.4))+np.cos(y*1.5+1.3*np.sin(z*1.1))+np.sin(z*1.2+1.2*np.sin(x*.8+y*.5))+.5*np.sin(2.3*x+1.9*y-2.1*z))/2.6
STEELS = {'p', 'c', 'k', 'b', 't', 'tc', 'cuff', 'rim', 'rivet', 'w0', 'w1', 'w2'}
def dead(h, steel_=True):          # somebody swallowed it, and that was a while ago. The steel has holes, the flesh has let go of the bone
    real, back = handrig.add, h.T; inv = lambda v: (np.asarray(v, float)-h.o)@h.T/h.s; GR = lin('5d7a1c'); RU = lin('5a3a1c'); far = lambda q: (q-WRIST)@ARM
    def eaten(nm, v, f, col, mat, smooth=True):
        if nm in ('hide', 'v9', 'rim', 'rivet'): return None          # (the leather went first)
        v, f = np.asarray(v, float), np.asarray(f); col = np.array(col, float)
        if nm in STEELS or nm == 'hide' or nm == 'v9':
            for _ in range(0 if nm in ('hide', 'v9', 'rivet') else 3):          # finer, or the holes have corners
                if f.shape[1] != 4: break
                n = len(v); m = v[f].mean(1); e = [(v[f[:, i]]+v[f[:, (i+1) % 4]])/2 for i in range(4)]; cm = col[f].mean(1); ce = [(col[f[:, i]]+col[f[:, (i+1) % 4]])/2 for i in range(4)]; k = len(f); v = np.vstack([v, m]+e); col = np.vstack([col, cm]+ce); I = np.arange(k); M = n+I; E = [n+k*(i+1)+I for i in range(4)]; f = np.vstack([np.stack([f[:, i], E[i], M, E[i-1]], 1) for i in range(4)])
            q = inv(v); w = waves(q, .13); l = far(q); z = q[:, 2]; gone = .78-np.clip(l/95, 0, 1)*.62-np.clip((-z-10)/40, 0, 1)*.35          # (the last two fingers have next to nothing left)
            f = f[((w-gone)[f].max(1) < 0)]
            if not len(f): return None
            d = np.clip(1-(gone-w)/.34, 0, 1)[:, None]; g = np.clip(waves(q, .07, 3)*1.6, 0, .75)[:, None]; col = col*.72*(1-g)+RU*g; col = col*(1-d)+(GR*.5)*d
        return real(nm, v, f, col, mat, smooth)
    handrig.add = eaten
    ring = h.ring; h.ring = lambda nm, *a, **k: None if nm.startswith('v') else ring(nm, *a, **k); h.armor(); h.ring = ring
    u = un(np.cross(ARM, V(1, 0, 0))); w = np.cross(ARM, u); rng = np.random.default_rng(9); at = lambda l, a, r: WRIST+ARM*l+(u*math.cos(a)+w*math.sin(a))*r
    goo = h.m('goo', lambda: skin('goo', .08, spec=1., glow=.04))
    # his juice: it lies on everything and comes down in strings
    dn = h.T.T@V(0, 0, -1); c = Clay(); R_ = lambda l: 31+max(0, l-14)/80*25
    def run(p, out, n, r, drip):          # it creeps down over the steel, and where that ends it hangs
        p = np.array(p, float)
        for i in range(n):
            c.egg(tuple(p), (r*(1-.35*i/n)*rng.uniform(.8, 1.2),)*3, k=2.5); o = out(p); d = dn-o*(dn@o)
            if np.linalg.norm(d) < .12: d = ARM
            p = p+un(d)*r*1.15
        if drip: c.cone(tuple(p), tuple(p+dn*drip), r*.55, .9, 2).egg(tuple(p+dn*drip), (1.9, 1.9, 1.9), k=1)
    def cuff_out(p): q = p-WRIST; return un(q-ARM*(q@ARM))
    made = 0
    while made < 20:
        l, a = rng.uniform(0, 82), rng.uniform(0, 6.28); p = at(l, a, R_(l)+1)
        if float(waves(p[None], .13)[0]) > .70-np.clip(l/95, 0, 1)*.62: continue
        run(p, cuff_out, rng.integers(4, 12), rng.uniform(2.2, 4.6), rng.uniform(0, 30) if rng.random() < .5 else 0); made += 1
    for k in range(9): nm = NAMES[k % 4]; P, _ = finger(nm); q = P[k % 3]; o = un(V(q[0], q[1], 0)); run(q+o*THICK[nm][0], lambda p: un(V(p[0], p[1], 0)), rng.integers(2, 6), rng.uniform(2, 3.6), 0)
    for k in range(4 if steel_ else 0): run(V(rng.uniform(-18, 18), 0, rng.uniform(70, 180)), lambda p: V(0, 1, 0), 3, rng.uniform(2, 3.4), rng.uniform(6, 16))
    h.soft(c, 1.5, 'goo', ('86b81c', '3c6a0c', None), goo); handrig.add = real
def shot(path, what, D, mid, wide=10.5):
    reset(); h = Hand(frame(D, FLIP))
    if 'hand' in what: dead(h, 'sword' in what)
    if 'sword' in what: h.grip(); h.blade(0)
    lights(1.2); m = h.W(V(*mid)); shoot(path, (m[0], m[1]-16*math.cos(EL), m[2]+16*math.sin(EL)), tuple(m), wide, 1248, 800, 40, ambient=.5, tint=(.5, .52, .6))
if __name__ == '__main__':
    SM = int(os.environ.get("QUICK", 0))          # 1: only the sword with it, 2: only the gauntlet, 3: both are there
    if SM < 2: shot(f"{OUT}/lies.png", "hand sword", (.95, -.30, 0), (0, 0, 30), 11.5)
    if SM in (0, 2): shot(f"{OUT}/off.png", "hand", (.5, -.86, 0), (0, -40, -20), 11.5)
    if len(sys.argv) > 3:
        from PIL import Image; from scipy.ndimage import gaussian_filter as G; import struct, zlib; src = open('/home/claude/uz/sculpt/wreck.py').read(); a = src.index('def doom('); b = src.index('def light()'); ST = sys.argv[2]; pal = np.load(sys.argv[3]).astype(float); LUM = np.array([.3, .59, .11]); exec(src[a:b])
        for f, nm in (('lies', 'KSWLA0'), ('off', 'KSWLB0')): x0, _, x1, _ = Image.open(f'{OUT}/{f}.png').getbbox(); doom(f'{OUT}/{f}.png', nm, round((x1-x0)*.118), 9 if f == 'lies' else None)
