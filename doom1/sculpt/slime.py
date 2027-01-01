"""Doom Zoom: what the sword is covered with, as it comes out of a poison dragon's stomach: for every picture of it only the slime (the rest is a hole in these). It
is there until her light has been in the blade for the first time. slime.py outdir width samples [names]   and then  slime.py pack outdir staticdir"""
import sys; AA = sys.argv; sys.argv = ['x']; from swing import *; sys.argv = AA
if AA[1] == 'pack':
    import glob; from PIL import Image; src = open('/home/claude/uz/sculpt/swordpack2.py').read(); D_, ST = AA[2:4]; PAL = np.load('/tmp/sw/pal.npy').astype(float); import struct, zlib; LUM = np.array([.3, .59, .11])
    exec(src[src.index('PICS ='):src.index("[os.remove")]); tot = 0; [os.remove(f) for f in glob.glob(f'{ST}/sprites/glean/KSL[CD]*')]
    for i, k in enumerate(PICS):
        c, al = small(f'{D_}/{k}.png', 427, 200); m = al > .42; x = np.clip(c[m]*1.02, 0, 1)*255; d = (((x[:, None]-PAL[None])*np.sqrt(LUM))**2).sum(-1)+1.2*((x*LUM).sum(1)[:, None]-(PAL*LUM).sum(1)[None])**2; idx = np.zeros((200, 427), int); idx[m] = d.argmin(1); tot += png(idx, m, f"{ST}/sprites/glean/KSL{'C' if i < 26 else 'D'}{chr(65+i % 26)}0.png")
    print(tot, 'bytes'); sys.exit()
if __name__ == '__main__':
    OUT, W_, S_ = AA[1], int(AA[2]), int(AA[3]); names = AA[4:] or [*POSE, *RIG, *MIX]; reset(); h = Hand(np.eye(3), V(0, 0, 0)); h.armor(); h.grip(); L = h.blade(0); rng = np.random.default_rng(21); c = Clay(); W_b = lambda z: 29*(1-.40*np.clip((z-62)/528, 0, 1))
    for k in range(46):          # runs of it, on both faces and round the edges, and some on the guard
        fc = -1 if k % 2 else 1; z = rng.uniform(66, 186); x = rng.uniform(-.9, .9)*W_b(z); r = rng.uniform(2.4, 6.4); dx, dz = rng.uniform(-.5, .5), rng.choice([-1, 1])*rng.uniform(.5, 1)
        for q in range(rng.integers(3, 12)): w_ = W_b(z); u_ = np.clip(x/w_, -1, 1); c.egg((x, fc*(6.2*(1-abs(u_)**3)+.4), z), (r*rng.uniform(.8, 1.2)*(1-.04*q),)*3, k=2.5); x = np.clip(x+dx*r, -w_, w_); z = np.clip(z+dz*r*1.1, 62, 190)
    for k in range(9): x = rng.uniform(-70, 70); r = rng.uniform(3, 6); [c.egg((x+q*r*.5, rng.choice([-7, 7]), 59-q*r*.9), (r,)*3, k=2.) for q in range(rng.integers(1, 4))]
    v, f, _ = c.mesh(1.6); add('slime', h.X(v), f, tone(v, '86b81c', '3c6a0c'), h.m('goo', lambda: skin('goo', .08, spec=1., glow=.05))); obs = [o for o in bpy.data.objects if o.type == 'MESH']
    up_ = Hand(np.eye(3), V(0, 0, 0)); up_.mat = h.mat; c = Clay(); c.egg((0, 0, 0), (60, 60, 58)).cone((0, 0, 0), (0, 0, 300), 58, 76, 20); up_.soft(c, 2.2, 'upper', 'aab0b8', h.m('steel', lambda: steel('steel'))); UP = bpy.data.objects['upper']
    isarm = lambda o: o.name.split('.')[0] in ('w0', 'w1', 'w2', 'cuff', 'rim', 'v0', 'v1', 'v9', 'rivet'); w = WRIST/40; o = V(0, 9, 0); k = float(os.environ.get('LIGHT', .62))
    [lamp(tuple(V(*p)+o), tuple(o), e*k, z, c) for p, e, z, c in (((-7, -11, 9), 1500, 3, (1, .95, .88)), ((9, -8, 5), 1000, 3, (.72, .82, 1)), ((-5, -10, -4), 300, 3, (1, .7, .5)), ((-9, 5, 8), 1100, 5, (.9, .92, 1)))]
    LA = [q for q in bpy.data.objects if q.type == 'LIGHT']
    for la in LA: la['e'] = la.data.energy
    z = math.atan2(p_[0], -p_[1])-ROLL; c_, s_ = math.cos(z), math.sin(z); Z_ = np.array([[c_, -s_, 0], [s_, c_, 0], [0, 0, 1]]); thick = np.array([math.cos(ROLL), math.sin(ROLL), 0]); FAT = np.eye(3)+.45*np.outer(thick, thick)
    num = lambda q: int(q.name.split('.')[1]) if '.' in q.name else 0; isblade = lambda q: q.name[:5] in ('blade', 'broke', 'slime'); PC = {q.name: num(q) for q in obs if isblade(q)}
    for q in obs+[UP]: q.is_holdout = not q.name.startswith('slime')
    sc = bpy.context.scene; first = True
    for nm in names:
        t, T, R, b, x = place(nm); print(nm, flush=True); turnd = len(POSE.get(nm, ())) > 4 or nm in MIX; MB = four(T@rz(TURN.get(nm, 0))@Z_@FAT, t) if turnd else four(T, t)
        for ob in obs: ob.matrix_world = four(T@R, t+T@(w-R@w)) if isarm(ob) else MB if isblade(ob) else four(T@rz(TURN.get(nm, 0))@Z_, t) if turnd and ob.name[:5] == 'guard' else four(T, t)
        UP.hide_render = nm not in ('W0', 'W1', 'W2', 'O4', 'V3', 'V4', 'V5', 'V6', 'D2', 'D3'); UP.hide_viewport = UP.hide_render
        if not UP.hide_render: a_ = T@(R@(ARM*270/40)+w-R@w)+t; d_ = un(V(185, -10, -262)/40-a_); e1 = un(np.cross(d_, V(.3, 1, .2))); UP.matrix_world = four(np.stack([e1, np.cross(d_, e1), d_], 1), a_)
        for la in LA: la.data.energy = la['e']*(.6 if t[0]*40 < -50 else .8 if nm in RIG else 1.)
        if first: eyes(f'{OUT}/{nm}.png', W_, W_*9//16, 78., S_); first = False; sc.render.use_persistent_data = True
        else: sc.render.filepath = f'{OUT}/{nm}.png'; bpy.ops.render.render(write_still=True)
