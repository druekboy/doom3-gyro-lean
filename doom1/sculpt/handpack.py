"""Doom Zoom: the hand in Doom's own dots. handpack.py in.png out.png width"""
import sys, struct, zlib; sys.path.insert(0, '/home/claude/uz/wh'); import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
I, O, W = sys.argv[1], sys.argv[2], int(sys.argv[3]); im = Image.open(I).convert('RGBA'); H = round(im.height*W/im.width); a = np.asarray(im, float)/255; pm = a.copy(); pm[..., :3] *= a[..., 3:]
q = np.stack([np.asarray(Image.fromarray(pm[..., k].astype('f4')).resize((W, H), Image.BOX)) for k in range(4)], -1); al = q[..., 3]; c = q[..., :3]/np.maximum(al, .02)[..., None]; m = al > .5
bl = np.stack([gaussian_filter(c[..., k]*al, 1.2)/np.maximum(gaussian_filter(al, 1.2), .02) for k in range(3)], -1); c = np.clip((c+(c-bl)*.9)*1.12, 0, 1)*255
def pal():
    b = open('/mnt/user-data/uploads/Ultimate Doom/base/DOOM.WAD', 'rb').read(); n, o = struct.unpack('<ii', b[4:12])
    for i in range(n):
        x, l, nm = struct.unpack('<ii8s', b[o+i*16:o+i*16+16])
        if nm.rstrip(b'\0') == b'PLAYPAL': return np.frombuffer(b[x:x+768], np.uint8).reshape(256, 3).astype(float)
P = pal(); r_, g_, b_ = P.T; P = P[((r_-g_ > 9) & (g_-b_ > 5) & (r_-b_ < 175) & (r_-b_ > .42*r_) & (r_ < 2.6*g_+30)) | (P.max(1) < 26)]; lab = (((c[..., None, :]-P)*np.array((.55, .75, .5)))**2).sum(-1).argmin(-1); o = np.zeros((H, W, 4), 'uint8'); o[..., :3] = P[lab]; o[..., 3] = m*255; o[~m] = 0; Image.fromarray(o).save(O, optimize=True); print(W, H)
