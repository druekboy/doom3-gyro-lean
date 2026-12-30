#!/usr/bin/env python3
"""Gyro Lean: what you see through a tear: an endless dark hall of arcade machines. One picture, GNTHALL, 384 x 160:
eight machines of 34 x 76 from the front, twice (two moments of their screens) at 0,0 and 0,76; the carpet, 64 x 64, at
272,0; four shapes that stand in the aisle, 28 x 44, at 272,64 with the eyes that burn in them. Alpha: 255 gives light
itself, 128 is only lit. usage: make_tear.py outdir"""
import sys, os
import numpy as np
from PIL import Image
rng = np.random.default_rng(1993)
W, H = 34, 76
HUE = [(255,36,56),(255,132,0),(255,232,28),(40,236,72),(28,150,255),(196,64,255),(30,240,240),(255,46,168)]
lit = lambda c, t: tuple(int(a+(255-a)*t) for a in c)
dim = lambda c, t: tuple(int(a*t) for a in c)
out = np.zeros((160, 384, 4), np.uint8)

class Pic:
    def __init__(s, w, h): s.p = np.zeros((h, w, 4), np.uint8); s.w, s.h = w, h
    def box(s, x, y, w, h, c, a=128): s.p[max(y,0):max(y+h,0), max(x,0):max(x+w,0)] = (*c, a)
    def dot(s, x, y, c, a=255):
        if 0 <= int(x) < s.w and 0 <= int(y) < s.h: s.p[int(y), int(x)] = (*c, a)

FONT = {'A':'010101111101101','C':'011100100100011','D':'110101101101110','E':'111100110100111','G':'011100101101011','I':'111010010010111','M':'101111111101101','N':'110101101101101','O':'010101101101010','P':'110101110100100','R':'110101110101101','S':'011100010001110','T':'111010010010010','V':'101101101101010','X':'101101010101101','Z':'111001010100111','0':'111101101101111','1':'010110010010111','9':'111101111001111','!':'010010010000010','L':'100100100100111','K':'101101110101101','U':'101101101101111','?':'110001010000010','B':'110101110101110','H':'101101111101101','F':'111100110100100','Y':'101101010010010'}
def text(p, x, y, s, c):
    for ch in s:
        if ch in FONT:
            for i, b in enumerate(FONT[ch]):
                if b == '1': p.dot(x + i % 3, y + i // 3, c)
        x += 4

# --- the screens, 22 x 18: a game that plays itself, m = 0 or 1
def scr_ball(p, x, y, m):
    for i in range(0, 18, 3): p.dot(x+11, y+i, (90,90,110))
    p.box(x+1, y+4+3*m, 1, 6, (255,255,255), 255); p.box(x+20, y+7-2*m, 1, 6, (255,255,255), 255); p.box(x+7+7*m, y+6+3*m, 2, 2, (255,255,255), 255)
    text(p, x+4, y+1, '9', (120,120,140)); text(p, x+15, y+1, '1', (120,120,140))
def scr_rows(p, x, y, m):
    for r in range(3):
        for c in range(5):
            q = x+1+c*4+m; w = y+1+r*4; col = HUE[(r*2+3) % 8]
            for dx, dy in ((0,1),(1,0),(1,1),(2,1),(0,2) if m else (1,2),(2,2)): p.dot(q+dx, w+dy, col)
    p.box(x+8+3*m, y+16, 5, 1, (90,255,120), 255); p.dot(x+10+3*m, y+15, (90,255,120)); p.dot(x+10, y+13-m, (255,255,255))
def scr_maze(p, x, y, m):
    for a in range(1, 21, 5): p.box(x+a, y+2, 3, 1, (30,60,255), 255); p.box(x+a, y+8, 3, 1, (30,60,255), 255); p.box(x+a, y+14, 3, 1, (30,60,255), 255)
    for a in range(1, 21, 2): p.dot(x+a, y+5, (255,200,160)); p.dot(x+a, y+11, (255,200,160))
    p.box(x+5+5*m, y+4, 3, 3, HUE[3], 255); p.dot(x+6+5*m, y+5, (0,0,0)); p.box(x+13-4*m, y+10, 3, 3, HUE[7], 255)
def scr_road(p, x, y, m):
    p.box(x, y, 22, 7, (30,20,90), 255); p.box(x, y+6, 22, 1, HUE[7], 255); p.box(x, y+7, 22, 11, (10,70,30), 255)
    for i in range(11):
        w = 1+i; p.box(x+11-w, y+7+i, 2*w, 1, (60,60,72), 255)
        if (i+2*m) % 4 < 2: p.dot(x+11-w, y+7+i, (255,255,255)); p.dot(x+10+w, y+7+i, (255,60,60)); p.dot(x+11, y+7+i, (255,255,120))
    p.box(x+8+3*m, y+14, 5, 3, HUE[0], 255); p.box(x+9+3*m, y+13, 3, 1, (255,255,255), 255)
def scr_jump(p, x, y, m):
    p.box(x, y, 22, 18, (40,60,190), 255); p.box(x, y+15, 22, 3, (190,90,30), 255); p.box(x+13, y+10, 6, 2, HUE[2], 255); p.box(x+3, y+6, 5, 2, HUE[2], 255)
    q = y+11-4*m; p.box(x+8, q, 3, 4, HUE[3], 255); p.box(x+8, q-1, 3, 1, (255,220,180), 255); p.box(x+15, y+2, 4, 2, (255,255,255), 255)
def scr_coin(p, x, y, m):
    if m: text(p, x+4, y+2, 'DROP', (255,232,28)); text(p, x+4, y+9, 'COIN', (255,255,255))
    else: p.box(x+7, y+5, 8, 8, HUE[2], 255); p.box(x+9, y+4, 4, 10, HUE[2], 255); p.box(x+10, y+6, 2, 6, (255,255,220), 255)
def scr_star(p, x, y, m):
    r = np.random.default_rng(5)
    for _ in range(26): a, b, k = r.integers(0, 22), r.integers(0, 18), r.integers(1, 4); p.dot(x+a, y+(b+k*m*2) % 18, dim((255,255,255), .3*k))
    p.box(x+10, y+11, 2, 4, (200,220,255), 255); p.box(x+8, y+13, 6, 1, HUE[6], 255); p.dot(x+10+m, y+16, HUE[1]); p.box(x+4+m, y+3, 4, 2, HUE[0], 255); p.box(x+14-m, y+5, 4, 2, HUE[5], 255)
def scr_over(p, x, y, m):
    text(p, x+3, y+3, 'GAME', HUE[0]); text(p, x+3, y+10, 'OVER', HUE[0] if m else dim(HUE[0], .45))

GAMES = [(scr_ball,'ZOT',6,0), (scr_rows,'NOVA X',3,5), (scr_maze,'GOBZ',2,4), (scr_road,'RIOT',0,1), (scr_jump,'HOPPO',7,3), (scr_coin,'9 LIV',1,6), (scr_star,'VOID',5,7), (scr_over,'AGAIN',4,0)]
def machine(k, m):
    scr, name, c1, c2 = GAMES[k]; p = Pic(W, H); a, b = HUE[c1], HUE[c2]
    body = [(34,30,46),(26,26,40),(40,28,34)][k % 3]
    p.box(1, 0, 32, 76, body); p.box(0, 10, 1, 64, body); p.box(33, 10, 1, 64, body)
    # the glowing sign on top
    p.box(1, 1, 32, 10, dim(a, .55), 255); p.box(2, 2, 30, 8, a, 255); p.box(2, 2, 30, 1, lit(a, .55), 255)
    n = len(name)*4 - 1; text(p, 17-n//2+0, 4, name, (20,8,30)); text(p, 17-n//2-1, 3, name, (255,255,255))
    p.box(0, 11, 34, 2, (10,8,16)); p.box(1, 11, 32, 1, dim(a, .35), 255)
    # the glass and what is in it
    p.box(3, 13, 28, 24, (8,6,14)); p.box(3, 13, 28, 1, dim(b, .5)); p.box(5, 15, 24, 20, (14,12,26), 255); p.box(6, 16, 22, 18, (4,3,12), 255)
    scr(p, 6, 16, m)
    for y in range(16, 34, 2): p.p[y, 6:28, :3] = (p.p[y, 6:28, :3]*.78).astype(np.uint8)
    # its light on the hood, and the desk with stick and buttons
    p.box(2, 37, 30, 2, dim(b, .30)); p.box(0, 39, 34, 7, (58,54,74)); p.box(0, 39, 34, 1, (120,116,150)); p.box(0, 45, 34, 1, (18,16,26))
    p.box(7, 40, 2, 4, (20,18,28)); p.box(6, 37, 4, 3, HUE[0], 128); p.dot(7, 37, (255,190,190), 128)
    for i, x in enumerate((17, 21, 25)): p.box(x, 41-(i == 1), 3, 2, HUE[(c1+i*2) % 8], 255); p.dot(x, 41-(i == 1), lit(HUE[(c1+i*2) % 8], .7))
    # painted sides, coin door with its two lit slots
    for y in range(46, 74):
        q = (y*2//3 + k*5) % 14; p.box(1, y, 4, 1, dim(a, .45) if q < 6 else dim(b, .4) if q < 9 else body); p.box(29, y, 4, 1, dim(a, .45) if (q+7) % 14 < 6 else dim(b, .4) if (q+7) % 14 < 9 else body)
    p.box(9, 49, 16, 19, (20,18,30)); p.box(9, 49, 16, 1, (70,66,90)); p.box(9, 49, 1, 19, (52,48,68)); p.box(24, 49, 1, 19, (10,8,16))
    for x in (11, 18): p.box(x, 52, 5, 6, (60,10,10)); p.box(x+1, 53, 3, 4, (255,70,40), 255); p.box(x+2, 53, 1, 3, (255,220,160), 255)
    p.box(12, 62, 10, 4, (8,6,12)); p.box(0, 74, 34, 2, (8,6,12))
    p.box(0, 10, 1, 64, dim(a, .6), 255); p.box(33, 10, 1, 64, dim(a, .6), 255)
    return p.p
for k in range(8):
    for m in range(2): out[m*H:m*H+H, k*W:k*W+W] = machine(k, m)

# --- the carpet: every arcade had that carpet
c = np.zeros((64, 64, 3), float) + (20, 10, 38)
def put(x, y, col, t=1.): c[int(y) % 64, int(x) % 64] = np.array(col)*t
for i in range(5):
    x, y, a = rng.uniform(0, 64), rng.uniform(0, 64), rng.uniform(0, 6.28); col = HUE[[7, 6, 3, 1, 5][i]]
    for s in range(46):
        a += .55*np.sin(s*.42+i); x += np.cos(a); y += np.sin(a); put(x, y, col, .85); put(x+1, y, col, .55)
for i in range(7):
    x, y = rng.integers(0, 64, 2); col = HUE[(i*3+2) % 8]
    if i % 2:
        for d in range(5): put(x+d, y+d, col, .8); put(x+4-d, y+4, col, .8); put(x, y+d, col, .8)
    else:
        for d in ((0,-2),(1,-1),(2,0),(1,1),(0,2),(-1,1),(-2,0),(-1,-1)): put(x+d[0], y+d[1], col, .8)
for _ in range(60): put(*rng.integers(0, 64, 2), HUE[rng.integers(0, 8)], .5)
out[0:64, 272:336, :3] = np.clip(c, 0, 255); out[0:64, 272:336, 3] = 128

# --- who stands there: only the outline, and eyes
SHAPES = [('''
......oooo......
.....oooooo.....
.....oEooEo.....
.....oooooo.....
......oooo......
...oooooooooo...
..oooooooooooo..
..oooooooooooo..
.ooo.oooooo.ooo.
.ooo.oooooo.ooo.
.ooo.oooooo.ooo.
.oo..oooooo..oo.
.oo..oooooo..oo.
.....oooooo.....
.....ooo.ooo....
.....ooo.ooo....
.....ooo.ooo....
.....oo..ooo....
.....oo...oo....
.....oo...oo....
....ooo...ooo...
....ooo...ooo...''',(255,40,40)), ('''
..o..........o..
..oo........oo..
...oo.oooo.oo...
....oooooooo....
....ooEooEoo....
....oooooooo....
.oo..oooooo..oo.
oooooooooooooooo
oooooooooooooooo
ooo.oooooooo.ooo
ooo.oooooooo.ooo
ooo.oooooooo.ooo
oo..oooooooo..oo
oo...oooooo...oo
.....oooooo.....
.....ooo.ooo....
....ooo...ooo...
....ooo...ooo...
....ooo...ooo...
.....oo...oo....
.....oo...oo....
....ooo...ooo...''',(255,200,40)), ('''
................
................
................
................
.....oooooo.....
...oooooooooo...
..oooooooooooo..
.oooooEooEooooo.
.oooooooooooooo.
oooooooooooooooo
oooooooooooooooo
.oooooooooooooo.
.oooooooooooooo.
.oooooooooooooo.
..ooo.oooo.ooo..
..ooo......ooo..
..ooo......ooo..
..ooo......ooo..
..ooo......ooo..
..ooo......ooo..
..ooo......ooo..
.oooo......oooo.''',(255,60,200)), ('''
.....oooooo.....
.....oooooo.....
......oooo......
.....oEooEo.....
.....oooooo.....
......oooo......
....oooooooo....
...oooooooooo...
...oooooooooo...
...oo.oooo.oo...
...oo.oooo.oo...
...oo.oooooooooo
...oo.oooooooo..
...oo.oooo......
......oooo......
.....oooooo.....
.....oo..oo.....
.....oo..oo.....
.....oo..oo.....
.....oo..oo.....
.....oo..oo.....
....ooo..ooo....''',(80,220,255))]
for k, (s, e) in enumerate(SHAPES):
    rows = s.strip('\n').split('\n')
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch != '.':
                X, Y = 272 + k*28 + 6 + x, 64 + 44 - 2*22 + 2*y
                X = 272 + k*28 + (x*7)//4; w = ((x+1)*7)//4 - (x*7)//4
                out[Y:Y+2, X:X+w] = (*((e) if ch == 'E' else (10, 6, 22)), 255 if ch == 'E' else 128)

# --- a small one, for one of them: opens, spits somebody out, closes. GNPT, 48 x 68, eight pictures
import io, struct, zlib
def save(path, a, off):
    b = io.BytesIO(); Image.fromarray(a.astype('uint8')).save(b, 'PNG'); b = b.getvalue(); c = b'grAb' + struct.pack('>ii', *off)
    open(path, 'wb').write(b[:33] + struct.pack('>I', 8) + c + struct.pack('>I', zlib.crc32(c)) + b[33:])
if len(sys.argv) > 2:
    os.makedirs(sys.argv[2], exist_ok=True); PW, PH = 48, 68; y, x = np.indices((PH, PW)).astype(float); X = (x-23.5)/23.5; Y = (y-33.5)/33.5; ang = np.arctan2(Y, X)
    for k in range(8):
        r = np.random.default_rng(k); jag = np.interp(((ang+PI)/(2*PI)*22) % 22, np.arange(23), np.append(q := r.uniform(-.09, .09, 22), q[0])) if (PI := np.pi) else 0
        d = np.hypot(X, Y) + jag; a = np.zeros((PH, PW, 4))
        for lo, hi, c in ((.93, 1.0, (14,4,34)), (.84, .93, None), (.76, .84, (255,255,255)), (.0, .76, (6,2,18))):
            m = (d >= lo) & (d < hi); a[m] = (*(c or (0,0,0)), 248)
            if c is None: h = (np.floor(ang/PI*6 + k*.75) % 6).astype(int); a[m, :3] = np.array(HUE)[[0,1,2,3,4,5]][h[m]]
        sw = (np.floor((ang/PI*2 + np.hypot(X, Y)*4.5 - k*.5)) % 4 == 0) & (d < .74) & (d > .16); hh = (np.floor(np.hypot(X, Y)*7 - k) % 6).astype(int); a[sw, :3] = np.array(HUE)[[0,1,2,3,4,5]][hh[sw]]*.55
        a[(d < .74) & (r.random(d.shape) > .985), :3] = 255
        save(f'{sys.argv[2]}/GNPT{chr(65+k)}0.png', a, (24, 66))
os.makedirs(sys.argv[1], exist_ok=True); Image.fromarray(out).save(f'{sys.argv[1]}/GNTHALL.png')

# --- the hand on "CONTINUE?": open, and closed around something. GNHANDA/B, 20 x 22, the grip in the middle
HAND = ['''
.......kk...........
......koskkk........
......koskoskk......
...kk.koskoskosk....
..kosk koskoskosk...
..kossk oskoskosk...
...kosskskoskoskk...
....kosskooooooosk..
.....kosooooooooosk.
.....koooooooooooosk
......koooooooooosk.
......kooooooooossk.
.......koooooooosk..
.......kddooooossk..
........kddddddsk...
........kggggggGk...
........kgGggggGk...
........kggggggGk...
.........kkkkkkk....''', '''
....................
....................
....................
....................
.......kkkkkkkk.....
.....kkoskoskoskk...
....koskoskoskoskk..
....kosdosdosdossk..
....kddkddkddkddosk.
...kkoooooooooooosk.
..kosoooooooooooosk.
..kosssooooooooossk.
...kkddooooooooosk..
.....kkdooooooossk..
.......kddddddssk...
........kggggggGk...
........kgGggggGk...
........kggggggGk...
.........kkkkkkk....''']
if len(sys.argv) > 1:
    pal = dict(k=(14,6,26), o=(255,196,140), s=(214,140,92), d=(150,86,60), g=(70,120,60), G=(40,74,40))
    for n, art in enumerate(HAND):
        rows = art.strip('\n').split('\n'); a = np.zeros((22, 20, 4), np.uint8)
        for y, r in enumerate(rows):
            for x, ch in enumerate(r[:20]):
                if ch in pal: a[y, x] = (*pal[ch], 255)
        os.makedirs(sys.argv[1], exist_ok=True); Image.fromarray(a).save(f'{sys.argv[1]}/GNHAND{"AB"[n]}.png')
