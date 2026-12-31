import sys; sys.path.insert(0, '/home/claude/uz/sculpt')
from clay import *
import draco as D
from draco import tubemesh, lock
STEEL, DARK, RED, LEATH, BRASS = V(.34, .35, .38), V(.05, .05, .06), V(.24, .012, .016), V(.08, .04, .02), V(.45, .27, .07)
def metal(name, rough=.32): m = skin(name, rough, noise=8, spec=.6); m.node_tree.nodes['Principled BSDF'].inputs['Metallic'].default_value = .75; return m
def hero(sword='up', stride=0., sway=None):
    """from behind: nobody can see who it is. y is away from us, x to the right"""
    st, cl, le = metal('steel'), skin('cloth', .85, noise=10, spec=.1), skin('leather', .6, noise=12); H = []
    def shape(c, col, mat, h=.02, mirror=False): v, f, m = c.mesh(h, mirror); add('h', v, f, np.broadcast_to(col, (len(v), 3)), mat)
    # legs
    for s in (-1, 1):
        dy = s*stride*.22; c = Clay(); c.cone((s*.15, 0, .98), (s*.19, dy*.6, .55), .135, .10, .04).egg((s*.19, dy*.6-.02, .53), (.10, .11, .10), k=.03).cone((s*.19, dy*.7, .50), (s*.20, dy, .14), .095, .07, .04).egg((s*.20, dy-.03, .38), (.085, .10, .16), k=.03).egg((s*.21, dy+.07, .06), (.085, .19, .075), k=.04); shape(c, STEEL*.8, st)
        for z, r in ((.62, .125), (.42, .11), (.16, .095)): th = np.linspace(0, 2*np.pi, 17); q = np.stack([s*.19+r*np.cos(th), dy*.6+r*np.sin(th), np.full(17, z)], -1); v, f = tubemesh(q, np.full(17, .018), 8); add('band', v, f, np.broadcast_to(BRASS, (len(v), 3)), st)
    c = Clay(); c.egg((0, 0, 1.38), (.27, .20, .32), k=.05).egg((0, 0, 1.02), (.22, .17, .16), k=.06); shape(c, STEEL, st)
    for s in (-1, 1):
        for i in range(3): c = Clay(); c.egg((s*(.33+.035*i), 0, 1.62-.085*i), (.175-.012*i, .185-.01*i, .105), (0, s*22, 0), k=.01); shape(c, STEEL*(1.05-.12*i), st)
        th = np.linspace(-.3, np.pi+.3, 15); q = np.stack([s*(.33+.0*th)+s*.19*np.cos(np.linspace(0, 1.5, 15)), .19*np.cos(th), 1.60-.10*np.linspace(0, 1, 15)], -1)
    # arms
    up = sword == 'up'; hand = {'up': V(.52, .16, 1.30), 'half': V(.56, .10, 1.10), 'low': V(.50, .02, .86)}[sword]; el = {'up': V(.55, -.10, 1.18), 'half': V(.56, -.08, 1.16), 'low': V(.52, -.05, 1.18)}[sword]
    for A, B, C in (((.37, 0, 1.55), el, hand), ((-.37, 0, 1.55), V(-.50, -.06, 1.20), V(-.47, .05, .88))): c = Clay(); c.cone(A, B, .085, .07, .03).egg(B, (.085, .085, .08), k=.02).cone(B, C, .072, .055, .03).egg(C, (.07, .075, .075), k=.03); shape(c, STEEL*.85, st)
    # helmet: closed, a crest of horsehair
    c = Clay(); c.egg((0, .0, 1.92), (.155, .185, .185), k=.03).cone((0, .03, 1.86), (0, .02, 1.76), .145, .150, .04).egg((0, .17, 1.88), (.09, .07, .12), k=.05); shape(c, STEEL*1.1, st, .016)
    th = np.linspace(0, 2*np.pi, 25); v, f = tubemesh(np.stack([.158*np.cos(th), .01+.17*np.sin(th), np.full(25, 1.765)], -1), np.full(25, .028), 8); add('rim', v, f, np.broadcast_to(BRASS, (len(v), 3)), st)
    rng = np.random.default_rng(3)
    for i in range(34): a = rng.uniform(0, 1); b = V(rng.uniform(-.018, .018), .12-.27*a, 2.09-.05*(2*a-1)**2); w = V(rng.uniform(-.05, .05), -.20-.1*a, .10-.20*a); lock('crest', [b, b+w*.5+V(0, 0, .07), b+w*1.1+V(0, 0, .03), b+w*1.5+V(0, -.03, -.13)], .030, RED*1.2, RED*3.2, 'hair')
    # the cloak, heavy, torn at the hem
    n, m_ = 60, 90; u, w = np.meshgrid(np.linspace(0, 1, n), np.linspace(-1, 1, m_), indexing='ij'); wide = .27+.24*u**.8; sw = 0. if sway is None else sway; fold = np.sin(w*11+u*1.5+sw*.5)*.5+np.sin(w*19-u*2)*.25; P = np.stack([w*wide*(1+.04*fold*u)+(.09*math.sin(sw)*u**1.4 if sway is not None else 0), -.17-.13*u**1.3-(1-w**2)*.07+fold*.055*u**.7, 1.66-1.42*u-.06*w**2+(u == 1)*rng.uniform(-.10, .05, u.shape)], -1); i, k = np.meshgrid(np.arange(n-1), np.arange(m_-1), indexing='ij'); q = i*m_+k; keep = np.ones(q.shape, bool); keep[-4:, :] = rng.random((4, m_-1)) > .12; col = RED[None, None]*(1.0+.55*fold)[..., None]*(1.15-.55*u)[..., None]; add('cloak', P.reshape(-1, 3), np.stack([q, q+m_, q+m_+1, q+1], -1)[keep], col.reshape(-1, 3), cl)
    v, f = tubemesh(spline([(-.27, -.13, 1.66), (0, -.21, 1.70), (.27, -.13, 1.66)], 10), np.full(21, .045), 10); add('collar', v, f, np.broadcast_to(RED*1.1, (len(v), 3)), cl)
    # the sword
    d = {'up': V(.10, .10, 1), 'half': V(.75, .35, .35), 'low': V(.12, .18, -1)}[sword]; d /= np.linalg.norm(d); a = np.cross(d, V(0, 1, 0)); a /= np.linalg.norm(a); b = np.cross(a, d); L = 1.12 if sword != 'low' else .84
    pts = []; 
    for l, k in ((.10, .048), (L-.16, .036), (L, .002)): pts += [hand+d*l+a*k, hand+d*l+b*k*.28, hand+d*l-a*k, hand+d*l-b*k*.28]
    f = [(i*4+j, i*4+(j+1) % 4, i*4+4+(j+1) % 4, i*4+4+j) for i in range(2) for j in range(4)]; add('blade', pts, f, np.broadcast_to(V(.62, .66, .74), (12, 3)), metal('blade', .18), False)
    for p0, p1, r, col in ((hand+d*.09-a*.17, hand+d*.09+a*.17, .024, BRASS), (hand-d*.13, hand+d*.08, .022, LEATH)): v, f = tubemesh(spline([p0, (p0+p1)/2, p1], 5), np.full(11, r), 8); add('hilt', v, f, np.broadcast_to(col, (len(v), 3)), st)
    c = Clay(); c.egg(hand-d*.155, (.036, .036, .036)); shape(c, BRASS, st, .012)
if __name__ == '__main__':
    for sw in ('up', 'low'):
        reset(); D.mats(); hero(sw, .0 if sw == 'low' else .6); lamp((.5, -1.5, 6), (0, 0, 1.2), 260, .8, (1, .9, .68)); lamp((-3, -4, 3), (0, 0, 1.2), 130, 2, (.7, .75, 1)); lamp((3, 2, 2), (0, 0, 1.2), 90, 1, (.8, .5, 1))
        shoot(f'/tmp/mk/h{sw}.png', (0, -8, 2.2), (.12, 0, 1.2), 2.7, 600, 600, 32, ambient=.10)
