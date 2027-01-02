"""CONFRONT: the stage. level.py static-dir. L x0 x1 y thick look (thick 0 = ground), W water, B bridge, D deco; S sniper, T cannon, H head, P box with a letter; R wave (when, floor, who, how many, side), C flyer (when, height, letter)"""
import sys, os
O = []; E, M, R_, F = 0, 1, 2, 3; S_, M_, L_, F_, RR, B_ = range(6)
def add(k, *a): O.append((k, *a))
G = lambda x0, x1, y=300, look=E: add('L', x0, x1, y, 0, look)
B = lambda x0, x1, y, look=E, t=26: add('L', x0, x1, y, t, look)
sn = lambda x, y, who=0: add('S', x, y, who); tu = lambda x, y: add('T', x, y); he = lambda x, y: add('H', x, y); bx = lambda x, y, l: add('P', x, y, l)
wave = lambda at, y, who, n, side=1: add('R', at, y, who, n, side); fly = lambda at, y, l: add('C', at, y, l); de = lambda x, y, w: add('D', x, y, w)
# ---- the jungle. First he may just run and shoot
G(-200, 980); de(250, 300, 0); de(700, 300, 2); B(420, 640, 220); wave(40, 300, 0, 3); wave(170, 300, 0, 3); fly(230, 110, M_); wave(330, 300, 0, 4)
B(760, 930, 220); sn(850, 220)
G(1070, 1540); de(1190, 300, 1); B(1160, 1330, 220); B(1300, 1480, 140); sn(1400, 140); wave(700, 300, 0, 4); wave(780, 220, 0, 2); bx(1500, 250, S_); wave(950, 300, 1, 1)
# water, and boards over it
add('W', 1540, 2120, 318); B(1600, 1740, 236); B(1800, 1960, 180); B(1985, 2110, 236); sn(1900, 180); wave(1230, 236, 0, 3); wave(1400, 300, 0, 2); tu(2160, 262)
G(2120, 2760); de(2420, 300, 0); tu(2360, 250); B(2250, 2420, 200); B(2500, 2700, 220); sn(2640, 220); fly(1900, 120, RR); wave(1820, 300, 0, 4); wave(2000, 300, 1, 2); wave(2050, 300, 0, 2, -1)
B(2790, 2880, 262); G(2910, 3320, 300); B(2960, 3100, 210); B(3130, 3290, 130); sn(3210, 130); bx(3060, 158, L_); tu(3300, 254); wave(2350, 300, 0, 4); wave(2500, 210, 0, 2); wave(2560, 300, 1, 2)
add('W', 3320, 3720, 318); B(3400, 3520, 230); B(3580, 3700, 160); sn(3640, 160); wave(2900, 230, 0, 2)
G(3720, 4700); de(3900, 300, 2); de(4300, 300, 1); B(3830, 4010, 220); B(4060, 4230, 140); B(4290, 4460, 220); tu(3960, 262); sn(4150, 140); tu(4250, 250); sn(4400, 220); fly(3450, 90, F_); wave(3250, 300, 0, 5); wave(3500, 300, 2, 1); wave(3620, 300, 0, 4); wave(3700, 300, 0, 2, -1); wave(3900, 300, 1, 3); de(4690, 300, 3)
# ---- the bridge. It starts when he is on it, and it is as fast as he is
add('B', 4700, 5212, 300); add('B', 5300, 5684, 300); add('B', 5770, 5962, 300); wave(4420, 300, 0, 2); wave(4660, 300, 0, 2); wave(4900, 300, 0, 2); wave(5120, 300, 0, 1); fly(4560, 100, S_)
G(5962, 7330); de(5990, 300, 3); de(6200, 300, 0); B(6080, 6240, 220); sn(6200, 220); tu(6330, 250); B(6360, 6520, 200); sn(6470, 200); wave(5500, 300, 0, 4); wave(5700, 220, 0, 2); wave(5900, 300, 1, 3); bx(6560, 250, M_); B(6650, 6790, 156); B(6790, 6880, 206); B(6880, 6950, 254)          # steps, before the wall
add('K', 6600, 1, 0)          # the wall
# ---- the base. Nothing goes on until what holds the gate is out
S5, SN, HE = 5, 4, 6
G(7330, 8200, 300, S5); gates = []
def gate(x, kind, tic=0): add('G', x, 300, kind, tic); gates.append(x); return len(gates)-1
def node(x, y, g): add('E', x, y, g)
g = gate(8060, 0); node(7930, 150, g); node(7990, 252, g); B(7760, 7900, 216, S5)
gate(8150, 1, 0); gate(8345, 1, 50); G(8290, 8900, 300, S5); B(8200, 8290, 262, S5)
g = gate(8640, 0); node(8480, 130, g); node(8580, 200, g); node(8530, 262, g); B(8380, 8500, 216, S5); tu(8410, 140); wave(8060, 300, 0, 3, -1); fly(8100, 90, S_)
gate(8760, 2, 0); gate(8860, 2, 60); gate(9030, 1, 30); B(8710, 8900, 214, S5); sn(8860, 214); G(8990, 9500, 300, S5); B(8900, 8990, 300, S5); wave(8420, 300, 0, 3); bx(8800, 200, RR)
g = gate(9330, 0); node(9170, 130, g); node(9280, 170, g); node(9230, 262, g); B(9090, 9210, 214, S5); B(9225, 9315, 136, S5); tu(9100, 262); sn(9260, 300); wave(8800, 300, 0, 2, -1)
G(9500, 10900, 300, S5); fly(9330, 100, L_); add('K', 9560, 2, 0); B(9610, 9760, 220, S5)
# ---- up, between two waterfalls
G(10900, 11260, 262, R_); wave(10380, 300, 0, 3); wave(10500, 300, 1, 2); sn(11040, 262)
add('V', 10560, -1500); CX = 10560
U = [(330, 520, 212), (90, 280, 176), (20, 160, 100), (230, 400, 76), (430, 620, 24), (270, 410, -30), (60, 230, -66), (20, 150, -142), (240, 420, -160), (450, 630, -214), (300, 440, -286), (90, 270, -318), (20, 170, -396), (220, 380, -420), (430, 620, -470), (480, 630, -548), (270, 430, -560), (60, 230, -600), (20, 150, -678), (200, 360, -712), (400, 600, -742), (470, 630, -818), (270, 420, -840), (70, 240, -880), (20, 170, -956), (230, 400, -980), (430, 620, -1030), (290, 440, -1106), (480, 610, -1126)]
for x0, x1, y in U: B(CX+x0, CX+x1, y, R_, 30)
p = lambda y: CX-y          # when the top of the picture is there
ro = lambda x, y, every, late=0: add('O', CX+x, y, every, late)
sn(CX+560, 24, 0); tu(CX+500, -40); ro(330, 60, 74); wave(p(10), 24, 0, 2); sn(CX+70, -142, 0); bx(CX+320, -206, M_); ro(160, -160, 66, 20); wave(p(-200), -66, 1, 2, -1); sn(CX+580, -214, 1); tu(CX+80, -250); ro(480, -330, 60); wave(p(-380), -318, 0, 2, -1); sn(CX+60, -396, 0); tu(CX+300, -480); fly(p(-420), 110, S_); ro(140, -480, 52, 10); ro(560, -480, 70, 40); sn(CX+590, -548, 1); wave(p(-600), -560, 1, 2); tu(CX+430, -640); sn(CX+50, -678, 0); ro(300, -700, 56); wave(p(-740), -742, 0, 3); sn(CX+600, -818, 1); bx(CX+340, -890, B_); ro(140, -820, 54, 20); ro(520, -860, 62); tu(CX+110, -1010); sn(CX+60, -956, 0); wave(p(-1000), -980, 1, 2, -1); sn(CX+560, -1030, 1); ro(360, -1000, 48)
T = -1200
B(CX, CX+640, T, R_, 44); B(CX+70, CX+210, T-80, R_, 30); B(CX+430, CX+570, T-80, R_, 30); add('K', CX, 3, 0)
# ---- snow. Who stands up there gets hit
q = lambda x: x+1500
G(11200, 12080, T, SN); de(11420, T, 11); de(11700, T, 12); wave(q(11300), T, 0, 4); wave(q(11420), T-80, 0, 2);  B(11820, 11980, T-80, SN); sn(11920, T-80, 0); fly(q(11250), 110, M_); sn(12040, T, 2); de(12010, T, 12)
G(12170, 13060, T, SN); add('M', 12720, T, 0); de(12260, T, 11); wave(q(11650), T, 0, 4); wave(q(11800), T, 0, 2, -1); de(12600, T, 12); tu(12930, T-14); sn(12880, T, 2); B(12620, 12780, T-80, SN); sn(12700, T-80, 1); B(12840, 12990, T-150, SN); bx(12950, T-60, L_); wave(q(12250), T, 1, 3); de(12990, T, 11)
G(13140, 14060, T, S5); de(13200, T, 14); B(13060, 13140, T-36, SN); tu(13360, T-14); tu(13450, T-74); B(13500, 13650, T-84, S5); sn(13600, T-84, 0); tu(13700, T-14); add('M', 13900, T, 1); wave(q(12700), T, 0, 4); wave(q(12900), T, 0, 2, -1); fly(q(12950), 90, RR)
G(14150, 15118, T, SN); wave(q(13600), T, 0, 3); bx(14200, T-120, S_); add('K', 14460, 5, 0)          # and then the quiet: a plain, and nobody on it. At its end is the gate
# ---- hell. Doom's own
G(15120, 15900, T, HE); de(15300, T, 16); de(15560, T, 17); wave(q(15170), T, 1, 4); wave(q(15330), T, 2, 2); B(15520, 15680, T-80, HE); he(15760, T-90); de(15840, T, 16); wave(q(15400), T, 3, 3); fly(q(15250), 100, F_)
G(16000, 16560, T, HE); B(15900, 16000, T-46, HE); add('A', 16180, T, 0); de(16080, T, 19); B(16240, 16400, T-80, HE); B(16420, 16550, T-160, HE); sn(16500, T-160, 1); he(16330, T-140); wave(q(15560), T, 2, 3); wave(q(15700), T, 1, 2, -1); wave(q(15830), T, 3, 4); add('A', 16500, T, 0); bx(16440, T-56, B_)
G(16660, 17300, T, HE); B(16560, 16660, T-56, HE); B(16720, 16880, T-84, HE); B(16930, 17080, T-160, HE); sn(17030, T-160, 1); de(16760, T, 18); de(16900, T, 15); he(17060, T-70); wave(q(16050), T, 2, 3); wave(q(16200), T, 1, 5); wave(q(16350), T, 3, 4)
G(17390, 20400, T, F); add('A', 17480, T, 0); B(17540, 17690, T-80, F); sn(17620, T-80, 1); add('A', 17760, T, 0); de(17600, T-335, 20); de(17440, T-335, 6); fly(q(17100), 90, S_); wave(q(17000), T, 2, 3); wave(q(17150), T, 3, 3); bx(17800, T-60, M_); de(17850, T-335, 10)
B(17960, 18110, T-80, F); B(18130, 18240, T-156, F); add('K', 17900, 4, 0)
for x in (18760, 19060, 19340): de(x, T, 8)
add('X', 19560, 17900+1500)
for x, l in ((0, 0), (4700, 1), (5985, 0), (7110, 4), (10090, 2), (11201, 5), (13200, 6), (14110, 5), (15120, 7), (16900, 3)): add('Z', x, l)
for x, y, n in ((0, 0, 'THE JUNGLE'), (7270, 0, 'BASE CORRIDOR'), (10230, 0, 'WATERFALL ASCENT'), (11230, -1500, 'THE SNOWFIELD'), (15130, -1500, 'HELL')): add('N', x, y, 0, n)
# the picture is no wider than 512: what hangs over the falls moves together
def in_(x): return CX+round((x-CX)*.8)
for k, a in enumerate(O):
    if a[0] == 'L' and CX <= a[1] <= CX+640 and a[2] <= CX+640 and a[3] < 262 and a[1] != CX: O[k] = (a[0], in_(a[1]), in_(a[2]), *a[3:])
    elif a[0] == 'L' and a[1] == CX and a[3] == T: O[k] = (a[0], CX, CX+512, *a[3:])
    elif a[0] in 'STPO' and CX < a[1] < CX+640 and a[2] < 262: O[k] = (a[0], in_(a[1]), *a[2:])
# more of the plain: whatever comes after it stands so much further on
MORE = 620
def on(v, lim): return v+MORE if v >= lim else v
for k, a in enumerate(O):
    t = a[0]
    if t in 'LWB': O[k] = (t, on(a[1], 14461), on(a[2], 14461), *a[3:])
    elif t in 'RC': O[k] = (t, on(a[1], 14461+1500), *a[2:])
    elif t == 'X': O[k] = (t, a[1]+MORE, a[2]+MORE)
    elif t == 'K': O[k] = (t, a[1]+MORE if a[1] >= 14460 else a[1], *a[2:])
    else: O[k] = (t, on(a[1], 14461), *a[2:])
# ---- is it possible? From every floor a jump has to lead on
LEAP, GR, RUN = 12.3, .76, 4.7
def reach(dy):          # how far he gets, sideways, until he is dy higher than he was
    v = -LEAP; y = 0; t = 0
    while True:
        v = min(v+GR, 12.5); y += v; t += 1
        if v > 0 and y >= -dy: return t*RUN
        if t > 200: return 0
TOP = LEAP**2/2/GR-6
L = [(a[1], a[2], a[3]) for a in O if a[0] == 'L']+[(a[1], a[2], a[3]+30) for a in O if a[0] == 'W']+[(a[1], a[2], a[3]) for a in O if a[0] == 'B']
go = {i for i, l in enumerate(L) if l[0] <= 90 <= l[1]}; todo = list(go)
while todo:
    a = L[todo.pop()]
    for i, b in enumerate(L):
        if i in go: continue
        up = a[2]-b[2]; gap = max(0, b[0]-a[1], a[0]-b[1])
        if up < TOP and gap < reach(max(up, -200))-14: go.add(i); todo.append(i)
bad = [L[i] for i in range(len(L)) if i not in go]; print('cannot be reached:', bad); print('end reached:', any(L[i][1] >= 20600 for i in go), ' jump', round(TOP), 'high,', round(reach(0)), 'wide')
for a in O:
    if a[0] == 'S' and not any(l[0] <= a[1] <= l[1] and l[2] == a[2] for l in L): print('stands on nothing', a)
d = f'{sys.argv[1]}/glean'; os.makedirs(d, exist_ok=True); open(d+'/confront.txt', 'w').write('\n'.join(' '.join(map(str, a)) for a in O)+'\n'); print(len(O), 'things')
for a in O:
    if a[0] == 'M' and not any(l[0] <= a[1]-60 and l[1] >= a[1]+50 and l[2] == a[2] for l in L): print('tank', a)
