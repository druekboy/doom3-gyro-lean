"""Doom Zoom: what she lies on. Two pillars at your face, two at what you shoot with, and over them a beam; clouds grow out of all of it,
the way they are carved in old temples. A relief: how high the stone is at every spot, and then light on it. frame.py out.png L|R"""
import sys; sys.path.insert(0, '/home/claude/uz/sculpt'); from hud import *
from scipy.ndimage import gaussian_filter, distance_transform_edt
OUT, SIDE = sys.argv[1:3]; Q = 7; W, H, Y0 = 134, 48, 158              # dots to a side of the picture; Q points for each
yy, xx = np.mgrid[0:H*Q, 0:W*Q]/Q; yy = yy+Y0; xx = xx-2; Z = np.full(xx.shape, -9.)
def up(z, m): global Z; Z = np.where(m, np.maximum(Z, z), Z)
def bar(x0, y0, x1, y1, z, r):          # a bar with round edges, its face at height z
    d = np.minimum(np.minimum(xx-x0, x1-xx), np.minimum(yy-y0, y1-yy)); up(z-r+np.sqrt(np.clip(r*r-np.clip(r-d, 0, r)**2, 0, None)), d > 0)
def shaft(c, w, y0, y1, z): u = np.clip(np.abs(xx-c)/w, 0, 1); up(z-w*.9+w*.9*np.sqrt(1-u*u*.98), (u < 1) & (yy > y0) & (yy < y1))
def curl(x, y, r, way, start, turns=.95):        # the line that runs into a billow
    t = np.linspace(0, 1, 60); a = np.radians(start+way*t*turns*360); q = r*(1.04-.74*t); px, py = x+np.cos(a)*q, y-np.sin(a)*q; d = np.full(xx.shape, 99.)
    b = (np.abs(xx-x) < r+2) & (np.abs(yy-y) < r+2); X, Y = xx[b], yy[b]; d[b] = np.min(np.hypot(X[:, None]-px[None], Y[:, None]-py[None]), 1); return d
def cloud(lobes, tails=(), high=1.35):
    """lobes: x, y, radius, curl: 0 or which way, start. They lie over each other like scales, the first on top"""
    global Z; C = np.full(xx.shape, -9.); G = np.zeros(xx.shape)
    for i, (x, y, r, way, st) in enumerate(lobes):
        q = np.hypot(xx-x, yy-y)/r; m = q < 1; top = high*(1-.16*i)*(.45+.55*np.sqrt(np.clip(1-q*q, 0, 1)))
        over = m & (top > C); edge = m & (q > 1-.9/r); C = np.where(over, top, C); G = np.where(over, 0, G); 
        if way: d = curl(x, y, r*.98, way, st); G = np.where(over, np.maximum(G, np.exp(-(d/.72)**2)), G)
    for P in tails:
        p = spline([(*a, 0) if len(a) == 2 else a for a in P], 14); d = np.full(xx.shape, 99.); 
        for x, y, r in p[::1]: d = np.minimum(d, np.hypot(xx-x, yy-y)-r)
        rr = max(a[2] for a in P); t = high*.62*(.4+.6*np.sqrt(np.clip(-d/rr, 0, 1))); C = np.where((d < 0) & (t > C), t, C)
    base = np.where(Z > -5, Z, 0); on = C > 0; halo = np.clip(1-(distance_transform_edt(~on)/Q)/1.3, 0, 1)*(~on); Z = np.where(on, np.maximum(base+C-1.15*G, base*.7), np.where(Z > -5, Z-.55*halo, Z))
def pillar(c, w, e):
    """e: which way the cloud climbs"""
    shaft(c, w, 170, 207, 4.6); 
    for y0, y1, dw, z in ((170.6, 173.4, 1.2, 5.6), (173.4, 174.9, .35, 5.0), (195.2, 196.6, .35, 5.0), (196.6, 207, 1.2, 5.6)): bar(c-w-dw, y0, c+w+dw, y1, z, 1.1)
    k = w/5.          # two clouds, one over the other, and each trails off round the back
    for y, f in ((180.9, e), (190.7, -e)): cloud([(c+f*.9*k, y, 4.1*k, f, 90), (c-f*3.3*k, y+2.4, 2.5*k, 0, 0)], [[(c-f*2.2*k, y+4.2, 1.1), (c+f*1.6*k, y+4.8, .9), (c+f*4.6*k, y+3.4, .4)]])
def beam(x0, x1, L):
    bar(x0, 163.4, x1, 171.4, 3.2, 1.3); bar(x0, 169.9, x1, 171.8, 4.3, .8); bar(x0, 163.2, x1, 164.3, 3.9, .5)
    for x, e, s in L: cloud([(x, 167.2, 3.7*s, e, 90), (x-e*5.6*s, 167.8, 2.8*s, 0, 0), (x+e*4.9*s, 168.0, 2.3*s, 0, 0)], [[(x+e*5.4*s, 168.8, 1.1), (x+e*9*s, 168.6, 1.0), (x+e*12.4*s, 166.8, .75), (x+e*14.2*s, 165.4, .35)]], 1.45)
def divider(x0, x1): bar(x0, 170, x1, 207, 1.6, .7)                 # what is left of the wall between two windows
if SIDE == 'L':
    divider(83, 89); divider(-2, 3.8)
    for y in (180.3, 190.3): bar(3, y-1.2, 14, y+1.2, 1.4, .6)
    beam(-3, 117.6, ((40, 1, 1.), (80, -1, 1.), (5, -1, .95))); pillar(19.6, 5.0, 1); pillar(60.2, 5.1, -1); pillar(111.4, 4.4, 1)
else:
    divider(126, 134); beam(9, 134, ((41, 1, 1.), (86, -1, 1.), (117, 1, 1.))); pillar(15.3, 5.0, 1); pillar(66.0, 3.7, -1)
reset(); D.mats(); M_ = skin('stone', .88, spec=.10, noise=3.); O = 0 if SIDE == 'L' else R0; Z = np.where(Z > -5, gaussian_filter(np.where(Z > -5, Z, 0), .5), Z); m = Z > -5
v = np.stack([(xx+O)*U*AX, -Z*U, (200-yy)*U], -1).reshape(-1, 3); ix = np.arange(m.size).reshape(m.shape); g = m[:-1, :-1] & m[1:, :-1] & m[:-1, 1:] & m[1:, 1:]; f = np.stack([ix[:-1, :-1][g], ix[1:, :-1][g], ix[1:, 1:][g], ix[:-1, 1:][g]], -1)
us, inv = np.unique(f, return_inverse=True); add('box', v[us], inv.reshape(f.shape), np.broadcast_to(V(.40, .40, .40), (len(us), 3)), M_)
c = V((65 if SIDE == 'L' else R0+65)*U*AX, 0, (200-164)*U); cc = V((R0+130)*U*AX/2, 0, (200-164)*U); w = 130*U*AX
lamp(cc+V(-10, -16, 18), cc, 9000, 6, (1, .98, .93)); lamp(cc+V(12, -8, 14), cc, 2600, 5, (.85, .9, 1)); shoot(OUT, c+V(0, -40, 3.), c, w, 1300, 864, 32, ambient=.16, tint=(.7, .75, .75))
