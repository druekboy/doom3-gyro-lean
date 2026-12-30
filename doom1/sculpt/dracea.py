import sys; sys.path.insert(0, '/home/claude/uz/sculpt')
from clay import *
import draco as D
from draco import tubemesh, lock, look, MATS
BLACK, PURP, GREEN, HORN = V(.013, .012, .016), V(.085, .016, .15), V(.10, .42, .05), V(.13, .12, .10)
rng = np.random.default_rng(9)
def mats():
    D.mats(); MATS.update(hide=skin('hide', .5, scale=8.5, bump=.04, spec=.30, noise=7), face=skin('face', .5, scale=13, bump=.026, spec=.32, noise=10), web=skin('web', .7, spec=.12, sss=.0, noise=5), spike=skin('spike', .42, noise=8, spec=.6), fire=skin('fire', .3, glow=3.))
def paint(v, m, lo=0., hi=2.6):
    n = np.sin(v[:, 0]*3.1+v[:, 2]*2.3)*np.sin(v[:, 1]*2.7-v[:, 2]*1.7)*.5+.5; c = BLACK[None]*(1.25-.4*n[:, None])+PURP[None]*(.03+.50*n[:, None]**2.6); return c
def spike(p, d, l, r, bend_=(0, 0, 0), col=None):
    p, d = np.array(p, float), np.array(d, float); d /= np.linalg.norm(d); b = np.array(bend_, float); lock('spike', [p-d*l*.15, p+d*l*.3+b*l*.1, p+d*l*.65+b*l*.35, p+d*l+b*l*.8], r, HORN*.35 if col is None else col*.3, HORN*2.6 if col is None else col, 'spike', 12, .8, .12, 5, 1.15)
def head(o, T, size=1., jaw=30, fine=.024, roar=True):
    W = lambda p: np.array(o)+(T@np.array(p, float).T).T*size; c = Clay(); j = math.radians(jaw); J = lambda x, y, z: (-.25+(x+.25)*math.cos(j)+(z+.1)*math.sin(j), y, -.1-(x+.25)*math.sin(j)+(z+.1)*math.cos(j))
    c.egg((-.25, 0, .20), (.56, .50, .42)).cone((0, 0, .20), (.70, 0, .15), .40, .30, .15).cone((.70, 0, .15), (1.22, 0, .10), .30, .235, .1)      # broad, long, flat: a crocodile's
    c.egg((1.30, .13, .22), (.17, .13, .13), k=.08).egg((1.43, .16, .235), (.05, .05, .045), k=.04, cut=1)
    for i in range(5): x = .35+i*.18; c.cone((x, .0, .45-.045*i), (x-.10, .15, .40-.05*i), .07, .05, .05)                       # a ridge of plates
    c.tube([(-.55, .44, .42, .13), (-.18, .45, .52, .17), (.16, .38, .50, .15), (.44, .25, .37, .08)], .07)                    # brow like a roof
    c.tube([(-.35, .52, .0, .12), (.05, .47, .0, .11), (.45, .335, .0, .09), (.85, .28, -.04, .085), (1.2, .245, .0, .09), (1.42, .10, -.02, .09), (1.45, 0, -.02, .09)], .06, 1)
    c.egg((-.42, .44, .0), (.34, .20, .34), k=.12).egg((.20, .455, .315), (.18, .12, .10), (0, 18, -18), .04, cut=1).egg((.75, 0, -.12), (.74, .20, .13), k=.05, mat=2, cut=1)
    v, f, m = c.mesh(fine, True); col = paint(v, m); col = np.where((m == 1)[:, None], V(.09, .045, .11), col); col = np.where((m == 2)[:, None], V(.12, .02, .06), col); add('skull', W(v), f, col, MATS['face'])
    d = Clay(); d.cone(J(-.25, 0, -.2), J(.5, 0, -.24), .34, .23, .12).cone(J(.5, 0, -.24), J(1.18, 0, -.2), .23, .17, .1).tube([(*J(-.2, .40, -.10), .13), (*J(.35, .30, -.09), .10), (*J(.85, .23, -.06), .085), (*J(1.2, .17, -.05), .08), (*J(1.34, 0, -.05), .08)], .06, 1).egg(J(.62, 0, -.02), (.66, .17, .11), (0, jaw, 0), k=.05, mat=2, cut=1)
    v, f, m = d.mesh(fine, True); col = paint(v, m)+V(.03, .03, .03); col = np.where((m == 1)[:, None], V(.09, .045, .11), col); col = np.where((m == 2)[:, None], V(.10, .02, .05), col); add('jaw', W(v), f, col, MATS['face'])
    def tooth(a, b, r): lock('tooth', [W(a), W((np.array(a)+np.array(b))*.5+V(.025, 0, 0)), W(b)], r*size, V(.50, .46, .34), V(.86, .82, .66), 'horn', 8, 1., 0, 4, 1.25)
    for s in (-1, 1):
        for x, y, l, r in ((1.36, .13, .20, .05), (1.22, .22, .32, .068), (1.02, .25, .13, .042), (.86, .27, .24, .058), (.69, .285, .12, .042), (.53, .31, .17, .05), (.37, .345, .11, .04), (.22, .38, .13, .042)): tooth((x, s*y, .0), (x-.03, s*y*1.03, -.04-l), r)
        for x, y, l, r in ((1.24, .13, .26, .06), (1.05, .185, .12, .04), (.88, .215, .20, .05), (.70, .24, .11, .04), (.52, .265, .15, .044), (.34, .30, .10, .038)): tooth(J(x, s*y, -.06), J(x, s*y*1.05, l), r)
        # the eye: green, and it is the only thing in him that shines
        e = V(.21, s*.385, .315); R = .115; th, ph = np.meshgrid(np.linspace(0, np.pi, 40), np.arange(48)*2*np.pi/48, indexing='ij'); n = np.stack([np.cos(th), np.sin(th)*np.cos(ph), np.sin(th)*np.sin(ph)], -1); lk = V(.45, s*.88, .0); lk /= np.linalg.norm(lk); a = np.cross(V(0, 0, 1), lk); a /= np.linalg.norm(a); N = n[..., :1]*lk+n[..., 1:2]*a+n[..., 2:]*V(0, 0, 1)
        slit = (np.abs(n[..., 1]) < .13*np.sqrt(np.clip(1-(n[..., 2]/.75)**2, 0, 1))) & (n[..., 0] > .3); col = np.where(slit[..., None], V(0, 0, 0), V(.32, 1., .10)*np.clip(1.3-(1-n[..., :1])*1.6, .10, 1)); i, k = np.meshgrid(np.arange(39), np.arange(48), indexing='ij'); q = i*48+k; w = i*48+(k+1) % 48; add('eye', W((e+N*R).reshape(-1, 3)), np.stack([q, q+48, w+48, w], -1).reshape(-1, 4), col.reshape(-1, 3), MATS['glow'])
        for h0, h1, rr in ((25, 155, .07), (200, 340, .045)): t_ = np.radians(np.linspace(h0, h1, 9)); q = spline([(.21-.15*math.cos(t), s*(.42+.05*abs(math.sin(t))), .315+.115*math.sin(t)-.03*math.cos(t)) for t in t_], 4); v, f = tubemesh(W(q), np.full(len(q), rr*size), 10); add('lid', v, f, np.broadcast_to(BLACK*1.2, (len(v), 3)), MATS['face'])
        # horns: two that sweep back and up again, two below, and a jaw full of thorns
        K = lambda *p: [(x, s*y, z) for x, y, z in p]
        lock('horn', W(K((-.35, .28, .45), (-.75, .50, .82), (-1.30, .68, 1.05), (-1.85, .66, 1.42), (-2.15, .52, 1.95))), .20*size, HORN*.35, HORN*2.8, 'spike', 16, 1., .10, 10, 1.1)
        lock('horn', W(K((-.55, .45, .22), (-.95, .72, .30), (-1.35, .86, .28), (-1.7, .84, .50))), .13*size, HORN*.35, HORN*2.5, 'spike', 14, 1., .10, 8, 1.1)
        for i in range(5): a = i/4; b = np.array(J(-.35+.85*a, s*(.44-.13*a), -.20-.05*a)); spike(W(b), T@V(-.8, s*.55, -.45), (.42-.18*a)*size, .065*size)
        for i in range(3): spike(W((.22-.26*i, s*(.42+.05*i), .60+.02*i)), T@V(-.75, s*.25, .7), (.20+.06*i)*size, .055*size)
    for i in range(4): spike(W((.95-.30*i, 0, .36+.075*i)), T@V(-.6, 0, .9), (.12+.05*i)*size, .055*size)
    if roar: L_ = bpy.data.lights.new('t', 'POINT'); L_.energy = 26*size*size; L_.color = (.25, 1, .12); L_.shadow_soft_size = .08; O_ = bpy.data.objects.new('t', L_); O_.location = W((.25, 0, -.18)); bpy.context.scene.collection.objects.link(O_)
    p = spline([J(-.05, 0, -.02), J(.5, 0, .03), J(.9, 0, .10), J(1.15, 0, .05)], 8); v, f = tubemesh(W(p), size*np.interp(np.linspace(0, 1, len(p)), [0, .7, 1], [.13, .10, .02]), 12, 1.2); add('tongue', v, f, np.broadcast_to(V(.13, .03, .12), (len(v), 3)), MATS['wet'])
def foot(c, at_, out, k=1., spread=(-38, -8, 22)):
    x, y, z = at_; res = []
    for a in spread: d = V(math.cos(math.radians(a*out)), math.sin(math.radians(a*out)), 0); q = [V(x, y, z)+d*l*k+V(0, 0, h*k) for l, h in ((.0, .10), (.22, .12), (.40, .02), (.50, -.04))]; c.tube([(*p, r*k) for p, r in zip(q, (.16, .125, .11, .085))], .07); res.append((q[-1], d, k))
    return res
def beast(neck, headdir, jaw=30, wing=0., paw=0., fine=.05, tail=None, hs=.92):
    """x to the front, z up; four legs, two wings"""
    c = Clay(); claws = []
    c.egg((.20, 0, 1.62), (.85, .66, .80), (0, -28, 0)).cone((.1, 0, 1.42), (-1.15, 0, 1.10), .66, .56, .25).egg((-1.35, 0, 1.12), (.62, .56, .56), k=.25)
    c.tube([(.25, 0, 1.95, .62)]+[(*p, r) for p, r in neck], .25)
    T_ = tail or [(-1.6, 0, 1.05, .46), (-2.35, -.05, .62, .34), (-3.0, -.45, .30, .25), (-3.0, -1.25, .22, .19), (-2.2, -1.75, .20, .14), (-1.35, -1.7, .24, .08), (-.9, -1.45, .4, .03)]; c.tube([(-1.2, 0, 1.12, .52)]+T_, .2)
    for s in (-1, 1):
        # behind: a haunch like a bull's
        c.egg((-1.25, s*.52, 1.0), (.62, .34, .66), (0, 24, 0), .2).cone((-1.1, s*.66, .80), (-.72, s*.80, .52), .34, .24, .15).cone((-.72, s*.80, .52), (-1.36, s*.84, .30), .22, .135, .1).cone((-1.36, s*.84, .30), (-1.10, s*.88, .06), .14, .14, .08); claws += foot(c, (-1.08, s*.88, .02), s)
        # in front: one stands, the other may be lifted (paw)
        up = paw if s < 0 else 0
        E_ = V(.12+.30*up, s*(.86+.05*up), 1.08+.25*up); H = V(.72+.95*up, s*.88, .30+1.25*up); c.egg((.42, s*.54, 1.66), (.54, .36, .70), (0, 20, 0), .2).cone((.40, s*.62, 1.55), E_, .38, .24, .15).egg(E_*.6+V(.40, s*.62, 1.55)*.4+V(.12, 0, 0), (.20, .19, .26), k=.12).cone(E_, H, .25, .155, .1).egg(E_*.65+H*.35+V(-.06, 0, .03), (.17, .16, .24), k=.1); cl = foot(c, H+V(.06, 0, -.20 if not up else -.10), s, 1.05); claws += cl
        # what the wing hangs on
        c.egg((-.22, s*.42, 2.08), (.46, .30, .36), (0, -24, 0), .2)
    # ribs, and the cords of the neck
    for i in range(5): x = .0-.24*i; c.tube([(x, .30, 1.98-.09*i, .05), (x-.02, .62, 1.60-.07*i, .055), (x+.06, .50, 1.08-.02*i, .05)], .09)
    v, f, m = c.mesh(fine, False); col = paint(v, m); under = np.clip((v[:, 0]*.75-(v[:, 2]-1.55)*.30-.38)/.25, 0, 1)*(np.abs(v[:, 1]) < .5); add('beast', v, f, col*(1-.6*under[:, None])+V(.05, .10, .035)*.6*under[:, None], MATS['hide'])
    for p, d, k in claws: lock('claw', [p+V(0, 0, .04)-d*.05, p+d*.12*k+V(0, 0, .04), p+d*.24*k+V(0, 0, -.02), p+d*.31*k+V(0, 0, -.13)], .075*k, HORN*.4, HORN*2.8, 'spike', 10, 1., .06, 5, 1.2)
    # plates down the front of the neck; thorns down the back of everything
    line = spline([(-1.2, 0, 1.12, .52), (-.4, 0, 1.55, .66), (.25, 0, 1.95, .62)]+[(*p, r) for p, r in neck], 10); t, sd, upv = frame(line[:, :3]); L = np.cumsum(np.r_[0, np.linalg.norm(np.diff(line[:, :3], axis=0), axis=1)])
    for a in np.arange(.1, L[-1]-.1, .27): i = int(np.searchsorted(L, a)); bk = -np.cross(t[i], V(0, 1, 0)); bk = bk if bk@V(-.7, 0, .7) > 0 else -bk; z = .30+.26*math.sin(math.pi*min(1, a/L[-1]*1.1)); spike(line[i, :3]+bk*line[i, 3]*.86, bk-t[i]*.55, z, .085, (-.3, 0, .1))
    for a in np.arange(L[-1]*.52, L[-1]-.12, .15): i = int(np.searchsorted(L, a)); bk = np.cross(t[i], V(0, 1, 0)); bk = bk if bk@V(.8, 0, -.4) > 0 else -bk; r = line[i, 3]; th = np.linspace(-.85, .85, 13); q = line[i, :3]+np.outer(np.cos(th), bk)*r*1.045+np.outer(np.sin(th), V(0, 1, 0))*r*1.02; v, f = tubemesh(q, .075*r/.45*np.cos(th*1.1)**.5, 8, 1.35); add('plate', v, f, np.broadcast_to(V(.05, .13, .03), (len(v), 3)), MATS['spike'])
    tl = spline(T_, 8); t2, _, _ = frame(tl[:, :3])
    for i in range(3, len(tl)-3, 3): spike(tl[i, :3]+V(0, 0, tl[i, 3]*.85), V(0, 0, 1)-t2[i]*-.7, .14+tl[i, 3]*.55, .06)
    for s in (-1, 1): wing_(s, wing)
    e = V(*neck[-1][0]); head(e+np.array(headdir)/np.linalg.norm(headdir)*.30*hs, look(headdir), hs, jaw)
NECK = [((.66, 0, 2.5), .56), ((.90, 0, 3.05), .48), ((1.08, 0, 3.50), .43), ((1.32, 0, 3.74), .42)]
def light(): lamp((5, -7, 8), (0, 0, 2.4), 3000, 3, (1, .95, .86)); lamp((-6, 4, 7), (0, 0, 2.5), 2200, 3, (.75, .7, 1)); lamp((6, 2, 1), (0, 0, 2), 200, 3, (.5, 1, .35))
SPREAD = 0.
def wing_(s, up=0.):
    R_ = V(-.25, s*.48, 2.18); E = V(-1.0-.1*up, s*(1.05), 3.0+.25*up); Wr = V(-.62+.1*up, s*1.45, 4.15+.35*up)
    tips = [V(-.9, s*1.9, 5.75+.3*up), V(-2.35, s*2.1, 5.15+.3*up), V(-3.25, s*2.1, 3.95+.2*up), V(-3.2, s*1.8, 2.6), V(-2.2, s*1.1, 1.55)]
    if SPREAD:
        a_ = math.radians(-SPREAD*s); Z = np.array([[math.cos(a_), -math.sin(a_), 0], [math.sin(a_), math.cos(a_), 0], [0, 0, 1]]); E, Wr = R_+Z@(E-R_), R_+Z@(Wr-R_); tips = [R_+Z@(t-R_) for t in tips]
    for a, b, r0, r1, r2 in ((R_, E, .23, .15, .13), (E, Wr, .15, .115, .125)): p = spline([a, (a+b)/2+V(-.06, 0, .03), b], 8); v, f = tubemesh(p, np.interp(np.linspace(0, 1, len(p)), [0, .5, 1], [r0, r1, r2]), 14); add('arm', v, f, paint(v, None), MATS['hide'])
    spike(Wr, V(.55, 0, .8), .42, .085, (.2, 0, -.3)); F = []
    for t in tips[:4]: mid = (Wr+t)/2+V(-.02, 0, .26)+(Wr-t)*.05; p = spline([Wr, mid, t], 12); F.append(p); v, f = tubemesh(p, np.linspace(.085, .02, len(p)), 8, groove=.05); add('finger', v, f, np.repeat(np.linspace(1, 2.2, len(p))[:, None]*HORN*.35, 8, 0), MATS['spike']); spike(t, t-mid, .16, .03)
    F.append(spline([Wr, E, tips[4]], 12)); n = len(F[0]); m_ = 14
    for a, b in zip(F[:-1], F[1:]):
        u, w = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m_), indexing='ij'); g = 1-.30*np.sin(np.pi*w)*u**1.5        # the skin hangs between the fingers, torn at the rim
        ia = lambda P: np.stack([np.interp(u*g, np.linspace(0, 1, n), P[:, k]) for k in range(3)], -1)
        P = ia(a)*(1-w)[..., None]+ia(b)*w[..., None]; bulge = np.sin(np.pi*w)*np.sin(np.pi*np.clip(u, 0, 1))**.7*.13; P[..., 1] += s*bulge; rag = (u == 1)*rng.uniform(-.10, .05, u.shape); P += (P-Wr)*rag[..., None]
        vein = np.exp(-((np.sin(w*np.pi*4+u*5)*.5)/.12)**2)*.35; c = V(.040, .007, .070)*(1.1-.35*u)[..., None]+V(.018, .080, .008)*(np.clip(u-.42, 0, 1)*1.3)[..., None]; c = c*(1-vein[..., None])+V(.02, .085, .008)*vein[..., None]; i, k = np.meshgrid(np.arange(n-1), np.arange(m_-1), indexing='ij'); q = i*m_+k; keep = np.ones(q.shape, bool); keep[n-3:, :] = rng.random((2, m_-1)) > .22
        add('web', P.reshape(-1, 3), np.stack([q, q+m_, q+m_+1, q+1], -1)[keep], c.reshape(-1, 3), MATS['web'])
if __name__ == '__main__':
    reset(); mats()
    beast(NECK, (1, 0, -.16), 32, 0., 1.)
    light(); shoot('/tmp/mk/dx.png', (7, -13, 4.2), (-.55, 0, 2.75), 7.2, 700, 700, 24, ambient=.25, tint=(.6, .6, .7))
