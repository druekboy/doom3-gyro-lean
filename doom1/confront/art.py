"""The run and gun: what Doom has no picture of. art.py static-dir. Everything here is drawn by this file; the rest the game takes out of the player's own WAD"""
import sys, os, math, importlib.util, numpy as np; from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import gaussian_filter
S = sys.argv[1]; O = f'{S}/textures/glean/rg'; os.makedirs(O, exist_ok=True); rng = np.random.default_rng(1987)
hx = lambda h: np.array([int(h[i:i+2], 16) for i in (0, 2, 4)], float)
def save(n, a): Image.fromarray(np.clip(a, 0, 255).astype('uint8')).quantize(48, method=Image.Quantize.FASTOCTREE).save(f'{O}/{n}.png', optimize=True) if a.shape[2] == 4 else Image.fromarray(a).save(f'{O}/{n}.png', optimize=True)
def ramp(c, t): c = np.array(c, float); t = np.clip(t, 0, .9999)*(len(c)-1); i = t.astype(int); f = (t-i)[..., None]; return c[i]*(1-f)+c[np.minimum(i+1, len(c)-1)]*f
def step(c, t): c = np.array(c, float); return c[np.clip((t*len(c)).astype(int), 0, len(c)-1)]
def grid(w, h): y, x = np.mgrid[0:h, 0:w]; return x+.5-w/2, y+.5-h/2
def out(w, h): return np.zeros((h, w, 4))
def put(a, m, c): a[m, :3] = c[m] if np.ndim(c) == 3 else c; a[m, 3] = 255
# ---- what flies
for nm, rim, rim2 in (('A', 'ff2c6c', '98083c'), ('B', '30e4ff', '0a62c8'), ('C', '50ff40', '0c7810')):          # their bullets: a white core, and a rim that breathes
    for k in range(4):
        a = out(14, 14); x, y = grid(14, 14); r = np.hypot(x, y); R = (5.2, 5.9, 6.6, 5.9)[k]
        put(a, r < R, hx(rim2)); put(a, r < R-1.1, hx(rim)); put(a, r < R-2.2, np.array((255, 190, 214.) if nm == 'A' else (190, 255, 255.) if nm == 'B' else (210, 255, 170.))); put(a, r < R-3, np.array((255, 255, 255.))); save(f'RGORB{nm}{k}', a)
a = out(7, 7); x, y = grid(7, 7); r = np.hypot(x, y); put(a, r < 3.3, hx('f0a820')); put(a, r < 2.5, hx('ffe878')); put(a, r < 1.6, hx('ffffff')); save('RGSHOTR', a)
a = out(13, 8); x, y = grid(13, 8); r = np.hypot(x/1.75, y); put(a, r < 3.6, hx('d86a10')); put(a, r < 2.8, hx('ffc040')); put(a, np.hypot((x-1.5)/1.6, y) < 1.9, hx('fffbe0')); save('RGSHOTM', a)
a = out(11, 11); x, y = grid(11, 11); r = np.hypot(x, y); put(a, r < 5.3, hx('c81808')); put(a, r < 4.3, hx('ff5418')); put(a, np.hypot(x+.8, y+.8) < 2.6, hx('ffb040')); put(a, np.hypot(x+1, y+1) < 1.3, hx('fff4d0')); save('RGSHOTS', a)
a = out(60, 9); x, y = grid(60, 9); e = np.clip((30-np.abs(x))/5, 0, 1); put(a, np.abs(y) < 4.2*e, hx('1470e0')); put(a, np.abs(y) < 3.1*e, hx('50d8ff')); put(a, np.abs(y) < 1.7*e, hx('ffffff')); save('RGSHOTL', a)
for k in range(4):
    a = out(20, 20); x, y = grid(20, 20); th = np.arctan2(y, x)-k*math.pi/2; r = np.hypot(x, y); w = r+1.6*np.sin(th*3+r*.8)
    put(a, w < 8.6, hx('a81808')); put(a, w < 7, hx('f05810')); put(a, w < 5, hx('ffb428')); put(a, np.hypot(x-1.2*math.cos(k*1.57), y-1.2*math.sin(k*1.57)) < 2.6, hx('fff6c8')); save(f'RGSHOTF{k}', a)
# ---- metal, as Doom lights it: from above, and somebody has been at it with a hammer
STEEL = ['0e0f13', '1f2128', '343842', '4d525e', '6c727e', '9298a2', 'c2c6cc']
def metal(t, tint=(1, 1, 1), noise=.05): t = t+rng.normal(size=t.shape)*noise; return step([hx(c)*np.array(tint) for c in STEEL], np.clip(t, 0, .999))
def rivets(a, pts, tint=(1, 1, 1)):
    for x, y in pts: a[y:y+2, x:x+2, :3] = hx('1a1c22'); a[y, x, :3] = hx('b8bcc4')*np.array(tint); a[y:y+2, x:x+2, 3] = 255
for k in range(2):          # a football with wings
    a = out(44, 24); x, y = grid(44, 24); b = (np.abs(x)/17)**2+(y/7.4)**1.9 if False else np.abs(x/17.5)**2.1+np.abs(y/7.6)**2; wy = -5 if k == 0 else 4
    for s in (-1, 1): m = (np.abs(y-wy*(np.abs(x)-8)/10) < 2.6-np.abs(np.abs(x)-14)*.10) & (np.sign(x) == s) & (np.abs(x) > 8) & (np.abs(x) < 22); put(a, m, hx('d8dce4') if k == 0 else hx('8a90a0'))
    m = b < 1; put(a, m, metal(.80-.085*(y+7.6)*.62+.10*np.exp(-((y+4)/1.5)**2), (1., .62, .50))); put(a, m & (b > .80), hx('240c0a')); put(a, m & (np.abs(x) < 4.5) & (b < .8), hx('f4c83c')); put(a, m & (np.abs(x) < 3) & (np.abs(y) < 3.4), hx('a81c14')); put(a, m & (np.abs(x) < 1) & (np.abs(y) < 2.4), hx('fff0c0')); save(f'RGCAPS{k}', a)
def housing(n, tint):
    a = out(n, n); x, y = grid(n, n); h = n/2; d = np.maximum(np.maximum(np.abs(x), np.abs(y)), (np.abs(x)+np.abs(y))*.74); put(a, d < h-.5, metal(.50-.30*y/h*.8+np.where(d > h-3, np.where(y+x < 0, .28, -.28), 0), tint)); put(a, (d < h) & (d >= h-1), hx('0b0b0e')); return a, x, y, d, h
for k in range(4):          # a box in the wall. 0 is shut, 3 wide open
    a, x, y, d, h = housing(44, (.86, .92, .84)); g = k/3*11; m = d < h-6; put(a, m, metal(.60-.022*(y+12), (.8, .86, .78))); put(a, m & (np.abs(y) < g+1), hx('060608')); z = m & (np.abs(y) < g)
    if k: gl = np.exp(-(x/9)**2-(y/8)**2); q = z & (gl > .12); put(a, q, ramp([hx('3a0806'), hx('c82010'), hx('ffa030'), hx('fff4c0')], gl))
    put(a, m & (np.abs(np.abs(y)-g-.8) < .9), hx('c8ccd0') if k else hx('101014')); rivets(a, [(4, 4), (38, 4), (4, 38), (38, 38), (21, 2), (21, 40)]); save(f'RGBOX{k}', a)
for nm, n, tint in (('T', 48, (1, .94, .88)), ('U', 76, (1, .78, .74))):          # a cannon in the wall; the big one is the wall's own
    for k in range(3):
        a, x, y, d, h = housing(n, tint); r = np.hypot(x, y); q = h*.64; put(a, r < q+2, hx('08080a')); put(a, r < q, metal(.34-.02*y*24/h, tint)); g = (0, .5, 1)[k]*q
        if k < 2: m = (r < q-1) & (np.abs(x) > g); put(a, m, metal(.66-.3*y/h+np.where(np.abs(np.abs(x)-g) < 1.4, -.45, 0), tint))
        else: put(a, r < q*.62, metal(.58-.5*(x+y)/h, tint)); put(a, r < q*.28, hx('3c0a08')); put(a, r < q*.20, hx('ff5a28'))
        e = n-6; rivets(a, [(4, 4), (e, 4), (4, e), (e, e), (n//2-1, 3), (n//2-1, n-5)], tint); save(f'RG{nm}{k}', a)
    w, t = int(n*.62), int(n*.24)//2*2; a = out(w, t); x, y = grid(w, t); m = np.abs(y) < t/2-1.5; put(a, m, metal(.74-.55*np.abs(y+t*.16)/(t/2)*1.1, tint)); m = (x > w/2-t*.55); put(a, m & (np.abs(y) < t/2-.4), metal(.60-.7*(y/t), tint)); put(a, (x > w/2-t*.55) & (x < w/2-t*.55+1.2), hx('08080a')); put(a, (np.abs(np.abs(y)-t/2+1.2) < .7) & (x < w/2-t*.55), hx('0a0a0d')); put(a, (np.abs(x-w*.1) < .8) & (np.abs(y) < t/2-1.5), hx('101015')); save(f'RG{nm}GUN', a)
# ---- letters that fall out
def letter(c, n): f = ImageFont.truetype('/usr/share/fonts/opentype/inter/Inter-Black.otf', n); im = Image.new('L', (40, 40)); ImageDraw.Draw(im).text((20, 20), c, 255, font=f, anchor='mm'); return np.asarray(im)
for c, col in zip('SMLFRB', ('e02818', '3a62d8', '18b0e0', 'f07818', '2aa83a', 'a83ad0')):
    for k in range(2):
        a = out(32, 24); x, y = grid(32, 24); b = np.abs(x/15.5)**2.6+np.abs(y/10)**2.6; cc = hx(col); put(a, b < 1, hx('1a1008')); put(a, b < .84, hx('ffd24a') if k == 0 else hx('fff4b8')); put(a, b < .58, ramp([cc*1.25, cc, cc*.5], (y+9)/18)); L = letter(c, 17)[8:32, 4:36] > 120; put(a, np.roll(np.roll(L, 1, 0), 1, 1), cc*.25); put(a, L, np.array((255, 255, 255.))); save(f'RGTAG{c}{k}', a)
# ---- a flash, and a ring after it
for k in range(4):
    n = (34, 44, 52, 58)[k]; a = out(n, n); x, y = grid(n, n); r = np.hypot(x, y); th = np.arctan2(y, x); R = n/2*(.62+.36*np.abs(np.cos(th*4+.4))**3)
    if k < 2: put(a, r < R, hx('ffd870')); put(a, r < R*.82, np.array((255, 255, 255.)))
    else: put(a, (r < n/2-1) & (r > n/2-(6, 3)[k-2]) & ((np.floor(th*9) % 3 > 0) | (k == 2)), hx(('ffe9a0', 'd87020')[k-2]))
    save(f'RGPOP{k}', a)
# ---- what beats in the wall
for k in range(3):
    a = out(72, 72); x, y = grid(72, 72); r = np.hypot(x, y); th = np.arctan2(y, x); R = (30, 32, 34)[k]; n = gaussian_filter(np.random.default_rng(5).normal(size=(72, 72)), 2.4); n /= n.std(); v = np.abs(np.sin(th*5+r*.22+n*.5))
    put(a, r < R+1.5*np.sin(th*7), hx('28040c')); t = np.clip(1-r/R, 0, 1); put(a, r < R-2+1.5*np.sin(th*7), step([hx('3c0614'), hx('6c0a22'), hx('981030'), hx('c81c34'), hx('ee4838'), hx('ff9040')], np.clip(t*1.15+.10*n-.16*(v > .93)+.05*k, 0, .999)))
    e = np.hypot(x/1., y/.72); put(a, e < 12+k, hx('200208')); put(a, e < 10.5+k, ramp([hx('fffbe0'), hx('ffd840'), hx('ff6a18'), hx('c01808')], e/(10.5+k))); put(a, (np.abs(x) < 2.1) & (np.abs(y) < 7.4), hx('14020a')); a[22:25, 28:32] = (255, 255, 255, 255); save(f'RGCORE{k}', a)
# ---- the jungle. Leaves, over and over: dark ones first
def leaves(a, pts, size, cols, spread=1.2):          # pts: (x, y, how light)
    h, w = a.shape[:2]
    for x0, y0, t in pts:
        an = rng.uniform(0, math.pi*2); l = size*rng.uniform(.7, 1.3); c = hx(cols[int(np.clip(t+rng.normal()*.09, 0, .999)*len(cols))])
        for q in np.arange(0, l, .7):
            wd = math.sin(math.pi*min(1, (q+1)/l))*l*.20*spread; px, py = x0+math.cos(an)*q, y0+math.sin(an)*q*.75+q*q*.02
            for s in np.arange(-wd, wd+.1, .7): X, Y = int(px-math.sin(an)*s) % w, int(py+math.cos(an)*s); (0 <= Y < h) and a.__setitem__((Y, X), (*(c*(1.16 if s < -.2 else .92)), 255))
def canopy(nm, w, h, cols, size, n, wave, up=True):
    a = out(w, h); xs = np.arange(w); pro = h*(.52+wave*(np.sin(xs/w*2*math.pi*2+1)*.5+np.sin(xs/w*2*math.pi*5)*.3+np.sin(xs/w*2*math.pi*11+2)*.2)); pts = []
    for X in range(w): e = int(pro[X]); a[:e, X] = (*hx(cols[0]), 255)
    for _ in range(n): X = rng.integers(0, w); d = rng.random()**.8; Y = pro[X]*d+rng.uniform(-2, 5); k = max(0, Y/pro[X]); pts.append((X, Y, .12+.75*k**2.2*(.6+.4*math.sin(X/17))))
    pts.sort(key=lambda p: p[1]+rng.uniform(-9, 9)); leaves(a, pts, size, cols)
    save(nm, a if up else a[::-1])
canopy('RGLEAF1', 512, 110, ['0b1715', '10211c', '152c23', '1b3829', '23462f'], 9, 3600, .34)
canopy('RGLEAF2', 512, 92, ['060d0b', '0a1712', '0f2219', '163020', '204228', '2e5830'], 13, 2300, .42)
canopy('RGBUSH1', 512, 96, ['0b1715', '11241d', '183226', '1f4030', '2a5038'], 10, 3000, .30, False)
a = out(128, 20); xs = np.arange(128); gh = 7+2*np.sin(xs/128*2*math.pi*3)+1.5*np.sin(xs/128*2*math.pi*8)          # the turf on top of the earth
for X in range(128): a[6:6+int(gh[X]), X] = (*hx('1e4420'), 255)
for _ in range(420): X = rng.integers(0, 128); l = rng.integers(3, 8); u = rng.random() < .62; c = hx(('2e6428', '42843a', '5ea444', '8cc458')[min(3, int(abs(rng.normal())*1.5))]); [a.__setitem__(((8-q if u else 9+q) % 20, (X+int(q*rng.choice((-.3, 0, .3)))) % 128), (*(c*(1 if u else .62)), 255)) for q in range(l)]
save('RGTURF', a)
a = out(128, 14)          # the rim of a rock
n = gaussian_filter(rng.normal(size=(14, 128)), 1.6, mode='wrap'); n /= n.std(); yy, xx = np.mgrid[0:14, 0:128]; e = 3+1.5*np.sin(xx/128*2*math.pi*6)+n[7][None, :]*.9; m = (yy > e) & (yy < 12+n); put(a, m, ramp([hx('ffd9a0'), hx('d08a4a'), hx('8c4a28'), hx('3e1a12')], np.clip((yy-e)/9+n*.08, 0, 1))); save('RGRIM', a)
a = out(64, 16); x, y = grid(64, 16); put(a, np.ones((16, 64), bool), metal(.52-.045*y+.0*x, (1, 1, 1.05), .03)); put(a, y < -6, hx('c8ccd4')); put(a, y > 6, hx('0c0d10')); put(a, (np.abs(x) > 31), hx('14161a')); haz = (y > -3) & (y < 3) & (np.abs(x) < 26); put(a, haz, np.where((((x+y) % 12) < 6)[..., None], hx('b8921c'), hx('1a1812'))); rivets(a, [(2, 5), (59, 5)]); save('RGDECK', a)
a = out(64, 16); n = gaussian_filter(rng.normal(size=(16, 64)), 1.8, mode='wrap'); n /= n.std(); yy, xx = np.mgrid[0:16, 0:64]; e = 2+1.6*np.sin(xx/64*2*math.pi*2)+n[4][None, :]*.8; dr = 11+3*np.sin(xx/64*2*math.pi*3+1)**3+n[9][None, :]; m = (yy > e) & (yy < dr); put(a, m, step([hx(c) for c in ('e89090', 'b84a5c', '8a2440', '5c1430', '340a20')], np.clip((yy-e)/12+n*.10, 0, .999))); save('RGFLESH', a)
for k in range(4):          # where the water begins
    a = out(64, 10); yy, xx = np.mgrid[0:10, 0:64]; e = 3+1.5*np.sin((xx/64*2+k/4)*2*math.pi)+.8*np.sin((xx/64*5-k/4)*2*math.pi); put(a, (yy > e), hx('1c5a78')); put(a, (yy > e) & (yy < e+2.2), hx('a8e4f0')); put(a, (yy >= e+2.2) & (yy < e+3.6), hx('4a9ab8')); save(f'RGWAVE{k}', a)
# ---- the name on the title. CONFRONT
sp = importlib.util.spec_from_file_location('c', '/home/claude/uz/wh/cabart.py'); CA = importlib.util.module_from_spec(sp); sp.loader.exec_module(CA)
im = CA.logo([('CONFRONT', 1)], CA.FONT['heavy'], ('ffd848', 'd82818', '', '18060a'), 420, 92, slant=-.05); q = np.asarray(im).astype(float).copy(); q[..., 3] = np.where(q[..., 3] > 120, 255, 0); save('RGLOGO', q)
print(sum(os.path.getsize(f'{O}/{f}') for f in os.listdir(O)), len(os.listdir(O)))
