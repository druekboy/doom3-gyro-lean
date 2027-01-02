"""CONFRONT: its music. One file, eight voices, as it was done then; every piece begins at another place in it (that is what it prints). music.py static-dir [wav-dir]"""
import sys, struct, os, numpy as np
S = sys.argv[1]; rng = np.random.default_rng(1987); SR = 8287.14
# ---- what plays. A sample at C-2 runs at 8287 a second
def wave(n, h): p = np.arange(n)/n*2*np.pi; return sum(a*np.sin(p*k+f) for k, a, f in h)
saw = lambda n, top=99, roll=1.: wave(n, [(k, 1/k**roll, 0) for k in range(1, min(top, n//2))])
def sq(n, w=.5, top=99): return wave(n, [(k, 2/(k*np.pi)*np.sin(np.pi*k*w), np.pi/2-np.pi*k*w) for k in range(1, min(top, n//2))])
q8 = lambda x, v=.95: np.clip(np.round(x/np.abs(x).max()*127*v), -127, 127).astype(np.int8)
def env(n, a, d, sus=0.): t = np.arange(n); return np.minimum(1, t/max(1, a))*(sus+(1-sus)*np.exp(-t/d))
def kick(): n = 2600; t = np.arange(n)/16574; x = np.sin(2*np.pi*np.cumsum(52+230*np.exp(-t/.016))/16574)*env(n, 8, 900)+.4*rng.normal(size=n)*env(n, 1, 40); return q8(x), 0, 0
def snare(): n = 3000; t = np.arange(n)/16574; x = .9*np.sin(2*np.pi*np.cumsum(185+120*np.exp(-t/.012))/16574)*env(n, 2, 420)+.95*np.diff(rng.normal(size=n+1))*env(n, 1, 720); return q8(x), 0, 0
def hat(d, n): x = np.diff(np.diff(rng.normal(size=n+2)))*env(n, 1, d); return q8(x), 0, 0
def tom(): n = 3200; t = np.arange(n)/8287; x = np.sin(2*np.pi*np.cumsum(66+90*np.exp(-t/.03))/8287)*env(n, 4, 900)+.2*rng.normal(size=n)*env(n, 1, 60); return q8(x), 0, 0
def grown(cyc, n, bright, d, sus, shape):          # bright at first, and then it closes: a cycle after the other
    out = []; 
    for i in range(n): b = sus+(1-sus)*np.exp(-i/d); out.append(shape(b)*(.35+.65*b if sus else b))
    return np.concatenate(out)
def bass(): c = 128; f = lambda b: saw(c, int(3+34*b))+.7*sq(c, .5, int(3+20*b))+.55*np.sin(np.arange(c)/c*2*np.pi+2.6*b*np.sin(np.arange(c)/c*4*np.pi)); x = grown(c, 26, 1, 7, .22, f); return q8(x), len(x)-c, c
def lead(): c = 16; u = np.concatenate([saw(c, 8)*.8+sq(c, .30, 8)*(.9) for _ in range(40)]); n = len(u); x = u*(.55+.45*np.minimum(1, np.arange(n)/70)); x += .25*rng.normal(size=n)*env(n, 1, 30); return q8(x), n-c, c
def arp(): c = 32; x = np.concatenate([sq(c, .25, int(4+12*np.exp(-i/14)))*np.exp(-i/30) for i in range(96)]); return q8(x), 0, 0
def brass(): c = 64; L = 64*18; t = np.arange(L); a = np.tile(saw(c, 20, 1.1), L//c); b = np.interp((t*1.5) % c, np.arange(c+1), np.r_[saw(c, 20, 1.1), saw(c, 20, 1.1)[0]]); d = np.interp((t*2) % c, np.arange(c+1), np.r_[saw(c, 14, 1.1), saw(c, 14, 1.1)[0]]); x = (a+b*.8+d*.6)*(.5+.5*np.minimum(1, t/110)); return q8(x), L-c*4, c*4
def pad(): L = 2048; t = np.arange(L)/L*2*np.pi; x = sum(a/k**1.25*np.sin(t*m*k+p) for m, a, p in ((64, 1, 0), (65, .8, 1), (63, .8, 2), (128, .4, .5)) for k in range(1, 7)); return q8(x), 0, L
def bell(): n = 5200; t = np.arange(n)/SR; f = 8287.14/32; x = sum(a*np.sin(2*np.pi*f*r*t)*np.exp(-t/d) for r, a, d in ((1, 1, .30), (2.0, .5, .2), (3.01, .35, .10), (5.4, .2, .05))); return q8(x), 0, 0
def hit(): n = 5200; t = np.arange(n); x = sum(np.interp((t*r) % 128, np.arange(129), np.r_[saw(128, 24), 0]) for r in (1, 1.498, 2, 2.997, 4))*env(n, 20, 1500)+.7*rng.normal(size=n)*env(n, 1, 200); return q8(x), 0, 0
INS = [('kick', kick(), 64), ('snare', snare(), 54), ('hat', hat(150, 700), 22), ('open', hat(900, 3600), 24), ('tom', tom(), 56), ('bass', bass(), 50), ('lead', lead(), 40), ('arp', arp(), 27), ('brass', brass(), 30), ('pad', pad(), 20), ('bell', bell(), 34), ('hit', hit(), 50)]
K, SN, H, OP, TM, BS, LD, AR, BR, PD, BL, HT = range(1, 13)
BASE = {BS: 2, LD: 5, AR: 4, BR: 3, PD: 4, BL: 4, HT: 2}          # which octave is its C-2
NM = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)
def num(s): k = NM[s[0]]; i = 1; 
def num(s):
    k = NM[s[0]]; i = 1
    while s[i] in '#b': k += 1 if s[i] == '#' else -1; i += 1
    return k+12*int(s[i:])          # C4 = 48
PER = [856, 808, 762, 720, 678, 640, 604, 570, 538, 508, 480, 453]
def period(n, ins):          # n: 48 is C4
    o = n-12*BASE[ins]+12; assert 0 <= o < 48, (n, ins); return max(1, int(round(PER[o % 12]/2**(o//12))))
class Pat:
    def __init__(s): s.r = [[(0, 0, 0, 0)]*8 for _ in range(64)]
    def put(s, row, ch, n, ins, vol=None, fx=None):
        if not 0 <= row < 64: return
        p = (428 if ins not in (K, SN, H, OP) else 214) if ins <= TM and not isinstance(n, str) and n is None else period(num(n) if isinstance(n, str) else n, ins) if ins > TM else n
        s.r[row][ch] = (p, ins, *(fx if fx else (0xC, vol) if vol is not None else (0, 0)))
    def drum(s, row, ch, ins, vol=None, p=None): s.put(row, ch, p, ins, vol) if p is None else s.r.__setitem__(row, s.r[row][:ch]+[(p, ins, 0xC, vol if vol is not None else INS[ins-1][2])]+s.r[row][ch+1:])
    def fx(s, row, ch, e, v): p, i, _, _ = s.r[row][ch]; s.r[row][ch] = (p, i, e, v)
def tune(p, ch, text, ins=LD, at=0, vol=40, echo=None, vib=True, cut=True):          # "A4:4 D5:2 -:2"
    row = at
    for w in text.split():
        n, l = w.split(':'); l = int(l)
        if n == '-': cut and p.put(row, ch, None, 0) ; 0 <= row < 64 and p.r[row].__setitem__(ch, (0, 0, 0xC, 0))
        elif 0 <= row < 64:
            p.put(row, ch, n, ins, vol)
            if vib and l >= 6: [p.fx(q, ch, 4, 0x53) for q in range(row+3, min(64, row+l)) if p.r[q][ch] == (0, 0, 0, 0)]
            if echo is not None and row+3 < 64: p.put(row+3, echo, n, ins, vol*4//10)
        row += l
def beat(p, bars, kind):
    for b in bars:
        r = b*16
        if kind == 'drive':
            for q in (0, 6, 8, 10): p.drum(r+q, 0, K)
            for q in (4, 12): p.drum(r+q, 0, SN)
            for q in range(0, 16, 2): p.drum(r+q, 1, OP if q == 14 else H, 24 if q % 4 == 0 else 15)
        if kind == 'four':
            for q in (0, 4, 8, 12): p.drum(r+q, 0, K)
            for q in (4, 12): p.drum(r+q, 7, SN, 46)
            for q in range(16): p.drum(r+q, 1, OP if q % 4 == 2 else H, (20, 9, 24, 9)[q % 4])
        if kind == 'march':
            for q in (0, 3, 8, 11): p.drum(r+q, 0, K)
            for q in (4, 12, 15): p.drum(r+q, 0, SN, 54 if q != 15 else 28)
            for q in range(0, 16, 2): p.drum(r+q, 1, H, 22 if q % 4 == 0 else 13)
        if kind == 'heavy':
            for q in (0, 2, 10): p.drum(r+q, 0, K)
            p.drum(r+8, 0, SN, 60); p.drum(r+14, 0, TM, 50, 428); p.drum(r+15, 0, TM, 54, 538)
            for q in range(0, 16, 4): p.drum(r+q, 1, OP if q == 0 else H, 24)
        if kind == 'fast':
            for q in range(0, 16, 2): p.drum(r+q, 0, K if q % 4 == 0 else SN, 62 if q % 4 == 0 else 48)
            for q in range(1, 16, 2): p.drum(r+q, 1, H, 18)
        if kind == 'fill':
            for q, i, v, n in ((0, K, 64, 214), (2, SN, 50, 214), (4, SN, 56, 214), (6, SN, 40, 214), (8, SN, 60, 214), (9, SN, 44, 214), (10, TM, 60, 320), (11, TM, 60, 360), (12, TM, 62, 428), (13, TM, 62, 480), (14, TM, 64, 570), (15, TM, 64, 640)): p.drum(r+q, 0, i, v, n)
            p.drum(r, 1, OP, 30)
def low(p, bar, root, kind='gallop', ch=2, v=50):
    n = num(root); R = {'gallop': [(0, 0), (2, 0), (3, 0), (4, 0), (6, 12), (8, 0), (10, 0), (11, 0), (12, 0), (14, 7)], 'eights': [(q, 12 if q in (6, 14) else 0) for q in range(0, 16, 2)], 'sixteen': [(q, (0, 0, 12, 0)[q % 4]) for q in range(16)], 'sync': [(0, 0), (3, 0), (6, 12), (8, 0), (11, 0), (12, 10), (14, 12)], 'slow': [(0, 0), (6, 0), (8, 0), (14, 0)], 'hold': [(0, 0)]}[kind]
    for q, d in R: p.put(bar*16+q, ch, n+d, BS, v if q % 4 == 0 else v*5//6)
def chords(p, bar, notes, ch=5, kind='run', ins=AR, v=27):
    ns = [num(n) for n in notes.split()]; 
    for q in range(0, 16, 1 if kind == 'run' else 2): k = (q if kind != 'up' else q//2) % (2*len(ns)-2 if len(ns) > 2 else len(ns)); k = k if k < len(ns) else 2*len(ns)-2-k; p.put(bar*16+q, ch, ns[k]+(12 if kind == 'up' and q >= 8 else 0), ins, v if q % 4 == 0 else v*2//3)
def stab(p, bar, root, rows=(0, 6, 12), ch=6, v=30, l=2):
    for q in rows: p.put(bar*16+q, ch, root, BR, v); (bar*16+q+l < 64) and p.r[bar*16+q+l].__setitem__(ch, (0, 0, 0xC, 0))
def hold(p, bar, root, ch=6, v=18): p.put(bar*16, ch, root, PD, v)
PATS = []; ORDER = []; START = {}
def song(name, pats, play, bpm, loop=0, speed=6):
    b = len(PATS); PATS.extend(pats); START[name] = len(ORDER); first = len(ORDER); ORDER.extend(b+i for i in play); return first, b, bpm, speed, loop, len(play)
SONGS = []
def done(name, pats, play, bpm, loop=0):          # loop: to which place in play it goes back. None: it stops
    f = song(name, pats, play, bpm, loop); SONGS.append((name, f))
P = Pat
# ======== the jungle: D, and off you go
def z1():
    i = P(); beat(i, (0, 1, 2), 'drive'); beat(i, (3,), 'fill'); [low(i, b, r) for b, r in enumerate(('D2', 'D2', 'C2', 'G1'))]; [stab(i, b, r, (0, 3, 6, 10), v=32) for b, r in enumerate(('D3', 'D3', 'C3', 'G2'))]; i.drum(0, 7, OP, 40); tune(i, 3, 'D5:2 -:1 D5:2 -:1 D5:2 E5:2 F#5:4 -:2 D5:2 -:1 D5:2 -:1 D5:2 F#5:2 A5:4 -:2 C5:2 -:1 C5:2 -:1 C5:2 E5:2 G5:4 -:2 B4:2 C5:2 C#5:2 D5:2 E5:2 F#5:2 G5:2 A5:2', vol=34)
    a = P(); beat(a, (0, 1, 2, 3), 'drive'); [low(a, b, r) for b, r in enumerate(('D2', 'D2', 'C2', 'G1'))]; [chords(a, b, n) for b, n in enumerate(('D4 F#4 A4 D5', 'D4 F#4 A4 D5', 'C4 E4 G4 C5', 'D4 G4 B4 D5'))]; tune(a, 3, 'A4:4 D5:4 F#5:6 E5:2 D5:6 E5:2 F#5:4 A5:4 G5:6 E5:2 C5:8 B4:4 D5:4 G5:4 F#5:2 E5:2', echo=4)
    c = P(); beat(c, (0, 1, 2), 'drive'); beat(c, (3,), 'fill'); [low(c, b, r) for b, r in enumerate(('D2', 'B1', 'Bb1', 'C2'))]; [chords(c, b, n) for b, n in enumerate(('D4 F#4 A4 D5', 'D4 F#4 B4 D5', 'D4 F4 Bb4 D5', 'C4 E4 G4 C5'))]; tune(c, 3, 'A5:6 B5:2 A5:4 F#5:4 D5:6 E5:2 F#5:8 F5:4 D5:4 Bb4:4 D5:4 E5:4 G5:4 C6:4 E5:4', echo=4)
    d = P(); beat(d, (0, 1, 2, 3), 'drive'); [low(d, b, r, 'sixteen') for b, r in enumerate(('Bb1', 'C2', 'D2', 'D2'))]; [stab(d, b, r, (0, 3, 6, 8, 11, 14), v=27) for b, r in enumerate(('Bb2', 'C3', 'D3', 'D3'))]; tune(d, 3, 'D5:3 -:1 D5:2 F5:2 Bb5:6 A5:2 G5:3 -:1 G5:2 E5:2 C6:6 Bb5:2 A5:4 F#5:2 A5:2 D6:8 D6:2 C6:2 B5:2 A5:2 G5:2 F#5:2 E5:2 C#5:2', echo=4)
    e = P(); beat(e, (0, 1), 'march'); beat(e, (2,), 'drive'); beat(e, (3,), 'fill'); [low(e, b, r, 'eights') for b, r in enumerate(('G1', 'A1', 'B1', 'A1'))]; [chords(e, b, n, kind='up') for b, n in enumerate(('G3 B3 D4 G4', 'A3 C#4 E4 A4', 'B3 D4 F#4 B4', 'A3 C#4 E4 A4'))]; [hold(e, b, n) for b, n in enumerate(('B4', 'C#5', 'D5', 'E5'))]; tune(e, 3, 'B4:8 D5:8 C#5:8 E5:8 D5:4 F#5:4 B5:8 A5:4 G5:4 E5:4 C#5:4', echo=4, vol=36)
    return [i, a, c, d, e]
done('rgzone1', z1(), [0, 1, 2, 1, 3, 4, 1, 2, 3, 3], 150, 1)
# ======== the base: machines, and they are awake
def z2():
    a = P(); beat(a, (0, 1, 2, 3), 'four'); [low(a, b, r, 'sync') for b, r in enumerate(('D2', 'D2', 'Eb2', 'D2'))]; [chords(a, b, n, v=20) for b, n in enumerate(('D4 A4 D5', 'D4 A4 D5', 'Eb4 Bb4 Eb5', 'D4 A4 C5'))]
    b_ = P(); beat(b_, (0, 1, 2, 3), 'four'); [low(b_, b, r, 'sync') for b, r in enumerate(('D2', 'F2', 'G2', 'Eb2'))]; [stab(b_, b, r, (0, 3), v=30) for b, r in enumerate(('D3', 'F3', 'G3', 'Eb3'))]; tune(b_, 3, 'D5:2 -:2 D5:2 F5:4 D5:2 C5:4 A4:6 C5:2 A4:8 Bb4:2 -:2 Bb4:2 D5:4 G5:6 F5:4 Eb5:4 Bb4:4 G4:4', echo=4, vol=34)
    c = P(); beat(c, (0, 1, 2), 'four'); beat(c, (3,), 'fill'); [low(c, b, r, 'sixteen') for b, r in enumerate(('D2', 'D2', 'Bb1', 'A1'))]; [chords(c, b, n, v=22) for b, n in enumerate(('D4 F4 A4 D5', 'D4 F4 B4 D5', 'D4 F4 Bb4 D5', 'C#4 E4 A4 C#5'))]; tune(c, 3, 'D5:12 E5:4 F5:12 G5:4 F5:8 D5:8 E5:6 C#5:2 A4:8', echo=4, vol=36); [hold(c, b, n, v=16) for b, n in enumerate(('A4', 'B4', 'Bb4', 'A4'))]
    return [a, b_, c]
done('rgzone2', z2(), [0, 1, 1, 2, 0, 1, 2], 140)
# ======== the waterfall: up, up
def z3():
    a = P(); beat(a, (0, 1, 2, 3), 'drive'); [low(a, b, r, 'eights') for b, r in enumerate(('G1', 'A1', 'B1', 'A1'))]; [chords(a, b, n) for b, n in enumerate(('G4 B4 D5 G5', 'A4 C#5 E5 A5', 'B4 D5 F#5 B5', 'A4 C#5 E5 A5'))]; tune(a, 3, 'D5:3 G5:3 B5:6 A5:4 E5:3 A5:3 C#6:6 B5:4 F#5:3 B5:3 D6:6 C#6:4 A5:4 C#6:4 E6:8', echo=4, vol=36)
    b_ = P(); beat(b_, (0, 1, 2), 'drive'); beat(b_, (3,), 'fill'); [low(b_, b, r, 'eights') for b, r in enumerate(('G1', 'A1', 'D2', 'D2'))]; [chords(b_, b, n) for b, n in enumerate(('G4 B4 D5 G5', 'A4 C#5 E5 A5', 'D4 F#4 A4 D5', 'D4 F#4 A4 D5'))]; tune(b_, 3, 'B5:4 A5:2 G5:2 D5:8 C#6:4 B5:2 A5:2 E5:8 F#5:4 A5:4 D6:4 F#6:4 E6:4 D6:4 A5:8', echo=4, vol=36)
    c = P(); beat(c, (0, 1, 2, 3), 'march'); [low(c, b, r, 'gallop') for b, r in enumerate(('B1', 'G1', 'E2', 'A1'))]; [stab(c, b, r, (0, 6), v=28, l=4) for b, r in enumerate(('B2', 'G2', 'E3', 'A2'))]; [chords(c, b, n, kind='up', v=22) for b, n in enumerate(('B3 D4 F#4 B4', 'G3 B3 D4 G4', 'E4 G4 B4 E5', 'A3 C#4 E4 A4'))]; tune(c, 3, 'F#5:6 E5:2 D5:4 B4:4 D5:6 E5:2 G5:8 G5:6 F#5:2 E5:4 B5:4 A5:12 C#6:4', echo=4, vol=36)
    return [a, b_, c]
done('rgzone3', z3(), [0, 1, 0, 1, 2, 2], 158)
# ======== snow: clear, cold, and it pulls
def z4():
    a = P(); beat(a, (0, 1, 2, 3), 'march'); [low(a, b, r, 'sync') for b, r in enumerate(('D2', 'D2', 'G1', 'A1'))]; [chords(a, b, n, ins=BL, kind='eight', v=24) for b, n in enumerate(('D5 A4 F5 A4', 'E5 A4 F5 A4', 'D5 B4 G5 B4', 'E5 C5 A5 C5'))]; [hold(a, b, n, v=15) for b, n in enumerate(('A4', 'A4', 'B4', 'C5'))]
    b_ = P(); beat(b_, (0, 1, 2), 'drive'); beat(b_, (3,), 'fill'); [low(b_, b, r, 'gallop') for b, r in enumerate(('D2', 'C2', 'G1', 'A1'))]; [chords(b_, b, n, v=21) for b, n in enumerate(('D4 F4 A4 D5', 'C4 E4 G4 C5', 'B3 D4 G4 B4', 'C#4 E4 A4 C#5'))]; tune(b_, 3, 'A5:3 G5:3 F5:2 D5:4 F5:4 G5:3 F5:3 E5:2 C5:8 D5:3 E5:3 F5:2 G5:4 B5:4 A5:8 E5:4 C#5:4', echo=4, vol=36)
    c = P(); beat(c, (0, 1, 2, 3), 'drive'); [low(c, b, r, 'sixteen') for b, r in enumerate(('Bb1', 'C2', 'D2', 'D2'))]; [stab(c, b, r, (0, 3, 6, 10, 12), v=27) for b, r in enumerate(('Bb2', 'C3', 'D3', 'D3'))]; tune(c, 3, 'D6:6 C6:2 Bb5:4 F5:4 E5:4 G5:4 C6:8 A5:3 F5:3 D5:2 A5:8 D6:4 A5:4 F5:4 E5:4', echo=4, vol=36)
    return [a, b_, c]
done('rgzone4', z4(), [0, 1, 0, 1, 2, 2], 146)
# ======== hell
def z5():
    a = P(); beat(a, (0, 1, 2, 3), 'heavy'); [low(a, b, r, 'gallop', v=56) for b, r in enumerate(('D2', 'D2', 'F2', 'Ab1'))]; [stab(a, b, r, (0, 2, 3, 8, 10, 11), v=36) for b, r in enumerate(('D3', 'D3', 'F3', 'Ab2'))]
    b_ = P(); beat(b_, (0, 1, 2, 3), 'heavy'); [low(b_, b, r, 'gallop', v=56) for b, r in enumerate(('D2', 'F2', 'G2', 'Ab1'))]; [stab(b_, b, r, (0, 2, 3, 8), v=32) for b, r in enumerate(('D3', 'F3', 'G3', 'Ab2'))]; tune(b_, 3, 'D5:6 Eb5:2 D5:4 A4:4 C5:6 Db5:2 C5:4 Ab4:4 Bb4:4 D5:4 F5:4 E5:4 Eb5:8 D5:4 Ab4:4', echo=4, vol=38)
    c = P(); beat(c, (0, 1, 2), 'drive'); beat(c, (3,), 'fill'); [low(c, b, r, 'sixteen', v=54) for b, r in enumerate(('D2', 'Eb2', 'D2', 'C#2'))]; [chords(c, b, n, v=20) for b, n in enumerate(('D4 F4 Ab4 D5', 'Eb4 G4 Bb4 Eb5', 'D4 F4 A4 D5', 'C#4 E4 G4 Bb4'))]; tune(c, 3, 'A5:8 Ab5:4 F5:4 G5:8 Eb5:8 F5:4 E5:4 D5:8 C#5:4 E5:4 G5:4 Bb5:4', echo=4, vol=38)
    return [a, b_, c]
done('rgzone5', z5(), [0, 1, 1, 2, 0, 1, 2, 2], 138)
# ======== somebody big
def bo():
    a = P(); beat(a, (0, 1, 2, 3), 'fast'); [low(a, b, r, 'sixteen', v=54) for b, r in enumerate(('D2', 'D2', 'Eb2', 'D2'))]; [a.put(b*16+q, 6, n, HT, 46) for b, n, q in ((0, 'D2', 0), (1, 'D2', 6), (2, 'Eb2', 0), (3, 'D2', 6), (3, 'C#2', 12))]; tune(a, 3, 'D5:2 -:2 D5:1 -:1 Eb5:2 D5:2 -:6 D5:2 -:2 D5:1 -:1 F5:2 E5:2 -:6 Eb5:2 -:2 Eb5:1 -:1 G5:2 F5:2 -:6 D5:2 C#5:2 C5:2 B4:2 Bb4:2 A4:2 Ab4:2 G4:2', vol=36)
    b_ = P(); beat(b_, (0, 1, 2), 'fast'); beat(b_, (3,), 'fill'); [low(b_, b, r, 'sixteen', v=54) for b, r in enumerate(('Bb1', 'C2', 'D2', 'A1'))]; [stab(b_, b, r, (0, 3, 6, 8, 11, 14), v=28) for b, r in enumerate(('Bb2', 'C3', 'D3', 'A2'))]; [chords(b_, b, n, v=18) for b, n in enumerate(('D4 F4 Bb4 D5', 'E4 G4 C5 E5', 'F4 A4 D5 F5', 'E4 G4 C#5 E5'))]; tune(b_, 3, 'F5:6 G5:2 F5:4 D5:4 G5:6 A5:2 G5:4 E5:4 A5:6 Bb5:2 A5:4 F5:4 E5:4 G5:4 Bb5:4 C#6:4', echo=4, vol=38)
    return [a, b_]
done('rgboss', bo(), [0, 0, 1, 1], 172)
# ======== out of there
def fl():
    a = P(); beat(a, (0, 1, 2, 3), 'fast'); [low(a, b, r, 'sixteen', v=52) for b, r in enumerate(('D2', 'E2', 'F#2', 'G2'))]; [chords(a, b, n, v=24) for b, n in enumerate(('D4 F#4 A4 D5', 'E4 G4 B4 E5', 'F#4 A4 D5 F#5', 'G4 B4 D5 G5'))]; tune(a, 3, 'D5:4 F#5:4 A5:4 F#5:4 E5:4 G5:4 B5:4 G5:4 F#5:4 A5:4 D6:4 A5:4 G5:4 B5:4 D6:4 G6:4', echo=4, vol=38)
    b_ = P(); beat(b_, (0, 1, 2), 'fast'); beat(b_, (3,), 'fill'); [low(b_, b, r, 'sixteen', v=52) for b, r in enumerate(('Bb1', 'C2', 'A1', 'A1'))]; [stab(b_, b, r, (0, 4, 8, 12), v=28) for b, r in enumerate(('Bb2', 'C3', 'A2', 'A2'))]; tune(b_, 3, 'D6:3 Bb5:3 F5:2 D6:8 E6:3 C6:3 G5:2 E6:8 C#6:4 E6:4 A5:4 C#6:4 E6:8 C#6:8', echo=4, vol=38)
    return [a, b_]
done('rgflee', fl(), [0, 1], 184)
# ======== the title, the end, the good end. They stop
quiet = P()
def ti():
    a = P(); beat(a, (0, 1, 2), 'march'); beat(a, (3,), 'fill'); a.put(0, 7, 'D2', HT, 60); [low(a, b, r, 'gallop') for b, r in enumerate(('D2', 'Bb1', 'C2', 'A1'))]; [stab(a, b, r, (0, 6), v=32, l=5) for b, r in enumerate(('D3', 'Bb2', 'C3', 'A2'))]; tune(a, 3, 'D5:3 D5:1 D5:4 A5:8 F5:3 F5:1 F5:4 D6:8 E5:3 E5:1 E5:4 C6:6 B5:2 A5:4 C#6:4 E6:8', echo=4)
    b_ = P(); b_.put(0, 7, 'D2', HT, 60); b_.drum(0, 0, K); b_.drum(0, 1, OP, 50); tune(b_, 3, 'D6:20', vol=42); tune(b_, 4, 'A5:20', vol=30); tune(b_, 5, 'F#5:20', LD, vol=30); b_.put(0, 2, 'D2', BS, 56); [b_.fx(r, c, 0xA, 2) for r in range(8, 30) for c in (3, 4, 5)]; [b_.r[32].__setitem__(c, (0, 0, 0xC, 0)) for c in range(8)]
    return [a, b_]
done('rgtitle', ti()+[quiet], [0, 1, 2], 132, None)
def ov():
    a = P(); a.put(0, 7, 'D2', HT, 54); tune(a, 3, 'A5:4 F#5:4 D5:4 B4:4 Bb4:6 A4:2 G#4:4 A4:4 D4:16', vol=38, echo=4); [a.put(r, 2, n, BS, 50) for r, n in ((0, 'D2'), (8, 'B1'), (16, 'Bb1'), (24, 'A1'), (32, 'D1' if False else 'D2'))]; [hold(a, b, n, 5, 20) for b, n in ((0, 'F#4'), (1, 'F4'), (2, 'F#4'))]; a.drum(32, 0, TM, 60, 640); [a.r[56].__setitem__(c, (0, 0, 0xC, 0)) for c in range(8)]; return [a]
done('rgover', ov()+[quiet], [0, 1], 104, None)
def wi():
    a = P(); beat(a, (0, 1, 2), 'march'); beat(a, (3,), 'fill'); a.put(0, 7, 'D2', HT, 60); [low(a, b, r, 'gallop') for b, r in enumerate(('D2', 'G1', 'Bb1', 'C2'))]; [chords(a, b, n, v=24) for b, n in enumerate(('D4 F#4 A4 D5', 'G4 B4 D5 G5', 'F4 Bb4 D5 F5', 'E4 G4 C5 E5'))]; tune(a, 3, 'D5:2 D5:1 D5:1 F#5:4 A5:4 D6:4 B5:6 A5:2 G5:4 B5:4 Bb5:2 Bb5:1 Bb5:1 D6:4 F6:4 D6:4 E6:6 D6:2 C6:4 E6:4', echo=4, vol=42)
    b_ = P(); b_.put(0, 7, 'D2', HT, 62); b_.drum(0, 0, K); b_.drum(0, 1, OP, 54); tune(b_, 3, 'F#6:28', vol=40); tune(b_, 4, 'D6:28', vol=32); tune(b_, 5, 'A5:28', LD, vol=30); tune(b_, 6, 'D3:26', BR, vol=30); b_.put(0, 2, 'D2', BS, 58); [b_.fx(r, c, 0xA, 1) for r in range(10, 44) for c in (3, 4, 5, 6)]; [b_.r[46].__setitem__(c, (0, 0, 0xC, 0)) for c in range(8)]
    return [a, b_]
done('rgwin', wi()+[quiet], [0, 1, 2], 140, None)
def fa():
    a = P(); a.put(0, 7, 'D2', HT, 60); beat(a, (0,), 'march'); beat(a, (1,), 'fill'); [low(a, b, r, 'gallop') for b, r in enumerate(('D2', 'C2'))]; tune(a, 3, 'D5:3 D5:1 F#5:4 A5:4 D6:4 C6:3 B5:1 C6:4 E6:4 C#6:4 D6:20 -:4', vol=44, echo=None); tune(a, 4, 'A4:3 A4:1 D5:4 F#5:4 A5:4 G5:3 G5:1 G5:4 C6:4 A5:4 A5:20 -:4', vol=32); [stab(a, b, r, (0, 4, 8, 12), v=30, l=3) for b, r in enumerate(('D3', 'C3'))]; a.put(32, 2, 'D2', BS, 56); a.put(32, 6, 'D3', BR, 32); a.put(32, 5, 'F#5', LD, 28); a.drum(32, 0, K); a.drum(32, 1, OP, 50); [a.fx(r, c, 0xA, 2) for r in range(40, 58) for c in (3, 4, 5, 6) if a.r[r][c][0] == 0 and a.r[r][c][2] == 0]; [a.r[60].__setitem__(c, (0, 0, 0xC, 0)) for c in range(8)]
    return [a]
done('rgfan', fa()+[quiet], [0, 1], 150, None)
# ---- tempo at its first row, and the way back at its last. Patterns that are used twice get the way back in a copy
for name, (f, b, bpm, speed, loop, n) in SONGS:
    import copy
    k = copy.deepcopy(PATS[ORDER[f]]); k.r[0][7] = (k.r[0][7][0], k.r[0][7][1], 0xF, bpm); k.r[0][6] = (k.r[0][6][0], k.r[0][6][1], 0xF, speed); PATS.append(k); ORDER[f] = len(PATS)-1
    l = f+n-1; k = copy.deepcopy(PATS[ORDER[l]]); c = next(c for c in (7, 6, 1, 5) if k.r[63][c][2] == 0); k.r[63][c] = (*k.r[63][c][:2], 0xB, l if loop is None else f+loop); PATS.append(k); ORDER[l] = len(PATS)-1
used = sorted(set(ORDER)); PATS = [PATS[i] for i in used]; ORDER = [used.index(o) for o in ORDER]; assert len(ORDER) <= 128 and len(PATS) <= 128, (len(ORDER), len(PATS))
o = b'CONFRONT'.ljust(20, b'\0'); dat = b''
for i in range(31):
    if i < len(INS):
        n, (x, a, l), v = INS[i]; x = x if len(x) % 2 == 0 else x[:-1]; o += n.encode().ljust(22, b'\0')+struct.pack('>HBBHH', len(x)//2, 0, v, a//2, max(1, l//2)); dat += x.tobytes()
    else: o += bytes(22)+struct.pack('>HBBHH', 0, 0, 0, 0, 1)
o += bytes([len(ORDER), 127])+bytes(ORDER+[0]*(128-len(ORDER)))+b'8CHN'
for p in PATS:
    for row in p.r:
        for per, ins, e, v in row: per = per or 0; o += bytes([(ins & 0xf0) | (per >> 8), per & 255, ((ins & 15) << 4) | e, v & 255])
os.makedirs(f'{S}/music', exist_ok=True); open(f'{S}/music/confront.mod', 'wb').write(o+dat); print(len(o+dat), 'bytes', len(PATS), 'patterns', len(ORDER), 'places'); print(START)
