"""Doom Zoom: the knight's sword in the picture: what is his in Doom's pixels and Doom's own colors, what is hers as fine as the picture.
knightshot.py render.png back.png out.png x y pixels-per-unit light(0-6) palette.npy [lie]"""
import sys, json, numpy as np; from PIL import Image; from scipy.ndimage import gaussian_filter as G
R, B, OUT = sys.argv[1:4]; X, Y, PPU, ARROWS = (float(v) for v in sys.argv[4:8]); PAL = np.load(sys.argv[8]).astype(float); LIE = 'lie' in sys.argv; rng = np.random.default_rng(4)
src = Image.open(R).convert('RGBA'); unit = max(src.size)/(17.5 if LIE else 13.); k = PPU/unit; sx, sy = (2.5, 3.) if LIE else (3, 3.6)
aw, ah = round(src.width*k/sx), round(src.height*k/sy); a = np.asarray(src, float)/255; pm = a.copy(); pm[..., :3] *= a[..., 3:]
q = np.stack([np.asarray(Image.fromarray(pm[..., c].astype(np.float32)).resize((aw, ah), Image.BOX)) for c in range(4)], -1); al = q[..., 3]; c = q[..., :3]/np.maximum(al, .02)[..., None]
bl = np.stack([G(c[..., n]*al, 1.)/np.maximum(G(al, 1.), .02) for n in range(3)], -1); c = np.clip((c+(c-bl)*1.0), 0, 1); c = np.clip((c-.03)*1.10, 0, 1)**1.06; m = al > .5
e = m & ~(np.roll(m, 1, 0) & np.roll(m, -1, 0) & np.roll(m, 1, 1) & np.roll(m, -1, 1)); c[e] *= .55          # id's things have a dark edge
def toPal(x):
    x = x*255; w = np.array([.30, .59, .11])**.5; g = (x*np.array([.3, .59, .11])).sum(1); pg = (PAL*np.array([.3, .59, .11])).sum(1); d = (((x[:, None]-PAL[None])*w)**2).sum(-1)+1.2*(g[:, None]-pg[None])**2; return PAL[d.argmin(1)]
art = np.zeros((ah, aw, 4), np.uint8); bay = np.array([[0, 2], [3, 1]])/4-.375; yy, xx = np.nonzero(m); art[m] = np.c_[toPal(np.clip(c[m]+bay[yy % 2, xx % 2][:, None]*.030, 0, 1)), np.full(m.sum(), 255)]
big = Image.fromarray(art).resize((round(aw*sx), round(ah*sy)), Image.NEAREST)
J = {n: np.array(p)*k for n, p in json.load(open(R[:-3]+'json')).items()}; o = np.round(np.array([X, Y])-J['guard'][0])
im = Image.open(B).convert('RGB'); im = im if im.size == (1280, 720) else im.resize((1280, 720), Image.LANCZOS); W_, H_ = 1280, 720; thin, hot = np.zeros((H_, W_)), np.zeros((H_, W_))
def dots(to, p, w):
    x, y = p[:, 0]-.5, p[:, 1]-.5; i, j = np.floor(x).astype(int), np.floor(y).astype(int); fx, fy = x-i, y-j; w = np.broadcast_to(w, x.shape)
    for a_, b_, z in ((0, 0, (1-fx)*(1-fy)), (1, 0, fx*(1-fy)), (0, 1, (1-fx)*fy), (1, 1, fx*fy)): ii, jj = i+a_, j+b_; ok = (ii >= 0)&(jj >= 0)&(ii < W_)&(jj < H_); np.add.at(to, (jj[ok], ii[ok]), (z*w)[ok])
def even(c): d = np.r_[0, np.cumsum(np.hypot(*np.diff(c, axis=0).T))]; u = np.arange(0, d[-1], .25); return np.stack([np.interp(u, d, c[:, n]) for n in (0, 1)], 1)
def line(c, b=1., loose=1., photons=3):
    c = even(c); n = len(c); u = np.linspace(0, 1, n); t = np.gradient(c, axis=0); t /= np.maximum(np.hypot(*t.T), 1e-6)[:, None]; mm = np.stack([-t[:, 1], t[:, 0]], 1); s = np.arange(n)*.25
    for z, (a_, w) in enumerate(((.5, 1.), (1.6, .5), (-2.0, .36))): dots(thin, c+mm*(a_*loose*np.sin(s*(.05+.02*z)+z*2.1))[:, None], b*w*(.7+.3*np.sin(s*.023+z)**2))
    for p in rng.random(photons): i = int(p*(n-1)); tail = np.arange(max(0, i-300), i+1); dots(hot, c[tail], np.linspace(0, 1, len(tail))**2*b*1.2); dots(hot, c[i:i+1], 50*b)
if ARROWS > 0:
    f = ARROWS/6; g = J['groove']+o
    if 'left' in J:
        line(g, .8, .7); n = max(4, int(len(J['left'])*f)); L_, R_ = J['left'][:n]+o, J['right'][:n]+o; line(L_, 1.25); line(R_, 1.25)
        if f < 1: line(np.stack([L_[-1], R_[-1]]), .8, .3, 1)
        dots(hot, (L_[-1:]+R_[-1:])/2, 60.); L2, R2 = even(L_), even(R_); M = min(len(L2), len(R2)); z = rng.random((M*3, 1)); i = rng.integers(0, M, M*3); dots(hot, L2[i]*(1-z)+R2[i]*z, rng.random(M*3)**4*1.2*(1-i/M*.4))
        b_ = J['break']+o; line(b_, .9, .6, 1)
    else: n = max(4, int(len(g)*f)); line(g[:n], 1.5, .9, 4); dots(hot, g[n-1:n], 70.)
a_ = thin*.34; g_ = a_*.8+hot*.42; f = 1.35*G(a_, .6)+1.5*G(hot, .9)+.55*G(g_, 3)+.7*G(g_, 9)+1.0*G(g_, 30); f = 1-np.exp(-1.6*f)
GOLD = np.array([(0, 0, 0), (46, 20, 2), (112, 58, 8), (204, 128, 28), (255, 204, 92), (255, 250, 226)], float); z = np.clip(f, 0, .9999)*5; i = z.astype(int); z = (z-i)[..., None]; light = GOLD[i]*(1-z)+GOLD[i+1]*z
out = np.asarray(im, float); out = out*(1+np.clip(G(g_, 90)[..., None]*np.array([1., .72, .3])*34, 0, 1.2)); layer = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)); at = tuple(int(v) for v in o)
if LIE:          # it lies on something
    sh = Image.new('L', (W_, H_)); sh.paste(big.split()[3], (at[0]+4, at[1]+10)); s_ = G(np.asarray(sh, float)/255, 5)*.75; layer = Image.fromarray((np.asarray(layer)*(1-s_[..., None])).astype(np.uint8))
layer.paste(big, at, big); out = np.asarray(layer, float)/255; out = 1-(1-out)*(1-light/255); Image.fromarray((np.clip(out, 0, 1)*255).astype(np.uint8)).save(OUT)
