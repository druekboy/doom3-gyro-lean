import sys; sys.path.insert(0, '/home/claude/uz/sculpt')
from clay import *
import draco as D, dracea as X
from tower import group
from draco import lock, look
def hand(cx, cz, s, k=1., y=-2.2, tilt=0.):
    """pressed against the glass from inside"""
    c = Clay(); T = lambda x, z: V(cx+s*(x*math.cos(tilt)+z*math.sin(tilt))*k, y, cz+(-x*math.sin(tilt)+z*math.cos(tilt))*k); ends = []
    c.egg(T(0, 0), (.42*k, .22*k, .46*k), k=.1).cone(T(0, -.2)+V(0, .1, 0), T(.3, -1.9)+V(0, 1.4, 0), .30*k, .36*k, .15)
    for x0, z0, x1, z1 in ((-.32, .25, -.62, .95), (-.10, .36, -.16, 1.22), (.14, .34, .26, 1.16), (.34, .16, .72, .70)):
        a, b = T(x0, z0), T(x1, z1); m = (a+b)/2+V(0, -.10, 0); c.tube([(*a, .17*k), (*m, .15*k), (*b, .12*k)], .07); ends.append((b, (b-a)/np.linalg.norm(b-a)))
    v, f, m = c.mesh(.045); add('hand', v, f, X.paint(v, m), MATS_['face'])
    for b, d in ends: lock('claw', [b-d*.05, b+d*.18*k+V(0, -.08, 0), b+d*.42*k+V(0, -.05, 0), b+d*.60*k+V(0, .06, 0)], .10*k, X.HORN*.4, X.HORN*2.8, 'spike', 10, 1., .06, 5, 1.2)
if __name__ == '__main__':

    which = sys.argv[1]; reset(); X.mats(); MATS_ = D.MATS; at_, to, wide = (0, -16, 5.6), (0, 0, 3.25), 9.6
    if which == '1':            # he has seen it: it isn't the knight he looks at any more
        X.SPREAD = 62.; n0 = set(); X.beast([((.80, 0, 2.6), .56), ((1.25, 0, 3.0), .48), ((1.65, 0, 3.25), .43), ((2.0, 0, 3.25), .42)], (1, 0, -.12), 20, 1.6, 0., tail=[(-1.6, 0, 1.05, .46), (-2.35, .3, .7, .34), (-2.6, 1.5, 1.0, .25), (-1.8, 2.6, 1.6, .19), (-1.2, 3.0, 2.4, .13), (-1.2, 2.7, 3.1, .05)]); group(n0, (0, 3.2, 1.35), -90, 1.10)
    if which == '2':            # over them with everything he has
        X.SPREAD = 70.; X.beast([((.95, 0, 2.45), .58), ((1.65, 0, 2.75), .50), ((2.3, 0, 2.7), .45), ((2.8, 0, 2.45), .44)], (1, 0, -.30), 50, 2.2, 0., hs=1.12); group(set(), (0, 3.0, 1.5), -90, 1.18)
    if which == '3':            # against the glass
        X.head(V(0, .9, 3.0), look((0, -1, -.05)), 2.55, 16, .05); hand(-3.35, 2.6, -1, 1.35, tilt=.25); hand(3.35, 2.6, 1, 1.35, tilt=.25)
        P = D.tubemesh(spline([(0, 1.6, 2.6), (0, 3.2, 2.0), (0, 5, 1.4)], 8), np.linspace(1.2, 1.7, 17), 40); add('beast', P[0], P[1], X.paint(P[0], None), MATS_['hide'])
    if which in '12': lamp((-2, -9, 11), (0, 0, 3), 3000, 3, (1, .93, .82)); lamp((9, 3, 8), (0, 0, 3), 1700, 3, (.75, .7, 1)); lamp((-9, 3, 7), (0, 0, 3), 1500, 3, (.6, .9, .5)); lamp((0, -5, -1), (0, 0, 3), 900 if which == '2' else 500, 2, (1, .42, .12))
    else: lamp((0, -10, 7), (0, 0, 3), 1500, 3, (.9, .95, 1)); lamp((-7, 0, 7), (0, 0, 3), 1700, 2, (.6, 1, .45)); lamp((7, 0, 7), (0, 0, 3), 1700, 2, (.7, .45, 1)); lamp((0, -7, -2), (0, 0, 2.6), 700, 2, (1, .45, .15))
    shoot(f'/tmp/mk/m{which}.png', at_, to, wide, 960, 960, 28, ambient=.12, tint=(.6, .6, .7))
