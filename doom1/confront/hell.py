"""CONFRONT: who lives in there. A small trooper, built out of round things, lit, and photographed from the side as they did it in 1994. trooper.py out-dir"""
import bpy, sys, math, os, numpy as np; from mathutils import Vector, Matrix; from PIL import Image
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True); bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
W, H, K = 64, 64, 4; U = 1/10.          # a unit is ten dots
sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.cycles.use_denoising = False; sc.render.film_transparent = True; sc.render.resolution_x, sc.render.resolution_y = W*K, H*K; sc.view_settings.view_transform = 'Standard'; sc.render.image_settings.color_mode = 'RGBA'
def mat(n, c, rough=.5, glow=0., metal=0.):
    m = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; c = [pow(int(c[i:i+2], 16)/255, 2.2) for i in (0, 2, 4)]+[1]; b.inputs['Base Color'].default_value = c; b.inputs['Roughness'].default_value = rough; b.inputs['Metallic'].default_value = metal
    if glow: b.inputs['Emission Color'].default_value = c; b.inputs['Emission Strength'].default_value = glow
    return m
M = dict(suit=mat('suit', '3d44c4', .7), helm=mat('helm', '2e35a8', .3), dark=mat('dark', '20225a'), plate=mat('plate', '8f97b8', .4), boot=mat('boot', '2c2d3e'), visor=mat('visor', 'ff2f86', .2, 1.6), gun=mat('gun', '3a3d48', .4, 0, .3), strap=mat('strap', 'd8a83a'), glove=mat('glove', '8a90a8'))
OB = []
def add(o, m): o.data.materials.append(M[m]); [setattr(p, 'use_smooth', True) for p in o.data.polygons]; OB.append(o); return o
def ball(p, r, m, s=(1, 1, 1), turn=0): bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=14, radius=r, location=p, rotation=(0, turn, 0)); o = bpy.context.object; o.scale = s; return add(o, m)
def limb(a, b, r0, r1, m):
    a, b = Vector(a), Vector(b); d = b-a; bpy.ops.mesh.primitive_cone_add(vertices=20, radius1=r0, radius2=r1, depth=d.length, location=(a+b)/2); o = bpy.context.object; o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = d.to_track_quat('Z', 'Y'); add(o, m); ball(a, r0, m); ball(b, r1, m)
def box(p, s, m, turn=0, bev=.06): bpy.ops.mesh.primitive_cube_add(size=1, location=p, rotation=(0, turn, 0)); o = bpy.context.object; o.scale = s; bpy.ops.object.transform_apply(location=False, rotation=False, scale=True); b = o.modifiers.new('b', 'BEVEL'); b.width = bev; b.segments = 2; return add(o, m)
# facing +x, up is z, y away from us (we stand at -y)
import json
for n_, c_, k_ in (('suit','185c14',{}),('dark','0c380c',{}),('helm','a07c54',dict(rough=.6)),('plate','38c030',dict(rough=.4)),('boot','7c6844',{}),('visor','3c4660',dict(rough=.3)),('gun','7c8498',dict(rough=.4)),('strap','8c683c',{}),('glove','8c7450',{}),('arm','d87c48',{}),('armd','b06430',{})): M[n_] = mat(n_, c_, **({'rough':.7}|k_))
def figure(hip=(0, 2.35), lean=.12, legs=((.5, .2), (-.5, .9)), arms=None, aim=None, gun=True, curl=0.):
    hx_, hz = hip; up = Vector((math.sin(lean), 0, math.cos(lean))); fw = Vector((math.cos(lean), 0, -math.sin(lean))); h = Vector((hx_, 0, hz)); ch = h+up*1.15; nk = ch+up*.62
    for s, (th, kn) in zip((1, -1), legs):          # th: thigh forward, kn: knee bent back. s: 1 is the far one
        y = .30*s; a = h+Vector((0, y, 0)); k = a+Vector((math.sin(th), 0, -math.cos(th)))*1.08; f = k+Vector((math.sin(th-kn), 0, -math.cos(th-kn)))*1.02; mm = 'dark' if s > 0 else 'suit'
        limb(a, k, .52, .40, mm); limb(k, f, .38, .30, 'boot'); ball(k+Vector((.14, 0, 0)), .33, 'plate' if s < 0 else 'dark', (.8, 1, 1)); t = th-kn; ft = f+Vector((math.cos(t*.6)*.26, 0, math.sin(t*.6)*.26-.06)); ball(ft, .31, 'boot', (1.7, 1, .8), -t*.6)
    ball(h, .54, 'dark', (1, 1, .85)); limb(h+up*.15, ch, .56, .74, 'plate'); ball(ch+fw*.20-up*.05, .60, 'plate', (.80, .9, .72), lean); ball(ch-fw*.60+up*.05, .44, 'strap', (.85, 1.1, 1.25), lean); box(h+up*.20, (1.16, 1.16, .20), 'strap', lean)
    hd = nk+up*.46+fw*.10; ball(hd, .62, 'helm', (1.06, 1, 1)); box(hd+fw*.34+up*.02, (.86, 1.24, .27), 'visor', lean*.5, .10); box(hd+fw*.02+up*.24, (1.34, 1.16, .16), 'helm', lean*.5); ball(hd+fw*.36-up*.34, .32, 'boot', (1.15, 1, .75)); box(hd+up*.58-fw*.06, (.86, .16, .26), 'strap', lean*.5)
    sh = ch+up*.34
    if aim is not None:          # both hands on it
        d = Vector((math.cos(aim), 0, math.sin(aim))); n = Vector((-math.sin(aim), 0, math.cos(aim))); g = sh+d*.62-n*.16
        el = sh+Vector((0, .5, 0))+d*.55-n*.55; limb(sh+Vector((0, .48, 0)), el, .29, .25, 'armd'); limb(el, g+d*1.0+Vector((0, .1, 0)), .24, .2, 'armd')
        y = Vector((0, -.5, 0)); box(g+y*.5+d*.55, (1.5, .26, .40), 'gun', -aim); limb(g+y*.5+d*1.2+n*.04, g+y*.5+d*2.05+n*.04, .13, .13, 'gun'); box(g+y*.5+d*.45-n*.32, (.24, .18, .5), 'gun', -aim); box(g+y*.5-d*.35-n*.05, (.5, .2, .34), 'gun', -aim)
        el = sh+y-d*.05-n*.75; limb(sh+y, el, .33, .27, 'arm'); limb(el, g+y*.9+d*.25-n*.18, .26, .22, 'arm'); ball(g+y*.9+d*.3-n*.18, .20, 'glove'); ball(sh+y, .42, 'plate')
    elif arms:
        for s, (a_, e_) in zip((1, -1), arms):
            y = Vector((0, .5*s, 0)); a = sh+y; e = a+Vector((math.sin(a_), 0, -math.cos(a_)))*.80; w = e+Vector((math.sin(a_+e_), 0, -math.cos(a_+e_)))*.74; mm = 'armd' if s > 0 else 'arm'; limb(a, e, .33, .27, mm); limb(e, w, .26, .22, mm); ball(w, .27, 'glove'); s < 0 and ball(a, .42, 'plate')
def lamp(rot, e, col): bpy.ops.object.light_add(type='SUN'); o = bpy.context.object; o.rotation_euler = rot; o.data.energy = e; o.data.color = col; o.data.angle = .2
lamp((math.radians(40), math.radians(34), 0), 3.1, (1, .95, .86)); lamp((math.radians(70), math.radians(-60), 0), 1.0, (.6, .7, 1)); wd = bpy.data.worlds.new('w'); sc.world = wd; wd.use_nodes = True; wd.node_tree.nodes['Background'].inputs[0].default_value = (.35, .38, .55, 1); wd.node_tree.nodes['Background'].inputs[1].default_value = 0.42
bpy.ops.object.camera_add(location=(0, -20, 3.0), rotation=(math.pi/2, 0, 0)); c = bpy.context.object; c.data.type = 'ORTHO'; c.data.ortho_scale = W*U; sc.camera = c          # the ground is at z 0: two dots from the bottom
def shot(name):
    sc.render.filepath = '/tmp/rg/t.png'; bpy.ops.render.render(write_still=True); a = np.asarray(Image.open('/tmp/rg/t.png')).astype(float).reshape(H, K, W, K, 4); al = a[..., 3].mean((1, 3)); rgb = (a[..., :3]*a[..., 3:]).sum((1, 3))/np.maximum(a[..., 3:].sum((1, 3)), 1); o = np.zeros((H, W, 4)); m = al > 120; o[m, :3] = rgb[m]; o[m, 3] = 255
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)): n = np.roll(np.roll(m, dy, 0), dx, 1); e = m & ~n; o[e, :3] *= .55          # its edge, dark: it has to stand out
    np.save(f'{OUT}/{name}.npy', o)
    for o_ in OB: bpy.data.objects.remove(o_, do_unlink=True)
    OB.clear()
R = math.radians
R = math.radians
def turned(a):
    bpy.context.view_layer.update(); Q = Matrix.Rotation(a, 4, 'Z')
    for o in OB: o.matrix_world = Q @ o.matrix_world
sc.cycles.samples = 40; V = Vector
for n_, c_, k_ in (('bone', 'dcc8a0', dict(rough=.6)), ('boned', '8c6a48', dict(rough=.75)), ('hole', '0c0204', dict(rough=.9)), ('ember', 'ff7010', dict(glow=3.)), ('horn', '5c4434', dict(rough=.45)), ('tooth', 'f0e6c8', dict(rough=.4)), ('gum', '701018', dict(rough=.5)), ('stone', '6c4a4c', dict(rough=.85)), ('stoned', '3a2428', dict(rough=.9)), ('hot', 'ffb020', dict(glow=2.5))): M[n_] = mat(n_, c_, **k_)
b_ = lambda p, r, m, s=(1, 1, 1): ball(p, r, m, s)
def horn(q, base, bend, r0, m, n=9):          # a horn: smaller and smaller, and it bends
    p = V(base); d = V(bend[0]); 
    for i in range(n):
        r = r0*(1-i/n)**.8+.03; e = p+d*.42*(1-.04*i); limb(p, e, r, r0*(1-(i+1)/n)**.8+.03, m); p = e; d = (d+V(bend[1])*.20).normalized()
def frame(w, h, scale, mid, name):
    global W, H, K
    W, H, K = w, h, 3; sc.render.resolution_x, sc.render.resolution_y = W*K, H*K; c.data.ortho_scale = scale; c.location = (0, -20, mid); sc.render.filepath = '/tmp/rg/t.png'; bpy.ops.render.render(write_still=True); a = np.asarray(Image.open('/tmp/rg/t.png')).astype(float).reshape(H, K, W, K, 4); al = a[..., 3].mean((1, 3)); rgb = (a[..., :3]*a[..., 3:]).sum((1, 3))/np.maximum(a[..., 3:].sum((1, 3)), 1); np.save(f'{OUT}/{name}.npy', np.dstack([rgb, al]))
    for o_ in OB: bpy.data.objects.remove(o_, do_unlink=True)
    OB.clear()
def skull(j):          # she. j: how far her jaw hangs down
    b_((0, .2, 1.1), 2.1, 'bone', (1.12, 1.0, .98)); b_((0, -.2, .1), 1.7, 'bone', (1.08, .95, .8))
    for q in (-1, 1):
        b_((.82*q, -1.45, .55), .66, 'hole', (1.05, .8, .92)); b_((.84*q, -1.85, .50), .24, 'ember', (1, .6, 1)); limb((.25*q, -1.75, .98), (1.55*q, -1.45, 1.55), .24, .30, 'boned'); b_((1.45*q, -1.1, -.35), .52, 'bone', (1, 1, .7)); b_((1.75*q, -.3, .4), .5, 'boned', (.7, 1, 1.2))
        horn(q, (1.45*q, 0, 2.3), ((.85*q, -.1, .45), (-.35*q, -.25, 1.)), .52, 'horn'); horn(q, (.75*q, -.6, 2.85), ((.35*q, -.5, .8), (.3*q, -.4, .5)), .26, 'horn', 6)
    b_((0, -1.9, -.12), .26, 'hole', (.8, .6, 1.2)); box((0, -1.35, -.95), (2.1, .9, .36), 'gum', 0, .15)
    for i in range(7): x = (i-3)*.33; limb((x, -1.78+abs(x)*.16, -.95), (x, -1.82+abs(x)*.16, -1.55-(i in (0, 6))*.35), .17, .07, 'tooth')
    dz = -1.05*j
    b_((0, -.5, -1.95+dz), 1.32, 'boned', (1.05, .9, .5)); box((0, -.9, -1.80+dz), (1.9, 1.1, .3), 'gum', 0, .12)
    if j > .2: b_((0, -.7, -1.45+dz*.5), .9, 'ember' if j > .8 else 'gum', (1, .5, .6*j+.2)); 
    for i in range(6): x = (i-2.5)*.33; limb((x, -1.62+abs(x)*.16, -1.85+dz), (x, -1.66+abs(x)*.16, -1.38+dz), .17, .07, 'tooth')
if __name__ == '__main__':
    lamp((R(150), 0, 0), .9, (1, .45, .2))
    for i, j in enumerate((0, .5, 1.)): skull(j); frame(104, 112, 8.0*112/104, .30, f'mum{i}')
