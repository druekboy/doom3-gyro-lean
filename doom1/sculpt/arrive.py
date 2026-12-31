"""Doom Zoom: golden Draco comes. In from the left, across the places of your arrows, round, and down onto the bar: along the right half,
out at the edge, in again at the left, until her head lies where it lies with six arrows. One picture a tic. arrive.py outdir step of  |  arrive.py info"""
import sys, os; sys.path.insert(0, '/home/claude/uz/sculpt'); from hud import *
from hudreel import RC, LONG  # noqa
W, X0 = 427, 298.7
# from far away at the left; a ring, clockwise, that comes towards you and closes in front of her own tail; up, across the arrows; and down
IN = [(-300, 74), (-250, 46), (-200, 62), (-150, 40), (-100, 56), (-50, 38), (0, 52), (48, 42), (96, 46), (140, 62), (164, 90), (148, 120), (112, 126), (82, 105), (83, 72), (107, 46), (146, 29), (186, 22), (228, 19.5), (270, 20), (312, 29), (343, 50), (347, 82), (325, 106), (299, 122), (290, 140), (302, 155)]
NEAR = [.62, .62, .62, .62, .62, .63, .66, .72, .82, .94, 1.08, 1.22, 1.32, 1.36, 1.34, 1.26, 1.14, 1.05, 1.0]          # how close she is, at each of these; from there on 1
BEAM = [(X0+x, y) for x, y, d, r in RC[::-1] if x >= 25]+[(X0+152, 164), (X0+170, 160), (X0+190, 164)]
A = spline([(x, y, 0) for x, y in IN+BEAM], 24)[:, :2]; B = spline([(x, y, 0) for x, y in [(-62, 160), (-44, 166), (-26, 163)]+[(x, y) for x, y, d, r in LONG]], 24)[:, :2]
def ln(P): return np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
LA, LB = ln(A), ln(B); near_at = lambda v: np.interp(v, LA[np.arange(len(NEAR))*24], NEAR); EA = LA[-1]; TOTAL = EA+LB[-1]
def where(s):
    if s <= EA: return np.array([np.interp(s, LA, A[:, k]) for k in (0, 1)])
    return np.array([np.interp(s-EA, LB, B[:, k]) for k in (0, 1)])
sx = lambda x, lo=0, hi=1e9: min((s for s in np.arange(max(lo, 0), min(hi, TOTAL), 1.) if where(s)[0] >= x), default=None)
at_beam = LA[(len(IN))*24-24]; LONG_ = None
REST_T = LA[(len(IN))*24]                         # where her tail ends up: at the pillar beside the gun
BODY = TOTAL-REST_T+38                           # how long she is, with the end that hangs down
S0 = LA[5*24]-18                                    # her head is still outside
# how far her head has come, tic by tic: she swims in, hurries round, slows down on the bar and pushes herself into place
def head_at():
    s, v, L = S0, 7.4, []
    while s < TOTAL-.4:
        left = TOTAL-s; v += (min((7.6 if s < at_beam-150 else 6.6) if s < at_beam else 5.6, .55+left*.085)-v)*.2; s += v; L.append(min(s, TOTAL))
    return L
H = head_at(); SETTLE = 26; N = len(H)+SETTLE
def rad(u): return np.interp(u, [0, .06, .2, .45, .7, .88, 1.], [4.7, 5.6, 6.3, 6.0, 5.2, 3.6, 1.8])       # u: from the head to the end of her
HANG = [(x, y) for x, y, d, r in RC[::-1] if x < 25][::-1]          # (16,173) (18,186) (15,193)
def pose(i):
    h = H[min(i, len(H)-1)]; k = np.clip((i-len(H)+14)/float(SETTLE+8), 0, 1); k = k*k*(3-2*k); s = np.linspace(h, h-BODY, 74); u = (h-s)/BODY; P = np.array([where(max(v, 0)) for v in s]); z_ = near_at(s); q = np.stack([P[:, 0], P[:, 1], -8.-(z_-1)*150, rad(u)*z_], -1)
    # swimming: a wave runs down her, and dies when she lies
    free = np.clip((at_beam+30-s)/70, 0, 1); free = np.where(s > EA, 0, free); amp = (7.4*z_*free+1.5*(1-free))*(1-k)*np.interp(u, [0, .10, .5, 1], [.36, .8, 1, 1.25]); d = np.gradient(P, axis=0); d /= np.maximum(np.linalg.norm(d, axis=1), 1e-3)[:, None]; w = np.sin((.088*s+np.interp(s, [at_beam-60, at_beam+40, 9e9], [0, .85, .85])+.017*np.maximum(s-at_beam-40, 0))-i*.30)*amp; q[:, 0] += -d[:, 1]*w; q[:, 1] += d[:, 0]*w
    # the end of her falls into place beside the gun
    t = s < REST_T+16
    if t.any() and i > len(H)-34:
        g = np.clip((i-len(H)+30)/34., 0, 1); g = g*g*(3-2*g); R = [(X0+25, 163), *[(X0+x, y) for x, y in HANG]]; R = spline([(x, y, 0) for x, y in [(X0+40, 159.5)]+R], 12)[:, :2]; L_ = ln(R); m = np.clip((REST_T+16-s)/(BODY-(TOTAL-REST_T)+16), 0, 1); T_ = np.stack([np.interp(m*L_[-1], L_, R[:, j]) for j in (0, 1)], -1); e = (g*np.clip((REST_T+16-s)/14, 0, 1))[:, None]; q[:, :2] = q[:, :2]*(1-e)+T_*e; q[t, 1] += math.sin(g*np.pi*2.2)*(1-g)*7*np.clip((REST_T-s[t])/30, 0, 1)
    return h, s, q, k
def draw(i):
    h, s, q, k = pose(i); q = [tuple(v) for v in q]; on = s > EA; a = [v for v, o in zip(q, on) if not o]; b = [v for v, o in zip(q, on) if o]
    def back(Q): g = V(Q[0][0]-Q[1][0], 0, -(Q[0][1]-Q[1][1])); g /= max(np.linalg.norm(g), 1e-6); return (-g[2], -.12, g[0])       # her back is always on the same side of the way she goes
    if len(b) > 3: dragon(b, None, None, 1, crest=.46, tuft=False, u0=back(b))
    if len(a) > 3: dragon(a, None, None, 1, crest=.46, tufts=.8, u0=back(a))
    Z_ = float(near_at(h)); fly = 0. if h > at_beam else 1.; ph = i*.34
    p = q[0]; o = q[min(4, len(q)-1)] if (s[0] > EA) == (s[4] > EA) else q[1]; d = V(p[0]-o[0], 0, -(p[1]-o[1])); d /= max(np.linalg.norm(d), 1e-6); d = d+V(0, -.32, .04); d = d*(1-k)+V(.92, -.45, .06)*k; d /= np.linalg.norm(d); size = 1.95*Z_; up_ = (-d[2], 0, d[0]) if k < .5 else (0, 0, 1)
    dragon(None, (p[0]+d[0]*5*Z_, p[1]-d[2]*5*Z_-1.5-1.6*k, p[2]-3.5*Z_), tuple(d), size, up=up_, jaw=5+15*fly*max(0, math.sin((Z_-.85)/.51*np.pi)) if Z_ > .85 else 5, ant=.9, mane=1.+.3*fly, gaze=.2, **(dict(whisk=[(1.24, .24, .10)]+[(x+.07*math.sin(ph-j_*.8)*j_/3, y+.05*math.cos(ph-j_*.9)*j_/3, z+.16*math.sin(ph-j_*.9+.5)*j_/3) for j_, (x, y, z) in enumerate(((1.30, .46, .12), (1.10, .72, .22), (.72, .92, .26), (.24, 1.06, .22), (-.30, 1.16, .16), (-.86, 1.22, .12), (-1.40, 1.26, .10)), 1)]) if fly else {}))
    for f_, sz in ((.12, 1.35), (.30, 1.3), (.66, 1.25)):
        j = int(np.argmin(np.abs(s-(h-BODY*f_)))); x, y = q[j][:2]; e = q[max(j-1, 0)]; g = V(e[0]-x, 0, -(e[1]-y)); g /= max(np.linalg.norm(g), 1e-6); w = math.sin(i*.34+f_*20)*(1-k)
        if s[j] > at_beam: paw(x, y+3, -13, sz, (.55, -1, -.2), (.55, -.6, 0))
        else: zz = float(near_at(s[j])); paw(x-g[0]*3*w*zz, y+(4+g[2]*3*w)*zz, q[j][2]-2*zz, sz*zz, (-(.55+.5*w)*g[0], -.45, -(.55+.5*w)*g[2]-.4), (.3, -.8, .3))
if __name__ == '__main__':
    if sys.argv[1] == 'info':
        print('tics', N, 'moves', len(H), 'body', BODY, 'total', TOTAL, 'beam', at_beam); tail = [h-BODY for h in H]; ROW = next(s for s in np.arange(LA[15*24], EA) if where(s)[0] >= 159); L_ = [(int(round(where(H[min(i, len(H)-1)])[0])), int(round(where(H[min(i, len(H)-1)])[1]))) for i in range(0, N, 6)]; print('X', [a for a, _ in L_]); print('Y', [b for _, b in L_])
        f = lambda s, L=H: next((i for i, h in enumerate(L) if h >= s), None)
        print('head at arrow', [f(ROW+18*j) for j in range(6)], 'tail', [f(ROW+18*j+14, tail) for j in range(6)]); print('head on the bar', f(at_beam), 'right pieces', [f(sx(X0+16*j, at_beam)) for j in range(9)], 'left pieces', [f(EA+LB[int(np.argmin(np.abs(B[:, 0]-16*j)))]) for j in range(8)]); sys.exit()
    OUT, STEP, OF = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); os.makedirs(OUT, exist_ok=True); one = [int(v) for v in sys.argv[4:]]
    for i in one or range(STEP, N, OF):
        p = f'{OUT}/A{i:03d}.png'
        if os.path.exists(p) and not one: continue
        reset(); D.mats(); D.rng = np.random.default_rng(4); draw(i); w = W*U*AX; c = V(w/2, 0, 100*U); cc = V(w/2, 0, 60*U); lamp(cc+V(-26, -44, 48), cc, 66000, 15, (1, .98, .93)); lamp(cc+V(30, -22, 36), cc, 18000, 13, (.85, .9, 1)); shoot(p, c+V(0, -60, 4.5), c, w, 1281, 720, 10, ambient=.22, tint=(.7, .75, .75)); print('did', i, flush=True)
