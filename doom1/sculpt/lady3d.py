"""Doom Zoom: golden Draco in the world, made of pieces like the black one: she comes out of her machine and swims through the air while time
stands still. lady3d.py render outdir [parts] | pack renders spritesdir"""
import sys, os; sys.path.insert(0, '/home/claude/uz/sculpt'); from clay import *
import draco as D
def rest(): D.rng = np.random.default_rng(4)
def piece(r0, r1, long_=2.1, legs=0, tuft=False):
    rest(); L = long_/2; e = lambda x, r: (x, 0, 0, r); back = [] if tuft else [e(-L-.05, r1*.95), e(-L-.25, r1*.72), e(-L-.34, r1*.34), e(-L-.38, .02)]; P = D.body([e(L+.38, .02), e(L+.34, r0*.34), e(L+.25, r0*.72), e(L+.05, r0*.95), e(L-.2, r0), e(0, (r0+r1)/2), e(-L+.2, r1)]+(back or [e(-L, r1)]), ds=.17, u0=(0, 0, 1)); D.crest(P, .13, .50, .06, .97)
    if tuft: D.tailtuft(P, 16, 1.0)
    for s in (-1, 1) if legs else (): f = V(.35, 0, -.25); f /= np.linalg.norm(f); o = V(0, s, 0); u = np.cross(f, o)*s; u = u if u[2] > 0 else -u; D.leg(V(.1, s*.34, -.22), np.stack([f, o, u], 1), .95)
def head(jaw): rest(); piece(.50, .50, 1.1); rest(); D.head(V(.75, 0, .10), D.look((1, 0, -.04)), 1.0, jaw=jaw, ant=.95, mane=1.15, gaze=.2)
PARTS = dict(HA=(lambda: head(5), (.35, 0, .35), 5.2), HB=(lambda: head(16), (.35, 0, .35), 5.2), BA=(lambda: piece(.50, .50), (0, 0, .1), 3.2), LA=(lambda: piece(.52, .52, 2.1, 1), (0, 0, -.1), 3.4), TA=(lambda: piece(.34, .12, 2.1, 0, True), (-.55, 0, 0), 4.2))
GROUPS = [('GLDH', (('HA', 'A'), ('HB', 'B')), 48), ('GLDB', (('BA', 'A'), ('LA', 'B')), 30), ('GLDT', (('TA', 'A'),), 30)]; K = 19.2
if sys.argv[1] == 'render':
    OUT, ONLY = sys.argv[2], sys.argv[3:]; os.makedirs(OUT, exist_ok=True)
    for k, (make, to, wide) in PARTS.items():
        if ONLY and k not in ONLY: continue
        reset(); D.mats(); make(); lamps = []
        for i, a in enumerate((0, 45, 90, 135, 180)):
            for o in lamps: bpy.data.objects.remove(o, do_unlink=True)
            n0 = set(o.name for o in bpy.data.objects); r = math.radians(a); d = V(math.cos(r), math.sin(r), .08); sd = V(-math.sin(r), math.cos(r), 0); t = V(*to)
            lamp(t+d*9-sd*7+V(0, 0, 9), t, 3000, 3, (1, .96, .88)); lamp(t-d*6+sd*7+V(0, 0, 6), t, 2200, 3, (1, .80, .50)); lamp(t+d*4+sd*3-V(0, 0, 6), t, 500, 3, (1, .7, .35))
            lamps = [o for o in bpy.data.objects if o.name not in n0]; n1 = set(o.name for o in bpy.data.objects); shoot(f'{OUT}/{k}{i+1}.png', t+d*30, t, wide, 400, 400, 14, ambient=.45, tint=(.80, .72, .60)); lamps += [o for o in bpy.data.objects if o.name not in n1]
        print(k, flush=True)
else:
    import struct, zlib; from PIL import Image; R, SP = sys.argv[2:4]
    for name, parts, colors in GROUPS:
        for p, f in parts:
            to, wide = PARTS[p][1:]; w = round(wide*K); im = [Image.open(f'{R}/{p}{i+1}.png').convert('RGBA') for i in range(5)]; W, H = im[0].size; o = Image.new('RGBA', (W, H*5)); [o.paste(q, (0, j*H)) for j, q in enumerate(im)]; o.save('/tmp/strip.png'); a = pixels('/tmp/strip.png', w, colors, .85, 1.05); h = a.shape[0]//5
            for i in range(5):
                q = a[i*h:(i+1)*h].copy(); q[q[..., 3] == 0] = 0; ys, xs = np.nonzero(q[..., 3]); x0, y0 = xs.min(), ys.min(); r = math.radians(i*45); sd = V(-math.sin(r), math.cos(r), 0); ox = w/2-(V(*to)@sd)*w/wide-x0; oy = h/2+to[2]*w/wide-y0; q = q[y0:ys.max()+1, x0:xs.max()+1]
                fn = f'{SP}/{name}{f}{i+1}'+(f'{f}{9-i}' if 0 < i < 4 else '')+'.png'; Image.fromarray(q, 'RGBA').quantize(255, method=Image.FASTOCTREE).save(fn, optimize=True); b = open(fn, 'rb').read(); c = b'grAb'+struct.pack('>ii', round(ox), round(oy)); open(fn, 'wb').write(b[:33]+struct.pack('>I', 8)+c+struct.pack('>I', zlib.crc32(c))+b[33:])
