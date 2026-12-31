"""Draco's Revenge, frame by frame: what moves in the machine's picture. usage: reel.py outdir [names]"""
import sys, os; sys.path.insert(0, '/home/claude/uz/sculpt')
from clay import *
import draco as D, dracea as X, hero as Hr
from tower import group
OUT = sys.argv[1]; ONLY = sys.argv[2:]; os.makedirs(OUT, exist_ok=True)
CAM = ((0, -16, 3.09), (0, 0, 2.09), 10.8)
A = [(1.75, -.45, 4.55, .34), (2.15, -.25, 5.15, .38), (2.95, .1, 5.35, .43), (3.65, .3, 4.75, .47), (3.55, .15, 3.75, .50), (2.75, -.1, 3.05, .51), (2.25, -.45, 2.25, .51), (2.75, -.75, 1.5, .49), (3.75, -.5, 1.35, .45), (4.4, 0., 2.1, .40), (4.55, .5, 3.2, .35), (4.45, .8, 4.4, .29), (4.0, .9, 5.6, .23), (3.3, .9, 6.3, .18), (2.6, .8, 6.5, .12), (2.0, .7, 6.3, .07)]
A = [(x+1.65, y, z+.1, r) for x, y, z, r in A]; B = [(A[0][0]+.10, -.75, 4.65, .34), (A[1][0]+.2, -.35, 5.1, .38), (A[2][0]+.1, .05, 5.35, .43)]+A[3:]
C = [(1.95, -2.1, 1.75, .34), (2.75, -1.8, 2.15, .38), (3.45, -1.1, 3.0, .43), (3.75, -.3, 4.1, .47), (4.35, .2, 5.0, .50), (5.2, .4, 4.6, .51), (5.35, .3, 3.4, .50), (4.6, .0, 2.4, .48), (3.9, -.2, 1.3, .46), (4.3, -.3, .2, .42), (5.3, 0, .1, .37), (6.0, .4, 1.2, .3), (6.1, .7, 2.8, .22), (5.9, .8, 4.4, .12)]
n_ = 26; a_ = np.radians(np.linspace(-35, -35-960, n_)); R_ = np.interp(np.arange(n_), [0, 2, 6, 20, 25], [.55, .95, 1.22, 1.35, 1.75]); z_ = np.interp(np.arange(n_), [0, 2, 25], [2.95, 2.05, -2.2]); r_ = np.interp(np.arange(n_), [0, 3, 12, 20, 25], [.31, .36, .42, .30, .07])
E_ = [(R_[i]*math.cos(a_[i]), -2+R_[i]*math.sin(a_[i])*.95, z_[i], r_[i]) for i in range(n_)]; E_[0] = (.15, -2.7, 3.2, .31)
def even(p, n=44): q = spline(p, 14); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q[:, :3], axis=0), axis=1))]; s = np.linspace(0, L[-1], n); return np.stack([np.interp(s, L, q[:, k]) for k in range(4)], -1)
PA, PB, PC, PE = map(even, (A, B, C, E_)); ease = lambda t: t*t*(3-2*t)
LA = [(.27, (-.5, -1, .1), (-1, -.2, .25), .95), (.50, (.1, -1, 0), (-1, -.25, 0), 1.), (.62, (.4, -1, .1), (.5, -.3, -.1), .85)]
LC = [(.13, (-.3, -1, -.3), (-1, -.3, .1), 1.0), (.40, (.1, -1, 0), (-1, -.25, 0), 1.), (.66, (-.4, -1, .1), (-.6, -.3, -.1), .9)]
LE = [(.10, (.3, -1, 0), (.2, -.6, .8), .8), (.45, (.3, -1, 0), (.8, -.4, .2), .85), (.72, (.3, -1, 0), (.8, -.4, .1), .7)]
#      path, where she looks, how wide the mouth, size of the head, eyes, legs
KA, KB, KC, KE = (PA, V(-.80, -.42, -.80), 5, .86, 0., LA), (PB, V(-.34, -1, -.16), 5, .92, .6, LA), (PC, V(-1, -.35, -.42), 9, .92, .1, LC), (PE, V(-.42, -.65, .72), 14, .86, .2, LE)
def mix(P, Q, t, lag=.0):
    n = len(P[0]); u = np.linspace(0, 1, n)[:, None]; k = ease(np.clip(t*(1+lag)-lag*u, 0, 1)); d = P[1]/np.linalg.norm(P[1])*(1-ease(t))+Q[1]/np.linalg.norm(Q[1])*ease(t); e = ease(t); L = [tuple((np.array(a, float)*(1-e)+np.array(b, float)*e) if j else a*(1-e)+b*e for j, (a, b) in enumerate(zip(x, y))) for x, y in zip(P[5], Q[5])]
    return (P[0]*(1-k)+Q[0]*k, d, P[2]*(1-e)+Q[2]*e, P[3]*(1-e)+Q[3]*e, P[4]*(1-e)+Q[4]*e, L)
def serpent(K, ph=0., wave=.055, crest=.5):
    D.rng = np.random.default_rng(4); p, d, jaw, size, gaze, legs = K; p = p.copy(); n = len(p); u = np.linspace(0, 1, n); w = np.sin(np.pi*np.clip(u*1.15, 0, 1))**.5*wave
    p[:, 0] += w*np.sin(ph-u*9); p[:, 2] += w*np.cos(ph*1-u*7+1); p[0, 2] += .03*math.sin(ph); wh = [(1.24, .24, .10)]+[(x+.05*math.sin(ph-i*.8)*i/3, y+.06*math.cos(ph-i*.9)*i/3, z+.10*math.sin(ph-i*.9+.5)*i/3) for i, (x, y, z) in enumerate(((1.46, .44, .10), (1.60, .68, .32), (1.42, .92, .62), (1.05, 1.1, .66), (.68, 1.24, .42), (.32, 1.42, .28), (.0, 1.62, .48)), 1)]
    P = D.body([tuple(q) for q in p], n=5); q, t, s, up, r, S = P; f = d/np.linalg.norm(d); D.head(q[0]+f*.42*size, D.look(d), size, jaw+1.5*math.sin(ph), gaze=gaze, whisk=wh); D.crest(P, .16, crest, .03, .97); D.tailtuft(P)
    for a, side, fwd, sz in legs: i = int(np.searchsorted(S, a*S[-1])); f = np.array(fwd, float); f /= np.linalg.norm(f); o = np.array(side, float); o -= f*(o@f); o /= np.linalg.norm(o); uu = np.cross(f, o); uu = uu if uu[2] > 0 else -uu; D.leg(q[i]+o*r[i]*.45, np.stack([f, o, uu], 1), sz)
def knight(z=-3.05+.05): n0 = set(o.name for o in bpy.data.objects); D.rng = np.random.default_rng(4); Hr.hero('low'); group(n0, (0, -2, z), 0, 1.4)
def day(): lamp((-3, -10, 11), (0, 0, 3), 3300, 3, (1, .93, .82)); lamp((9, 4, 8), (1, 0, 3), 1900, 3, (.8, .8, 1)); lamp((-9, 4, 7), (0, 0, 3), 1000, 2, (.7, .6, 1)); lamp((0, -5, -1), (0, 0, 2), 300, 3, (1, .8, .5))
def dark(ph): X.rng = np.random.default_rng(9); b = .5+.5*math.sin(ph); X.beast([((.72, 0, 2.55+.03*b), .56+.015*b), ((.98, 0, 3.12+.05*b), .48), ((1.22, 0, 3.52+.07*b), .43), ((1.52, 0, 3.62+.07*b), .42)], (1, -.12, -.72), 4, .5+.10*b, 0.); group(set(), (-3.75, 0, .55), -20, 1.0)
def angry(ph): X.rng = np.random.default_rng(9); b = .5+.5*math.sin(ph); X.SPREAD = 62.; X.beast([((.80, 0, 2.6+.03*b), .56+.015*b), ((1.25, 0, 3.0+.04*b), .48), ((1.65+.05*b, 0, 3.25+.04*b), .43), ((2.0+.07*b, 0, 3.25+.04*b), .42)], (1, 0, -.20), 13+9*b, 1.5+.2*b, 0.); X.SPREAD = 0.; group(set(), (0, 3.2, .2), -90, 1.5)
T = 2*np.pi; F = {}
for i in range(4): F[f'X{i}'] = lambda i=i: (dark(T*i/4), day())
F['K0'] = lambda: (knight(), day())
def walks(i):          # eight pictures of two steps, seen from behind
    a = T*i/8; n0 = set(o.name for o in bpy.data.objects); D.rng = np.random.default_rng(4); Hr.hero('low', 1.25*math.sin(a), a+.6); group(n0, (.05*math.sin(a), -2, -3.05+.05+.10*abs(math.cos(a))), 0, 1.4); day()
for i in range(8): F[f'N{i}'] = lambda i=i: walks(i)
for i in range(6): F[f'A{i}'] = lambda i=i: (serpent(KA, T*i/6), day()); F[f'B{i}'] = lambda i=i: (serpent(KB, T*i/6), day())
for i in range(4): F[f'T{i}'] = lambda i=i: (serpent(mix(KA, KB, (i+1)/5.), T*i/6), day())
for i in range(8): F[f'G{i}'] = lambda i=i: (serpent(mix(KB, KC, (i+1)/9., .5), T*i/6), day())
for i in range(6): F[f'C{i}'] = lambda i=i: (serpent(KC, T*i/6), day())
for i in range(12): F[f'W{i}'] = lambda i=i: (knight(), serpent(mix(KC, KE, (i+1)/12., .55), T*i/8, .05, .42), day())
for i in range(6): F[f'H{i}'] = lambda i=i: (knight(), serpent(KE, T*(i+12*6/8)/6, .06, .42), day())
def ang(i): angry(T*i/4); lamp((-2, -9, 11), (0, 0, 4), 2300, 3, (1, .93, .85)); lamp((9, 3, 8), (0, 0, 4), 1500, 2, (.7, .5, 1)); lamp((-9, 3, 8), (0, 0, 4), 1500, 2, (.5, 1, .4)); lamp((0, -7, -1), (0, 0, 4), 900, 2, (1, .35, .12))
for i in range(4): F[f'V{i}'] = lambda i=i: ang(i)
# out in the world: in front of the machine, turned to you; and along its sides
SP = even([(0, -2.6, 4.1, .36), (.05, -1.9, 4.75, .40), (.1, -.9, 5.15, .46), (.75, -.1, 5.2, .50), (1.9, .3, 4.6, .52), (2.35, .4, 3.4, .52), (1.6, .5, 2.4, .51), (0, .5, 2.05, .49), (-1.6, .5, 2.5, .46), (-2.4, .6, 3.6, .42), (-2.1, .8, 4.9, .36), (-1.0, 1., 5.9, .29), (.3, 1.1, 6.4, .22), (1.6, 1.1, 6.7, .15), (2.5, 1., 7.1, .08)])
LS = [(.16, (1, -.5, -.2), (.5, -1, -.3), 1.), (.20, (-1, -.4, -.2), (-.6, -1, -.2), 1.), (.50, (0, -1, -.2), (-.3, -.6, -.8), .95), (.66, (0, -1, -.2), (.5, -.5, -.7), .9)]
def day2(): lamp((-4, -10, 11), (0, 0, 4), 3300, 3, (1, .93, .82)); lamp((9, 5, 8), (0, 0, 4), 2200, 3, (1, .85, .6)); lamp((-9, 5, 8), (0, 0, 4), 2200, 3, (1, .85, .6)); lamp((0, -6, -2), (0, 0, 4), 700, 3, (1, .8, .5))
for i in range(6): F[f'S{i}'] = lambda i=i: (serpent((SP, V(.10*math.sin(T*i/6), -1, -.12), 9, 1.32, 0, LS), T*i/6, .16), day2())
def lunge(j): p = SP.copy(); w = np.exp(-(np.linspace(0, 1, len(p))/.16)**2); p[:, 1] -= w*(.8, 1.8, 2.6)[j]; p[:, 2] -= w*(.1, .4, .6)[j]; serpent((p, V(0, -1, -.06), (18, 26, 32)[j], (1.36, 1.45, 1.55)[j], 0, LS), 0, .1); day2()
for i in range(3): F[f'L{i}'] = lambda i=i: lunge(i)
def swim(i):
    ph = T*i/8; x = np.linspace(4.0, -4.6, 44); u = np.linspace(0, 1, 44); r = np.interp(u, [0, .1, .4, .7, 1], [.32, .40, .47, .34, .06]); z = 3.4+np.interp(u, [0, .25, 1], [.35, .95, 1.1])*np.sin(u*10.5+ph+.6); y = .35*np.cos(u*10.5+ph); p = np.stack([x, y, z, r], -1); sl = .35*math.cos(ph+.6)
    serpent((p, V(1, -.22, -.25*sl-.02), 6, .95, 0, [(.20, (-.1, -1, -.3), (.6, -.2, -.8), .9), (.52, (0, -1, -.3), (.2, -.2, -1), .95), (.70, (0, -1, -.3), (-.3, -.2, -1), .85)]), ph, .03); day2()
for i in range(8): F[f'F{i}'] = lambda i=i: swim(i)
for k, f in F.items():
    if ONLY and not any(k.startswith(o) for o in ONLY) or os.path.exists(f'{OUT}/{k}.png'): continue
    reset(); X.mats(); f(); cam = ((0, -16, 4.8), (0, 0, 4.1), 9.0) if k[0] == 'V' else ((0, -16, 4.6), (0, 0, 4.4), 7.9) if k[0] in 'SL' else ((0, -16, 3.8), (0, 0, 3.4), 11.6) if k[0] == 'F' else CAM; shoot(f'{OUT}/{k}.png', *cam, 640, 640, 18, ambient=.13, tint=(.6, .6, .7)); print('did', k, flush=True)
