"""Doom Zoom: the sword's left button, as it would be in the game: pictures from sculpt/swing.py, one of Doom's imps, Doom's sounds. film.py pictures out.mp4"""
import sys, math, wave, struct, subprocess, numpy as np; sys.path[:0] = ['/home/claude/uz/gore', '/tmp/sw']; A = sys.argv; sys.argv = ['x']
import gore, wad; from gore import body, across, down, turn, RED; from PIL import Image, ImageDraw, ImageFont; from scipy.ndimage import gaussian_filter as G
PIC, OUT = A[1:3]; W, H, T = 1280, 720, 35; rng = np.random.default_rng(5); PAL = np.load('/tmp/sw/pal.npy').astype(float); LUM = np.array([.3, .59, .11])
room = Image.open('/tmp/hr/room.png').convert('RGB').resize((W, H)); hud = Image.open('/tmp/hr/n2.png').convert('RGB'); hudm = Image.open('/tmp/sg/hudm.png')
def sprite(f):          # Doom's pixels and Doom's colors (as in eyeshot.py)
    a = np.asarray(Image.open(f).convert('RGBA'), float)/255; a[..., :3] *= a[..., 3:]; q = np.stack([np.asarray(Image.fromarray(a[..., c].astype(np.float32)).resize((427, 200), Image.BOX)) for c in range(4)], -1); al = q[..., 3]; c = q[..., :3]/np.maximum(al, .02)[..., None]
    bl = np.stack([G(c[..., n]*al, .9)/np.maximum(G(al, .9), .02) for n in range(3)], -1); c = np.clip((np.clip(c+(c-bl)*1.15, 0, 1)-.035)*1.13, 0, 1)**1.05; m = al > .5; e = m & ~(np.roll(m, 1, 0) & np.roll(m, -1, 0) & np.roll(m, 1, 1) & np.roll(m, -1, 1)); e[0] = e[-1] = False; c[e] *= .5
    yy, xx = np.nonzero(m); bay = np.array([[0, 2], [3, 1]])/4-.375; x = np.clip(c[m]+bay[yy % 2, xx % 2][:, None]*.028, 0, 1)*255; d = (((x[:, None]-PAL[None])*np.sqrt(LUM))**2).sum(-1)+1.2*((x*LUM).sum(1)[:, None]-(PAL*LUM).sum(1)[None])**2; o = np.zeros((200, 427, 4), np.uint8); o[m] = np.c_[PAL[d.argmin(1)], np.full(m.sum(), 255)]; return Image.fromarray(o).resize((W, H), Image.NEAREST)
GUN = {}
def gun(n):
    if n == 'none': return Image.new('RGBA', (W, H))
    GUN[n] = GUN.get(n) or sprite(f'{PIC}/{n}.png'); return GUN[n]
# --- him
S = {k: body('TROO'+k+'1') for k in 'ABCDH'}; a, l, foot = S['A']; WA = foot-35; xs_ = np.nonzero(a[foot-24, :, 3])[0]; run_ = max(np.split(xs_, np.nonzero(np.diff(xs_) > 1)[0]+1), key=len); U, D, ARMS = gore.chest(a, WA, (run_[0]-1, run_[-1]+1)); L_, R_, top, bot = down(a, l)
CUT = a.copy()
for y_ in range(top, bot+1): CUT[y_, l-(y_ % 5 == 0):l+1+(y_ % 3 == 0)] = (*RED[3+y_ % 3], 255)
class Blood:
    def __init__(s): s.p = []
    def burst(s, n, x, y, vx, vy, sx, sy): s.p += [[x, y, vx+rng.normal(0, sx), vy+rng.normal(0, sy), rng.integers(3, 6), RED[rng.integers(1, 6)], rng.uniform(600, 700)] for _ in range(n)]
    def step(s, im):
        d = ImageDraw.Draw(im)
        for q in s.p:
            if q[1] < q[6] or q[3] < 0: q[0] += q[2]; q[1] += q[3]; q[3] += 1.5
            d.rectangle((int(q[0]), int(q[1]), int(q[0]+q[4]), int(q[1]+q[4]*1.2)), fill=tuple(int(v) for v in q[5]))
def draw(im, arr, cx, cy, x, y, k, deg=0, flat=1., light=.95):          # the pixel (cx, cy) of it at (x, y) in the picture
    b = arr.copy(); b = turn(b, deg, (cx, cy)) if deg else b; b[..., :3] = np.clip(b[..., :3]*light, 0, 255); q = Image.fromarray(b).resize((max(1, int(b.shape[1]*k)), max(1, int(b.shape[0]*k*1.2*flat))), Image.NEAREST); im.paste(q, (int(x-cx*k), int(y-cy*k*1.2*flat)), q)
class Imp:
    def __init__(s, d, x=640): s.d, s.x, s.st, s.t, s.px, s.goal = d, x, 'walk', 0, 0., 92.
    def at(s): return 640/s.d, 360+41*768/s.d
    def draw(s, im):
        k, y = s.at(); t = s.t; li = float(np.clip(1.12-s.d/420, .4, .95)); x = s.x+s.px
        if s.st == 'walk':
            f = 'ABCD'[(t//4) % 4] if s.d > s.goal else 'A'; q, c, h = S[f]; draw(im, q, c, h, x, y, k, light=li); s.d = max(s.goal, s.d-4.5)
        elif s.st == 'pain': q, c, h = S['H']; draw(im, q, c, h, x, y, k, light=li); s.d = min(s.d+1.2, 104) if t < 7 else s.d
        elif s.st == 'waist':
            if t < 9: draw(im, D, l, foot, x, y, k, light=li)
            else: u = min(1, (t-9)/9); draw(im, D, l, foot, x, y, k, deg=-20*u, flat=1-.72*u*u, light=li)
            for j, sg in ((0, -1), (1, 1)):          # his arms just drop
                u = min(t, 15); draw(im, ARMS[j], l+sg*16, WA+9, x+sg*(16*k+1.6*u), min(y-(foot-WA-9)*k*1.2-2*u+1.3*u*u, y-10), k, deg=-sg*min(5*u, 78), light=li)
            u = min(t, 19); yy = min(y-(foot-WA)*k*1.2-8*u+1.1*u*u, y-16); land = t >= 19; draw(im, U, l, WA-6, x+8*u, yy, k, deg=-min(5.2*u, 98), flat=.7 if land else 1, light=li)
        elif s.st == 'split':
            if t < 3:          # the line that it left, first
                draw(im, CUT, l, foot, x, y, k, light=li)
            else:
                u = t-2; g = min(84., 4+1.0*u+.42*u*u); sx = 5.2*k+min(3.0*u, 40); fl = 1-.35*(g/84)**2
                for h, sg in ((L_, 1), (R_, -1)): draw(im, h, l, foot, x-sg*sx, y, k, deg=sg*g, flat=fl, light=li)
        s.t += 1
# --- what happens, tic by tic
ev, snd = [], []          # (picture, tics, what else)
imps = [Imp(300)]; blood = Blood(); frames = []; view = dict(x=0., y=0., r=0., tx=0., ty=0., tr=0.)
def to(x=0., y=0., r=0.): view.update(tx=x, ty=y, tr=r)
F = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 30); label = ''
def tic(p, n=1, stop=False, shake=0., bob=(0, 0), ease=.45):
    for i in range(n):
        for c in 'xyr': view[c] += (view['t'+c]-view[c])*ease
        if stop: im = tic.last.copy()
        else:
            im = room.copy()
            for q in sorted(imps, key=lambda q: -q.d): q.draw(im)
            blood.step(im); tic.last = im.copy()
        dx, dy = view['x']+rng.normal(0, 1)*shake, view['y']+rng.normal(0, 1)*shake; z = 1.07; r = math.radians(view['r']); c, s = math.cos(r)/z, math.sin(r)/z; im = im.transform((W, H), Image.AFFINE, (c, s, 640-c*(640+dx)-s*(360+dy), -s, c, 360+s*(640+dx)-c*(360+dy)), Image.BILINEAR)
        g = gun(p); im.paste(g, (int(bob[0]*(i % 2*2-1)), int(bob[1]*(i % 2))), g); im.paste(hud, (0, 0), hudm); d = ImageDraw.Draw(im); w = d.textlength(label, font=F); d.text((640-w/2, 40), label, (255, 214, 120), font=F, stroke_width=3, stroke_fill=(0, 0, 0)); frames.append((im, p))
def say(n, v=1., rate=1.): snd.append((len(frames), n, v, rate))
def slash(way, hit=None, first=False):          # quick through, out of sight, and the time goes into getting it back: caught, rolled over, set going the other way
    sg = 1 if way == 'L' else -1; to(10*sg, 0, -.5*sg)
    for p, n in ([('L1', 2), ('L2', 2)] if first else [('BX', 3), ('L2', 3)] if way == 'L' else [('T0', 2), ('T1', 3), ('T2', 2), ('R2', 2)]): tic(p, n, ease=.3)
    say('cut1' if way == 'L' else 'cut2', .8, .95 if way == 'L' else 1.); to(-38*sg, 4, 1.8*sg)
    for p in (('L3', 'L4', 'L5', 'L6') if way == 'L' else ('R3', 'R4', 'R5', 'R6')):
        if hit and p in ('L4', 'R5'): hit(); tic(p, 1, ease=.6); tic(p, 2, stop=True, shake=3)
        else: tic(p, 1, ease=.6)
    to(-14*sg, 0, .5*sg)
    if way == 'L': tic('LX', 1, ease=.3)
    tic('none', 2, ease=.3); to()
def hurt():
    q = imps[0]; q.st, q.t = 'pain', 0; q.px = -14; say('DSCLAW', .9, .9); say('DSPOPAIN', .6); k, y = q.at(); blood.burst(26, q.x, y-36*k*1.2, -7, -6, 5, 4)
def cut():
    q = imps[0]; q.st, q.t = 'waist', 0; say('DSCLAW', .9, .8); say('DSSLOP', .9); say('DSBGDTH1', .6); k, y = q.at(); blood.burst(70, q.x, y-36*k*1.2, 6, -8, 7, 5)
def cleave():
    q = imps[-1]; q.st, q.t = 'split', 0; say('DSCLAW', 1., .65); say('DSSLOP', 1., .9); say('DSBGDTH1', .6, .92); k, y = q.at()
    for i in range(6): blood.burst(20, q.x, y-(12+7*i)*k*1.2, 0, -6, 7, 5)
label = ''; tic('rest', 46); label = 'Tapping left click'; slash('L', hurt, True); slash('R', cut); slash('L'); slash('R'); tic('BX', 3); tic('L1', 3); label = ''; imps.append(Imp(330)); tic('rest', 44)
label = 'Holding left click'; to(0, 6); tic('O1', 4); tic('O2', 13); say('swordup', .35, 1.1); to(0, 15); tic('O4', 17, bob=(2, 2)); label = 'Letting go'; say('cut3', 1., .68); tic('O3', 2); to(0, -34); tic('S1', 1, ease=.7); tic('S2', 1, ease=.7); cleave(); tic('S2', 1); tic('S2', 5, stop=True, shake=5); tic('S3', 1, ease=.7); say('thud.wav', .7, .8); tic('S4', 1, shake=4); tic('S5', 3, shake=3); to(); tic('S5', 11, ease=.16); tic('U1', 6); label = ''; tic('rest', 40)
# --- its sound
def load(n):
    if n.startswith('DS'): a_, s_ = wad.X[n]; _, r, c = struct.unpack('<HHI', wad.D[a_:a_+8]); x = (np.frombuffer(wad.D[a_+8:a_+8+c], np.uint8).astype(float)-128)/128; return x, r
    f = f'/home/claude/uz/UZDoom/wadsrc/static/sounds/glean/{n if "." in n else n+".ogg"}'; x = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f, '-ac', '1', '-ar', '44100', '-f', 's16le', '-'], capture_output=True).stdout, np.int16)/32768.; return x, 44100
n0 = len(frames); slow = 4; first = 44; last = n0-34; mix = np.zeros(int((n0+(last-first)*slow+35)/T*44100)+44100)
for at, n, v, rate in snd: x, r = load(n); u = np.arange(0, len(x)-1, r/44100*rate); x = np.interp(u, np.arange(len(x)), x)*v*.5; i = int(at/T*44100); mix[i:i+len(x)] += x[:len(mix)-i]
mix = np.tanh(mix*1.3); w = wave.open('/tmp/sf/a.wav', 'wb'); w.setparams((1, 2, 44100, 0, 'NONE', '')); w.writeframes((mix*32000).astype(np.int16).tobytes()); w.close()
p = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(T), '-i', '-', '-i', '/tmp/sf/a.wav', '-shortest', '-c:v', 'libx264', '-crf', '16', '-preset', 'medium', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '160k', '-movflags', '+faststart', OUT], stdin=subprocess.PIPE)
for im, _ in frames: p.stdin.write(im.tobytes())
for im, _ in frames[first:last]:
    im = im.copy(); ImageDraw.Draw(im).text((24, 24), 'Quarter speed', (200, 200, 205), font=F, stroke_width=3, stroke_fill=(0, 0, 0)); b = im.tobytes(); [p.stdin.write(b) for _ in range(slow)]
p.stdin.close(); p.wait(); print(n0, n0/T, 'tics, s')
idx = [i for i in range(44, 150) if frames[i][1] != frames[i-1][1] or i % 3 == 0][:48]; C = 6; o = Image.new('RGB', (C*400, (len(idx)+C-1)//C*225)); [o.paste(frames[i][0].resize((400, 225)), (j % C*400, j//C*225)) for j, i in enumerate(idx)]; o.save('/tmp/mk/a.png')
