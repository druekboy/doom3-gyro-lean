"""the pieces of the black serpent as sprites: one palette for all sides of a piece. serpack.py renders spritesdir"""
import sys; sys.path.insert(0, '/home/claude/uz/sculpt'); import numpy as np, math, struct, zlib; from PIL import Image; from clay import pixels
R, SP = sys.argv[1:3]; K = 19.2                                # dots for a unit of clay
V = lambda *a: np.array(a, float)
import re; src = open('/home/claude/uz/sculpt/serpent.py').read(); where = {k: (eval(f'V({a})'), float(w)) for k, a, w in re.findall(r"([HBCWT][AB])=\((?:lambda.*?\)|tail), \(([-\d., ]+)\), ([\d.]+)\)", src)}; print(where)
GROUPS = [('DRKH', (('HA', 'A'), ('HB', 'B')), 44, 1.10), ('DRKB', (('BA', 'A'), ('CA', 'B')), 34, .92), ('DRKW', (('WA', 'A'), ('WB', 'B')), 34, 1.1), ('DRKT', (('TA', 'A'),), 30, .95)]
SIDE = ('1', '2', '3', '4', '5')
for name, parts, colors, gain in GROUPS:
    im = []; meta = []
    for p, f in parts:
        to, wide = where[p]
        for i in range(5): im.append(Image.open(f'{R}/{p}{i+1}.png').convert('RGBA')); meta.append((p, f, i, to, wide))
    W, H = im[0].size; o = Image.new('RGBA', (W, H*len(im))); [o.paste(q, (0, j*H)) for j, q in enumerate(im)]; o.save('/tmp/strip.png'); w = round(meta[0][4]*K); a = pixels('/tmp/strip.png', w, colors, .85, gain); h = a.shape[0]//len(im)
    for j, (p, f, i, to, wide) in enumerate(meta):
        q = a[j*h:(j+1)*h].copy(); c = q[..., :3].astype(float); g = c.mean(-1, keepdims=True); q[..., :3] = np.clip(g+(c-g)*1.35, 0, 255); eye = (q[..., 1] > 185) & (q[..., 1] > q[..., 0]*1.4) & (q[..., 1] > q[..., 2]*1.9)
        if name == 'DRKH': q[eye, :3] = (170, 255, 60)
        q[q[..., 3] == 0] = 0; ys, xs = np.nonzero(q[..., 3]); x0, y0 = xs.min(), ys.min(); r = math.radians(i*45); sd = V(-math.sin(r), math.cos(r), 0); ox = w/2-(to@sd)*w/wide-x0; oy = h/2+to[2]*w/wide-y0; q = q[y0:ys.max()+1, x0:xs.max()+1]
        fn = f'{SP}/{name}{f}{i+1}'+(f'{f}{9-i}' if 0 < i < 4 else '')+'.png'; Image.fromarray(q, 'RGBA').quantize(255, method=Image.FASTOCTREE).save(fn, optimize=True)
        b = open(fn, 'rb').read(); c = b'grAb'+struct.pack('>ii', round(ox), round(oy)); open(fn, 'wb').write(b[:33]+struct.pack('>I', 8)+c+struct.pack('>I', zlib.crc32(c))+b[33:])
