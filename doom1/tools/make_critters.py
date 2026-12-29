#!/usr/bin/env python3
"""Gyro Lean: the arcade's creatures and things, drawn by hand as left halves. usage: make_critters.py outdir"""
import sys, os, struct, zlib
import numpy as np
from PIL import Image
out = sys.argv[1]; os.makedirs(out, exist_ok=True)
H = dict(r=(255,36,56), o=(255,132,0), y=(255,232,28), g=(40,236,72), b=(28,150,255), v=(196,64,255), c=(30,240,240), p=(255,46,168))
lit = lambda c, t: tuple(int(a+(255-a)*t) for a in c)
dim = lambda c, t: tuple(int(a*t) for a in c)
# . nothing  o body  s its second colour  k black  w white  e eye  M mouth, open when it attacks  t tooth in it
# 1 2: only in the first or second step
ART = {
'GRU': ('g','y','''
.....ooo
...ooooo
..oooooo
..osssss
..oskees
..osssss
...ooooo
....oMMM
..oooooo
.ooooooo
.oo.oooo
.oo.ssss
.ss.oooo
....ooo.
...1oo2.
..11oo22'''),
'IMP': ('o','r','''
o.......
oo...o..
.oo.ooo.
..oooooo
..oooooo
..okeooo
..okkooo
s.oooooo
ss.oMtMt
.soooMMM
.ooooooo
..oooooo
....ssss
...oooo.
..1oo.2.
.11o..22'''),
'PIG': ('p','r','''
.s......
.ss.oooo
..oooooo
.ooooooo
.okeoooo
.okkoooo
oooooooo
otMtMtMt
oMMMMMMM
oMMMMMMM
otMtMtMt
oooooooo
.ooooooo
.ooo.ooo
1oo...22
111..222'''),
'SOU': ('y','o','''
.....s..
..s..ss.
..ss.sso
.sssoooo
.ssooooo
ssoooooo
sokkkooo
sokeekoo
sokkkooo
.ooooook
.sotMtMt
..oMMMMM
..ootMtM
...ooooo
........
........'''),
'EYE': ('r','b','''
..o...oo
..oooooo
.ooooooo
oooowwww
ooowwwww
oowwwkkk
oowwwkee
oowwwkkk
ooowwwww
oooowwww
.ootMtMt
.oMMMMMM
..otMtMt
...ooooo
...1.2.1
...1...2'''),
'HRN': ('v','r','''
s......s
ss....oo
sss.oooo
.ssooooo
..oooooo
..okeooo
..okkooo
...ooMtM
.oooooMM
oooooooo
oo.ooooo
oo.ssooo
ww.ooooo
...ooo..
..1oo.2.
..kkk.kk'''),
'BON': ('c','w','''
...wwwww
..wwwwww
..wkkkww
..wkekww
..wkkkwk
...wwwww
rr.wtMtM
rrr.wwww
rrrkoooo
.w..wwww
.w..koko
.w..wwww
.ww..www
....ww..
...1w.2.
...ww.2.'''),
'FAT': ('y','g','''
.....sss
...sssss
..ssssss
..skeess
..skksss
..ssMtMt
.oooMMMM
oooooooo
kkoooooo
krkooooo
kkoooooo
oooooooo
.ooooooo
.ooooooo
.1oo..2.
.sss..ss'''),
'SPI': ('g','p','''
...sssss
..sssksk
..sksssk
..ssssss
.ooooooo
.okeoooo
.okkoooo
.ooooMtM
oooooMMM
o.oooooo
o.o.kkkk
1.o.krkr
1.o.kkkk
12.o....
.2.oo...
.2..o...'''),
'FLM': ('w','o','''
y......y
yy...www
oy..wwww
.o..wkew
.w..wkkw
.ww.wwww
..w..MMM
..wwwwww
...woooo
....wwww
....oooo
....wwww
....www.
....ww..
...1w.2.
...ww.2.'''),
'BIG': ('r','b','''
s......o
ss...ooo
sss.oooo
.ssooooo
..okeeoo
..okkooo
...oMtMt
.oooMMMM
oooooooo
bbkooooo
bkkoosss
bbkoooos
.kkoooos
...oooo.
..1ooo2.
..bbb.kk'''),
}
SAME = {'SHO': ('GRU','y','r'), 'GUN': ('GRU','b','v'), 'GHO': ('PIG','v','b'), 'PAI': ('EYE','o','v'), 'BAR': ('HRN','r','y'), 'MAS': ('SPI','p','b'), 'NAZ': ('GRU','c','b')}
ITEM = {
'HRT': ('r','r','''
........
..ooo...
.ooooo..
oowwoooo
oowooooo
oooooooo
oooooooo
.ooooooo
..oooooo
...ooooo
....oooo
.....ooo
......oo
.......o
........
........'''),
'GEM': ('b','c','''
........
........
...sssss
..sswsss
.ssssooo
sssooooo
oooooooo
.ooooooo
..oooooo
...ooooo
....oooo
.....ooo
......oo
.......o
........
........'''),
'SHI': ('g','y','''
.......s
..s..sss
.sssssoo
.sooooow
.soooooo
.sooowww
.soooowo
.soooooo
.soooooo
..sooooo
..sooooo
...soooo
....sooo
.....soo
......ss
.......s'''),
'STA': ('y','o','''
.......o
.......o
......oo
......oo
.....ooo
oooooooo
.ooookoo
..oookoo
...ooooo
...ooooo
..oooooo
..oooo..
.ooo....
.o......
........
........'''),
'BOM': ('v','k','''
......2y
.....1.o
......ss
.....sss
...ooooo
..oooooo
.ooowwoo
.oowwooo
.ooooooo
.ookkokk
.oookkok
.ooooooo
.ookkkkk
..oooooo
...ooooo
....oooo'''),
'ORB': ('r','y','''
........
.......s
...s...s
....s.oo
.....ooo
..s.oooo
...ooowo
...oowww
.ssoowww
...ooowo
..s.oooo
.....ooo
....s.oo
...s...s
.......s
........'''),
'FLO': ('p','g','''
........
........
........
........
....oo.o
...ooooo
...oooyy
....oyyy
....oyyy
...oooyy
...ooooo
....oo.s
.......s
...ss..s
....ssss
......ss'''),
}
def make(name, body, second, art, cells, frames='ABC', stand=True, flat=False):
    rows = [r.ljust(8, '.') for r in art.strip('\n').split('\n')]; assert len(rows) == 16, (name, len(rows)); assert all(len(r) == 8 for r in rows), name
    for f in frames:
        g = np.zeros((18, 18, 4), int); solid = np.zeros((18, 18), bool)
        for y, r in enumerate(rows):
            for x in range(16):
                right = x > 7; ch = r[15-x] if right else r[x]
                if ch in '12':        # the two sides step in turn
                    ch = 'o' if (ch == '1') == (f != 'B') != (right and stand) else '.'
                Y, X = y+1, x+1
                if ch == '.': continue
                c = H.get(ch) if ch in 'rygbvcp' else None
                if ch == 'o': c = H['w'] if False else (255,255,255) if body == 'w' else H[body]
                elif ch == 's': c = (255,255,255) if second == 'w' else (20,10,40) if second == 'k' else H[second]
                elif ch == 'w': c = (255,255,255)
                elif ch == 'k': c = (14, 6, 26)
                elif ch == 'e': c = (255,255,255) if f != 'C' else (255,36,56)
                elif ch == 'M': c = (14,6,26) if f == 'C' else dim(H.get(body, (235,235,255)), .76)
                elif ch == 't': c = (255,255,255) if f == 'C' else dim(H.get(body, (235,235,255)), .76)
                elif ch == 'y' and c is None: c = H['y']
                if ch in 'os':        # light from the upper left
                    up = y == 0 or (rows[y-1][15-x] if right else rows[y-1][x]) == '.'
                    if up: c = lit(c, .6)
                    elif y > 11: c = dim(c, .86)
                    elif right and x > 12: c = dim(c, .86)
                g[Y, X] = (*c, 255); solid[Y, X] = True
        ink = np.zeros_like(solid)
        for dy, dx in ((0,1),(0,-1),(1,0),(-1,0)): ink |= np.roll(np.roll(solid, dy, 0), dx, 1)
        g[ink & ~solid] = (14, 6, 26, 255)
        a = g.repeat(cells, 0).repeat(cells, 1).astype('uint8'); im = Image.fromarray(a, 'RGBA'); p = f'{out}/GC{name}{f}.png'; im.save(p); b = open(p, 'rb').read()
        c = b'grAb' + struct.pack('>ii', 9*cells, 18*cells - cells)
        open(p, 'wb').write(b[:33] + struct.pack('>I', 8) + c + struct.pack('>I', zlib.crc32(c)) + b[33:])
CELLS = dict(GRU=4, SHO=4, GUN=4, NAZ=4, IMP=4, PIG=4, GHO=4, SOU=3, EYE=4, PAI=4, HRN=5, BAR=5, BON=5, FAT=5, SPI=5, FLM=4, BIG=8, MAS=9)
for n, (b, s, a) in ART.items(): make(n, b, s, a, CELLS[n])
for n, (o, b, s) in SAME.items(): make(n, b, s, ART[o][2], CELLS[n])
for n, (b, s, a) in ITEM.items(): make(n, b, s, a, dict(BOM=2, FLO=2, STA=2).get(n, 1), 'AB', False)
b, sec, a = ITEM['ORB']; make('ORB', 'y', 'r', a, 1, 'B', False)
