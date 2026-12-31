"""the letter in 32 by 32 dots: its light in a few violets, an outline, a shine. letterpack.py in.png out.png"""
import sys, numpy as np; from PIL import Image; from scipy.ndimage import gaussian_filter
N = 32; im = np.asarray(Image.open(sys.argv[1]).convert('RGBA'), float)/255; ys, xs = np.nonzero(im[..., 3] > .5); y0, y1, x0, x1 = ys.min(), ys.max()+1, xs.min(), xs.max()+1; k = 30/max(y1-y0, x1-x0)
P = Image.fromarray((np.dstack([im[..., :3]*im[..., 3:], im[..., 3]])*255).astype('uint8')).crop((x0, y0, x1, y1)); w, h = round((x1-x0)*k), round((y1-y0)*k)
q = np.asarray(P.resize((w, h), Image.BOX), float)/255; c = np.zeros((N, N, 4)); oy, ox = (N-h)//2, (N-w)//2; c[oy:oy+h, ox:ox+w] = q; al = c[..., 3]; m = al > .5; l = (c[..., :3]@V if False else c[..., :3].mean(-1))/np.maximum(al, .05)
bl = gaussian_filter(l*m, 1.1)/np.maximum(gaussian_filter(m.astype(float), 1.1), .05); l = l+(l-bl)*1.5; R = np.array([(14, 6, 30), (26, 10, 54), (40, 16, 82), (56, 24, 112), (76, 34, 146), (102, 52, 184), (140, 88, 222), (188, 146, 248)]); lo, hi = np.percentile(l[m], 2), np.percentile(l[m], 95); lev = np.clip((l-lo)/(hi-lo), 0, .999)**.85*.86
yy, xx = np.mgrid[0:N, 0:N]; g = xx+yy*.8                      # the shine: one broad stripe and a narrow one behind it, from the upper left
face = m & (lev > .22); s = np.zeros((N, N)); s[(g > 15.2) & (g < 19.4)] = .30; s[(g > 20.9) & (g < 22.3)] = .20; lev = np.where(face, np.clip(lev+s, 0, .999), lev)
edge = m & (al < .93); lev = np.where(edge, np.minimum(lev, .62), lev); i = (lev*8).astype(int); o = np.zeros((N, N, 4), 'uint8'); o[m] = np.c_[R[i[m]], np.full(m.sum(), 255)]
g2 = m.copy(); 
for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)): g2 |= np.roll(np.roll(m, a, 0), b, 1)
sh = np.roll(np.roll(g2, 1, 0), 1, 1) & ~g2; sh[0] = sh[:, 0] = False; o[g2 & ~m] = (0, 0, 0, 255); o[sh] = (0, 0, 0, 120)
Image.fromarray(o).save(sys.argv[2])
