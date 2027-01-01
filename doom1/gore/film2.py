"""Doom Zoom: the cut that takes you up, and the one that brings you down: pictures from sculpt/swing.py, one of Doom's imps, Doom's sounds. film2.py pictures out.mp4"""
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
# --- a yard under the sky, seen from every height (taken in the game), and who is in it
import json
EYES = json.load(open('/tmp/yard/eyes.json')); SEEN = {}
def yard(e):
    p = min(EYES, key=lambda q: abs(q[0]-e)); SEEN[p[1]] = SEEN.get(p[1]) or Image.open(p[1]).convert('RGB').resize((W, H)); return SEEN[p[1]]
XD = [body(f'TROO{c}0') for c in 'NOPQRSTU']
class Him:
    def __init__(s, side, d): s.side, s.d, s.z, s.st, s.t, s.deg, s.vz, s.vd = side, d, 0., 'walk', rng.integers(0, 9), 0., 0., 0.
    def draw(s, im, eye):
        k = 640/s.d; x, y = 640+s.side*k, 360+(eye-s.z)*768/s.d; li = .98
        if s.st == 'walk': q, c, h = S['ABCD'[(s.t//4) % 4]]; s.d = max(s.goal, s.d-3.2)
        elif s.st == 'up': q, c, h = S['H']
        elif s.st == 'burst': q, c, h = XD[min(len(XD)-1, max(0, (s.t-1)//4))]
        elif s.st == 'back': q, c, h = S['H']; s.d += s.vd; s.vd *= .9; s.z = max(0, s.z+s.vz); s.vz -= 1; s.st = 'walk' if s.t > 26 else 'back'; s.goal = s.d-30
        draw(im, q, c, h-(28 if s.deg else 0), x, y-(28*k*1.2 if s.deg else 0), k, deg=s.deg, light=li); s.t += 1
view = dict(x=0., y=0., r=0., tx=0., ty=0., tr=0.); frames, snd = [], []; blood = Blood(); dirt = Blood(); men = [Him(0, 260)]; men[0].goal = 92.; eye = 41.; label = ''
F = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 30)
def to(x=0., y=0., r=0.): view.update(tx=x, ty=y, tr=r)
def tic(p, n=1, stop=False, shake=0., bob=(0, 0), ease=.45, move=None):
    global eye
    for i in range(n):
        for c in 'xyr': view[c] += (view['t'+c]-view[c])*ease
        if stop: im = tic.last.copy()
        else:
            if move: move()
            im = yard(eye).copy()
            for q in sorted(men, key=lambda q: -q.d): q.draw(im, eye)
            dirt.step(im); blood.step(im); tic.last = im.copy()
        dx, dy = view['x']+rng.normal(0, 1)*shake, view['y']+rng.normal(0, 1)*shake; z = 1.15; dy = max(-44, min(44, dy)); r = math.radians(view['r']); c, s = math.cos(r)/z, math.sin(r)/z; im = im.transform((W, H), Image.AFFINE, (c, s, 640-c*(640+dx)-s*(360+dy), -s, c, 360+s*(640+dx)-c*(360+dy)), Image.BILINEAR)
        g = gun(p); im.paste(g, (int(bob[0]*(i % 2*2-1)), int(bob[1]*(i % 2))), g); im.paste(hud, (0, 0), hudm); d = ImageDraw.Draw(im); w = d.textlength(label, font=F); d.text((640-w/2, 40), label, (255, 214, 120), font=F, stroke_width=3, stroke_fill=(0, 0, 0)); frames.append((im, p))
def say(n, v=1., rate=1.): snd.append((len(frames), n, v, rate))
me = dict(z=0., v=0.); STAND = 41.
def down_():          # he goes low
    global eye; eye = max(21., eye-4)
def air():
    global eye; me['z'] += me['v']; me['v'] -= 1; eye = me['z']+min(STAND, 21+6*air.t); air.t += 1; h = men[0]; h.z = me['z']+14-10*min(1, air.t/12); h.deg = min(70, h.deg+6); h.d += (84-h.d)*.2
air.t = 0
def fall():
    global eye; me['z'] = max(0., me['z']-21); eye = me['z']+36; h = men[0]; h.z = max(0., me['z']-12); h.d += (70-h.d)*.5; h.deg += (88-h.deg)*.5
label = ''; tic('rest', 40); label = 'Crouch and hold left click'; men += [Him(-150, 420), Him(170, 470)]; men[1].goal, men[2].goal = 150., 165.; to(0, 4); tic('V0', 20, move=down_, bob=(1, 1))
label = 'Letting go'; to(0, 26); say('cut3', 1., .85); tic('V1', 1, ease=.6); h = men[0]; h.st = 'up'; h.t = 0; h.deg = 8; say('DSCLAW', 1., .8); say('DSPOPAIN', .7); blood.burst(46, 640, 420, 0, -13, 5, 6); tic('V2', 1); tic('V2', 3, stop=True, shake=4)
me['v'] = 14.; say('cut2', .6, .7)
for p, n in (('V3', 1), ('V4', 1), ('V5', 2), ('V6', 3)): tic(p, n, move=air, ease=.5)
to(0, 0); tic('none', 2, move=air); label = 'Crouch + left click in the air'; tic('D0', 3, move=air); tic('D1', 2, move=air)
say('cut3', 1., .62); say('DSCLAW', .8, .7); blood.burst(36, 640, 470, 0, -6, 6, 5); to(0, -20); tic('D1', 2, stop=True, shake=3)
while me['z'] > 0: tic('D1', 1, move=fall, shake=2)
eye = 24.; h.st = 'burst'; h.t = 0; h.deg = 0; h.z = 0; h.d = 74.; say('DSBAREXP', .8, .8); say('DSSLOP', 1.); say('thud.wav', 1., .7)
for q, sg in ((men[1], -1), (men[2], 1)): q.st, q.t, q.vz, q.vd = 'back', 0, 9., 15.; q.side *= 1.15
say('DSPOPAIN', .6, .9); blood.burst(120, 640, 640, 0, -16, 13, 7); EARTH = [gore.pal[i] for i in (72, 74, 76, 78, 144, 148)]
for i in range(170): a_ = rng.uniform(0, math.pi); dirt.p.append([640+math.cos(a_)*60, 690, math.cos(a_)*rng.uniform(10, 38), -rng.uniform(4, 24), rng.integers(4, 11), EARTH[rng.integers(0, 6)], rng.uniform(690, 740)])
to(0, -40); tic('D2', 1, ease=.9); tic('D2', 4, stop=True, shake=11); to(0, -16)
def rise():
    global eye; eye = min(41., eye+1.2)
tic('D3', 4, shake=8); tic('D3', 9, shake=2, move=rise); to(); tic('U1', 6, move=rise); label = ''; tic('rest', 36, move=rise)
# --- its sound
def load(n):
    if n.startswith('DS'): a_, s_ = wad.X[n]; _, r, c = struct.unpack('<HHI', wad.D[a_:a_+8]); x = (np.frombuffer(wad.D[a_+8:a_+8+c], np.uint8).astype(float)-128)/128; return x, r
    f = f'/home/claude/uz/UZDoom/wadsrc/static/sounds/glean/{n if "." in n else n+".ogg"}'; x = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f, '-ac', '1', '-ar', '44100', '-f', 's16le', '-'], capture_output=True).stdout, np.int16)/32768.; return x, 44100
n0 = len(frames); slow = 4; first = 38; last = n0-26; mix = np.zeros(int((n0+(last-first)*slow+35)/T*44100)+44100)
for at, n, v, rate in snd: x, r = load(n); u = np.arange(0, len(x)-1, r/44100*rate); x = np.interp(u, np.arange(len(x)), x)*v*.5; i = int(at/T*44100); mix[i:i+len(x)] += x[:len(mix)-i]
mix = np.tanh(mix*1.3); w = wave.open('/tmp/sf/b.wav', 'wb'); w.setparams((1, 2, 44100, 0, 'NONE', '')); w.writeframes((mix*32000).astype(np.int16).tobytes()); w.close()
p = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(T), '-i', '-', '-i', '/tmp/sf/b.wav', '-shortest', '-c:v', 'libx264', '-crf', '16', '-preset', 'medium', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '160k', '-movflags', '+faststart', OUT], stdin=subprocess.PIPE)
for im, _ in frames: p.stdin.write(im.tobytes())
for im, _ in frames[first:last]:
    im = im.copy(); ImageDraw.Draw(im).text((24, 24), 'Quarter speed', (200, 200, 205), font=F, stroke_width=3, stroke_fill=(0, 0, 0)); b = im.tobytes(); [p.stdin.write(b) for _ in range(slow)]
p.stdin.close(); p.wait(); print(n0, n0/T, 'tics, s')
idx = [i for i in range(38, n0-20) if frames[i][1] != frames[i-1][1] or i % 2 == 0][:48]; C = 6; o = Image.new('RGB', (C*400, (len(idx)+C-1)//C*225)); [o.paste(frames[i][0].resize((400, 225)), (j % C*400, j//C*225)) for j, i in enumerate(idx)]; o.save('/tmp/mk/a.png')
