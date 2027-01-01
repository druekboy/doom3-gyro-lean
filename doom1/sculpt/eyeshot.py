"""Doom Zoom: what the rig drew, in the picture: Doom's pixels and colors, and her light over it. eyeshot.py render.png back.png out.png palette.npy"""
import sys, json, numpy as np; from PIL import Image; from scipy.ndimage import gaussian_filter as G
R, B, OUT = sys.argv[1:4]; PAL = np.load(sys.argv[4]).astype(float); rng = np.random.default_rng(4); W_, H_ = 1280, 720; LUM = np.array([.3, .59, .11])
a = np.asarray(Image.open(R).convert('RGBA'), float)/255; a[..., :3] *= a[..., 3:]; q = np.stack([np.asarray(Image.fromarray(a[..., c].astype(np.float32)).resize((427, 200), Image.BOX)) for c in range(4)], -1); al = q[..., 3]; c = q[..., :3]/np.maximum(al, .02)[..., None]
bl = np.stack([G(c[..., n]*al, .9)/np.maximum(G(al, .9), .02) for n in range(3)], -1); c = np.clip((np.clip(c+(c-bl)*1.15, 0, 1)-.035)*1.13, 0, 1)**1.05; m = al > .5; e = m & ~(np.roll(m, 1, 0) & np.roll(m, -1, 0) & np.roll(m, 1, 1) & np.roll(m, -1, 1)); e[0] = e[-1] = False; c[e] *= .5
yy, xx = np.nonzero(m); bay = np.array([[0, 2], [3, 1]])/4-.375; x = np.clip(c[m]+bay[yy % 2, xx % 2][:, None]*.028, 0, 1)*255; d = (((x[:, None]-PAL[None])*np.sqrt(LUM))**2).sum(-1)+1.2*((x*LUM).sum(1)[:, None]-(PAL*LUM).sum(1)[None])**2; art = np.zeros((200, 427, 4), np.uint8); art[m] = np.c_[PAL[d.argmin(1)], np.full(m.sum(), 255)]
big = Image.fromarray(art).resize((W_, H_), Image.NEAREST); J = json.load(open(R[:-3]+'json')); J = {k: ([np.array(p)*(W_, H_) for p in v] if k in ('cracks', 'edge') else np.array(v)*(W_, H_)) for k, v in J.items()}
thin, hot = np.zeros((H_, W_)), np.zeros((H_, W_))
def dots(to, p, w):
    x, y = p[:, 0]-.5, p[:, 1]-.5; i, j = np.floor(x).astype(int), np.floor(y).astype(int); fx, fy = x-i, y-j; w = np.broadcast_to(w, x.shape)
    for a_, b_, z in ((0, 0, (1-fx)*(1-fy)), (1, 0, fx*(1-fy)), (0, 1, (1-fx)*fy), (1, 1, fx*fy)): ii, jj = i+a_, j+b_; ok = (ii >= 0)&(jj >= 0)&(ii < W_)&(jj < H_); np.add.at(to, (jj[ok], ii[ok]), (z*w)[ok])
def even(c): d = np.r_[0, np.cumsum(np.hypot(*np.diff(c, axis=0).T))]; u = np.arange(0, d[-1], .25); return np.stack([np.interp(u, d, c[:, n]) for n in (0, 1)], 1)
def line(c, b=1., loose=1., photons=2):
    c = even(c); n = len(c); t = np.gradient(c, axis=0); t /= np.maximum(np.hypot(*t.T), 1e-6)[:, None]; mm = np.stack([-t[:, 1], t[:, 0]], 1); s = np.arange(n)*.25
    for z, (a_, w) in enumerate(((.4, 1.), (1.5, .5), (-1.9, .36))): dots(thin, c+mm*(a_*loose*np.sin(s*(.06+.02*z)+z*2.1))[:, None], b*w*(.7+.3*np.sin(s*.03+z)**2))
    for p in rng.random(photons): i = int(p*(n-1)); tail = np.arange(max(0, i-160), i+1); dots(hot, c[tail], np.linspace(0, 1, len(tail))**2*b*1.2); dots(hot, c[i:i+1], 40*b)
if J['cracks']:
    for k in J['cracks']: [line(k+V, 1.7, 1., 2) for V in ((0, 0), (0, 1.6))]; f = even(k); dots(hot, f+rng.normal(0, 3.2, f.shape), rng.random(len(f))**3*1.6)
    for k in J['edge']: line(k, .55, .6, 2)
    line(J['fuller'], .5, .5, 2); line(J['break'], .6, .6, 1)
a_ = thin*.34; g_ = a_*.8+hot*.42; f = 1.35*G(a_, .6)+1.5*G(hot, .9)+.55*G(g_, 3)+.75*G(g_, 9)+1.0*G(g_, 30); f = 1-np.exp(-1.6*f); GOLD = np.array([(0, 0, 0), (46, 20, 2), (112, 58, 8), (204, 128, 28), (255, 204, 92), (255, 250, 226)], float); z = np.clip(f, 0, .9999)*5; i = z.astype(int); z = (z-i)[..., None]; light = GOLD[i]*(1-z)+GOLD[i+1]*z
HUD = None
if len(sys.argv) > 5:          # (argv 5: the same with the HUD, which goes over the hand)
    from scipy.ndimage import binary_fill_holes, binary_closing
    h_, b_ = [np.asarray(Image.open(q).convert('RGB').resize((W_, H_)), float) for q in (sys.argv[5], B)]; HUD = binary_fill_holes(np.pad(binary_closing(np.abs(h_-b_).max(-1) > 7, iterations=3), ((0, 1), (1, 1)), constant_values=True))[:-1, 1:-1]
o = np.asarray(Image.open(B).convert('RGB').resize((W_, H_)), float)*(1+np.clip(G(g_, 90)[..., None]*np.array([1., .72, .3])*34, 0, 1.)); L = Image.fromarray(np.clip(o, 0, 255).astype(np.uint8)); L.paste(big, (0, 0), big); o = np.asarray(L, float)/255; o = 1-(1-o)*(1-light/255); o = o if HUD is None else np.where(HUD[..., None], h_/255, o); Image.fromarray((np.clip(o, 0, 1)*255).astype(np.uint8)).save(OUT)
