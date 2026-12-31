#!/usr/bin/env python3
"""Doom Zoom: the sign, made of what such a sign is made of. A tin box; glass tubes, bent hot, that stand off from it on little posts; their ends
turn back into the box, where they have been painted black; cables. signtubes.py staticdir"""
import sys, os, math, tempfile, numpy as np; from PIL import Image
S = sys.argv[1]; HERE = os.path.dirname(os.path.abspath(__file__)); T = tempfile.mkdtemp(); g = {'__file__': HERE+'/sign.py'}; a_ = sys.argv; sys.argv = ['sign.py', T]; exec(open(HERE+'/sign.py').read(), g); sys.argv = a_
X0, LW, GAP, TOP, LH, W, H, D, bar, board, VI, GR = (g[k] for k in 'X0 LW GAP TOP LH W H D bar board VI GR'.split()); K = 1.3; M = f'{S}/models/wh'; V = lambda *a: np.array(a, float)
class Mesh:
    def __init__(s): s.v, s.t, s.n, s.f = [], [], [], {}
    def quad(s, P, UV, N, m='s'): i = len(s.v); s.v += P; s.t += UV; s.n += N; s.f.setdefault(m, []).append((i, i+1, i+2, i+3))
    def save(s, p, skins):
        with open(p, 'w') as o:
            [o.write(f'v {x:.2f} {y:.2f} {-z:.2f}\n') for x, y, z in s.v]; [o.write(f'vt {u:.3f} {v:.3f}\n') for u, v in s.t]; [o.write(f'vn {x:.2f} {y:.2f} {-z:.2f}\n') for x, y, z in s.n]
            for m, F in s.f.items(): o.write(f'usemtl {skins[m]}\n'); [o.write('f '+' '.join(f'{k+1}/{k+1}/{k+1}' for k in q)+'\n') for q in F]
def at(px, py, off): return V(-off, (H/2-py)*K, (W/2-px)*K)          # off: how far before the box
def rounded(P, r=3.6):          # glass can't be bent sharply
    P = [V(*p) for p in P]; out = [P[0]]
    for a, b, c in zip(P[:-2], P[1:-1], P[2:]):
        u, v = a-b, c-b; lu, lv = np.linalg.norm(u), np.linalg.norm(v); q = min(r, lu*.45, lv*.45); s, e = b+u/lu*q, b+v/lv*q; out += [(1-t)**2*s+2*t*(1-t)*b+t*t*e for t in np.linspace(0, 1, 6)]
    return out+[P[-1]]
OFF = 9.
def spine(P):          # out of the box, along the letter, and in again
    Q = rounded(P); n = [at(*q, OFF) for q in Q]; d0 = n[1]-n[0]; d0 /= np.linalg.norm(d0); d1 = n[-2]-n[-1]; d1 /= np.linalg.norm(d1); bend = lambda e, d: [e+d*3.2*(1-math.cos(t))*.9+V(OFF*math.sin(t) if t < 1.5 else OFF, 0, 0) for t in (1.5708, 1.1, .75, .4, .15)]
    return bend(n[0], d0)+[n[0]+d0*.6]+n[1:-1]+[n[-1]+d1*.6]+bend(n[-1], d1)[::-1]
def tube(m, C, r, k=9, mat='s', u01=(0, 1)):
    C = np.array(C); C = C[np.r_[True, np.linalg.norm(np.diff(C, axis=0), axis=1) > .05]]; d = np.gradient(C, axis=0); d /= np.linalg.norm(d, axis=1)[:, None]; L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; L = u01[0]+(u01[1]-u01[0])*L/L[-1]
    u = np.cross(d[0], V(.3, .5, .8)); u /= np.linalg.norm(u); R = []
    for i in range(len(C)):          # a frame that is carried along and never turns over
        u = u-d[i]*(u@d[i]); u /= np.linalg.norm(u); v = np.cross(d[i], u); R.append([(tuple(C[i]+r*(math.cos(6.28319*j/k)*u+math.sin(6.28319*j/k)*v)), tuple(math.cos(6.28319*j/k)*u+math.sin(6.28319*j/k)*v)) for j in range(k)])
    look = lambda n: .5-.5*n[0]          # 1 (the first row of its skin): towards you. 0: towards the box
    for i in range(len(R)-1):
        for j in range(k):
            q = [R[i][j], R[i+1][j], R[i+1][(j+1) % k], R[i][(j+1) % k]]; uv = [(L[i], look(q[0][1])), (L[i+1], look(q[1][1])), (L[i+1], look(q[2][1])), (L[i], look(q[3][1]))]
            m.quad([p for p, _ in q], uv, [n for _, n in q], mat); m.quad([p for p, _ in q][::-1], uv[::-1], [n for _, n in q][::-1], mat)
LET = dict(D=[[(.10, 0), (.62, 0), (1, .32), (1, .68), (.62, 1), (0, 1), (0, .08)]], R=[[(0, 1), (0, 0), (1, 0), (1, .5), (.14, .5)], [(.50, .60), (1, 1)]], A=[[(0, 1), (0, .3), (.5, 0), (1, .3), (1, 1)], [(.16, .62), (.84, .62)]], C=[[(1, .0), (.35, 0), (0, .3), (0, .7), (.35, 1), (1, 1)]], E=[[(1, 0), (0, 0), (0, 1), (1, 1)], [(.17, .5), (.84, .5)]])
R_ = 2.7; bits = Mesh(); ends = []
def post(px, py):
    b, e = at(px, py, 0), at(px, py, OFF-2.2); tube(bits, [b, (b+e)/2, e], 1.0, 6, 'p')
    c = at(px, py, OFF-1.6); tube(bits, [c+V(0, -3, 0), c, c+V(0, 3, 0)], .7, 5, 'w')
for n, ch in enumerate('DRACE'):          # (the second A is the first one, moved)
    m = Mesh()
    for P in LET[ch]: tube(m, spine([((a-.5)*LW+W/2, (b-.5)*LH+H/2) for a, b in P]), R_)
    m.save(f'{M}/tube{ch}.obj', dict(s='models/wh/tube0.png'))
for n, ch in enumerate('DRACEA'):
    x = X0+n*(LW+GAP); A = [(x+a*LW, TOP+b*LH) for P in LET[ch] for a, b in (P[0], P[-1])]; ends.append(A)
    for P in LET[ch]:
        Q = [(x+a*LW, TOP+b*LH) for a, b in P]; q = max(zip(Q[:-1], Q[1:]), key=lambda s: math.dist(*s)); post((q[0][0]+q[1][0])/2, (q[0][1]+q[1][1])/2)
        if len(Q) > 4: q = max([s for s in zip(Q[:-1], Q[1:]) if s != q], key=lambda s: math.dist(*s)); post((q[0][0]+q[1][0])/2, (q[0][1]+q[1][1])/2)
b = Mesh()
for P in ([(20, 11), (230, 11)], [(20, 69), (112, 69), (125, 63), (138, 69), (230, 69)]): tube(b, spine(P), 2.2); [post(x, P[0][1]) for x in (45, 95, 155, 205)]
b.save(f'{M}/tubeline.obj', dict(s='models/wh/tubeg0.png'))
def cable(p, q, sag):
    a, c = at(*p, .9), at(*q, .9); tube(bits, [a+(c-a)*t+V(-1.2*math.sin(3.1416*t), -sag*4*t*(1-t), 0) for t in np.linspace(0, 1, 10)], .8, 5, 'w')
rng = np.random.default_rng(4)
for k in range(5): cable(ends[k][-1], ends[k+1][0], rng.uniform(2, 7))
cable((9, 40), ends[0][0], 5); cable(ends[5][-1], (242, 60), 4); cable((20, 12), (13, 40), 2); cable((230, 12), (243, 34), 3)
bits.save(f'{M}/signbits.obj', dict(p='models/wh/post.png', w='models/wh/wire.png'))
# the box
box = Mesh(); x0, x1, y0, y1 = 5, W-6, 4, H-5; DEEP = 13; c = lambda px, py, off: tuple(at(px, py, off)); uv = lambda px, py: (px/W, 1-py/H)
def side(P, UV, N, mat): box.quad(P, UV, [N]*4, mat); box.quad(P[::-1], UV[::-1], [N]*4, mat)
box.quad([c(x0, y0, 0), c(x1, y0, 0), c(x1, y1, 0), c(x0, y1, 0)], [uv(x0, y0), uv(x1, y0), uv(x1, y1), uv(x0, y1)], [(-1, 0, 0)]*4, 'f'); box.quad([c(x0, y1, 0), c(x1, y1, 0), c(x1, y0, 0), c(x0, y0, 0)], [uv(x0, y1), uv(x1, y1), uv(x1, y0), uv(x0, y0)], [(-1, 0, 0)]*4, 'f')
back = Mesh()
def bq(P, UV, N): back.quad(P, UV, [N]*4, 'b'); back.quad(P[::-1], UV[::-1], [N]*4, 'b')
bq([c(x0, y0, -DEEP), c(x1, y0, -DEEP), c(x1, y1, -DEEP), c(x0, y1, -DEEP)], [uv(W-x0, y0), uv(W-x1, y0), uv(W-x1, y1), uv(W-x0, y1)], (1, 0, 0))
for (ax, ay), (bx, by), N in (((x0, y0), (x1, y0), (0, 1, 0)), ((x0, y1), (x1, y1), (0, -1, 0)), ((x0, y0), (x0, y1), (0, 0, 1)), ((x1, y0), (x1, y1), (0, 0, -1))):
    v0 = (.93, .90) if N[1] else (.93, .90); bq([c(ax, ay, 0), c(bx, by, 0), c(bx, by, -DEEP), c(ax, ay, -DEEP)], [(.1, v0[0]), (.9, v0[0]), (.9, v0[1]), (.1, v0[1])], N)
box.save(f'{M}/signbox.obj', dict(f='models/wh/signa.png')); back.save(f'{M}/signback.obj', dict(b='models/wh/signe.png'))
# ---- its skins
save = lambda a, n: Image.fromarray(np.clip(a, 0, 255).astype('uint8')).quantize(96).save(f'{M}/{n}.png', optimize=True)
def face(on, line):          # what the tubes do to the tin behind them. Years of it: there is soot where they are
    o = board()[..., :3]; al = np.minimum.reduce(D+[bar]); sh = np.roll(np.roll(al, 4, 0), 1, 1); o *= (1-.42*np.exp(-(sh/2.6)**2))[..., None]; o *= (1-.25*np.exp(-(al/6)**2))[..., None]
    for d, lit, col in [(d, i in on, VI) for i, d in enumerate(D)]+[(bar, line, GR)]:
        if lit: o = o*(1+.9*np.exp(-(d/13)**1.2)[..., None]*V(*col)/255)+(np.exp(-(d/5.5)**1.2)*.30+np.exp(-(d/20)**1.1)*.045)[..., None]*V(*col)
    return np.round(o/7)*7
A_ = range(6); save(face((), False), 'signa'); save(face(A_, True), 'signb'); save(face((0, 1, 2, 3, 4), True), 'signc'); save(face((1, 4), False)*.75+face((), False)*.25, 'signd'); save(np.asarray(Image.open(f'{T}/WSGNE0.png').convert('RGB'), float), 'signe')
vv, uu = np.mgrid[0:16, 0:96]; f = (vv+.5)/16; u = (uu+.5)/96; ph = 1-2*f          # f 0: towards you
painted = (u < .055) | (u > .945); worn = (np.sin(uu*2.7)+np.sin(uu*1.1+vv)) > 1.35
def skin(lv, col, n):
    glass = V(60, 58, 66)*(1-f)[..., None]**.6+V(26, 24, 30); glass += V(150, 148, 160)*(np.exp(-((f-.13)/.045)**2)+.35*np.exp(-((f-.52)/.05)**2))[..., None]; glass *= (1-.5*np.exp(-((np.minimum(u, 1-u)-.075)/.035)**2))[..., None]          # burnt at the ends
    if lv > 0: t = lv/7; hot = np.clip(1.25-f*1.9, 0, 1)[..., None]*t**1.6; c = V(*col)*(.30+.80*t)*(1-.30*f[..., None]); lit = c*(1-hot*.86)+V(255, 250, 255)*hot*.86; glass = glass*(1-min(1, .45+.75*t))+lit*min(1, .45+.75*t)
    glass[painted] = np.where(worn[painted][:, None] & (lv > 2), V(*col)*.5, V(17, 16, 19)+V(40, 40, 46)*np.exp(-((f[painted]-.15)/.05)**2)[:, None]); save(glass, n)
for lv in range(8): skin(lv, VI, f'tube{lv}')
skin(0, GR, 'tubeg0'); skin(7, GR, 'tubeg1'); p = np.full((8, 8, 3), (150, 146, 156.)); p[:, 0:2] = (92, 90, 98); p[:, 4] = (224, 222, 232); save(p, 'post')
# ---- how the engine puts it together
import re
f_ = f'{S}/modeldef.txt'; q = open(f_).read(); q = re.sub(r'// the sign \(signtubes\.py\)\n.*?// the sign, end\n', '', q, flags=re.S); o = ['// the sign (signtubes.py)']
def model(cls, parts, fr):
    o.extend([f'Model "{cls}" {{', ' Path "models/wh"', ' Scale 1 1 1', ' AngleOffset 180']+[l for i, (a, b) in enumerate(parts) for l in ([f' Model {i} "{a}"']+([f' Skin {i} "{b}"'] if b else []))]+[' USEACTORPITCH', ' USEACTORROLL']+[f' FrameIndex {fr} {i} 0' for i in range(len(parts))]+['}'])
for k in 'ABCD': model('WhSign', [('signbox.obj', f'sign{k.lower()}.png'), ('signback.obj', None), ('signbits.obj', None)], f'WSGN {k}')
for ch in 'DRACE': [model('WhTube', [(f'tube{ch}.obj', f'tube{lv}.png')], f'WST{ch} {"ABCDEFGH"[lv]}') for lv in range(8)]
[model('WhTube', [('tubeline.obj', f'tubeg{k}.png')], f'WSTG {"AB"[k]}') for k in (0, 1)]
open(f_, 'w').write(q.rstrip('\n')+'\n'+'\n'.join(o)+'\n// the sign, end\n')
dot = open(f'{S}/sprites/glean/WTHRA0.png', 'rb').read()
for ch in 'DRACEG': [open(f'{S}/sprites/glean/WST{ch}{k}0.png', 'wb').write(dot) for k in ('ABCDEFGH' if ch != 'G' else 'AB')]
# what is around a letter when it is on: only the light. The glass is there already
from scipy.ndimage import gaussian_filter
P = 60
for n in range(6):
    z = np.zeros((H+2*P, W+2*P)); z[P:-P, P:-P] = np.exp(-(D[n]/3)**2); q = sum(gaussian_filter(z, s)*w for s, w in ((3, .30), (6, .42), (14, .8), (27, 1.))); r = (q[..., None]*V(*VI)*.78)//5*5; r = np.clip(r, 0, 255).astype('uint8'); k = np.where(r.max(2).max(0) > 0)[0]; j = np.where(r.max(2).max(1) > 0)[0]
    g['save'](f'WSLT{"ABCDEF"[n]}0', np.dstack([r, np.full(r.shape[:2], 255, 'uint8')])[j[0]:j[-1]+1, k[0]:k[-1]+1], (r.shape[1]//2-int(k[0]), r.shape[0]//2-int(j[0]))); os.replace(f'{T}/WSLT{"ABCDEF"[n]}0.png', f'{S}/sprites/glean/WSLT{"ABCDEF"[n]}0.png')
print('ok', {p: os.path.getsize(f'{M}/{p}')//1024 for p in ('tubeD.obj', 'tubeline.obj', 'signbits.obj')})
