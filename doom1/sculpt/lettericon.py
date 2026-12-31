"""Doom Zoom: the icon. A letter D, cut with a chisel: from both sides up to a ridge. lettericon.py font.ttf out.png"""
import sys; sys.path.insert(0, '/home/claude/uz/sculpt'); from clay import *; from PIL import Image, ImageDraw, ImageFont; from scipy.ndimage import distance_transform_edt, gaussian_filter
FONT, OUT = sys.argv[1:3]; reset(); N = 300
f = ImageFont.truetype(FONT, 330); im = Image.new('L', (520, 520)); ImageDraw.Draw(im).text((90, 40), 'D', 255, font=f); a = np.asarray(im) > 128; ys, xs = np.nonzero(a); a = a[ys.min():ys.max()+1, xs.min():xs.max()+1]; H, W = a.shape; a = np.pad(a, 6)[::-1]
d = distance_transform_edt(a)-distance_transform_edt(~a); d = gaussian_filter(d, .7); K = 10/max(H, W); d = d*K
rim, top = .55, 1.75                                          # a little step straight up at the edge, and then the slope up to the ridge
h = rim+np.minimum(np.maximum(d, 0)*.98, top); T = 1.7; zs = np.arange(-T-.12, rim+top+.2, .045)
F_ = np.minimum(np.minimum(d[..., None], h[..., None]-zs), zs+T); v, fc, _, _ = marching_cubes(np.pad(F_, 1, constant_values=-.2).astype(np.float32), 0.)
v = np.stack([(v[:, 1]-a.shape[1]/2)*K, (v[:, 0]-a.shape[0]/2)*K, zs[0]+(v[:, 2]-1)*.045], -1)
mat = skin('v', .30, scale=0, bump=.0, spec=.25, noise=0); o = add('D', v, fc, np.broadcast_to(V(.105, .022, .24), (len(v), 3)), mat, False)
# turned a little, so that you see how thick it is
o.rotation_euler = (math.radians(90-9), 0, math.radians(-13)); w = 11.9; t = V(.30, 0, -.12)
lamp((-15, -8, 9), (0, 0, 0), 5200, 4, (1, .96, 1)); lamp((12, -9, 2), (0, 0, 0), 260, 5, (.62, .40, 1)); lamp((-3, 7, 14), (0, 0, 2), 1500, 3, (.8, .6, 1))
shoot(OUT, t+V(0, -40, 0), t, w, 768, 768, 32, ambient=.10, tint=(.5, .4, .9))
