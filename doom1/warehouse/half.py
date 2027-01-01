"""Doom Zoom: what is left of a machine that stood half in the hole when it shut. Takes one of gen.py's and cuts it, clean through: kept is the
upper part, with the glass. half.py modelsdir cab3dark half"""
import sys, numpy as np; M, A, B = sys.argv[1:4]; rng = np.random.default_rng(3)
n = np.array([.10, .76, -.62]); n /= np.linalg.norm(n); C = np.array([-3., 25., 0.]); d = n@C
V, T, F, mat = [], [], [], None
for l in open(f'{M}/{A}.obj'):
    w = l.split()
    if not w: continue
    if w[0] == 'v': V.append([float(x) for x in w[1:4]])
    elif w[0] == 'vt': T.append([float(x) for x in w[1:3]])
    elif w[0] == 'usemtl': mat = w[1]
    elif w[0] == 'f': F.append((mat, [tuple(int(k)-1 for k in q.split('/')[:2]) for q in w[1:]]))
out, segs = [], []
for m, f in F:
    P = [np.r_[V[a], T[b]] for a, b in f]; s = [p[:3]@n-d for p in P]; keep, cut = [], []
    for i in range(len(P)):
        j = (i+1) % len(P)
        if s[i] >= 0: keep.append(P[i])
        if (s[i] >= 0) != (s[j] >= 0): q = P[i]+(P[j]-P[i])*s[i]/(s[i]-s[j]); keep.append(q); cut.append(q[:3])
    if len(keep) > 2: out.append((m, keep))
    if len(cut) == 2 and np.linalg.norm(cut[0]-cut[1]) > .05: segs.append(cut)
# the face of the cut: dark in there, boards at the edge, and the edge still burns
mid = np.mean([p for s in segs for p in s], 0); far = lambda p: p+(mid-p)*.10
for a, b in segs:
    a2, b2 = far(a), far(b)
    for q, mt, uv in (([a, b, b2, a2], 'wood.png', ((0, 0), (.3, 0), (.3, .1), (0, .1))), ([a2, b2, mid+n*5, mid+n*5], 'scrdark.png', ((0, 0), (.1, 0), (.1, .1), (0, .1)))):
        for k in (1, -1): out.append((f'models/wh/{mt}', [np.r_[p, t] for p, t in list(zip(q, uv))[::k]]))
    w = -n*1.3; 
    for k in (1, -1): out.append(('models/wh/cut.png', [np.r_[p, t] for p, t in list(zip([a, b, b+w, a+w], ((.1, .5), (.9, .5), (.9, .5), (.1, .5))))[::k]]))
def tube(P, r, mt):
    P = np.array(P); 
    for i in range(len(P)-1):
        t = P[i+1]-P[i]; t /= np.linalg.norm(t); s = np.cross(t, (.3, .9, .2)); s /= np.linalg.norm(s); u = np.cross(t, s)
        for k in range(5): a0, a1 = k*2*np.pi/5, (k+1)*2*np.pi/5; o = lambda a: (s*np.cos(a)+u*np.sin(a))*r; out.append((mt, [np.r_[p, .5, .5] for p in (P[i]+o(a0), P[i]+o(a1), P[i+1]+o(a1), P[i+1]+o(a0))]))
for k in range(7):          # wires, cut off
    a = mid+np.array([rng.uniform(-9, 9), rng.uniform(-2, 2), rng.uniform(-9, 9)]); l = rng.uniform(5, 11); tube([a+n*3, a-n*l*.4+rng.normal(0, 1, 3), a-n*l*.8+rng.normal(0, 2, 3), a-n*l+rng.normal(0, 3, 3)], .45, 'models/wh/wire.png')
# its own middle is where the cut goes through: that way it can lie down on it
with open(f'{M}/{B}.obj', 'w') as o:          # (all the points first, then the faces: the engine reads it only that way)
    i = 1; G = []
    for m in sorted(set(m for m, _ in out)):
        G.append(f'usemtl {m}\n')
        for _, f in [q for q in out if q[0] == m]:
            for p in f: q = p[:3]-C; o.write(f'v {q[0]:.3f} {q[1]:.3f} {q[2]:.3f}\nvt {p[3]:.4f} {p[4]:.4f}\n')
            G.append('f '+' '.join(f'{i+k}/{i+k}' for k in range(len(f)))+'\n'); i += len(f)
    o.write(''.join(G))
print(len(out), 'faces')
