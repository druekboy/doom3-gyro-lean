"""Doom Zoom: the icon. A letter D, cut out of something dark and violet, as thick as a brick. lettericon.py font.ttf out.png [height]"""
import sys; sys.path.insert(0, '/home/claude/uz/sculpt'); from clay import *
FONT, OUT = sys.argv[1:3]; reset()
c = bpy.data.curves.new('d', 'FONT'); c.body = 'D'; c.font = bpy.data.fonts.load(FONT); c.size = 10; c.extrude = 1.0; c.bevel_depth = .34; c.bevel_resolution = 1; c.resolution_u = 24; o = bpy.data.objects.new('d', c); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.update()
dg = bpy.context.evaluated_depsgraph_get(); m = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); bpy.data.objects.remove(o); o = bpy.data.objects.new('D', m); bpy.context.scene.collection.objects.link(o)
v = np.array([p.co[:] for p in m.vertices]); lo, hi = v.min(0), v.max(0); k = 10/max(hi[1]-lo[1], (hi[0]-lo[0])*1.02); v = (v-(lo+hi)/2)*k; m.vertices.foreach_set('co', v.astype(np.float32).ravel()); o.rotation_euler = (math.radians(90), 0, 0)
a = m.color_attributes.new('col', 'FLOAT_COLOR', 'POINT'); n = len(m.vertices); q = np.ones((n, 4), np.float32); q[:, :3] = (.105, .022, .24); a.data.foreach_set('color', q.ravel())
mat = skin('v', .34, scale=0, bump=.0, spec=.75, noise=2.2); m.materials.clear(); m.materials.append(mat)
for p in m.polygons: p.use_smooth = False
# turned a little, so that you see how thick it is: from the right and from below
o.rotation_euler = (math.radians(90-9), 0, math.radians(-13)); w = 11.9; t = V(.30, 0, -.12)
lamp((-7, -14, 13), (0, 0, 0), 2600, 3.5, (1, .96, 1)); lamp((9, -9, -7), (0, 0, 0), 500, 4, (.62, .40, 1)); lamp((-2, 6, 12), (0, 0, 2), 1500, 3, (.8, .6, 1))
# one long lamp whose picture runs across its face
shoot(OUT, t+V(0, -40, 0), t, w, 768, 768, 48, ambient=.10, tint=(.5, .4, .9))
