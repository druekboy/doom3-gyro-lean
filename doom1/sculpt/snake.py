"""Doom Zoom: Draco on the bar, like the snake in the old game. One body that never ends in the middle of anything, and it only ever goes
forward, head first: out at the left edge and in at the right one the other way round, out at the bottom of one half and in at the bottom of
the other. One round of hers begins and ends in the ring round your face. A picture for every tic. snake.py info | outdir gold|stone step of [n..]"""
import sys, os; sys.path.insert(0, '/home/claude/uz/sculpt'); from hud import *
E_ = 17.                        # so far a piece goes on where nobody sees it
SEAM = 163.6
RIGHT = [(15, 200), (14.6, 187), (16.4, 173), (25, 163.4), (40, 160), (56, 163.2), (72, 160.2), (88, 164.2), (104, 160.6), (118, 163.4), (128, SEAM)]
DOWN = [(101, 160.2), (109, 163.4), (113, 171), (113.4, 185), (113, 200)]
OUT_ = [(0, SEAM), (10, 166), (19, 161.8), (30, 155.4), (42, 153.8), (54, 158.4), (66, 159.6), (77, 155.6), (90, 158.4)]+DOWN
HOME = [(0, SEAM), (13, 167.2), (28, 166.2), (43, 164.8), (53, 168.2), (58.4, 178), (58.3, 192), (51.5, 205), (40, 209), (29, 205.5), (22.6, 193), (22.2, 180), (25, 168.4), (33.5, 160.6), (46, 157.4)]
AWAY = [(46, 157.4), (60, 159.8), (74, 157.2), (88, 158.6)]+DOWN
def leg(P, first=None, last=None):
    """a stretch that is seen from its first to its last point; it goes on a bit at both ends. -> points, length up to each, what of it is seen"""
    P = np.array(P, float); a = P[0]+(P[0]-P[1])/np.linalg.norm(P[0]-P[1])*E_ if first is None else np.array(first); b = P[-1]+(P[-1]-P[-2])/np.linalg.norm(P[-1]-P[-2])*E_ if last is None else np.array(last)
    q = spline([(*p, 0) for p in (a, *P, b)], 20)[:, :2]; L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]; i, j = 20, 20*len(P); return q, L-L[i], L[j]-L[i]
# the round: she lies at 0. AWAY and HOME are one stretch, it only begins in the middle
LEGS = []; at_ = 0.; H_ = leg(HOME+AWAY[1:]); S_ = H_[1][20*len(HOME)]         # how far along HOME she lies
for name, side, (q, L, n), off in (('ring', 0, H_, -S_), ('r1', 1, leg(RIGHT), None), ('l1', 0, leg(OUT_), None), ('r2', 1, leg(RIGHT), None), ('home', 0, H_, None)):
    o = off if off is not None else at_; LEGS.append((name, side, q, L+o, o, o+n)); at_ = o+n
RND = LEGS[4][4]+S_; L1 = LEGS[2]; x_at = lambda X: L1[3][int(np.argmin(np.abs(L1[2][:, 0]-X)+(L1[2][:, 1] > 168)*99))]
S3, S5 = x_at(55), x_at(90); BODY = S5-LEGS[1][4]-9.
def head_run(a, b, top=9.):          # from one place of rest to the next: slowly, fast, slowly
    s, v, o = a, 1.2, []
    while b-s > .6: v = min(v+.75, top, 1.0+(b-s)*.16); s = min(b, s+v); o.append(s)
    return o
WAY = [0.]; WAY += head_run(0, S3); I3 = len(WAY)-1; WAY += head_run(S3, S5, 6.); I5 = len(WAY)-1; WAY += head_run(S5, RND); N = len(WAY)-1         # WAY[N] is WAY[0] again
def rad(u): return np.interp(u, [0, .07, .22, .5, .74, .9, 1.], [4.5, 5.0, 5.6, 5.5, 4.7, 3.3, 1.7])
def cap(name, q):          # it is narrow round your face, and on the pillars
    x, y = q[:, 0], q[:, 1]; c = np.full(len(q), 9.)
    if name in ('ring', 'home'): c = np.minimum(c, 4.15+np.clip((np.abs(x-40)-24)/9, 0, 1)*2.+np.clip((160.5-y)/3., 0, 1)*.9)
    return np.minimum(c, 4.3+np.clip((168-y)/5, 0, 1)*3)
def draw(i, up=0., shut=False, jaw=3, sway=0., lay=0.):          # lay: how much of her head's weight lies on what is under it
    h = WAY[i % N] if i % N else 0.; hs = [h] if h > BODY else [h, h+RND]; heads = []
    for h in hs:
        t = h-BODY
        for name, side, q, L, a, b in LEGS:
            lo, hi = max(t, a-E_+.5), min(h, b+E_-.5)
            if hi-lo < 5 or (len(hs) == 2 and (name != 'r2' if h >= RND else name == 'home')): continue
            s = np.linspace(hi, lo, max(6, int((hi-lo)/4.6))); P = np.stack([np.interp(s, L, q[:, k]) for k in (0, 1)], -1); u = (h-s)/BODY; r = np.minimum(rad(u), cap(name, P)); x = P[:, 0]+(R0 if side else 0); y = P[:, 1].copy()
            hd = np.clip(1-(h-s)/26, 0, 1)**1.5; y -= (up-7.2*lay)*hd; y += np.sin(s*.13)*sway*(1-hd)*.0
            d = np.full(len(s), -4.); d -= 5.5*np.clip((s-(h-34))/20, 0, 1)          # her neck lies over the rest of her
            if name in ('ring', 'home'): far = s-(0 if name == 'ring' else RND); d -= 5.*np.clip((far+40)/22, 0, 1); d += 1.5*np.clip((-far-90)/30, 0, 1)
            g = V(P[0][0]-P[1][0], 0, -(P[0][1]-P[1][1])); g /= np.linalg.norm(g); back = (-g[2], -.13, g[0]); D.rng = np.random.default_rng(4)
            dragon(list(zip(x, y, d, r)), None, None, 1, crest=.50 if name in ('ring', 'home') else .46, tuft=lo <= t+.6, tufts=.7, u0=back)
            for X_, sz in ((31, 1.25), (66, 1.25)) if name == 'l1' else ((52, 1.2),) if side else ():
                k = int(np.argmin(np.abs(P[:, 0]-X_)+(P[:, 1] > 168)*99)); 
                if abs(P[k, 0]-X_) < 4 and s[k] < h-17 and s[k] > t+30: paw(x[k], 158.5 if not side else 162, -13 if not side else -8, sz, (.55, -1, -.2), (.55 if not side else .5, -.6, 0))
            if a-7 <= h <= b+13 and hi == h: heads.append((x[0], y[0], d[0], g))
    for x, y, d, g in heads:
        f = V(g[0], 0, g[2])+V(0, -.30, .02); f /= np.linalg.norm(f); f = f*(1-lay)+V(.94, -.30, -.17)*lay; f /= np.linalg.norm(f); dragon(None, (x+f[0]*5, y-f[2]*5-1.5, d-3.5), tuple(f), 1.8, up=(-f[2], -.10*lay, f[0]), jaw=jaw, ant=.8, mane=.85, shut=shut, gaze=.2)
FR = {f'{i:03d}': (lambda i=i: draw(i, 1.2, False, 4)) for i in range(1, N)}
FR['S'] = lambda: draw(0, 0., True, 0, lay=1.); FR['D0'] = lambda: draw(0, .8, lay=.35, jaw=2); FR['D1'] = lambda: draw(0, .2, lay=.8, jaw=0)
for i in range(4): FR[f'W{i}'] = lambda i=i: draw(0, 1.7+.3*math.sin(2*np.pi*i/4)); FR[f'T{i}'] = lambda i=i: draw(I3, 1.3+.35*math.sin(2*np.pi*i/4))
def scene(p, ids=False, gold=False, spp=12):
    if ids: classes()
    else:
        if not gold: stonework()
        cc = V((R0+130)*U*AX/2, 0, (200-164)*U); lamp(cc+V(-10, -16, 18), cc, 9000, 6, (1, .98, .93)); lamp(cc+V(12, -8, 14), cc, 2600, 5, (.85, .9, 1))
    w = (R0+130)*U*AX; c = V(w/2, 0, (200-164)*U); shoot(p, c+V(0, -40, 3.), c, w, 1400, 432, 5 if ids else spp, ambient=.22, tint=(.7, .75, .75))
def make(k, out, gold):
    for ids in (False, True):
        p = f'{out}/{"G" if gold else "S"}{k}{"_id" if ids else ""}.png'
        if ids: p = f'{out}/S{k}_id.png'
        if os.path.exists(p): continue
        reset(); D.mats(); D.rng = np.random.default_rng(4)
        if not gold and not ids:
            for q, (sc, bp) in dict(head=(15, .030), scale=(0, 0)).items(): D.MATS[q] = skin(q, .85, scale=sc, bump=bp, spec=.12, noise=9)
        FR[k](); scene(p, ids, gold)
    print('did', k, flush=True)
if __name__ == '__main__':
    if sys.argv[1] == 'info':
        print('round', round(RND), 'body', round(BODY), 'S3', round(S3), 'S5', round(S5), 'pictures', N, 'I3', I3, 'I5', I5, 'legs', [(l[0], round(l[4]), round(l[5])) for l in LEGS]); sys.exit()
    out, how, step, of = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]); os.makedirs(out, exist_ok=True); K = sys.argv[5:] or [k for k in FR if how == 'stone' or not k.isdigit() and k[0] != 'T' or k.isdigit() and int(k) > I5]
    for k in K[step::of]: make(k, out, how == 'gold')
