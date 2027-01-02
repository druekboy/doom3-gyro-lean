"""CYBERTRON: 2099: what spins, burns and lies about; and the name. art.py npy-dir static-dir"""
import sys, glob, importlib.util; I, S = sys.argv[1:3]; sys.argv = ['x', S]; src = open('/home/claude/uz/rg/art.py').read(); exec(src.split('# ---- what flies')[0]); O = f'{S}/textures/glean/cy'; os.makedirs(O, exist_ok=True)
K = .32; out_, grid_ = out, grid
def dots(n): m = max(3, round(n*K)); return m+1 if (m % 2 == 0) == (n % 2 == 1 or n in (18, 22, 34, 46, 50)) else m
def out(w, h): return out_(dots(w), dots(h))
def grid(w, h): x, y = grid_(dots(w), dots(h)); return x/K, y/K
def rot(x, y, t): return x*math.cos(t)+y*math.sin(t), -x*math.sin(t)+y*math.cos(t)
# the ones that were photographed: four ways, the left one is the right one turned round
for n, k in (('grunt', 'G'), ('hulk', 'H'), ('brain', 'B'), ('mom', 'M'), ('dad', 'D'), ('kid', 'K'), ('tank', 'T'), ('enf', 'E')):
    F = {os.path.basename(f)[len(n):-4]: np.load(f) for f in glob.glob(f'{I}/{n}[SEN][0-3].npy')}; keys = sorted(F); al = np.concatenate([F[q] for q in keys], 1); w = F[keys[0]].shape[1]; Z = dict(G=.345, H=.31, B=.31, M=.36, D=.36, K=.40, T=.34, E=.34)[k]
    n_, h_ = len(keys), al.shape[0]; w2, h2 = round(w*Z), round(h_*Z); small = []
    for i in range(n_):          # dots of theirs: how much of each of ours they cover, and with what
        p = al[:, i*w:i*w+w].astype(float); A = p[..., 3:]/255; pre = np.dstack([p[..., :3]*A, p[..., 3:]]); r = np.dstack([np.asarray(Image.fromarray(pre[..., j].astype('float32')).resize((w2, h2), Image.BOX)) for j in range(4)]); r[..., :3] /= np.maximum(r[..., 3:]/255, .01); small.append(r)
    al = np.concatenate(small, 1); g_ = al[..., :3].mean(2, keepdims=True); m_ = al[..., 3] > 112; b_ = g_+(al[..., :3]-g_)*1.35; lo, hi = np.percentile(g_[m_], (4, 97)); b_ = np.clip((b_-lo*.55)*(235/(hi-lo*.55)), 0, 255)
    px = b_[m_].astype('uint8')[None]; pal = Image.fromarray(px).quantize(9, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert('RGB'); q = np.zeros(al.shape, 'uint8'); q[m_, :3] = np.asarray(pal)[0]; q[m_, 3] = 255
    for i, key in enumerate(keys): Image.fromarray(q[:, i*w2:i*w2+w2]).save(f'{O}/CY{k}{key}.png', optimize=True)
# rings in rings: they turn against each other
for k in range(6):
    a = out(46, 46); x, y = grid(46, 46); r = np.hypot(x, y); th = np.arctan2(y, x); t = k/6*2*math.pi
    for i, (R0, c, c2) in enumerate(((21, 'ff3cc0', '8c0c60'), (15, '40e8ff', '0c6c90'), (9, 'ffe040', 'a06808'))): s = 1 if i % 2 else -1; m = np.abs(r-R0-1.3*np.sin(th*3+s*t)) < 1.9; put(a, m, hx(c)); put(a, m & (np.cos(th*3+s*t*2) < -.1), hx(c2))
    put(a, r < 4+1.2*math.sin(t), hx('ffffff')); save(f'CYS{k}', a)
for k in range(4):          # squares in squares
    a = out(50, 50); x, y = grid(50, 50)
    for i, (h, c) in enumerate(((20, 'ff9020'), (14.5, '30ff90'), (9, 'ff40ff'))): u, v = rot(x, y, (k/4*math.pi/2)*(1 if i % 2 == 0 else -1)+i*.3); d = np.maximum(np.abs(u), np.abs(v)); m = np.abs(d-h*.84) < 1.9; put(a, m, hx(c)); put(a, m & (u+v > h*.7), hx(c)*.5)
    u, v = rot(x, y, k/4*math.pi/2); put(a, np.maximum(np.abs(u), np.abs(v)) < 3.6, np.array((255, 255, 255.))); save(f'CYQ{k}', a)
for k in range(4):          # what the hunters throw
    a = out(18, 18); x, y = grid(18, 18); u, v = rot(x, y, k*math.pi/8); r = np.hypot(x, y); m = ((np.abs(u) < 1.5) | (np.abs(v) < 1.5)) & (r < 8.4); put(a, m, hx(('ffe040', 'ff6020', 'ff40c0', '40e8ff')[k])); put(a, r < 3, np.array((255, 255, 255.))); save(f'CYX{k}', a)
for k in range(3):          # and the tanks
    a = out(22, 22); x, y = grid(22, 22); r = np.hypot(x, y); put(a, r < 10, hx(('ff8020', 'ffe040', 'ff40c0')[k])); put(a, r < 7.6, hx('200804')); put(a, r < 5.6, hx(('ffe040', 'ffffff', 'ffe040')[k])); save(f'CYO{k}', a)
for s in range(3):          # mines: three kinds, and they come in the colour of the wall (so they are white)
    for k in range(2):
        a = out(34, 34); x, y = grid(34, 34); g = (.9, 1.05)[k]
        d = [(np.abs(x)+np.abs(y))/15, np.maximum(np.abs(x)*.94+np.abs(y)*.50, np.abs(y)*1.0)/13.5, np.minimum(np.maximum(np.abs(x)/15, np.abs(y)/4.2), np.minimum(np.maximum(np.abs(y)/15, np.abs(x)/4.2), (np.abs(x)+np.abs(y))/11))][s]/g
        put(a, d < 1, np.array((210, 210, 210.))); put(a, d < .74, np.array((70, 70, 78.))); put(a, d < .46, np.array((255, 255, 255.)) if k else np.array((170, 170, 176.))); save(f'CYP{s}{k}', a)
n = 96; x, y = grid(n, n); r = np.hypot(x, y)/(n/2); g = np.clip(1-r, 0, 1)**2.2*255; Image.fromarray(np.dstack([g, g, g]).astype('uint8')).convert('P', palette=Image.Palette.ADAPTIVE, colors=40).save(f'{O}/CYGLOW.png', optimize=True)
a = out(33, 33); x, y = grid(33, 33); r = np.hypot(x, y); put(a, (np.abs(r-11) < 1.3) & (np.abs(np.abs(np.arctan2(y, x))*180/math.pi % 90-45) > 14), np.array((255, 255, 255.))); put(a, ((np.abs(x) < 1) & (np.abs(y) > 5) & (np.abs(y) < 16)) | ((np.abs(y) < 1) & (np.abs(x) > 5) & (np.abs(x) < 16)), np.array((255, 255, 255.))); put(a, r < 1.6, np.array((255, 255, 255.))); save('CYAIM', a)
def dotted(n, rows, c): save(n, np.array([[(*c, 255) if q == '#' else (20, 8, 24, 255) if q == 'o' else (0, 0, 0, 0) for q in r] for r in rows], float))
dotted('CYDEAD', ('..#######..', '.#########.', '.##oo#oo##.', '.##oo#oo##.', '.####o####.', '..#######..', '#..#o#o#..#', '##.......##', '..##...##..', '....###....', '..##...##..', '##.......##', '#.........#'), (255, 255, 255))
N_ = {'0': ('###', '#.#', '#.#', '#.#', '###'), '1': ('.#.', '##.', '.#.', '.#.', '###'), '2': ('###', '..#', '###', '#..', '###'), '3': ('###', '..#', '.##', '..#', '###'), '4': ('#.#', '#.#', '###', '..#', '..#'), '5': ('###', '#..', '###', '..#', '###')}
for k in range(1, 6): dotted(f'CYN{k}', ['.'.join(N_[d][r] for d in f'{k}000') for r in range(5)], (255, 255, 255))
# the name: letters cut out of plate, and one cut goes through all of them. Fill and edge apart, each in a colour of its own
from PIL import ImageDraw
def plate(word, w, h, t, gap, lean=0):
    W_ = len(word)*(w+gap)+8+lean; im = Image.new('L', (W_, h+4)); d = ImageDraw.Draw(im); q = 4
    for n, ch in enumerate(word):
        x = 3+n*(w+gap); R_ = lambda a, b, c, e: d.rectangle((x+a, 2+b, x+c-1, 2+e-1), fill=255); P_ = lambda *p: d.polygon([(x+a, 2+b) for a, b in p], fill=255); m = h//2; k = t//2
        if ch == 'C': R_(0, q, t, h-q); R_(q, 0, w, t); R_(q, h-t, w, h); P_((0, q), (q, 0), (t, t)); P_((0, h-q-1), (q, h-1), (t, h-t))
        if ch == 'Y': P_((0, 0), (t, 0), (w//2+k, m), (w//2-k-1, m+2)); P_((w-1, 0), (w-t-1, 0), (w//2-k-1, m), (w//2+k, m+2)); R_(w//2-k, m, w//2+k+(t % 2), h)
        if ch == 'B': R_(0, 0, t, h); R_(0, 0, w-q, t-1); R_(0, m-k, w-q+1, m+k); R_(0, h-t+1, w-q, h); R_(w-t, q-1, w, m-k); R_(w-t, m+k, w, h-q+1); P_((w-q-1, 0), (w-1, q), (w-t, t)); P_((w-q-1, h-1), (w-1, h-q-1), (w-t, h-t))
        if ch == 'E': R_(0, 0, t, h); R_(0, 0, w, t); R_(0, m-k, w-5, m+k); R_(0, h-t, w, h)
        if ch == 'R': R_(0, 0, t, h); R_(0, 0, w-q, t); R_(w-t, q, w, m); R_(0, m-k, w-q, m+k); P_((w-q-1, 0), (w-1, q), (w-t, t)); P_((w//2-k, m), (w//2+k, m), (w-1, h-1), (w-t-2, h-1))
        if ch == 'T': R_(0, 0, w, t); R_(w//2-k, 0, w//2+k+(t % 2), h)
        if ch in 'O0': R_(0, q, t, h-q); R_(w-t, q, w, h-q); R_(q, 0, w-q, t); R_(q, h-t, w-q, h); P_((0, q), (q, 0), (t, t)); P_((w-1, q), (w-q-1, 0), (w-t, t)); P_((0, h-q-1), (q, h-1), (t, h-t)); P_((w-1, h-q-1), (w-q-1, h-1), (w-t, h-t))
        if ch == 'N': R_(0, 0, t, h); R_(w-t, 0, w, h); P_((0, 0), (t, 0), (w-1, h-1), (w-t-1, h-1))
        if ch == '2': R_(0, 0, w-q, t); R_(w-t, q, w, m); R_(q, m-k, w-q+1, m+k); R_(0, m, t, h); R_(0, h-t, w, h); P_((w-q-1, 0), (w-1, q), (w-t, t))
        if ch == '9': R_(0, q, t, m); R_(q, 0, w-q, t); R_(w-t, q, w, h-q); R_(q, m-k, w, m+k); R_(0, h-t, w-q, h); P_((0, q), (q, 0), (t, t)); P_((w-1, q), (w-q-1, 0), (w-t, t)); P_((w-1, h-q-1), (w-q-1, h-1), (w-t, h-t))
    f = np.asarray(im) > 0; f = f.copy(); f[2+h*5//8:2+h*5//8+2] = False
    if lean: f = np.array([np.roll(r, int(lean*(1-y/len(f)))) for y, r in enumerate(f)])
    e = np.zeros_like(f)
    for a in (-1, 0, 1):
        for b in (-1, 0, 1): e |= np.roll(np.roll(f, a, 0), b, 1)
    return f, e & ~f
def white(n, m): a = np.zeros((*m.shape, 4)); a[m] = 255; save(n, a)
f, e = plate('CYBERTRON', 24, 28, 7, 3); white('CYNAMEF', f); white('CYNAMEE', e)
f, e = plate('2099', 17, 20, 5, 3, 6); a = np.zeros((*f.shape, 4)); put(a, e, hx('e01020')); y = np.mgrid[0:f.shape[0], 0:f.shape[1]][0]; put(a, f, hx('ffe020')); put(a, f & (y > 14), hx('ff9010')); save('CYYEAR', a)
# him, dot by dot: mostly head, flat colours, and the visor apart (it is never the same colour). Three ways to look, stand and two steps
INK = dict(L=hx('58f048'), G=hx('18b028'), g=hx('0c6c1c'), T=hx('ffb070'), K=hx('a8a8b8'), k=hx('606478'), B=hx('b05a20'), V=hx('ffffff'))
TOP = dict(S=('...LLL...', '..LLLLL..', '.LVVVVVL.', '.LVVVVVL.', '..LLLLL..', '...TTT...', '.GGGGGGG.', 'TGGgGgGGT', 'TGGGGGGGT', 'T.GGGGG.T'),
           N=('...LLL...', '..LLLLL..', '.LLLLLLL.', '.LLLLLLL.', '..gLLLg..', '...ggg...', '.GGGGGGG.', 'TGkkkkkGT', 'TGkVVVkGT', 'T.kkkkk.T'),
           E=('...LLL...', '..LLLLL..', '..LLLVVV.', '..LLLVVV.', '..LLLLL..', '...gTT...', '..GGGG...', '.kGGTGG..', '.kGGTGG..', '..GGTTT..'))
LEG = dict(S=(('..KK.KK..', '..KK.KK..', '..KK.KK..', '.BBB.BBB.'), ('..KK.KK..', '..KK.KK..', '..BB.KK..', '.....BBB.'), ('..KK.KK..', '..KK.KK..', '..KK.BB..', '.BBB.....')),
           E=(('...KKK...', '...KKK...', '...KKK...', '...BBBB..'), ('...KKK...', '..KK.KK..', '.KK...KK.', '.BB...BBB'), ('...KKK...', '...KKKK..', '..BB.KK..', '.....BBB.')))
def him(n, rows):
    a = np.zeros((len(rows), 9, 4)); v = a.copy()
    for y, r in enumerate(rows):
        for x, q in enumerate(r):
            if q != '.': (v if q == 'V' else a)[y, x] = (*INK[q], 255)
    save('CYR'+n, a); save('CYV'+n, v)
for w_ in 'SNE':
    for k in range(3): him(f'{w_}{k}', TOP[w_]+LEG['E' if w_ == 'E' else 'S'][k])
him('H', TOP['S'][:8])
print(sum(os.path.getsize(f'{O}/{f}') for f in os.listdir(O)), len(os.listdir(O)))
