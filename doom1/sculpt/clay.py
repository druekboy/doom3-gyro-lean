"""Gyro Lean: clay. Shapes that flow into each other, skin with scales, a lamp, a camera, and then few pixels: how id made its monsters"""
import math, numpy as np
from numba import njit, prange
from skimage.measure import marching_cubes
import bpy, mathutils
V = lambda *a: np.array(a, float)
def spline(p, n=12):
    p = np.array(p, float); q = np.vstack([2*p[0]-p[1], p, 2*p[-1]-p[-2]]); o = []
    for i in range(1, len(q)-2):
        for t in np.linspace(0, 1, n, endpoint=False): a, b, c, d = q[i-1:i+3]; o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return np.array(o+[p[-1]])
@njit(parallel=True, fastmath=True, cache=True)
def field(xs, ys, zs, P, mirror):
    D = np.empty((len(xs), len(ys), len(zs)), np.float32); M = np.empty((len(xs), len(ys), len(zs)), np.int16)
    for i in prange(len(xs)):
        for j in range(len(ys)):
            for k in range(len(zs)):
                x, y, z = xs[i], ys[j], zs[k]; d = 1e3; best = 1e9; mat = 0
                if mirror and y < 0: y = -y
                for n in range(P.shape[0]):
                    p = P[n]
                    if p[0] == 0:           # a cone with round ends: a, b, ra, rb
                        bx, by, bz = p[4]-p[1], p[5]-p[2], p[6]-p[3]; ax, ay, az = x-p[1], y-p[2], z-p[3]; l2 = bx*bx+by*by+bz*bz+1e-9; h = (ax*bx+ay*by+az*bz)/l2; h = min(1., max(0., h))
                        e = math.sqrt((ax-bx*h)**2+(ay-by*h)**2+(az-bz*h)**2)-(p[7]+(p[8]-p[7])*h)
                    else:                   # an egg: middle, radii, turned (row by row)
                        ax, ay, az = x-p[1], y-p[2], z-p[3]; u = (ax*p[7]+ay*p[8]+az*p[9])/p[4]; v = (ax*p[10]+ay*p[11]+az*p[12])/p[5]; w = (ax*p[13]+ay*p[14]+az*p[15])/p[6]
                        k0 = math.sqrt(u*u+v*v+w*w); k1 = math.sqrt((u/p[4])**2+(v/p[5])**2+(w/p[6])**2)+1e-9; e = k0*(k0-1)/k1
                    K = p[17]
                    if p[16] == 0:
                        if e < best: best = e; mat = int(p[18])
                        h = min(1., max(0., .5+.5*(d-e)/K)); d = d*(1-h)+e*h-K*h*(1-h)
                    else: h = min(1., max(0., .5-.5*(d+e)/K)); d2 = d*(1-h)-e*h+K*h*(1-h); mat = int(p[18]) if (-e > d-.01 and p[18] >= 0) else mat; d = d2
                D[i, j, k] = d; M[i, j, k] = mat
    return D, M
class Clay:
    def __init__(s): s.p = []; s.T = np.eye(3); s.o = np.zeros(3); s.size = 1.
    def at(s, o, T=None, size=1.): s.o, s.T, s.size = np.array(o, float), np.eye(3) if T is None else T, size; return s
    def _(s, a): return s.o+s.T@(np.array(a, float)*s.size)
    def cone(s, a, b, ra, rb, k=.1, mat=0, cut=0): a, b = s._(a), s._(b); s.p.append([0, *a, *b, ra*s.size, rb*s.size, *[0]*7, cut, k*s.size, mat]); return s
    def egg(s, c, r, turn=(0, 0, 0), k=.1, mat=0, cut=0):
        R = np.array(mathutils.Euler([math.radians(t) for t in turn]).to_matrix()); R = (s.T@R).T; s.p.append([1, *s._(c), *(np.array(r)*s.size), *R.ravel(), cut, k*s.size, mat]); return s
    def tube(s, pts, k=.1, mat=0, n=5, cut=0):          # x, y, z, radius
        q = spline(pts, n)
        for a, b in zip(q[:-1], q[1:]): s.cone(a[:3], b[:3], max(a[3], .004), max(b[3], .004), k, mat, cut)
        return s
    def mesh(s, h, mirror=False, pad=.15):
        P = np.array([p+[0]*(19-len(p)) for p in s.p]); lo, hi = np.full(3, 1e9), np.full(3, -1e9)
        for p in P:
            if p[16]: continue
            if p[0] == 0: r = max(p[7], p[8]); lo = np.minimum(lo, np.minimum(p[1:4], p[4:7])-r); hi = np.maximum(hi, np.maximum(p[1:4], p[4:7])+r)
            else: r = max(p[4:7]); lo = np.minimum(lo, p[1:4]-r); hi = np.maximum(hi, p[1:4]+r)
        if mirror: hi[1] = max(hi[1], -lo[1]); lo[1] = -hi[1]
        lo -= pad; hi += pad; ax = [np.arange(a, b, h) for a, b in zip(lo, hi)]; D, M = field(*ax, P, mirror); v, f, _, _ = marching_cubes(D, 0.)
        i = np.clip(np.round(v).astype(int), 0, np.array(D.shape)-1); return v*h+lo, f[:, ::-1], M[i[:, 0], i[:, 1], i[:, 2]]
def frame(p, u0=None):       # along, side, up for every point of a line, without twist
    t = np.gradient(p, axis=0); t /= np.linalg.norm(t, axis=1)[:, None]; n = np.zeros_like(p); u = V(0, 0, 1); 
    if u0 is not None: u = np.array(u0, float)
    elif abs(t[0]@u) > .9: u = V(0, 1, 0)
    for i in range(len(p)): u = u-t[i]*(u@t[i]); u = u/np.linalg.norm(u); n[i] = u
    return t, np.cross(n, t), n
# ---- blender
def reset(): bpy.ops.wm.read_factory_settings(use_empty=True)
def add(name, v, f, col, mat, smooth=True):
    m = bpy.data.meshes.new(name); v = np.asarray(v, np.float32); f = np.asarray(f, np.int32); k = f.shape[1]
    m.vertices.add(len(v)); m.vertices.foreach_set('co', v.ravel()); m.loops.add(f.size); m.loops.foreach_set('vertex_index', f.ravel()); m.polygons.add(len(f)); m.polygons.foreach_set('loop_start', np.arange(0, f.size, k)); m.update(calc_edges=True); m.validate()
    a = m.color_attributes.new('col', 'FLOAT_COLOR', 'POINT'); c = np.ones((len(v), 4), np.float32); c[:, :3] = np.asarray(col, np.float32); a.data.foreach_set('color', c.ravel())
    if smooth: m.polygons.foreach_set('use_smooth', np.ones(len(f), bool))
    o = bpy.data.objects.new(name, m); bpy.context.scene.collection.objects.link(o); m.materials.append(mat); return o
def skin(name, rough=.45, scale=0., bump=.0, spec=.5, glow=0., sss=0., noise=0.):
    m = bpy.data.materials.new(name); m.use_nodes = True; n, l = m.node_tree.nodes, m.node_tree.links; b = n['Principled BSDF']; a = n.new('ShaderNodeAttribute'); a.attribute_name = 'col'
    l.new(a.outputs['Color'], b.inputs['Base Color']); b.inputs['Roughness'].default_value = rough; b.inputs['Specular IOR Level'].default_value = spec
    if sss: b.inputs['Subsurface Weight'].default_value = sss; b.inputs['Subsurface Radius'].default_value = (.1, .04, .02)
    if glow: l.new(a.outputs['Color'], b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = glow
    last = None; co = n.new('ShaderNodeTexCoord')
    if scale:
        w = n.new('ShaderNodeTexVoronoi'); w.inputs['Scale'].default_value = scale; w.feature = 'DISTANCE_TO_EDGE'; l.new(co.outputs['Object'], w.inputs['Vector']); r = n.new('ShaderNodeMapRange'); r.inputs['From Max'].default_value = .22; l.new(w.outputs['Distance'], r.inputs['Value'])
        u = n.new('ShaderNodeBump'); u.inputs['Strength'].default_value = min(1, bump*10); u.inputs['Distance'].default_value = bump; l.new(r.outputs['Result'], u.inputs['Height']); last = u
        x = n.new('ShaderNodeMix'); x.data_type = 'RGBA'; x.blend_type = 'MULTIPLY'; x.inputs['Factor'].default_value = .75; l.new(a.outputs['Color'], x.inputs['A']); r2 = n.new('ShaderNodeMapRange'); r2.inputs['From Max'].default_value = .16; r2.inputs['To Min'].default_value = .18; l.new(w.outputs['Distance'], r2.inputs['Value']); l.new(r2.outputs['Result'], x.inputs['B']); l.new(x.outputs['Result'], b.inputs['Base Color'])
    if noise:
        w = n.new('ShaderNodeTexNoise'); w.inputs['Scale'].default_value = noise; w.inputs['Detail'].default_value = 6; l.new(co.outputs['Object'], w.inputs['Vector']); u = n.new('ShaderNodeBump'); u.inputs['Strength'].default_value = .5; u.inputs['Distance'].default_value = .02; l.new(w.outputs['Fac'], u.inputs['Height'])
        if last: l.new(last.outputs['Normal'], u.inputs['Normal'])
        last = u
    if last: l.new(last.outputs['Normal'], b.inputs['Normal'])
    if not glow and rough > .2:
        src = b.inputs['Base Color'].links[0].from_socket; ao = n.new('ShaderNodeAmbientOcclusion'); ao.inputs['Distance'].default_value = .35; g = n.new('ShaderNodeGamma'); g.inputs['Gamma'].default_value = 2.; l.new(ao.outputs['Color'], g.inputs['Color']); x = n.new('ShaderNodeMix'); x.data_type = 'RGBA'; x.blend_type = 'MULTIPLY'; x.inputs['Factor'].default_value = .9; l.new(src, x.inputs['A']); l.new(g.outputs['Color'], x.inputs['B'])
        d = n.new('ShaderNodeTexNoise'); d.inputs['Scale'].default_value = 3.1; d.inputs['Detail'].default_value = 5; l.new(co.outputs['Object'], d.inputs['Vector']); q = n.new('ShaderNodeMapRange'); q.inputs['From Min'].default_value = .35; q.inputs['From Max'].default_value = .65; q.inputs['To Min'].default_value = .55; q.inputs['To Max'].default_value = 1.12; l.new(d.outputs['Fac'], q.inputs['Value']); y = n.new('ShaderNodeMix'); y.data_type = 'RGBA'; y.blend_type = 'MULTIPLY'; y.inputs['Factor'].default_value = 1.; l.new(x.outputs['Result'], y.inputs['A']); l.new(q.outputs['Result'], y.inputs['B']); l.new(y.outputs['Result'], b.inputs['Base Color'])
    return m
def lamp(at, to, power, size, col):
    d = bpy.data.lights.new('l', 'AREA'); d.energy = power; d.size = size; d.color = col; o = bpy.data.objects.new('l', d); o.location = at; o.rotation_euler = (mathutils.Vector(to)-mathutils.Vector(at)).to_track_quat('-Z', 'Y').to_euler(); bpy.context.scene.collection.objects.link(o)
def shoot(path, at, to, wide, w, h, samples=40, ortho=True, ambient=.12, tint=(.5, .55, .8)):
    s = bpy.context.scene; c = bpy.data.cameras.new('c'); c.type = 'ORTHO' if ortho else 'PERSP'; c.ortho_scale = wide; c.clip_end = 1000; o = bpy.data.objects.new('c', c); o.location = at; o.rotation_euler = (mathutils.Vector(to)-mathutils.Vector(at)).to_track_quat('-Z', 'Y').to_euler(); s.collection.objects.link(o); s.camera = o
    s.render.engine = 'CYCLES'; s.cycles.samples = samples; s.cycles.use_denoising = True; s.cycles.max_bounces = 4; s.render.film_transparent = True; s.render.resolution_x = w; s.render.resolution_y = h; s.render.resolution_percentage = 100; s.view_settings.view_transform = 'Standard'
    s.world = bpy.data.worlds.new('w'); s.world.use_nodes = True; b = s.world.node_tree.nodes['Background']; b.inputs[0].default_value = (*tint, 1); b.inputs[1].default_value = ambient
    s.render.image_settings.file_format = 'PNG'; s.render.image_settings.color_mode = 'RGBA'; s.render.filepath = path; bpy.ops.render.render(write_still=True)
# ---- and the pixels
def pixels(path, w, colors=40, sharp=.7, gain=1.15, seed=0):
    from PIL import Image; im = Image.open(path).convert('RGBA'); h = round(im.height*w/im.width); a = np.asarray(im, float)/255; pm = a.copy(); pm[..., :3] *= a[..., 3:]; f = im.width/w
    q = np.stack([np.asarray(Image.fromarray(pm[..., k].astype(np.float32)).resize((w, h), Image.BOX)) for k in range(4)], -1); al = q[..., 3]; c = q[..., :3]/np.maximum(al, .02)[..., None]
    from scipy.ndimage import gaussian_filter; bl = np.stack([gaussian_filter(c[..., k]*al, 1.)/np.maximum(gaussian_filter(al, 1.), .02) for k in range(3)], -1); c = np.clip((c+(c-bl)*sharp)*gain, 0, 1)
    m = al > .5; x = c[m]; sat = (x.max(1)-x.min(1)); X_ = np.vstack([x]+[x[(sat > .55) & (x.max(1) > .55)]]*12+[x[x[:, 1] > np.maximum(x[:, 0], x[:, 2])*1.35]]*25); 
    from scipy.cluster.vq import kmeans2; np.random.seed(seed); cc, _ = kmeans2(X_, colors, minit='++', iter=30); lab = ((x[:, None]-cc[None])**2).sum(-1).argmin(1); cc = np.round(np.clip(cc, 0, 1)*255/8)*8; o = np.zeros((h, w, 4), np.uint8); o[m] = np.c_[np.clip(cc[lab], 0, 255), np.full(len(x), 255)]; return o
