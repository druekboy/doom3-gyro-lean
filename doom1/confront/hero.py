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
sc.cycles.samples = 48; W, H, K = 128, 116, 3; sc.render.resolution_x, sc.render.resolution_y = W*K, H*K; c.data.ortho_scale = 6.0; c.location = (.95, -20, 4.05)
V = Vector
for n_, c_, k_ in (('tan', '8c7a4c', dict(rough=.6)), ('tand', '5c4828', dict(rough=.7)), ('glass', '2c3448', dict(rough=.08, metal=.2)), ('green', '30b828', dict(rough=.38)), ('greend', '14601a', dict(rough=.6)), ('skin', 'd88050', dict(rough=.45)), ('steel', '8890a4', dict(rough=.25, metal=.5)), ('iron', '30343e', dict(rough=.35, metal=.3)), ('neck', '40434c', dict(rough=.6))): M[n_] = mat(n_, c_, **k_)
# he faces us (-y). Waist up
b_ = lambda p, r, m, s=(1, 1, 1): ball(p, r, m, s)
b_((0, 0, 1.0), 1.0, 'greend', (1.05, .75, 1.)); b_((0, -.05, 1.9), 1.05, 'green', (1.05, .72, .8))
for q in (-1, 1):
    b_((.52*q, -.34, 2.75), .78, 'green', (1.0, .72, .82)); b_((.36*q, -.62, 1.95), .34, 'green', (1, .6, .8)); b_((.34*q, -.60, 1.42), .32, 'green', (1, .6, .8))
    b_((1.42*q, .05, 3.0), .72, 'green', (1.0, .95, .88)); b_((1.50*q, .02, 2.78), .60, 'greend', (1, .95, .7))
b_((0, .1, 2.7), 1.1, 'green', (1.15, .7, .85)); box((0, 0, .62), (2.2, 1.6, .32), 'tand', 0, .1); box((0, -.82, .62), (.5, .12, .36), 'steel', 0, .05)
# arms: his left one holds the barrel, his right one the grip
limb((1.55, 0, 2.6), (1.95, -.5, 1.55), .48, .40, 'skin'); b_((1.72, -.2, 2.2), .50, 'skin', (.95, .95, 1.1)); limb((1.95, -.5, 1.55), (1.05, -1.25, 1.95), .40, .27, 'skin'); limb((1.3, -1.1, 1.85), (1.0, -1.28, 1.97), .34, .32, 'tan'); b_((.88, -1.32, 2.02), .34, 'tand', (1.1, 1, .9))
limb((-1.55, 0, 2.6), (-2.05, -.45, 1.5), .48, .42, 'skin'); b_((-1.75, -.2, 2.2), .52, 'skin', (.95, .95, 1.1)); limb((-2.05, -.45, 1.5), (-.95, -1.2, 1.05), .42, .28, 'skin'); limb((-1.25, -1.0, 1.17), (-.9, -1.22, 1.03), .35, .33, 'tan'); b_((-.74, -1.3, 1.0), .35, 'tand', (1.1, 1, .9))
# the gun, across him and up
A_, B_ = V((-1.15, -1.35, .78)), V((2.35, -1.5, 3.05)); d = (B_-A_).normalized(); at = lambda t, off=0: A_+d*t+V((-d.z, 0, d.x))*off
limb(at(-.5, -.12), at(.6), .30, .24, 'iron'); limb(at(.5), at(2.3), .27, .27, 'iron'); limb(at(.7, .2), at(2.2, .2), .12, .12, 'steel'); limb(at(2.2), at(4.2), .15, .13, 'steel'); limb(at(3.9), at(4.35), .20, .20, 'iron'); limb(at(1.1, -.2), at(1.0, -.75), .17, .15, 'iron'); limb(at(1.9, -.16), at(2.9, -.12), .17, .15, 'tand')
# the head
limb((0, .1, 3.2), (0, .05, 3.75), .50, .48, 'neck'); b_((0, .05, 4.42), .88, 'tan', (.98, 1.02, 1.0)); b_((0, -.12, 4.02), .74, 'tan', (.98, 1.0, .80))
bpy.ops.mesh.primitive_torus_add(location=(0, -.56, 4.30), rotation=(R(82), 0, 0), major_radius=.62, minor_radius=.14); o = bpy.context.object; o.scale = (1.06, .86, 1); add(o, 'tand')
b_((0, -.50, 4.30), .62, 'glass', (1.10, .92, .90)); b_((-.22, -1.02, 4.50), .12, 'steel', (1.7, .3, .55)); b_((0, -.78, 3.72), .30, 'tand', (1.3, .7, .72))
for q in (-1, 1): b_((.84*q, .0, 4.28), .26, 'tand', (.6, 1, 1.2)); b_((.34*q, -.80, 3.70), .12, 'iron', (1, .6, 1))
lamp((R(30), R(-36), 0), 1.6, (1, .9, .8)); c.data.ortho_scale = 5.9; c.location = (.15, -20, 2.95)
sc.render.filepath = '/tmp/rg/t.png'; bpy.ops.render.render(write_still=True); a = np.asarray(Image.open('/tmp/rg/t.png')).astype(float).reshape(H, K, W, K, 4); al = a[..., 3].mean((1, 3)); rgb = (a[..., :3]*a[..., 3:]).sum((1, 3))/np.maximum(a[..., 3:].sum((1, 3)), 1); np.save('/tmp/rg/hero.npy', np.dstack([rgb, al]))
