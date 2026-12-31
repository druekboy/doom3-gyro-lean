"""Doom Zoom: her frames on the bar, in the dots and the colours of the stone that is there; and in all of theirs. hudpack.py graphicsdir what"""
import sys, glob, os, colorsys; import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
G, WHAT = sys.argv[1:3]; SRC = '/tmp/hr'; H, W = 72, 130
RAMP = np.load(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'stone.npy')); LUM = RAMP@(.3, .59, .11)
def small(p, sharp, w=W, h=H):
    im = np.asarray(Image.open(p).convert('RGBA'), float)/255; pm = im.copy(); pm[..., :3] *= im[..., 3:]; q = np.stack([np.asarray(Image.fromarray(pm[..., k].astype('f4')).resize((w, h), Image.BOX)) for k in range(4)], -1); al = q[..., 3]; c = q[..., :3]/np.maximum(al, .02)[..., None]
    bl = np.stack([gaussian_filter(c[..., k]*al, 1.)/np.maximum(gaussian_filter(al, 1.), .02) for k in range(3)], -1); return np.clip(c+(c-bl)*sharp, 0, 1), al > .5
CL = np.array([(1, 0, 0), (0, 1, 0), (0, 0, 1), (1, 1, 0), (0, 1, 1), (0, 0, 0), (1, 0, 1), (1, 1, 1)], float); Go, Be, Ma, Bo, Ir, Bl, Fr, Mo = range(8)
def ids(p):
    im = np.asarray(Image.open(p).convert('RGBA'), float)/255; h, w = im.shape[:2]; fy, fx = h//H, w//W; q = im[:H*fy, :W*fx].reshape(H, fy, W, fx, 4).transpose(0, 2, 1, 3, 4).reshape(H, W, -1, 4); lab = ((q[..., None, :3]-CL)**2).sum(-1).argmin(-1); cnt = np.stack([((lab == k) & (q[..., 3] > .5)).sum(-1) for k in range(8)], -1).astype(float); cnt[..., Ir] *= 2.4; cnt[..., Bl] *= 1.6; return cnt.argmax(-1)
NOISE = gaussian_filter(np.random.default_rng(1).normal(size=(H, 2*W)), 1.2); NOISE /= NOISE.std(); JIT = np.random.default_rng(2).integers(-1, 2, (H, 2*W))
def stone(c, m, lo, hi, x0=0):
    l = c.mean(-1); t = np.clip((l-lo)/(hi-lo), 0, 1)**1.45; h, w = l.shape; t = np.clip(t+.018*NOISE[:h, x0:x0+w] if h <= H else t, 0, 1); want = 10+(LUM.max()-10)*t; i = np.searchsorted(LUM, want).clip(0, len(LUM)-1); i = np.clip(i+(JIT[:h, x0:x0+w] if h <= H else 0), 0, len(LUM)-1); o = np.zeros((h, w, 4), 'uint8'); o[..., :3] = RAMP[i]; o[..., 3] = m*255; return o, t
def grow(m): o = m.copy(); o[1:] |= m[:-1]; o[:-1] |= m[1:]; o[:, 1:] |= m[:, :-1]; o[:, :-1] |= m[:, 1:]; return o
def hue(t): return np.array([colorsys.hsv_to_rgb(x % 1, 1, 1) for x in np.ravel(t)]).reshape(*np.shape(t), 3)*255
def pupil(o, z):         # an eye of a few dots still needs something that looks
    from scipy.ndimage import label; L_, n_ = label(z, np.ones((3, 3)))
    for i in range(1, n_+1):
        ys, xs = np.nonzero(L_ == i)
        if xs.max()-xs.min() < 3: continue
        a = ys == ys.min(); o[ys.min(), xs[a].min(), :3] = o[ys.min(), xs[a].max(), :3] = (96, 52, 10); o[ys.max(), xs[ys == ys.max()].min(), :3] = (190, 110, 14)
def asleep(o, q, lid, line):         # a closed eye is a lid and one line that hangs through
    ys, xs = np.nonzero(q == Bl)
    if not len(xs): return o
    y, x = ys.max(), int(round(xs.mean())); 
    for j, c in zip((-3, -2, -1), lid): o[y+j, x-3:x+4, :3] = c
    o[y-3, x-3:x-1, :3] = o[y-3, x+3, :3] = line; o[y, x-2:x+3, :3] = line; o[y-1, x-3, :3] = o[y-1, x+3, :3] = line; o[y+1, x-1:x+2, :3] = lid[0]; return o
def save(o, n): o[o[..., 3] == 0] = 0; Image.fromarray(o).save(f'{G}/{n}.png', optimize=True)
def toon(k, i, n, x0):
    p = f'{SRC}/{k}.png'; c, m = small(p, 1.1); q = ids(p.replace('.png', '_id.png')); l = gaussian_filter(c.max(-1)*m, .55)/np.maximum(gaussian_filter(m.astype(float), .55), .1); o = np.zeros((H, W, 4), 'uint8'); yy, xx = np.indices((H, W)); xx = xx+x0
    R = {Go: [(120, 44, 10), (204, 96, 8), (255, 166, 16), (255, 214, 48), (255, 246, 150)], Be: [(110, 84, 170), (184, 166, 226), (236, 230, 255), (255, 255, 255), (255, 255, 255)], Bo: [(120, 90, 150), (196, 176, 206), (255, 244, 224), (255, 255, 255), (255, 255, 255)], Fr: [(20, 8, 52), (38, 16, 92), (66, 28, 150), (104, 52, 214), (160, 110, 255)], Mo: [(110, 8, 50), (190, 20, 80), (255, 60, 120), (255, 110, 150), (255, 170, 190)], Ir: [(0, 190, 255)]*2+[(80, 240, 255)]*2+[(230, 255, 255)], Bl: [(10, 4, 24)]*5}
    for a, r in R.items():
        z = m & (q == a)
        if z.any(): lo, hi = LEV.get((a, x0 > 0), (.1, .8)); lev = np.clip((l[z]-lo)/max(hi-lo, .02)*5, 0, 4.99).astype(int); o[z] = np.c_[np.array(r)[lev], np.full(z.sum(), 255)]
    z = m & (q == Ma)
    if z.any(): lo, hi = LEV.get((Ma, x0 > 0), (.1, .8)); t = np.clip((l-lo)/(hi-lo), 0, 1); lev = np.floor(t*4)/3; h = hue(xx/46.+yy/40.-i/n); col = np.where((lev < 1)[..., None], h*(.35+.65*lev[..., None]), h+(255-h)*.6); o[z] = np.c_[np.clip(col[z], 0, 255), np.full(z.sum(), 255)]
    o[grow(m) & ~m] = (12, 5, 26, 255); e = np.zeros_like(m)
    for dy, dx in ((0, 1), (1, 0)): a = q[:H-dy, :W-dx]; b = q[dy:, dx:]; e[:H-dy, :W-dx] |= (a != b) & m[:H-dy, :W-dx] & m[dy:, dx:] & ~np.isin(a, (Ir, Bl)) & ~np.isin(b, (Ir, Bl)) & ((a == Fr) | (b == Fr) | (a == Mo) | (b == Mo))
    o[e] = (12, 5, 26, 255); f = m & (q == Fr); s = np.zeros_like(m); s[1:] = ~m[:-1]; s[0] = True; s[:, 1:] |= ~m[:, :-1]; s[:, :-1] |= ~m[:, 1:]; z = f & s; o[z] = np.c_[np.clip(hue(xx/70.+yy/50.-i/n)[z]+40, 0, 255), np.full(z.sum(), 255)]; return o
# what she lies on is carved once (frame.py), and she is laid over it, with her shadow on it
up = lambda l: RAMP[np.searchsorted(LUM, np.clip(l, 0, LUM.max())).clip(0, len(LUM)-1)]; FR = {}
def stonework(right):
    if right not in FR:
        c, m = small(f'/tmp/hrf/fr{"LR"[right]}.png', .75); l = c.mean(-1); v = l[m]; lo, hi = np.percentile(v, 1.5), np.percentile(v, 99); t = np.clip((l-lo)/(hi-lo), 0, 1); x0 = W if right else 0; FR[right] = (np.clip(16+112*t**1.15+3.2*NOISE[:, x0:x0+W], 9, 150), m, t)
        if right:          # the pillar at the other side of the gun is the same one, seen in a mirror: dot for dot
            a, am, at = stonework(False); l, fm, t = (q.copy() for q in FR[True])
            for x in range(23): l[:, x] = a[:, 127-x]; fm[:, x] = am[:, 127-x]; t[:, x] = at[:, 127-x]
            FR[True] = (l, fm, t)
    return FR[right]
def fall(body): near = body | np.roll(body, 1, 0) | np.roll(body, 2, 0); near[:2] = body[:2]; return 1-.50*gaussian_filter(near.astype(float), 1.5)
def cut_in(o, m, q, right):
    l, fm, _ = stonework(right); body = m & (q != Fr); r = np.zeros_like(o); r[fm, :3] = up(l*fall(body))[fm]; r[fm, 3] = 255; r[body] = o[body]; return r
def alone(o, m, q): o = o.copy(); o[~(m & (q != Fr))] = 0; return o          # golden she lies on clouds, and they move: only she
def cut_toon(o, m, q, right, turn):          # in the ult the same stone is of light: violet, and color runs over whatever stands out
    l, fm, t = stonework(right); body = (o[..., 3] > 0) & ~(m & (q == Fr)); body |= m & (q != Fr); ink = (o[..., :3].astype(int).sum(-1) < 50) & ~(m & (q != Fr)); body &= ~(ink & ~grow(m & (q != Fr))); yy, xx = np.indices((H, W)); xx = xx+(280-W if right else 0); h = hue(xx/64.+yy/90.-turn)
    lev = np.floor(np.clip(t, 0, .999)*5)/4; V_ = np.array([(18, 7, 46), (40, 17, 98), (66, 30, 150), (92, 48, 196), (128, 84, 236)], float)[np.clip((t*5).astype(int), 0, 4)]; k = np.clip((t-.62)/.38, 0, 1)[..., None]; c = V_*(1-.75*k)+(h*.75+60)*.75*k; r = np.zeros_like(o); r[fm, :3] = np.clip(c*fall(body)[..., None]**.7, 0, 255)[fm]; r[fm, 3] = 255; e = fm & ~(np.roll(fm, 1, 0) & np.roll(fm, 1, 1) & np.roll(fm, -1, 1)); r[e, :3] = np.clip(h*.85+30, 0, 255)[e]; r[body] = o[body]; return r
if 'b' in WHAT:         # and without her
    for r in (0, 1): l, fm, _ = stonework(r); o = np.zeros((H, W, 4), 'uint8'); o[fm, :3] = up(l)[fm]; o[fm, 3] = 255; save(o, f'GHB{"LR"[r]}')
if 's' in WHAT:
    F = sorted(f for f in glob.glob(f'{SRC}/*.png') if '_id' not in f and os.path.basename(f)[0] not in 'XG' and os.path.basename(f)[1] != 'E' and os.path.basename(f)[:2] != 'LT'); S = {os.path.basename(f)[:-4]: small(f, 1.) for f in F}
    v = np.concatenate([c.mean(-1)[m] for k, (c, m) in S.items() if k in ('LA0', 'L50', 'RA0', 'RC0')]); lo, hi = np.percentile(v, 2), np.percentile(v, 98.5)
    for k, (c, m) in S.items():
        o, t = stone(c, m, lo, hi, W if k[0] == 'R' else 0); idp = f'{SRC}/{k}_id.png'
        if os.path.exists(idp) and k[0] != 'R':
            q = ids(idp); near = grow(grow(q == Ir)); z = m & (q == Ir); o[z, :3] = (255, 196, 40) if k[:2] != 'LE' else (255, 236, 120); z = m & (q == Bl) & near; o[z, :3] = (28, 8, 4); pupil(o, m & (q == Ir))
        if os.path.exists(idp): o = cut_in(o, m, ids(idp), k[0] == 'R')
        if k[:2] == 'LA': o = asleep(o, ids(idp), ((74, 80, 58), (98, 106, 78), (118, 124, 96)), (16, 15, 12))
        else: print('no ids', k)
        if k in ('L50', 'RC0'): a = o.copy(); a[~(m & (ids(idp) != Fr))] = 0; save(a, f'GHP{k[0]}')         # only her: what cracks off
        save(o, f'GH{k}')
    print(len(S), lo, hi)
if 'g' in WHAT:         # herself: gold and white. What she lies on stays stone
    from scipy.cluster.vq import kmeans2; ks = [f'{r}E{i}' for r in 'LR' for i in range(6)]+['LE6']+[f'LT{i}' for i in range(4)]; S = {k: small(f'{SRC}/G{k}.png', .9) for k in ks}; I_ = {k: ids(f'{SRC}/{k}_id.png') for k in ks}
    x = np.concatenate([np.clip(c*1.16, 0, 1)[m & (I_[k] != Fr)] for k, (c, m) in S.items()]); np.random.seed(2); sat = x[(x.max(1)-x.min(1)) > .5]; cc, _ = kmeans2(np.vstack([x, sat]), 40, minit='++', iter=25); v = np.concatenate([c.mean(-1)[m & (I_[k] == Fr)] for k, (c, m) in S.items()]); lo, hi = np.percentile(v, 2), np.percentile(v, 98.5)*1.25
    MORE = {f'L5{i}': f'G5{i}' for i in range(4)} | {f'RC{i}': f'GC{i}' for i in range(4)} | {f'RT{i}': f'GT{i}' for i in range(3)}; S |= {k: small(f'{SRC}/G{k}.png', .9) for k in MORE}; I_ |= {k: ids(f'{SRC}/{k}_id.png') for k in MORE}
    for k, (c, m) in S.items():
        o, _ = stone(c, m, lo, hi, W if k[0] == 'R' else 0); q = I_[k]; z = m & (q != Fr); y = np.clip(c*1.16, 0, 1); g = cc[((y[..., None, :]-cc)**2).sum(-1).argmin(-1)]*255; g = g+(g-g.mean(-1, keepdims=True))*.15; o[z, :3] = np.clip(g, 0, 255)[z]
        ed = z & (q != Ma) & (q != Bo) & grow(m & (q == Fr)); o[ed, :3] = (o[ed, :3]*.35).astype('uint8'); z = m & grow(q == Ir) & ((q != Bl) if k[:2] == 'LT' else True) & (k[:2] == 'LE' or k == 'LT3'); o[z, :3] = (236, 150, 20); z = m & (q == Bl) & grow(grow(q == Ir)) & (k[:2] != 'LE'); o[z, :3] = (24, 6, 4); z = m & (q == Ir); o[z, :3] = (255, 246, 150); save(alone(o, m, q), f'GH{MORE.get(k, k)}')
if 'w' in WHAT:         # across the open picture, once
    for i in range(8): c, m = small(f'/tmp/reel2/F{i}.png', .9, 132, 132); v = c.mean(-1)[m]; o, _ = stone(c, m, np.percentile(v, 3), np.percentile(v, 98)); save(o, f'GHSW{i}')
if 'x' in WHAT:
    LEV = {}
    for r in (0, 1):
        pool = {}
        for i in range(0, 8, 3): p = f'{SRC}/X{"LR"[r]}{i}.png'; c, m = small(p, 1.1); q = ids(p.replace('.png', '_id.png')); l = gaussian_filter(c.max(-1)*m, .55)/np.maximum(gaussian_filter(m.astype(float), .55), .1); [pool.setdefault(a, []).append(l[m & (q == a)]) for a in range(8)]
        for a, v in pool.items(): v = np.concatenate(v); len(v) and LEV.__setitem__((a, r > 0), (np.percentile(v, 4), np.percentile(v, 97)))
        for i in range(8): k = f'X{"LR"[r]}{i}'; save(cut_toon(toon(k, i, 8, r*W), small(f'{SRC}/{k}.png', 1.1)[1], ids(f'{SRC}/{k}_id.png'), r > 0, i/8), 'GH'+k)
if 'a' in WHAT:         # she comes: one picture for every tic, 427 dots wide (arrive.py)
    from scipy.cluster.vq import kmeans2; ks = [f'{r}E{i}' for r in 'LR' for i in range(6)]+['LE6']+[f'LT{i}' for i in range(4)]; S = {k: small(f'{SRC}/G{k}.png', .9) for k in ks}; I_ = {k: ids(f'{SRC}/{k}_id.png') for k in ks}
    x = np.concatenate([np.clip(c*1.16, 0, 1)[m & (I_[k] != Fr)] for k, (c, m) in S.items()]); np.random.seed(2); sat = x[(x.max(1)-x.min(1)) > .5]; cc, _ = kmeans2(np.vstack([x, sat]), 40, minit='++', iter=25); ref = np.percentile(x.mean(-1), 70); F = sorted(glob.glob('/tmp/ar/A*.png')); c, m = small('/tmp/ar/A060.png', .9, 427, 200); gain = 1.14*ref/np.percentile(c[m].mean(-1), 70); print('gain', gain); tot = 0
    for f in F:
        c, m = small(f, .9, 427, 200); o = np.zeros((200, 427, 4), 'uint8')
        y = np.clip(c[m]*gain, 0, 1); g = cc[((y[:, None]-cc)**2).sum(-1).argmin(-1)]*255; g = g+(g-g.mean(-1, keepdims=True))*.15; o[m, :3] = np.clip(g, 0, 255); o[m, 3] = 255; n = os.path.basename(f)[1:4]
        im = Image.fromarray(o); im = im.quantize(64, method=Image.FASTOCTREE); im.save(f'{G}/GHA{n}.png', optimize=True); tot += os.path.getsize(f'{G}/GHA{n}.png')
    print(len(F), 'pictures', tot//1024, 'KB')
if 'y' in WHAT:         # golden, on her way into the ring, and in it
    from scipy.cluster.vq import kmeans2; ks = [f'{r}E{i}' for r in 'LR' for i in range(6)]+['LE6']+[f'LT{i}' for i in range(4)]; S = {k: small(f'{SRC}/G{k}.png', .9) for k in ks}; I_ = {k: ids(f'{SRC}/{k}_id.png') for k in ks}
    x = np.concatenate([np.clip(c*1.16, 0, 1)[m & (I_[k] != Fr)] for k, (c, m) in S.items()]); np.random.seed(2); sat = x[(x.max(1)-x.min(1)) > .5]; cc, _ = kmeans2(np.vstack([x, sat]), 40, minit='++', iter=25)
    for k in [f'LM{i:02d}' for i in range(1, 15)]+[f'LB{i}' for i in range(4)]+['LD0', 'LD1']+[f'LA{i}' for i in range(3)]+[f'RM{i}' for i in range(1, 8)]+[f'RA{i}' for i in range(3)]:
        c, m = small(f'{SRC}/G{k}.png', .9); q = ids(f'{SRC}/{k}_id.png'); o = np.zeros((H, W, 4), 'uint8'); z = m & (q != Fr); y = np.clip(c*1.16, 0, 1); g = cc[((y[..., None, :]-cc)**2).sum(-1).argmin(-1)]*255; g = g+(g-g.mean(-1, keepdims=True))*.15; o[z, :3] = np.clip(g, 0, 255)[z]; o[z, 3] = 255
        ed = z & (q != Ma) & (q != Bo) & grow(m & (q == Fr)); o[ed, :3] = (o[ed, :3]*.35).astype('uint8'); e = m & (q == Ir); z = m & (q == Bl) & grow(grow(e)); o[z, :3] = (28, 8, 4); o[e, :3] = (255, 232, 110); o = cut_in(o, m, q, k[0] == 'R'); save(asleep(o, q, ((190, 116, 30), (224, 150, 44), (240, 178, 74)), (58, 28, 8)) if k[:2] == 'LA' else o, f'GHY{k}')
# ---- the round (snake.py): a picture for every tic, both halves of it at once. Each is ten dots wider than the bar's own, towards the gun: her head
# hangs out over it
def strip_ids(p):
    im = Image.open(p).convert('RGBA'); w = im.width//280; out = []
    for x in (0, 150): im.crop((x*w, 0, (x+W)*w, im.height)).save('/tmp/half_id.png'); out.append(ids('/tmp/half_id.png'))
    im.crop((130*w, 0, 150*w, im.height)).resize((W*w, im.height)).save('/tmp/half_id.png'); q = np.full((H, 280), -1); q[:, :W] = out[0]; q[:, 150:] = out[1]; mid = np.asarray(im.crop((130*w, 0, 150*w, im.height)), float)/255; h, ww = mid.shape[:2]; fy = h//H; z = mid[:H*fy].reshape(H, fy, 20, w, 4).transpose(0, 2, 1, 3, 4).reshape(H, 20, -1, 4)
    lab = ((z[..., None, :3]-CL)**2).sum(-1).argmin(-1); cnt = np.stack([((lab == k) & (z[..., 3] > .5)).sum(-1) for k in range(8)], -1).astype(float); cnt[..., Ir] *= 2.4; cnt[..., Bl] *= 1.6; q[:, 130:150] = cnt.argmax(-1); return q
def real_eye(q, m):          # a stray dot of gold on her neck is no eye
    from scipy.ndimage import label; L_, n_ = label(m & (q == Ir), np.ones((3, 3))); q = q.copy()
    for i in range(1, n_+1):
        if (L_ == i).sum() < 4: q[L_ == i] = Be
    return q
def round_(golden):
    SN = os.environ.get('SN', '/tmp/snk'); tot = n = 0
    if golden:
        from scipy.cluster.vq import kmeans2; ks = [f'{r}E{i}' for r in 'LR' for i in range(6)]+['LE6']+[f'LT{i}' for i in range(4)]; S = {k: small(f'{SRC}/G{k}.png', .9) for k in ks}; I_ = {k: ids(f'{SRC}/{k}_id.png') for k in ks}
        x = np.concatenate([np.clip(c*1.16, 0, 1)[m & (I_[k] != Fr)] for k, (c, m) in S.items()]); np.random.seed(2); sat = x[(x.max(1)-x.min(1)) > .5]; cc, _ = kmeans2(np.vstack([x, sat]), 40, minit='++', iter=25)
    else: v = np.concatenate([c.mean(-1)[m] for k in ('S', 'T0') for c, m in (small(f'{SN}/S{k}.png', 1., 280, H), )]); lo, hi = np.percentile(v, 2), np.percentile(v, 98.5)
    for f in sorted(glob.glob(f'{SN}/{"G" if golden else "S"}*.png')):
        if f.endswith('_id.png') or not os.path.exists(f'{SN}/S{os.path.basename(f)[1:-4]}_id.png'): continue
        k = os.path.basename(f)[1:-4]; C, M = small(f, .9 if golden else 1., 280, H); Q = real_eye(strip_ids(f'{SN}/S{k}_id.png'), M)
        for r in (0, 1):
            sl = slice(0, W) if not r else slice(150, 280); ex = slice(130, 140) if not r else slice(140, 150); part = []
            if not (M[:, 0 if not r else 140:140 if not r else 280]).any(): continue          # nothing of her there: the bare bar
            for z_ in (sl, ex):
                c, m, q = C[:, z_], M[:, z_], Q[:, z_]
                if golden: o = np.zeros((*m.shape, 4), 'uint8'); y = np.clip(c*1.16, 0, 1); g = cc[((y[..., None, :]-cc)**2).sum(-1).argmin(-1)]*255; g = g+(g-g.mean(-1, keepdims=True))*.15; o[m, :3] = np.clip(g, 0, 255)[m]; o[m, 3] = 255; eye, pup, lids = (255, 232, 110), (28, 8, 4), (((190, 116, 30), (224, 150, 44), (240, 178, 74)), (58, 28, 8))
                else: o, _ = stone(c, m, lo, hi, 0); eye, pup, lids = (255, 196, 40), (28, 8, 4), (((74, 80, 58), (98, 106, 78), (118, 124, 96)), (16, 15, 12))
                e = m & (q == Ir); z = m & (q == Bl) & grow(grow(e)); o[z, :3] = pup; o[e, :3] = eye
                if not golden and e.any(): pupil(o, e)
                if z_ is sl:
                    if k == 'S' and not golden: p_ = alone(o, m, q); save(asleep(p_, q, *lids) if r == 0 else p_, f'GKP{"LR"[r]}')          # what cracks off her
                    o = alone(o, m, q) if golden else cut_in(o, m, q, r == 1)
                    if k == 'S' and r == 0: o = asleep(o, q, *lids)
                part.append(o)
            o = np.concatenate(part if not r else part[::-1], 1); name = f'G{"J" if golden else "K"}{"LR"[r]}{k}'; save(o, name); tot += os.path.getsize(f'{G}/{name}.png'); n += 1
    print(n, 'pictures of her round', 'in gold' if golden else 'in stone', tot//1024, 'KB')
if 'k' in WHAT: round_(False)
if 'j' in WHAT: round_(True)
if 'o' in WHAT:         # what lay on her (oldbar.py). Its eyes are open
    C, M = small('/tmp/mk/old.png', 1.05, 280, H); im = np.asarray(Image.open('/tmp/mk/old_id.png').convert('RGBA'), float)/255; h, w = im.shape[:2]; fy, fx = h//H, w//280; z = im[:H*fy, :280*fx].reshape(H, fy, 280, fx, 4).transpose(0, 2, 1, 3, 4).reshape(H, 280, -1, 4); eye = ((z[..., 0] > .5) & (z[..., 3] > .5)).mean(-1) > .40
    l = C.mean(-1); lo, hi = np.percentile(l[M], 2), np.percentile(l[M], 98.8)
    for r in (0, 1):
        sl = slice(0, 140) if not r else slice(140, 280); c, m, e = C[:, sl], M[:, sl], eye[:, sl] & M[:, sl]; o, t = stone(c, m, lo, hi, 100 if r else 0)
        if e.any(): b = np.clip((c.mean(-1)-.35)/.5, 0, 1)[..., None]; k = np.array((120, 8, 6))*(1-b)+np.array((255, 58, 24))*b; o[e, :3] = np.clip(k, 0, 255)[e]
        save(o, f'GNOLD{"LR"[r]}')
