"""Doom Zoom: his swings, read off his own films. For every still: where the fist, the two ends of the ruler, the wrist and the forearm are in the picture (0 to 1).
What comes out is the same pose in space: where the hand is, how it is turned, where the forearm goes. trace.py -> trace.json"""
import os, sys, json, math, numpy as np; os.environ['BEND'] = '128'; os.environ['ROLL'] = '25'; from scipy.optimize import least_squares
un = lambda a: np.asarray(a, float)/np.linalg.norm(a); V = lambda *a: np.array(a, float)
p_ = un(V(.13, -.63, 0)); z_ = V(0, 0, 1); q_ = np.cross(p_, z_); WRIST = V(23, -62, -3.); ULNAR, FLEX = (98, 152), (-42, 45)
# time: fist, the end that is the blade's (None: out of the picture, then a point on the way there), the other end, wrist, forearm where it leaves the picture, which way the back of the hand looks (to the eye: 1)
M = {
 'L2': ((.85, .645), ((1.0, .60), 0), ((.60, .745), 1), (.895, .76), (.925, 1.), -1),
 'L3': ((.585, .60), ((.83, .42), 1), ((.315, .88), 1), (.612, .76), (.665, 1.), -1),
 'L4': ((.42, .61), ((.63, .405), 1), ((.14, 1.0), 0), (.462, .76), (.535, 1.), -1),
 'L5': ((.285, .605), ((.48, .37), 1), ((.04, .99), 0), (.332, .76), (.425, 1.), -1),
 'L6': ((.175, .635), ((.365, .34), 1), ((.02, .96), 0), (.235, .775), (.345, 1.), -1),
 'L7': ((.118, .68), ((.265, .28), 1), ((.03, .97), 0), (.20, .79), (.31, 1.), -1),
 'L8': ((.105, .675), ((.14, .05), 0), None, (.215, .775), (.355, 1.), -1),
 'T1': ((.07, .615), ((.015, .42), 0), None, (.175, .725), (.355, 1.), 0),
 'T2': ((.10, .62), ((.0, .575), 0), None, (.245, .785), (.375, 1.), 1),
 'R2': ((.20, .71), ((.0, .65), 0), ((.465, .81), 1), (.28, .835), (.385, 1.), 1),
 'R3': ((.31, .705), ((.0, .645), 0), ((.565, .775), 1), (.355, .835), (.45, 1.), 1),
 'R4': ((.445, .68), ((.05, .565), 1), ((.705, .81), 1), (.49, .82), (.56, 1.), 1),
 'R5': ((.69, .69), ((.36, .475), 1), ((.975, .94), 1), (.735, .83), (.795, 1.), 1),
}
KN = {'L3': (.545, .575), 'L4': (.375, .60), 'L5': (.235, .61), 'L6': (.115, .66), 'L7': (.045, .73), 'L8': (.055, .72), 'T1': (.045, .60), 'T2': (.17, .525), 'R2': (.185, .555), 'R3': (.285, .575), 'R4': (.43, .555), 'R5': (.685, .565)}          # the middle of the four knuckles
K_ = V(31, 14, 0)
TAN = math.tan(math.radians(33)); PITCH = math.radians(27)          # his telephone, and how far it looked down
uv = lambda q: V((q[0]-.5)*2*TAN, (.5-q[1])*2*TAN*9/16); pr = lambda P: V(P[0], P[2])/max(P[1], 30)
TIP, END = 262., 195.          # the ruler is eighteen inches: what is over the fist and what is under it
c, s = math.cos(PITCH), math.sin(PITCH); SHOULDER = np.array([[1, 0, 0], [0, c, -s], [0, s, c]])@V(185, 0, -262)
def frame(x):
    P = x[:3]; B = un(x[3:6]); N = x[6:9]-B*(x[6:9]@B); N = un(N); T = np.stack([N, B, np.cross(N, B)], 1)@np.stack([p_, z_, q_], 1).T; return P, B, T, un(x[9:12])
def res(x, m, k=None, flat=.5):
    P, B, T, F = frame(x); g, t, e, w, a, back = m; r = list((pr(P)-uv(g))*60)
    for en, sg in ((t, TIP), (e, -END)):
        if en is None: continue
        (q, full) = en; d = pr(P+B*sg)
        if full: l = un(uv(q)-uv(g)); o = d-uv(q); r += [(o[0]*l[1]-o[1]*l[0])*45, (o@l)*12]
        else: l = un(uv(q)-uv(g)); o = d-pr(P); r += [(o[0]*l[1]-o[1]*l[0])*45, min(0, o@l)*60]
    if k in KN: r += list((pr(P+T@K_)-uv(KN[k]))*35)
    W = P+T@WRIST; r += list((pr(W)-uv(w))*30); l = un(uv(a)-uv(w)); A = W+F*150; o = pr(A)-pr(W); r += [(o[0]*l[1]-o[1]*l[0])*30, min(0, o@l)*60]
    f = T.T@F; b = math.degrees(math.atan2(f@p_, f@z_)) % 360; xx = math.degrees(math.asin(np.clip(f@q_, -1, 1))); r += [max(0, ULNAR[0]-b)*.15, max(0, b-ULNAR[1])*.15, max(0, FLEX[0]-xx)*.15, max(0, xx-FLEX[1])*.15, (b-128)*.008, xx*.012]
    E = W+F*262; r += [(np.linalg.norm(E-SHOULDER)-300)*.012, (P[1]-400)*.01]; D = -(T@V(0, 0, 0)+T@V(1, .1, 0)) ; r += [max(0, .72-back*((T@V(1, .1, 0))@un(-P)))*(10 if back > 0 else 3) if back else ((T@V(1, .1, 0))@un(-P))*1.5]; r += [max(0, .12-B[1])*8, max(0, F[1]+.30)*8, max(0, B[1]-flat)*12]; r += [(np.linalg.norm(x[3:6])-1), (np.linalg.norm(x[6:9])-1), (np.linalg.norm(x[9:12])-1)]
    return r
if __name__ == '__main__':
    rng = np.random.default_rng(1); out = {}; last = None
    for k, m in M.items():
        best = None
        for i in range(60):
            g = uv(m[0]); P = V(g[0], 1, g[1])*rng.uniform(330, 460); l = uv(m[1][0])-g; x0 = np.r_[P, un(V(l[0], rng.uniform(-.1, .5), l[1])+rng.normal(0, .15, 3)), un(rng.normal(0, 1, 3)), un(V(.4, -.6, -.6)+rng.normal(0, .3, 3))]
            if last is not None and i < 8: x0 = np.r_[P, last[3:]+rng.normal(0, .1*(i > 0), 9)]
            o = least_squares(res, x0, args=(m, k, dict(L8=.3, T1=.55, L7=.45).get(k, .5)), max_nfev=250)
            c_ = o.cost+(0 if last is None else .08*np.sum((np.r_[un(o.x[3:6]), un(o.x[9:12])]-np.r_[un(last[3:6]), un(last[9:12])])**2))
            if best is None or c_ < best[0]: best = (c_, o.x)
        x = best[1]; last = x; P, B, T, F = frame(x); f = T.T@F; b = math.degrees(math.atan2(f@p_, f@z_)) % 360; xx = math.degrees(math.asin(np.clip(f@q_, -1, 1)))
        print(f'{k}: cost {best[0]:.2f}  hand {P.round()}  blade {B.round(2)}  arm {F.round(2)}  wrist {b:.0f}/{xx:.0f}  back of the hand to the eye {(T@V(1, .1, 0))@un(-P):.2f}'); out[k] = dict(P=P.tolist(), T=T.tolist(), F=F.tolist(), at=m[0])
    json.dump(out, open('/home/claude/uz/sculpt/trace.json', 'w'))
