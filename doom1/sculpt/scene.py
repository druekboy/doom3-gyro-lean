import sys; sys.path.insert(0, '/home/claude/uz/sculpt')
from clay import *
import draco as D, dracea as X
def serpent(path, headdir, legs, jaw=24, headsize=1., gaze=0., crest=.55):
    P = D.body(path); p, t, s, up, r, S = P; T = D.look(headdir); D.head(p[0]+np.array(headdir)/np.linalg.norm(headdir)*.42*headsize, T, headsize, jaw, gaze=gaze); D.crest(P, .16, crest, .03, .97); D.tailtuft(P)
    for a, side, fwd, size in legs:
        i = int(np.searchsorted(S, a*S[-1])); f = np.array(fwd, float); f /= np.linalg.norm(f); o = np.array(side, float); o -= f*(o@f); o /= np.linalg.norm(o); u = np.cross(f, o); u = u if u[2] > 0 else -u; D.leg(p[i]+o*r[i]*.45, np.stack([f, o, u], 1), size)
SERP = [(2.25, -.2, 4.55, .36), (2.85, .0, 4.90, .40), (3.60, .2, 4.60, .45), (3.95, .3, 3.65, .49), (3.25, .1, 2.85, .52), (2.35, -.3, 2.25, .53), (2.15, -.7, 1.35, .53), (2.95, -.9, .72, .51), (4.05, -.6, .85, .47), (4.75, 0., 1.75, .42), (4.95, .5, 3.0, .36), (4.85, .8, 4.3, .30), (4.35, .9, 5.35, .24), (3.45, .9, 5.95, .18), (2.65, .8, 6.05, .12), (2.0, .7, 5.75, .07)]
LEGS = [(.245, (-.5, -1, .1), (-1, -.2, .25), 1.0), (.235, (-.2, 1, .1), (-1, .3, .5), 1.0), (.49, (.1, -1, 0), (-1, -.25, 0), 1.05), (.60, (.4, -1, .1), (.5, -.3, -.1), .9)]
if __name__ == '__main__':
    which, pose = sys.argv[1], (sys.argv+['fight'])[2]; reset(); X.mats(); bow = pose == 'bow'
    if which in 'xb':
        n0 = len(bpy.data.objects); X.beast([((.76, 0, 2.5), .56), ((1.12, 0, 2.98), .48), ((1.46, 0, 3.22), .43), ((1.76, 0, 3.16), .42)] if bow else X.NECK, (1, 0, -.95) if bow else (1, 0, -.02), 7 if bow else 34, 0., 0. if bow else 1.)
        g = bpy.data.objects.new('g', None); bpy.context.scene.collection.objects.link(g); [setattr(o, 'parent', g) for o in bpy.data.objects if o is not g]; g.location = (-2.35, 0, 0); g.rotation_euler = (0, 0, math.radians(-24)); g.scale = (1.06,)*3
    if which in 'db': serpent(([(1.95, -.45, 3.75, .36), (2.35, -.25, 4.35, .40), (3.15, .1, 4.62, .45)]+SERP[3:]) if bow else SERP, (-.8, -.35, -.95) if bow else (-1, -.28, -.10), LEGS, 5 if bow else 26, .92)
    lamp((-3, -10, 10), (0, 0, 3), 3300, 3, (1, .93, .82)); lamp((9, 4, 8), (1, 0, 3), 2000, 3, (.8, .8, 1)); lamp((-8, 4, 6), (0, 0, 3), 1000, 2, (.7, .6, 1)); lamp((0, -5, -1), (0, 0, 2), 160, 3, (1, .8, .5))
    shoot(f'/tmp/mk/s{which}{pose if bow else ""}.png', (.1, -16, 4.6), (.1, 0, 3.15), 9.6, 960, 960, 32, ambient=.12, tint=(.6, .6, .7))
