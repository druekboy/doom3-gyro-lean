"""Doom Zoom: what a poison dragon leaves of a knight: a half of his helmet, a shoulder, a piece of the breastplate, a greave. Eaten thin, full of holes.
scraps.py outdir staticdir palette.npy   -> KSHDI0 .. KSHDL0 (they fall out of the machine with its own pieces, KSHDA0 .. H0: wreck.py)"""
import sys, os; sys.argv = [sys.argv[0], *(os.path.abspath(a) for a in sys.argv[1:])]; sys.path.insert(0, '/home/claude/uz/sculpt'); OUT, ST, PAL = sys.argv[1:4]; argv = sys.argv; sys.argv = ['x', OUT]
from handrig import *; import handrig; from PIL import Image; from scipy.ndimage import gaussian_filter as G; import struct, zlib
src = open('/home/claude/uz/sculpt/swordlies.py').read(); exec(src[src.index('def waves('):src.index('STEELS =')])
src = open('/home/claude/uz/sculpt/wreck.py').read(); pal = np.load(PAL).astype(float); LUM = np.array([.3, .59, .11]); exec(src[src.index('def doom('):src.index('def light()')])
NU, NV = 90, 60; U_, V__ = np.meshgrid(np.linspace(0, 1, NU), np.linspace(0, 1, NV), indexing='ij')
def sheet(P, f, seed, thin, holes=None, lat=.2):          # a surface from 0..1 by 0..1, with a back to it, and what the juice has left of it
    p = P(U_, V__); du, dv = np.gradient(p, axis=0), np.gradient(p, axis=1); n = np.cross(du, dv); n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-9); q = p.reshape(-1, 3); w = waves(q, f, seed); edge = np.minimum.reduce([U_, 1-U_, V__, 1-V__]).ravel(); gone = thin-np.clip((.16-edge)/.16, 0, 1)*.55
    bad = w-gone; 
    if holes is not None: bad = np.where(holes(U_.ravel(), V__.ravel()), 9, bad)
    i = np.arange(NU*NV).reshape(NU, NV); F = np.stack([i[:-1, :-1], i[1:, :-1], i[1:, 1:], i[:-1, 1:]], -1).reshape(-1, 4); F = F[bad[F].max(1) < 0]; d = np.clip(1+bad/.34, 0, 1)[:, None]; g = np.clip(waves(q, f*.6, seed+5)*1.6, 0, .75)[:, None]
    c = tone(q*40, *A)*.78; c = c*(1-g)+lin('5a3a1c')*g; c = c*(1-d)+lin('3c5212')*.6*d; add('s', q, F, c, steel('s', .34)); add('s2', q-n.reshape(-1, 3)*.05, F[:, ::-1], c*.35, steel('s3', .6)); return q, bad, n.reshape(-1, 3)
def juice(q, bad, n, seed, cnt=7):
    rng = np.random.default_rng(seed); c = Clay(); ok = np.nonzero(bad < -.1)[0]; dn = V(0, 0, -1)
    for k in range(cnt):
        p = q[rng.choice(ok)].copy(); r = rng.uniform(.07, .13)
        for s in range(rng.integers(4, 11)):
            c.egg(tuple(p), (r*rng.uniform(.8, 1.2),)*3, k=.05); j = np.argmin(((q-(p+dn*r*1.1))**2).sum(1)); 
            if bad[j] > 0 or np.linalg.norm(q[j]-p) < r*.3: break
            p = q[j].copy()
        if rng.random() < .6: l = rng.uniform(.2, .6); c.cone(tuple(p), tuple(p+dn*l), r*.5, .03, .05).egg(tuple(p+dn*l), (.055,)*3, k=.02)
    v, f, _ = c.mesh(.045); add('goo', v, f, tone(v*40, '86b81c', '3c6a0c'), skin('goo', .08, spec=1., glow=.04))
pi = math.pi; st = lambda *a: np.stack(np.broadcast_arrays(*a), -1)
def helm(u, v): a, b = (u-.5)*1.35*pi, (v*.98)*.5*pi; k = 1+.05*np.cos(a*1); r = np.where(v < .0, 1, 1)*1.; x = np.sin(a)*np.cos(b)*1.15; y = -np.cos(a)*np.cos(b)*1.45*k; z = np.sin(b)*1.35+.0; lo = np.clip(.28-v, 0, 1)/.28; return st(x*(1-.10*lo), y*(1-.05*lo), z-1.5*lo)
slit = lambda u, v: (abs(v-.235) < .028) & (abs(u-.5) < .24) & (abs(u-.5) > .025) | (v < .17) & (abs(u-.5) < .17) & (np.sin(u*95) > .55) & (v > .05)
def shoulder(u, v): a, b = (u-.5)*.95*pi, v*pi*.62; step = .07*((v*4) % 1); return st(np.sin(a)*np.sin(b+.25)*(1.5+step), -np.cos(a)*np.sin(b+.25)*(1.3+step), np.cos(b+.25)*1.5)
def breast(u, v): a = (u-.5)*.85*pi; r = 1.75+.35*np.sin(v*pi)-.25*v; ridge = .16*np.exp(-((u-.5)/.05)**2); return st(np.sin(a)*r, -np.cos(a)*(r*.8+ridge), (v-.5)*3.1)
def greave(u, v): a = (u-.5)*1.25*pi; r = .62+.28*np.sin(np.clip(v*1.25, 0, 1)*pi)+.05*((v*3) % 1); ridge = .12*np.exp(-((u-.5)/.05)**2); return st(np.sin(a)*r, -np.cos(a)*(r+ridge), (v-.5)*3.6)
for i, (P, f, seed, thin, hol, tilt, w_) in enumerate(((helm, 1.9, 1, .80, slit, (14, -16, 24), 34), (shoulder, 1.8, 2, .74, None, (-6, 30, -20), 34), (breast, 1.5, 4, .70, None, (20, -24, 14), 40), (greave, 2., 6, .74, None, (8, 52, -10), 38))):
    R = np.array(mathutils.Euler([math.radians(a) for a in tilt]).to_matrix()); reset(); q, bad, n = sheet(lambda u, v: P(u, v)@R.T, f, seed, thin, hol); juice(q, bad, n, seed); lights(1.1); shoot(f'{OUT}/k{i}.png', (0, -15, 2.5), (0, 0, 0), 5.4, 480, 480, 26, ambient=.5, tint=(.5, .52, .6)); doom(f'{OUT}/k{i}.png', f'KSHD{"IJKL"[i]}0', w_)
