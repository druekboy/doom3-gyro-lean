"""Doom Zoom: the hand from handrig.py, moved. Each picture: where the fist is, where the blade points, which way its edge leads. The wrist is worked out
from where the elbow must be, and only bends as far as one does. swing.py outdir size samples [names...]"""
import os; os.environ.setdefault('BEND', '128'); os.environ.setdefault('ROLL', '25'); os.environ.setdefault('LOOSE', '1')
import sys, math, numpy as np; sys.path.insert(0, '/home/claude/uz/sculpt'); A_ = sys.argv; sys.argv = ['x']; from handrig import *; sys.argv = A_
LEVEL, LOOK = -205., math.radians(float(os.environ.get('LOOK', 18)))          # where Doom's bullets leave him: five units under his eyes, and those are 41 over the floor. What cuts sideways cuts there, level with the floor
def level(x, y, phi, way):          # a hand on that level, a blade that lies in it, pointing to phi (0: right, 90: ahead, 180: left), the edge ahead of it. way 1: to the left, -1: back
    f = math.radians(phi); return ((x, y, LEVEL), (math.cos(f), math.sin(f), 0), (-math.sin(f)*way, math.cos(f)*way, 0), 'ik', 1)
K = V(200, 130, -360)          # the elbow
POSE = dict(
    rest=((45, 400, -165), (.30, .10, .95), (-.5, .85, 0)),
    # sideways: all of it in one level, where the bullets go
    L1=((125, 385, -235), (.62, .16, .77), (-.4, .9, -.3), 'ik'), L2=((195, 365, -212), (.84, .48, .25), (-.50, .84, -.1), 'ik'),
    L3=level(95, 390, 38, 1), L4=level(-35, 400, 52, 1), L5=level(-140, 385, 70, 1), L6=((-175, 370, -205), (-.34, .60, .72), (-.80, -.55, .1), 'ik'),
    T1=((-180, 370, -190), (-.56, .46, .69), None, 'ik'), T2=level(-155, 365, 172, -1),
    R3=level(-55, 385, 168, -1), R4=level(50, 390, 163, -1), R5=level(145, 375, 154, -1), R6=level(215, 355, 144, -1),
    O1=((62, 372, -100), (.12, -.08, .98), (-.3, 1, .1), (130, 250, -330)), O2=((85, 345, 5), (.10, -.34, .93), (0, .93, .34), (185, 265, -240), 1), O4=((105, 330, 50), (.10, -.52, .85), (0, .85, .52), (205, 255, -195), 1), O3=((0, 325, 55), (0, -.55, .83), (0, .83, .55), (8, 235, -190), 1),
    S1=((0, 385, 10), (0, .22, .97), (0, .97, -.22), (0, 230, -230), 1), S2=((0, 395, -95), (0, .66, .75), (0, .75, -.66), (0, 210, -275), 1), S3=((0, 390, -165), (0, .84, .54), (0, .54, -.84), (0, 195, -310), 1), S4=((0, 380, -205), (0, .92, .39), (0, .39, -.92), (0, 190, -335), 1),
    U1=((25, 405, -180), (.12, .62, .78), (-.3, .7, -.6)),
)
p_ = un(V(.13, -.63, 0)); z_ = V(0, 0, 1); base = np.stack([p_, z_, np.cross(p_, z_)], 1)
def arm(b): b = math.radians(b); return p_*math.sin(b)+z_*math.cos(b)
def about(b):          # the forearm, turned in the wrist from how it was built to b
    d = math.radians(b-BEND); q = np.cross(z_, p_); c, s = math.cos(d), math.sin(d); k = np.array([[0, -q[2], q[1]], [q[2], 0, -q[0]], [-q[1], q[0], 0]]); R = np.eye(3)+s*k+(1-c)*(k@k); return R
SHOULDER, UPPER, FORE = V(185, -10, -262), 300., 262.          # millimetres from his eyes; to the elbow; to the wrist
ULNAR, FLEX = (100., 151.), (-40., 42.)          # how far it goes sideways (the angle from the blade to the arm), and up and down. Measured from his films, and less: he bends further than most, and wears no iron
def rz(t): c, n = math.cos(t), math.sin(t); return np.array([[c, -n, 0], [n, c, 0], [0, 0, 1.]])
def elbow(T, P, free=False):          # where the elbow can be, and there where the wrist has to bend the least. The sword may turn in the grip a little (g)
    best = None
    for g in (range(-180, 180, 10) if free else range(-36, 37, 6)):
        Tg = T@rz(math.radians(g)); w = V(*P)+Tg@WRIST; d = w-SHOULDER; L = np.linalg.norm(d); sh = SHOULDER.copy(); far = 0
        if L > (UPPER+FORE)*.985: far = L-(UPPER+FORE)*.985; sh = w-d/L*(UPPER+FORE)*.985; d = w-sh; L = np.linalg.norm(d)          # (the shoulder comes along)
        u = d/L; h = (UPPER**2-FORE**2+L*L)/(2*L); r = math.sqrt(max(0, UPPER**2-h*h)); e1 = un(np.cross(u, V(0, 0, 1))); e2 = np.cross(u, e1)
        for i in range(90):
            t = 2*math.pi*i/90; e = sh+u*h+(e1*math.cos(t)+e2*math.sin(t))*r; f = Tg.T@un(e-w); b = math.degrees(math.atan2(f@p_, f@z_)) % 360; x = math.degrees(math.asin(np.clip(f@np.cross(p_, z_), -1, 1)))
            c = max(0, ULNAR[0]-b, b-ULNAR[1])*3+max(0, FLEX[0]-x, x-FLEX[1])*3+abs(x)*.35+abs(b-128)*.12+max(0, e[2]+238)*.6+max(0, sh[0]-90-e[0])*.2+abs(g)*(0 if free else .15)+far*.5
            if best is None or c < best[0]: best = (c, e, b, x, sh, g)
    return best
def bend(f):          # from how it was built to f (in the hand's own directions): first this way, then that
    b = math.degrees(math.atan2(f@p_, f@z_)) % 360; b = 188. if b > 250 else float(np.clip(b, 112, 188)); R = about(b); q = np.cross(p_, z_); x = math.asin(float(np.clip(un(f)@q, -1, 1))); x = float(np.clip(x, -1., 1.)); a0 = arm(b); a1 = a0*math.cos(x)+q*math.sin(x); ax = np.cross(a0, a1); n = np.linalg.norm(ax)
    if n < 1e-6: return R, b, 0
    ax /= n; k = np.array([[0, -ax[2], ax[1]], [ax[2], 0, -ax[0]], [-ax[1], ax[0], 0]]); t = abs(x); return (np.eye(3)+math.sin(t)*k+(1-math.cos(t))*(k@k))@R, b, math.degrees(x)
TURN = {}
def place(nm):
    P, B, E = POSE[nm][:3]; ik = len(POSE[nm]) > 3 and POSE[nm][3] == 'ik'; free = E is None; el = V(*POSE[nm][3]) if len(POSE[nm]) > 3 and not ik else K; B = un(V(*B)); E = V(-.3, .2, .9) if free and ik else -un(el-V(*P)) if free else V(*E); N = un(-(E-B*(E@B))); T = np.stack([N, B, np.cross(N, B)], 1)@base.T; c = None
    if ik: c, el, b, x, sh, g = elbow(T, P, free); T = T@rz(math.radians(g)); TURN[nm] = -math.radians(g); print(f'{nm}: grip {g}, wrist {b:.0f} sideways, {x:.0f} up or down; elbow {el.round()}; shoulder moved {np.linalg.norm(sh-SHOULDER):.0f}; strain {c:.0f}', flush=True)
    F = T.T@un(el-V(*P)-T@WRIST)
    if ik: c_, s_ = math.cos(LOOK), math.sin(LOOK); Q = np.array([[1, 0, 0], [0, c_, -s_], [0, s_, c_]]); P, T = Q@V(*P), Q@T          # he looks down at it a little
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
        for ob in obs: ob.matrix_world = four(T@R, t+T@(w-R@w)) if isarm(ob) else four(T@rz(TURN.get(nm, 0))@Z_@(FAT if nm not in TURN and ob.name[:5] in ('blade', 'broke') else np.eye(3)), t) if (len(POSE[nm]) > 4 or nm in TURN) and ob.name[:5] in ('blade', 'broke', 'guard') else four(T, t)
        for la in LA: la.data.energy = la['e']*(.6 if POSE[nm][0][0] < -50 else .8 if nm[0] in 'R' else 1.)
        if first: eyes(f'{OUT}/{nm}.png', W_, W_*9//16, 78., S_); first = False; bpy.context.scene.render.use_persistent_data = True
        else: bpy.context.scene.render.filepath = f'{OUT}/{nm}.png'; bpy.ops.render.render(write_still=True)
