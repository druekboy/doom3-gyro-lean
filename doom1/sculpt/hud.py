import sys; sys.path.insert(0, '/home/claude/uz/sculpt')
from clay import *
import draco as D
U = 1/9.                        # one dot of the bar
AX = 3/3.6                      # a dot on the screen is higher than it is wide
def at(x, y, d=0.): return V(x*U*AX, d*U, (200-y)*U)
def path(p): return [(x*U*AX, d*U, (200-y)*U, r*U) for x, y, d, r in p]
def box(x0, y0, x1, y1, d0=0., d1=6., bev=1.2):
    v = [at(x, y, d) for d in (d0, d1) for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))]; f = [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]; o = add('box', v, f, np.broadcast_to(V(.42, .42, .42), (8, 3)), D.MATS['bone'], False); m = o.modifiers.new('b', 'BEVEL'); m.width = bev*U; m.segments = 2
def wall(off, posts, top, x0, x1, keys=()):
    for a, b in posts: box(off+a, top, off+b, 206, -1, 6)
    box(off+x0, top, off+x1, 171, -1.6, 6)
    for a, b, y in keys: box(off+a, y-1.2, off+b, y+1.2, 0, 6, .5)
R0 = 150
def frames(top=164.5):
    wall(0, ((-1, 4), (14, 22), (57, 66), (83, 89), (106, 111.5)), top, -1, 111.5, ((3, 15, 180.3), (3, 15, 190.3))); wall(R0, ((16.5, 21), (62, 69), (126, 130)), top, 16.5, 130)
def dragon(P_, headat, headdir, size, up=(0, 0, 1), legs=(), crest=.5, tuft=True, tuftn=12, tufts=.8, every=.2, u0=None, **kw):
    if P_ is not None:
        P = D.body(path(P_), ds=.17, u0=u0); D.crest(P, every, crest, .06, .97)
        if tuft: D.tailtuft(P, tuftn, tufts)
    if headat is not None: D.head(at(*headat), D.look(headdir, up), size, **kw)
def paw(x, y, d, size, fwd=(0, -1, -.2), out=(1, 0, 0)):
    f = np.array(fwd, float); f /= np.linalg.norm(f); o = np.array(out, float); o -= f*(o@f); o /= np.linalg.norm(o); u = np.cross(f, o); u = u if u[2] > 0 else -u; D.leg(at(x, y, d), np.stack([f, o, u], 1), size)
def claws(cx, y, k=1.):
    c = Clay(); 
    for i, x in enumerate((-15, -5, 5, 15)):
        h = (1.6, 0, 0, 1.6)[i]; q = [(cx+x*.8, y+4+h, 6, 2.9), (cx+x*.95, y-1+h, 0, 3.1), (cx+x, y+1+h, -7, 3.3), (cx+x*1.04, y+6+h, -10, 2.9), (cx+x*1.05, y+10+h, -9.5, 2.3)]; c.tube(path(q), .06); 
        for j in (2, 3): c.egg(at(*q[j][:3]), (3.5*U, 3.3*U, 1.5*U), k=.05)
        b = at(cx+x*1.05, y+9+h, -9.5); D.lock('claw', [b, b+V(0, -.12, -.35), b+V(0, .02, -.75), b+V(0, .22, -1.1)], .29, V(.3, .28, .24), V(.75, .7, .6), 'horn', 10, 1., 0, 5, 1.2)
    v, f, m = c.mesh(.03); add('hand', v, f, np.broadcast_to(D.VIO, (len(v), 3)), D.MATS['head'])
def stonework(mark=None):
    for o in bpy.data.objects:
        if o.type != 'MESH' or 'col' not in o.data.attributes: continue
        a = o.data.attributes['col']; n = len(a.data); c = np.empty(n*4, np.float32); a.data.foreach_get('color', c); c = c.reshape(-1, 4); l = c[:, :3]@V(.3, .55, .15); k = np.clip(l/max(np.median(l), 1e-3), .45, 1.45)*.40; c[:, :3] = k[:, None]; a.data.foreach_set('color', c.ravel())
CLASS = dict(gold=V(1, 0, 0), belly=V(0, 1, 0), mane=V(0, 0, 1), bone=V(1, 1, 0), iris=V(0, 1, 1), black=V(0, 0, 0), frame=V(1, 0, 1), mouth=V(1, 1, 1))
def classes():
    for o in bpy.data.objects:
        if o.type != 'MESH' or 'col' not in o.data.attributes: continue
        a = o.data.attributes['col']; n = len(a.data); c = np.empty(n*4, np.float32); a.data.foreach_get('color', c); c = c.reshape(-1, 4); N = o.name.split('.')[0]; q = c[:, :3]
        k = dict(body=None, skull=None, jaw=None, leg='gold', lid='gold', ball='gold', lash='black', ear='gold', horn='bone', claw='bone', tooth='bone', box='frame', hand='gold', tongue='mouth', eye=None).get(N, 'mane'); 
        if k: q[:] = CLASS[k]
        elif N == 'body': w = (q[:, 2] > q[:, 0]*.45); q[:] = np.where(w[:, None], CLASS['belly'], CLASS['gold'])
        elif N == 'eye': q[:] = np.where((q.max(1) < .05)[:, None], CLASS['black'], np.where((q[:, 0] > .35)[:, None], CLASS['iris'], CLASS['belly']))
        else: w = (q[:, 1] < q[:, 0]*.2); q[:] = np.where(w[:, None], CLASS['mouth'], CLASS['gold'])
        a.data.foreach_set('color', c.ravel())
    m = bpy.data.materials.new('id'); m.use_nodes = True; n, l = m.node_tree.nodes, m.node_tree.links; e = n.new('ShaderNodeEmission'); t = n.new('ShaderNodeAttribute'); t.attribute_name = 'col'; l.new(t.outputs['Color'], e.inputs['Color']); l.new(e.outputs[0], n['Material Output'].inputs['Surface'])
    for o in bpy.data.objects:
        if o.type == 'MESH': o.data.materials.clear(); o.data.materials.append(m)
SHUT = True
def build(which, toon=False):
    kw = dict(shut=SHUT, big=1.7 if toon else 1.); grow = 1.16 if toon else 1.
    OUT = (-1, -.35, 0)
    if which == 'a':                # she lies around your face in a ring, and the end of her around the ammo
        dragon([(49, 161, -4, 4.2), (58, 167, -4, 4.3), (62.2, 178, -3, 4.2), (61.5, 192, -2, 4.2), (54, 205, 0, 4.2), (26, 205, 0, 4.), (19.6, 192, -2, 3.9), (19.2, 178, -3, 3.9), (22, 167, -4, 4.4), (34, 161.5, -3, 4.8), (50, 160.5, 4, 5.), (68, 163, -1, 5.), (84, 161, -3, 4.8), (98, 164.5, -3, 4.4), (110, 163.5, -3, 3.8), (117, 172, -3, 3.3), (115, 186, -3, 2.7), (118, 204, -3, 2.)], (45.5, 159, -8), (-1, -.30, -.12), 1.8*grow, crest=.42, tuft=False, jaw=3, ant=.8, mane=.8, **kw)
        dragon([(R0+16, 206, -2, 4.6), (R0+14.5, 190, -3, 4.7), (R0+17, 175, -3, 4.7), (R0+26, 165, -3, 4.8), (R0+41, 161.5, -3, 4.8), (R0+56, 165, -3, 4.3), (R0+63.8, 175, -3, 3.7), (R0+65, 192, -2, 3.4), (R0+65, 206, 0, 3.4)], None, None, 1, crest=.42, tuft=False, u0=OUT); dragon([(R0+58, 170, 2, 4.4), (R0+70, 162.5, -3, 4.2), (R0+86, 165., -3, 3.7), (R0+100, 162., -3, 3.1), (R0+112, 164.5, -3, 2.3), (R0+118, 162.5, -3, 1.6)], None, None, 1, crest=.38, tufts=.7)
    if which == 'b':                # your face in her mouth, like the demon's; and her claw on the ammo
        dragon(None, (39.5, 160.5, 2), (0, -1, -.06), 3.35*(1.05 if toon else 1), gaze=.75, jaw=70, under=False, ant=.60, mane=.55, whisk=[(1.24, .24, .10), (1.34, .50, .02), (1.24, .80, .10), (1.05, 1.02, .02), (.9, 1.25, -.10), (.8, 1.5, -.04), (.7, 1.75, -.12), (.6, 1.95, -.02)], **kw)
        dragon([(56, 160, 6, 5.), (64, 166, 0, 5.4), (76, 162.5, -3, 5.2), (90, 166, -3, 4.8), (102, 162.5, -3, 4.2), (112, 168, -3, 3.6), (116, 182, -3, 3.), (113, 194, -3, 2.4), (118, 206, -3, 1.6)], None, None, 1, crest=.42, tuft=False)
        dragon([(R0+15, 206, -1, 3.), (R0+13.5, 190, -2, 3.8), (R0+17, 174, -1, 4.6), (R0+29, 163.5, 2, 5.), (R0+48, 161.5, 2, 5.), (R0+64, 165.5, -2, 4.8), (R0+80, 162.5, -3, 4.2), (R0+96, 165.5, -3, 3.4), (R0+110, 162.5, -3, 2.4), (R0+119, 164, -3, 1.4)], None, None, 1, crest=.42, tufts=.7, u0=OUT); claws(R0+41.5, 157)
    if which == 'c':                # she sleeps along the top, her chin by your armor
        dragon([(84, 157, -5, 4.8), (76, 155, -4, 5.2), (66, 160, -3, 5.8), (54, 159, -3, 6.2), (42, 153.5, -2, 6.6), (30, 155, -2, 6.6), (19, 162, -2, 6.4), (10, 167, -3, 5.8), (2, 164, -3, 5.), (-8, 170, -3, 4.)], (90, 159, -6), (1, -.42, -.10), 1.75*grow, crest=.5, tuft=False, jaw=2, ant=.85, mane=.8, **kw); paw(66, 160, -7, 1.35, (.6, -1, -.2), (.6, -.6, 0)); paw(31, 158, -7, 1.35, (.5, -1, -.2), (.5, -.6, 0))
        dragon([(R0+134, 160, -3, 5.), (R0+118, 164, -3, 5.2), (R0+104, 160.5, -3, 5.4), (R0+88, 164.5, -3, 5.4), (R0+72, 160, -3, 5.2), (R0+56, 163, -3, 4.9), (R0+40, 159.5, -3, 4.5), (R0+25, 163, -3, 4.), (R0+16, 173, -3, 3.4), (R0+18, 186, -4, 2.6), (R0+15, 193, -4, 2.)], None, None, 1, crest=.5, tufts=.7); paw(R0+52, 162, -7, 1.25, (-.4, -1, -.2), (.5, -.6, 0))
if __name__ == '__main__':
    which, style = sys.argv[1:3]; reset(); D.mats()
    if style == 'stone': 
        for k, (sc, bp) in dict(head=(15, .030), scale=(0, 0)).items(): D.MATS[k] = skin(k, .85, scale=sc, bump=bp, spec=.12, noise=9)
    SHUT = style == 'stone'; frames()
    if style != 'stone':
        for o in bpy.data.objects:
            if o.type == 'MESH': a = o.data.attributes['col']; a.data.foreach_set('color', np.tile(np.array((.10, .03, .22, 1), np.float32), len(a.data)))
    build(which, style == 'toon')
    if style == 'stone': stonework()
    w = (R0+130)*U*AX; c = V(w/2, 0, (200-164)*U); lamp(c+V(-10, -16, 18), c, 9000, 6, (1, .98, .93)); lamp(c+V(12, -8, 14), c, 2600, 5, (.85, .9, 1))
    shoot(f'/tmp/mk/hud_{which}_{style}.png', c+V(0, -40, 3.), c, w, (R0+130)*5, 72*6, 24, ambient=.22, tint=(.7, .75, .75))

    if style != 'stone': classes(); bpy.context.scene.cycles.use_denoising = False; bpy.context.scene.cycles.samples = 6; bpy.context.scene.render.filepath = f'/tmp/mk/hud_{which}_{style}_id.png'; bpy.ops.render.render(write_still=True)
