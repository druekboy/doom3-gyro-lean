"""Doom Zoom: Draco on the bar, frame by frame. She lies in a ring round your face; she goes along herself, out at the left edge and
back in along the top, as far as your arrows go. usage: hudreel.py outdir [names]"""
import sys, os; sys.path.insert(0, '/home/claude/uz/sculpt'); from hud import *; import hud
OUTD = sys.argv[1] if __name__ == "__main__" else "/tmp/hr"; ONLY = sys.argv[2:]; os.makedirs(OUTD, exist_ok=True); T = 2*np.pi
RING = [(47, 161.5, -4, 4.2), (54.5, 167.5, -4, 4.2), (58.2, 177, -3, 4.15), (58.1, 191, -2, 4.15), (51.5, 205, 0, 4.1), (29, 205, 0, 4.), (22.8, 192, -2, 3.8), (22.6, 178, -3, 3.8), (25, 167.5, -4, 4.3), (35, 161.5, -3, 4.8), (50, 160.5, 4, 5.), (68, 163, -1, 5.), (84, 161, -3, 4.8), (98, 164.5, -3, 4.4), (110, 163.5, -3, 3.8), (117, 172, -3, 3.3), (115, 186, -3, 2.7), (118, 204, -3, 2.)]
AWAY = [(36, 157.5, -9, 4.4), (20, 157, -9, 4.6), (4, 162, -8, 4.8), (-12, 172, -7, 5.), (-26, 182, -7, 5.), (-26, 172, -8, 4.8)]
LONG = [(-8, 169, -9, 4.6), (2, 163, -9, 5.2), (10, 166, -9, 5.8), (19, 161.5, -8, 6.3), (30, 155, -8, 6.5), (42, 153.5, -8, 6.5), (54, 158.5, -8, 6.1), (66, 159.5, -8, 5.7), (76, 155, -8, 5.2), (85, 157, -8, 4.8), (90, 158.5, -8, 4.6)]
TR = spline(RING[::-1]+AWAY+LONG, 16); SL = np.r_[0, np.cumsum(np.linalg.norm(np.diff(TR[:, :2], axis=0), axis=1))]
n1, n2 = (len(RING)-1)*16, (len(RING)+len(AWAY))*16; SA = SL[n1]-2; at_x = lambda x: SL[n2+int(np.argmin(np.abs(TR[n2:, 0]-x)))]
REST = [SA, SA, at_x(34), at_x(52), at_x(71), SL[-1]]; IDX = [0, 0, 8, 10, 12, 14]
def pt(s): return np.array([np.interp(s, SL, TR[:, k]) for k in range(4)])
def lady(h, t, ph=0., amp=.0, jaw=3, shut=True, lift=0., gaze=0., big=1., size=1.8, breathe=0., toon=False, up=0., to=None):
    s = np.linspace(h, t, max(8, int(abs(h-t)/6))); P = np.array([pt(v) for v in s]); on = np.clip((s-SL[n2]+10)/30, 0, 1); near = np.clip((h-s)/26, 0, 1)
    P[:, 1] += np.sin(s*.13-ph)*amp*np.maximum(on, .25)*(.35+.65*near); P[:, 3] *= 1+breathe; hd = np.clip(1-(h-s)/30, 0, 1)**1.5; P[:, 1] -= lift*hd
    if s[-1] > 3: k = np.clip((s-s[-1])/70, 0, 1); P[:, 3] *= .2+.8*k**.6
    p = P[0]; b = pt(h-9); d = V(p[0]-b[0], -.40*abs(p[0]-b[0])-1.2, -(p[1]-b[1])*.55+up*8); d /= np.linalg.norm(d); w = np.clip(1-(h-SA)/28, 0, 1); d = d*(1-w)+V(-1, -.30, -.12+up)*w; d /= np.linalg.norm(d)
    if to is not None: k_ = to; e_ = V(.10, -1, .02); size *= 1+.16*to; lift += 1.8*to; P[:, 1] -= 1.8*to*hd; e_ /= np.linalg.norm(e_); d = d*(1-k_)+e_*k_; d /= np.linalg.norm(d)          # her head comes round to you
    dragon([tuple(q) for q in P], (p[0]+d[0]*5, p[1]-1.5-lift*.0, p[2]-3.5), tuple(d), size, crest=.42+.18*float(np.clip(1-(h-SA)/90, 0, 1)), tuft=s[-1] > 3, jaw=jaw, ant=.8, mane=.8*(1.25 if toon else 1), shut=shut, big=big, gaze=gaze)
    for x, sz in ((31, 1.3), (66, 1.3)):
        if h > at_x(x)+16: paw(x, 158.5, -13, sz, (.55, -1, -.2), (.55, -.6, 0))
RA = [(16, 206, -2, 4.6), (14.5, 190, -3, 4.7), (17, 175, -3, 4.7), (26, 165, -3, 4.8), (41, 161.5, -3, 4.8), (56, 165, -3, 4.3), (63.8, 175, -3, 3.7), (65, 192, -2, 3.4), (65, 206, 0, 3.4)]; RT = [(58, 170, 2, 4.4), (70, 162.5, -3, 4.2), (86, 165., -3, 3.7), (100, 162., -3, 3.1), (112, 164.5, -3, 2.3), (118, 162.5, -3, 1.6)]
RC = [(136, 160, -4, 5.), (118, 164, -4, 5.2), (104, 160.5, -4, 5.4), (88, 164.5, -4, 5.4), (72, 160, -4, 5.2), (56, 163, -4, 4.9), (40, 159.5, -4, 4.5), (25, 163, -4, 4.), (16, 173, -4, 3.4), (18, 186, -5, 2.6), (15, 193, -5, 2.)]
def tail(k=0., ph=0., amp=0., tap=0., breathe=0.):          # k: 0 ring, 1 along the top
    e = lambda v: v*v*(3-2*v); a, b = e(min(1, k*1.7)), e(np.clip(k*1.5-.5, 0, 1)); f = lambda x, y, d, r, w=1.: (R0+x, y, d, r*(1+breathe))
    if a < 1: dragon([f(x, y+58*a+(amp+.5)*math.sin(x*.1-ph)*.4, d, r) for x, y, d, r in RA], None, None, 1, crest=.42, tuft=False, u0=(-1, -.35, 0)); dragon([f(x-50*a*(i/5), y+58*a*(1-.3*i/5)+(1.2+amp)*math.sin(ph-i*1.0)*(i/5), d, r) for i, (x, y, d, r) in enumerate(RT)], None, None, 1, crest=.38, tufts=.7)
    if b > 0:
        Q = []
        for i, (x, y, d, r) in enumerate(RC): w = i/10; Q.append(f(x+150*(1-b)*(.3+.7*w), y-34*math.sin(np.pi*min(1, b))*w*(1-b*.3)+math.sin(x*.11+ph)*amp*(1 if i < 8 else .4)-(tap*(8 if i == 10 else 3 if i == 9 else 0)), d-(tap*2 if i > 8 else 0), r))
        Q[-1] = (Q[-1][0]+tap*9, *Q[-1][1:]); dragon(Q, None, None, 1, crest=.46, tufts=.7); 
        if b >= 1: paw(R0+52, 162, -8, 1.25, (-.4, -1, -.2), (.5, -.6, 0))
F = {}
if __name__ != "__main__": ONLY = ["-"]
def go(i): u = i/14.; return SA+(REST[5]-SA)*u, (REST[5]-190)*min(1, u*1.02)
for i in range(1, 15): F[f'LM{i:02d}'] = lambda i=i: lady(*go(i), amp=.55*(i not in (14,)), ph=i*1.1, shut=False, jaw=4)
for i in range(3): F[f'LA{i}'] = lambda i=i: lady(SA, 0, breathe=.03*math.sin(T*i/3), lift=.25*math.sin(T*i/3)); F[f'RA{i}'] = lambda i=i: tail(0, T*i/3, -.75, 0, .025*math.sin(T*i/3))
for i in range(4): F[f'LB{i}'] = lambda i=i: lady(SA, 0, shut=False, lift=1.6+.25*math.sin(T*i/4), amp=.15, ph=T*i/4, gaze=.35, up=.10)
for i in range(2): F[f'LD{i}'] = lambda i=i: lady(SA, 0, shut=False, lift=(1.05, .55)[i], amp=.08, gaze=(.2, .05)[i], up=(.06, .02)[i])          # her head goes down
for a in (3, 5):
    for i in range(4): F[f'L{a}{i}'] = lambda a=a, i=i: lady(*go(IDX[a]), amp=(.38, .62)[a > 3], ph=T*i/4, shut=False, lift=1+(.18, .3)[a > 3]*math.sin(T*i/4), up=.05)
calm = lambda i, to, shut=False: lady(*go(14), amp=.7, ph=T*i/6, shut=shut, jaw=3, lift=2.0+.45*math.sin(T*i/6), up=.04, gaze=.2, to=to)
for i in range(6): F[f'LE{i}'] = lambda i=i: calm(i, 1.); F[f'RE{i}'] = lambda i=i: tail(1, T*i/6, .7)
F['LE6'] = lambda: calm(0, 1., True)
for i in range(4): F[f'LT{i}'] = lambda i=i: calm(i, (.0, .36, .68, .90)[i])
for i in range(1, 8): F[f'RM{i}'] = lambda i=i: tail(i/8.)
for i in range(4): F[f'RC{i}'] = lambda i=i: tail(1, T*i/4, .45)
for i in range(3): F[f'RT{i}'] = lambda i=i: tail(1, T*i/4, .45, (.5, 1., .3)[i])
for i in range(8): F[f'XL{i}'] = lambda i=i: lady(*go(14), amp=1.35, ph=T*i/8, shut=False, jaw=22+6*math.sin(T*i/8), lift=2.2+.8*math.sin(T*i/8+.6), up=.06, big=1.7, size=2.0, toon=True); F[f'XR{i}'] = lambda i=i: tail(1, T*i/8, 1.3)
hid = SL[n2]-12
for i in range(1, 9): F[f'NX{i}'] = lambda i=i: lady(min(hid, SA+14*i+10), (SA+62)*(i/8.)**1.15, amp=.8, ph=i, shut=False, jaw=4)
for i in range(1, 6): F[f'NN{i}'] = lambda i=i: lady(at_x((4, 28, 48, 66, 80)[i-1]), hid-24, amp=1.2, ph=9+i*1.1, shut=False, jaw=6)
for k, f in F.items():
    if ONLY and not any(k.startswith(o) for o in ONLY) or os.path.exists(f'{OUTD}/{k}.png') and os.path.exists(f'{OUTD}/{k}_id.png') and not (os.environ.get('IDS') or os.environ.get('GOLD')): continue
    toon = k[0] == 'X'; side = 'R' if 'R' in k[:2] else 'L'; reset(); D.mats(); D.rng = np.random.default_rng(4)
    if not toon and not os.environ.get('GOLD'):
        for q, (sc, bp) in dict(head=(15, .030), scale=(0, 0)).items(): D.MATS[q] = skin(q, .85, scale=sc, bump=bp, spec=.12, noise=9)
    if side == 'L': wall(0, ((-1, 4), (14, 22), (57, 66), (83, 89), (106, 111.5)), 164.5, -1, 111.5, ((3, 15, 180.3), (3, 15, 190.3)))
    else: wall(R0, ((16.5, 21), (62, 69), (126, 132)), 164.5, 16.5, 132)
    if toon:
        for o in bpy.data.objects:
            if o.type == 'MESH': a = o.data.attributes['col']; a.data.foreach_set('color', np.tile(np.array((.10, .03, .22, 1), np.float32), len(a.data)))
    f()
    if os.environ.get('IDS'):          # only what is what, before it is stone
        classes(); c = V((65 if side == 'L' else R0+65)*U*AX, 0, (200-164)*U); shoot(f'{OUTD}/{k}_id.png', c+V(0, -40, 3.), c, 130*U*AX, 650, 432, 5, ambient=.22); print('did', k, flush=True); continue
    if os.environ.get('GOLD'):         # she is out of it. Only what she lies on is stone
        for o in bpy.data.objects:
            if o.type == 'MESH' and o.name.startswith('box'): a = o.data.attributes['col']; a.data.foreach_set('color', np.tile(np.array((.33, .33, .33, 1), np.float32), len(a.data)))
        w = 130*U*AX; c = V((65 if side == 'L' else R0+65)*U*AX, 0, (200-164)*U); cc = V((R0+130)*U*AX/2, 0, (200-164)*U); lamp(cc+V(-10, -16, 18), cc, 9000, 6, (1, .98, .93)); lamp(cc+V(12, -8, 14), cc, 2600, 5, (.85, .9, 1)); shoot(f'{OUTD}/G{k}.png', c+V(0, -40, 3.), c, w, 650, 432, 14, ambient=.22, tint=(.7, .75, .75)); print('did', k, flush=True); continue
    if not toon: stonework()
    w = 130*U*AX; c = V((65 if side == 'L' else R0+65)*U*AX, 0, (200-164)*U); cc = V((R0+130)*U*AX/2, 0, (200-164)*U); lamp(cc+V(-10, -16, 18), cc, 9000, 6, (1, .98, .93)); lamp(cc+V(12, -8, 14), cc, 2600, 5, (.85, .9, 1))
    shoot(f'{OUTD}/{k}.png', c+V(0, -40, 3.), c, w, 650, 432, 14, ambient=.22, tint=(.7, .75, .75))
    if k[1] not in 'A' or toon: classes(); bpy.context.scene.cycles.use_denoising = False; bpy.context.scene.cycles.samples = 5; bpy.context.scene.render.filepath = f'{OUTD}/{k}_id.png'; bpy.ops.render.render(write_still=True)
    print('did', k, flush=True)
