#!/usr/bin/env python3
"""Gyro Lean: the arcade's creatures and things, drawn by hand, the things as left halves. usage: make_critters.py outdir"""
import sys, os, struct, zlib
import numpy as np
from PIL import Image
out = sys.argv[1]; os.makedirs(out, exist_ok=True)
H = dict(r=(255,36,56), o=(255,132,0), y=(255,232,28), g=(40,236,72), b=(28,150,255), v=(196,64,255), c=(30,240,240), p=(255,46,168))
lit = lambda c, t: tuple(int(a+(255-a)*t) for a in c)
dim = lambda c, t: tuple(int(a*t) for a in c)
# . nothing  o body  s its second colour  k black  w white  e eye  M mouth, open when it attacks  t tooth in it
# 1 2: only in the first or second step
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
# --- the creatures. Few big pixels and flat bright colours, but each with what you know it by.
# A sheet is drawn once for every frame: A and B walk, C attacks.
SK=(255,196,140); GY=(150,160,190); DG=(84,92,128); BN=(246,242,224); K=(14,6,26); WH=(255,255,255); RD=(255,36,56); OR=(255,132,0); YE=(255,232,28); GN=(40,236,72); BL=(28,150,255); VI=(196,64,255); CY=(30,240,240); PK=(255,46,168)
class Sheet:
    def __init__(s,w,h,f): s.w,s.h,s.f=w,h,f; s.c=np.zeros((h,w,3),int); s.on=np.zeros((h,w),bool); s.raw=np.zeros((h,w),bool); s.hole=np.zeros((h,w),bool)
    def P(s,x,y,c,m=False,raw=False):          # one pixel, m: on both sides. raw: no light on it
        for X in ({int(x),s.w-1-int(x)} if m else {int(x)}):
            if 0<=X<s.w and 0<=int(y)<s.h: s.c[int(y),X]=c; s.on[int(y),X]=True; s.raw[int(y),X]=raw
    def R(s,x,y,w,h,c,m=False,raw=False):
        for Y in range(h):
            for X in range(w): s.P(x+X,y+Y,c,m,raw)
    def E(s,cx,cy,rx,ry,c,m=False,raw=False):
        for Y in range(s.h):
            for X in range(s.w):
                if ((X+.5-cx)/rx)**2+((Y+.5-cy)/ry)**2<=1: s.P(X,Y,c,m,raw)
    def L(s,x0,y0,x1,y1,c,t=1,m=False,raw=False):
        n=max(abs(x1-x0),abs(y1-y0),1)
        for i in range(int(n)+1): s.R(round(x0+(x1-x0)*i/n),round(y0+(y1-y0)*i/n),t,t,c,m,raw)
    def A(s,x,y,art,pal,m=False,raw=False):     # a stamp
        for Y,r in enumerate(art.strip('\n').split('\n')):
            for X,ch in enumerate(r):
                if ch in pal: s.P(x+X,y+Y,pal[ch],m,raw)
    def eyes(s,x,y,w=2,h=1,c=WH):               # angry ones, red when it attacks
        s.R(x,y,w,h+1,K,True,True); s.R(x+(w>1),y,max(1,w-1),h,RD if s.f=='C' else c,True,True)
    def fire(s,x,y,a,b,m=False):                # a flame in its hand
        s.E(x+.5,y,2.6,2.6,a,m,True); s.E(x+.5,y+.4,1.3,1.3,b,m,True); s.P(x,y-3,a,m,True)
def step(s,left,right,y,w,h,c,foot=None,fh=1):  # two legs, one up at a time
    for x,up in ((left,s.f=='A'),(right,s.f=='B')):
        hh=h-(1 if up else 0); s.R(x,y,w,hh,c)
        if foot: s.R(x,y+hh-fh,w,fh,foot)
def soldier(s,hair,skin,coat,legs,belt,boots):
    s.R(5,0,8,2,hair); s.R(4,1,10,2,hair); s.R(5,3,8,4,skin); s.R(4,2,1,3,hair,True); s.eyes(6,4)
    if s.f=='C': s.R(8,6,2,1,K,raw=True)
    s.R(3,7,12,5,coat); s.R(2,8,2,4,coat,True); s.R(4,12,10,1,belt); s.R(5,13,8,1,legs); step(s,5,10,13,3,4,legs,boots)
def GRU(s):
    soldier(s,(60,210,70),SK,(196,190,84),(112,150,60),(120,70,30),(120,40,40)); s.L(4,12,14,8,GY,1); s.L(5,11,9,9,DG,1); s.R(3,12,2,1,(150,84,40)); s.P(7,11,SK); s.P(12,9,SK)
    if s.f=='C': s.R(15,6,2,2,YE,raw=True); s.P(17,5,WH,raw=True); s.P(17,8,OR,raw=True)
def SHO(s):
    soldier(s,(255,214,170),SK,(62,64,92),(62,64,92),(150,150,170),(200,40,40)); s.R(6,7,6,4,(210,40,50)); s.R(8,7,2,4,(62,64,92)); s.R(2,10,13,1,GY); s.R(2,11,9,1,DG); s.R(7,11,4,2,(170,96,40)); s.R(1,10,2,2,(170,96,40)); s.P(5,11,SK); s.P(11,11,SK)
    if s.f=='C': s.R(15,9,2,3,YE,raw=True); s.P(17,10,WH,raw=True); s.P(16,8,OR,raw=True); s.P(16,12,OR,raw=True)
def NAZ(s):
    soldier(s,(40,90,230),SK,(60,120,255),(40,84,200),(20,20,40),(20,20,40)); s.R(4,0,10,2,(40,90,230)); s.R(3,2,12,1,(24,40,120)); s.R(4,10,10,1,GY); s.R(9,11,1,2,DG); s.P(4,10,SK); s.P(12,10,SK)
    if s.f=='C': s.R(14,9,2,2,YE,raw=True)
def GUN(s):                                     # wide red armour, a belt of cartridges, a drum of barrels
    s.R(6,0,10,3,(170,50,40)); s.R(5,2,12,3,SK); s.R(6,3,10,2,(40,30,50),raw=True); s.R(7,3,2,1,RD if s.f=='C' else YE,True,True); s.R(7,5,8,2,(90,60,60)); s.R(3,7,16,7,(236,48,44)); s.R(1,7,4,3,(255,90,60),True); s.R(1,10,3,4,SK,True)
    for i in range(6): s.R(5+i*2,7+i,2,1,YE if i%2 else (230,150,20))
    s.R(5,14,12,1,(70,40,60)); step(s,6,13,15,3,5,(190,40,44),(70,40,60),2); s.R(8,11,9,4,DG); s.R(8,11,9,1,GY); s.E(18.5,13,3,3,GY); s.E(18.5,13,1,1,K,raw=True)
    for a,b in ((17,11),(19,11),(17,14),(19,14)): s.P(a,b,K,raw=True)
    if s.f=='C': s.E(20,13,2.6,2.6,YE,raw=True); s.E(20,13,1.2,1.2,WH,raw=True)
def IMP(s):
    B=(226,112,30); s.R(6,1,8,7,B); s.R(5,2,10,4,B); s.P(5,0,BN,True); s.P(4,1,BN,True); s.eyes(6,3,2,1,YE)
    if s.f=='C': s.R(7,6,6,2,K,raw=True); [s.P(x,6,WH,raw=True) for x in (7,9,12)]
    else: s.R(8,6,4,1,(140,50,20))
    s.R(4,8,12,5,B); s.R(8,9,4,4,(255,170,80)); s.R(2,9,3,3,B,True); s.R(1,11,2,4,B,True); s.P(1,15,BN,True); s.P(3,15,BN,True); step(s,6,11,13,3,6,B,(150,60,20)); s.P(5,15,BN,True)
    for x,y in ((3,7),(1,8),(0,10)): s.P(x,y,BN,True); s.P(x+(x>0),y+1,BN,True)     # the spikes on its shoulders
    if s.f=='C': s.R(16,4,2,6,B); s.R(17,9,2,3,(0,0,0)) if False else None; s.fire(17,3,OR,YE)
def PIG(s,c=(255,84,150),d=(214,40,110),h=BN):
    s.E(11,9,10,8,c); s.R(1,8,20,6,c); s.R(3,1,2,3,h,True); s.P(2,1,h,True); s.eyes(5,4,3,1,YE); M=s.f=='C'
    s.R(3,8,16,6 if M else 4,K,raw=True); s.R(3,8,16,1,(120,10,50),raw=True)
    for x in range(4,18,3): s.R(x,8,2,2,WH,raw=True)
    for x in range(3,19,3): s.R(x,12 if M else 10,2,2,WH,raw=True)
    if M: s.R(8,11,6,1,(255,60,90),raw=True)
    s.R(2,15,18,1,d); step(s,3,14,15,5,4,c,h); s.P(10,2,d); s.P(12,2,d); s.P(8,1,d); s.P(14,1,d)
def GHO(s):                                     # the same beast, but only half of it is there
    PIG(s,(130,110,255),(90,70,220),(180,230,255)); q=np.indices((s.h,s.w)).sum(0)%2==0; s.hole=q&~s.raw
def SOU(s):                                     # a horned skull with fire behind it
    f=s.f=='B'
    for x,h in ((4,3),(6,1),(8,2),(10,0),(12,2),(14,1),(15,3)): s.R(x,h+(f^(x%4==0)),2,8,OR,raw=True)
    for x,h in ((6,4),(9,2),(12,4)): s.R(x,h+f,2,5,YE,raw=True)
    s.E(10,11,6,5.4,BN); s.R(6,14,8,3,BN); s.R(2,7,3,2,GY,True); s.P(1,5,GY,True); s.R(1,6,2,2,GY,True)
    s.R(6,10,3,3,K,True,True); s.P(7,11,RD if s.f!='C' else YE,True,True); s.R(9,13,2,1,K,raw=True)
    for x in (7,9,11): s.R(x,15,1,2,K,raw=True)
    if s.f=='C': s.R(7,14,6,2,K,raw=True); s.P(8,14,WH,raw=True); s.P(11,14,WH,raw=True)
def EYE(s):                                     # one green eye over a mouth full of blue
    s.E(12,12,10,9.6,(255,40,50)); 
    for x,y in ((2,4),(5,1),(9,0)): s.R(x,y,2,3,BN,True); s.P(x+1,y+3,BN,True)
    s.P(1,14,(200,20,40),True); s.P(5,19,BN,True); s.P(9,21,BN,True)
    s.E(12,8.5,4,3,WH,raw=True); s.E(12,8.5,2.2,2.2,GN if s.f!='C' else YE,raw=True); s.R(11,7,2,3,K,raw=True)
    M=s.f=='C'; s.R(5,14,14,5 if M else 3,(24,40,170),raw=True); s.R(6,13,12,1,K,raw=True)
    for x in range(5,19,3): s.R(x,13,2,2,WH,raw=True)
    for x in range(6,18,3): s.R(x,18 if M else 16,2,1 if not M else 2,WH,raw=True)
def PAI(s):                                     # brown, with arms, and somebody else's skulls in its throat
    B=(196,110,60); s.E(13,11,9,8.6,B); s.R(4,1,2,4,BN,True); s.R(3,0,2,2,BN,True); s.R(1,10,4,3,B,True); s.R(0,12,2,4,B,True); s.P(0,16,BN,True); s.P(2,15,BN,True)
    s.E(13,8,3.4,2.8,YE,raw=True); s.E(13,8,2,2,RD,raw=True); s.R(12,7,2,3,K,raw=True); M=s.f=='C'
    s.R(7,13,12,5 if M else 2,K,raw=True)
    for x in range(8,18,3): s.R(x,13,1,2,WH,raw=True)
    if M: s.E(13,16,2.4,2,OR,raw=True); s.R(12,15,2,2,BN,raw=True)
    s.P(9,19,(130,60,30),True); s.P(11,19,(130,60,30),True)
def goat(s,c,d,fire=True):                      # knight and baron: horns, a hairy lower half, hooves, green fire
    H_=(150,84,44); s.R(8,3,8,6,c); s.R(2,1,2,4,BN,True); s.R(3,4,5,2,BN,True); s.P(2,0,BN,True); s.eyes(8,5,3,1,GN); s.R(10,7,4,1,d); s.R(11,7,2,1,K,raw=True)
    if s.f=='C': s.R(9,7,6,2,K,raw=True); s.P(9,7,WH,True,True); s.P(11,8,WH,True,True)
    s.R(4,9,16,7,c); s.R(2,9,4,4,c,True); s.R(1,12,3,6,c,True); s.R(11,10,2,5,d); s.R(6,11,3,1,d,True); s.R(8,13,8,1,d); s.R(5,16,14,3,H_); step(s,5,14,18,5,7,H_,(60,40,50),2); s.R(4,19,2,2,H_,True)
    for x in (6,9,14,17): s.P(x,16,(110,56,30))
    s.fire(2 if s.f!='C' else 3,19 if s.f!='C' else 10,GN,(220,255,180),s.f!='C')
def HRN(s): goat(s,(226,170,112),(170,110,70))
def BAR(s): goat(s,(255,60,96),(190,20,64))
def BON(s):                                     # all bones, and a rocket on either shoulder
    s.R(7,2,8,6,BN); s.R(8,8,6,2,BN); s.R(8,4,2,3,K,True,True); s.P(9,5,RD if s.f!='C' else YE,True,True); s.R(10,7,2,1,K,raw=True)
    for x in (8,10,12): s.P(x+(x>10),9,K,raw=True)
    s.R(1,5,5,5,GY,True); s.R(1,5,5,1,WH,True); s.R(2,6,3,3,K,True,True); s.R(2,6,3,3,RD if s.f=='C' else (150,30,40),True,True); s.P(3,7,YE if s.f=='C' else RD,True,True)
    s.R(6,10,10,5,(190,200,224)); s.R(10,10,2,7,DG); s.R(6,12,4,1,DG,True); s.R(6,14,4,1,DG,True); s.R(3,10,2,5,BN,True); s.R(2,15,2,5,BN,True); s.R(1,19,3,2,RD,True); s.R(9,17,4,1,BN); s.R(7,18,8,2,(214,50,60)); step(s,7,13,20,2,8,BN,GY); s.P(6,24,BN,True)
    if s.f=='C': s.E(3.5,3,2.4,2.4,YE,True,True)
def FAT(s):                                     # as wide as a door, a cannon for each arm
    F=(238,176,96); s.E(17,15,12,11,F); s.R(12,1,10,8,F); s.E(17,5,6,5,F); s.eyes(13,4,3,1,YE); s.R(14,7,6,1,(150,70,50)); s.R(10,3,2,3,(190,120,60),True)
    if s.f=='C': s.R(13,7,8,2,K,raw=True); s.P(14,7,WH,True,True)
    s.R(9,14,16,1,(200,130,70)); s.R(11,18,12,1,(200,130,70)); s.P(16,12,(200,130,70)); s.P(17,12,(200,130,70)); s.R(0,11,8,8,GY,True); s.R(0,11,8,2,WH,True); s.R(0,17,8,2,DG,True); s.E(4,15.5,3,3,DG,True); s.E(4,15.5,2.2,2.2,YE if s.f=='C' else (120,30,20),True,True); s.E(4,15.5,1.1,1.1,WH if s.f=='C' else OR,True,True)
    step(s,9,19,22,6,5,F,(120,70,50),1)
def SPI(s):                                     # a brain with a face on four steel legs, a green gun below it
    B=(255,150,170); s.E(15,7,9,6.6,B); s.R(6,8,18,5,B)
    for x,y in ((8,3),(9,4),(11,2),(12,3),(13,2),(8,7),(10,6)): s.P(x,y,(210,90,120),True)
    s.R(9,8,3,3,K,True,True); s.R(10,8,2,2,BL if s.f!='C' else RD,True,True); s.R(12,12,6,1,K,raw=True); [s.P(x,12,WH,raw=True) for x in (12,14,17)]
    s.R(5,13,20,3,GY); s.R(5,13,20,1,WH); s.R(5,15,20,1,DG); u=s.f=='A'
    for a,q in (((5,14,1,10),(1,10,0,21-u)),((8,15,5,12),(5,12,6,21-(not u)))): s.L(*a,GY,2,True); s.L(*q,GY,2,True); s.R(q[2],q[3],2,2,DG,True)
    s.R(13,16,4,3,DG); s.R(14,18,2,2,GN,raw=True)
    if s.f=='C': s.E(15,20,3,2.6,GN,raw=True); s.E(15,20,1.5,1.4,WH,raw=True)
def FLM(s):                                     # thin and pale, arms up, and the fire is his
    C=(255,232,196); D=(206,150,110); up=s.f=='C'; s.R(9,4,6,6,C); s.R(8,5,8,3,C); s.eyes(9,6,2,1,OR); s.R(11,9,2,1,K,raw=True)
    s.R(8,10,8,7,C); [s.R(9,y,6,1,D) for y in (11,13,15)]; s.R(9,17,6,2,(150,90,60)); step(s,8,13,19,3,9,C,D); s.L(7,11,3,9 if up else 12,C,2,True); s.L(3,9 if up else 12,2,3 if up else 6,C,2,True)
    for x in (1,3,5): s.P(x,(2 if up else 5)-(x==3),C,True)
    f=s.f=='B'
    for x,h in ((0,3),(2,5),(4,4),(6,2)): s.R(x,(2 if up else 4)-h+f+(1 if x%4 else 0),2,h,YE if x in (2,4) else OR,True,True)
    if up: s.E(12,1.5,4,2,OR,raw=True); s.E(12,1.5,2,1.2,YE,raw=True)
def BIG(s):                                     # the boss: half of him is a machine
    F=(226,120,64); D=(168,70,40); M=s.f=='C'; s.R(15,5,12,9,F); s.R(14,7,14,5,F)
    for q in ((13,8,8,6),(8,6,5,2),(5,2,5,-0)): s.L(*q,BN,3,True)                      # great horns
    s.R(4,0,2,3,WH,True); s.R(16,8,4,1,K,True,True); s.R(16,9,4,2,YE if not M else RD,True,True); s.R(18,9,1,2,K,True,True); s.R(20,11,2,1,D); s.R(16,12,10,3,K,raw=True)
    for x in (16,19,22,25): s.R(x,12,1,2,WH,raw=True)
    s.R(8,15,26,10,F); s.E(9,18,6,5,F,True); s.R(20,16,2,7,D); s.R(12,18,7,1,D,True); s.R(12,21,6,1,D,True)
    s.R(14,24,14,6,(200,20,40)); [s.R(14+2*i,24+i%2,1,5,(255,90,90)) for i in range(7)]; s.R(13,30,16,2,DG)                    # his open belly
    s.R(3,19,5,9,F); s.R(3,27,6,4,F); [s.R(x,31,1,1,BN) for x in (3,5,7)]                # a fist
    s.R(33,18,6,5,F); s.R(32,22,9,10,GY); s.R(32,22,9,2,WH); s.R(32,30,9,2,DG); s.R(31,25,11,3,DG); s.R(33,32,7,3,DG); s.E(36.5,33.5,3,2.6,K,raw=True); s.E(36.5,33.5,1.8,1.6,OR if not M else YE,raw=True)   # and a launcher
    if M: s.E(36.5,36,5,4,YE,raw=True); s.E(36.5,36,2.6,2.2,WH,raw=True)
    a,b=(s.f=='A'),(s.f=='B'); s.R(11,32,8,6,F); s.R(12,37-a,6,6,F); s.R(10,42-a,9,3,D); s.R(23,32,8,5,GY); s.R(24,36-b,5,7,DG); s.R(25,36-b,1,7,WH); s.R(27,36-b,1,7,GY); s.R(22,42-b,10,3,GY); s.R(22,44-b,10,1,DG)
def MAS(s):                                     # the other boss: a brain the size of a house on a gun
    B=(255,120,150); D=(206,60,104); M=s.f=='C'; s.E(28,13,17,12,B); s.R(11,13,34,8,B)
    for a in ((16,6,20,4),(20,4,24,6),(24,6,27,2),(14,11,18,9),(18,9,21,11),(15,15,18,14)): s.L(*a,D,1,True)
    s.R(17,14,8,1,K,True,True); s.R(18,15,7,4,K,True,True); s.R(19,15,5,3,YE if not M else RD,True,True); s.R(22,15,2,3,K,True,True); s.R(20,21,16,4,K,raw=True)
    for x in range(20,36,3): s.R(x,21,2,2,WH,raw=True)
    s.R(8,20,8,5,D,True); s.R(6,24,44,5,GY); s.R(6,24,44,1,WH); s.R(6,28,44,2,DG); [s.R(x,26,2,1,RD if (x//6+(s.f=='B'))%2 else YE,raw=True) for x in range(9,48,6)]
    u=s.f=='A'
    for a,q,r in (((9,25,3,17),(3,17,1,36-u),0),((14,28,10,22),(10,22,12,37-(not u)),0)): s.L(*a,GY,4,True); s.L(*q,GY,4,True); s.R(q[2]-1,q[3],6,3,DG,True); s.E(q[0]+2,q[1]+2,2.6,2.6,WH,True)
    s.R(23,29,10,4,DG); s.R(22,31,12,3,GY); s.E(28,35,5,3.6,GY); s.E(28,35,3.6,2.4,K,raw=True); [s.P(x,y,GY,raw=True) for x,y in ((26,34),(29,34),(26,36),(29,36),(27,35),(28,35))]
    if M: s.E(28,37,7,4,YE,raw=True); s.E(28,37,4,2.4,WH,raw=True); [s.R(x,36,2,1,OR,raw=True) for x in (18,36)]
SIZE=dict(GRU=(18,17,4),SHO=(18,17,4),NAZ=(18,17,4),GUN=(22,20,3.6),IMP=(20,19,3.6),PIG=(22,19,3.4),GHO=(22,19,3.4),SOU=(20,17,3),EYE=(24,23,3.2),PAI=(26,20,3.2),HRN=(24,25,3.4),BAR=(24,25,3.6),BON=(22,28,3.2),FAT=(34,27,3.2),SPI=(30,23,3.6),FLM=(24,28,3.2),BIG=(42,45,3),MAS=(56,40,3.6))
# ---- From the few big pixels of the sheet to twice as many small ones: corners are cut, every patch of one colour gets a
# round form with light from the upper left, its colours move towards blue in the dark and towards yellow in the light,
# and materials show. What is still missing after that is drawn by hand, in small pixels (class Fine and below).
from scipy.ndimage import distance_transform_edt, gaussian_filter, label
BAYER=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16.-.47
def twice(key):                          # scale2x
    p=np.pad(key,1,mode='edge'); B,D,F,H_,E=p[:-2,1:-1],p[1:-1,:-2],p[1:-1,2:],p[2:,1:-1],p[1:-1,1:-1]; o=np.zeros((key.shape[0]*2,key.shape[1]*2),key.dtype)
    ok=(B!=H_)&(D!=F); o[::2,::2]=np.where(ok&(D==B),D,E); o[::2,1::2]=np.where(ok&(B==F),F,E); o[1::2,::2]=np.where(ok&(D==H_),D,E); o[1::2,1::2]=np.where(ok&(H_==F),F,E); return o
def ramp(c,v):                           # v: 0 dark to 1 light, .5 = as it is
    c=np.array(c,float); dark=c*(.30,.24,.42)+(10,2,26); mid=c*(.66,.60,.74)+(4,0,12); hi=c+(255-c)*(.42,.40,.26); top=c+(255-c)*(.80,.80,.62)
    stops=[(0,dark),(.27,mid),(.5,c),(.76,hi),(1,top)]
    for (a,x),(b,y) in zip(stops,stops[1:]):
        if v<=b: return x+(y-x)*(v-a)/(b-a)
    return top
class Fine:                              # small pixels, on top. Same numbers as the sheet, in halves
    def __init__(s,a,f): s.a,s.f,s.h,s.w=a,f,a.shape[0],a.shape[1]
    def P(s,x,y,c,m=False,on=True):
        X=int(round(x*2)); Y=int(round(y*2))
        for q in ((X,s.w-1-X) if m else (X,)):
            if 0<=q<s.w and 0<=Y<s.h and (not on or s.a[Y,q,3]>0): s.a[Y,q]=(*[int(v) for v in c],255)
    def L(s,x0,y0,x1,y1,c,m=False,on=True):
        n=int(max(abs(x1-x0),abs(y1-y0))*2)
        for i in range(n+1): s.P(x0+(x1-x0)*i/max(n,1),y0+(y1-y0)*i/max(n,1),c,m,on)
    def D(s,x,y,k=.6,m=False):           # darker (or lighter) than it is there
        X=int(round(x*2)); Y=int(round(y*2))
        for q in ((X,s.w-1-X) if m else (X,)):
            if 0<=q<s.w and 0<=Y<s.h and s.a[Y,q,3]>0: s.a[Y,q,:3]=np.clip(s.a[Y,q,:3]*k+(0 if k<1 else 18),0,255)
    def DL(s,x0,y0,x1,y1,k=.6,m=False):
        n=int(max(abs(x1-x0),abs(y1-y0))*2)
        for i in range(n+1): s.D(x0+(x1-x0)*i/max(n,1),y0+(y1-y0)*i/max(n,1),k,m)
    def A(s,x,y,art,pal,m=False,on=False):
        for Y,r in enumerate(art.strip('\n').split('\n')):
            for X,ch in enumerate(r):
                if ch in pal: s.P(x+X/2,y+Y/2,pal[ch],m,on)
    def spots(s,x0,y0,x1,y1,n,k=.72,seed=1,m=True):
        r=np.random.default_rng(seed)
        for _ in range(n): s.D(r.uniform(x0,x1),r.uniform(y0,y1),k,m)
    def fur(s,x0,y0,x1,y1,seed=2,k=.62):
        r=np.random.default_rng(seed)
        for _ in range(int((x1-x0)*(y1-y0)*1.1)):
            x,y=r.uniform(x0,x1),r.uniform(y0,y1); s.D(x,y,k); s.D(x,y+.5,k); s.D(x+.5,y,1.22)
MATTE={}                                 # which colours are metal
FIRE={YE,OR,GN,(220,255,180)}
METAL={GY,DG,WH,(190,200,224),(150,150,170)}
def paint(s,name):
    h,w=s.h,s.w; keys=[None]; key=np.zeros((h+2,w+2),int); raw=np.zeros((h+2,w+2),int)
    for y in range(h):
        for x in range(w):
            if s.on[y,x]:
                c=(*s.c[y,x],int(s.raw[y,x]))
                if c not in keys: keys.append(c)
                key[y+1,x+1]=keys.index(c)
    k2=twice(key); H2,W2=k2.shape; solid=k2>0; g=np.zeros((H2,W2,4),int)
    whole=np.minimum(distance_transform_edt(solid),9.); height=np.sqrt(np.clip(1-(1-whole/9)**2,0,1))*9*.55
    for i in range(1,len(keys)):
        if keys[i][3]: continue
        lab,n=label(k2==i)
        for j in range(1,n+1):
            m=lab==j; d=distance_transform_edt(np.pad(m,1))[1:-1,1:-1]; r=max(1.5,min(d.max(),7.)); d=np.minimum(d,r); height[m]+=(np.sqrt(np.clip(1-(1-d/r)**2,0,1))*r*.95)[m]
    flat=gaussian_filter(height,.75); gy,gx=np.gradient(flat); nz=1/np.sqrt(gx**2+gy**2+1); lum=(gx*.55+gy*.72)*nz*.62+nz*.46       # light from the upper left
    ao=np.zeros_like(lum)
    for i in range(1,len(keys)):          # a patch that lies under another one is darker where they meet, below it
        m=k2==i; up=np.roll(m,1,0)|np.roll(m,2,0); ao[up&~m&solid]+=.10
    low=np.linspace(.06,-.10,H2)[:,None]; edge=np.zeros((H2,W2)); fire=np.isin(k2,[i for i in range(1,len(keys)) if keys[i][3] and tuple(keys[i][:3]) in FIRE]); edge=distance_transform_edt(fire)
    lab,n=label(fire)
    for j in range(1,n+1):
        if (lab==j).sum()<34: edge[lab==j]=2.6      # an eye, not a fire
    for y,x in zip(*np.nonzero(solid)):
        c=keys[k2[y,x]]; rgb=c[:3]
        if c[3]:
            if tuple(rgb) in FIRE:        # hot in the middle, and it eats itself up at the edge
                q=edge[y,x]; rgb=np.array(rgb,float); rgb=rgb*(.86,.62,.55) if q<1.1 and (x*7+y*13)%5 else rgb*(1,.86,.8) if q<2.1 and (x+y)%2 else rgb+(255-rgb)*.45 if q>3.4 else rgb
            g[y,x]=(*np.clip(rgb,0,255).astype(int),255); continue
        if max(rgb)<=30: g[y,x]=(*rgb,255); continue
        v=lum[y,x]+low[y,0]-ao[y,x]
        if tuple(rgb) in METAL: v=v*1.25-.12+(.22 if (x+y*2)%13<2 else 0)*(v>.35)
        v=np.clip(v,0,1); v=np.clip((np.floor(v*7+BAYER[y%4,x%4]*.38+.5))/7,0,1)
        g[y,x]=(*np.clip(ramp(rgb,v),0,255).astype(int),255)
    # between two colours the darker one gives a line, not black
    return g,k2,keys
DETAIL={}; LIST=[]
def creature(n):
    w,h,k=SIZE[n]; k=max(1,round(k))
    for f in 'ABC':
        s=Sheet(w,h,f); globals()[n](s); g,k2,keys=paint(s,n)
        F=Fine(g[2:-2,2:-2],f)
        if n in DETAIL: DETAIL[n](F)
        solid=g[...,3]>0
        if n=='GHO':
            q=np.indices(solid.shape).sum(0); hole=(q//2%3==0)&(np.pad(twice(s.raw.astype(int)),2)==0)&(np.random.default_rng(3).random(solid.shape)>.12); g[hole]=0
        ink=np.zeros_like(solid)
        for dy,dx in ((0,1),(0,-1),(1,0),(-1,0)): ink|=np.roll(np.roll(solid,dy,0),dx,1)
        near=np.zeros((*solid.shape,3))
        for dy,dx in ((1,0),(0,1),(0,-1),(-1,0)):
            r=np.roll(np.roll(g,dy,0),dx,1); near=np.where((r[...,3]>0)[...,None],r[...,:3],near)
        rim=ink&~solid; g[rim]=np.c_[np.clip(near[rim]*(.16,.10,.22)+(8,2,18),0,255).astype(int),np.full(rim.sum(),255)]
        if n=='GHO': g[rim]=(170,160,255,255)
        g[...,3]=np.where(g[...,3]>0,248,0)       # not quite solid: that is how arcade.fp knows them
        a=g.repeat(k,0).repeat(k,1).astype('uint8'); Image.fromarray(a,'RGBA').save(f'{out}/GH{n}{f}.png')
        LIST.append(f'Graphic "GC{n}{f}", {a.shape[1]}, {a.shape[0]}\n{{\n\tXScale 2\n\tYScale 2\n\tOffset {(w+2)*k}, {(h+2)*k*2-2*k}\n\tPatch "graphics/glean/GH{n}{f}.png", 0, 0\n}}\n')
# BY HAND BEGINS
# ---- by hand. d: a dark line, l: a light one. x, y in the sheet's own pixels, halves are the small ones
def _soldier(F,coat,skin=SK):
    d=dim(coat,.5); l=lit(coat,.45); sk=dim(skin,.72)
    F.L(5.5,3.5,7,4 if F.f=='C' else 3.5,(60,30,30),True)                                  # brows
    F.P(8.5,5.5,sk); F.P(9,5.5,lit(skin,.4)); F.P(8.5,6,sk)                                 # nose
    if F.f!='C': F.L(8,6.5,9.5,6.5,(150,70,60))
    F.P(4.5,5,sk,True); F.L(5.5,6.5,7,7,sk,True)                                            # ears, jaw
    F.L(6.5,7.5,8.5,9,d,True); F.L(6,7.5,8,9,l,True)                                        # collar
    F.L(3,8,3,11,d,True); F.P(3.5,8,l,True); F.L(4,8.5,4.5,10.5,d,True)                      # sleeves
    F.P(8.5,12,YE); F.P(9,12,WH); F.P(8.5,12.5,(200,140,20)); F.P(9,12.5,YE)                 # buckle
    for x in (5,11.5): F.L(x,12,x+1,12,dim((150,90,50),1.1)); F.L(x,12.5,x+1,12.5,(80,44,28))  # pouches
def _GRU(F):
    _soldier(F,(196,190,84)); G=(60,210,70)
    for x in (5,6.5,8,9.5,11,12.5): F.L(x,.5,x-.5,2,dim(G,.55)); F.L(x+.5,.5,x+.5,1.5,lit(G,.5))
    F.L(5,2.5,12.5,2.5,dim(G,.45)); F.spots(6,13,8,16,7,.7,4); F.L(6,14,7,14,(60,90,40)); F.L(11,14.5,12,14.5,(60,90,40)); F.L(5,16,6,16,(190,80,70)); F.L(10,16,11,16,(190,80,70))
    F.L(6,11,12.5,8.5,(200,208,230)); F.L(7,12,11,10,(40,42,66)); F.P(8,11.5,(200,208,230)); F.P(12.5,8,K); F.P(3.5,12.5,(214,140,80)); F.P(4,12,(214,140,80))
def _SHO(F):
    _soldier(F,(62,64,92)); 
    F.L(6,.5,11.5,.5,(255,240,216)); F.D(8,1.5,.8); F.D(10,1,.8); F.L(12,1.5,13,4,(214,160,120)); F.L(4.5,4.5,4.5,5.5,(214,160,120))
    F.L(5.5,6.5,6.5,6.5,(196,150,110)); F.L(11,6.5,12,6.5,(196,150,110)); F.L(6.5,7,11,7,(190,144,104))    # stubble
    for y in (8,9): F.L(6.5,y,7.5,y,(255,120,110)); F.L(10.5,y,11.5,y,(255,120,110)); F.L(6.5,y+.5,7.5,y+.5,(130,14,30)); F.L(10.5,y+.5,11.5,y+.5,(130,14,30))
    F.L(3,10,14,10,(226,232,250)); F.L(3,10.5,14.5,10.5,(120,128,164)); F.L(3,11,8,11,(50,52,80)); F.L(7.5,11,10.5,11,(226,150,76)); F.L(7.5,12.5,10.5,12.5,(96,50,24)); [F.L(x,11.5,x,12,(120,66,30)) for x in (8,9,10)]
    F.P(14.5,10,K); F.P(14.5,10.5,K); F.L(5,16,6.5,16,(255,110,100)); F.L(10,16,11.5,16,(255,110,100)); F.L(6,14,7,14.5,(36,38,60)); F.L(10.5,14.5,12,14,(36,38,60))
def _NAZ(F):
    _soldier(F,(60,120,255)); F.L(5,1,12,1,(130,180,255)); F.L(4,2,13.5,2,(16,24,76)); F.L(5,3,12.5,3,(16,24,76)); F.P(8.5,1,YE); F.P(9,1,(255,250,180)); F.P(8.5,1.5,(200,140,20)); F.P(9,1.5,YE)
    F.L(8.5,8,8.5,11.5,(24,50,160)); [F.P(9.5,y,YE) for y in (8.5,9.5,11)]; F.L(4,10,13.5,10,(226,232,250)); F.L(4.5,10.5,13,10.5,(70,76,110)); F.L(9.5,11.5,9.5,12.5,(50,52,80)); F.L(6,14,7,14.5,(20,46,130)); F.L(10.5,14.5,12,14,(20,46,130)); F.L(5,16,6.5,16,(96,96,130)); F.L(10,16,11.5,16,(96,96,130))
def _GUN(F):
    R=(236,48,44); F.L(6.5,.5,14,.5,(236,110,90)); F.L(6,2,15,2,(84,20,18)); F.L(7,1,14,1.5,(120,30,24)); F.L(6.5,4.5,14.5,4.5,(90,80,120)); [F.L(x,5.5,x,6.5,(50,32,36)) for x in (8,9.5,11,12.5)]; F.L(8,5,13,5,(150,110,104))
    F.L(1.5,7.5,4,7.5,(255,190,160),True); F.L(1.5,9,4,9.5,(130,16,24),True); F.L(5,8.5,5,13,(130,16,24),True); F.L(10.5,8,10.5,10,(130,16,24)); F.L(6,8,8,8,(255,140,120)); F.L(13,8,16,8,(255,140,120))
    for i in range(6): F.P(5+i*2,7+i,(255,250,200)); F.P(6.5+i*2,7.5+i,(140,80,10)); F.P(5+i*2,7.5+i,(255,180,40))
    F.L(1.5,12,2.5,12,(190,110,80),True); F.P(1.5,13,(190,110,80),True); F.L(8.5,11.5,16,11.5,(226,232,250)); F.L(8.5,13,16,13,(50,52,84)); F.L(9,14,15,14,(40,42,70)); F.P(10,12.5,RD); F.P(11,12.5,GN)
    for a in range(0,360,45): F.P(18.2+2.6*np.cos(np.radians(a)),12.7+2.6*np.sin(np.radians(a)),(226,232,250) if 180<=a<=315 else (60,64,96))
    F.L(6.5,16.5,8,16.5,(110,20,30)); F.L(13.5,16.5,15,16.5,(110,20,30)); F.L(6,18.5,8,18.5,(130,90,120)); F.L(13,18.5,15,18.5,(130,90,120))
def _IMP(F):
    B=(226,112,30); d=(120,40,14); l=(255,190,110); F.L(5.5,1.8,8.4,2.5,d,True); F.L(5.5,1.2,8,1.8,l,True); F.P(9,5,d,True); F.P(9.5,4,l,True)                  # heavy brows
    F.L(9.5,1,9.5,2.5,d,True); F.L(7.5,1.5,8,2,l,True); F.L(5,5,6.5,6.5,d,True); F.P(9,4.5,d,True)
    if F.f!='C': F.L(7.5,6.5,12,6.5,(90,24,10)); F.P(8,6.5,BN,True)
    else: [F.P(x,7.5,BN) for x in (7.5,9,10.5,12)]; F.L(8,7,11.5,7,(170,20,30))
    F.L(5,8.5,9,9,l,True); F.L(9.5,9,9.5,12.5,(170,90,30)); [F.L(8,y,9,y+.3,(190,100,40),True) for y in (10,11,12)]; F.L(5,10.5,7.5,11,d,True); F.L(4,9,4,12,d,True)     # chest and belly
    F.L(1.5,11.5,1.5,14,d,True); F.L(2.5,10,2.5,13.5,l,True); F.P(1,15.5,WH,True); F.P(2,15.5,BN,True); F.P(3,15.5,WH,True); F.L(6.5,14,6.5,17,l,True); F.L(8.5,14.5,8,18,d,True); F.P(6,16,d,True); F.L(6,18.5,8,18.5,BN,True); F.spots(5,8,14,18,26,.72,3)
def _pig(F,c,d,l):
    F.L(4.5,2.8,8.4,3.5,d,True); F.L(5,2.2,8,2.8,l,True); F.P(9.5,6,d,True); F.P(9.5,6.5,K,True); F.L(10,5.5,11.5,5.5,l)              # brow, nostrils
    [F.L(9+i*.2,y,12.8-i*.2,y,d) for i,y in enumerate((4,4.8))]; F.L(3,7.5,18.5,7.5,(255,170,190) if c[0]>200 else l); F.L(3,12.5 if F.f!='C' else 14.5,18.5,12.5 if F.f!='C' else 14.5,d)
    for x in range(4,18,3): F.P(x,9.5,(200,196,214)); F.P(x+.5,8,(255,255,255))
    for x in range(3,19,3): F.P(x+1.5,(12.5 if F.f=='C' else 10.5),(200,196,214))
    F.L(1.5,9.5,2,12.5,d,True); F.L(2.2,9,2.6,12,l,True); F.L(3.5,16,6.5,16,l,True); F.L(4,17.5,7,17.5,d,True); [F.P(x,18.5,WH,True) for x in (3.5,5,6.5)]; F.L(3,1.5,3,3,(190,180,150),True); F.spots(4,1,18,7,16,.74,5); F.spots(2,13,20,16,14,.74,6)
def _PIG(F): _pig(F,(255,84,150),(140,14,70),(255,190,214))
def _GHO(F): _pig(F,(130,110,255),(50,34,160),(200,190,255))
def _SOU(F):
    d=(120,104,130); 
    F.L(5.5,9.5,8.5,10,(90,76,100),True); F.L(5.5,9,8.5,9.4,WH,True); F.L(9.5,7,9,9,d); F.L(9,9,9.8,9.6,d); F.L(12,7.4,12.6,8.6,d); F.L(5,13,6.5,14,d,True); F.L(4.8,12.5,6.2,13.4,WH,True); F.P(9.5,12,d,True); F.P(9.5,13.5,d,True)
    [F.L(x+.5,15,x+.5,16.5,(190,180,200)) for x in (6,8,10,12)]; F.P(7,11,(255,170,160),True); [F.L(x,6,x+.3,7.2,(90,96,124),True) for x in (1.5,2.5)]
    for x,y,c in ((7,3,WH),(9.5,2,WH),(12,4,WH),(5,6,YE),(14.5,5,YE),(10.5,4,(255,250,180)),(8,5,(255,250,180)),(4.5,8,(255,70,20)),(15.5,7,(255,70,20)),(6.5,2,(255,70,20)),(12.5,3,(255,70,20))): F.P(x,y,c); F.P(x,y+.5,c)
def _EYE(F):
    d=(130,8,30); l=(255,170,160); F.L(7.5,5.5,9,4.6,d,True); F.L(9,4.6,11.5,4.2,d,True); F.L(7.5,11,9,12,d,True); F.L(9,12,11.5,12.2,l,True)     # lids
    for a in range(0,360,30): F.P(11.7+1.7*np.cos(np.radians(a)),8.2+1.9*np.sin(np.radians(a)),(12,120,40) if F.f!='C' else (200,120,0))
    F.P(11,7,WH); F.P(11.5,7,WH); F.P(11,7.5,WH); [F.L(*q,(255,130,130)) for q in ((8.5,8,9.3,8.3),(14.5,8.6,15.2,8.2),(9,10,9.6,9.6),(14.3,10,14.8,10.4))]
    M=F.f=='C'; F.L(4.5,12.5,19,12.5,d); F.L(5,13,18.5,13,(255,120,130))
    for x in range(5,19,3): F.P(x,14.5,(196,200,226)); F.P(x+1,13,(196,200,226))
    F.L(6.5,16 if not M else 17,17,16 if not M else 17,(70,96,230)); F.L(7,15.5,16,15.5,(12,20,110))
    F.spots(3,5,8,20,34,.74,7); F.spots(4,3,9,8,10,1.25,8); F.L(5,18.5,8,20.5,d,True); F.L(2.5,9,3.5,14,l); [F.L(x,3,x+.4,4,(196,186,160),True) for x in (5.5,9.5)]
def _PAI(F):
    d=(100,44,20); l=(250,180,124); F.L(9.5,6,11,5,d,True); F.L(11,5,13,4.7,d,True); F.L(10,10.5,13,11.2,l,True); F.P(12,7,WH); F.P(12,7.5,WH); [F.P(12.7+2.4*np.cos(np.radians(a)),7.8+2.1*np.sin(np.radians(a)),(220,120,0)) for a in range(0,360,40)]
    F.L(6.5,12.5,12.5,12.5,d,True); F.L(7,15.5 if F.f!='C' else 18.5,12.5,15.5 if F.f!='C' else 18.5,l,True); [F.P(x+.5,14,(200,190,160)) for x in range(8,18,3)]
    F.L(5.5,8,6.5,13,l); F.spots(5,3,12,18,40,.72,9); [F.L(6+i,16.5+i*.4,7+i,17+i*.4,d,True) for i in range(0,5,2)]; F.L(1.5,11,3,10.8,l,True); F.L(1,14,1.5,15.5,d,True); F.L(4.5,2,4.5,4.5,(190,180,150),True)
    if F.f=='C': F.P(12.5,15.5,K); F.P(13.5,15.5,K); F.P(13,16.5,K)
def _goat(F,c,d,l):
    F.L(8,3.8,10.6,4.5,d,True); F.L(8,3.2,10.5,3.9,l,True); F.P(11,6.5,d,True); F.P(10.5,6.5,l,True); F.P(10.5,7,K,True); F.L(9,8,11,8.6,d,True)      # brow, snout
    if F.f!='C': F.P(9.5,8,BN,True)
    F.L(5,9.6,10.5,9.8,l,True); F.L(5,12.4,10.4,12.8,d,True); F.L(6,11.8,10,12.2,l,True); [F.L(8.5,y,11,y,d,True) for y in (13.8,15)]; [F.L(8.7,y+.5,10.8,y+.5,l,True) for y in (13.8,15)]; F.L(5.5,13,6.5,15.5,d,True)   # chest, belly, ribs
    F.L(2.5,9.5,4.5,9.6,l,True); F.L(4.6,10,4.4,13,d,True); F.L(2,12,2.5,16,l,True); F.L(3.4,12.5,3,16.5,d,True); F.L(1.5,15,3,15.2,d,True)
    F.fur(5,16,19,22,11); F.L(6,16.3,18,16.3,(70,34,18)); F.L(5.5,23.5,8.5,23.5,(140,120,130),True); F.P(7.5,24,K,True); F.L(4,1.5,4,4,(196,186,160),True); [F.L(x,4.5,x,5.5,(196,186,160),True) for x in (5,6.5)]; F.spots(4,9,20,15,24,.78,12)
def _HRN(F): _goat(F,(226,170,112),(120,72,44),(255,226,184))
def _BAR(F): _goat(F,(255,60,96),(130,10,46),(255,180,190))
def _BON(F):
    d=(130,116,124); F.L(7.5,3.5,10,3.8,d,True); F.L(7.5,3,10,3.2,WH,True); F.L(11.5,2,11,4,d); F.P(10.5,7,K); [F.L(x,8.8,x,9.6,(90,80,96)) for x in (9,10,11,12,13)]; F.L(8,7.5,9,8.5,d,True)
    [ (F.L(6.5,y,10,y+.4,WH,True),F.L(6.5,y+.6,10,y+1,(70,76,110),True)) for y in (10.5,12.2,13.8)]; [F.P(11,y,WH) for y in (10.5,12,13.5,15,16.5)]; [F.P(11,y+.5,(70,76,110)) for y in (10.5,12,13.5,15)]
    F.L(1,5,5.5,5,WH,True); F.L(1,9.5,5.5,9.5,(50,52,84),True); F.L(5.5,6,5.5,9,(60,64,96),True); F.P(1.2,5.7,(60,64,96),True); F.P(1.2,8.7,(60,64,96),True); F.L(2.5,12,4.5,12.2,d,True); F.L(2.5,14.6,4,14.8,d,True); F.L(1,19.5,3.5,19.5,(255,130,130),True); F.L(1,20.5,3.5,20.5,(120,8,24),True); F.L(7,18.3,14.5,18.3,(255,140,140)); F.L(7,19.5,14.5,19.5,(120,14,30)); F.L(7,22.8,8.8,23,d,True); F.L(6.5,24,8.6,24.2,WH,True)
def _FAT(F):
    d=(140,84,40); l=(255,224,166); F.L(12.5,2.8,15.8,3.5,d,True); F.L(12.5,2.2,15.5,2.9,l,True); F.P(16,6.2,d,True); F.L(13,6.4,15,7,d,True); F.L(12.5,8.6,16.5,9.4,d,True); F.L(12.5,9.2,16.5,10,l,True)
    F.L(8,11,14,13.4,d,True); F.L(8,10.5,14,12.8,l,True); F.L(14,13.4,16.5,13.4,d,True); F.L(8,18.8,16.5,19.6,d,True); F.L(8.5,18.2,16.5,19,l,True); F.L(10,21.6,16.5,22.4,d,True); F.P(16.5,16.2,(100,50,24)); F.L(16,15.8,17.5,15.8,l); F.spots(8,2,17,24,60,.78,13)
    F.L(0,11,7.5,11,WH,True); [F.P(x,12.6,(60,64,96),True) for x in (.8,3.6,6.6)]; F.L(0,18.5,7.5,18.5,(40,42,70),True); [F.P(3.7+3.4*np.cos(np.radians(a)),15.2+3.4*np.sin(np.radians(a)),(226,232,250) if a>180 else (50,52,84),True) for a in range(0,360,30)]; F.L(7.8,12,9.5,13,(110,30,40),True); F.L(7.8,16,9.5,17,(110,30,40),True); [F.P(x,26.5,BN,True) for x in (9.5,11,12.5)]
def _SPI(F):
    d=(170,50,90); l=(255,214,220)
    for q in ((7,5,9,3.4),(9,3.4,10,5),(10,5,12,3),(12,3,13,4.6),(13,4.6,14.6,2),(7.4,7.4,9,6),(9,6,11,7),(11,7,13,5.8)): F.L(*q,d,True); F.L(q[0],q[1]+.6,q[2],q[3]+.6,l,True)
    F.L(14.7,1,14.7,7.5,d); F.L(8.5,7.4,12,8.6,(110,20,60),True); F.P(10,8,WH,True); F.L(12,11.6,17.5,11.6,d); F.L(5,13,24.5,13,WH); [F.P(x,14.5,(60,64,96)) for x in range(6,25,3)]; [F.P(x+.5,14.5,(226,232,250)) for x in range(6,25,3)]; F.L(9,15.2,20.5,15.2,(36,38,60)); [F.P(x,15,RD if (x+(F.f=='B'))%2 else YE) for x in (10,11,18,19)]
    F.L(2,11,2,11.5,WH,True); F.P(5.5,12.5,WH,True); F.L(13.5,17,13.5,18,(200,206,230)); F.L(14.3,18.3,15,18.3,WH)
def _FLM(F):
    d=(170,110,84); l=(255,250,236); F.L(8.5,5,11,5.8,d,True); F.L(8.5,4.6,11,5.3,l,True); F.P(11.5,8,d,True); F.L(9,8,10.5,9.4,d,True); F.L(11,9.5,12.5,9.5,(110,40,40)); [F.L(8.5,y,11,y+.5,d,True) for y in (10.6,12.4,14.2)]; [F.L(8.5,y-.5,11,y,l,True) for y in (10.6,12.4,14.2)]; F.L(11.7,10,11.7,16.5,d)
    F.L(9,17.3,14.5,17.3,(220,150,100)); F.L(9,18.4,14.5,18.4,(80,44,28)); F.L(8.5,21,8.5,25,l,True); F.L(10.2,20,10.2,26,d,True); F.L(8.5,23,10,23.2,d,True); F.L(8.2,27.4,10.4,27.4,d,True)
    for x,y in ((1,3),(3,2),(5,3),(2,4.5)): F.P(x,y+(F.f=='C')*-1.5,WH,True); F.P(x+.5,y+1+(F.f=='C')*-1.5,(255,250,180),True); F.P(x-.5,y-1+(F.f=='C')*-1.5,(255,70,20),True)
def _BIG(F):
    d=(110,34,20); l=(255,190,130); M=F.f=='C'
    F.L(14.5,7.2,19.5,9,d,True); F.L(14.5,6.6,19.5,8.2,l,True); F.L(20.7,8,20.7,11,d); F.P(19.5,11.3,K,True); F.L(17.5,11.6,20,11.6,d,True); F.L(15.5,12,16,14.6,d,True); F.L(16,11.8,25.5,11.8,(150,20,30)); F.L(16,14.9,25.5,14.9,(150,20,30))
    for x in (16,19,22,25): F.P(x,13.5,(200,190,170)); F.P(x+.5,12,WH)
    [F.L(x,y,x+1.4,y+1.6,(186,172,140),True) for x,y in ((5.2,3.6),(6.2,5),(8,6.4),(10,7),(12,7.4))]; F.L(4.6,1,5.4,4,WH,True)
    F.L(9,15.6,19.5,16,l,True); F.L(10,20,19.6,21,d,True); F.L(10,19.4,19.4,20.2,l,True); F.L(20.8,16.6,20.8,23.4,(90,24,14)); F.L(13,22.8,19,23.4,d,True); F.L(5.5,14.6,10,13.8,l,True); F.L(11.6,15,12.4,20,d,True); F.L(4.4,20,5,26,l); F.L(7,19,7,26.5,d); F.L(4,23.4,6.6,24,d); F.L(4,28.6,8,28.6,d); [F.L(x,30,x,31.4,WH) for x in (3.5,5.5,7.5)]
    for i in range(6): F.L(14.4+2*i,24.4+i%2,15.2+2*i,26+i%2,(255,170,170)); F.L(15.2+2*i,26.6+i%2,14.4+2*i,28.8+i%2,(110,4,30))
    F.L(13.5,23.8,28,23.8,(90,10,20)); F.L(13,30.2,28.6,30.2,(150,160,196)); [F.P(x,31.2,YE) for x in (15,18,21,24,27)]
    F.L(32,22,40.4,22,WH); F.L(33,24.6,40,24.6,(90,96,130)); [F.P(x,23.4,(60,64,96)) for x in (33,36,39)]; F.L(31.5,25.4,41.4,25.4,(170,178,206)); F.L(31.5,27.4,41.4,27.4,(40,42,66)); [F.L(x,28.6,x,31,(226,232,250)) for x in (33,35.5,38)]; F.P(34.5,29.6,RD); F.P(35,29.6,(255,160,160)); F.P(37,29.6,GN if not M else YE)
    [F.P(36.2+3.1*np.cos(np.radians(a)),33.2+2.8*np.sin(np.radians(a)),(226,232,250) if a>180 else (60,64,96)) for a in range(0,360,24)] if not M else None
    F.L(29,17,33,20,(60,20,20)); F.L(30,16,34,19,(150,40,40)); F.L(11.5,33,12,37,l); F.L(17,33,16.6,41,d); F.L(12,38,16,38.6,d); [F.L(x,43.6,x,44.4,BN) for x in (10.5,13,15.5,17.5)]
    a=.5*(F.f=='B')*2; F.L(23.4,32.4,30.4,32.4,WH); [F.P(x,34.4,(60,64,96)) for x in (24,27,30)]; F.L(25.2,36.4,25.2,41.6-a,WH); F.L(28.6,36.4,28.6,41.6-a,(40,42,66)); F.L(26.4,37,26.4,41-a,(255,170,60)); F.L(22,42.4-a,31.4,42.4-a,WH); F.spots(9,15,20,23,46,.8,14); F.spots(15,5,21,11,16,.8,15)
def _MAS(F):
    d=(160,30,76); l=(255,206,216); M=F.f=='C'
    for q in ((13,12,15,8),(15,8,17,10),(17,10,19,5),(19,5,21.4,8),(21.4,8,23,3),(23,3,25.4,6),(25.4,6,27.4,2),(12.6,16,15,12.6),(15,12.6,17.4,14),(18.6,11.4,21.6,12.6),(21.6,12.6,24,9),(24,9,26.6,11)): F.L(*q,d,True); F.L(q[0]+.4,q[1]+.8,q[2]+.4,q[3]+.8,l,True)
    F.L(27.7,1.6,27.7,13,d); F.L(16.5,13.6,25,15,(120,10,50),True); F.L(16.5,13,25,14.2,l,True); F.P(19.5,15.5,WH,True); F.P(20,15.5,WH,True); F.P(19.5,16,WH,True); F.L(18.5,19.4,24.5,19.8,d,True); F.L(26,18,27,20,d,True)
    F.L(19.5,20.6,35.5,20.6,d); F.L(20,24.9,35,24.9,(200,20,60)); [ (F.P(x+.5,22.8,(200,190,206)),F.P(x,21,WH)) for x in range(20,36,3)]
    F.L(6,24,49.5,24,WH); F.L(6,25.4,49.5,25.4,(110,118,150)); [ (F.P(x,27.4,(60,64,96)),F.P(x+.5,27.4,(226,232,250))) for x in range(7,50,4)]; F.L(8.4,20.4,15.4,20.4,(255,170,190),True); [F.L(x,21.6,x,23.8,(110,10,50),True) for x in (10,12,14)]
    for q in ((9.6,25,3.8,17),(14.6,28,10.8,22)): F.L(*q,WH,True)
    F.L(1.8,20,1.4,34,WH,True); F.L(4.2,19,3.6,34,(60,64,96),True); F.L(10.6,24,12.4,35,WH,True); F.L(13.4,24.6,14.8,35,(60,64,96),True); [F.P(x,y,RD,True) for x,y in ((3.4,18.6),(10.8,23.4))]
    F.L(22,31,33.4,31,WH); F.L(22,33.4,33.4,33.4,(50,52,84)); [F.P(27.6+4.4*np.cos(np.radians(a)),34.8+3.1*np.sin(np.radians(a)),(226,232,250) if a>180 else (60,64,96)) for a in range(0,360,20)] if not M else None
    [F.P(x,29.6,GN if (int(x)+(F.f=='B'))%2 else (20,90,40)) for x in (24,25,26,29,30,31)]
for n_ in SIZE: DETAIL[n_]=globals()['_'+n_]
# BY HAND ENDS
for n in SIZE: creature(n)
for n, (b, s, a) in ITEM.items(): make(n, b, s, a, dict(BOM=2, FLO=2, STA=2).get(n, 1), 'AB', False)
b, sec, a = ITEM['ORB']; make('ORB', 'y', 'r', a, 1, 'B', False)
open(f'{out}/textures.glean.critters.txt','w').write('// Gyro Lean: the arcade\'s creatures have twice as many pixels as they are large (make_critters.py)\n'+'\n'.join(LIST))
