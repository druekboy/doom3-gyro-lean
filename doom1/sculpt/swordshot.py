"""Doom Zoom: the sword in the game: the grip in big pixels, the thread as fine as the picture. swordshot.py render.png back.png out.png [x y] [strong]"""
import sys, json; sys.path.insert(0, '/home/claude/uz/sculpt'); import numpy as np; from PIL import Image; from scipy.ndimage import gaussian_filter as G; from clay import pixels
R, B, OUT = sys.argv[1:4]; X, Y = (float(v) for v in (sys.argv+['806', '664'])[4:6]) if len(sys.argv) > 5 else (806., 664.); S = 3; AW = 330
art = Image.fromarray(pixels(R, AW, 56)); w0 = Image.open(R).width; big = art.resize((art.width*S, art.height*S), Image.NEAREST); k = AW*S/w0
P = {n: np.array(p)*k for n, p in json.load(open(R[:-3]+'json')).items()}; o = np.array([X, Y])-P.pop('grip')[0]; o = np.round(o/S)*S
im = Image.open(B).convert('RGB').resize((1280, 720)); W_, H_ = im.size; rng = np.random.default_rng(4)
thin, hot = np.zeros((H_, W_)), np.zeros((H_, W_))
def dots(to, p, w):
    x, y = p[:, 0]-.5, p[:, 1]-.5; i, j = np.floor(x).astype(int), np.floor(y).astype(int); fx, fy = x-i, y-j; w = np.broadcast_to(w, x.shape)
    for a, b, q in ((0, 0, (1-fx)*(1-fy)), (1, 0, fx*(1-fy)), (0, 1, (1-fx)*fy), (1, 1, fx*fy)): ii, jj = i+a, j+b; ok = (ii >= 0)&(jj >= 0)&(ii < W_)&(jj < H_); np.add.at(to, (jj[ok], ii[ok]), (q*w)[ok])
def even(c): d = np.r_[0, np.cumsum(np.hypot(*np.diff(c, axis=0).T))]; u = np.arange(0, d[-1], .25); return np.stack([np.interp(u, d, c[:, n]) for n in (0, 1)], 1)
def line(c, b=1., loose=1., photons=3):
    c = even(c); n = len(c); u = np.linspace(0, 1, n); t = np.gradient(c, axis=0); t /= np.maximum(np.hypot(*t.T), 1e-6)[:, None]; m = np.stack([-t[:, 1], t[:, 0]], 1); s = np.arange(n)*.25
    for q, (a, w) in enumerate(((.5, 1.), (1.6, .5), (-2.0, .36))): off = a*loose*(1.1-u)*np.sin(s*(.05+.02*q)+q*2.1); dots(thin, c+m*off[:, None], b*w*(.7+.3*np.sin(s*.023+q)**2))
    for p in rng.random(photons): i = int(p*(n-1)); tail = np.arange(max(0, i-300), i+1); dots(hot, c[tail], np.linspace(0, 1, len(tail))**2*b*1.2); dots(hot, c[i:i+1], 50*b)
for n, p in P.items(): line(p+o, .8 if n == 'root' else 1.25, 1., 3 if n != 'root' else 1)
tip = (P['left'][-1]+o)[None]; dots(hot, tip, 90.)
# between the two lines there is hardly anything: but something
L_, R_ = even(P['left']+o), even(P['right']+o); m = min(len(L_), len(R_)); f = rng.random((m*2, 1)); i = rng.integers(0, m, m*2); dots(hot, L_[i]*(1-f)+R_[i]*f, rng.random(m*2)**4*1.1*(1-i/m*.5))
a = thin*.34; g = a*.8+hot*.42; f = 1.35*G(a, .6)+1.5*G(hot, .9)+.55*G(g, 3)+.7*G(g, 9)+1.0*G(g, 30); f = 1-np.exp(-1.6*f)
GOLD = np.array([(0, 0, 0), (46, 20, 2), (112, 58, 8), (204, 128, 28), (255, 204, 92), (255, 250, 226)], float); q = np.clip(f, 0, .9999)*5; i = q.astype(int); z = (q-i)[..., None]; light = GOLD[i]*(1-z)+GOLD[i+1]*z
out = np.asarray(im, float); amb = G(g, 90)[..., None]*np.array([1., .72, .3])*34; out = out*(1+np.clip(amb, 0, 1.2))          # it lights what is round it
layer = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)); layer.paste(big, tuple(int(v) for v in o), big); out = np.asarray(layer, float)/255; out = 1-(1-out)*(1-light/255)
Image.fromarray((np.clip(out, 0, 1)*255).astype(np.uint8)).save(OUT)
