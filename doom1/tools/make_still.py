"""Doom Zoom: time stands still, and what you hear then. her theme (a plucked string, a flute of wood, strings a long way off), the moment it
stops, the moment it goes on, and the hall when it throws you out. make_still.py outdir"""
import sys, os, numpy as np; from scipy.io import wavfile; from scipy.signal import butter, sosfilt, fftconvolve, lfilter
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True); R = 32000; rng = np.random.default_rng(12); T = lambda s: np.arange(int(R*s))/R
def bp(x, lo, hi, n=2): return sosfilt(butter(n, [lo, hi], 'band', fs=R, output='sos'), x)
def lp(x, f, n=2): return sosfilt(butter(n, f, 'low', fs=R, output='sos'), x)
def hp(x, f, n=2): return sosfilt(butter(n, f, 'high', fs=R, output='sos'), x)
def save(n, x, peak=.8): x = np.asarray(x); x = x/np.abs(x).max()*peak; wavfile.write(f'{OUT}/{n}.wav', R, (x*32767).astype('int16') if x.ndim == 1 else (x.T*32767).astype('int16')); print(n, x.shape[-1]/R)
def room(s, dark=3200, seed=1): g = np.random.default_rng(seed); t = T(s); n = g.normal(0, 1, len(t))*np.exp(-t*5.2/s); n[:int(.012*R)] *= np.linspace(0, 1, int(.012*R)); return lp(n, dark)/np.sqrt((lp(n, dark)**2).sum())
N = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11); hz = lambda n: 440*2**((N[n[0]]+(1 if '#' in n else 0)+12*(int(n[-1])+1)-69)/12)
def pluck(f, s=4., soft=.5, seed=0):          # a silk string: the longer it sounds the darker it gets
    g = np.random.default_rng(seed); n = R/f; L = int(n); fr = n-L; x = np.zeros(int(R*s)); b = lp(g.uniform(-1, 1, L+8), 900+5200*soft)[:L]; b -= b.mean(); x[:L] = b*np.hanning(L)**.3
    w = np.convolve([.045, .91, .045], [1-fr, fr]); c = np.zeros(L+3); c[0] = 1; c[L-1:L+3] -= w*(.9975 if f < 300 else .9962); y = lfilter([1], c, x); t = T(s); y = y*np.minimum(1, (s-t)/.3)          # (the three together are exactly as long as the note is)
    k = 1+.0; bend = np.sin(2*np.pi*4.6*t)*np.clip((t-.5)/1., 0, 1)*.0; return y/np.abs(y).max()
def flute(f, s, f0=None, soft=1.):          # breath first, then the tone; it slides into it, and only trembles when it has been there for a while
    t = T(s+.5); e = np.clip(t/.16, 0, 1)**1.4*np.clip((s+.42-t)/.42, 0, 1)**1.5; v = np.clip((t-.55)/.9, 0, 1)*.0042*np.sin(2*np.pi*4.7*t+rng.uniform(0, 6)); g = (f0/f-1)*np.exp(-t/.05) if f0 else -.012*np.exp(-t/.06); p = 2*np.pi*np.cumsum(f*(1+v+g))/R; dyn = e*(.82+.18*np.sin(np.pi*np.clip(t/s, 0, 1)))
    y = np.sin(p)+.30*dyn*np.sin(2*p+.4)+.10*dyn**2*np.sin(3*p+1)+.035*dyn**2*np.sin(4*p); air = bp(rng.normal(0, 1, len(t)), f*.9, min(f*3.4, 9000))*.10*(.35+np.exp(-t/.10)*1.6); return (y*dyn+air*e)*soft
def strings(fs, s, seed=0):
    g = np.random.default_rng(seed); t = T(s); o = np.zeros((2, len(t)))
    for f in fs:
        for k in range(6): c = (g.uniform(-7, 7))/1200; p = 2*np.pi*np.cumsum(f*2**c*(1+.0016*np.sin(2*np.pi*g.uniform(3.5, 5.5)*t+g.uniform(0, 6))))/R+g.uniform(0, 6); x = sum(np.sin(h*p)/h**1.7 for h in range(1, 7)); a = g.uniform(.25, .75); o[0] += x*a; o[1] += x*(1-a)
    e = np.minimum(1, t/1.9)*np.minimum(1, (s-t)/2.2); return np.stack([lp(c*e, 1500) for c in o])
# ------------------------------------------------ her theme
BEAT = 60/56.; BARS = 12; L = int(R*BEAT*4*BARS); mix = np.zeros((2, L)); wet = np.zeros((2, L))
def put(buf, x, at, g=1., pan=.5):          # what goes on past the end comes in again at the beginning: that way it has none
    x = np.stack([x*np.cos(pan*np.pi/2), x*np.sin(pan*np.pi/2)])*1.3 if x.ndim == 1 else x; i = (int(at*BEAT*R)+np.arange(x.shape[1])) % L; [np.add.at(buf[c], i, x[c]*g) for c in (0, 1)]
CH = [('D2', 'A3 D4 F#4 A4'), ('D2', 'A3 D4 F#4 A4'), ('B1', 'F#3 B3 D4 F#4'), ('G1', 'G3 B3 D4 A4'), ('D2', 'A3 D4 E4 A4'), ('B1', 'F#3 B3 D4 A4'), ('G1', 'G3 B3 D4 F#4'), ('F#2', 'A3 D4 F#4 A4'), ('E2', 'G3 B3 D4 F#4'), ('G1', 'G3 B3 D4 E4'), ('A1', 'E3 A3 B3 E4'), ('D2', 'A3 D4 F#4 A4')]
MEL = [(4, 2, 'A4'), (6, 1, 'B4'), (7, 1, 'D5'), (8, 3, 'F#5'), (11, 1, 'E5'), (12, 2, 'D5'), (14, 2, 'B4'), (16, 3.6, 'A4'), (20, 1, 'F#4'), (21, 1, 'A4'), (22, 2, 'B4'), (24, 2, 'D5'), (26, 1, 'E5'), (27, 1, 'F#5'), (28, 3, 'A5'), (31, 1, 'F#5'), (32, 2, 'E5'), (34, 2, 'D5'), (36, 2, 'B4'), (38, 2, 'D5'), (40, 4.6, 'A4')]
g = np.random.default_rng(7)
for b, (lo, up) in enumerate(CH):
    up = [hz(n) for n in up.split()]; x = strings([hz(lo)*2]+up[:3], BEAT*4+2.4, b); put(mix, x, b*4, .0085); put(wet, x, b*4, .016); put(mix, pluck(hz(lo)*2, 5, .25, b), b*4, .30, .45)
    for k, (i, v) in enumerate(((0, .0), (1, .8), (2, .62), (3, .72), (2, .5), (1, .42), (3, .36), (2, 0.))):
        if v and not (b in (4, 11) and k > 5): at = b*4+k*.5+g.normal(0, .012); p = pluck(up[i]*(2 if b % 4 == 3 and k == 3 else 1), 4, .42*v+.1, 40+b*8+k); put(mix, p, at, .22*v, .30+.13*i); put(wet, p, at, .16*v, .5)
    if b in (1, 4, 7, 11): p = pluck(up[3]*2, 4, .6, 90+b); put(mix, p, b*4+3.5, .07, .72); put(wet, p, b*4+3.5, .14, .6)
was = None
for at, s, n in MEL: f = flute(hz(n), s*BEAT*.96, was, .9); put(mix, f, at+.02, .088, .54); put(wet, f, at+.02, .105, .5); was = hz(n)
r = [room(3.6, 3000, k) for k in (1, 2)]; w3 = np.stack([fftconvolve(np.r_[wet[c], wet[c], ], r[c])[L:2*L] for c in (0, 1)]); th = mix*.85+w3*1.05; th = np.stack([hp(np.r_[c, c], 45)[L:] for c in th]); save('draco', th, .62)
# ------------------------------------------------ it stops: everything that sounds is pulled into one point, and then there is a room without any time in it
s = 3.2; t = T(s); n = rng.normal(0, 1, len(t)); pull = np.clip(t/.55, 0, 1)**3*(t < .55); a = bp(n, 300, 5200)*pull*.8+np.sin(2*np.pi*np.cumsum(70+900*np.clip(t/.55, 0, 1)**4)/R)*pull*.35
b = np.where(t >= .55, 1, 0)*np.exp(-np.maximum(t-.55, 0)*3.2)*np.sin(2*np.pi*(46*(t-.55)+14*(1-np.exp(-(t-.55)*9))))*1.0; u = np.maximum(t-.62, 0); ring = sum(np.sin(2*np.pi*f*u)*np.exp(-u*d)*q for f, d, q in ((1174.7, 1.3, .16), (1760, 1.7, .10), (2349.3, 2.2, .06), (587.3, 1.0, .12)))*(t > .62)*np.clip(u/.03, 0, 1)
x = a+b+ring; x = x+.35*fftconvolve(x, room(2.4, 3600, 5))[:len(x)]; save('timestops', x*np.minimum(1, (s-t)/.5), .85)
# ------------------------------------------------ and it goes on: a breath in, and then all of it at once
s = 2.6; t = T(s); n = rng.normal(0, 1, len(t)); k = np.clip(t/.72, 0, 1); a = bp(n, 200, 7000)*k**4*(t < .72)*1.1+np.sin(2*np.pi*np.cumsum(60+360*k**3)/R)*k**3*(t < .72)*.5; u = np.maximum(t-.72, 0); hit = (np.sin(2*np.pi*(52*u+22*(1-np.exp(-u*14))))*np.exp(-u*4.2)*1.3+lp(n, 1400)*np.exp(-u*9)*1.1+bp(n, 1500, 7000)*np.exp(-u*16)*.5)*(t >= .72)
x = np.tanh((a+hit)*1.3); x = x+.25*fftconvolve(x, room(1.6, 4200, 6))[:len(x)]; save('timegoes', x*np.minimum(1, (s-t)/.4), .9)
# ------------------------------------------------ one of your shots stays where it is: a thin glassy note, a little different each time
for i, f in enumerate((1318.5, 1480., 1760.)): t = T(.7); x = (np.sin(2*np.pi*f*t)+.5*np.sin(2*np.pi*f*2.01*t)+.3*np.sin(2*np.pi*f*3.02*t))*np.exp(-t*7)*np.clip(t/.004, 0, 1)+bp(rng.normal(0, 1, len(t)), 2000, 8000)*np.exp(-t*60)*.5; save(f'hangs{i+1}', x*np.minimum(1, (.7-t)/.1), .5)
# ------------------------------------------------ the hall tips over: steel that gives, and everything in it begins to slide
s = 6.4; t = T(s); n = rng.normal(0, 1, len(t)); up = np.clip(t/3.4, 0, 1)**1.5; x = lp(n, 120, 4)*5.5*up+bp(n, 160, 900)*.5*up*(.6+.4*np.sin(2*np.pi*(2.2*t+1.1*t*t/3)))
for at, f0, l in ((.15, 92, 1.5), (1.25, 66, 1.3), (2.2, 118, 1.1), (3.0, 78, 1.6)):
    u = T(l); f = f0*(1+.25*np.sin(np.pi*u/l)+.04*np.sin(2*np.pi*3.1*u)); p = np.cumsum(f)/R; saw = 2*(p % 1)-1; q = bp(saw+.3*rng.normal(0, 1, len(u)), 180, 2600)*np.sin(np.pi*u/l)**.7*(.6+.4*(np.sin(2*np.pi*23*u) > 0)); i = int(at*R); x[i:i+len(q)] += q*1.0
for at in np.sort(rng.uniform(.9, 5.6, 26)): u = T(.35); i = int(at*R); q = (lp(rng.normal(0, 1, len(u)), rng.uniform(300, 1100))*np.exp(-u*rng.uniform(12, 26))*2.4)*np.clip(at/3, .3, 1); m = min(len(q), len(x)-i); x[i:i+m] += q[:m]
x = np.tanh(x*.8); x = x+.3*fftconvolve(x, room(2.2, 1800, 8))[:len(x)]; save('tilts', x*np.minimum(1, (s-t)/.6), .9)
# ------------------------------------------------ her arrows wake up: six small ones, each from its own place
s = 1.3; t = T(s); x = np.zeros(len(t))
for i, nn in enumerate(('D5', 'F#5', 'A5', 'B5', 'D6', 'F#6')): u = np.maximum(t-.07*i, 0); x += np.sin(2*np.pi*hz(nn)*u)*np.exp(-u*5)*(t >= .07*i)*np.clip(u/.005, 0, 1)*(1+.5*np.sin(2*np.pi*17*t))*.5
x = x+.3*fftconvolve(x, room(1.5, 6000, 9))[:len(x)]; save('arrowswake', x*np.minimum(1, (s-t)/.2), .6)
