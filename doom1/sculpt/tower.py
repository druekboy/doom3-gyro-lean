import sys; sys.path.insert(0, '/home/claude/uz/sculpt')
from clay import *
import draco as D, dracea as X, hero as Hr, scene as S
def group(n0, loc, rz, sc):
    g = bpy.data.objects.new('g', None); bpy.context.scene.collection.objects.link(g)
    for o in bpy.data.objects:
        if o.name not in n0 and o is not g and o.parent is None: o.parent = g
    g.location = loc; g.rotation_euler = (0, 0, math.radians(rz)); g.scale = (sc,)*3
if __name__ == '__main__':
    which = sys.argv[1]; reset(); X.mats()
    if which == 'x':            # behind them both, over everything
        X.SPREAD = 62.; n0 = set(o.name for o in bpy.data.objects); X.beast([((.70, 0, 2.6), .56), ((1.00, 0, 3.2), .48), ((1.20, 0, 3.75), .43), ((1.52, 0, 4.0), .42)], (1, 0, -.62), 12, .7, 0., tail=[(-1.6, 0, 1.05, .46), (-2.35, -.3, .62, .34), (-2.6, -1.4, .30, .25), (-1.8, -2.4, .22, .19), (-.6, -2.9, .2, .14), (.4, -2.6, .24, .06)]); group(n0, (0, 3.2, 1.15), -90, 1.04)
    if which == 'd':            # around him, as she will be around your face
        a = np.radians(np.linspace(60, 60+500, 15)); R = np.linspace(1.75, 1.95, 15); z = np.interp(np.arange(15), [0, 2, 5, 14], [2.7, 1.5, .62, .42]); r = np.interp(np.arange(15), [0, 1, 4, 10, 14], [.30, .36, .44, .40, .10])
        P = [(R[i]*math.cos(a[i])*(1 if i else .75), R[i]*math.sin(a[i])*.85, z[i], r[i]) for i in range(15)]; P = [(.62, -.05, 3.45, .27), (1.25, .35, 3.55, .31)]+P[1:]
        S.serpent(P, (-.62, -.62, -.52), [(.30, (1, -.6, 0), (.3, -1, 0), .75), (.62, (.3, -1, 0), (1, -.2, 0), .8)], 4, .74, crest=.4)
        n0 = set(o.name for o in bpy.data.objects); Hr.hero('low'); group(n0, (0, -.15, 0), 0, 1.12)
    lamp((-2, -9, 11), (0, 0, 3), 3000 if which == 'x' else 3300, 3, (1, .93, .82)); lamp((9, 3, 8), (0, 0, 3), 1700, 3, (.75, .7, 1)); lamp((-9, 3, 7), (0, 0, 3), 1500, 3, (.6, .9, .5) if which == 'x' else (.75, .7, 1)); lamp((0, -1, 9), (0, 0, 1), 900, 1, (1, .85, .55))
    shoot(f'/tmp/mk/t{which}.png', (0, -16, 5.6), (0, 0, 3.25), 9.6, 960, 960, 28, ambient=.14, tint=(.6, .6, .7))
