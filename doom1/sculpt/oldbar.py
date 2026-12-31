"""Doom Zoom: the bar that was there before her, out of the same clay: a demon with your face in its mouth, its spine along the top, ribs, and its hand on
your ammo. oldbar.py out.png [spp]"""
import sys; sys.path.insert(0, '/home/claude/uz/sculpt'); from hud import *
rg = np.random.default_rng(5)
def P(c, pts, k=.05, n=5): return c.tube(path(pts), k, n=n)
def E(c, x, y, d, rx, ry, rd, turn=0, k=.05, cut=0): return c.egg(tuple(at(x, y, d)), (rx*U*AX, rd*U, ry*U), (0, turn, 0), k=k, cut=cut)
def put(c, name='body_', h=.022, col=.5, mat='head'): v, f, m = c.mesh(h); return add(name, v, f, np.broadcast_to(V(col, col, col), (len(v), 3)), D.MATS[mat])
def spine(x0, x1, y, off=0, step=9.6, big=1.3):          # few vertebrae, and each sits on the next: a drum with a waist, a thorn, and two short wings
    n = max(1, round((x1-x0)/step)); step = (x1-x0)/n; c = Clay(); P(c, [(off+x, y+1.1+.3*math.sin(x), .6, 1.15) for x in np.linspace(x0, x1, n*2+1)], .05, 4); put(c, 'cord', .03, .3)
    for i in range(n):
        c = Clay(); x = off+x0+(i+.5)*step; s = big*(1+.05*math.sin(i*2.1)); yy = y+.3*math.sin(i*1.3)
        for g in (-1, 1): E(c, x+g*step*.335, yy+.6, -.4, step*.185, 3.5, 3.9, k=.03)
        P(c, [(x-step*.34, yy+.6, -.2, 2.5), (x, yy+.7, -.2, 2.0), (x+step*.34, yy+.6, -.2, 2.5)], .04, 4); P(c, [(x+.2, yy-1.4, -1, 1.45*s), (x-.5, yy-4.2, -1.4, 1.05*s), (x-1.7, yy-7.2, -1.6, .35)], .05)
        for g in (-1, 1): P(c, [(x+g*.6, yy+1.6, -3.4, 1.0), (x+g*2.6, yy+3.9, -4., .55)], .03, 3)
        put(c, h=.022, col=.48+.08*rg.random())
def bonepost(x, y0, y1, r, off=0, d=0):          # a long bone that stands on end: thick where it ends, worn thin between
    c = Clay(); x += off; q = [(x, y0, d, r*1.25), (x+.2, y0+(y1-y0)*.14, d, r*.86), (x-.2, y0+(y1-y0)*.45, d, r*.66), (x+.2, y0+(y1-y0)*.8, d, r*.8), (x, y1, d, r*1.2)]; P(c, q, .05, 8)
    for sg in (-1, 1): E(c, x+sg*r*.62, y0+1.2, d-.6, r*.72, 1.9, r*.8)
    P(c, [(x+r*.35, y0+4, d-r*.7, .5), (x-r*.25, (y0+y1)/2, d-r*.62, .35), (x+r*.3, y1-3, d-r*.7, .45)], .03, 6); put(c, h=.024, col=.44)
def rib(x, y, way, down, off=0, r=1.95):          # one rib of a chest: a knob where it sits on the spine, out in one bow, and in again to a blunt end
    c = Clay(); x += off; P(c, [(x-way*1.2, y-.4, -1.5, r*1.25), (x+way*2.6, y+down*.16, -4.6, r*1.08), (x+way*4.2, y+down*.46, -6., r), (x+way*3.0, y+down*.78, -5., r*.92), (x-way*.6, y+down, -3., r*.80)], .05, 9); E(c, x-way*1.2, y-.4, -2.4, 2.7, 2.7, 2.6)
    P(c, [(x+way*1.4, y+down*.14, -6., .45), (x+way*3.4, y+down*.46, -7.6, .55), (x+way*2.2, y+down*.76, -6.4, .4)], .03, 6, ); put(c, 'rib', .02, .56)
def demon(cx, y):          # y: where the brow is
    c = Clay(); X = lambda x: cx+x*1.27
    E(c, X(0), y+1, 0, 17, 8.6, 8); E(c, X(0), y-4.5, 1, 12, 6.2, 7)          # the skull, and it is broad
    for s in (-1, 1):
        P(c, [(X(s*1.6), y+2.4, -8.4, 1.9), (X(s*6.2), y+.2, -8.6, 2.5), (X(s*11.2), y-2.8, -5.4, 2.1), (X(s*14.4), y-3.6, -1.6, 1.3)], .07)          # brows, drawn down to the middle: it is angry
        E(c, X(s*7.4), y+4.7, -8.6, 4.9, 2.5, 3.6, s*14, k=.05, cut=1)          # the holes for its eyes
        P(c, [(X(s*2.6), y+7.2, -8, 1.7), (X(s*8.4), y+8.6, -7.4, 2.2), (X(s*13.4), y+6.4, -3.5, 2.3), (X(s*15.4), y+2.4, 0, 1.6)], .07)          # cheekbones
        P(c, [(X(s*13.6), y+6.4, -3, 2.6), (X(s*15.9), y+13, -2.6, 2.3), (X(s*16.6), y+21, -2.4, 2.1), (X(s*16.2), y+30, -2, 2.3), (X(s*15.6), y+41, -1.4, 2.7)], .06, 7)          # its jaw, wide open round your face
        for i, (a, b) in enumerate(((14, 9.), (19.5, 10.4), (25, 10.6))): P(c, [(X(s*(16.2-.4*i)), y+a, -3, 1.2), (X(s*(13.6-.2*i)), y+a+1.2, -4.6, .8), (X(s*(12.1-.1*i)), y+a+.6, -5, .14)], .03)          # ... with teeth in it
        for i in range(3): P(c, [(X(s*(3+3.2*i)), y-5.4-.4*i, -6.6+i, .55), (X(s*(4.6+3.4*i)), y-9+1.2*i, -4.2+i, .42)], .05, 4)          # wrinkles up its forehead
        E(c, X(s*1.7), y+6.4, -9.6, .95, 1.5, 1.4, s*-14, k=.03, cut=1)          # nose
    P(c, [(X(0), y-6, -6, 1.5), (X(0), y, -8.8, 1.5), (X(0), y+4.2, -10.2, 1.4), (X(0), y+6., -10., .8)], .06); P(c, [(X(-9), y+9.6, -7, 1.7), (X(-4.5), y+9.2, -9.2, 1.9), (X(0), y+8.8, -9.8, 1.9), (X(4.5), y+9.2, -9.2, 1.9), (X(9), y+9.6, -7, 1.7)], .06); 
    for s in (-1, 1):
        for i in range(4): P(c, [(X(s*(14.2+.9*i)), y+7+2*i, -5+.7*i, .55), (X(s*(15.2+.8*i)), y+17+2*i, -4.6+.6*i, .6), (X(s*(14.4+.8*i)), y+30+i, -4.2+.6*i, .45)], .035, 6)
        E(c, X(s*10.4), y+10.8, -5.4, 2.6, 1.6, 2.2, s*30, k=.05, cut=1); E(c, X(s*12.2), y+1.4, -5.2, 1.5, 1.1, 1.6, k=.04, cut=1)
        P(c, [(X(s*12.5), y-6.5, -2.5, 1.7), (X(s*9.8), y-3.2, -5.4, 1.2), (X(s*7.6), y-2.6, -7, .7)], .05)
    for q in ([(-6, -8.4), (-4.6, -5.4), (-5.4, -3.2)], [(3.2, -9.6), (2.6, -7), (3.8, -5)], [(-16.4, 15), (-15.2, 19), (-16.4, 22)], [(15.6, 24), (16.6, 28), (15.4, 32)]): c.tube(path([(X(a), y+b, (-7.4 if b < 0 else -4.2), .5) for a, b in q]), .02, n=4, cut=1)
    put(c, 'demon', .018, .42)
    for i, (x, l) in enumerate(((-11.4, 4.2), (-8.6, 7.6), (-5.2, 4.), (-2., 3.2), (1.6, 3.4), (5.0, 3.8), (8.5, 7.9), (11.3, 4.))):          # upper teeth, over your hair
        q = Clay(); r = .95 if l < 7 else 1.35; P(q, [(X(x), y+9.8, -8.2+abs(x)*.12, r), (X(x*1.01), y+10+l*.55, -9+abs(x)*.12, r*.72), (X(x*.97), y+10.2+l, -8.6+abs(x)*.12, .12)], .02); put(q, 'tooth', .017, .66)
    for s in (-1, 1):
        E_ = Clay(); E(E_, X(s*7.2), y+4.6, -6.6, 3.1, 1.7, 2.2); put(E_, 'eyeball', .017, .9)
        # horns: out, up, and round
        h = [(X(s*9.5), y-5.5, -1, 4.0), (X(s*13.5), y-11.5, -1.5, 4.0), (X(s*19.5), y-15.2, -2.5, 3.7), (X(s*26), y-13.4, -4, 3.2), (X(s*29.4), y-7.4, -5.4, 2.6), (X(s*27.4), y-2.2, -6.6, 1.9), (X(s*23.2), y-1.8, -7.6, 1.2), (X(s*21.6), y-4.8, -8, .4)]
        q = Clay(); pts = spline([(a, b, c_, r) for a, b, c_, r in h], 9); P(q, h, .04, 9); 
        for i in range(4, len(pts)-7, 4): a, b, c_, r = pts[i]; t = pts[i+1]-pts[i-1]; t /= np.linalg.norm(t[:2]); n = V(-t[1], t[0]); w_ = .62+.12*r; P(q, [(a+n[0]*r*math.cos(g)*.93, b+n[1]*r*math.cos(g)*.93, c_-r*math.sin(g)*.93, w_) for g in np.linspace(-.25, math.pi+.25, 9)], .02, 2)          # rings, one for each hundred years
        put(q, 'horn_', .02, .56)
def bone(c, a, b, ra, rb):          # one link of a finger, and its two knobs
    a, b = np.array(a, float), np.array(b, float); m = (a+b)/2; P(c, [(*a, ra), (*(a*.72+b*.28), ra*.72), (*m, min(ra, rb)*.66), (*(a*.25+b*.75), rb*.74), (*b, rb)], .035, 5)
    d = b-a; n = V(-d[1], d[0], 0); n /= np.linalg.norm(n)+1e-6
    for q, r_ in ((a, ra), (b, rb)):
        for g in (-1, 1): e = q+n*g*r_*.62; E(c, e[0], e[1], e[2]-.4, r_*.66, r_*.66, r_*.7, k=.03)
def hand(cx, y):          # bones that hold on: the back of it lies on the beam, the fingers come over the edge and down to your number
    for i, x in enumerate((-16.2, -5.6, 5.2, 15.8)):
        h = (2.4, 0, .4, 2.8)[i]; p0, p1, p2, p3 = (cx+x*.74, y+2.5+h, 3.5), (cx+x*.96, y-6.8+h, -4.6), (cx+x*1.03, y+1.2+h, -9.6), (cx+x*1.05, y+8.4+h, -9.4)
        c = Clay(); bone(c, p0, p1, 2.5, 3.0); put(c, 'hand', .02, .47); c = Clay(); bone(c, (p1[0], p1[1]+.8, p1[2]-1.4), p2, 2.8, 2.35); put(c, 'hand', .02, .5); c = Clay(); bone(c, (p2[0], p2[1]+1., p2[2]-.6), p3, 2.2, 1.8); put(c, 'hand', .02, .47)
        q = Clay(); P(q, [(p3[0], p3[1]-.6, p3[2], 1.9), (p3[0]+x*.01, p3[1]+3.6, p3[2]-1.2, 1.5), (p3[0], p3[1]+8., p3[2]+.2, .15)], .03, 6); put(q, 'claw_', .017, .64)
    c = Clay(); E(c, cx, y+.6, 4, 19, 3.6, 4.4); put(c, 'hand', .025, .4)
def ledge(x0, x1, y, off=0): c = Clay(); q = [(off+x, y+.4*math.sin(x*.7+off), 3.5, 2.6+.25*math.sin(x*.9)) for x in np.linspace(x0, x1, max(3, int((x1-x0)/9)))]; P(c, q, .08); put(c, 'stone_', .035, .36)
def build_old():          # (where the holes are: doom_sbar.zs, DrawCarvedBar)
    demon(39.5, 160.5); ledge(60, 112, 168.4); spine(66, 128, 165.2)
    box(-1, 169, 4, 206, 0, 5, .8); box(14, 169, 19, 206, 0, 5, .8); box(-1, 166.4, 17, 171, -1, 6, 1.2); [box(3, y-1.2, 15, y+1.2, 0, 5, .5) for y in (180.3, 190.3)]
    bonepost(61.6, 171, 201, 4.2); bonepost(86, 171, 201, 3.1); bonepost(108.8, 171, 201, 3.0)
    for x, dn in ((117.2, 23), (124.6, 15)): rib(x-1.4, 166.4, 1, dn)
    ledge(16, 128, 168.4, R0); spine(66, 131, 165.2, R0); spine(0, 24, 165.2, R0)
    for x, dn in ((10.8, 23), (3.4, 15)): rib(x+1.4, 166.4, -1, dn, R0)
    bonepost(18.6, 171, 201, 3.0, R0); bonepost(65.4, 171, 201, 3.7, R0); box(R0+127, 170, R0+131, 206, 0, 5, .8); hand(R0+42, 161.5)
if __name__ == '__main__':
    out, spp = sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 24; reset(); D.mats()
    for q, (sc, bp) in dict(head=(15, .030), scale=(0, 0), bone=(0, 0)).items(): D.MATS[q] = skin(q, .85, scale=8.5 if q == 'head' else 0, bump=.022, spec=.12, noise=11)
    build_old(); w = (R0+130)*U*AX; c = V(w/2, 0, (200-164)*U); lamp(c+V(-10, -16, 18), c, 9000, 6, (1, .98, .93)); lamp(c+V(12, -8, 14), c, 2600, 5, (.85, .9, 1)); shoot(out, c+V(0, -40, 3.), c, w, 1400, 432, spp, ambient=.22, tint=(.7, .75, .75))
    for o in bpy.data.objects:
        if o.type == 'MESH': a = o.data.attributes['col']; k = (1, 0, 0) if o.name.startswith('eyeball') else (0, 0, 1); a.data.foreach_set('color', np.tile(np.array((*k, 1), np.float32), len(a.data)))
    m = bpy.data.materials.new('id'); m.use_nodes = True; n, l = m.node_tree.nodes, m.node_tree.links; e = n.new('ShaderNodeEmission'); t = n.new('ShaderNodeAttribute'); t.attribute_name = 'col'; l.new(t.outputs['Color'], e.inputs['Color']); l.new(e.outputs[0], n['Material Output'].inputs['Surface'])
    for o in bpy.data.objects:
        if o.type == 'MESH': o.data.materials.clear(); o.data.materials.append(m)
    bpy.context.scene.cycles.use_denoising = False; bpy.context.scene.cycles.samples = 5; bpy.context.scene.render.filepath = out.replace('.png', '_id.png'); bpy.ops.render.render(write_still=True)
