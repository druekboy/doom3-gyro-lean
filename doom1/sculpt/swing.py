"""Doom Zoom: the hand from handrig.py, moved. Each picture: where the fist is, where the blade points, which way its edge leads. The wrist is worked out
from where the elbow must be, and only bends as far as one does. swing.py outdir size samples [names...]"""
import os; os.environ.setdefault('BEND', '128'); os.environ.setdefault('ROLL', '25'); os.environ.setdefault('LOOSE', '1')
import sys, math, numpy as np; sys.path.insert(0, '/home/claude/uz/sculpt'); A_ = sys.argv; sys.argv = ['x']; from handrig import *; sys.argv = A_
K = V(200, 130, -360)          # the elbow
POSE = dict(
    rest=((45, 400, -165), (.30, .10, .95), (-.5, .85, 0)),
    # (no edge given: the hand sits on the arm the way a hand does, and the edge goes where the knuckles go. From his films with the ruler: the blade is never
    # in one line with the forearm; the way back begins with the forearm rolled over, back of the hand up, and the blade trails behind the hand all the way)
    L1=((115, 390, -125), (.60, .0, .80), (-.4, .9, -.3)), L2=((185, 375, -75), (.80, -.12, .58), (-.4, .9, -.3)),
    L3=((95, 385, -90), (.68, .50, .54), (-.6, .8, -.15)), L4=((-5, 395, -110), (.06, .72, .69), None, (290, 200, -300)), L5=((-105, 385, -115), (-.35, .46, .82), None, (290, 200, -300)), L6=((-150, 375, -130), (-.16, .22, .96), None, (260, 190, -330)),
    T1=((-165, 368, -95), (-.50, .74, .45), None, (150, 230, -330)), T2=((-140, 378, -98), (-.95, .27, .12), None, (110, 240, -350)),
    R3=((-55, 390, -106), (-.93, .33, .14), None, (130, 250, -360)), R4=((55, 395, -112), (-.90, .36, .24), None, (190, 250, -365)), R5=((150, 385, -122), (-.82, .42, .38), None, (275, 250, -370)), R6=((215, 372, -128), (-.66, .50, .56), None, (335, 240, -370)),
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
    P, B, E = POSE[nm][:3]; free = E is None; el = V(*POSE[nm][3]) if len(POSE[nm]) > 3 else K; B = un(V(*B)); E = -un(el-V(*P)) if free else V(*E); N = un(-(E-B*(E@B))); T = np.stack([N, B, np.cross(N, B)], 1)@base.T; F = T.T@un(el-V(*P)-T@WRIST)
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
        for la in LA: la.data.energy = la['e']*(.6 if POSE[nm][0][0] < -50 else .8 if nm[0] in 'R' else 1.)
        if first: eyes(f'{OUT}/{nm}.png', W_, W_*9//16, 78., S_); first = False; bpy.context.scene.render.use_persistent_data = True
        else: bpy.context.scene.render.filepath = f'{OUT}/{nm}.png'; bpy.ops.render.render(write_still=True)
