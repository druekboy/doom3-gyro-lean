"""Doom Zoom: the marine's own hand, bare, with a coin in it. hand.py out.png [hold|open|string]"""
import sys; sys.path.insert(0, '/home/claude/uz/sculpt'); from clay import *
OUT, WHAT = sys.argv[1], (sys.argv+['hold'])[2]; reset()
lin = lambda h: tuple(((int(h[i:i+2], 16)/255)**2.2) for i in (0, 2, 4))
k = Clay(); g = 0. if WHAT != 'open' else .35
# the back of the hand, and the arm behind it
k.tube([(5.7, .5, -3.7, 1.22), (4.5, .45, -2.0, 1.10), (3.45, .4, -.65, .98)], .3).egg((2.75, .42, .45), (1.02, .55, 1.12), (0, -28, 0), k=.35).egg((2.25, .1, -.05), (.72, .52, .85), (0, -35, 0), k=.3)
for x, y, z, r in ((2.02, .50, 1.62, .40), (2.50, .60, 1.52, .40), (2.98, .62, 1.28, .37), (3.36, .60, .92, .33)): k.egg((x, y, z), (r, r*.95, r), k=.22)
# pointing finger: behind the coin
k.tube([(2.02, .50, 1.62, .37), (1.62, .60, 2.36, .335), (1.18, .58, 2.86, .315), (.66, .46, 2.94, .285), (.28-g, .30, 2.76, .235)], .09)
# the others are folded away
k.tube([(2.50, .62, 1.52, .37), (2.12, .70, 2.12, .33), (1.62, .45, 2.12, .31), (1.46, .02, 1.72, .28), (1.72, -.18, 1.38, .22)], .08)
k.tube([(2.98, .64, 1.28, .34), (2.78, .66, 1.80, .31), (2.30, .30, 1.76, .29), (2.10, -.08, 1.34, .26), (2.30, -.22, 1.02, .21)], .08)
k.tube([(3.36, .62, .92, .30), (3.30, .60, 1.36, .27), (2.88, .22, 1.32, .25), (2.68, -.08, .96, .22), (2.80, -.18, .72, .18)], .08)
# thumb: in front of it
k.egg((2.05, -.12, .10), (.62, .46, .62), (0, -40, 0), k=.25); k.tube([(2.25, -.05, -.25, .48), (1.72, -.34, .42, .40), (1.26, -.50, 1.06, .33), (.92, -.48, 1.62, .335), (.62-g, -.36, 2.08, .26)], .12)
# creases, sinews
for a, b, r in (((1.44, -.86, 1.02), (1.12, -.80, .90), .035), ((1.34, -.86, 1.14), (1.02, -.82, 1.02), .03), ((1.50, .28, 2.72), (1.32, .30, 2.42), .035), ((1.24, .24, 3.10), (1.12, .24, 2.62), .035), ((1.66, .34, 2.30), (1.96, .22, 2.46), .03)): k.cone(a, b, r, r, .05, -1, 1)
for (x0, z0), (x1, z1) in (((2.05, 1.3), (2.5, -.1)), ((2.5, 1.2), (2.85, -.1)), ((2.95, 1.0), (3.2, -.1))): k.cone((x0, .02, z0), (x1, -.08, z1), .05, .07, .22)
v, f, m = k.mesh(.03); n = len(v); r_ = np.random.default_rng(2); base = V(*lin('dc9a68')); red = V(*lin('c46c44')); warm = np.exp(-((v[:, 0]-.62)**2+(v[:, 2]-2.1)**2)/.18)+np.exp(-((v[:, 0]-.3)**2+(v[:, 2]-2.76)**2)/.14)+.6*sum(np.exp(-((v[:, 0]-x)**2+(v[:, 2]-z)**2)/.09) for x, z in ((2.02, 1.7), (2.5, 1.6), (2.98, 1.36), (3.36, 1.)))
w = np.clip(warm*.55, 0, .7)[:, None]; add('skin', v, f, base*(1-w)+red*w, skin('hand', .55, spec=.35, noise=7., sss=.12))
q = Clay(); q.egg((.66-g, -.60, 2.02), (.15, .07, .20), (12, 0, 38), k=.02); v, f, m = q.mesh(.02); add('nail', v, f, np.tile(lin('e2b48e'), (len(v), 1)), skin('nail', .25, spec=.6))
def lace(P, r=.045): 
    o = Clay(); o.tube([(*p, r) for p in P], .02, n=8); v, f, m = o.mesh(.02); add('string', v, f, np.tile(lin('efe8d8'), (len(v), 1)), skin('string', .8, spec=.1, noise=20.))
if WHAT == 'string':
    c = V(1.30, .56, 2.80); a = np.linspace(0, 2*math.pi, 14); d = V(.66-1.62, 0, 2.94-2.36); d /= np.linalg.norm(d); u = np.cross(d, V(0, 1, 0)); R = .36
    for s in (-.05, .05): lace([tuple(c+d*s*1.3+u*math.cos(t)*R+V(0, 1, 0)*math.sin(t)*R*1.02) for t in a], .055)
    kn = c+V(-.02, -.40, .0); lace([tuple(kn), tuple(kn+V(-.20, -.06, .16)), tuple(kn+V(-.28, -.05, .02)), tuple(kn)], .04); lace([tuple(kn), tuple(kn+V(.16, -.06, .22)), tuple(kn+V(.28, -.05, .10)), tuple(kn)], .04); lace([tuple(kn), tuple(kn+V(-.34, -.10, -.5)), tuple(kn+V(-.62, -.24, -1.2)), tuple(V(-.35, -.42, .55)), tuple(V(-.60, -.30, .70)), tuple(V(-.62, -.16, 1.30)), tuple(V(-.45, -.12, 1.62))], .045)
def coin(o, r=.98, d=.17, turn=(0, 0, 0)):
    M = np.array(mathutils.Euler([math.radians(t) for t in turn]).to_matrix()); n = 48; A = np.linspace(0, 2*math.pi, n, endpoint=False); gold, dark = V(*lin('f2ba34')), V(*lin('9a5c10')); rr = [(0, -d*.30), (.70, -d*.30), (.74, -d*.5), (.94, -d*.5), (1., -d*.36), (1., d*.36), (.94, d*.5), (0, d*.5)]; v = []; f = []
    for a, y in rr: v += [tuple(o+M@V(math.cos(t)*a*r, y, math.sin(t)*a*r)) for t in A]
    for i in range(len(rr)-1): f += [(i*n+j, i*n+(j+1) % n, (i+1)*n+(j+1) % n, (i+1)*n+j) for j in range(n)]
    add('coin', v, f, np.tile(gold, (len(v), 1)), skin('gold', .22, spec=.9), False)
    # her head on it
    B = ["##...........##", "###.........###", ".###.......###.", "..###.###.###..", "...#########...", "..###########..", "..#...###...#..", "..###..#..###..", "...#########...", "...###.#.###...", "....#######....", "....#.#.#.#....", ".....#####....."]; s = r*1.12/15
    for j, row in enumerate(B):
        for i, ch in enumerate(row):
            if ch == '#': bpy.ops.mesh.primitive_cube_add(size=1, location=tuple(o+M@V((i-7)*s, -d*.42, (6-j)*s)), rotation=[math.radians(t) for t in turn]); b = bpy.context.object; b.scale = (s, d*.35, s); bpy.ops.object.transform_apply(location=False, rotation=False); at = b.data.color_attributes.new('col', 'FLOAT_COLOR', 'POINT'); at.data.foreach_set('color', np.tile((*lin('ffd860'), 1), (8, 1)).astype(np.float32).ravel()); b.data.materials.append(bpy.data.materials['gold'])
if WHAT == 'string' or WHAT == 'coin': coin(V(.02, .02, 2.42), turn=(4, 0, -9))
lamp((-6, -9, 10), (1.5, 0, 1.5), 1500, 2.5, (1, .95, .88)); lamp((8, -3, 6), (1.5, 0, 1), 500, 2, (.8, .85, 1)); lamp((-4, -7, -3), (1.5, 0, 1), 160, 3, (1, .7, .5)); shoot(OUT, (1.75, -14, 1.35), (1.75, 0, .75), 6.6, 720, 660, 28, ambient=.12, tint=(.6, .6, .7))
