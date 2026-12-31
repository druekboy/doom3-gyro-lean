"""Doom Zoom: on her back. What you see of Draco when she carries you through time: her neck in front of you, the back of her head, the antlers,
and the mane in the wind. ride.py outdir step of [names]: 8 beats of her body, for each of 3 ways she leans"""
import sys, os; sys.path.insert(0, '/home/claude/uz/sculpt'); from clay import *
import draco as D
N = 8
def view(path, at, to, lens, w, h, samples, ambient, tint, roll=0.):
    s = bpy.context.scene; c = bpy.data.cameras.new('c'); c.type = 'PERSP'; c.lens = lens; c.clip_start = .02; o = bpy.data.objects.new('c', c); o.location = at; o.rotation_euler = (mathutils.Vector(to)-mathutils.Vector(at)).to_track_quat('-Z', 'Y').to_euler(); s.collection.objects.link(o); s.camera = o
    s.render.engine = 'CYCLES'; s.cycles.samples = samples; s.cycles.use_denoising = True; s.cycles.max_bounces = 4; s.render.film_transparent = True; s.render.resolution_x = w; s.render.resolution_y = h; s.render.resolution_percentage = 100; s.view_settings.view_transform = 'Standard'
    s.world = bpy.data.worlds.new('w'); s.world.use_nodes = True; b = s.world.node_tree.nodes['Background']; b.inputs[0].default_value = (*tint, 1); b.inputs[1].default_value = ambient
    s.render.image_settings.file_format = 'PNG'; s.render.image_settings.color_mode = 'RGBA'; s.render.filepath = path; bpy.ops.render.render(write_still=True)
def pose(i, lean):
    p = 2*np.pi*i/N; w = lambda y, a=1.: a*math.sin(p-y*.75)
    ys = np.array([-1.6, -.6, .5, 1.5, 2.5, 3.35, 4.0]); x = [w(y, .10+.05*max(y, 0))+lean*.055*max(y, 0)**1.55 for y in ys]; z = [-1.78+.02*max(y, 0)**2.1+.055*math.cos(p*1-y*.8)*(y > .2) for y in ys]; r = [1.02, 1.0, .94, .84, .74, .64, .54]
    P = D.body([(a, b, c, d) for a, b, c, d in zip(x, ys, z, r)], ds=.17, u0=(0, 0, 1)); D.crest(P, .15, .36, .40, .99)
    d = V(x[-1]-x[-2], ys[-1]-ys[-2], (z[-1]-z[-2])*.6); d /= np.linalg.norm(d); d = d+V(lean*.10, 0, -.10); d /= np.linalg.norm(d); up = V(lean*.30, 0, 1); left = np.cross(up, d); left /= np.linalg.norm(left); up = np.cross(d, left)
    wh = [(1.24, .24, .10)]+[(xx+.07*math.sin(p-j*.8)*j/3, yy+.07*math.cos(p-j*.9)*j/3, zz+.18*math.sin(p-j*.9+.5)*j/3) for j, (xx, yy, zz) in enumerate(((1.30, .50, .14), (1.02, .86, .26), (.55, 1.12, .34), (-.05, 1.30, .28), (-.7, 1.42, .30)))]
    D.head(V(x[-1], ys[-1], z[-1])+d*.6+up*.16, np.stack([d, left, up], 1), 1.42, jaw=9+5*max(0, math.sin(p)), ant=1.0, mane=1.35, whisk=wh)
    # her mane, back over her neck
    g = np.random.default_rng(9)
    for k in range(44):
        y0 = g.uniform(2.3, 4.0); s = g.choice((-1, 1)); a = g.uniform(.5, 1.25)*s; X = np.interp(y0, ys, x); Z = np.interp(y0, ys, z); R_ = np.interp(y0, ys, r); o = V(X+math.sin(a)*R_*.9, y0, Z+math.cos(a)*R_*.95); L = g.uniform(.8, 1.7); f = math.sin(p-y0*.8+k*.7)
        D.lock('lock', [o, o+V(.12*s, -L*.35, .24+.05*f), o+V(.2*s+.05*f, -L*.7, .22+.08*f), o+V(.30*s+.10*f, -L, .10+.13*f)], g.uniform(.055, .095), V(.80, .70, .50), V(1., .96, .84), flat=.45, n=6)
if __name__ == '__main__':
    OUT, STEP, OF = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); os.makedirs(OUT, exist_ok=True); K = sys.argv[4:] or [f'{b}{i}' for b in 'MLR' for i in range(N)]
    for k in K[STEP::OF]:
        p = f'{OUT}/{k}.png'
        if os.path.exists(p) and len(sys.argv) < 5: continue
        reset(); D.mats(); D.rng = np.random.default_rng(4); pose(int(k[1:]), dict(M=0, L=-1, R=1)[k[0]]); lamp(V(-6, -3, 9), V(0, 3, -1), 1700, 4, (1, .95, .84)); lamp(V(7, 6, 5), V(0, 3, -1), 700, 4, (.9, .92, 1)); lamp(V(0, 12, 4), V(0, 4, 0), 1100, 5, (1, .85, .5))
        view(p, V(0, 0, 0), V(0, 5, -.95), 18, 1281, 720, 12, .5, (.78, .74, .68)); print('did', k, flush=True)
