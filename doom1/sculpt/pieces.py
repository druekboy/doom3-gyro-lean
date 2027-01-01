"""Doom Zoom: the six pieces of the blade, for every picture of the sword: what you see of them past the hand (the hand is a hole in these), which pixel is which
piece, and where the cracks run. pieces.py outdir width samples [names]"""
import sys; AA = sys.argv; sys.argv = ['x']; from swing import *; sys.argv = AA
if __name__ == '__main__':
    OUT, W_, S_ = AA[1], int(AA[2]), int(AA[3]); names = AA[4:] or [*POSE, *RIG, *MIX]; reset(); h = Hand(np.eye(3), V(0, 0, 0)); h.armor(); h.grip(); L = h.blade(6); obs = [o for o in bpy.data.objects if o.type == 'MESH']
    up_ = Hand(np.eye(3), V(0, 0, 0)); up_.mat = h.mat; c = Clay(); c.egg((0, 0, 0), (60, 60, 58)).cone((0, 0, 0), (0, 0, 300), 58, 76, 20); up_.soft(c, 2.2, 'upper', 'aab0b8', h.m('steel', lambda: steel('steel'))); UP = bpy.data.objects['upper']
    isarm = lambda o: o.name.split('.')[0] in ('w0', 'w1', 'w2', 'cuff', 'rim', 'v0', 'v1', 'v9', 'rivet'); w = WRIST/40; o = V(0, 9, 0); k = float(os.environ.get('LIGHT', .62))
    [lamp(tuple(V(*p)+o), tuple(o), e*k, z, c) for p, e, z, c in (((-7, -11, 9), 1500, 3, (1, .95, .88)), ((9, -8, 5), 1000, 3, (.72, .82, 1)), ((-5, -10, -4), 300, 3, (1, .7, .5)), ((-9, 5, 8), 1100, 5, (.9, .92, 1)))]
    LA = [q for q in bpy.data.objects if q.type == 'LIGHT']
    for la in LA: la['e'] = la.data.energy
    z = math.atan2(p_[0], -p_[1])-ROLL; c_, s_ = math.cos(z), math.sin(z); Z_ = np.array([[c_, -s_, 0], [s_, c_, 0], [0, 0, 1]]); thick = np.array([math.cos(ROLL), math.sin(ROLL), 0]); FAT = np.eye(3)+.45*np.outer(thick, thick)
    num = lambda q: int(q.name.split('.')[1]) if '.' in q.name else 0; isblade = lambda q: q.name[:5] in ('blade', 'broke'); PC = {q.name: num(q) for q in obs if isblade(q)}
    for q in obs+[UP]: q.is_holdout = PC.get(q.name, 0) == 0
    flat = []
    for i in range(7):
        m = bpy.data.materials.new(f'id{i}'); m.use_nodes = True; n = m.node_tree.nodes; n.clear(); e = n.new('ShaderNodeEmission'); e.inputs[0].default_value = (float(i & 1), float(i >> 1 & 1), float(i >> 2 & 1), 1); out = n.new('ShaderNodeOutputMaterial'); m.node_tree.links.new(e.outputs[0], out.inputs[0]); flat.append(m)
    real = {q.name: q.data.materials[0] for q in obs if isblade(q)}; sc = bpy.context.scene; first = True; PT = json.load(open(f'{OUT}/points.json')) if os.path.exists(f'{OUT}/points.json') else {}; TH_ = math.tan(math.radians(39))
    LN = [[p for p in c[::2]] for c in L['cracks']]; tip = [(0., 0., L['edge'][0][-1][2])]
    for nm in names:
        t, T, R, b, x = place(nm); print(nm, flush=True); turnd = len(POSE.get(nm, ())) > 4 or nm in MIX; MB = four(T@rz(TURN.get(nm, 0))@Z_@FAT, t) if turnd else four(T, t)
        for ob in obs: ob.matrix_world = four(T@R, t+T@(w-R@w)) if isarm(ob) else MB if isblade(ob) else four(T@rz(TURN.get(nm, 0))@Z_, t) if turnd and ob.name[:5] == 'guard' else four(T, t)
        UP.hide_render = nm not in ('W0', 'W1', 'W2', 'O4', 'V3', 'V4', 'V5', 'V6', 'D2', 'D3'); UP.hide_viewport = UP.hide_render
        if not UP.hide_render: a_ = T@(R@(ARM*270/40)+w-R@w)+t; d_ = un(V(185, -10, -262)/40-a_); e1 = un(np.cross(d_, V(.3, 1, .2))); UP.matrix_world = four(np.stack([e1, np.cross(d_, e1), d_], 1), a_)
        for la in LA: la.data.energy = la['e']*(.6 if t[0]*40 < -50 else .8 if nm in RIG else 1.)
        if first: eyes(f'{OUT}/P_{nm}.png', W_, W_*9//16, 78., S_); first = False; sc.render.use_persistent_data = True
        else: sc.render.filepath = f'{OUT}/P_{nm}.png'; bpy.ops.render.render(write_still=True)
        for q in obs:
            if isblade(q): q.data.materials[0] = flat[PC[q.name]]
        sc.cycles.samples = 1; sc.cycles.use_denoising = False; ft = sc.cycles.pixel_filter_type; sc.cycles.pixel_filter_type = 'BOX'; fw = sc.cycles.filter_width; sc.cycles.filter_width = .01; sc.render.filepath = f'{OUT}/I_{nm}.png'; bpy.ops.render.render(write_still=True)
        sc.cycles.samples = S_; sc.cycles.use_denoising = True; sc.cycles.pixel_filter_type = ft; sc.cycles.filter_width = fw
        for q in obs:
            if isblade(q): q.data.materials[0] = real[q.name]
        dg = bpy.context.evaluated_depsgraph_get(); bpy.context.view_layer.update(); M = np.array(bpy.data.objects['blade'].matrix_world); row = []          # (Blender's own idea of it: it can't shear)
        for v in [p for c in LN for p in c]+tip:
            q = M[:3, :3]@h.X(V(v[0], 0, v[2]))+M[:3, 3]; far = np.linalg.norm(q); hit, at, _, _, ob, _ = sc.ray_cast(dg, mathutils.Vector((0, 0, 0)), mathutils.Vector((q/far).tolist())); seen = q[1] > .1 and (not hit or isblade(ob) or np.linalg.norm(np.array(at)) > far-.3)
            X_, Y_ = (.5+q[0]/max(q[1], .1)/TH_/2, .5-q[2]/max(q[1], .1)/TH_/2*16/9); row.append([round(float(X_), 4), round(float(Y_), 4), int(bool(seen))])
        PT[nm] = row; json.dump(PT, open(f'{OUT}/points.json', 'w'))
