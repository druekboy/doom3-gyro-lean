"""Doom Zoom: the green cursor on the glass of the half machine, as a model of its own so that it lies on the glass however that lies.
halfcur.py modelsdir"""
import sys, numpy as np; from PIL import Image; M = sys.argv[1]; v, m, P = [], None, []
for l in open(f'{M}/half.obj'):
    w = l.split()
    if w[0] == 'v': v.append([float(x) for x in w[1:4]])
    elif w[0] == 'usemtl': m = w[1]
    elif w[0] == 'f' and m.endswith('scrdark.png'):
        q = np.array([v[int(a.split('/')[0])-1] for a in w[1:]]); n = np.cross(q[1]-q[0], q[2]-q[0]); a = np.linalg.norm(n)/2
        if 1 < a < 4.5 and abs(n[0])/a/2 > .8: P.append(q.mean(0))
P = np.array(P); at = lambda y, z: P[np.argsort((P[:, 1]-y)**2+(P[:, 2]-z)**2)[:4], 0].min()-.45
y0, y1, z0, z1 = 23.6, 27.2, -9.4, -7.2; C = [(y0, z0, 0, 1), (y0, z1, 1, 1), (y1, z1, 1, 0), (y1, z0, 0, 0)]
with open(f'{M}/halfcur.obj', 'w') as o:
    for y, z, s, t in C: o.write(f'v {at(y, z):.3f} {y} {z}\nvt {s} {t}\n')
    o.write('usemtl models/wh/cursor.png\nf 1/1 2/2 3/3 4/4\nf 4/4 3/3 2/2 1/1\n')
Image.new('RGB', (8, 8), (110, 255, 96)).save(f'{M}/cursor.png'); print(len(P), open(f'{M}/halfcur.obj').read())
