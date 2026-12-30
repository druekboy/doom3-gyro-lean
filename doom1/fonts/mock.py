import sys, math, numpy as np
sys.path.insert(0, '/home/claude/uz/fonts')
from letters import glyph
from PIL import Image, ImageFilter, ImageDraw
from scipy.ndimage import binary_dilation as dil, gaussian_filter as blur, map_coordinates
W, H = 1280, 720; rng = np.random.default_rng(5)
BG = np.asarray(Image.open(sys.argv[1]).convert('RGB')).astype(float)
TEXT = [["You know you can", "keep hitting RESPAWN", "all you want."]]
grow = lambda a, k: np.kron(a, np.ones((k, k), a.dtype))
def over(im, a, col, x, y):                         # a: 0..1
    h, w = a.shape[:2]; x, y = int(x), int(y); x0, y0, x1, y1 = max(0, x), max(0, y), min(W, x+w), min(H, y+h)
    if x1 <= x0 or y1 <= y0: return
    s = a[y0-y:y1-y, x0-x:x1-x][..., None]; c = np.asarray(col, float)
    if c.ndim == 3: c = c[y0-y:y1-y, x0-x:x1-x]
    im[y0:y1, x0:x1] = im[y0:y1, x0:x1]*(1-s)+c*s
def add(im, a, col, x, y):
    h, w = a.shape; x, y = int(x), int(y); x0, y0, x1, y1 = max(0, x), max(0, y), min(W, x+w), min(H, y+h)
    if x1 <= x0 or y1 <= y0: return
    im[y0:y1, x0:x1] = np.minimum(255, im[y0:y1, x0:x1]+a[y0-y:y1-y, x0-x:x1-x][..., None]*np.asarray(col, float))
def layout(lines, gap=1, space=3, lead=12):         # every letter: which, where (in dots), when
    out = []; t = 0.; ws = []
    for j, l in enumerate(lines):
        x = 0; row = []
        for c in l:
            if c == ' ': x += space; t += 2.2; continue
            g = glyph(c); row.append((c, x, j*lead, t)); x += g.shape[1]+gap; t += 1.15 if c.islower() else .9
        out += [r+(j,) for r in row]; ws.append(x-gap)
    return out, ws, t
# --- 1: the visor. thin green light on the inside of the helmet, bent with it, and its reflection a little behind
def visor(f, lines):
    k = 4; let, ws, T = layout(lines); lay = np.zeros((H, W)); head = np.zeros((H, W)); y0 = 392; cur = None
    for c, x, y, t, j in let:
        a = f-10-t
        px, py = 60+x*k, y0+y*k
        if a < 0: continue
        g = glyph(c)
        if a < 3: g = rng.random(g.shape) < .5
        q = grow(g.astype(float), k); q = q*(.55 if (k > 2) else 1); m = np.zeros_like(q); m[:, :] = q; m[k-1::k] *= .45
        lay[py:py+q.shape[0], px:px+q.shape[1]] = np.maximum(lay[py:py+q.shape[0], px:px+q.shape[1]], m/.55*(1.0 if c.isupper() and a > 3 else .82))
        if a < 5: head[py:py+q.shape[0], px:px+q.shape[1]] += q
        cur = (px+q.shape[1]+k, py)
    if cur and f % 16 < 10: lay[cur[1]:cur[1]+7*k, cur[0]:cur[0]+4*k] = .9
    out = max(0, (f-FR+14)/14); lay *= 1-out; head *= 1-out
    yy, xx = np.mgrid[0:H, 0:W].astype(float); u = (xx-W/2)/(W/2); src = (yy-34*(1-u*u)+20-u*u*0, xx*.985+W*.0075+(yy-H/2)*u*.05)
    m = map_coordinates(lay, src, order=1); h = map_coordinates(head, src, order=1); im = BG.copy()
    im *= 1-.35*np.clip(blur(m, 14)*2.2, 0, 1)[..., None]
    add(im, np.roll(np.roll(blur(m, 1.2), 9, 0), 13, 1)*.20, (90, 255, 140), 0, 0)
    add(im, blur(m, 7)*.9, (30, 200, 80), 0, 0); over(im, np.clip(m, 0, 1), (120, 255, 150), 0, 0); add(im, h, (180, 200, 180), 0, 0)
    return im
# --- 2: the ammo counter's own red digits. They burst out of the box, and build words
def redglyph(g, k):
    b = dil(grow(np.pad(g, 1), 5), np.ones((3, 3), bool)); s = blur(b.astype(float), .9) > .5; h, w = s.shape
    y = np.mgrid[0:h, 0:w][0]/h; c = np.zeros((h, w, 3)); c[:] = (206, 22, 14); c = c*(1.2-.6*y)[..., None]
    up = s & ~np.roll(np.roll(s, 1, 0), 1, 1); dn = s & ~np.roll(np.roll(s, -1, 0), -1, 1); c[up] = (255, 120, 84); c[dn] = (74, 0, 0); o = dil(s, np.ones((3, 3)), iterations=1); c[o & ~s] = (18, 2, 2); return o.astype(float), c
def digits(f, lines):
    im = BG.copy(); let, ws, T = layout(lines, 2, 3, 11); k = 5; yb = 336; src = (1010, 640)
    boxes = max(0, min(1, (f-2)/6))*(1 if f < FR-14 else max(0, (FR-f)/14))
    if boxes > 0:                                            # its box is empty
        over(im, np.ones((68, 112))*boxes, (20, 9, 6), 962, 620); n = int(f/2); a, c = redglyph(glyph('01'[(n*7 % 5) % 2]), 4); over(im, a*boxes, c, 976, 624); a, c = redglyph(glyph('01'[(n*3 % 7) % 2]), 4); over(im, a*boxes, c, 1018, 624)
    gone = max(0, f-FR+16)
    for i, (c, x, y, t, j) in enumerate(let):
        a = f-6-t; tx, ty = W-56-ws[j]*k+x*k, yb+y*k
        if a < 0: continue
        g = glyph(c)
        if a < 9:                                            # on its way as noughts and ones
            u = a/9; u = u*u*(3-2*u); px, py = src[0]+(tx-src[0])*u, src[1]+(ty-src[1])*u-90*math.sin(math.pi*u); q, col = redglyph(glyph('01'[(i+int(f)//2) % 2]), 4); s = .45+.35*u
            q = np.asarray(Image.fromarray((q*255).astype(np.uint8)).resize((max(1, int(q.shape[1]*s)), max(1, int(q.shape[0]*s))), 0))/255.; col = np.asarray(Image.fromarray(col.astype(np.uint8)).resize((q.shape[1], q.shape[0]), 0)); over(im, q, col, px, py); continue
        q, col = redglyph(g, 4); 
        if a < 12: col = col+(255-col)*(12-a)/3
        if gone: d = max(0, gone-(i % 5)); ty += .7*d*d; q = q*max(0, 1-gone/16)
        over(im, q, col, tx, ty)
    return im
# --- 3: a scoreboard that lets itself down out of the frame. Lamps, and you see the dead ones too
STONE = None
def board(f, lines):
    global STONE
    im = BG.copy(); k = 6; let, ws, T = layout(lines, 1, 3, 10); cols = max(ws)+6; rows = 10*len(lines)+3; w, h = cols*k, rows*k; x0 = (W-w)//2; drop = min(1, f/9); drop = 1-(1-drop)**3+(.05*math.sin(f*1.1)*max(0, 1-f/22) if f > 7 else 0)
    if f > FR-10: drop = max(0, (FR-f)/10)
    y0 = int(-h-50+(h+50+0)*drop); fr = 22
    if STONE is None:                                        # the stone of the bar itself
        s = BG[588:612, 270:372]; tile = np.tile(s, (12, 12, 1)); STONE = tile
    p = np.ones((h+fr*2, w+fr*2)); yy, xx = np.mgrid[0:h+fr*2, 0:w+fr*2]; st = np.tile(BG[590:604, 200:330], (30, 12, 1))[:h+fr*2, :w+fr*2]; edge = np.minimum(np.minimum(xx, w+fr*2-1-xx), np.minimum(yy, h+fr*2-1-yy)); g = np.array((96, 104, 84.))*(.62+.5*blur(rng.random((h+fr*2, w+fr*2)) if False else NOISE[:h+fr*2, :w+fr*2], 2.2)[..., None]*1.0); g = np.round(g/14)*14; g[edge < 4] *= .55; g[(edge >= 4) & (edge < 8)] *= 1.35; g[(edge >= fr-6)] *= .5
    for cx, cy in ((11, 11), (w+fr*2-12, 11), (11, h+fr*2-12), (w+fr*2-12, h+fr*2-12)): r = np.hypot(xx-cx, yy-cy); g[r < 6] = (60, 58, 50); g[(r < 5) & (yy < cy)] = (170, 172, 150)
    over(im, p, g, x0-fr, y0-fr); over(im, np.ones((h, w)), (13, 7, 6), x0, y0)
    lit = np.zeros((rows, cols))
    for c, x, y, t, j in let:
        a = f-14-t
        if a < 0: continue
        g_ = glyph(c); cx = x+3+(max(ws)-ws[j])//2; lit[y+2:y+11, cx:cx+g_.shape[1]] = np.maximum(lit[y+2:y+11, cx:cx+g_.shape[1]], g_*(1.6 if a < 3 else 1.)*(1.15 if c.isupper() else .85))
        if a < 2: lit[2:, cx:cx+1] = np.maximum(lit[2:, cx:cx+1], .5)
    yy, xx = np.mgrid[0:k, 0:k]; dot = (np.hypot(xx-2.0, yy-2.0) < 2.4).astype(float); L = np.kron(lit, dot); dead = np.kron(np.ones((rows, cols)), dot)
    over(im, dead*.9, (46, 18, 12), x0, y0); over(im, np.clip(L, 0, 1), (255, 96, 24), x0, y0); add(im, blur(L, 5)*.8, (255, 70, 10), x0, y0); add(im, np.clip(L-1, 0, 1), (90, 160, 160), x0, y0)
    return im
NOISE = np.random.default_rng(3).random((900, 1400))
# --- 4: what he will be. Poison eats the letters into the glass, with a broad pen
def pen(g, k=6):
    h, w = g.shape; S = np.zeros((h*k+14, w*k+14), bool); P = [(j, i) for j in range(h) for i in range(w) if g[j, i]]; pts = set(P)
    im = Image.new('L', (S.shape[1], S.shape[0])); d = ImageDraw.Draw(im)
    for j, i in P:
        c = (i*k+8, j*k+8); any_ = False
        for dj, di in ((0, 1), (1, 0), (1, 1), (1, -1)):
            if (j+dj, i+di) in pts and not (dj and di and ((j+dj, i) in pts or (j, i+di) in pts)): d.line([c, ((i+di)*k+8, (j+dj)*k+8)], fill=255); any_ = True
        d.point(c, fill=255)
        if not any_ and len(P) == 1: d.rectangle([c[0]-2, c[1]-2, c[0]+2, c[1]+2], fill=255)
    s = np.asarray(im) > 0; nib = np.zeros((9, 9), bool)
    for q in range(-3, 4): nib[4-q, 4+q] = nib[4-q, min(8, 5+q)] = True
    return dil(s, nib)
def poison(f, lines):
    im = BG.copy(); let, ws, T = layout(lines, 1, 3, 11); k = 6; m = np.zeros((H, W)); hot = np.zeros((H, W)); drip = np.zeros((H, W)); y0 = 20; fade = 1 if f < FR-16 else max(0, (FR-f)/16)
    for i, (c, x, y, t, j) in enumerate(let):
        a = f-8-t
        if a < 0: continue
        q = pen(glyph(c)); px, py = (W-ws[j]*k)//2+x*k-8, y0+y*k; n = NOISE[py:py+q.shape[0], px:px+q.shape[1]]; seen = q & (blur(n, 1.6)*1.0 < .36+a*.035); R = slice(py, py+q.shape[0]), slice(px, px+q.shape[1])
        m[R] = np.maximum(m[R], seen); hot[R] = np.maximum(hot[R], (q & seen)*max(0, 1-a/16))
        if (i*7) % 5 < 2 and a > 6:                          # it runs
            col = [cc for cc in range(q.shape[1]) if q[:, cc].any()]; cc = col[(i*13) % len(col)]; b = np.where(q[:, cc])[0].max(); ln = min(12+(i*17) % 34, (a-6)*1.1); wd = 3; drip[py+b:py+b+int(ln), px+cc-1:px+cc-1+wd] = 1; drip[py+b+int(ln)-4:py+b+int(ln)+2, px+cc-2:px+cc+3] = 1
    m = np.maximum(m, drip)*fade; s = np.round(m*4)/4; dn = np.maximum(0, s-np.roll(np.roll(s, -2, 0), -2, 1)); up = np.maximum(0, s-np.roll(np.roll(s, 2, 0), 2, 1)); o = dil(s > .5, np.ones((3, 3)), iterations=2)
    yy = np.mgrid[0:H, 0:W][0]; im *= (1-.45*np.clip(blur(s, 16)*1.8, 0, 1))[..., None]; over(im, o*.9*fade, (12, 4, 18), 0, 0); c = np.zeros((H, W, 3)); c[:] = (96, 190, 30); c *= (1.15-.5*((yy-y0) % (11*k))/(11*k))[..., None]; over(im, s, c, 0, 0); over(im, up*.9, (222, 255, 110), 0, 0); over(im, dn*.9, (30, 84, 20), 0, 0); add(im, blur(s, 9)*.45, (90, 200, 30), 0, 0); add(im, hot*fade, (200, 200, 120), 0, 0)
    return im
# --- 5: a beam draws them. It starts at the horns of the bar, and never lifts
def beam(f, lines):
    im = BG.copy(); let, ws, T = layout(lines, 2, 4, 12); k = 5; S = Image.new('L', (W, H)); d = ImageDraw.Draw(S); D = Image.new('L', (W, H)); e = ImageDraw.Draw(D); y0 = 388; tip = None; out = max(0, (f-FR+12)/12)
    for i, (c, x, y, t, j) in enumerate(let):
        a = f-8-t
        if a < 0: continue
        g = glyph(c); px, py = 250+x*k, y0+y*k; pts = {(jj, ii) for jj in range(9) for ii in range(g.shape[1]) if g[jj, ii]}; segs = []
        for jj, ii in sorted(pts):
            for dj, di in ((0, 1), (1, 0), (1, 1), (1, -1)):
                if (jj+dj, ii+di) in pts and not (dj and di and ((jj+dj, ii) in pts or (jj, ii+di) in pts)): segs.append(((px+ii*k, py+jj*k), (px+(ii+di)*k, py+(jj+dj)*k)))
            if len(pts) and not any((jj+a_, ii+b_) in pts for a_ in (-1, 0, 1) for b_ in (-1, 0, 1) if a_ or b_): segs.append(((px+ii*k, py+jj*k), (px+ii*k+1, py+jj*k+1)))
        n = min(len(segs), int(a*6)+1)
        jit = (rng.random()-.5)*(.0 if a > 6 else 3); br = 255 if a < 5 else (235 if c.isupper() else 190)
        for p, q in segs[:n]: d.line([(p[0]+jit, p[1]), (q[0]+jit, q[1])], fill=int(br*(1-out)), width=2 if c.islower() else 3)
        for p, q in segs[:n:3]: e.ellipse([p[0]-1.5, p[1]-1.5, p[0]+1.5, p[1]+1.5], fill=int(255*(1-out)))
        if n < len(segs) or a < 2: tip = segs[n-1][1]
        if j == 0 and i == 0 or let[i-1][4] != j: d.line([(236, py-4), (236, py+9*k-4)], fill=int(120*(1-out)))
    d.line([(150, 548), (236, 500), (236, y0-6)], fill=int(120*(1-out)*min(1, f/8)))
    if tip: d.line([(150, 548), tip], fill=60); e.ellipse([tip[0]-4, tip[1]-4, tip[0]+4, tip[1]+4], fill=255)
    m = np.asarray(S)/255.; dd = np.asarray(D)/255.; im *= (1-.4*np.clip(blur(m, 16)*3, 0, 1))[..., None]; add(im, blur(m, 6)*1.6, (40, 120, 255), 0, 0); add(im, m, (120, 225, 255), 0, 0); add(im, blur(dd, .7), (255, 255, 255), 0, 0); return im
FR = 128
if __name__ == '__main__':
    import subprocess, wave
    want = sys.argv[2]; out = sys.argv[3]; LN = TEXT[0]; F = dict(a=visor, b=digits, c=board, d=poison, e=beam)[want]
    if out.endswith('.png'): Image.fromarray(np.clip(F(int(sys.argv[4]) if len(sys.argv) > 4 else 96, LN), 0, 255).astype(np.uint8)).save(out); sys.exit()
    p = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', '1280x720', '-r', '30', '-i', '-', '-c:v', 'libx264', '-crf', '16', '-pix_fmt', 'yuv420p', out], stdin=subprocess.PIPE)
    for f in range(FR+6): p.stdin.write(np.clip(F(f, LN) if f < FR else BG, 0, 255).astype(np.uint8).tobytes())
    p.stdin.close(); p.wait()
