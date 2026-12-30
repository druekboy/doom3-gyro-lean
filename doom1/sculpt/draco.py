import sys; sys.path.insert(0, '/home/claude/uz/sculpt')
from clay import *
rng = np.random.default_rng(4)
VIO, DEEP, GOLD, BONE, MANE = V(.66, .33, .035), V(.34, .14, .012), V(.66, .60, .50), V(.42, .36, .28), V(.72, .68, .60)
TIP = V(.93, .90, .84); LIP = V(.55, .36, .20)
MATS = {}
def mats():
    MATS.update(scale=skin('scale', .42, spec=.55, noise=11), head=skin('head', .5, scale=15, bump=.022, spec=.45, noise=9), bone=skin('bone', .55, noise=6), hair=skin('hair', .7, spec=.2, noise=14), horn=skin('horn', .3), wet=skin('wet', .32, spec=.5, sss=.2, noise=20), eye=skin('eye', .08, spec=1.), glow=skin('glow', .2, glow=2.2))
def tubemesh(p, r, ns=8, flat=1., up=None, groove=0., tip=True):
    """a lock of hair, a whisker, a horn: flat = how thin it is to the side"""
    t, s, n = frame(p); th = np.arange(ns)*2*np.pi/ns; g = 1-groove*(np.arange(ns) % 2); v = p[:, None]+(s[:, None]*np.cos(th)[None, :, None]*flat+n[:, None]*np.sin(th)[None, :, None])*(np.asarray(r)[:, None]*g[None])[..., None]
    m = len(p); i, j = np.meshgrid(np.arange(m-1), np.arange(ns), indexing='ij'); a = i*ns+j; b = i*ns+(j+1) % ns; return v.reshape(-1, 3), np.stack([a, a+ns, b+ns, b], -1).reshape(-1, 4)
def lock(name, pts, r, col, tipcol=None, mat='hair', ns=10, flat=.45, groove=.25, n=8, taper=1.):
    p = spline(pts, n); u = np.linspace(0, 1, len(p)); R = r*np.minimum(1, .45+u*4)*(1-u**taper)**.8+.004; v, f = tubemesh(p, R, ns, flat, groove=groove); c = np.repeat((np.outer(1-u, col)+np.outer(u, col if tipcol is None else tipcol)), ns, 0); g = np.tile(1-.6*groove*2*(np.arange(ns) % 2), len(p)); add(name, v, f, c*g[:, None], MATS[mat])
def body(pts, ds=.17, around=22, n=40, wide=132, lift=.05, u0=None):
    """a snake: scales like roof tiles, plates below. pts: x, y, z, radius"""
    q = spline(pts, n); p, r = q[:, :3], q[:, 3]; L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]); N = int(L[-1]/(ds/9)); S = np.linspace(0, L[-1], N); p = np.stack([np.interp(S, L, p[:, k]) for k in range(3)], -1); r = np.interp(S, L, r); t, s, up = frame(p, u0)
    # the back stays up: turn the frame so that "up" follows the world as well as it can
    w = V(0, 0, 1)-t*t[:, 2:3]; ln = np.linalg.norm(w, axis=1)[:, None]; from scipy.ndimage import gaussian_filter1d
    th = np.arange(wide)*2*np.pi/wide; u = np.cumsum(np.gradient(S)/(ds*np.clip(r/r.max(), .45, 1)))[:, None]*np.ones(wide); vv = np.ones(N)[:, None]*(th/(2*np.pi)*around); h = np.zeros((N, wide)); shade = np.full((N, wide), .3)
    for k in range(3):
        row = np.floor(u)-k; a = u-row; b = (vv+.5*(row % 2)) % 1-.5; inside = (np.maximum(a-1.05, 0)/.75)**2+(b/.56)**2 < 1; hh = np.where(inside, .15+.85*a/1.8-1.1*b*b, 0); new = hh > h; h = np.where(new, hh, h); shade = np.where(new, .35+.75*(a/1.8)-.7*b*b, shade)
    low = np.clip((-np.sin(th)-.62)/.12, 0, 1)[None]; pl = (u*.8) % 1; ph = .2+.8*pl**.6*(1-np.maximum(pl-.88, 0)*8); h = h*(1-low)+ph*low; shade = shade*(1-low)+(.45+.6*pl)*low
    R = r[:, None]*(1+0*h)+lift*np.clip(r[:, None]/r.max(), .4, 1)*h; v = p[:, None]+(s[:, None]*np.cos(th)[None, :, None]+up[:, None]*np.sin(th)[None, :, None])*R[..., None]
    side = np.sin(th)[None, :, None]; c = VIO*(1-np.clip(side, 0, 1)*.55)+DEEP*np.clip(side, 0, 1)*.55; mid = np.clip(1-np.abs(np.sin(th)+.45)/.3, 0, 1)[None, :, None]*.35; c = c*(1-mid)+V(.66, .42, .16)*mid; c = np.broadcast_to(c*(1-low[..., None])+GOLD*low[..., None], (N, wide, 3))*shade[..., None]*1.35
    i, j = np.meshgrid(np.arange(N-1), np.arange(wide), indexing='ij'); a = i*wide+j; b = i*wide+(j+1) % wide; add('body', v.reshape(-1, 3), np.stack([a, a+wide, b+wide, b], -1).reshape(-1, 4), c.reshape(-1, 3), MATS['scale']); return p, t, s, up, r, S
def crest(P, every=.2, size=.5, frm=0., to=1.):
    p, t, s, up, r, S = P; 
    for a in np.arange(S[-1]*frm, S[-1]*to, every):
        i = min(len(S)-1, int(np.searchsorted(S, a))); k = size*(r[i]/r.max())**.7*rng.uniform(.75, 1.25); o = p[i]+up[i]*r[i]*.8+s[i]*rng.uniform(-.25, .25)*r[i]
        lock('crest', [o, o+up[i]*k*.55+t[i]*k*.25, o+up[i]*k*.8+t[i]*k*.8+s[i]*rng.uniform(-.1, .1), o+up[i]*k*.75+t[i]*k*1.4], .085*k/size*1.3, MANE*.55, TIP, flat=.5, n=4)
def ball(c, r, col, mat, sub=24):
    th, ph = np.meshgrid(np.linspace(0, np.pi, sub), np.arange(sub)*2*np.pi/sub, indexing='ij'); v = np.stack([np.sin(th)*np.cos(ph), np.sin(th)*np.sin(ph), np.cos(th)], -1).reshape(-1, 3)*np.asarray(r)+np.asarray(c); i, j = np.meshgrid(np.arange(sub-1), np.arange(sub), indexing='ij'); a = i*sub+j; b = i*sub+(j+1) % sub; add('ball', v, np.stack([a, a+sub, b+sub, b], -1).reshape(-1, 4), np.broadcast_to(np.asarray(col), (len(v), 3)) if np.ndim(col) == 1 else col, MATS[mat])
def head(o, T, size=1., jaw=26, fine=.022, gaze=0., shut=False, big=1., ant=1., under=True, mane=1., whisk=1.):
    """o: where the skull is, T: columns forward, left, up"""
    W = lambda p: np.array(o)+(T@np.array(p, float).T).T*size
    c = Clay(); j = math.radians(jaw); J = lambda x, y, z: (lambda a, b: (-.12+a*math.cos(j)+b*math.sin(j), y, -.12-a*math.sin(j)+b*math.cos(j)))(x+.12, z+.12)
    c.egg((-.22, 0, .22), (.52, .40, .40)).cone((-.6, 0, .1), (-.2, 0, .12), .36, .38, .2)
    c.cone((.0, 0, .22), (.62, 0, .20), .34, .235, .14).cone((.62, 0, .20), (1.12, 0, .13), .235, .20, .1)              # the long snout
    c.cone((.35, 0, .42), (.95, 0, .33), .075, .06, .1)                       # its ridge
    c.egg((1.24, 0, .20), (.21, .25, .17), (0, 12, 0), .08).egg((1.27, .17, .25), (.15, .12, .13), k=.05)             # nose, broad like a lion's
    c.egg((1.375, .185, .25), (.05, .055, .045), k=.05, cut=1)
    c.tube([(-.25, .40, -.02, .07), (.1, .36, .0, .085), (.5, .25, .035, .075), (.85, .215, -.02, .07), (1.12, .22, .0, .075), (1.34, .15, .02, .07), (1.41, .0, .03, .07)], .05, 1)   # lip
    c.tube([(-.42, .36, .40, .10), (-.12, .37, .56, .13), (.16, .33, .585, .125), (.40, .21, .47, .08), (.56, .12, .38, .04)], .06)            # a brow, heavy
    c.tube([(-.1, .385, .10, .10), (.15, .36, .135, .075), (.42, .27, .17, .05)], .06)                                     # under the eye
    c.egg((-.38, .36, .02), (.28, .16, .26), k=.12)                            # cheek
    c.egg((.15, .38, .345), (.17, .13, .115), (0, 14, -22), .045, cut=1)
    for i in range(4): x = .52+i*.16; c.cone((x, 0, .36-.02*i), (x-.06, .19-.012*i, .24-.02*i), .035, .02, .04)                    # wrinkles over the nose
    # roof of the mouth
    c.egg((.72, 0, -.10), (.62, .155, .12), k=.05, mat=2, cut=1)
    v, f, m = c.mesh(fine, True); z = np.clip((v[:, 2]-.05)/.5, 0, 1)[:, None]; top = np.clip((v[:, 2]-.42)/.2, 0, 1)[:, None]; col = V(.60, .36, .12)*(1-z)+VIO*1.05*z; col = col*(1-.45*top); lip = (m == 1)[:, None]; col = np.where(lip, LIP, col); snout = np.clip((v[:, 0]-.9)/.4, 0, 1)[:, None]; col = col*(1-.35*snout)+V(.62, .42, .24)*.35*snout; col = np.where((m == 2)[:, None], V(.28, .03, .05), col)
    add('skull', W(v), f, col, MATS['head'])
    if under:
        # lower jaw
        d = Clay(); d.cone(J(-.12, 0, -.16), J(.55, 0, -.2), .25, .165, .12).cone(J(.55, 0, -.2), J(1.12, 0, -.19), .165, .125, .1).egg(J(1.16, 0, -.18), (.15, .17, .11), k=.08).tube([(*J(-.05, .29, -.1), .10), (*J(.4, .215, -.08), .075), (*J(.85, .16, -.07), .062), (*J(1.15, .13, -.06), .06), (*J(1.27, 0, -.055), .06)], .05, 1).egg(J(.6, 0, -.02), (.62, .125, .10), (0, jaw, 0), k=.05, mat=2, cut=1)
        v, f, m = d.mesh(fine, True); col = np.where((m == 1)[:, None], LIP, np.where((m == 2)[:, None], V(.25, .03, .05), V(.62, .52, .38))); add('jaw', W(v), f, col, MATS['head'])
    tooth = lambda a, b, r: lock('tooth', [W(a), W((np.array(a)*.5+np.array(b)*.5)+V(.02, 0, 0)), W(b)], r*size, V(.80, .74, .58), V(.95, .92, .80), 'horn', 8, 1., 0, 4, 1.3)
    for s in (-1, 1):
        for x, y, l, r in ((1.22, .15, .27, .052), (1.33, .07, .11, .032), (1.03, .185, .10, .03), (.9, .19, .10, .032), (.77, .20, .12, .034), (.64, .215, .10, .034), (.5, .235, .12, .036), (.36, .26, .09, .034)): tooth((x, s*y, .0), (x-.03, s*y*1.02, -.02-l), r)
        for x, y, l, r in () if not under else ((1.14, .12, .24, .046), (.98, .135, .08, .03), (.84, .15, .09, .03), (.7, .165, .09, .032), (.55, .185, .10, .034), (.4, .205, .08, .03)): tooth(J(x, s*y, -.06), J(x+.0, s*y*1.03, -.02+l), r)
    # tongue
    if under: p = spline([J(.1, 0, -.02), J(.5, 0, .02), J(.85, 0, .07), J(1.1, 0, .06), J(1.3, 0, .0)], 8); v, f = tubemesh(W(p), size*np.interp(np.linspace(0, 1, len(p)), [0, .6, .9, 1], [.09, .085, .06, .01]), 12, 1.25, groove=0); add('tongue', v, f, np.broadcast_to(V(.36, .045, .06), (len(v), 3)), MATS['wet'])
    # eyes: gold, a slit; they shine a little
    for s in (-1, 1):
        if shut:
            ball(W((.160, s*.315, .325)), np.abs(T@V(.175, .105, .125))*size*0+np.array((.13, .13, .125))*size, VIO*.75, 'head'); v, f = tubemesh(W(spline([(.165-.15*math.cos(t), s*(.355+.095*math.sin(t)), .300-.045*math.sin(t)) for t in np.linspace(0, math.pi, 9)], 3)), np.full(25, .026*size), 8); add('lash', v, f, np.broadcast_to(DEEP*.4, (len(v), 3)), MATS['head'])
        e = V(.165, s*(.325+.03*(big-1)), .335+.10*(big-1)); R = .108*big if not shut else .01; th, ph = np.meshgrid(np.linspace(0, np.pi, 40), np.arange(48)*2*np.pi/48, indexing='ij'); n = np.stack([np.cos(th), np.sin(th)*np.cos(ph), np.sin(th)*np.sin(ph)], -1); look = V(.50+gaze, s*.86, .0); look /= np.linalg.norm(look); a = np.cross(V(0, 0, 1), look); a /= np.linalg.norm(a); N = n[..., :1]*look+n[..., 1:2]*a+n[..., 2:]*V(0, 0, 1)
        slit = np.abs(n[..., 1]) < .16*np.sqrt(np.clip(1-(n[..., 2]/.7)**2, 0, 1)); iris = n[..., 0] > .55; col = np.where(slit[..., None] & iris[..., None], V(.004, .002, .004), np.where(iris[..., None], V(1., .62, .06)*(1-.6*np.clip((.75-n[..., :1])/.2, 0, 1)), V(.30, .06, .03))); v = W((e+N*R).reshape(-1, 3)); i, k = np.meshgrid(np.arange(39), np.arange(48), indexing='ij'); q = i*48+k; w = i*48+(k+1) % 48; add('eye', v, np.stack([q, q+48, w+48, w], -1).reshape(-1, 4), col.reshape(-1, 3), MATS['eye'])
        for (h0, h1, rr) in ((38, 142, .045), (205, 335, .034)):
            if shut: break
            a_ = np.radians(np.linspace(h0, h1, 9)); q = [(.165-.135*big*math.cos(t)*1., s*(.355+.055*math.sin(t)*np.sign(math.sin(t))+.05*(big-1)), .335+.10*(big-1)+.112*big*math.sin(t)) for t in a_]; v, f = tubemesh(W(spline(q, 4)), np.full(33, rr*size), 10, 1.); add('lid', v, f, np.broadcast_to(VIO*.62, (len(v), 3)), MATS['head'])
        # antlers
        def antler(pts, r): p = spline(np.array(pts[0] if pts[0][0] > -.4 else (-.22, s*.20, .52))*0+np.array((-.22, s*.20, .52))+(np.array(pts)-np.array((-.22, s*.20, .52)))*ant, 8); u = np.linspace(0, 1, len(p)); v, f = tubemesh(W(p), size*r*(1-u*.82)*(1+.10*np.sin(u*40)), 12, 1., groove=.10); add('horn', v, f, np.repeat(np.outer(1-u, BONE*.45)+np.outer(u, BONE*1.6), 12, 0), MATS['bone'])
        k = lambda x, y, z: (x, s*y, z)
        antler([k(-.22, .20, .52), k(-.42, .30, .86), k(-.80, .42, 1.12), k(-1.28, .50, 1.22), k(-1.62, .46, 1.42)], .095); antler([k(-.52, .345, .95), k(-.44, .44, 1.20), k(-.52, .50, 1.46)], .062); antler([k(-.95, .45, 1.16), k(-1.02, .54, 1.42), k(-1.20, .56, 1.62)], .055); antler([k(-1.2, .49, 1.21), k(-1.5, .56, 1.16), k(-1.74, .56, 1.18)], .042)
        # ears
        lock('ear', W([k(-.42, .40, .34), k(-.62, .60, .42), k(-.88, .74, .40), k(-1.1, .78, .34)]), .13*size, VIO*.8, V(.75, .5, .25), 'hair', 10, .5, .1)
        # whiskers: long
        lock('whisker', W([k(*q) for q in [(1.24, .24, .10), (1.42, .42, .16), (1.50, .62, .42), (1.26, .82, .62), (.90, .95, .50), (.58, 1.06, .22), (.22, 1.2, .16), (-.1, 1.36, .34)]]) if isinstance(whisk, float) else W([k(*q) for q in whisk]), .036*size, V(.60, .42, .20), TIP, 'hair', 8, 1., 0, 10)
        # flames over the brow and along the jaw
        for q in range(4): a = q/3; lock('brow', W([k(-.05-.22*a, .40, .60-.05*a), k(-.28-.25*a, .52+.04*q, .70-.03*q), k(-.52-.3*a, .56+.05*q, .66), k(-.74-.32*a, .54+.06*q, .74)]), .062*size, MANE*.7, TIP)
        for q in range(int(22*mane)):
            a = (q % 11)/10+rng.uniform(-.05, .05); b = V(-.34-.22*a, s*(.44-.05*a), .28-.62*a); w = V(-1, s*(.50-.2*a+rng.uniform(-.12, .12)), .30-.85*a); l = rng.uniform(.6, .9)
            lock('mane', W([b, b+w*.28*l, b+w*.62*l+V(0, 0, -.06), b+w*l+V(0, 0, .06+rng.uniform(-.05, .1))]), rng.uniform(.10, .15)*size, MANE*.38, TIP)
        for q in range(5 if under else 0): x = .15+.2*q; b = np.array(J(x, s*(.20-.028*q), -.30)); l = .30+.07*q; lock('beard', W([b, b+V(-.06, s*.05, -.45*l), b+V(-.20, s*.06, -.85*l), b+V(-.42, s*.05, -1.1*l)]), .055*size, MANE*.5, TIP)
    for q in range(int(44*mane)):
        a = rng.uniform(-1, 1); b = V(-.5, .30*a, .42-.25*abs(a)); w = V(-1, .55*a+rng.uniform(-.1, .1), .45-.4*abs(a)+rng.uniform(-.15, .15)); l = rng.uniform(.6, 1.1); lock('mane', W([b, b+w*.3*l, b+w*.65*l+V(0, 0, -.08), b+w*l+V(0, 0, rng.uniform(-.06, .12))]), .13*size, MANE*.45, TIP)
def leg(o, T, size=1., bend_=0., fine=.03):
    """a short strong leg with a hand of four: T: columns forward, out, up"""
    c = Clay(); W = lambda p: np.array(o)+(T@np.array(p, float).T).T*size; w = bend_
    c.egg((0, .02, .0), (.30, .20, .34), k=.1).cone((0, .12, -.05), (-.20, .36, -.42), .23, .15, .1).egg((-.10, .27, -.22), (.17, .15, .24), (0, 20, 0), .1).cone((-.22, .37, -.44), (.18+w, .46, -.74), .145, .095, .08).egg((-.06, .42, -.54), (.18, .11, .12), (0, 34, 0), .08).egg((.24+w, .47, -.80), (.13, .12, .09), k=.06)
    H = V(.27+w, .47, -.82); fingers = []
    for a in (-46, -14, 18, 50): d = V(math.cos(math.radians(a)), math.sin(math.radians(a)), 0); p = [H+d*.05, H+d*.20+V(0, 0, .05), H+d*.34+V(0, 0, -.02), H+d*.42+V(0, 0, -.10)]; c.tube([(*q, r) for q, r in zip(p, (.07, .062, .055, .045))], .04); fingers.append((p[-1], d))
    d = V(-.9, .3, 0); c.tube([(*(H+d*.05), .06), (*(H+d*.2+V(0, 0, .02)), .05), (*(H+d*.28+V(0, 0, -.07)), .04)], .04); fingers.append((H+d*.28+V(0, 0, -.07), d))
    v, f, m = c.mesh(fine); z = np.clip((v[:, 2]+.9)/.9, 0, 1)[:, None]; add('leg', W(v), f, V(.45, .27, .10)*(1-z)+VIO*1.1*z, MATS['head'])
    for p, d in fingers: lock('claw', W([p+V(0, 0, .03), p+d*.09+V(0, 0, .02), p+d*.16+V(0, 0, -.05), p+d*.18+V(0, 0, -.14)]), .05*size, V(.16, .11, .08), V(.75, .66, .5), 'horn', 8, 1., 0, 4)
    for q in range(6): b = V(-.24, .36+.02*q, -.36-.03*q); l = rng.uniform(.3, .55); lock('tuft', W([b, b+V(-.5*l, .1, .12), b+V(-1.0*l, .16, .10+.1*rng.uniform(-1, 1)), b+V(-1.5*l, .16, .28)]), .06*size, MANE*.5, TIP)
def look(f, up=(0, 0, 1)):      # a frame: forward, left, up
    f = np.array(f, float); f /= np.linalg.norm(f); l = np.cross(up, f); l /= np.linalg.norm(l); return np.stack([f, l, np.cross(f, l)], 1)
def tailtuft(P, n=12, size=.8):
    p, t, s, up, r, S = P; o, d = p[-1], t[-1]
    for q in range(n): a = q*2*np.pi/n; w = s[-1]*math.cos(a)*.35+up[-1]*math.sin(a)*.35; l = size*rng.uniform(.8, 1.2); lock('tuft', [o-d*.1, o+(d*.5+w*.8)*l*.6, o+(d*1.+w)*l*.9, o+(d*1.5+w*.6)*l], .08*size, MANE*.5, TIP)
if __name__ == '__main__':
    reset(); mats(); T = look((1, 0, -.05)); o = V(0, 0, 0); head(o, T)
    P = body([(-.35, 0, .02, .40), (-.9, 0, -.12, .43), (-1.5, .1, -.55, .47), (-1.9, .1, -1.3, .5), (-1.8, 0, -2.2, .52)])
    lamp((3, -5, 5), (0, 0, 0), 700, 2.2, (1, .93, .82)); lamp((-4, 3, 4), (0, 0, 0), 500, 2, (.55, .65, 1)); lamp((2, -2, -3), (0, 0, 0), 40, 3, (1, .6, .4))
    shoot('/tmp/mk/dh.png', (4.6, -8.5, 1.6), (-.1, 0, .25), 4.4, 700, 700, 24)
