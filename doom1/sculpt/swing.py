"""Doom Zoom: the hand from handrig.py, moved. Each picture: where the fist is, where the blade points, which way its edge leads. The wrist is worked out
from where the elbow must be, and only bends as far as one does. swing.py outdir size samples [names...]"""
import os; os.environ.setdefault('BEND', '128'); os.environ.setdefault('ROLL', '25'); os.environ.setdefault('LOOSE', '1')
import sys, math, numpy as np; sys.path.insert(0, '/home/claude/uz/sculpt'); A_ = sys.argv; sys.argv = ['x']; from handrig import *; sys.argv = A_
K = V(200, 130, -360)          # the elbow
POSE = dict(
    rest=((45, 400, -165), (.30, .10, .95), (-.5, .85, 0)),
    L1=((115, 390, -125), (.60, .0, .80), (-.4, .9, -.3)), L2=((185, 375, -75), (.80, -.12, .58), (-.4, .9, -.3)),
    L3=((95, 385, -90), (.72, .58, .38), (-.6, .8, -.15)), L4=((-5, 395, -110), (.05, .88, .47), (-1, .1, -.35)), L5=((-105, 385, -115), (-.70, .58, .42), (-.7, -.6, -.45)), L6=((-150, 370, -125), (-.84, .25, .48), (-.45, -.5, -.7)),
    R1=((-155, 370, -140), (-.90, .08, .42), (.3, .8, .5)),
    R3=((-60, 390, -130), (-.80, .55, .24), (.5, .7, .5)), R4=((55, 395, -115), (-.22, .87, .44), (.75, -.1, .65)), R5=((140, 380, -100), (.42, .68, .60), (.6, -.6, .5)), R6=((165, 372, -100), (.68, .16, .72), (.1, .9, -.3)),
    O1=((62, 372, -100), (.12, -.08, .98), (-.3, 1, .1), (130, 250, -330)), O2=((85, 345, 5), (.10, -.34, .93), (0, .93, .34), (185, 265, -240), 1), O4=((105, 330, 50), (.10, -.52, .85), (0, .85, .52), (205, 255, -195), 1), O3=((0, 325, 55), (0, -.55, .83), (0, .83, .55), (8, 235, -190), 1),
    S1=((0, 385, 10), (0, .22, .97), (0, .97, -.22), (0, 230, -230), 1), S2=((0, 395, -95), (0, .66, .75), (0, .75, -.66), (0, 210, -275), 1), S3=((0, 390, -165), (0, .84, .54), (0, .54, -.84), (0, 195, -310), 1), S4=((0, 380, -205), (0, .92, .39), (0, .39, -.92), (0, 190, -335), 1),
    U1=((25, 405, -180), (.12, .62, .78), (-.3, .7, -.6)),
)
p_ = un(V(.13, -.63, 0)); z_ = V(0, 0, 1); base = np.stack([p_, z_, np.cross(p_, z_)], 1)
def arm(b): b = math.radians(b); return p_*math.sin(b)+z_*math.cos(b)
def about(b):          # the forearm, turned in the wrist from how it was built to b
    d = math.radians(b-BEND); q = np.cross(z_, p_); c, s = math.cos(d), math.sin(d); k = np.array([[0, -q[2], q[1]], [q[2], 0, -q[0]], [-q[1], q[0], 0]]); R = np.eye(3)+s*k+(1-c)*(k@k); return R
def bend(f):          # from how it was built to f (in the hand's own directions): first this way, then that
    b = math.degrees(math.atan2(f@p_, f@z_)) % 360; b = 188. if b > 250 else float(np.clip(b, 112, 188)); R = about(b); q = np.cross(p_, z_); x = math.asin(float(np.clip(un(f)@q, -1, 1))); x = float(np.clip(x, -1., 1.)); a0 = arm(b); a1 = a0*math.cos(x)+q*math.sin(x); ax = np.cross(a0, a1); n = np.linalg.norm(ax)
    if n < 1e-6: return R, b, 0
    ax /= n; k = np.array([[0, -ax[2], ax[1]], [ax[2], 0, -ax[0]], [-ax[1], ax[0], 0]]); t = abs(x); return (np.eye(3)+math.sin(t)*k+(1-math.cos(t))*(k@k))@R, b, math.degrees(x)
def place(nm):
    P, B, E = POSE[nm][:3]; el = V(*POSE[nm][3]) if len(POSE[nm]) > 3 else K; B = un(V(*B)); E = V(*E); N = un(-(E-B*(E@B))); T = np.stack([N, B, np.cross(N, B)], 1)@base.T; F = T.T@un(el-V(*P)-T@WRIST)
    return (V(*P)/40, T)+((np.eye(3), 128., 0.) if nm == 'rest' else bend(F))
def four(R, t): m = np.eye(4); m[:3, :3] = R; m[:3, 3] = t; return mathutils.Matrix(m.tolist())
if __name__ == '__main__':
    OUT, W_, S_ = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); names = sys.argv[4:] or list(POSE); reset(); h = Hand(np.eye(3), V(0, 0, 0)); h.armor(); h.grip(); h.blade(0); obs = [o for o in bpy.data.objects if o.type == 'MESH']
    isarm = lambda o: o.name.split('.')[0] in ('w0', 'w1', 'w2', 'cuff', 'rim', 'v0', 'v1', 'v9', 'rivet'); w = WRIST/40; o = V(0, 9, 0); k = float(os.environ.get('LIGHT', .62))
    [lamp(tuple(V(*p)+o), tuple(o), e*k, z, c) for p, e, z, c in (((-7, -11, 9), 1500, 3, (1, .95, .88)), ((9, -8, 5), 1000, 3, (.72, .82, 1)), ((-5, -10, -4), 300, 3, (1, .7, .5)), ((-9, 5, 8), 1100, 5, (.9, .92, 1)))]
    LA = [q for q in bpy.data.objects if q.type == 'LIGHT']
    for la in LA: la['e'] = la.data.energy
    first = True; z = math.atan2(p_[0], -p_[1])-ROLL; c_, s_ = math.cos(z), math.sin(z); Z_ = np.array([[c_, -s_, 0], [s_, c_, 0], [0, 0, 1]]); thick = np.array([math.cos(ROLL), math.sin(ROLL), 0]); FAT = np.eye(3)+.45*np.outer(thick, thick)          # turned in the grip until the edge is where the arm goes; seen from straight behind it is a little thicker than it was
    for nm in names:
        t, T, R, b, x = place(nm); print(nm, round(b), round(x), flush=True)
        for ob in obs: ob.matrix_world = four(T@R, t+T@(w-R@w)) if isarm(ob) else four(T@Z_@(FAT if ob.name[:5] in ('blade', 'broke') else np.eye(3)), t) if len(POSE[nm]) > 4 and ob.name[:5] in ('blade', 'broke', 'guard') else four(T, t)
        for la in LA: la.data.energy = la['e']*(.5 if POSE[nm][0][0] < -50 else 1.)
        if first: eyes(f'{OUT}/{nm}.png', W_, W_*9//16, 78., S_); first = False; bpy.context.scene.render.use_persistent_data = True
        else: bpy.context.scene.render.filepath = f'{OUT}/{nm}.png'; bpy.ops.render.render(write_still=True)
