"""CYBERTRON: 2099: what spins, burns and lies about; and the name. art.py npy-dir static-dir"""
import sys, glob, importlib.util; I, S = sys.argv[1:3]; sys.argv = ['x', S]; src = open('/home/claude/uz/rg/art.py').read(); exec(src.split('# ---- what flies')[0]); O = f'{S}/textures/glean/cy'; os.makedirs(O, exist_ok=True)
K = .32; out_, grid_ = out, grid
def dots(n): m = max(3, round(n*K)); return m+1 if (m % 2 == 0) == (n % 2 == 1 or n in (18, 22, 34, 46, 50)) else m
def out(w, h): return out_(dots(w), dots(h))
def grid(w, h): x, y = grid_(dots(w), dots(h)); return x/K, y/K
def rot(x, y, t): return x*math.cos(t)+y*math.sin(t), -x*math.sin(t)+y*math.cos(t)
# rings in rings: they turn against each other
for k in range(6):
    a = out(46, 46); x, y = grid(46, 46); r = np.hypot(x, y); th = np.arctan2(y, x); t = k/6*2*math.pi
    for i, (R0, c, c2) in enumerate(((21, 'ff00ff', 'ff00ff'), (15, '00ffff', '00ffff'), (9, 'ffff00', 'ffff00'))): s = 1 if i % 2 else -1; m = np.abs(r-R0-1.3*np.sin(th*3+s*t)) < 1.9; put(a, m, hx(c)); put(a, m & (np.cos(th*3+s*t*2) < -.1), hx(c2))
    put(a, r < 4+1.2*math.sin(t), hx('ffffff')); save(f'CYS{k}', a)
for k in range(4):          # squares in squares
    a = out(50, 50); x, y = grid(50, 50)
    for i, (h, c) in enumerate(((20, 'ff8000'), (14.5, '00ff00'), (9, 'ff00ff'))): u, v = rot(x, y, (k/4*math.pi/2)*(1 if i % 2 == 0 else -1)+i*.3); d = np.maximum(np.abs(u), np.abs(v)); m = np.abs(d-h*.84) < 1.9; put(a, m, hx(c)); 0
    u, v = rot(x, y, k/4*math.pi/2); put(a, np.maximum(np.abs(u), np.abs(v)) < 3.6, np.array((255, 255, 255.))); save(f'CYQ{k}', a)
for k in range(4):          # what the hunters throw
    a = out(18, 18); x, y = grid(18, 18); u, v = rot(x, y, k*math.pi/8); r = np.hypot(x, y); m = ((np.abs(u) < 1.5) | (np.abs(v) < 1.5)) & (r < 8.4); put(a, m, hx(('ffff00', 'ff4000', 'ff00ff', '00ffff')[k])); put(a, r < 3, np.array((255, 255, 255.))); save(f'CYX{k}', a)
for k in range(3):          # and the tanks
    a = out(22, 22); x, y = grid(22, 22); r = np.hypot(x, y); put(a, r < 10, hx(('ff6000', 'ffff00', 'ff00ff')[k])); put(a, r < 7.6, hx('000000')); put(a, r < 5.6, hx(('ffff00', 'ffffff', 'ffff00')[k])); save(f'CYO{k}', a)
for s in range(3):          # mines: three kinds, and they come in the colour of the wall (so they are white)
    for k in range(2):
        a = out(34, 34); x, y = grid(34, 34); g = (.9, 1.05)[k]
        d = [(np.abs(x)+np.abs(y))/15, np.maximum(np.abs(x)*.94+np.abs(y)*.50, np.abs(y)*1.0)/13.5, np.minimum(np.maximum(np.abs(x)/15, np.abs(y)/4.2), np.minimum(np.maximum(np.abs(y)/15, np.abs(x)/4.2), (np.abs(x)+np.abs(y))/11))][s]/g
        put(a, d < 1, np.array((255, 255, 255.))); put(a, d < .70, np.array((0, 0, 0.))); k and put(a, d < .42, np.array((255, 255, 255.))); save(f'CYP{s}{k}', a)
n = 96; x, y = grid(n, n); r = np.hypot(x, y)/(n/2); g = np.clip(1-r, 0, 1)**2.2*255; Image.fromarray(np.dstack([g, g, g]).astype('uint8')).convert('P', palette=Image.Palette.ADAPTIVE, colors=40).save(f'{O}/CYGLOW.png', optimize=True)
a = out(33, 33); x, y = grid(33, 33); r = np.hypot(x, y); put(a, (np.abs(r-11) < 1.3) & (np.abs(np.abs(np.arctan2(y, x))*180/math.pi % 90-45) > 14), np.array((255, 255, 255.))); put(a, ((np.abs(x) < 1) & (np.abs(y) > 5) & (np.abs(y) < 16)) | ((np.abs(y) < 1) & (np.abs(x) > 5) & (np.abs(x) < 16)), np.array((255, 255, 255.))); put(a, r < 1.6, np.array((255, 255, 255.))); save('CYAIM', a)
def dotted(n, rows, c): save(n, np.array([[(*c, 255) if q == '#' else (20, 8, 24, 255) if q == 'o' else (0, 0, 0, 0) for q in r] for r in rows], float))
dotted('CYDEAD', ('..#######..', '.#########.', '.##oo#oo##.', '.##oo#oo##.', '.####o####.', '..#######..', '#..#o#o#..#', '##.......##', '..##...##..', '....###....', '..##...##..', '##.......##', '#.........#'), (255, 255, 255))
N_ = {'0': ('###', '#.#', '#.#', '#.#', '###'), '1': ('.#.', '##.', '.#.', '.#.', '###'), '2': ('###', '..#', '###', '#..', '###'), '3': ('###', '..#', '.##', '..#', '###'), '4': ('#.#', '#.#', '###', '..#', '..#'), '5': ('###', '#..', '###', '..#', '###')}
for k in range(1, 6): dotted(f'CYN{k}', ['.'.join(N_[d][r] for d in f'{k}000') for r in range(5)], (255, 255, 255))
# the name: letters cut out of plate, and one cut goes through all of them. Fill and edge apart, each in a colour of its own
from PIL import ImageDraw
def plate(word, w, h, t, gap, lean=0):
    W_ = len(word)*(w+gap)+8+lean; im = Image.new('L', (W_, h+4)); d = ImageDraw.Draw(im); q = 4
    for n, ch in enumerate(word):
        x = 3+n*(w+gap); R_ = lambda a, b, c, e: d.rectangle((x+a, 2+b, x+c-1, 2+e-1), fill=255); P_ = lambda *p: d.polygon([(x+a, 2+b) for a, b in p], fill=255); m = h//2; k = t//2
        if ch == 'C': R_(0, q, t, h-q); R_(q, 0, w, t); R_(q, h-t, w, h); P_((0, q), (q, 0), (t, t)); P_((0, h-q-1), (q, h-1), (t, h-t))
        if ch == 'Y': P_((0, 0), (t, 0), (w//2+k, m), (w//2-k-1, m+2)); P_((w-1, 0), (w-t-1, 0), (w//2-k-1, m), (w//2+k, m+2)); R_(w//2-k, m, w//2+k+(t % 2), h)
        if ch == 'B': R_(0, 0, t, h); R_(0, 0, w-q, t-1); R_(0, m-k, w-q+1, m+k); R_(0, h-t+1, w-q, h); R_(w-t, q-1, w, m-k); R_(w-t, m+k, w, h-q+1); P_((w-q-1, 0), (w-1, q), (w-t, t)); P_((w-q-1, h-1), (w-1, h-q-1), (w-t, h-t))
        if ch == 'E': R_(0, 0, t, h); R_(0, 0, w, t); R_(0, m-k, w-5, m+k); R_(0, h-t, w, h)
        if ch == 'R': R_(0, 0, t, h); R_(0, 0, w-q, t); R_(w-t, q, w, m); R_(0, m-k, w-q, m+k); P_((w-q-1, 0), (w-1, q), (w-t, t)); P_((w//2-k, m), (w//2+k, m), (w-1, h-1), (w-t-2, h-1))
        if ch == 'T': R_(0, 0, w, t); R_(w//2-k, 0, w//2+k+(t % 2), h)
        if ch in 'O0': R_(0, q, t, h-q); R_(w-t, q, w, h-q); R_(q, 0, w-q, t); R_(q, h-t, w-q, h); P_((0, q), (q, 0), (t, t)); P_((w-1, q), (w-q-1, 0), (w-t, t)); P_((0, h-q-1), (q, h-1), (t, h-t)); P_((w-1, h-q-1), (w-q-1, h-1), (w-t, h-t))
        if ch == 'N': R_(0, 0, t, h); R_(w-t, 0, w, h); P_((0, 0), (t, 0), (w-1, h-1), (w-t-1, h-1))
        if ch == '2': R_(0, 0, w-q, t); R_(w-t, q, w, m); R_(q, m-k, w-q+1, m+k); R_(0, m, t, h); R_(0, h-t, w, h); P_((w-q-1, 0), (w-1, q), (w-t, t))
        if ch == '9': R_(0, q, t, m); R_(q, 0, w-q, t); R_(w-t, q, w, h-q); R_(q, m-k, w, m+k); R_(0, h-t, w-q, h); P_((0, q), (q, 0), (t, t)); P_((w-1, q), (w-q-1, 0), (w-t, t)); P_((w-1, h-q-1), (w-q-1, h-1), (w-t, h-t))
    f = np.asarray(im) > 0; f = f.copy(); f[2+h*5//8:2+h*5//8+2] = False
    if lean: f = np.array([np.roll(r, int(lean*(1-y/len(f)))) for y, r in enumerate(f)])
    e = np.zeros_like(f)
    for a in (-1, 0, 1):
        for b in (-1, 0, 1): e |= np.roll(np.roll(f, a, 0), b, 1)
    return f, e & ~f
def white(n, m): a = np.zeros((*m.shape, 4)); a[m] = 255; save(n, a)
f, e = plate('CYBERTRON', 24, 28, 7, 3); white('CYNAMEF', f); white('CYNAMEE', e)
f, e = plate('2099', 17, 20, 5, 3, 6); a = np.zeros((*f.shape, 4)); put(a, e, hx('ff0000')); y = np.mgrid[0:f.shape[0], 0:f.shape[1]][0]; put(a, f, hx('ffff00')); put(a, f & (y > 14), hx('ff9000')); save('CYYEAR', a)
# him, dot by dot, as Doom has him: a tan helmet with a grey glass, green over chest and shoulders, darker green below, high tan boots, bare arms
INK = {k: hx(c) for k, c in dict(h='e8b060', H='b07030', v='707088', w='ffffff', c='484858', q='00ff00', g='008c00', A='ff8c40', b='c89848', B='ff6000', T='ff9838', R='ff0000', r='a00000', Y='ffff00', C='00ffff', M='ff00ff', m='a000c0', U='0050ff', u='0000c0', W='ffffff', O='ff8000', o='c04000', P='ff0078', p='a00048', N='00ff00', n='009000', X='000000').items()}
def dot(n, rows):
    a = np.zeros((len(rows), len(rows[0]), 4))
    for y, r in enumerate(rows):
        for x, q in enumerate(r):
            if q != '.': a[y, x] = (*INK[q], 255)
    save(n, a)
HS = ('...hhh...', '..hhhhh..', '.hhvwvhh.', '.hhvvvhh.', '..hHHHh..', '.qqcccqq.', 'qqqqqqqqq', 'qqqqqqqqq', 'A.qqqqq.A', 'A.qqqqq.A', 'h.HHHHH.h')
HN = ('...hhh...', '..hhhhh..', '.hhhhhhh.', '.hhhhhhh.', '..HHHHH..', '.qqcccqq.', 'qqqqqqqqq', 'qqqqqqqqq', 'A.qqqqq.A', 'A.qqqqq.A', 'h.HHHHH.h')
HE = ('...hhh...', '..hhhhh..', '..hhhvwv.', '..hhhvvv.', '..HhHHH..', '...ccq...', '..qqqqq..', '..qqqqqq.', '..qAAqq..', '..qqAAAh.', '..HHHHH..')
LS = (('..gg.gg..', '..gg.gg..', '..bb.bb..', '.bbb.bbb.'), ('..gg.gg..', '..bb.gg..', '.bbb.bb..', '.....bbb.'), ('..gg.gg..', '..gg.bb..', '..bb.bbb.', '.bbb.....'))
LE = (('..gggg...', '...ggg...', '...bbb...', '...bbbb..'), ('..ggggg..', '.ggg.gg..', '.bb...bb.', 'bbb...bbb'), ('..gggg...', '..gg.gg..', '.bb..bb..', '.....bbb.'))
for w_, top, legs in (('S', HS, LS), ('N', HN, LS), ('E', HE, LE)):
    for k in range(3): dot(f'CYR{w_}{k}', top+legs[k])
dot('CYRH', HS[:7])
# and the others. S: from the front, N: what changes when he turns his back, E: from the side; then the legs, standing and two steps
def man(n, S, E, LS, LE, back={}):
    for k in range(4):
        f = (1, 0, 2, 0)[k]
        for w_, top, legs in (('S', S, LS), ('N', [''.join(back.get(q, q) for q in r) for r in S], LS), ('E', E, LE)):
            rows = list(top)+list(legs[f]); w = max(map(len, rows)); dot(f'CY{n}{w_}{k}', [r.ljust(w, '.') for r in rows])
man('G', ('.....Y.....', '...RRRRR...', '...RYYYR...', '...RRRRR...', 'C....W....C', 'C.RRRRRRR.C', 'CCRRYYYRRCC', '..RRYYYRR..', '..RRRRRRR..'), ('....Y....', '..RRRR...', '..RRYYY..', '..RRRR...', '...WW...C', '..RRRR.CC', '..RRRRCC.', '..RRRR...', '..RRRR...'),
    (('...W...W...', '...W...W...', '..RR...RR..'), ('...W...W...', '..RR...W...', '.......RR..'), ('...W...W...', '...W...RR..', '..RR.......')), (('...WW....', '...WW....', '...RRR...'), ('..W..W...', '.W....W..', 'RR....RR.'), ('...WW....', '..RRW....', '....RR...')), dict(Y='R'))
man('H', ('.....YYYYY.....', '.....NRNRN.....', '.NNNNNNNNNNNNN.', 'NNNNNNNNNNNNNNN', 'NNN.NNNNNNN.NNN', 'NN..NNYYYNN..NN', 'NN..NNYYYNN..NN', 'NN..NNNNNNN..NN', 'UUU.NNNNNNN.UUU', 'UUU.NNNNNNN.UUU', '.....NNNNN.....'), ('...YYYY....', '...NNRR....', '.NNNNNNN...', 'NNNNNNNNN..', 'NNNNNNNNN..', 'NNNNNNNNY..', 'NNNNNNNNY..', 'NNNNNNNUUU.', 'NNNNNNNUUU.', 'NNNNNNNUUU.', '.NNNNNN....'),
    (('.....NN.NN.....', '.....NN.NN.....', '....UUU.UUU....'), ('.....NN.NN.....', '....UUU.NN.....', '........UUU....'), ('.....NN.NN.....', '.....NN.UUU....', '....UUU........')), (('..NNNN.....', '..NNNN.....', '..UUUUU....'), ('..NN.NN....', '.NN...NN...', '.UU...UUU..'), ('..NNNN.....', '..UUNN.....', '....UUU....')), dict(Y='N', R='N'))
BR = ('...MMMMMMM...', '..MMmMMMmMM..', '.MmMMMmMMMmM.', '.MMMmMMMmMMM.', '.MmMMMmMMMmM.', '..MMMMMMMMM..', '...CCCCCCC...')
man('B', BR+('....UYUYU....', '....UUUUU....', '..CC.UUU.CC..', '.C...UUU...C.', '.....UUU.....'), BR+('....UUUYY....', '....UUUUU....', '.....UUUCCC..', '.....UUU.....', '.....UUU.....'), (('....C...C....', '....C...C....', '...CC...CC...'), ('....C...C....', '...CC...C....', '........CC...'), ('....C...C....', '....C...CC...', '...CC........')), (('.....C.C.....', '.....C.C.....', '.....CCCC....'), ('....C...C....', '...C.....C...', '...CC....CC..'), ('.....CC......', '....CCC......', '......CC.....')), dict(Y='U'))
man('M', ('..RRR..', '.RTTTR.', '.RTTTR.', '.RTTTR.', '..MMM..', '.MMMMM.', 'T.MMM.T', 'T.MMM.T', '.MMMMM.', '.MMMMM.'), ('..RRR..', '.RRTT..', '.RRTT..', '.RRTT..', '..MM...', '..MMM..', '..MTT..', '..MMM..', '.MMMM..', '.MMMMM.'), (('..T.T..', '.WW.WW.'), ('..T.T..', '....WW.'), ('..T.T..', '.WW....')), (('..T.T..', '..WW.W.'), ('.T...T.', '.W...W.'), ('...T...', '...WW..')), {})
man('D', ('..YYY..', '.YTTTY.', '..TTT..', '..TTT..', '.UWRWU.', 'UUURUUU', 'U.URU.U', 'T.UUU.T', '..UUU..'), ('..YYY..', '.YYTT..', '..TTT..', '..TTT..', '..UUW..', '..UUU..', '..UUU..', '..UTT..', '..UUU..'), (('..U.U..', '..U.U..', '.OO.OO.'), ('..U.U..', '.OO.U..', '....OO.'), ('..U.U..', '..U.OO.', '.OO....')), (('..UU...', '..UU...', '..OOO..'), ('..U.U..', '.U...U.', '.OO..OO'), ('..UU...', '..UU...', '...OO..')), dict(W='U', R='U'))
man('K', ('..RRR..', '.RRRRR.', '..TTT..', '..TTT..', '.YYYYY.', 'T.YYY.T', '..YYY..'), ('..RRR..', '..RRRRR', '..TTT..', '..TTT..', '..YYY..', '..YTT..', '..YYY..'), (('..U.U..', '..U.U..', '.WW.WW.'), ('..U.U..', '.WW.U..', '....WW.'), ('..U.U..', '..U.WW.', '.WW....')), (('..UU...', '..UU...', '..WWW..'), ('..U.U..', '.U...U.', '.WW..WW'), ('..UU...', '..UU...', '...WW..')), {})
man('T', ('.....C.....', '....UUU....', '...UUUUU...', '...UYYYU...', 'MM.UUUUU.MM', 'MMUUUCUUUMM', 'MMUUUCUUUMM', 'MMUUUCUUUMM'), ('....C........', '...UUUU......', '..UUUUUU.....', '..UUUUYYCCCC.', '..UUUUUU.....', '.UUUUUUUUU...', 'UUUUUUUUUUU..', 'MMMMMMMMMMM..'), (('MM.......MM', 'XM.......XM'), ('XM.......XM', 'MM.......MM'), ('MM.......MM', 'XM.......XM')), (('MXMXMXMXMXM..', '.MMMMMMMMM...'), ('XMXMXMXMXMX..', '.MMMMMMMMM...'), ('MXMXMXMXMXM..', '.MMMMMMMMM...')), dict(Y='U'))
for w_ in 'SNE':
    for k in range(4): dot(f'CYE{w_}{k}', (('C.........C', 'CC...C...CC', '.CCCCCCCCC.', '..CCRRRCC..', '..CCRYRCC..', '...CRRRC...', '....CCC....', '.....C.....') if k % 2 else ('.....C.....', '....CCC....', 'CCCCCCCCCCC', '..CCRRRCC..', '..CCRYRCC..', '...CRRRC...', '....CCC....', '.....C.....')))
# what has come over from Doom, drawn the way this machine would have to
man('I', ('O.........O', 'OO.OOOOO.OO', '..OYYOYYO..', '..OOOOOOO..', '..OWOWOWO..', 'O..OOOOO..O', 'OOOOOOOOOOO', 'OO.OoooO.OO', 'Y..OoooO..Y', '...OOOOO...'), ('..O......', '..OOOOO..', '...OOYY..', '..OOOOOO.', '..OOOWWO.', '..OOOO...', '.OOOOOO.Y', '.OOOOOOOO', '..OOOO...', '..OOOO...'), (('...O...O...', '..OO...OO..', '..YY...YY..'), ('...O...O...', '..YY...OO..', '.......YY..'), ('...O...O...', '..OO...YY..', '..YY.......')), (('..OOO....', '...OO....', '...YYY...'), ('..O..O...', '.O....O..', 'YY....YY.'), ('..OOO....', '..YYO....', '....YY...')), dict(Y='O', W='O'))
man('Z', ('W.........W', '.PPPPPPPPP.', 'PPYYPPPYYPP', 'PPPPPPPPPPP', 'PWXWXWXWXWP', 'PXXXXXXXXXP', 'PXWXWXWXWXP', 'PPPPPPPPPPP', '.PPPPPPPPP.'), ('........W....', '..PPPPPPPPP..', '.PPPPPPPPYYP.', 'PPPPPPPPPPPPP', 'PPPPPPPPWXWXW', 'PPPPPPPPXXXX.', 'PPPPPPPPWXWXW', 'PPPPPPPPPPPP.', '.PPPPPPPPP...'), (('..PP...PP..', '..WW...WW..'), ('..WW...PP..', '.......WW..'), ('..PP...WW..', '..WW.......')), (('.PP....PP....', '.WWW...WWW...'), ('PP......PP...', 'WWW.....WWW..'), ('..PP..PP.....', '..WWW.WWW....')), dict(Y='P', W='P', X='P'))
for k, fl in enumerate((('....Y...R..', '..R.YO.YR..', '.ROYOOYOO..'), ('..R...Y....', '..RY.OY.R..', '..OOYOOYOR.'))): dot(f'CYF{k}', fl+('.OWWWWWWWO.', 'OWWWWWWWWWO', 'OWRRWWWRRWO', 'OWRRWWWRRWO', '.WWWWXWWWW.', '..WWWWWWW..', '..WXWXWXW..', '...WWWWW...'))
print(sum(os.path.getsize(f'{O}/{f}') for f in os.listdir(O)), len(os.listdir(O)))
