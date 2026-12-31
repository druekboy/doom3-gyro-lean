import sys, numpy as np; from PIL import Image, ImageDraw, ImageFont; from scipy.interpolate import splprep, splev; from scipy.ndimage import gaussian_filter as G
sys.path.insert(0, '/home/claude/uz/thought'); sys.argv = ['x', '/tmp/boot', '/tmp/boot']
N = 640; rng = np.random.default_rng(5); V = lambda *a: np.array(a, float)
GOLD = np.array([(0, 0, 0), (46, 20, 2), (112, 58, 8), (204, 128, 28), (255, 204, 92), (255, 250, 226)], float)
def ramp(f): f = np.clip(f, 0, .9999)*5; i = f.astype(int); k = (f-i)[..., None]; return GOLD[i]*(1-k)+GOLD[i+1]*k
def path(P, k=3, n=4000, soft=0):
    P = np.array(P, float)
    if len(P) == 2: c = P[0]+(P[1]-P[0])*np.linspace(0, 1, n)[:, None]
    else: t, _ = splprep(P.T, s=soft, k=min(k, len(P)-1)); c = np.array(splev(np.linspace(0, 1, n), t)).T
    return even(c)
def even(c): d = np.r_[0, np.cumsum(np.hypot(*np.diff(c, axis=0).T))]; u = np.arange(0, d[-1], .25); return np.stack([np.interp(u, d, c[:, k]) for k in (0, 1)], 1)
def join(*c): return even(np.concatenate(c))
def arc(c, r, a, b, sy=1): t = np.radians(np.linspace(a, b, 400)); return np.stack([c[0]+r*np.cos(t), c[1]+r*sy*np.sin(t)], 1)
def seg(*P): return np.concatenate([np.linspace(P[i], P[i+1], 300) for i in range(len(P)-1)]).astype(float)
def rnd(P, r=16, close=False):          # a line with soft corners
    P = [V(*p) for p in P]; n = len(P); out = []
    for i in range(n):
        a, b, c = P[i-1], P[i], P[(i+1) % n]
        if not close and i in (0, n-1): out.append(b[None]); continue
        u, v = (a-b), (c-b); lu, lv = np.hypot(*u), np.hypot(*v); q = min(r, lu*.48, lv*.48); s, e = b+u/lu*q, b+v/lv*q; t = np.linspace(0, 1, 60)[:, None]; out.append(s*(1-t)**2+2*b*t*(1-t)+e*t**2)
    c = np.concatenate(out+([out[0][:1]] if close else [])); return even(seg(*c) if 0 else c)
class Film:
    def __init__(s): s.thin = np.zeros((N, N)); s.hot = np.zeros((N, N))
    def dot(s, im, p, w):
        x, y = p[:, 0]-.5, p[:, 1]-.5; i, j = np.floor(x).astype(int), np.floor(y).astype(int); fx, fy = x-i, y-j; w = np.broadcast_to(w, x.shape)
        for a, b, q in ((0, 0, (1-fx)*(1-fy)), (1, 0, fx*(1-fy)), (0, 1, (1-fx)*fy), (1, 1, fx*fy)):
            ii, jj = i+a, j+b; ok = (ii >= 0) & (jj >= 0) & (ii < N) & (jj < N); np.add.at(im, (jj[ok], ii[ok]), (q*w)[ok])
    def line(s, c, b=1., fade0=0., fade1=0., photons=3, wob=0., lead=None):
        n = len(c); u = np.linspace(0, 1, n); f = np.ones(n)
        if fade0: f *= np.clip(u/fade0, 0, 1)**1.4
        if fade1: f *= np.clip((1-u)/fade1, 0, 1)**1.4
        t = np.gradient(c, axis=0); t /= np.maximum(np.hypot(*t.T), 1e-6)[:, None]; m = np.stack([-t[:, 1], t[:, 0]], 1)
        for k, (a, w) in enumerate(((1.2, .80), (4.2, .42), (-5.0, .30), (7.5, .13))):          # hairs, that cross each other
            q_ = np.arange(n)*.25; o = (a*np.sin(q_*(.021+.009*k)+k*2.1)*(.55+.45*np.sin(q_*.0061+k))+wob*np.sin(u*9+k))[:, None]; s.dot(s.thin, c+m*o, b*w*f*(.55+.45*np.sin(q_*.011+k*1.7+b)**2))
        for k in (rng.random(photons) if lead is None else lead):
            i = int(k*(n-1)); tail = np.arange(max(0, i-260), i+1); s.dot(s.hot, c[tail], np.linspace(0, 1, len(tail))**2*b*1.1*f[i]); s.dot(s.hot, c[i:i+1], 60*b*f[i])
    def dust(s, c, many, far, b=1.):
        i = rng.integers(0, len(c), many); p = c[i]+rng.normal(0, 1, (many, 2))*far; s.dot(s.hot, p, rng.random(many)**3*16*b)
    def develop(s):
        a = s.thin*.30; g = a*.8+s.hot*.42; f = 1.25*G(a, .62)+1.5*G(s.hot, 1.0)+.55*G(g, 3.0)+.62*G(g, 9)+.8*G(g, 24)
        return 1-np.exp(-1.5*f)
# --- six of them. Drawn in 640 by 640
def a():          # one stroke, that never closes: it comes from her, runs round it once and goes off again
    f = Film(); c = join(path([(640, 40), (520, 70), (400, 84), (300, 120), (268, 150)]), rnd([(268, 150), (252, 180), (256, 456), (500, 456), (500, 418), (470, 378), (372, 346), (362, 300), (364, 196)], 34)[60:]); f.line(c, 1.25, fade0=.24, fade1=.05, lead=(.16, .52, .97)); f.dust(c, 60, 7); return f
def b():          # the least there can be: a shin and a foot
    f = Film(); f.line(rnd([(272, 150), (272, 440), (470, 440)], 46), 1.7, lead=(.985, .4)); f.line(rnd([(340, 150), (340, 330), (372, 366), (470, 392)], 40), .7, fade0=.1, fade1=.3, lead=(.5,)); f.line(seg(V(268, 474), V(478, 474)), .9, fade0=.2, fade1=.2, lead=(.7,)); return f
def c():          # no outline at all: light that runs down it and out over the toe, exposed for a long time
    f = Film()
    for i in range(26):
        q = i/25; x0 = 250+112*q; y1 = 462-116*q**1.0; e = 512-58*q**1.8; f.line(rnd([(x0+rng.normal(0, 2), 128+rng.random()*46), (x0, y1-4), (e+rng.random()*34, y1+6*q+(34*q if q > .6 else 0))], 44+34*(1-q)), .34 if i not in (0, 25) else .85, fade0=.22, fade1=.22, photons=1 if i % 3 == 0 else 0)
    return f
def d():          # the kick: a leg comes in from the left, and where its sole hits it breaks out in light
    f = Film(); th = np.radians(-90-14); R = np.array([[np.cos(th), -np.sin(th)], [np.sin(th), np.cos(th)]]); at = V(330, 330); T = lambda p: np.array(p, float)@R.T+at
    f.line(T(rnd([(-52, -262), (-46, -120), (-58, 20), (-60, 62)], 40)), 1.2, fade0=.45, lead=(.5, .95)); f.line(T(rnd([(38, -250), (44, -110), (56, -58), (120, -22), (152, 14), (154, 62)], 40)), 1.2, fade0=.4, lead=(.6,))
    f.line(T(seg(V(-62, 64), V(156, 64))), 1.3, lead=(.3, .8)); f.line(T(rnd([(-62, 66), (-62, 92), (-4, 92), (6, 78), (30, 78), (40, 90), (156, 90), (156, 66)], 9)), 1.0, photons=1)
    for k in np.linspace(0, 1, 11): p = V(-66+230*k, 112); w = V((k-.5)*1.5, 1.); w /= np.hypot(*w); f.line(T(seg(p, p+w*(40+60*np.sin(np.pi*k)+22*rng.random()))), 1.0, fade0=.05, fade1=.8, photons=0)
    f.dust(T(seg(V(-60, 150), V(150, 150))), 70, 24); return f
def e():          # what it leaves behind: a print, on the very spot
    f = Film(); L = path([(300, 118), (252, 136), (232, 200), (238, 270), (262, 330), (270, 372), (388-6, 372), (392, 330), (412, 262), (412, 190), (384, 134), (340, 116), (300, 118)]); f.line(L, 1.25, lead=(.2, .7)); H = rnd([(270, 404), (382, 404), (388, 470), (372, 520), (328, 534), (284, 522), (264, 474)], 26, True); f.line(H, 1.25, lead=(.55,))
    for k, y in enumerate((166, 206, 246, 286, 326)): w = (56, 74, 74, 62, 48)[k]; m = 324; f.line(rnd([(m-w, y+14), (m, y-10), (m+w, y+14)], 10), .85, fade0=.12, fade1=.12, photons=k % 2)
    for y in (440, 482): f.line(rnd([(284, y+8), (326, y-10), (368, y+8)], 10), .85, fade0=.12, fade1=.12, photons=0)
    return f
def spiral(c, r0, r1, a, b): t = np.linspace(0, 1, 700); w = np.radians(a+(b-a)*t); r = r0+(r1-r0)*t; return np.stack([c[0]+r*np.cos(w), c[1]+r*np.sin(w)], 1)
def g():          # hers: a boot like his, but where the lines end they roll up, like what is cut into her bar
    f = Film(); cuff = spiral((222, 150), 5, 30, 200, 740); c = join(cuff, path([cuff[-1], (252, 196), (254, 300), (250, 400), (250, 452)])[6:]); f.line(c, 1.25, lead=(.45, .9))
    top = spiral((398, 146), 4, 24, -40, -560); f.line(join(top, path([top[-1], (362, 190), (358, 262), (366, 312), (398, 346), (452, 368), (488, 398), (494, 446)])[6:]), 1.25, lead=(.5, .8))
    f.line(path([(256, 158), (300, 172), (344, 170), (378, 152)]), .8, fade0=.1, fade1=.1, photons=1)
    so = spiral((548, 440), 4, 26, 260, 260-470); f.line(join(seg(V(240, 462), V(500, 462)), path([(500, 462), (530, 466), so[-1]])[2:], so[::-1]), 1.25, lead=(.3, .95)); f.line(rnd([(244, 466), (246, 492), (318, 492), (328, 468)], 10), .9, photons=1); f.dust(c, 30, 9)
    return f
ALL = [('1', 'One line from Draco', a), ('2', 'The least it can be', b), ('3', 'Streaming light', c), ('4', 'The kick', d), ('5', 'The print', e), ('6', "Draco's own curls", g)]
if __name__ == '__main__':
    pics = [(n, t, x().develop()) for n, t, x in ALL]; np.save('/tmp/boot/p.npy', np.array([p for _, _, p in pics]))
    F = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'; f1, f2 = ImageFont.truetype(F, 30), ImageFont.truetype(F, 22)
    S = 560; o = Image.new('RGB', (S*3, (S+56)*2), (8, 6, 5)); dr = ImageDraw.Draw(o)
    for i, (n, t, p) in enumerate(pics):
        m = Image.fromarray(ramp(p).clip(0, 255).astype('uint8')).resize((S, S), Image.LANCZOS); x, y = i % 3*S, i//3*(S+56); o.paste(m, (x, y)); dr.text((x+24, y+S+6), f'{n}  {t}', font=f1, fill=(236, 200, 120))
    o.save('/tmp/boot/sheet.png')

    # and on a door, as big as it would be there, with nothing but light added
    D = np.asarray(Image.open('/tmp/mk/door2.png').convert('RGB'), float); H = D.shape[0]; dark = D*.62; W0, H0 = 560, 400; o = Image.new('RGB', (W0*3, (H0+44)*2), (8, 6, 5)); dr = ImageDraw.Draw(o)
    for i, (n, t, p) in enumerate(pics):
        k = 190; m = np.asarray(Image.fromarray(ramp(p).clip(0, 255).astype('uint8')).resize((k, k), Image.LANCZOS), float); q = dark.copy(); x, y = 640-k//2, 232-k//2+20; g_ = np.asarray(Image.fromarray((G(p, 50)*255*1.8).clip(0, 255).astype('uint8')).resize((k*3, k*3)), float)[..., None]/255*V(120, 72, 22)*.8; yy, xx = y-k, x-k; a, b = max(0, yy), max(0, xx); e_, f_ = min(H, yy+3*k), min(1280, xx+3*k); q[a:e_, b:f_] += g_[a-yy:e_-yy, b-xx:f_-xx]*D[a:e_, b:f_]/110; q[y:y+k, x:x+k] = q[y:y+k, x:x+k]*(1-m.max(2, keepdims=True)/255*.55)+m*1.05
        c = Image.fromarray(q.clip(0, 255).astype('uint8')).crop((360, 100, 920, 500)); X, Y = i % 3*W0, i//3*(H0+44); o.paste(c, (X, Y)); dr.text((X+16, Y+H0+8), f'{n}  {t}', font=f2, fill=(236, 200, 120))
    o.save('/tmp/boot/door.png')
