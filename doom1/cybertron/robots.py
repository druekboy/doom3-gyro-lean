"""CYBERTRON: 2099: who marches in there, and who has to be got out. Built of round things and boxes, lit, and photographed from a little above. robots.py out-dir"""
import sys; src = open('/home/claude/uz/rg/trooper.py').read().split("if __name__ == '__main__':")[0]; exec(src); R = math.radians
def dye(n, c, **k): M[n] = mat(n, c, **k)
dye('red', 'e02c24', rough=.3, metal=.35); dye('redd', '7c1416', rough=.5); dye('chrome', 'd4dae6', rough=.18, metal=.6); dye('steel', '6a7084', rough=.35, metal=.4); dye('black', '15161c'); dye('yel', 'ffe23a', glow=3.); dye('cy', '30f0ff', glow=2.6)
dye('grn', '2cc43c', rough=.35, metal=.2); dye('grnd', '0f5c22', rough=.5); dye('amb', 'ffa21e', glow=3.); dye('vio', '7c3cf0', rough=.3, metal=.3); dye('viod', '34147c'); dye('brain', 'ff5cc8', rough=.5, glow=.55); dye('glass', 'c8a0ff', rough=.1)
for n_, c_ in dict(skin='ffcfa6', pink='ff8ec0', rose='ffd4e6', hair='8a4a22', blond='ffdf7a', blue='8cc8ff', navy='5a82d0', mint='9cf0b8', lemon='fff29a', orange='ffb070', white='ffffff', shoe='6a5a78').items(): dye(n_, c_, rough=.7)
for m in ('steel', 'chrome', 'red', 'grn', 'vio'): M[m].node_tree.nodes['Principled BSDF'].inputs['Metallic'].default_value *= .4
def view(w, h, mid, tilt=24):
    global W, H; W, H = w, h; sc.render.resolution_x, sc.render.resolution_y = w*K, h*K; c.data.ortho_scale = max(w, h)*U; t = R(tilt); c.location = (0, -20*math.cos(t), mid+20*math.sin(t)); c.rotation_euler = (math.pi/2-t, 0, 0)
def turned(a):
    bpy.context.view_layer.update(); Q = Matrix.Rotation(a, 4, 'Z')
    for o in OB: o.rotation_mode = 'QUATERNION' if o.rotation_mode == 'QUATERNION' else o.rotation_mode; o.matrix_world = Q @ o.matrix_world
D4 = dict(S=-90, E=-36, N=90); V = Vector
# facing +x. f: 0 and 2 stand, 1 and 3 have a foot in front
def grunt(f):
    s = (0, 1, 0, -1)[f]; up = (0, .12, 0, .12)[f]
    for q in (1, -1): x = .42*s*q; box((x+.08, .42*q, .18), (.85, .5, .36), 'redd'); limb((x, .42*q, .3), (0, .36*q, 1.25+up), .20, .22, 'chrome')
    box((0, 0, 1.45+up), (.8, 1.25, .5), 'steel'); box((.02, 0, 2.25+up), (1.05, 1.7, 1.25), 'red', 0, .16); box((.5, 0, 2.3+up), (.2, 1.0, .6), 'chrome'); box((.60, 0, 2.3+up), (.1, .6, .24), 'yel', 0, .02)
    box((.08, 0, 3.3+up), (.95, 1.25, .78), 'chrome', 0, .2); box((.5, 0, 3.36+up), (.25, 1.02, .24), 'yel', 0, .04); box((0, 0, 3.78+up), (.5, .22, .34), 'red')
    for q in (1, -1): a = .30*s*q; limb((0, 1.0*q, 2.65+up), (.55+a, 1.28*q, 2.15+up), .22, .19, 'steel'); limb((.55+a, 1.28*q, 2.15+up), (1.0+a, 1.36*q, 3.15+up), .18, .15, 'chrome'); box((1.05+a, 1.16*q, 3.6+up), (.3, .16, .6), 'redd', .2); box((1.05+a, 1.56*q, 3.6+up), (.3, .16, .6), 'redd', .2); ball((0, 1.02*q, 2.72+up), .34, 'red')
def hulk(f):
    s = (0, 1, 0, -1)[f]; up = (0, .15, 0, .15)[f]
    for q in (1, -1): x = .55*s*q; box((x+.1, .95*q, .32), (1.5, 1.0, .64), 'grnd', 0, .12); limb((x, .95*q, .6), (0, .8*q, 1.9+up), .46, .5, 'grnd')
    box((0, 0, 2.2+up), (1.5, 2.5, .8), 'steel', 0, .15); box((0, 0, 3.75+up), (2.0, 3.6, 2.3), 'grn', 0, .4); box((.95, 0, 3.7+up), (.3, 1.9, 1.3), 'grnd', 0, .12); ball((1.08, 0, 3.72+up), .50, 'amb', (.5, 1, 1)); box((.3, 0, 5.2+up), (1.0, 1.1, .75), 'chrome', 0, .15); box((.78, 0, 5.24+up), (.2, .9, .2), 'amb', 0, .03)
    for q in (1, -1): a = .5*s*q; ball((0, 2.15*q, 4.5+up), .95, 'grn', (1, .9, .85)); limb((0, 2.3*q, 4.1+up), (.5+a, 2.65*q, 2.7+up), .42, .46, 'steel'); box((.95+a, 2.65*q, 1.95+up), (1.3, 1.15, 1.2), 'grn', 0, .28); box((1.62+a, 2.65*q, 1.95+up), (.1, .8, .7), 'grnd')
def brain(f):
    up = (0, .14, .2, .1)[f]
    for k in range(3): t = R(k*120+30+f*10); limb((math.cos(t)*1.25, math.sin(t)*1.25, .12), (math.cos(t)*.8, math.sin(t)*.8, 1.3), .14, .2, 'chrome'); limb((math.cos(t)*.8, math.sin(t)*.8, 1.3), (0, 0, 2.0+up), .2, .28, 'viod')
    limb((0, 0, 1.9+up), (0, 0, 3.2+up), .75, .95, 'vio'); box((.7, 0, 2.7+up), (.3, .9, .5), 'viod'); box((.86, 0, 2.7+up), (.1, .6, .18), 'cy', 0, .02); bpy.ops.mesh.primitive_torus_add(location=(0, 0, 3.55+up), major_radius=1.35, minor_radius=.22); add(bpy.context.object, 'chrome')
    rg = np.random.default_rng(3); ball((0, 0, 4.5+up), 1.28, 'brain', (1.1, 1, .88))
    for k in range(26): t, p = rg.uniform(0, 6.28), rg.uniform(-.15, 1.45); ball((math.cos(t)*math.cos(p)*1.32, math.sin(t)*math.cos(p)*1.18, 4.5+up+math.sin(p)*1.08), .34, 'brain')
    for q in (1, -1): limb((.3, 1.0*q, 3.0+up), (1.3, 1.45*q, 2.4+up+.2*math.sin(f*1.57)), .15, .12, 'chrome'); ball((1.4, 1.45*q, 2.4+up), .24, 'cy')
def person(f, who):
    s = (0, 1, 0, -1)[f]; k = .76 if who == 'kid' else 1.; up = (0, .08, 0, .08)[f]*k; P = lambda x, y, z: (x*k, y*k, z*k+up)
    legs, top, hr = dict(mom=('skin', 'pink', 'hair'), dad=('navy', 'blue', 'hair'), kid=('orange', 'lemon', 'blond'))[who]
    for q in (1, -1): x = .5*s*q; ball((x*k+.08, .28*q*k, .14*k), .24*k, 'shoe', (1.4, .9, .7)); limb((x*k, .28*q*k, .25*k), P(0, .24*q, 1.15), .17*k, .22*k, legs)
    if who == 'mom': limb(P(0, 0, .85), P(0, 0, 1.95), .74*k, .40*k, 'pink')
    limb(P(0, 0, 1.3), P(0, 0, 2.05), .42*k, .46*k, top); ball(P(.05, 0, 2.95), .52*k*(1.18 if who == 'kid' else 1), 'skin'); ball(P(-.12, 0, 3.08), .56*k*(1.15 if who == 'kid' else 1), hr, (1, 1.05, .95))
    if who == 'mom': ball(P(-.42, 0, 2.6), .42, 'hair', (.7, 1.1, 1.3))
    if who == 'dad': box(P(.44, 0, 1.9), (.1, .16, .6), 'white')
    for q in (1, -1): a = .5*s*q; limb(P(0, .48*q, 2.1), P(.25-a, .72*q, 1.5), .16*k, .14*k, top); limb(P(.25-a, .72*q, 1.5), P(.5-a, .74*q, 1.95 if who != 'dad' else 1.35), .12*k, .11*k, 'skin')
def tank(f):
    for q in (1, -1): box((0, 1.15*q, .55), (3.3, .8, 1.1), 'black', 0, .3); [box((-1.4+i*.56+(f % 2)*.28, 1.15*q, 1.08), (.2, .84, .16), 'steel', 0, .02) for i in range(5)]
    box((0, 0, 1.1), (2.9, 1.7, .9), 'viod', 0, .2); box((-.1, 0, 1.85), (1.9, 1.7, .9), 'vio', 0, .3); box((.84, 0, 1.95), (.12, 1.1, .3), 'amb', 0, .03); limb((.7, 0, 1.75), (2.3, 0, 1.75), .24, .22, 'chrome'); ball((2.35, 0, 1.75), .34, 'amb'); ball((-.3, 0, 2.4), .42, 'chrome', (1, 1, .6))
def enf(f):
    up = (.7, .85, 1., .85)[f]; bpy.ops.mesh.primitive_cone_add(vertices=3, radius1=1.5, radius2=.12, depth=2.1, location=(0, 0, 1.3+up), rotation=(math.pi, 0, 0)); o = add(bpy.context.object, 'cyb'); [setattr(p, 'use_smooth', False) for p in o.data.polygons]; bpy.ops.mesh.primitive_cone_add(vertices=3, radius1=1.5, radius2=.5, depth=.5, location=(0, 0, 2.6+up)); o = add(bpy.context.object, 'chrome'); [setattr(p, 'use_smooth', False) for p in o.data.polygons]
    ball((.62, 0, 2.0+up), .42, 'red', (.7, 1, 1)); ball((.92, 0, 2.0+up), .2, 'yel'); [limb((math.cos(t)*1.35, math.sin(t)*1.35, 2.4+up), (math.cos(t)*1.9, math.sin(t)*1.9, 3.2+up), .12, .05, 'cy') for t in (0+.0, 2.09, 4.19)]
dye('cyb', '1c8cf0', rough=.25)
if __name__ == '__main__':
    for nm, fn, sz in (('grunt', grunt, (46, 48, 2.0)), ('hulk', hulk, (76, 72, 2.9)), ('brain', brain, (52, 64, 2.9)), *[(w, (lambda f, w=w: person(f, w)), (32, 42, 1.8)) for w in ('mom', 'dad', 'kid')], ('tank', tank, (54, 46, 1.9)), ('enf', enf, (44, 50, 2.3))):
        view(*sz)
        for d, a in D4.items():
            if nm == 'brain' and d == 'E': pass
            for f in range(4): fn(f); turned(R(a)); shot(f'{nm}{d}{f}')
