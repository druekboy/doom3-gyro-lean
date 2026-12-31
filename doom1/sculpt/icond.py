"""Doom Zoom: the icon. A D: Dracea, bent into his own letter. icond.py out.png which"""
import sys; sys.path.insert(0, '/home/claude/uz/sculpt'); from hud import *
S = 2.0          # dots for one dot of the icon
def X(x): return x*S/AX
def Y(y): return 200-(32-y)*S
def run_(P_): return [(X(x), Y(y), d*S, r*S) for x, y, d, r in P_]
def horn_d():          # another one: the letter as a horn, on a bone
    from oldbar import P, E, put, bone
    c = Clay(); c.tube(path(run_([(8.2, 28.5, 0, 3.6), (7.6, 24, 0, 2.9), (7.8, 16, 0, 2.6), (7.6, 8, 0, 2.9), (8.2, 3.6, 0, 3.6)])), .1, n=8); put(c, 'horn', .04, .5)
    h = run_([(9, 5.2, -1.4, 3.1), (16, 4.4, -1.6, 3.6), (23, 8.2, -1.8, 3.7), (25.6, 15.8, -2, 3.4), (22.6, 23.2, -2.2, 2.9), (16, 27.2, -2.4, 2.1), (8.4, 28.6, -2.6, .7)]); q = Clay(); q.tube(path(h), .06, n=10); pts = spline(h, 9)
    for i in range(4, len(pts)-6, 5):
        a, b, c_, r = pts[i]; t = pts[i+1]-pts[i-1]; t /= np.linalg.norm(t[:2]); n = V(-t[1], t[0]); q.tube(path([(a+n[0]*r*math.cos(g)*.95/AX*AX, b+n[1]*r*math.cos(g)*.95, c_-r*math.sin(g)*.95, .42*S+.07*r) for g in np.linspace(-.2, math.pi+.2, 9)]), .03, n=2)
    put(q, 'ear', .04, .5)
def dragon_d():
    D.rng = np.random.default_rng(4)
    B = run_([(9.0, 11.5, -3.4, 2.5), (8.4, 16, -1, 3.1), (8.4, 22, 0, 3.2), (8.5, 26.4, 0, 3.2), (9.8, 28, 0, 3.2), (13.5, 28.2, 0, 3.2), (19.5, 27.2, 0, 3.2), (24.6, 23, 0, 3.1), (26.7, 16.8, 0, 3.0), (24.8, 10.2, 0, 2.8), (19.8, 6.0, 0, 2.5), (14, 5.0, 1, 1.9), (9, 5., 2, 1.)])
    dragon(B, None, None, 1, crest=.62, tuft=False, u0=(-1, -.1, 0)); f = V(-1, -.42, -.22); f /= np.linalg.norm(f); dragon(None, (X(12.2), Y(8.6), -5*S), tuple(f), 1.72, up=(-.2, 0, 1), jaw=16, ant=1.1, mane=.55, gaze=.2, whisk=.35, big=1.5)
if __name__ == '__main__':
    out, which = sys.argv[1:3]; reset(); D.mats()
    if which == 'horn':
        for q, (sc, bp) in dict(head=(15, .030), scale=(0, 0)).items(): D.MATS[q] = skin(q, .8, scale=0, bump=.004, spec=.2, noise=0)
    dict(dragon=dragon_d, horn=horn_d)[which](); w = 32*S*U; c = V(w/2, 0, 16*S*U)
    lamp(c+V(-8, -16, 12), c, 5200, 5, (1, .98, .95)); lamp(c+V(10, -6, -4), c, 1500, 4, (.8, .85, 1)); shoot(out, c+V(0, -40, 1.), c, w, 768, 768, 14, ambient=.2, tint=(.7, .72, .8)); classes(); bpy.context.scene.cycles.use_denoising = False; bpy.context.scene.cycles.samples = 6; bpy.context.scene.render.filepath = out.replace('.png', '_id.png'); bpy.ops.render.render(write_still=True)
