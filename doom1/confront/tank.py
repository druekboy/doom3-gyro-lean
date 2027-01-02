"""the tank, and the one who lies down. tank.py out-dir static-dir"""
import sys; src = open('/home/claude/uz/rg/trooper.py').read().split("if __name__ == '__main__':")[0]; exec(src)
ST = sys.argv[2]; R = math.radians
figure((-1.0, .62), R(84), ((R(-86), R(4)), (R(-78), R(-10))), None, R(0)); shot('lie')
M['hull'] = mat('hull', '7a8cb0', .45); M['hull2'] = mat('hull2', '46526e', .5); M['track'] = mat('track', '24262e', .7); M['red'] = mat('red', 'c83028', .4); M['wheel'] = mat('wheel', '5a6274', .4, 0, .4)
W, H = 144, 84; sc.render.resolution_x, sc.render.resolution_y = W*K, H*K; c.data.ortho_scale = W*U; c.location = (0, -20, 4.0)
def tank(k):          # looks to the left
    box((0, 0, 1.05), (11.6, 3.2, 2.1), 'track', 0, .9)
    for i in range(5): x = -4.3+i*2.15; bpy.ops.mesh.primitive_cylinder_add(radius=.86, depth=3.5, location=(x, 0, .95), rotation=(math.pi/2, 0, 0)); add(bpy.context.object, 'wheel'); bpy.ops.mesh.primitive_cylinder_add(radius=.34, depth=3.7, location=(x, 0, .95), rotation=(math.pi/2, 0, 0)); add(bpy.context.object, 'hull2')
    for i in range(14):
        x = -5.6+((i+k/3) % 14)*.86; box((x, 0, 2.06), (.34, 3.5, .22), 'wheel', 0, .03); box((x, 0, .06), (.34, 3.5, .22), 'wheel', 0, .03)
    box((.2, 0, 2.75), (10.6, 2.9, 1.3), 'hull', 0, .28); box((-4.6, 0, 2.5), (2.2, 2.95, 1.2), 'hull', R(-26), .2); box((.3, -.05, 2.35), (9.4, 3.0, .26), 'red', 0, .05); box((4.5, 0, 3.6), (2.2, 2.4, .8), 'hull2', 0, .15)
    box((.5, 0, 4.25), (5.0, 2.6, 1.9), 'hull', 0, .5); box((-1.5, 0, 4.15), (1.9, 2.7, 1.3), 'hull', R(-22), .3); box((-1.3, 0, 4.55), (1.5, 2.9, .36), 'visor', R(-12), .08); box((1.5, 0, 5.35), (1.6, 1.8, .5), 'hull2', 0, .15); limb((2.4, .2, 5.3), (3.1, .2, 7.2), .07, .04, 'hull2'); box((.9, -1.35, 4.2), (1.5, .2, .9), 'red', 0, .05)
    limb((-2.2, 0, 3.86), (-5.6, 0, 3.86), .40, .36, 'hull2'); limb((-5.4, 0, 3.86), (-6.5, 0, 3.86), .52, .52, 'track'); limb((3.3, -.6, 4.7), (2.0, -.6, 6.5), .34, .30, 'hull2')
for k in range(3): tank(k); shot(f'tank{k}')
fr = [np.load(f'{OUT}/tank{k}.npy') for k in range(3)]; al = np.concatenate(fr, 1); q = Image.fromarray(np.clip(al[..., :3], 0, 255).astype('uint8')).quantize(40, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert('RGB'); q = np.dstack([np.asarray(q), al[..., 3].astype('uint8')])
for k in range(3): Image.fromarray(q[:, k*W:k*W+W]).save(f'{ST}/textures/glean/rg/RGTANK{k}.png', optimize=True)
