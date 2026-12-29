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
    s.P(1,14,(200,20,40),True); s.P(4,21,BN,True); s.P(9,22,BN,True)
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
def creature(n):
    w,h,k=SIZE[n]; k=max(1,round(k)); 
    for f in 'ABC':
        s=Sheet(w,h,f); globals()[n](s); g=np.zeros((h+2,w+2,4),int); on=np.zeros((h+2,w+2),bool); on[1:-1,1:-1]=s.on
        for y in range(h):
            for x in range(w):
                if not s.on[y,x]: continue
                c=tuple(s.c[y,x])
                if not s.raw[y,x] and max(c)>30:
                    if y==0 or not s.on[y-1,x]: c=lit(c,.5)
                    elif y+1<h and not s.on[y+1,x] or x+1<w and not s.on[y,x+1]: c=dim(c,.78)
                if s.hole[y,x]: continue
                g[y+1,x+1]=(*c,255)
        ink=np.zeros_like(on)
        for dy,dx in ((0,1),(0,-1),(1,0),(-1,0)):
            r=np.zeros_like(on); ys=slice(max(dy,0),on.shape[0]+min(dy,0)); yt=slice(max(-dy,0),on.shape[0]+min(-dy,0)); xs=slice(max(dx,0),on.shape[1]+min(dx,0)); xt=slice(max(-dx,0),on.shape[1]+min(-dx,0)); r[ys,xs]=on[yt,xt]; ink|=r
        g[ink&~on]=(14,6,26,255)
        if n=='GHO': g[ink&~on]=(170,160,255,255)
        g[...,3]=np.where(g[...,3]>0,248,0)       # not quite solid: that is how arcade.fp knows them
        a=g.repeat(k,0).repeat(k,1).astype('uint8'); p=f'{out}/GC{n}{f}.png'; Image.fromarray(a,'RGBA').save(p); b=open(p,'rb').read(); c=b'grAb'+struct.pack('>ii',(w+2)*k//2,(h+2)*k-k)
        open(p,'wb').write(b[:33]+struct.pack('>I',8)+c+struct.pack('>I',zlib.crc32(c))+b[33:])
for n in SIZE: creature(n)
for n, (b, s, a) in ITEM.items(): make(n, b, s, a, dict(BOM=2, FLO=2, STA=2).get(n, 1), 'AB', False)
b, sec, a = ITEM['ORB']; make('ORB', 'y', 'r', a, 1, 'B', False)
