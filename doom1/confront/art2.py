"""CONFRONT: what the other zones need. art2.py static-dir"""
import sys; src = open('/home/claude/uz/rg/art.py').read(); exec(src.split('# ---- what flies')[0]); a_ = src.index("STEEL = ["); exec(src[a_:src.index('for k in range(2):          # a football')])
from scipy.ndimage import gaussian_filter as gf
rng = np.random.default_rng(1988)
def fb(h, w, s, o=4, wrap=True):
    r = sum(gf(rng.normal(size=(h, w)), s/2**i, mode='wrap' if wrap else 'nearest')*(s/2**i)/2**i for i in range(o)); return (r-r.mean())/r.std()
# ---- the height of a thing, and lit from above left: bumps (x, y, z, r) that run into each other
def bumps(w, h, B, soft=.35):
    y, x = np.mgrid[0:h, 0:w]+.5; z = np.zeros((h, w))-99; 
    for bx, by, bz, r in B:
        d = (x-bx)**2+(y-by)**2; q = np.where(d < r*r, bz+np.sqrt(np.maximum(r*r-d, 0)), -99); k = r*soft; m = np.clip(.5+.5*(q-z)/k, 0, 1); z = np.where(np.maximum(q, z) < -50, -99, np.where((q > -50) & (z > -50), z*(1-m)+q*m+k*m*(1-m), np.maximum(q, z)))
    return z
def light(z, L=(-.45, -.72, .55)):
    m = z > -50; q = np.where(m, z, np.where(m, z, 0).min()); gy, gx = np.gradient(gf(q, .8)); n = np.stack([-gx, -gy, np.ones_like(q)], -1); n /= np.linalg.norm(n, axis=2, keepdims=True); L = np.array(L)/np.linalg.norm(L); return m, n @ L
def toon(w, h, z, cols, rim='14040a', tex=0., s=3):
    m, l = light(z); t = .5+.5*l+tex*fb(h, w, s, 3); a = out(w, h); put(a, m, step([hx(c) for c in cols], np.clip(t, 0, .999))); e = m & ~(np.roll(m, 1, 0) & np.roll(m, -1, 0) & np.roll(m, 1, 1) & np.roll(m, -1, 1)); a[e, :3] = hx(rim); return a, m
# ---- snow on a rock, and trees full of it
a = out(128, 20); xs = np.arange(128); yy, xx = np.mgrid[0:20, 0:128]; top = 3+1.2*np.sin(xs/128*2*math.pi*3)+.8*np.sin(xs/128*2*math.pi*7+1); low = 11+2.6*np.sin(xs/128*2*math.pi*5+2)+2*np.sin(xs/128*2*math.pi*11); m = (yy > top[None]) & (yy < low[None]); put(a, m, step([hx(c) for c in ('ffffff', 'f0f8ff', 'd4e8f8', 'a4c8e4', '6c98c0')], np.clip((yy-top[None])/(low-top)[None]+.06*fb(20, 128, 2), 0, .999))); save('RGSNOW', a)
for k, (w, h) in enumerate(((84, 150), (64, 112))):
    a = out(w, h); a[int(h*.8):, w//2-3:w//2+3] = (*hx('2c2420'), 255); pts = []
    for L in range(9):
        y0 = h*(.06+.088*L); hw = w*.5*(.16+.84*(L+1)/9)
        for _ in range(60+28*L):
            u = rng.uniform(-1, 1); X = w/2+u*hw; Y = y0+abs(u)*h*.085+rng.uniform(0, h*.05); pts.append((Y+abs(u)*6, X, Y, u))
    for _, X, Y, u in sorted(pts):
        l = rng.integers(4, 10); sn = rng.random() < .52-.25*abs(u); c = hx(rng.choice(('ffffff', 'e4f2fc', 'bcdcf0') if sn else ('173038', '1e4048', '2a5458', '0f2028'))); d = 1 if u > 0 else -1
        for q in range(l): i, j = int(Y+q*.42), int(X+d*q); (0 <= i < h and 0 <= j < w) and a.__setitem__((i, j), (*c, 255)); (not sn and 0 <= i+1 < h and 0 <= j < w) and a.__setitem__((i+1, j), (*(c*.7), 255))
    save(f'RGPINE{k}', a)
# ---- water that falls. It is moved by the game
a = np.zeros((128, 64, 4)); a[..., 3] = 255; n = gf(rng.normal(size=(128, 64)), (9, 1.1), mode='wrap'); n /= n.std(); n2 = gf(rng.normal(size=(128, 64)), (3, .8), mode='wrap'); n2 /= n2.std(); a[..., :3] = step([hx(c) for c in ('0c3a52', '125470', '1a7090', '2a90b0', '50b4cc', '9cdce8', 'e8faff')], np.clip(.40+.17*n+.08*n2, 0, .999)); save('RGFALL', a)
# ---- stones that come down
for k in range(4):
    r = np.random.default_rng(3); B = [(20, 20, 0, 13)]+[(20+11*math.cos(t+k*math.pi/2), 20+11*math.sin(t+k*math.pi/2), r.uniform(-2, 5), r.uniform(5, 9)) for t in np.arange(0, 6.2, .75)]; a, m = toon(40, 40, bumps(40, 40, B, .2), ('2a100c', '4e1e14', '7c3420', 'a8502c', 'cc7c44', 'eab070'), '120604', .05, 1.6); save(f'RGROCK{k}', a)
# ---- what holds a gate shut: an eye behind steel
for k in range(3):
    n = 52; a = out(n, n); x, y = grid(n, n); d = np.maximum(np.abs(x), np.abs(y)); put(a, d < 25, metal(.50-.35*y/26+np.where(d > 22, np.where(x+y < 0, .25, -.25), 0), (.84, .94, 1.0))); put(a, (d < 26) & (d >= 25), hx('08090c')); put(a, d < 17, hx('0a0c10')); r = np.hypot(x, y); put(a, r < 16, metal(.35-.02*y, (.8, .9, 1)))
    c = [('3a0808', '8c1410', 'e03818'), ('5a0c08', 'c82414', 'ff8a30'), ('7c1408', 'ff5820', 'ffe070')][k]; put(a, r < 12, hx(c[0])); put(a, r < 9.5, hx(c[1])); put(a, np.hypot(x+1, y+1) < 6, hx(c[2])); put(a, np.hypot(x+3, y+3.5) < 2, np.array((255, 255, 255.))); rivets(a, [(4, 4), (46, 4), (4, 46), (46, 46), (25, 3), (25, 47), (3, 25), (47, 25)]); save(f'RGNODE{k}', a)
a = out(28, 18); x, y = grid(28, 18); put(a, (np.abs(x) < 13) & (np.abs(y) < 8), metal(.62-.05*y, (.9, .95, 1))); put(a, (np.abs(x) < 14) & (np.abs(y) < 9) & ((np.abs(x) >= 13) | (np.abs(y) >= 8)), hx('0a0a0e')); put(a, (np.abs(x) < 5) & (y > 2), hx('ff4030')); put(a, (np.abs(x) < 2.5) & (y > 3), hx('fff0d0')); save('RGPOST', a)
# ---- sacs. Something is in them
for k in range(3):
    g = (0, 1.2, 2.4)[k]; B = [(28, 36, 0, 17+g), (28, 24-g, 0, 11+g*.6), (18, 47, -2, 9), (39, 47, -2, 9), (28, 50, 0, 10)]; z = bumps(56, 60, B, .6); a, m = toon(56, 60, z, ('2a0620', '521038', '86184c', 'ba2c58', 'e05868', 'ffa890'), '14020e', .05, 2); x, y = grid(56, 60); v = np.abs(np.sin(np.arctan2(y-4, x)*4+np.hypot(x, y)*.25)) > .955; put(a, m & v, hx('3c0a34')); r = np.hypot(x/1.0, (y-3)/1.2); q = m & (r < 9+g); a[q, :3] = a[q, :3]*.35+ramp([hx('ffd070'), hx('ff7030'), hx('9c1838')], r/(9+g))[q]*.65; put(a, m & (np.hypot(x+2, y-2) < 3+k*.4), hx('240414')); save(f'RGSAC{k}', a)
# ---- and the heart of it all
H = 176
for k in range(4):
    g = (0, 3, 6.5, 3)[k]; c = H/2; R = np.random.default_rng(66); B = [(c-16, c-2, 0, 46+g), (c+24, c-8, -4, 38+g), (c+2, c+30, 2, 40+g*.8), (c-4, c+52, -3, 24+g*.6), (c-34, c-22, 4, 24+g), (c+34, c+16, 2, 26+g*.5)]
    for x0, y0, dx, dy, r in ((c-24, c-40, -10, -46, 13), (c+4, c-42, 8, -50, 16), (c+36, c-34, 30, -44, 11), (c+52, c-4, 40, -14, 9), (c-52, c-4, -38, 6, 9)):
        for q in np.arange(0, 1.01, .07): B.append((x0+dx*q+4*math.sin(q*5), y0+dy*q, -6, r*(1-.12*q)+g*.3*math.sin(q*6+k)))
    z = bumps(H, H, B, .30); th = [(c-16+46*math.cos(t), c+46*math.sin(t)) for t in (.3, 1.5, 2.6, 3.9, 5.2)]
    y, x = np.mgrid[0:H, 0:H]+.5; n = gf(np.random.default_rng(5).normal(size=(H, H)), 7); n /= n.std(); vein = np.abs(np.sin(x*.055+n*1.6+y*.02))*1.; vn = np.abs(np.sin(y*.05-n*1.9+x*.03)); z = np.where(z > -50, z+2.6*np.exp(-(vein/.10)**2)+2*np.exp(-(vn/.09)**2), z)
    a, m = toon(H, H, z, ('1c0418', '3c0828', '660c34', '941838', 'c02c3c', 'e05048', 'f88868', 'ffc8a0'), '100208', .035, 2); vv = m & ((vein < .09) | (vn < .075)); a[vv, :3] = a[vv, :3]*.45+np.array((96, 40, 150.))*.55; save(f'RGHEART{k}', a)
for k in range(4):          # the eye in it. 0: shut
    w, h = 76, 52; a = out(w, h); x, y = grid(w, h); o_ = (0, .35, .72, 1)[k]; lid = np.sqrt(np.maximum(0, 1-(x/33)**2)); rr = np.hypot(x/35, y/24); put(a, rr < 1, step([hx(c) for c in ('e05048', 'b02840', '7c1438', '4c0a2c', '240418')], np.clip((1-rr)*2.2, 0, .999))); op = np.abs(y) < lid*19*o_; op &= rr < .93
    r = np.hypot(x, y); put(a, op, ramp([hx('fffbe0'), hx('ffd840'), hx('ff7418'), hx('c01c08'), hx('5c0404')], r/32)); put(a, op & (np.abs(x) < 3.6*np.sqrt(np.maximum(0, 1-(y/20)**2))+.6), hx('12020a')); put(a, op & (np.hypot(x+8, y+7) < 3), np.array((255, 255, 255.)))
    if k == 0: put(a, (np.abs(y-2*np.cos(x/33*1.5)+1) < 1.6) & (np.abs(x) < 31), hx('14020a'))
    save(f'RGEYE{k}', a)
print(sum(os.path.getsize(f'{O}/{f}') for f in os.listdir(O)), len(os.listdir(O)))
