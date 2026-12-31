"""Doom Zoom: Dracea with a body, for the first time: a black serpent made of pieces, the way the old machines built their dragons.
usage: serpent.py outdir [parts]. Every piece from five sides (the other three are mirrored); then serpack.py"""
import sys, os; sys.path.insert(0, '/home/claude/uz/sculpt')
from clay import *
import draco as D, dracea as X
from draco import tubemesh, look, MATS
OUT = sys.argv[1]; ONLY = sys.argv[2:]; os.makedirs(OUT, exist_ok=True)
def piece(r0, r1, long_=1.5, thorn=.62, fins=True):
    X.rng = np.random.default_rng(9); c = Clay(); c.cone((-long_/2, 0, 0), (long_/2, 0, 0), r1, r0, .1)
    for s in (-1, 1): c.tube([(-long_*.42, s*r1*.72, .16, .10), (0, s*(r0+r1)*.42, .24, .13), (long_*.42, s*r0*.72, .16, .10)], .10)
    v, f, m = c.mesh(.035, False); col = X.paint(v, m)*1.5; under = np.clip((-v[:, 2]/r0-.25)/.4, 0, 1); col = col*(1-.7*under[:, None])+V(.06, .16, .04)*.8*under[:, None]
    ring = np.exp(-((np.sin(v[:, 0]*7.5))/.22)**2)*.45; col = col*(1-ring[:, None])+V(.01, .01, .012)*ring[:, None]; add('piece', v, f, col, MATS['hide'])
    for x in (-.42, .02, .46): X.spike((x*long_, 0, np.interp(x, [-.5, .5], [r1, r0])*.82), (-.62, 0, 1), thorn*(1.1-.3*abs(x)), .13, (-.3, 0, 0))
    if fins:
        for s in (-1, 1): X.spike((-.05, s*r0*.80, .20), (-.75, s*.75, .30), thorn*.75, .10, (-.2, 0, .2)); X.spike((-.10, s*r0*.78, -.24), (-.8, s*.6, -.35), thorn*.5, .08)
        for x in (-.4, -.1, .2, .5): q = [(x*long_, math.sin(a)*r0*1.0, -math.cos(a)*r0*1.0) for a in np.linspace(-.8, .8, 11)]; v, f = tubemesh(np.array(q), np.full(11, .075), 8, 1.3); add('plate', v, f, np.broadcast_to(V(.06, .20, .035), (len(v), 3)), MATS['spike'])
def wings(up):
    piece(.60, .60, 1.7, .5, False); n0 = set(o.name for o in bpy.data.objects)
    X.SPREAD = 58.; X.wing_(-1, up); X.wing_(1, up); X.SPREAD = 0.
    for o in bpy.data.objects:
        if o.name not in n0 and o.type == 'MESH': o.matrix_world = mathutils.Matrix.Translation((.2, 0, -1.65)) @ o.matrix_world
def headed(jaw): X.rng = np.random.default_rng(9); X.head((0, 0, 0), look((1, 0, 0)), 1., jaw, .034, jaw > 12)
def tail():
    piece(.40, .16, 1.5, .38, False)
    for a in (-34, -12, 12, 34): r = math.radians(a); X.spike((-.68, 0, 0), (-math.cos(r), 0, math.sin(r)), 1.05-.35*abs(a)/34, .12, (0, 0, .1 if a > 0 else -.1), V(.12, .5, .07))
PARTS = dict(HA=(lambda: headed(5), (-.35, 0, .25), 4.6), HB=(lambda: headed(36), (-.35, 0, .10), 4.6), BA=(lambda: piece(.66, .66), (0, 0, .12), 2.7), CA=(lambda: piece(.54, .54, 1.4, .5), (0, 0, .10), 2.7), WA=(lambda: wings(1.3), (-.5, 0, 1.0), 9.2), WB=(lambda: wings(-2.6), (-.5, 0, 1.0), 9.2), TA=(tail, (-.35, 0, 0), 3.4))
if __name__ == '__main__':
    for k, (make, to, wide) in PARTS.items():
        if ONLY and k not in ONLY: continue
        reset(); X.mats(); make()
        lamps = []
        for i, a in enumerate((0, 45, 90, 135, 180)):
            for o in lamps: bpy.data.objects.remove(o, do_unlink=True)
            n0 = set(o.name for o in bpy.data.objects); r = math.radians(a); d = V(math.cos(r), math.sin(r), .10); sd = V(-math.sin(r), math.cos(r), 0); t = V(*to)
            # the light comes with the camera, from its upper left: that way it is the same from every side
            lamp(t+d*9-sd*7+V(0, 0, 9), t, 2600, 3, (1, .95, .90)); lamp(t-d*6+sd*7+V(0, 0, 6), t, 2600, 3, (.70, .55, 1)); lamp(t+d*4+sd*3-V(0, 0, 6), t, 420, 3, (.4, 1, .3))
            lamps = [o for o in bpy.data.objects if o.name not in n0]; n1 = set(o.name for o in bpy.data.objects)
            shoot(f'{OUT}/{k}{i+1}.png', t+d*30, t, wide, 368, 368, 14, ambient=.45, tint=(.55, .5, .75)); lamps += [o for o in bpy.data.objects if o.name not in n1]
        print(k, flush=True)
