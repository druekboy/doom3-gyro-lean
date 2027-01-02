"""CONFRONT at 256 by 240: what it all stands on. A few strong colours, hard edges, and black where there is nothing. tiles.py static-dir"""
import sys, os, numpy as np; from PIL import Image
O = sys.argv[1]+'/textures/glean/rg'; rng = np.random.default_rng(1987)
hx = lambda c: np.array([int(c[i:i+2], 16) for i in (0, 2, 4)], float)
def save(n, a): a = np.clip(a, 0, 255).astype('uint8'); Image.fromarray(a).quantize(24, method=Image.Quantize.FASTOCTREE if a.shape[2] == 4 else Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(f'{O}/{n}.png', optimize=True)
BAY = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]])/16.
def dith(h, w): return np.tile(BAY, (h//4+1, w//4+1))[:h, :w]
def steps(v, cols): h, w = v.shape; c = np.array([hx(q) for q in cols]); i = np.clip(np.floor(np.clip(v, 0, .999)*(len(c)-1)+dith(h, w)).astype(int), 0, len(c)-1); return c[i]
# stones, close to each other, and black between them. They fit together at every side
def stones(w, h, nx, ny, cols, squash=1., gap=1.1, seed=0, jit=.33, flat=.0):
    r = np.random.default_rng(seed); P = np.array([((i+.5+(j % 2)*.5+r.uniform(-jit, jit))*w/nx, (j+.5+r.uniform(-jit, jit))*h/ny) for j in range(ny) for i in range(nx)]); y, x = np.mgrid[0:h, 0:w]+.5
    D = []
    for px, py in P: dx = (x-px+w/2) % w-w/2; dy = (y-py+h/2) % h-h/2; D.append((np.hypot(dx, dy*squash), dx, dy))
    d = np.array([q[0] for q in D]); o = np.argsort(d, 0); a, b = np.take_along_axis(d, o[:1], 0)[0], np.take_along_axis(d, o[1:2], 0)[0]; dx = np.take_along_axis(np.array([q[1] for q in D]), o[:1], 0)[0]; dy = np.take_along_axis(np.array([q[2] for q in D]), o[:1], 0)[0]
    R_ = w/nx*.62; e = (b-a)/2; tone = r.uniform(-.10, .10, len(P))[o[0]]; v = .52-.46*dx/R_-.62*dy/R_+tone; fac = np.floor((np.arctan2(dy, dx)+r.uniform(0, 6, len(P))[o[0]])/1.05) % 3*.10-.1          # cut, not round
    v = v+fac*(1-flat); v = np.where(e < gap+1.1, v-.30, v); im = steps(np.clip(v, 0.02, 1), cols); im[e < gap] = 0; return im
ROCK = dict(A=('201804', '5c4408', '94741c', 'd0b048'), C=('240400', '701408', 'b43414', 'f07c38'), D=('04202c', '0c6c84', '50b4c0', 'e8f8f8'), H=('180008', '5c0c1c', '98283c', 'd87878'))
save('RGROKA', stones(64, 64, 4, 4, ROCK['A'], 1.05, seed=3)); save('RGROKC', stones(64, 64, 4, 4, ROCK['C'], 1.2, seed=5)); save('RGROKD', stones(64, 64, 4, 4, ROCK['D'], 1.0, seed=8)); save('RGROKH', stones(64, 48, 5, 4, ROCK['H'], 1.3, seed=13, gap=1.))
# what lies on top: 8 dots of it, and below it hangs down raggedly
def lip(n, cols, h=10, hang=(3, 6), w=64, tip=None, blades=False, seed=1):
    r = np.random.default_rng(seed); a = np.zeros((h, w, 4)); prof = np.zeros(w); x = 0
    while x < w: k = r.integers(3, 7); prof[x:x+k] = r.integers(*hang); x += k
    for x in range(w):
        b = int(4+prof[x])
        for y in range(min(b, h)):
            t = (y/b); c = cols[min(len(cols)-1, int(t*len(cols)+((x*7+y*5) % 4)/5.))]; a[y, x] = (*hx(c), 255)
        if b < h: a[b, x] = (0, 0, 0, 255)
        if tip: a[0, x] = (*hx(tip), 255) if (x*5) % 7 < 5 else (0, 0, 0, 0)
    save(n, a)
lip('RGLIPA', ('b8f838', '58d818', '189808', '085008'), 11, seed=2, tip='e8ff80'); lip('RGLIPC', ('ffe0a0', 'f8b050', 'c06018'), 8, (1, 4), seed=3); lip('RGLIPD', ('ffffff', 'ffffff', 'c8f0ff', '60c0e0'), 11, seed=4); lip('RGLIPH', ('ffb0a0', 'f04858', 'a01030', '500818'), 11, (1, 6), seed=6, tip='ffe0c8')
# a hedge: tufts of pointed leaves, one row before the other, and black where no light gets in
def hedge(n, w, h, cols, rows, seed, L0=10, every=12):
    r = np.random.default_rng(seed); a = np.zeros((h, w, 4)); y, x = np.mgrid[0:h, 0:w]+.5; a[14:, :, 3] = 255
    for j in range(rows):
        cy = L0+1+j*(h-L0-2)/max(1, rows-1)
        for i in range(w//every):
            cx = i*every+(j % 2)*every/2+r.uniform(-1.5, 1.5); c_ = cy+r.uniform(-1, 1)
            for deg in (-172, -8, -146, -34, -116, -62, -90):
                t = np.radians(deg+r.uniform(-7, 7)); L = L0*(1.05 if deg in (-146, -34) else .9)+r.uniform(-1, 1); dx = (x-cx+w/2) % w-w/2; dy = y-c_; u = dx*np.cos(t)+dy*np.sin(t); v = -dx*np.sin(t)+dy*np.cos(t); v = v*(1 if np.cos(t) >= 0 else -1)-.035*u*u*abs(np.cos(t)); q = np.clip(u/L, 0, 1); W = 2.5*np.sin(np.pi*np.clip(q*.9+.08, 0, 1))**.8
                out_ = (u > 0) & (u < L+1) & (np.abs(v) < W+1); m = (u > 0) & (u < L) & (np.abs(v) < W); a[out_] = (0, 0, 0, 255)
                for lo, hi, c in ((-9, -.2, cols[0] if j < rows-1 or rows == 1 else cols[1]), (-.2, 1.1, cols[1]), (1.1, 9, cols[2])): a[m & (v >= lo) & (v < hi)] = (*hx(c), 255)
    save(n, a)
hedge('RGHEDG', 96, 30, ['98f028', '28b010', '0c6008'], 3, 11); hedge('RGHEDF', 96, 46, ['2c8c14', '146408', '083c04'], 4, 12, 13, 16)
# trunks behind it
a = np.zeros((32, 64, 3))
for x in range(64):
    k = (x*37 % 11)/11; c = [hx('040c02'), hx('1c3408'), hx('3c5c10'), hx('0c1c04')][(x*5//3+x//7) % 4]; a[:, x] = c*(.6+.5*k)
    a[(np.arange(32)*3+x*5) % 13 == 0, x] *= .4
save('RGSTEM', a)
# the mountains far off: white, and they end below in dots
w, h = 128, 44; a = np.zeros((h, w, 4)); y, x = np.mgrid[0:h, 0:w]
for cx, top, wide in ((38, 4, .62), (86, 0, .70)):
    e = top+np.abs(x-cx)*(.95+.12*np.sin(x*1.7))*wide/.66+2*np.sin(x*.9)+1.5*np.sin(x*2.3); m = y > e; lit = np.where(x < cx+3*np.sin(y*.8), .95, .45)-.5*(y-e)/h; c = steps(np.clip(lit, 0, 1), ('404850', '8890a0', 'd0d8e0', 'ffffff')); m &= (1-(y-22)/22.) > dith(h, w); a[m, :3] = c[m]; a[m, 3] = 255
save('RGPEAK', a)
# water: still, and as it falls
for k in range(4):
    a = np.zeros((16, 64, 3)); a[:] = hx('1848e8'); y, x = np.mgrid[0:16, 0:64]; u = np.sin((x+k*4)*2*np.pi/32)*1.2+np.sin((x-k*8)*2*np.pi/16)*.6; a[np.abs(y-1.5-u) < 1] = hx('ffffff'); a[np.abs(y-3-u) < .8] = hx('88c8ff'); a[(y > 6) & ((x*3+y*7+k*3) % 41 == 0)] = hx('5888ff'); save(f'RGSEA{k}', a[:12] if 0 else a)
r = np.random.default_rng(4); w, h = 64, 64; y, x = np.mgrid[0:h, 0:w]; v = np.zeros((h, w)); q = 0          # strands, each at its own height, and every one has a white tip
while q < w:
    k = int(r.integers(3, 7)); k = min(k, w-q); o = r.integers(0, 32); per = 32; t = ((y[:, q:q+k]-o+np.abs(x[:, q:q+k]-q-k/2+.5)*1.6) % per)/per; v[:, q:q+k] = t**1.5; v[:, q] *= .25; q += k
a = steps(np.clip(v*.97, 0, .99), ('081850', '103c98', '2878d8', '60b8f8')); a[v > .955] = hx('e8f8ff'); save('RGCASC', a)
# what hangs in hell, far behind: strings and sinew, hardly to be seen
r = np.random.default_rng(66); w, h = 96, 96; y, x = np.mgrid[0:h, 0:w]; v = np.zeros((h, w))
for k in range(5): a_, b_, p = r.integers(1, 4), r.integers(1, 3), r.uniform(0, 6); v += np.abs(np.sin(2*np.pi*(a_*x/w+b_*y/h)+p+1.3*np.sin(2*np.pi*(y/h*(k % 2+1)-x/w*(k % 3))+p)))**7
v = np.clip(v*.62-.38, 0, 1)*1.5; save('RGWEBH', steps(np.clip(v, 0, .99), ('000000', '240008', '500412', '780a18')))
for k in range(4): y, x = np.mgrid[0:24, 0:64]; u = np.sin((x+k*16)*2*np.pi/64)*2+np.sin((x*2-k*16)*2*np.pi/64); v = np.clip(.5+.35*np.sin((x+k*16)*2*np.pi/32+y*.5)+.3*np.sin(y*.9-k*np.pi/2+x*2*np.pi/64*3), 0, 1); a = steps(v, ('801000', 'd83800', 'ff8810', 'ffe850')); a[np.abs(y-1.5-u*.5) < 1.1] = hx('ffffa0'); save(f'RGLAVA{k}', a)
# steel plate, and the edge that one walks on
y, x = np.mgrid[0:32, 0:64]; v = np.full((32, 64), .45); px, py = x % 32, y % 16; v[(px == 0) | (py == 0)] = .95; v[(px == 31) | (py == 15)] = .02; v[(px > 0) & (py > 0) & (px < 31) & (py < 15)] = .34; v[(px-3)**2+(py-3)**2 < 2] = .9; v[(px-28)**2+(py-3)**2 < 2] = .9; v[(px > 8) & (px < 23) & (py > 5) & (py < 11)] = .25; v[(px > 8) & (px < 23) & (py == 11)] = .8; save('RGPLAT', steps(v, ('101828', '384c68', '7088a8', 'd0e0f0'))); save('RGPLTW', steps(v, ('181818', '888888', 'd0d0d0', 'ffffff')))
y, x = np.mgrid[0:8, 0:32]; a = np.zeros((8, 32, 3)); a[:] = hx('586880'); a[0] = hx('ffffff'); a[1] = hx('c0d0e0'); a[7] = 0; a[2:6][((x+y) % 16 < 8)[2:6]] = hx('f8b800'); a[2:6][((x+y) % 16 >= 8)[2:6]] = hx('181820'); save('RGDEKB', a)
print(sum(os.path.getsize(f'{O}/{f}') for f in os.listdir(O)))
