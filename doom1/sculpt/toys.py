"""Doom Zoom: what the forgotten games in the hall are about. One thing for each, for their signs and their sides. toys.py outdir [n]"""
import sys, os; sys.path.insert(0, '/home/claude/uz/sculpt')
from clay import *
OUT = sys.argv[1]; ONLY = [int(a) for a in sys.argv[2:]]; os.makedirs(OUT, exist_ok=True)
c_ = lambda h: tuple(((int(h[i:i+2], 16)/255)**2.2) for i in (0, 2, 4)); rng = np.random.default_rng(3)
def put(k, pal, h=.035, rough=.4, mirror=False, **q): v, f, m = k.mesh(h, mirror); P = np.array([c_(p) for p in pal]); return add('t', v, f, np.c_[P[m], np.ones(len(m))][:, :3], skin('s%d' % len(bpy.data.materials), rough, **q))
def box(x, y, z, sx, sy, sz, col, rough=.35, bev=.06, turn=(0, 0, 0), glow=0., spec=.6):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, z), rotation=[math.radians(t) for t in turn]); o = bpy.context.object; o.scale = (sx, sy, sz); bpy.ops.object.transform_apply(location=False, rotation=False); b = o.modifiers.new('b', 'BEVEL'); b.width = bev; b.segments = 3; return paint(o, col, rough, glow, spec)
def paint(o, col, rough=.35, glow=0., spec=.6): a = o.data.color_attributes.new('col', 'FLOAT_COLOR', 'POINT'); a.data.foreach_set('color', np.tile((*c_(col), 1), (len(o.data.vertices), 1)).astype(np.float32).ravel()); o.data.materials.append(skin('p%d' % len(bpy.data.materials), rough, glow=glow, spec=spec)); return o
def disc(x, y, z, r, d, col, turn=(90, 0, 0), rough=.35, glow=0., n=40): bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=d, location=(x, y, z), vertices=n, rotation=[math.radians(t) for t in turn]); o = bpy.context.object; b = o.modifiers.new('b', 'BEVEL'); b.width = min(d, r)*.2; b.segments = 2; return paint(o, col, rough, glow)
def cut(pts, d, col, rough=.3, bev=.07, glow=0., turn=0.):      # a flat thing cut out of a plank
    n = len(pts); m = bpy.data.meshes.new('c'); v = [(x, -d/2, z) for x, z in pts]+[(x, d/2, z) for x, z in pts]; m.from_pydata(v, [], [list(range(n)), list(range(2*n-1, n-1, -1))]+[[i, i+n, (i+1) % n+n, (i+1) % n] for i in range(n)]); o = bpy.data.objects.new('c', m); bpy.context.scene.collection.objects.link(o)
    import bmesh; b = bmesh.new(); b.from_mesh(m); bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(m); b.free(); q = o.modifiers.new('b', 'BEVEL'); q.width = bev; q.segments = 3; o.rotation_euler = (0, 0, math.radians(turn)); return paint(o, col, rough, glow)
def taxi():          # a tombstone with a meter
    a = np.linspace(0, math.pi, 24); cut([(-1.5, .7)]+[(-1.5*math.cos(t), 2.9+1.5*math.sin(t)) for t in a]+[(1.5, .7)], 1.0, '8d8f86', .8, .12); cut([(-1.15, 1.9)]+[(-1.15*math.cos(t), 2.9+1.1*math.sin(t)) for t in a]+[(1.15, 1.9)], 1.12, '70736b', .85, .05)
    for y in (-.58,): [box(-1.35+.3*i, y, 1.45+.15*(j-.5)*2, .29, .1, .29, 'ffc916' if (i+j) % 2 else '14120f', bev=.01) for i in range(10) for j in range(2)]
    box(0, 0, .85, 3.5, 1.5, .55, 'f2b90c', .2, .14); box(0, -.8, .62, 3.6, .2, .24, 'c9c9c4', .12, .06)
    for x in (-1.25, 1.25): disc(x, -.80, .98, .30, .2, 'fff6c0', glow=3.); disc(x*.96, -.1, .32, .46, 1.5, '1c1a1c', rough=.7); disc(x*.96, -.88, .32, .22, .08, 'd8d8d4', rough=.15)
    box(0, 0, 4.72, 1.5, .55, .5, 'ffd21f', .3, .08, glow=1.1); k = Clay(); k.egg((0, -.62, 3.15), (.52, .3, .58), k=.05).egg((0, -.68, 2.62), (.32, .24, .24), k=.12); [k.egg((x, -.98, 3.14), (.17, .22, .19), k=.04, mat=1, cut=1) for x in (-.21, .21)]; k.egg((0, -.98, 2.86), (.07, .14, .11), k=.03, mat=1, cut=1); [k.cone((x, -1.0, 2.62), (x, -1.0, 2.42), .025, .025, .01, 1, 1) for x in (-.14, 0, .14)]; put(k, ('e9e2c8', '120c0a'), .02, .5)
def moon():
    k = Clay(); k.egg((0, 0, 2.6), (2., 2., 2.))
    for _ in range(26): d = rng.normal(size=3); d[1] = -abs(d[1])-.2; d /= np.linalg.norm(d); r = rng.uniform(.14, .55); k.egg(tuple(np.array((0, 0, 2.6))+d*(2.0+r*.45)), (r, r, r), k=.12, mat=1, cut=1)
    put(k, ('d6d2c2', 'a9a290'), .04, .9, noise=5.); s = Clay(); s.cone((-2.5, -1.7, 4.9), (1.6, -2.3, 1.1), .10, .10); put(s, ('b9692c',), .03, .4); m = Clay(); box(1.72, -2.32, .98, .9, .4, .3, 'cf2f2a', .3, .08, (0, 40, 0))
    for i in range(30): a = rng.uniform(-1, 1); m.tube([(1.75+a*.35, -2.35+rng.uniform(-.2, .2), .9-a*.3, .10), (2.0+a*.6, -2.4+rng.uniform(-.3, .3), .3-a*.35, .10), (2.1+a*.95+rng.uniform(-.1, .1), -2.4+rng.uniform(-.4, .4), -.35-a*.3, .05)], .03)
    put(m, ('eef0ea',), .03, .8); b = Clay(); [b.egg((rng.uniform(-2.4, .4), rng.uniform(-2.8, -2.2), rng.uniform(-.2, .9)), (r, r, r), k=.01) for r in rng.uniform(.08, .34, 14)]; put(b, ('9fe2ff',), .03, .08)
def volt():
    cut([(.5, 5.2), (-1.5, 2.4), (-.35, 2.5), (-1.25, .0), (1.6, 3.2), (.35, 3.1), (1.7, 5.2)], .7, 'ffd814', .15, .12, .5, -14); k = Clay()
    for a in range(7): q = V(rng.uniform(-1, 1), -.6, rng.uniform(1, 4.6)); s = 1 if q[0] > 0 else -1; p = [tuple(q)+(.05,)]; [p.append((p[-1][0]+s*rng.uniform(.2, .55), -.6+rng.uniform(-.3, .3), p[-1][2]+rng.uniform(-.5, .5), .045*(1-i/6))) for i in range(5)]; [k.cone(u[:3], w[:3], u[3], w[3], .02) for u, w in zip(p[:-1], p[1:])]
    v, f, m = k.mesh(.025); add('z', v, f, np.tile(c_('8fe8ff'), (len(v), 1)), skin('zz', .3, glow=3.)); e = Clay(); [e.egg((x, -.75, z), (.36, .3, .44), k=.02) for x, z in ((-.33, 3.6), (.42, 3.68))]; put(e, ('ffffff',), .02, .1); e = Clay(); [e.egg((x, -1.02, z), (.15, .1, .2), k=.01) for x, z in ((-.25, 3.5), (.46, 3.58))]; put(e, ('16080c',), .02, .1); cut([(-.75, 4.35), (.0, 4.0), (-.02, 3.85), (-.8, 4.15)], .2, '1a1008').location = (0, -.95, 0); cut([(.9, 4.42), (.12, 4.0), (.14, 3.85), (.95, 4.22)], .2, '1a1008').location = (0, -.95, 0)
def grub():
    k = Clay(); P = spline([(2.3, .6, .75, .5), (1.6, .2, .8, .85), (.6, 0, .95, 1.05), (-.4, -.2, 1.5, 1.12), (-.9, -.4, 2.6, 1.1), (-.6, -.7, 3.6, 1.02)], 3)
    for i, p in enumerate(P): k.egg(p[:3], (p[3]*.62, p[3]*1.02, p[3]*1.02), (0, 0 if i < 9 else 70, 0), k=.10, mat=i % 2)
    k.egg((-.6, -.85, 3.55), (1.12, 1., 1.05), k=.12); k.egg((-.7, -1.75, 3.0), (.55, .4, .22), k=.05, mat=2, cut=1); [k.cone((x, y, z), (x-.15, y-.5, z-.45), .15, .05, .06, 3) for x, y, z in ((-1.4, -1., 2.2), (-1.35, -1.1, 1.7), (-.2, -1.4, 2.2), (0, -1.4, 1.6), (.7, -1., .6), (1.4, -.8, .4))]; put(k, ('b8d85a', '8fb93a', '4a0d18', 'e2b04a'), .035, .22, sss=.2)
    e, q = Clay(), Clay()
    for x, y, z, r in ((-1.15, -1.55, 4.0, .36), (-.25, -1.75, 4.05, .44), (-.75, -1.85, 3.5, .24), (.25, -1.45, 3.6, .26), (-1.5, -1.2, 3.5, .2)): e.egg((x, y, z), (r, r, r), k=.01); q.egg((x-.05, y-r*.86, z-.03), (r*.45, r*.25, r*.45), k=.01)
    put(e, ('f6f2e2',), .02, .05); put(q, ('1c0814',), .02, .05); disc(-.5, -.75, 4.78, .78, .5, 'c4162a', (0, 8, 0)); disc(-.51, -.75, 4.62, .81, .16, 'f0c040', (0, 8, 0), .15); k = Clay(); [k.egg((-.7+.32*(i-1.5)*.9, -2.0, 2.92+.05*(i % 2)), (.09, .08, .13), k=.01) for i in range(4)]; put(k, ('fff4d8',), .02, .2)
def exit_():
    box(-.6, .2, 1.4, .22, .22, 3.6, '9a958c', .5, .04, (0, 4, 0)); box(.9, .2, 1.4, .22, .22, 3.6, '9a958c', .5, .04, (0, 4, 0)); p = [(-2.3, 2.9), (-2.3, 4.6), (1.3, 4.6), (1.3, 5.15), (2.75, 3.75), (1.3, 2.35), (1.3, 2.9)]; cut([(x*1.06+.0, (z-3.75)*1.1+3.75) for x, z in p], .20, 'e9ece2', .35, .04); q = cut(p, .3, '0c7a44', .4, .03)
    k = Clay(); [k.egg((x, -.16, z), (r, .1, r), k=.01, mat=0) for x, z, r in ((-1.6, 4.2, .12), (-1.45, 3.3, .1), (.5, 4.25, .11), (1.75, 3.9, .12))]; put(k, ('0a0a0a',), .02, .9)
    for i, w in enumerate(('EXIT',)):
        bpy.ops.object.text_add(location=(-2.05, -.2, 3.22), rotation=(math.radians(90), 0, 0)); o = bpy.context.object; o.data.body = w; o.data.size = 1.5; o.data.extrude = .04; o.data.font = bpy.data.fonts.load('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'); bpy.ops.object.convert(target='MESH'); paint(o, 'f4f6ea', .4, .4)
    k = Clay(); k.egg((-.1, -1.2, .6), (2.1, .9, .42), k=.1).egg((.2, -1.1, 1.0), (1.05, .72, .42), k=.12).egg((-1.5, -1.3, .52), (.8, .85, .36), k=.2); put(k, ('b01818',), .03, .08); k = Clay(); k.egg((.2, -1.32, 1.06), (.86, .62, .28), k=.02); put(k, ('0c1220',), .03, .03); [disc(x, -1.75, .26, .42, .35, '141214', rough=.7) for x in (-1.35, 1.2)]; [disc(x, -1.95, .26, .21, .06, 'd8d8d8', rough=.1) for x in (-1.35, 1.2)]; disc(-2.18, -1.55, .62, .14, .1, 'fff2b0', (90, 0, -60), glow=4.)
def comet():
    k = Clay(); k.egg((1.0, 0, 3.6), (1.25, 1.2, 1.2)); [k.egg((1.0+1.2*d[0], 1.15*d[1], 3.6+1.15*d[2]), (.42, .42, .42), k=.2) for d in (lambda n: n/np.linalg.norm(n, axis=1)[:, None])(rng.normal(size=(14, 3)))]; put(k, ('8fb7d6',), .035, .6, noise=4.)
    for _ in range(26): d = rng.normal(size=3); d[1] = -abs(d[1]); d /= np.linalg.norm(d); s = rng.uniform(.2, .46); box(1.0+1.3*d[0], 1.25*d[1], 3.6+1.25*d[2], s, s, s, 'f4fbff', .05, .02, tuple(rng.uniform(0, 90, 3)))
    k = Clay(); 
    for i in range(22): a = i*2.4; r = .95*math.sqrt((i+.5)/22); o = V(1.0-.6+math.cos(a)*r*.75, math.sin(a)*r, 3.6-.6+math.cos(a)*r*-.75); l = rng.uniform(2, 4.4)*(1.2-r*.5); k.tube([(*o, .34), (*(o+V(-.35, 0, -.35)*l*.5), .26), (*(o+V(-.72, 0, -.70)*l+V(*rng.normal(0, .1, 3))), .02)], .08, i % 3)
    v, f, m = k.mesh(.04); P = np.array([c_(p) for p in ('28d0ff', 'ffffff', '1c7cff')]); add('f', v, f, P[m], skin('fl', .4, glow=1.3))
def mule():
    k = Clay(); k.egg((-.2, 0, 3.3), (.95, .85, .95)).tube([(-.2, 0, 3.2, .78), (-.9, -.5, 2.4, .62), (-1.45, -.9, 1.7, .56)], .15).egg((-1.55, -1.0, 1.55), (.62, .60, .50), k=.15, mat=1).tube([(.1, .2, 3.1, .85), (.9, .5, 2., 1.0), (1.4, .6, .6, 1.25)], .2)
    for s in (-1, 1): k.tube([(.05, .45*s, 4.0, .24), (.15+.25*s, .8*s, 5.0, .30), (.1+.5*s, .9*s, 5.9, .06)], .1); k.egg((-1.98, -1.12+.28*s, 1.62), (.12, .1, .13), k=.03, mat=2, cut=1)
    k.cone((-2.0, -1.45, 1.25), (-1.2, -1.55, 1.42), .04, .04, .03, 2, 1); put(k, ('7a6250', 'cdbca4', '1c100c'), .035, .7, noise=9.); h = Clay(); [h.tube([(.1+.12*i, .1, 4.35-.42*i, .16), (.5+.12*i, .1+.1*math.sin(i), 4.75-.45*i, .15), (.75+.12*i, .1, 4.5-.42*i, .04)], .05) for i in range(8)]; put(h, ('2a1a14',), .03, .6)
    e, q = Clay(), Clay(); e.egg((-.78, -.62, 3.35), (.26, .2, .28), k=.01); q.egg((-.92, -.76, 3.32), (.12, .1, .16), k=.01); put(e, ('fff8ea',), .02, .05); put(q, ('1c0c08',), .02, .05); a = np.linspace(0, 2*math.pi, 11)[:-1]+math.pi/2; s = cut([((.62 if i % 2 == 0 else .26)*math.cos(t), (.62 if i % 2 == 0 else .26)*math.sin(t)) for i, t in enumerate(a)], .2, 'ffd21f', .1, .04, .7, -35); s.location = (-.75, -.75, 3.95)
def teeth():
    k = Clay(); T = np.linspace(-1.25, 1.25, 26)
    for z, s in ((1.5, 1), (3.75, -1)): k.tube([(1.65*math.sin(t), -1.5*math.cos(t)+.6, z+(.12 if s < 0 else 0), .52) for t in T], .12)
    put(k, ('e0344a',), .035, .12, sss=.1); k = Clay()
    for t in np.linspace(-1.18, 1.18, 9):
        w = .25-.05*abs(t); 
        for z, s in ((1.98, 1), (3.35, -1)): k.egg((1.72*math.sin(t), -1.62*math.cos(t)+.5, z), (w*(.6+.4*math.cos(t)), .17, .36), (0, 0, math.degrees(t)*.0), k=.02)
    put(k, ('fffdf2',), .025, .05); [disc(x, -.9, .55, .34, .9, 'f2b81c') for x in (-.75, .75)]; [box(x, -1.25, .28, .7, 1.4, .3, 'f2b81c', .2, .12) for x in (-.75, .75)]; disc(2.35, .2, 2.4, .1, .9, 'c9cdd2', (0, 90, 0), .1); [disc(2.95, .2, 2.4+d, .36, .1, 'c9cdd2', (90, 0, 0), .1) for d in (-.38, .38)]
    for s in (-1, 1): cut([(0, .82), (s*.95, 1.3), (s*.95, .3)][::s], .3, '2440c8', .3, .08).location = (0, -1.75, 0)
    disc(0, -1.85, .8, .2, .35, '1a2f9c')
    k = Clay(); [k.egg((x, -1.0, 4.75), (.42, .4, .46), k=.01) for x in (-.5, .5)]; put(k, ('ffffff',), .02, .05); k = Clay(); [k.egg((x+.03, -1.36, 4.7), (.17, .1, .2), k=.01) for x in (-.42, .4)]; put(k, ('10080c',), .02, .05)
A = [taxi, moon, volt, grub, exit_, comet, mule, teeth]
for i, f in enumerate(A):
    if ONLY and i not in ONLY: continue
    reset(); f(); lamp((-5, -10, 10), (0, 0, 2.5), 2600, 3, (1, .95, .88)); lamp((9, 3, 7), (0, 0, 2.5), 1800, 3, (.55, .75, 1)); lamp((-9, 4, 3), (0, 0, 2.5), 1100, 3, (1, .5, .4)); lamp((0, -8, -3), (0, 0, 2), 300, 4, (1, .8, .7)); shoot(f'{OUT}/toy{i}.png', (-3.5, -16, 5.2), (-.05, 0, 2.55), 6.9, 640, 640, 24, ambient=.2, tint=(.6, .6, .75)); print('did', i, flush=True)
