"""Doom Zoom: the stab: him on the end of it, and the wall behind him: pictures from sculpt/swing.py, one of Doom's imps, Doom's sounds. film4.py pictures out.mp4"""
import sys, math, wave, struct, subprocess, numpy as np; sys.path[:0] = ['/home/claude/uz/gore', '/tmp/sw']; A = sys.argv; sys.argv = ['x']
import gore, wad; from gore import body, across, down, turn, RED; from PIL import Image, ImageDraw, ImageFont; from scipy.ndimage import gaussian_filter as G
PIC, OUT = A[1:3]; W, H, T = 1280, 720, 35; rng = np.random.default_rng(5); PAL = np.load('/tmp/sw/pal.npy').astype(float); LUM = np.array([.3, .59, .11])
room = Image.open('/tmp/hr/room.png').convert('RGB').resize((W, H)); hud = Image.open('/tmp/hr/n2.png').convert('RGB'); hudm = Image.open('/tmp/sg/hudm.png')
def sprite(f):          # Doom's pixels and Doom's colors (as in eyeshot.py)
    a = np.asarray(Image.open(f).convert('RGBA'), float)/255; a[..., :3] *= a[..., 3:]; q = np.stack([np.asarray(Image.fromarray(a[..., c].astype(np.float32)).resize((427, 200), Image.BOX)) for c in range(4)], -1); al = q[..., 3]; c = q[..., :3]/np.maximum(al, .02)[..., None]
    bl = np.stack([G(c[..., n]*al, .9)/np.maximum(G(al, .9), .02) for n in range(3)], -1); c = np.clip((np.clip(c+(c-bl)*1.15, 0, 1)-.035)*1.13, 0, 1)**1.05; m = al > .5;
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
EYES = json.load(open('/tmp/lane/far.json')); SEEN = {}
def yard(e):
    p = min(EYES, key=lambda q: abs(q[0]-e)); SEEN[p[1]] = SEEN.get(p[1]) or Image.open(p[1]).convert('RGB').resize((W, H)); return SEEN[p[1]]
XD = [body(f'TROO{c}0') for c in 'NOPQRSTU']
DEAD = [body(f'TROO{c}0') for c in 'IJKLM']
class Him:
    def __init__(s, side, d): s.side, s.d, s.z, s.st, s.t, s.deg, s.vz, s.vd = side, d, 0., 'walk', rng.integers(0, 9), 0., 0., 0.
    def draw(s, im, eye):
        k = 640/s.d; x, y = 640+s.side*k, 360+(eye-s.z)*768/s.d; li = .98
        if s.st == 'walk': q, c, h = S['ABCD'[(s.t//4) % 4]]; s.w += 1.2
        elif s.st == 'up': q, c, h = S['H']
        elif s.st == 'slide': q, c, h = DEAD[min(4, s.t//5)]
        elif s.st == 'burst': q, c, h = XD[min(len(XD)-1, max(0, (s.t-1)//4))]
        elif s.st == 'back': q, c, h = S['H']; s.d += s.vd; s.vd *= .9; s.z = max(0, s.z+s.vz); s.vz -= 1; s.st = 'walk' if s.t > 26 else 'back'; s.goal = s.d-30
        draw(im, q, c, h-(28 if s.deg else 0), x, y-(28*k*1.2 if s.deg else 0), k, deg=s.deg, light=li); s.t += 1
view = dict(x=0., y=0., r=0., tx=0., ty=0., tr=0.); frames, snd = [], []; blood = Blood(); dirt = Blood(); men = [Him(0, 250)]; men[0].w = 262.; eye = 41.; far = 505.; label = ''
F = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 30)
def to(x=0., y=0., r=0.): view.update(tx=x, ty=y, tr=r)
def tic(p, n=1, stop=False, shake=0., bob=(0, 0), ease=.45, move=None):
    global eye
    for i in range(n):
        if not stop: men[0].d = far-men[0].w
        for c in 'xyr': view[c] += (view['t'+c]-view[c])*ease
        if stop: im = tic.last.copy()
        else:
            if move: move()
            im = yard(far).copy(); streak(im)
            for q in sorted(men, key=lambda q: -q.d): q.draw(im, eye)
            dirt.step(im); blood.step(im); tic.last = im.copy()
        dx, dy = view['x']+rng.normal(0, 1)*shake, view['y']+rng.normal(0, 1)*shake; z = 1.15; dy = max(-44, min(44, dy)); r = math.radians(view['r']); c, s = math.cos(r)/z, math.sin(r)/z; im = im.transform((W, H), Image.AFFINE, (c, s, 640-c*(640+dx)-s*(360+dy), -s, c, 360+s*(640+dx)-c*(360+dy)), Image.BILINEAR)
        g = gun(p)
        if inside and p[0] == 'Y': g = g.copy(); g.paste((0, 0, 0, 0), (0, 0, W, 446)); dd = ImageDraw.Draw(g); [dd.rectangle((x_, 440+int(3.6*v_), x_+6, 452+int(3.6*v_)+int(w_)), fill=tuple(int(c_) for c_ in RED[int(r_)])+(255,)) for x_, v_, w_, r_ in WOUND]
        im.paste(g, (int(bob[0]*(i % 2*2-1)), int(bob[1]*(i % 2))), g); im.paste(hud, (0, 0), hudm); d = ImageDraw.Draw(im); w = d.textlength(label, font=F); d.text((640-w/2, 40), label, (255, 214, 120), font=F, stroke_width=3, stroke_fill=(0, 0, 0)); frames.append((im, p))
def say(n, v=1., rate=1.): snd.append((len(frames), n, v, rate))
inside = False; WOUND = [(int(v), rng.integers(-3, 3), rng.integers(4, 30), rng.integers(2, 7)) for v in np.arange(578, 646, 3)]
RUN = [(round(rng.normal(0, 4.2)), rng.uniform(.15, 1.)**1.3, rng.integers(4, 8), rng.uniform(0, 7)) for _ in range(20)]; SPOT = [(round(rng.normal(0, 11)), round(rng.normal(36, 8)), rng.integers(3, 8)) for _ in range(75)]; low = [None]
def streak(im):          # what he leaves on the wall on his way down: where he hit it, and runs of it below
    if low[0] is None: return
    k = 640/far; d = ImageDraw.Draw(im); X0 = -3
    def dot(x_, z0, z1, r_): d.rectangle((640+(X0+x_)*k, 360+(41-z1)*768/far, 640+(X0+x_+1)*k-1, 360+(41-z0)*768/far-1), fill=tuple(int(c_) for c_ in RED[int(r_)]))
    for x_, z_, r_ in SPOT: dot(x_, z_, z_+1, r_)
    for x_, much, r_, up_ in RUN:
        top_ = 40-up_-abs(x_)*.7; end = top_-max(0, top_-low[0])*much; z_ = top_
        while z_ > end:
            if (int(z_)*7+x_*3) % 5: dot(x_, z_-1, z_, min(7, r_+(int(z_)+x_) % 2))
            z_ -= 1
def go(v):
    def f():
        global far; far -= v
    return f
h = men[0]; label = ''; tic('rest', 30); label = 'Holding right click'; to(0, 5); tic('Q1', 3); tic('Q2', 9); to(0, 10); tic('Q3', 16, bob=(1, 1))
label = 'Letting go'; say('cut2', 1., .8); to(0, -10); tic('Y1', 1, move=go(22), ease=.7)
while far-h.w > 100: tic('Y2', 1, move=go(min(40, far-h.w-66)), shake=1)
h.w = far-66; h.st, h.t = 'up', 0; h.side = -14.; inside = True; say('DSCLAW', 1., .75); say('DSPOPAIN', .8); blood.burst(50, 612, 440, 0, -5, 9, 5); tic('Y2', 1, shake=3); tic('Y2', 3, stop=True, shake=5)
def carry():
    global far; v = min(44, h.w-15); far -= v; h.w -= v; blood.burst(7, 612, 440, 0, -3, 12, 4)
while h.w > 16: tic('Y2', 1, move=carry, shake=3)
say('thud.wav', 1., .75); say('DSBAREXP', .55, 1.); say('DSSLOP', 1.); say('DSBGDTH1', .8); low[0] = 30.; blood.burst(110, 612, 430, 0, -7, 15, 8); to(0, -34); tic('Y3', 1, ease=.9); tic('Y3', 5, stop=True, shake=11); to(0, -6); tic('Y3', 9, shake=1)
inside = False; say('DSCLAW', .6, 1.1); say('DSSLOP', .7, 1.2); blood.burst(34, 612, 440, 0, -3, 5, 4); h.st, h.t = 'slide', 0; h.side = -3.; to(0, 4)
def back():
    global far; far += 7; low[0] = max(4., low[0]-2.2)
tic('Y1', 2, move=back); tic('Q3', 2, move=back); tic('Q1', 3, move=back); to(); label = ''
def still(): low[0] = max(3., low[0]-1.6)
tic('rest', 40, move=still)
# --- its sound
def load(n):
    if n.startswith('DS'): a_, s_ = wad.X[n]; _, r, c = struct.unpack('<HHI', wad.D[a_:a_+8]); x = (np.frombuffer(wad.D[a_+8:a_+8+c], np.uint8).astype(float)-128)/128; return x, r
    f = f'/home/claude/uz/UZDoom/wadsrc/static/sounds/glean/{n if "." in n else n+".ogg"}'; x = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f, '-ac', '1', '-ar', '44100', '-f', 's16le', '-'], capture_output=True).stdout, np.int16)/32768.; return x, 44100
n0 = len(frames); slow = 4; first = 26; last = n0-26; mix = np.zeros(int((n0+(last-first)*slow+35)/T*44100)+44100)
for at, n, v, rate in snd: x, r = load(n); u = np.arange(0, len(x)-1, r/44100*rate); x = np.interp(u, np.arange(len(x)), x)*v*.5; i = int(at/T*44100); mix[i:i+len(x)] += x[:len(mix)-i]
mix = np.tanh(mix*1.3); w = wave.open('/tmp/sf/d.wav', 'wb'); w.setparams((1, 2, 44100, 0, 'NONE', '')); w.writeframes((mix*32000).astype(np.int16).tobytes()); w.close()
p = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(T), '-i', '-', '-i', '/tmp/sf/d.wav', '-shortest', '-c:v', 'libx264', '-crf', '16', '-preset', 'medium', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '160k', '-movflags', '+faststart', OUT], stdin=subprocess.PIPE)
for im, _ in frames: p.stdin.write(im.tobytes())
for im, _ in frames[first:last]:
    im = im.copy(); ImageDraw.Draw(im).text((24, 24), 'Quarter speed', (200, 200, 205), font=F, stroke_width=3, stroke_fill=(0, 0, 0)); b = im.tobytes(); [p.stdin.write(b) for _ in range(slow)]
p.stdin.close(); p.wait(); print(n0, n0/T, 'tics, s')
idx = [i for i in range(28, n0-22) if frames[i][1] != frames[i-1][1] or i % 3 == 0][:48]; C = 6; o = Image.new('RGB', (C*400, (len(idx)+C-1)//C*225)); [o.paste(frames[i][0].resize((400, 225)), (j % C*400, j//C*225)) for j, i in enumerate(idx)]; o.save('/tmp/mk/a.png')
