"""Doom Zoom: how the machines look. Print, laminate, a door for coins, a sign with a tube behind it; and forty years on all of it.
Painted twice as fine as it is used. toys: pictures of toys.py"""
import math, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
from scipy.ndimage import gaussian_filter
S = 512; LW, LH = 256, 128
R = dict(side=(0, 0, 200, 464), low=(208, 0, 120, 156), panel=(208, 164, 120, 52), bezel=(208, 224, 120, 136), speak=(208, 368, 120, 28), top=(336, 0, 120, 168), back=(336, 176, 120, 280), inner=(464, 0, 16, 16), edge=(484, 0, 16, 16), ball=(464, 24, 24, 24), ball2=(488, 24, 24, 24), stick=(464, 56, 16, 16), under=(464, 80, 40, 40), b0=(464, 128, 20, 20), b1=(488, 128, 20, 20), b2=(464, 152, 20, 20), b3=(488, 152, 20, 20), but=(208, 404, 120, 40))
LIT = dict(mar=(0, 0, 240, 104), slot=(0, 108, 20, 18), slot2=(24, 108, 20, 18), white=(48, 108, 18, 18))
F = '/usr/share/fonts/'; FONT = dict(heavy=F+'opentype/inter/InterDisplay-BlackItalic.otf', block=F+'opentype/inter/Inter-Black.otf', serif=F+'truetype/dejavu/DejaVuSerif-BoldItalic.ttf', comic=F+'truetype/google-fonts/ofl/comicrelief/ComicRelief-Bold.ttf', cond=F+'truetype/liberation/LiberationSansNarrow-BoldItalic.ttf', old=F+'opentype/noto/NotoSerifCJK-Black.ttc', sans=F+'truetype/dejavu/DejaVuSans-Bold.ttf')
hx = lambda h: np.zeros(3) if not h else np.array([int(h[i:i+2], 16) for i in (0, 2, 4)], float)
def mix(a, b, t): return np.asarray(a, float)*(1-t)+np.asarray(b, float)*t
def fbm(h, w, s, rng, o=4):
    r = sum(gaussian_filter(rng.normal(size=(h, w)), s/2**i, mode='wrap')*(s/2**i)/2**i for i in range(o)); r -= r.mean(); return r/(r.std()+1e-9)
def ramp(stops, t): t = np.clip(t, 0, 1)*(len(stops)-1); i = np.minimum(t.astype(int), len(stops)-2); f = (t-i)[..., None]; q = np.array(stops, float); return q[i]*(1-f)+q[i+1]*f
def logo(lines, font, cols, w, h, line=None, deep=.05, slant=0., arch=0., edge=.035):
    """letters like on a van: a gradient with a horizon in it, light on their edges, and they stand out"""
    K = 3; W, H = w*K, h*K; m = Image.new('L', (W, H)); d = ImageDraw.Draw(m); n = len(lines); y = 0; tot = sum(t[1] for t in lines)
    for s, k in lines:
        hh = H*k/tot; f = ImageFont.truetype(font, int(hh*1.15)); b = d.textbbox((0, 0), s, font=f); t = Image.new('L', (b[2]-b[0]+4, b[3]-b[1]+4)); ImageDraw.Draw(t).text((2-b[0], 2-b[1]), s, 255, font=f)
        q = min(W*.90/t.width, hh*.80/t.height); t = t.resize((max(1, int(W*.90) if t.width*hh*.80/t.height > W*.62 else int(t.width*hh*.80/t.height)), max(1, int(hh*.80))), Image.LANCZOS); m.paste(t, ((W-t.width)//2, int(y+hh*.10)), t); y += hh
    a = np.asarray(m).astype(float)
    if slant or arch:
        from scipy.ndimage import map_coordinates; yy, xx = np.mgrid[0:H, 0:W].astype(float); u = (xx-W/2)/(W/2); z = 1+abs(slant)*2+abs(arch); a = map_coordinates(a, [H/2+(yy-H/2)*z+arch*H*(u*u-.5)+slant*u*H*z, W/2+(xx-W/2)*1.04], order=1)
    g = a > 128; e = max(1, int(edge*H)); dp = max(1, int(deep*H))
    from scipy.ndimage import binary_dilation, distance_transform_edt; ou = binary_dilation(g, iterations=e); sh = ou.copy()
    for i in range(dp): sh |= np.roll(np.roll(ou, i+1, 0), (i+1)//2, 1)
    yy = np.mgrid[0:H, 0:W][0]/H; o = np.zeros((H, W, 4)); c = [hx(x) for x in cols]; o[sh] = (*c[3]*.45, 255); o[ou] = (*c[3], 255); rows = np.zeros((H, W)); y = 0
    for s, k in lines: hh = H*k/tot; z = (yy*H >= y) & (yy*H < y+hh); rows[z] = ((yy*H-y)/hh)[z]; y += hh
    t = np.clip((rows-.1)/.8, 0, 1); f_ = np.where((t < .52)[..., None], ramp([mix(c[0], (255, 255, 255), .75), c[0]], t/.52), ramp([mix(c[1], (0, 0, 0), .35), c[1], mix(c[1], (255, 255, 255), .5)], (t-.52)/.48)); o[g, :3] = f_[g]
    dd = distance_transform_edt(g); rim = g & (dd < 2.2*K/2); up = rim & ~np.roll(g, 3, 0); o[up, :3] = 255; dn = rim & ~np.roll(g, -3, 0); o[dn, :3] = o[dn, :3]*.45
    return Image.fromarray(np.clip(o, 0, 255).astype('uint8')).resize((w, h), Image.LANCZOS)
def field(kind, w, h, c1, c2, c3, rng, cy=.45, cx=.5):
    """what is behind them: airbrush"""
    yy, xx = np.mgrid[0:h, 0:w].astype(float); u, v = xx/w, yy/h; n = fbm(h, w, 40, rng); r = np.hypot((xx-w*cx), (yy-h*cy)); a = ramp([mix(c1, (0, 0, 0), .55), c1, mix(c1, c2, .55)], v+.05*n)
    if kind == 'night':
        a = ramp([mix(c1, (0, 0, 0), .7), c1, mix(c1, c2, .5), c2], v**1.4+.03*n)
        for i in range(24): x0 = rng.uniform(0, w); ww = rng.uniform(.03, .10)*w; top = h*rng.uniform(.62, .9); m = (np.abs(xx-x0) < ww) & (yy > top); a[m] = mix(c1, (0, 0, 0), .78+.1*(i % 3)); q = m & ((xx//5).astype(int) % 2 == 0) & ((yy//8).astype(int) % 2 == 0) & (rng.random((h, w))[(yy//8).astype(int), (xx//5).astype(int)] < .3); a[q] = c3
    if kind == 'space':
        a = ramp([(4, 5, 16), mix(c1, (0, 0, 0), .4), c1, mix(c1, c2, .4)], v+.12*n); a += np.clip(n-.5, 0, 2)[..., None]*c2*.18
        for _ in range(int(w*h/420)): y, x = rng.integers(1, h-1), rng.integers(1, w-1); b = rng.random()**3; a[y, x] = 255*b+a[y, x]*(1-b); 
        for _ in range(9): y, x = rng.integers(8, h-8), rng.integers(8, w-8); q = np.abs(xx-x)*np.abs(yy-y)*1.2+np.hypot(xx-x, yy-y)*.6; a += (np.exp(-q/2.2)*230)[..., None]
    if kind == 'rays': th = np.arctan2(yy-h*cy, xx-w*cx); z = np.clip(np.sin(th*11)*6, -1, 1)*.5+.5; a = mix(c1, c2, z[..., None])*(1.15-.55*np.clip(r/(h*.75), 0, 1))[..., None]; a += np.exp(-(r/(w*.42))**2)[..., None]*c3*.7
    if kind == 'speed':
        t = (xx*.55+yy)/h; a = ramp([mix(c1, (0, 0, 0), .5), c1, mix(c1, c2, .3)], v)
        for k in range(26): z = rng.uniform(0, 1.5); ww = rng.uniform(.002, .02); m = np.exp(-((t-z)/ww)**2)*np.clip(1.2-np.abs(u-rng.uniform(0, 1))*1.4, 0, 1); a = a*(1-m[..., None]*.8)+(c2 if k % 3 else c3)*m[..., None]*.8
    if kind == 'swirl': th = np.arctan2(yy-h*cy, xx-w*cx); z = np.sin(th*3+r/w*13+n*.35); a = mix(mix(c1, (0, 0, 0), .35), mix(c1, c2, .8), np.clip(z*2, -1, 1)[..., None]*.5+.5); a += np.exp(-(r/(w*.4))**2)[..., None]*c3*.45
    if kind == 'sunset':
        a = ramp([mix(c1, (0, 0, 0), .6), c1, c2, c3], np.clip(v*1.55, 0, 1)); m = r < w*.33; a[m] = ramp([mix(c3, (255, 255, 255), .5), c2], (yy-h*cy+w*.33)/(w*.66))[m]; gr = yy > h*.66; z = (yy-h*.66)/(h*.34)+1e-3; a[gr] = mix(c1, (0, 0, 0), .78); l = gr & ((np.abs(((xx-w/2)/(z*w*.25+w*.05)) % 1-.5) > .47) | (np.abs((1/(z+.12)*2.6) % 1-.5) > .45)); a[l] = mix(c2, c3, .4)
    return np.clip(a, 0, 255)
def over(a, im, x, y):         # lay an RGBA picture on
    im = np.asarray(im).astype(float); H, W = a.shape[:2]; h, w = im.shape[:2]; x0, y0, x1, y1 = max(0, x), max(0, y), min(W, x+w), min(H, y+h)
    if x1 <= x0 or y1 <= y0: return
    q = im[y0-y:y1-y, x0-x:x1-x]; al = q[..., 3:]/255; a[y0:y1, x0:x1] = a[y0:y1, x0:x1]*(1-al)+q[..., :3]*al
def lineart(im, col, w=3, glow=None):      # a printed cut-out: a dark line, and a light one round that
    a = Image.fromarray(np.asarray(im)); P = w*4; o = Image.new('RGBA', (a.width+2*P, a.height+2*P)); o.paste(a, (P, P)); al = o.split()[3].point(lambda v: 255 if v > 110 else 0); d1 = al.filter(ImageFilter.MaxFilter(2*w+1)); r = Image.new('RGBA', o.size)
    if glow is not None: d2 = al.filter(ImageFilter.MaxFilter(4*w+1)); r.paste(tuple(int(v) for v in glow)+(255,), (0, 0), d2)
    r.paste(tuple(int(v) for v in col)+(255,), (0, 0), d1); r.alpha_composite(o); return r
def bevel(a, x, y, w, h, col, k=2, inn=False):
    a[y:y+h, x:x+w] = col; hi, lo = mix(col, (255, 255, 255), .45), mix(col, (0, 0, 0), .55)
    if inn: hi, lo = lo, hi
    for i in range(k): a[y+i, x+i:x+w-i] = hi; a[y+i:y+h-i, x+i] = hi; a[y+h-1-i, x+i:x+w-i] = lo; a[y+i:y+h-i, x+w-1-i] = lo
def disc(a, x, y, r, col, dome=False):
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]; q = np.hypot(xx-x, yy-y); m = q < r; a[m] = col
    if dome: t = np.clip(1-np.hypot(xx-x+r*.35, yy-y+r*.4)/(r*1.35), 0, 1); a[m] = (mix(col, (0, 0, 0), .45)*(1-t[..., None])+mix(col, (255, 255, 255), .35)*t[..., None])[m]; a[np.hypot(xx-x+r*.38, yy-y+r*.42) < r*.2] = (255, 255, 255)
def words(a, s, x, y, size, col, font='sans', anchor='mm'):
    im = Image.new('RGBA', (a.shape[1], a.shape[0])); ImageDraw.Draw(im).text((x, y), s, tuple(int(v) for v in col)+(255,), font=ImageFont.truetype(FONT[font], size), anchor=anchor); over(a, im, 0, 0)
def skin(g, toy, rng, old=1.):
    """the whole sheet for one machine. g: its colours and its name"""
    K = 2; c1, c2, c3 = hx(g['c1']), hx(g['c2']), hx(g['c3']); A = np.zeros((S*K, S*K, 3)); part = lambda k: tuple(v*K for v in R[k])
    def lay(k, q): x, y, w, h = part(k); A[y:y+h, x:x+w] = np.clip(q, 0, 255)
    # ---- its side
    X, Y, W, H = part('side'); s = field(g['field'], W, H, c1, c2, c3, rng, .40, .56); yy, xx = np.mgrid[0:H, 0:W]
    for i, c in enumerate((c3, c2, mix(c2, (0, 0, 0), .45))): t = yy-(H*.66+40*np.sin(xx/W*2.6+.4)-xx*.30)-i*22; m = (t > 0) & (t < 17); s[m] = c
    t = yy-(H*.66+40*np.sin(xx/W*2.6+.4)-xx*.30)-66; m = t > 0; s[m] = mix(c1, (0, 0, 0), .55)
    T = toy.crop(toy.getbbox()); k = min(W*g.get('big', 1.02)/T.width, H*.50/T.height); T = T.resize((int(T.width*k), int(T.height*k)), Image.LANCZOS); P = lineart(T, (10, 6, 12), 3, mix(c3, (255, 255, 255), .4)); over(s, P, int(W*.55-P.width/2), int(H*g.get('at', .40)-P.height/2))
    L = logo(g['lines'], FONT[g['font']], g['logo'], int(W*.96), int(W*.62), slant=-.13); over(s, L, int(W*.02), int(H*.665)); words(s, g.get('maker', 'GLOOM & SONS'), W*.5, H*.955, 15, mix(c1, (255, 255, 255), .5)); lay('side', s)
    # ---- the front below: laminate, and a steel door for coins
    X, Y, W, H = part('low'); s = field(g['field'], W, H, mix(c1, (0, 0, 0), .35), mix(c1, c2, .25), mix(c1, c3, .2), rng); s = s*.55+mix(c1, (0, 0, 0), .5)*.45; s[H-34:] = (20, 18, 22); s[H-36:H-34] = (90, 86, 84)
    for q, c in ((8, c2), (14, c3)): s[q:q+3, q:W-q] = c; s[H-40-q:H-37-q, q:W-q] = c; s[q:H-37-q, q:q+3] = c; s[q:H-37-q, W-q-3:W-q] = c
    st = np.array((104, 104, 108.)); bx, by, bw, bh = W//2-66, 36, 132, 196; sh = np.zeros((H, W)); sh[by+4:by+bh+10, bx-4:bx+bw+10] = 1; s *= (1-.6*gaussian_filter(sh, 6))[..., None]; bevel(s, bx, by, bw, bh, st*.8, 4); br = rng.normal(size=(bh-20, 1))*5+rng.normal(size=(bh-20, bw-20))*3
    for (y0, hh) in ((by+10, 92), (by+110, 76)): bevel(s, bx+10, y0, bw-20, hh, st, 3); s[y0+3:y0+hh-3, bx+13:bx+bw-13] += br[:hh-6, :bw-26, None]
    for x0 in (bx+22, bx+bw-22-36): bevel(s, x0, by+18, 36, 58, (34, 33, 37), 2, True); s[by+24:by+62, x0+4:x0+32] = (12, 9, 10); words(s, '25¢', x0+18, by+86, 14, (30, 28, 30)); disc(s, x0+18, by+69, 5, (150, 150, 154), True)
    bevel(s, bx+30, by+126, bw-60, 40, (30, 29, 33), 3, True); bevel(s, bx+34, by+130, bw-68, 30, (62, 61, 66), 2); disc(s, bx+bw-22, by+146, 7, (176, 168, 140), True); s[by+142:by+151, bx+bw-23:bx+bw-21] = (20, 18, 18)
    for x0 in (bx+7, bx+bw-8):
        for y0 in (by+7, by+bh-8): disc(s, x0, y0, 4, (150, 150, 154), True)
    lay('low', s)
    # ---- where the hands are: a printed plate, worn where they were
    X, Y, W, H = part('panel'); s = field(g['field'], W, H, c1, mix(c1, c2, .8), c3, rng, .5)*.62+8; s[:5] = c2; s[-5:] = c3
    q = T.resize((int(T.width*H*.94/T.height), int(H*.94)), Image.LANCZOS); over(s, lineart(q, (10, 6, 12), 2), W//2-q.width//2-8, 0)
    for x0, n in ((.31, '1'), (.75, '2')): words(s, 'PLAYER '+n, W*x0, H-14, 11, (255, 255, 255), 'heavy')
    lay('panel', s)
    # ---- round the glass
    X, Y, W, H = part('bezel'); s = field(g['field'], W, H, c1, c2, c3, rng, .9)*.85; yy, xx = np.mgrid[0:H, 0:W]; d = np.maximum(np.abs(xx-W/2)/(W/2-13), np.abs(yy-H*.46)/(H*.46-9)); m = d < 1; s[m] = (9, 8, 11); s[(d >= 1) & (d < 1.018)] = c3; s[(d < 1) & (d > .955)] = (26, 25, 30)
    q = T.resize((int(T.width*66/T.height), 66), Image.LANCZOS); q = lineart(q, (10, 6, 12), 2, c3); over(s, q, -4, H-66); over(s, q.transpose(Image.FLIP_LEFT_RIGHT), W-q.width+4, H-66); s[H-19:H-1, 64:W-64] = (12, 10, 14); [words(s, w_, W/2, H-14+i*8, 7, (236, 232, 220)) for i, w_ in enumerate(g.get('rules', ('JUMP. SHOOT. DO NOT STOP.', '1 COIN  1 LIFE')))]; lay('bezel', s)
    # ---- holes to hear it through
    X, Y, W, H = part('speak'); s = np.zeros((H, W, 3)); s[:] = mix(c1, (0, 0, 0), .72); s[:3] = mix(c1, (255, 255, 255), .1); yy, xx = np.mgrid[0:H, 0:W]; ox = np.where((yy//9) % 2, 4.5, 0); h_ = (np.hypot((xx+ox) % 9-4.5, yy % 9-4.5) < 2.6) & (np.abs(xx-W/2) < W*.30) & (np.abs(yy-H/2) < H*.36); s[h_] = (4, 3, 5); s[np.roll(h_, 1, 0) & ~h_] += 26; lay('speak', s)
    X, Y, W, H = part('top'); s = np.zeros((H, W, 3)); s[:] = mix(c1, (0, 0, 0), .62); s += rng.normal(size=(H, W, 1))*4; lay('top', s)
    X, Y, W, H = part('back'); yy, xx = np.mgrid[0:H, 0:W]; n = fbm(H, W, 3, rng, 2); s = np.array((112, 88, 62.))*(.72+.10*n)[..., None]; s[rng.random((H, W)) < .12] *= .72
    for y0 in range(44, 150, 13): s[y0:y0+5, 60:W-60] = (12, 10, 10); s[y0+5:y0+7, 60:W-60] *= 1.25
    bevel(s, 60, H-190, 120, 74, (206, 200, 176), 2); words(s, 'DANGER', W/2, H-172, 18, (180, 30, 24)); words(s, 'HIGH VOLTAGE', W/2, H-152, 11, (30, 28, 30)); words(s, 'NO USER INSIDE', W/2, H-136, 10, (30, 28, 30)); disc(s, W-36, H-60, 9, (30, 28, 30)); lay('back', s)
    X, Y, W, H = part('inner'); s = np.zeros((H, W, 3)); s[:] = (15, 13, 17); lay('inner', s)
    X, Y, W, H = part('edge'); s = np.zeros((H, W, 3)); s[:] = c2; s[:, :7] = mix(c2, (255, 255, 255), .45); s[:, -9:] = mix(c2, (0, 0, 0), .4); lay('edge', s)
    for k, c in (('ball', g.get('balls', ('d8201c', 'd8201c'))[0]), ('ball2', g.get('balls', ('d8201c', '2050d8'))[-1])): X, Y, W, H = part(k); s = np.zeros((H, W, 3)); yy = np.mgrid[0:H, 0:W][0]/H; s[:] = ramp([mix(hx(c), (255, 255, 255), .55), hx(c), hx(c), mix(hx(c), (0, 0, 0), .55)], yy); s[8:15, 10:18] = (255, 250, 244); lay(k, s)
    X, Y, W, H = part('stick'); s = np.zeros((H, W, 3)); s[:] = (118, 118, 124); s[:, :10] = (226, 226, 232); s[:, 22:] = (60, 60, 66); lay('stick', s)
    X, Y, W, H = part('under'); s = np.zeros((H, W, 3)); s[:] = (15, 13, 17); lay('under', s)
    for i, c in enumerate(g.get('buttons', ('e02a20', 'f2c420', '2a6ee0', 'f0ece0'))): X, Y, W, H = part(f'b{i}'); s = np.zeros((H, W, 3)); s[:] = mix(hx(c), (0, 0, 0), .45); disc(s, W/2-.5, H/2-.5, W*.49, hx(c)); disc(s, W/2-.5, H/2-.5, W*.34, mix(hx(c), (0, 0, 0), .18)); disc(s, W/2-6, H/2-7, 5, mix(hx(c), (255, 255, 255), .75)); lay(f'b{i}', s)
    a = np.stack([np.asarray(Image.fromarray(A[..., i].astype(np.float32)).resize((S, S), Image.BOX)) for i in range(3)], -1)
    # ---- years
    if old > 0:
        n1, n2, n3 = fbm(S, S, 30, rng), fbm(S, S, 9, rng), fbm(S, S, 2.2, rng, 2); gray = a.mean(2, keepdims=True); a = gray+(a-gray)*(1-.10*old); a *= (1-.14*old+.10*old*n1+.03*old*n3)[..., None]
        def zone(k): x, y, w, h = R[k]; return (slice(y, y+h), slice(x, x+w))
        for k, am in (('side', .30), ('low', .30), ('bezel', .22), ('panel', .16), ('speak', .4), ('top', .95), ('back', .5)):
            z = zone(k); q = a[z]; h, w = q.shape[:2]; yy = np.mgrid[0:h, 0:w][0]/h; m = np.clip(am*old*(.55+.35*n2[z]+.2*n1[z])*(np.clip(1.3-yy*1.4, .12, 1) if k != 'top' else 1), 0, .9)[..., None]; q[:] = q*(1-m)+np.array((138, 128, 114.))*(.8+.08*n3[z])[..., None]*m
            if k in ('side', 'low', 'back'): g_ = np.clip((yy-.80)/.2, 0, 1)*(.8+.35*n2[z]); q *= (1-.62*old*np.clip(g_, 0, 1))[..., None]
        z = zone('side'); q = a[z]; h, w = q.shape[:2]
        for _ in range(int(26*old)):                      # what other machines did to it when they were pushed past
            y, x, l = rng.uniform(40, h-6), rng.uniform(0, w), rng.uniform(5, 60); an = rng.normal(0, .35); c = rng.choice((1.6, .4)); 
            for t in np.arange(0, l, .5): i, j = int(y+math.sin(an)*t), int(x+math.cos(an)*t); (0 <= i < h and 0 <= j < w) and q.__setitem__((i, j), q[i, j]*.74+(np.array((206, 196, 178)) if c > 1 else np.array((24, 20, 20)))*.26)
        ch = (n2[z]*.5+n3[z]*.35 > 2.15-.9*np.clip((np.mgrid[0:h, 0:w][0]/h-.82)/.18, 0, 1)*old); q[ch] = np.array((124, 100, 72.))*(.8+.1*n3[z][ch])[:, None]; e = ch & ~np.roll(ch, 1, 0); q[e] *= .45
        z = zone('panel'); q = a[z]; h, w = q.shape[:2]; yy, xx = np.mgrid[0:h, 0:w]
        for x0 in (.13, .56): m = np.exp(-((xx-w*x0)/13)**2-((yy-h*.5)/13)**2)*(.6+.25*n3[z]); q[:] = q*(1-np.clip(m, 0, .8)[..., None])+np.array((96, 92, 90.))*np.clip(m, 0, .8)[..., None]
    return np.clip(np.round(np.clip(a, 0, 255)/255*42)/42*255, 0, 255).astype('uint8')
def lit(g, toy, rng):
    """the sign, and two little windows with a bulb behind"""
    K = 2; c1, c2, c3 = hx(g['c1']), hx(g['c2']), hx(g['c3']); A = np.zeros((LH*K, LW*K, 3)); X, Y, W, H = (v*K for v in LIT['mar']); s = field(g.get('sign', g['field']), W, H, c1, c2, c3, rng, .5, .5); T = toy.crop(toy.getbbox()); T = T.resize((int(T.width*H*.86/T.height), int(H*.86)), Image.LANCZOS); P = lineart(T, (10, 6, 12), 3, mix(c3, (255, 255, 255), .5))
    if g.get('mid'): L = logo(g['lines'], FONT[g['font']], g['logo'], int(W*.96), int(H*.62)); over(s, L, int(W*.02), int(H*.19))
    else: L = logo(g['lines'], FONT[g['font']], g['logo'], int(W*.66), int(H*.90)); over(s, P, int(W*.985-P.width), int(H*.5-P.height/2)); over(s, L, int(W*.01), int(H*.05))
    yy, xx = np.mgrid[0:H, 0:W]; s *= (.80+.34*np.exp(-((yy-H*.5)/(H*.36))**2)-.18*(np.abs(xx-W/2)/(W/2))**3)[..., None]        # there is one tube behind it
    s[:7] = s[-7:] = (30, 28, 32); s[7:9] = (120, 118, 122); s[:, :5] = s[:, -5:] = (30, 28, 32); A[Y:Y+H, X:X+W] = np.clip(s, 0, 255)
    for k, c in (('slot', (255, 120, 40)), ('slot2', (255, 120, 40))): X, Y, W, H = (v*K for v in LIT[k]); s = np.zeros((H, W, 3)); yy, xx = np.mgrid[0:H, 0:W]; s[:] = np.array(c)*(.55+.6*np.exp(-((yy-H/2)/14)**2-((xx-W/2)/14)**2))[..., None]; s[3:-3, W//2-3:W//2+3] = (14, 6, 5); s[3:-3, W//2+3:W//2+5] = (255, 214, 150); A[Y:Y+H, X:X+W] = np.clip(s, 0, 255)
    X, Y, W, H = (v*K for v in LIT['white']); A[Y:Y+H, X:X+W] = 255
    a = np.stack([np.asarray(Image.fromarray(A[..., i].astype(np.float32)).resize((LW, LH), Image.BOX)) for i in range(3)], -1); return np.clip(np.round(a/255*42)/42*255, 0, 255).astype('uint8')
def coarse(a, k=4):
    """nearly as few dots as a wall of Doom's has: only then does it stand in the same room. Its colours stay: they are what shines there"""
    h, w = a.shape[0]//k, a.shape[1]//k; q = a[:h*k, :w*k].reshape(h, k, w, k, 3).astype(float).mean((1, 3)); bl = np.stack([gaussian_filter(q[..., i], .8) for i in range(3)], -1); q = np.clip(q+(q-bl)*.5, 0, 255); g = q.mean(2, keepdims=True); q = np.clip(g+(q-g)*1.12, 0, 255)
    return np.clip(np.round(q/255*24)/24*255, 0, 255).astype('uint8')
GAMES = [
 dict(lines=[('TOMB', 1), ('TAXI', 1)], c1='2a2f45', c2='f2b90c', c3='ffe9a0', field='night', font='heavy', logo=('fff0a0', 'f2a30c', '', '1a1010'), balls=('f2b90c', 'f2b90c'), rules=('LAST STOP: YOURS.', '1 COIN  1 RIDE')),
 dict(lines=[('MOON', 1), ('JANITOR', .8)], c1='16245c', c2='3fb6d8', c3='e8f4ff', field='space', font='block', logo=('ffffff', '4aa8e8', '', '0a1238'), balls=('e8f4ff', '3fb6d8'), rules=('SOMEBODY HAS TO.', '1 COIN  1 BUCKET')),
 dict(lines=[('VOLT', 1.15), ('ALLEY', .85)], c1='3a1466', c2='e83ad0', c3='ffe13a', field='night', font='heavy', logo=('fff27a', 'f2781c', '', '2a0838'), balls=('ffe13a', 'e83ad0'), rules=('DO NOT TOUCH THE FENCE.', '1 COIN  1 SHOCK')),
 dict(lines=[('GRUB', 1.15), ('HOTEL', .85)], c1='5a1420', c2='d8a02a', c3='c8f06a', field='rays', font='comic', logo=('e6ff8a', '58a81c', '', '1c0a10'), balls=('58a81c', '58a81c'), rules=('CHECK IN. GET EATEN.', '1 COIN  1 NIGHT')),
 dict(lines=[('LAST', .85), ('EXIT', 1.15)], c1='5c1a5a', c2='f0582a', c3='ffd45a', field='sunset', font='heavy', logo=('ffffff', '2aa860', '', '082a18'), balls=('d8201c', 'd8201c'), rules=('YOU MISSED IT.', '1 COIN  1 TANK')),
 dict(lines=[('SALT', .9), ('COMET', 1.1)], c1='0c3a5c', c2='28c8f0', c3='ffffff', field='speed', font='heavy', logo=('ffffff', '28a0f0', '', '06203a'), balls=('28c8f0', 'f0ece0'), rules=('IT COMES BACK.', '1 COIN  1 ORBIT')),
 dict(lines=[('STAR', 1), ('MULE', 1)], c1='7a3410', c2='f0a030', c3='ffe9b0', field='sunset', font='old', logo=('ffe680', 'e06a1c', '', '2a0e06'), balls=('2050d8', '2050d8'), rules=('HE WILL NOT TURN LEFT.', '1 COIN  1 CARROT')),
 dict(lines=[('MR.', .7), ('TEETH', 1.3)], c1='12605c', c2='e8344a', c3='fff4e0', field='swirl', font='comic', logo=('ffffff', 'f0506a', '', '3a0a14'), balls=('e8344a', 'fff4e0'), rules=('DO NOT FEED HIM.', '1 COIN  32 LIVES'))]
BOSS = dict(lines=[('LAST', .9), ('BOSS', 1.1)], c1='240808', c2='c8341c', c3='ffb050', field='rays', sign='rays', font='block', logo=('ffd890', 'd8301c', '', '180404'), balls=('d8201c', 'd8201c'), rules=('NOBODY HAS.', '1 COIN  1 TRY'), maker='NOT FOR SALE')
DRACO = dict(lines=[("DRACO'S", .9), ('REVENGE', 1.1)], c1='4a0a14', c2='e0a428', c3='ffe6a0', field='rays', sign='rays', font='serif', logo=('ffe680', 'f0901c', '', '2a0408'), balls=('ffc83a', 'ffc83a'), rules=('THREE WILL COME.', '3 COINS'), big=1.25, at=.36, maker='ONLY ONE WAS MADE')
