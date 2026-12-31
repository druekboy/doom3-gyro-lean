"""Doom Zoom: what they look like from behind. Nobody has ever had to see that before: until now they always looked at you. backs.py staticdir"""
import sys, re, os, numpy as np; from PIL import Image
S = sys.argv[1]; G = f'{S}/graphics/glean'; B4 = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]])/16-.47
def cells(k, f): a = Image.open(f'{G}/GH{k}{f}.png').convert('RGBA'); return np.asarray(a.resize((a.width//4, a.height//4), 0)).copy()
OR, GN, SK, CT, NV, PK, BN, RD, BR = [np.array(c, float) for c in (((250, 170, 90), (222, 122, 44), (170, 84, 28), (110, 44, 20)), ((150, 240, 130), (64, 196, 70), (40, 140, 52), (24, 88, 44)), ((255, 226, 184), (250, 204, 152), (216, 160, 124), (150, 100, 100)), ((208, 202, 104), (176, 170, 76), (130, 124, 58), (82, 74, 46)),
    ((104, 104, 124), (64, 64, 88), (44, 42, 70), (28, 24, 50)), ((255, 160, 194), (255, 100, 158), (214, 56, 122), (140, 26, 84)), ((250, 246, 232), (226, 218, 214), (180, 168, 196), (110, 98, 150)), ((255, 120, 104), (246, 58, 58), (196, 26, 44), (112, 12, 40)), ((240, 160, 100), (222, 128, 74), (172, 84, 52), (104, 48, 44)))]
def fill(a, x0, y0, x1, y1, pal, lo=0., hi=1.):          # lit from the upper left, like all of them
    on = a[..., 3] > 0; H, W = on.shape; inner = on.copy()
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)): inner &= np.roll(on, (dy, dx), (0, 1))
    for y in range(y0, min(y1+1, H)):
        xs = np.nonzero(on[y])[0]
        if not len(xs): continue
        for x in range(x0, min(x1+1, W)):
            if inner[y, x]: t = lo+(hi-lo)*((x-max(x0, xs[0]))/max(1, min(x1, xs[-1])-max(x0, xs[0]))*.75+(y-y0)/max(1, y1-y0)*.35); a[y, x, :3] = pal[int(np.clip(t*3.2+B4[y % 4, x % 4]*.8, 0, 3))]
def dots(a, P, c):
    for x, y in P:
        if a[y, x, 3] > 0: a[y, x, :3] = c
def IMP(a): fill(a, 11, 5, 31, 16, OR); fill(a, 12, 17, 29, 27, OR, .1); dots(a, [(21, y) for y in range(9, 28)], OR[3]); dots(a, [(20, y) for y in range(10, 27, 3)]+[(22, y) for y in range(10, 27, 3)], (244, 238, 220)); dots(a, [(x, 13) for x in (14, 15, 27, 28)], OR[3])
def GRU(a): fill(a, 10, 8, 29, 13, GN, .2); fill(a, 12, 14, 27, 15, SK, .3); fill(a, 7, 16, 32, 26, CT); dots(a, [(x, 13) for x in range(11, 29)], GN[3]); dots(a, [(20, y) for y in range(18, 26)], CT[3]); dots(a, [(x, 26) for x in range(9, 31)], (84, 54, 34))
def SHO(a): fill(a, 10, 5, 29, 15, SK); fill(a, 6, 16, 33, 26, NV); dots(a, [(x, 14) for x in range(12, 28)], SK[3]); dots(a, [(20, y) for y in range(18, 26)], NV[3]); dots(a, [(x, 26) for x in range(8, 31)], (96, 58, 32)); fill(a, 3, 21, 6, 24, SK, .4)
def PIG(a): fill(a, 4, 5, 32, 27, PK); dots(a, [(18, y) for y in range(5, 24)], PK[3]); dots(a, [(x, y) for y in range(6, 23, 4) for x in (17, 19)], BN[0]); dots(a, [(19, 21), (20, 20), (21, 20), (22, 21), (21, 22), (20, 22)], PK[0]); dots(a, [(x, 24) for x in range(8, 30)], PK[2])
def SOU(a): fill(a, 7, 11, 25, 27, BN); dots(a, [(16, y) for y in range(13, 24)], BN[3]); dots(a, [(x, 18+abs(x-16)//3) for x in range(10, 23)], BN[2])
def EYE(a): fill(a, 4, 6, 33, 33, RD); dots(a, [(19, y) for y in range(8, 31)], RD[3]); dots(a, [(x, y) for y in range(9, 30, 5) for x in (18, 20)], BN[0]); dots(a, [(x, 15+abs(x-19)//4) for x in range(8, 31)], RD[2]); dots(a, [(x, 24-abs(x-19)//5) for x in range(8, 31)], RD[2])
def BIG(a): fill(a, 23, 9, 43, 24, BR); fill(a, 17, 25, 50, 37, BR, .1); fill(a, 21, 38, 43, 46, BR, .3); dots(a, [(33, y) for y in range(12, 47)], BR[3]); dots(a, [(x, y) for y in range(26, 46, 4) for x in (31, 32, 34, 35)], BR[0]); dots(a, [(x, 27+abs(x-33)//4) for x in range(20, 47)], BR[3])
f = f'{S}/textures.glean.critters.txt'; t = open(f).read(); t = re.sub(r'\n// from behind \(backs\.py\).*', '', t, flags=re.S); more = '\n// from behind (backs.py)\n'
for n, fn in dict(IMP=IMP, GRU=GRU, SHO=SHO, PIG=PIG, SOU=SOU, EYE=EYE, BIG=BIG).items():
    for a, b in ('AD', 'BE'):
        c = cells(n, a); fn(c); im = Image.fromarray(c); im.resize((im.width*4, im.height*4), 0).quantize(32, method=Image.FASTOCTREE).save(f'{G}/GH{n}{b}.png', optimize=True); m = re.search(rf'Graphic "GC{n}{a}".*?\n}}\n', t, re.S); more += m[0].replace(f'GC{n}{a}', f'GC{n}{b}').replace(f'GH{n}{a}', f'GH{n}{b}')
open(f, 'w').write(t.rstrip('\n')+'\n'+more)
