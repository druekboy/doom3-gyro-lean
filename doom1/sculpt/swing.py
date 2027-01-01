"""Doom Zoom: the hand from handrig.py, moved. Each picture: where the fist is, where the blade points, which way its edge leads. The wrist is worked out
from where the elbow must be, and only bends as far as one does. swing.py outdir size samples [names...]"""
import os; os.environ.setdefault('BEND', '128'); os.environ.setdefault('ROLL', '25'); os.environ.setdefault('LOOSE', '1')
import sys, math, numpy as np; sys.path.insert(0, '/home/claude/uz/sculpt'); A_ = sys.argv; sys.argv = ['x']; from handrig import *; sys.argv = A_
LEVEL, LOOK = -205., math.radians(float(os.environ.get('LOOK', 18)))          # where Doom's bullets leave him: five units under his eyes, and those are 41 over the floor. What cuts sideways cuts there, level with the floor
def level(x, y, phi, way):          # a hand on that level, a blade that lies in it, pointing to phi (0: right, 90: ahead, 180: left), the edge ahead of it. way 1: to the left, -1: back
    f = math.radians(phi); return ((x, y, LEVEL), (math.cos(f), math.sin(f), 0), (-math.sin(f)*way, math.cos(f)*way, 0), 'ik', 1)
K = V(200, 130, -360)          # the elbow
def chop(y, z, over, wrist, side=22.):          # the fist on the middle line; the blade so far over from straight up; the wrist so much open, and bent up a little: that is what takes the arm off to the right
    o, w, x = (math.radians(v) for v in (over, wrist, side)); B, E = V(0, math.sin(o), math.cos(o)), V(0, math.cos(o), -math.sin(o)); F = math.cos(x)*(math.cos(w)*B-math.sin(w)*E)+math.sin(x)*V(1, 0, 0)
    return (0, y, z), tuple(B), tuple(E), tuple(V(0, y, z)+F*330), 1
def lift(y, z, over, wrist, side=22., x0=0., lean=0.):          # the same from below, the edge up; and with the point straight down
    o, w, x = (math.radians(v) for v in (over, wrist, side)); B, E = V(lean, math.sin(o), math.cos(o)), V(0, -math.cos(o), math.sin(o)); B = un(B); F = math.cos(x)*(math.cos(w)*B-math.sin(w)*E)+math.sin(x)*V(1, 0, 0)
    return (x0, y, z), tuple(B), tuple(E), tuple(V(x0, y, z)+F*330), 1
def point(at, B, n, wrist, far=330):          # the blade where it is told to point, n: which way the arm lies from it
    B = un(V(*B)); N = un(V(*n)-B*(V(*n)@B)); w = math.radians(wrist); F = math.cos(w)*B+math.sin(w)*N; return at, tuple(B), tuple(-N), tuple(V(*at)+F*far), 1
POSE = dict(
    rest=((45, 400, -165), (.30, .10, .95), (-.5, .85, 0)),
    L1=((120, 385, -120), (.60, .0, .80), (-.4, .9, -.3)),
    O1=((62, 372, -100), (.12, -.08, .98), (-.3, 1, .1), (130, 250, -330)), O2=((85, 345, 5), (.10, -.34, .93), (0, .93, .34), (185, 265, -240), 1), O4=((105, 330, 50), (.10, -.52, .85), (0, .85, .52), (205, 255, -195), 1), O3=chop(325, 62, -33, 118),
    S1=chop(385, 15, 13, 138), S2=chop(400, -85, 40, 148), S3=chop(395, -160, 54, 150), S4=chop(385, -215, 64, 150), S5=chop(370, -262, 62, 150),          # straight down the middle, the elbow to the right of it; at the end the fist is out of the picture and the blade is not
    V0=((8, 350, -98), (.80, .52, -.30), None, (150, 120, -250)), V1=lift(375, -130, 112, 132, 22, 22), V2=lift(405, -150, 82, 140), V3=lift(425, -80, 52, 145), V4=lift(405, 15, 26, 145), V5=lift(365, 92, 2, 140), V6=lift(335, 168, -14, 135),          # up through the middle, out at the top
    D0=lift(345, 128, 150, 132, 26), D1=lift(345, 62, 170, 130, 28), D2=lift(410, -130, 172, 118, 52), D3=lift(410, -205, 172, 118, 56),          # the point straight down, and into it
    Q1=point((58, 372, -160), (-.20, .90, .38), (.8, .1, -.55), 139), Q2=point((26, 322, -148), (-.05, .95, .36), (.9, .0, -.42), 124), Q3=point((4, 292, -122), (-.004, .96, .30), (.9, .0, -.42), 118),          # the stab: the wrist tips over, the arm draws back
    Y1=point((3, 372, -116), (-.003, .965, .25), (.9, .0, -.42), 126), Y2=point((0, 462, -100), (0, .98, .185), (.9, .0, -.42), 142), Y3=point((0, 425, -106), (0, .975, .205), (.9, .0, -.42), 138),          # and out
    H1=point((175, 330, -165), (.50, -.50, .70), (.2, -.9, -.3), 112), H2=point((6, 470, -70), (.44, -.66, .60), (.3, -.85, -.35), 112), H3=point((48, 410, -135), (.40, -.30, .86), (.3, -.8, -.1), 116),          # the hilt, into his face
    G0=point((78, 392, -168), (-.16, .80, .57), (.7, .1, -.6), 142),          # whole again: held before him, so that he can see it
    K1=((52, 395, -200), (.22, .30, .93), (-.8, .5, 0)), K2=((40, 470, -165), (.08, .52, .85), (-.92, .30, 0)), K3=((30, 530, -112), (-.02, .66, .75), (-.97, .20, 0)), K4=((32, 515, -146), (.01, .58, .81), (-.95, .25, 0)),          # held up high, and she sets fire to it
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
TURN = {k: math.radians(-27) for k in ('Q2', 'Q3', 'Y1', 'Y2', 'Y3')}          # (the guard level, when he aims along it)
TR = json.load(open('/home/claude/uz/sculpt/trace.json')); DEEP = float(os.environ.get('DEEP', 350)); TG, TH = math.tan(math.radians(39)), math.tan(math.radians(33))
def rays(a, b): a, b = un(a), un(b); v = np.cross(a, b); c = a@b; k = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]); return np.eye(3)+k+k@k/(1+c)
def traced(nm):          # one of his own poses (trace.py): in the same place in the picture, and seen from the same side
    q = TR[ALSO.get(nm, nm)]; x, y = SHIFT.get(nm, q['at']); mine = V((x-.5)*2*TG, 1, (.5-y)*2*TG*9/16); R = rays(q['P'], mine); T = R@np.array(q['T']); return mine/np.linalg.norm(mine)*DEEP/40, T, *bend(T.T@(R@np.array(q['F'])))
# out of the picture with it on both sides: what he can't stop. And a little further in where he had it half out of his film
ALSO = dict(LX='L7', RX='R5', BX='L2', T0='T1'); SHIFT = dict(LX=(-.09, .70), RX=(1.02, .70), BX=(.99, .69), T0=(.03, .63), T1=(.085, .615), T2=(.145, .625), R2=(.235, .695))
# --- sideways. What his films say: the wrist stays as it is, all the way. So the hand and the forearm are one piece here (STIFF: the one angle between the blade and the arm),
# and what moves is the shoulder, the elbow, and the forearm round its own axis. While it cuts, the blade is level with the ground: from that, and from where
# the fist is, follows where the elbow is and where the blade points; nothing else is left to choose
STIFF = math.radians(float(os.environ.get('STIFF', 128))); CUT, TILT = float(os.environ.get('CUT', -135)), math.radians(float(os.environ.get('TILT', 8)))
def solid(P, F, rho):          # rho: how far the forearm is rolled. 0: the blade straight up from it
    u = un(V(0, 0, 1)-F*F[2]); v = np.cross(F, u); B = math.cos(STIFF)*F+math.sin(STIFF)*(math.cos(rho)*u+math.sin(rho)*v); N = (F-math.cos(STIFF)*B)/math.sin(STIFF); return np.stack([N, B, np.cross(N, B)], 1)@base.T, B
def evenly(F):          # the two rolls at which the blade is level: palm up, palm down
    u = un(V(0, 0, 1)-F*F[2]); c = -math.cos(STIFF)*F[2]/(math.sin(STIFF)*u[2]); r = math.acos(float(np.clip(c, -1, 1))); return r
def reach(P, low, want):          # which way the forearm goes from there, with the elbow as far from the shoulder as it is
    best = None
    for d in np.arange(-112, 15, .5):
        q = math.radians(d); F = V(math.cos(q)*math.cos(low), math.sin(q)*math.cos(low), -math.sin(low)); T, _ = solid(P, F, 0); E = P+F*(FORE+62); off = abs(np.linalg.norm(E-SHOULDER)-UPPER); c = abs(d-want)
        if best is None or c < best[0]-.01: best = (c, F, d, off)
    return best
RIG = dict(          # the fist (right, ahead); the roll: 1 palm up, -1 palm down, and between them over the top; which way the forearm comes (-90: straight from behind, 0: from the right)
    L2=((188, 350), 1, -106), L3=((66, 392), 1, -98), L4=((-40, 400), 1, -88), L5=((-128, 385), 1, -76), L6=((-205, 350), 1, -64), LX=((-275, 290), 1, -46),
    T0=((-262, 318), .45, -46), T1=((-226, 335), 0., -50), T2=((-205, 348), -.55, -54), R2=((-172, 362), -1, -58),
    R3=((-108, 385), -1, -62), R4=((-20, 402), -1, -66), R5=((95, 392), -1, -72), R6=((200, 350), -1, -78), RX=((300, 290), -1, -84), BX=((232, 322), .5, -96),
)
LOW = math.radians(float(os.environ.get('LOW', 18)))
def rigid(nm):
    (x, y), r, want, *lo = RIG[nm]; P = V(x, y, CUT); _, F, d, c = reach(P, math.radians(lo[0]) if lo else LOW, want); T, B = solid(P, F, r*evenly(F)*SIDE); c_, s_ = math.cos(TILT), math.sin(TILT); Q = np.array([[1, 0, 0], [0, c_, -s_], [0, s_, c_]])
    print(f'{nm}: blade {math.degrees(math.atan2(B[1], B[0])):.0f} round, {math.degrees(math.asin(B[2])):.0f} up; forearm {d:.0f}; shoulder off by {c:.0f}', flush=True); return Q@P/40, Q@T, *bend(T.T@F)
SIDE = float(os.environ.get('SIDE', -1))
MIX = dict(W0=('V6', 'O4', .30, 25), W1=('V6', 'O4', .58, 18), W2=('V6', 'O4', .84, 6))          # from one to the other: how far, and how much higher on the way
def turned(A, B, k): q = mathutils.Matrix(A.tolist()).to_quaternion().slerp(mathutils.Matrix(B.tolist()).to_quaternion(), k); return np.array(q.to_matrix())
def place(nm):
    if nm in MIX:
        a, b, k, hi = MIX[nm]; A_, B_ = place(a), place(b); return A_[0]*(1-k)+B_[0]*k+V(0, 0, hi/40), turned(A_[1], B_[1], k), turned(A_[2], B_[2], k), A_[3]*(1-k)+B_[3]*k, A_[4]*(1-k)+B_[4]*k
    if nm in RIG: return rigid(nm)
    if (nm in TR or nm in ALSO) and nm not in POSE: return traced(nm)
    P, B, E = POSE[nm][:3]; ik = len(POSE[nm]) > 3 and POSE[nm][3] == 'ik'; free = E is None; el = V(*POSE[nm][3]) if len(POSE[nm]) > 3 and not ik else K; B = un(V(*B)); E = V(-.3, .2, .9) if free and ik else -un(el-V(*P)) if free else V(*E); N = un(-(E-B*(E@B))); T = np.stack([N, B, np.cross(N, B)], 1)@base.T; c = None
    if ik: c, el, b, x, sh, g = elbow(T, P, free); T = T@rz(math.radians(g)); TURN[nm] = -math.radians(g); print(f'{nm}: grip {g}, wrist {b:.0f} sideways, {x:.0f} up or down; elbow {el.round()}; shoulder moved {np.linalg.norm(sh-SHOULDER):.0f}; strain {c:.0f}', flush=True)
    F = T.T@un(el-V(*P)-T@WRIST)
    if ik: c_, s_ = math.cos(LOOK), math.sin(LOOK); Q = np.array([[1, 0, 0], [0, c_, -s_], [0, s_, c_]]); P, T = Q@V(*P), Q@T          # he looks down at it a little
    return (V(*P)/40, T)+((np.eye(3), 128., 0.) if nm == 'rest' else bend(F))
def four(R, t): m = np.eye(4); m[:3, :3] = R; m[:3, 3] = t; return mathutils.Matrix(m.tolist())
if __name__ == '__main__':
    OUT, W_, S_ = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); names = sys.argv[4:] or [*POSE, *RIG, *MIX]; reset(); h = Hand(np.eye(3), V(0, 0, 0)); h.armor(); h.grip(); h.blade(0); obs = [o for o in bpy.data.objects if o.type == 'MESH']
    up_ = Hand(np.eye(3), V(0, 0, 0)); up_.mat = h.mat; c = Clay(); c.egg((0, 0, 0), (60, 60, 58)).cone((0, 0, 0), (0, 0, 300), 58, 76, 20); up_.soft(c, 2.2, 'upper', 'aab0b8', h.m('steel', lambda: steel('steel'))); UP = bpy.data.objects['upper']
    isarm = lambda o: o.name.split('.')[0] in ('w0', 'w1', 'w2', 'cuff', 'rim', 'v0', 'v1', 'v9', 'rivet'); w = WRIST/40; o = V(0, 9, 0); k = float(os.environ.get('LIGHT', .62))
    [lamp(tuple(V(*p)+o), tuple(o), e*k, z, c) for p, e, z, c in (((-7, -11, 9), 1500, 3, (1, .95, .88)), ((9, -8, 5), 1000, 3, (.72, .82, 1)), ((-5, -10, -4), 300, 3, (1, .7, .5)), ((-9, 5, 8), 1100, 5, (.9, .92, 1)))]
    LA = [q for q in bpy.data.objects if q.type == 'LIGHT']
    for la in LA: la['e'] = la.data.energy
    first = True; z = math.atan2(p_[0], -p_[1])-ROLL; c_, s_ = math.cos(z), math.sin(z); Z_ = np.array([[c_, -s_, 0], [s_, c_, 0], [0, 0, 1]]); thick = np.array([math.cos(ROLL), math.sin(ROLL), 0]); FAT = np.eye(3)+.45*np.outer(thick, thick)          # turned in the grip until the edge is where the arm goes; seen from straight behind it is a little thicker than it was
    for nm in names:
        t, T, R, b, x = place(nm); print(nm, round(b), round(x), flush=True)
        for ob in obs: ob.matrix_world = four(T@R, t+T@(w-R@w)) if isarm(ob) else four(T@rz(TURN.get(nm, 0))@Z_@(FAT if ob.name[:5] in ('blade', 'broke') else np.eye(3)), t) if (len(POSE.get(nm, ())) > 4 or nm in MIX) and ob.name[:5] in ('blade', 'broke', 'guard') else four(T, t)
        UP.hide_render = nm not in ('W0', 'W1', 'W2', 'O4', 'V3', 'V4', 'V5', 'V6', 'D2', 'D3')
        if not UP.hide_render:
            a_ = T@(R@(ARM*270/40)+w-R@w)+t; d_ = un(V(185, -10, -262)/40-a_); e1 = un(np.cross(d_, V(.3, 1, .2))); UP.matrix_world = four(np.stack([e1, np.cross(d_, e1), d_], 1), a_)
        for la in LA: la.data.energy = la['e']*(.6 if t[0]*40 < -50 else .8 if nm in RIG else 1.)
        if first: eyes(f'{OUT}/{nm}.png', W_, W_*9//16, 78., S_); first = False; bpy.context.scene.render.use_persistent_data = True
        else: bpy.context.scene.render.filepath = f'{OUT}/{nm}.png'; bpy.ops.render.render(write_still=True)
