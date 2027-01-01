"""Doom Zoom: the arcade's creatures, cut in half: across, and down the middle. In there nobody bleeds: they are machines, and you see it.
toonpack.py staticdir [sheet.png]"""
import sys, re, io, os, glob, numpy as np; from PIL import Image
ST = sys.argv[1]; WHO = 'GUN SHO NAZ GRU IMP GHO PIG SOU EYE PAI HRN BAR BON FAT SPI FLM BIG MAS'.split(); TX = open(f'{ST}/textures.glean.critters.txt').read(); [os.remove(f) for f in glob.glob(f'{ST}/graphics/glean/toon/*')]; os.makedirs(f'{ST}/graphics/glean/toon', exist_ok=True)
INK, STEEL, STEEL2, WHITE, BOARD, BOARD2, GOLD, CHIP, COPPER = [(r, g, b, 255) for r, g, b in ((24, 10, 40), (168, 178, 206), (104, 110, 150), (255, 255, 255), (16, 132, 78), (6, 84, 62), (255, 206, 72), (22, 20, 34), (255, 176, 92))]; LAMPS = [(255, 60, 60, 255), (80, 255, 255, 255), (255, 240, 80, 255), (120, 255, 90, 255)]
WIRES = [((255, 48, 64, 255), (176, 16, 56, 255)), ((255, 220, 40, 255), (206, 140, 10, 255)), ((60, 130, 255, 255), (30, 60, 190, 255)), ((70, 230, 90, 255), (20, 150, 70, 255)), ((240, 240, 255, 255), (160, 160, 200, 255))]; PAD = 22
T = '// made by gore/toonpack.py: the arcade\'s creatures, in two\n'; rows = []; sheet = Image.new('RGB', (9*260, 4*240), (60, 50, 90))
for i, k in enumerate(WHO):
    a = np.asarray(Image.open(f'{ST}/graphics/glean/GH{k}A.png').convert('RGBA')); H, W = a.shape[:2]; ox, oy = map(int, re.search(rf'Graphic "GC{k}A".*?Offset (\d+), (\d+)', TX, re.S).groups()); q = 4 if W % 4 == 0 and k not in ('PIG', 'GHO', 'SOU', 'EYE', 'PAI', 'HRN', 'BON', 'FAT', 'FLM', 'BIG') else 3
    m = a[..., 3] > 127; ys = np.nonzero(m.any(1))[0]; xs = np.nonzero(m.any(0))[0]; cy = int((ys[0]+(ys[-1]-ys[0])*(.52 if k not in ('IMP', 'BIG', 'BON', 'FLM', 'HRN', 'BAR') else .46))//q*q); cx = int((xs[0]+xs[-1]+1)/2//q*q)
    def runs(v): r = np.nonzero(v)[0]; return max(np.split(r, np.nonzero(np.diff(r) > 2*q)[0]+1), key=len)
    r = runs(m[cy]); x0, x1 = r[0]//q, r[-1]//q; c = runs(m[:, cx]); y0, y1 = c[0]//q, c[-1]//q; parts = []
    def slab(w, h):          # what is in there: a steel rim, and a board with its traces, chips, lamps
        o = np.zeros((h, w, 4), np.uint8); Y, X = np.mgrid[:h, :w]; e = ((X-(w-1)/2)/(w/2))**2+((Y-(h-1)/2)/(h/2))**2; o[e <= 1.02] = INK; o[e <= .84] = STEEL; o[(e <= .84) & (Y > h*.5)] = STEEL2; o[(e <= .84) & (X+Y < (w+h)*.2)] = WHITE; b = e <= .62; o[b] = BOARD; rs = np.random.RandomState(w*131+h)
        if w >= h:
            o[b & (Y % 3 == 1)] = BOARD2; o[b & (Y % 3 == 1) & (X % 7 < 2)] = GOLD
        else:
            o[b & (X % 3 == 1)] = BOARD2; o[b & (X % 3 == 1) & (Y % 7 < 2)] = GOLD
        ys_, xs_ = np.nonzero(e <= .34)
        for c_ in range(max(2, len(ys_)//26)):
            j = rs.randint(len(ys_)); cy_, cx_ = ys_[j], xs_[j]; chip = b & (abs(Y-cy_) <= 1) & (abs(X-cx_) <= (2 if w >= h else 1)); o[chip] = CHIP; o[b & (Y == cy_) & (abs(X-cx_) == 3)] = WHITE
        for c_ in range(max(3, len(ys_)//20)):
            j = rs.randint(len(ys_)); o[ys_[j], xs_[j]] = LAMPS[c_ % 4]
        return o
    def wires(o, n, sx0, sy0, sw, sh):          # loose ones, out of the cut: they hang (over), stand up and bend (under), or stick out to the side
        rs = np.random.RandomState(i*17+n*5+3); L = 7 + (sw if n < 2 else sh)//7; cnt = max(3, (sw if n < 2 else sh)//6); hs, ws = o.shape[:2]
        for k_ in range(cnt):
            u = (k_+.5+rs.uniform(-.3, .3))/cnt*.76+.12; long = L*rs.uniform(.55, 1.1); bend = rs.uniform(-1, 1)*long*.7; pts = []
            for t in np.linspace(0, 1, 60):
                if n == 0: x, y = sx0+u*sw+bend*t*t, sy0+sh*.55+long*t
                elif n == 1: x, y = sx0+u*sw+bend*t**1.5*1.2, sy0+sh*.45-long*(t*1.5-1.05*t*t)
                else: sg = 1 if n == 2 else -1; x, y = sx0+sw*.5+sg*long*t*.9, sy0+u*sh+long*.55*t*t+bend*.25*np.sin(t*5)
                pts.append((int(round(x)), int(round(y))))
            col, dim = WIRES[(k_+n) % 5]
            for x, y in pts:          # (ink round it first)
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    if 0 <= x+dx < ws and 0 <= y+dy < hs and o[y+dy, x+dx, 3] == 0: o[y+dy, x+dx] = INK
            for j, (x, y) in enumerate(pts):
                if 0 <= x < ws and 0 <= y < hs: o[y, x] = COPPER if j > 52 else col if (j//6) % 3 else dim
        return o
    w0, h0 = x1-x0+1, max(6, int((x1-x0+1)*.24)); w1, h1 = max(6, int((y1-y0+1)*.20)), y1-y0+1
    def cell(w, h, n, shade=1):
        o = np.zeros((h+2*PAD, w+2*PAD, 4), np.uint8); sl = slab(w, h); v = sl[..., 3] > 0; o[PAD:PAD+h, PAD:PAD+w][v] = sl[v]
        if shade != 1: o[..., :3] = (o[..., :3]*shade).astype(np.uint8)
        o = wires(o, n, PAD, PAD, w, h); return np.repeat(np.repeat(o, q, 0), q, 1)
    FX, FY = (x0-PAD)*q, cy-h0*q//2-PAD*q; GX, GY = cx-w1*q//2-PAD*q, (y0-PAD)*q; PP = PAD*q+8
    for n, (rx0, ry0, rx1, ry1, ov, px, py) in enumerate(((0, 0, W, cy, cell(w0, h0, 0, .8), FX, FY), (0, cy, W, H, cell(w0, h0, 1), FX, FY), (0, 0, cx, H, cell(w1, h1, 2), GX, GY), (cx, 0, W, H, cell(w1, h1, 3), GX, GY))):
        vy, vx = np.nonzero(ov[..., 3]); ov = ov[vy.min():vy.max()+1, vx.min():vx.max()+1]; px += vx.min(); py += vy.min(); o = np.zeros((H+2*PP, W+2*PP, 4), np.uint8); o[PP+ry0:PP+ry1, PP+rx0:PP+rx1] = a[ry0:ry1, rx0:rx1]; im = Image.fromarray(o); im.alpha_composite(Image.fromarray(ov), (int(px+PP), int(py+PP))); z = np.asarray(im); v = z[..., 3] > 0; yy, xx = np.nonzero(v); bx0, bx1, by0, by1 = xx.min()-PP, xx.max()+1-PP, yy.min()-PP, yy.max()+1-PP; w, h = bx1-bx0, by1-by0; nm = f'gt{chr(97+i)}{"abcd"[n]}'
        b = io.BytesIO(); Image.fromarray(ov).quantize(8).save(b, 'PNG', transparency=None) if 0 else Image.fromarray(ov).save(b, 'PNG', optimize=True); ovn = f'gt{chr(97+i)}{"wxyz"[n]}'; open(f'{ST}/graphics/glean/toon/{ovn}.png', 'wb').write(b.getvalue()); cw, ch_ = min(rx1, bx1)-max(rx0, bx0), min(ry1, by1)-max(ry0, by0)
        T += f'Graphic {nm.upper()}0, {cw}, {ch_}\n{{\n\tPatch "graphics/glean/GH{k}A.png", {-int(max(rx0, bx0))}, {-int(max(ry0, by0))}\n}}\nSprite GD{chr(65+i)}H{"ABCD"[n]}0, {w}, {h}\n{{\n\tXScale 2\n\tYScale 2\n\tOffset {w//2}, {h//2}\n\tPatch {nm.upper()}0, {int(max(rx0, bx0)-bx0)}, {int(max(ry0, by0)-by0)}\n\tPatch "graphics/glean/toon/{ovn}.png", {int(px-bx0)}, {int(py-by0)}\n}}\n'
        rows += [f'{(bx0+w//2-ox)/2:g}, {(oy-by0-h//2)/2:g}, {min(w, cw)/2:g}, {min(h, ch_)/2:g}, {(((x0+x1+1)*q/2 if n < 2 else cx)-bx0-w//2)/2:g}, {(by0+h//2-(cy if n < 2 else (y0+y1+1)*q/2))/2:g}, {(w0 if n < 2 else h1)*q/4:g}']; t_ = Image.fromarray(z[by0+PP:by1+PP, bx0+PP:bx1+PP]); t_ = t_.resize((max(1, t_.width//2), max(1, t_.height//2))); sheet.paste(t_, (i % 9*260+(n % 2)*130, i//9*480+(n//2)*200), t_)
for j, pic in enumerate((['.####.','#kyyk#','#yhhy#','#yhhy#','#kyyk#','.####.'], ['ss....','.ss...','ss....','.ss...','ss....','.ss...'], ['w.w.w.w','kkkkkkk','kgkkkkk','kkkkkkk','w.w.w.w'], ['..cc..','.cRRc.','.RRRR.','.rrrr.','..w.w.','..w.w.'])):
    C = {'#': GOLD, 'y': (206, 140, 10, 255), 'k': CHIP, 'h': (0, 0, 0, 0), 's': STEEL, 'w': WHITE, 'g': LAMPS[3], 'c': (255, 190, 190, 255), 'R': LAMPS[0], 'r': (176, 16, 56, 255), '.': (0, 0, 0, 0)}; im = np.array([[C[c] for c in r_] for r_ in pic], np.uint8); Image.fromarray(np.repeat(np.repeat(im, 2, 0), 2, 1)).save(f'{ST}/graphics/glean/toon/part{j}.png', optimize=True); T += f'Sprite GDPT{"ABCD"[j]}0, {im.shape[1]*2}, {im.shape[0]*2}\n{{\n\tXScale 2\n\tYScale 2\n\tOffset {im.shape[1]}, {im.shape[0]}\n\tPatch "graphics/glean/toon/part{j}.png", 0, 0\n}}\n'
open(f'{ST}/textures.glean.toon.txt', 'w').write(T); S = '// made by gore/toonpack.py: of each of the arcade\'s creatures the four halves (over, under, left, right): where the middle is, how wide and high, and from there: where the cut is, and how far it goes to each side\nextend class GleanGore\n{\n\tstatic double AtToon(int i)\n\t{\n\t\tstatic const double at[] = {\n\t\t\t'+',\n\t\t\t'.join(', '.join(rows[j:j+4]) for j in range(0, len(rows), 4))+'\n\t\t};\n\t\treturn at[i];\n\t}\n}\n'; open(f'{ST}/zscript/gyrolean_toonat.zs', 'w').write(S)
if len(sys.argv) > 2: sheet.save(sys.argv[2])
print(sum(os.path.getsize(f) for f in glob.glob(f'{ST}/graphics/glean/toon/*')))
