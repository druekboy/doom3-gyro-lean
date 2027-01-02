"""CONFRONT: short, punchy, and none of them longer than it has to be. What tells you something is on D major. sounds.py static-dir"""
import sys, os, subprocess, numpy as np
S = sys.argv[1]; R = 22050; rng = np.random.default_rng(87); T = lambda s: np.arange(int(s*R))/R; N = {}
def env(t, a, d): return np.minimum(1, t/max(a, 1e-4))*np.exp(-t/d)
def band(x, lo, hi): X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1/R); X *= (1/(1+(lo/np.maximum(f, 1))**6))*(1/(1+(f/hi)**6)); return np.fft.irfft(X, len(x))
def noise(t, lo, hi): x = band(rng.normal(size=len(t)), lo, hi); return x/np.abs(x).max()
def sweep(t, f0, f1, d): return np.cumsum(f1+(f0-f1)*np.exp(-t/d))/R*2*np.pi
sq = lambda p, w=.5: np.where((p/(2*np.pi)) % 1 < w, 1., -1.)*.7
tri = lambda p: 2*np.abs(2*((p/(2*np.pi)) % 1)-1)-1
def crush(x, bits=6, hold=2): q = 2**bits; x = np.repeat(x[::hold], hold)[:len(x)]; return np.round(x*q)/q
def put(n, x, peak=.8, vol=1.): x = np.asarray(x); x = x/np.abs(x).max()*peak; k = min(len(x)//4, 110); x[-k:] *= np.linspace(1, 0, k); N[n] = (x, vol)
def at(L, *p):
    o = np.zeros(int(L*R))
    for a, y in p: i = int(a*R); y = y[:len(o)-i]; o[i:i+len(y)] += y
    return o
D = lambda n: 145.34*2**(n/12)          # D3 and up
# guns
t = T(.085); put('rgrifle', crush(.9*sq(sweep(t, 1500, 260, .012))*env(t, .0005, .016)+.8*noise(t, 900, 8000)*env(t, .0005, .012)+.7*np.sin(sweep(t, 300, 90, .02))*env(t, .001, .03)))
t = T(.07); put('rgmachine', crush(1.*noise(t, 400, 5200)*env(t, .0005, .014)+1.1*np.sin(sweep(t, 420, 95, .012))*env(t, .0005, .022)+.3*sq(sweep(t, 700, 180, .01))*env(t, .0005, .012), 5))
t = T(.26); put('rgspread', crush(1.2*np.sin(sweep(t, 260, 46, .035))*env(t, .001, .085)+.9*noise(t, 200, 4200)*env(t, .0005, .05)+.45*noise(t, 2500, 9000)*env(t, .0005, .016)), .9)
t = T(.30); put('rglaser', crush(.8*sq(sweep(t, 3200, 240, .07), .25)*env(t, .001, .10)+.4*sq(sweep(t, 3230, 236, .07), .25)*env(t, .001, .10)+.3*noise(t, 3000, 9500)*env(t, .0005, .02), 7))
t = T(.30); put('rgflame', crush(noise(t, 240, 2600)*env(t, .02, .09)*(1+.5*np.sin(2*np.pi*31*t))+.6*np.sin(sweep(t, 190, 62, .08))*env(t, .004, .09)))
# who gets hit
t = T(.15); put('rgpop', crush(1.*noise(t, 700, 7000)*env(t, .0005, .030)+.9*np.sin(sweep(t, 640, 80, .025))*env(t, .0005, .045)+.4*sq(sweep(t, 980, 200, .03))*env(t, .001, .03), 5))
t = T(.24); g = np.repeat(rng.uniform(.2, 1, 40), len(t)//40+1)[:len(t)]; put('rgcrunch', crush(noise(t, 260, 4200)*g*env(t, .0005, .065)+.9*np.sin(sweep(t, 210, 52, .03))*env(t, .001, .06), 6))
t = T(.05); put('rgthud', crush(.8*noise(t, 1200, 7000)*env(t, .0003, .008)+.6*tri(sweep(t, 900, 520, .01))*env(t, .0005, .016)))
t = T(.11); put('rgclink', crush(.9*tri(sweep(t, 300, 170, .02))*env(t, .0008, .022)+.35*noise(t, 300, 1700)*env(t, .0005, .012)+.25*np.sin(2*np.pi*412*t)*env(t, .001, .03)), .7)
t = T(.10); put('rgflesh', crush(noise(t, 160, 1500)*env(t, .001, .022)+.8*np.sin(sweep(t, 260, 90, .02))*env(t, .001, .03)))
# things that blow up
def boom(L, d, lo, deep, n): t = T(L); return crush(1.15*np.sin(sweep(t, 190, deep, .05))*env(t, .002, d)+1.*noise(t, 50, lo)*env(t, .001, d*.8)*(1+.35*np.sin(2*np.pi*n*t))+.5*noise(t, 1200, 7000)*env(t, .0005, .035), 6)
put('rgpuff', boom(.28, .07, 2400, 58, 23)); put('rgboom', boom(.55, .15, 1900, 44, 19), .9); put('rgbig', boom(1.25, .36, 1300, 33, 13)+.5*at(1.25, (.09, boom(.9, .2, 1500, 40, 17)), (.22, .7*boom(.8, .2, 1200, 36, 15))), .95)
# theirs
t = T(.13); put('rgenemy', crush(.8*sq(sweep(t, 720, 240, .035), .25)*env(t, .001, .04)+.3*noise(t, 1500, 6000)*env(t, .0005, .012)))
t = T(.24); put('rgcannon', crush(1.1*np.sin(sweep(t, 240, 62, .03))*env(t, .001, .08)+.5*sq(sweep(t, 360, 120, .05), .3)*env(t, .002, .06)+.5*noise(t, 300, 2600)*env(t, .0005, .03)))
t = T(.34); put('rgspit', crush(noise(t, 200, 1800)*env(t, .03, .08)+.9*sq(sweep(t, 110, 250, .09), .4)*env(t, .02, .09)*(1+.6*np.sin(2*np.pi*38*t)), 6))
t = T(.9); v = sq(sweep(t, 150, 62, .35)*(1)+1.2*np.sin(2*np.pi*27*t), .35); put('rgroar', crush(band(v*(1+.7*np.sin(2*np.pi*43*t)), 60, 1500)*env(t, .05, .32)+.5*noise(t, 120, 1400)*env(t, .04, .26), 6), .9)
t = T(.36); put('rgbeat', np.sin(sweep(t, 110, 44, .03))*env(t, .004, .05)+.75*at(.36, (.14, np.sin(sweep(T(.2), 92, 40, .03))*env(T(.2), .004, .045))), .95)
t = T(.20); put('rghatch', crush(.7*noise(t, 600, 4000)*env(t, .01, .05)*(sq(2*np.pi*46*t) > 0)+.8*tri(sweep(t, 190, 330, .05))*env(t, .005, .07)))
t = T(.24); put('rgzap', crush(sq(2*np.pi*118*t, .2)*noise(t, 800, 9000)*env(t, .002, .09)+.5*sq(2*np.pi*236*t, .15)*env(t, .002, .07), 5))
t = T(.16); put('rgroll', crush(noise(t, 60, 700)*env(t, .03, .06)+.6*sq(2*np.pi*52*t)*env(t, .02, .05), 5))
# his
t = T(.16); put('rgjump', tri(sweep(t, 240, 620, .07))*env(t, .008, .06)+.35*noise(t, 700, 3800)*env(t, .02, .04), .7)
t = T(.07); put('rgland', np.sin(sweep(t, 190, 70, .015))*env(t, .001, .022)+.4*noise(t, 200, 1600)*env(t, .001, .014))
t = T(.38); put('rgsplash', noise(t, 500, 6500)*env(t, .006, .10)*(1+.4*np.sin(2*np.pi*13*t))+.5*np.sin(sweep(t, 300, 120, .05))*env(t, .004, .06))
t = T(1.0); put('rgdie', crush(.8*sq(sweep(t, 880, 70, .26)*(1)+2.2*np.sin(2*np.pi*11*t), .3)*env(t, .003, .36)+.6*noise(t, 150, 3000)*env(t, .001, .09)+.7*np.sin(sweep(t, 220, 40, .12))*env(t, .002, .22), 6), .9)
# what he is told. D, F sharp, A
def note(n, L, w=.25, d=.10): t = T(L); p = 2*np.pi*D(n)*t; return (.6*sq(p, w)+.4*sq(p*1.004, .5)*.6)*env(t, .002, d)
arp = lambda ns, st, L, w=.25, d=.10: crush(at(L, *[(i*st, note(n, L-i*st, w, d)) for i, n in enumerate(ns)]), 7)
put('rgtake', arp((12, 16, 19, 24, 28, 31), .038, .52)); put('rgshield', arp((12, 19, 24, 31, 36, 43), .05, .72, .125, .16)); put('rgoff', arp((31, 24, 19), .06, .34)); put('rglife', arp((24, 28, 31, 28, 31, 36), .075, .85, .25, .14)); put('rgstart', arp((12, 12, 19, 24, 31), .07, .7, .25, .15)); put('rgwarn', at(.34, (0, note(24, .12, .5, .05)), (.14, note(24, .12, .5, .05)))); put('rgcount', note(24, .1, .5, .035)); put('rgclear', arp((12, 16, 19, 24, 19, 24, 28, 31), .085, 1.2, .25, .2))
t = T(.5); put('rgfly', crush(.6*tri(2*np.pi*D(24)*t+5*np.sin(2*np.pi*9*t))*np.minimum(1, t/.05)*np.minimum(1, (.5-t)/.2)+.25*noise(t, 1500, 5000)*(np.sin(2*np.pi*18*t) > 0)*np.minimum(1, (.5-t)/.3)), .6)
# the skin over the hole gives way under him: a wet rip, and then the throat has him
t = T(.75); g = np.repeat(rng.uniform(.1, 1, 60), len(t)//60+1)[:len(t)]; put('rgskin', crush(1.*noise(t, 300, 3800)*g*env(t, .004, .09)+.9*np.sin(sweep(t, 240, 42, .10))*env(t, .01, .16)+.5*noise(t, 120, 900)*env(t, .12, .18)*(1+.8*np.sin(2*np.pi*11*t)), 6), .8)
d = S+'/sounds/glean'; L = []; tot = 0
for n, (x, v) in sorted(N.items()):
    f = f'{d}/{n}.ogg'; subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(R), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '2', f], input=x.astype('<f4').tobytes(), check=True); tot += os.path.getsize(f); L.append(f'glean/{n} "sounds/glean/{n}.ogg"'); v != 1 and L.append(f'$volume glean/{n} {v}')
p = S+'/sndinfo.txt'; s = open(p).read(); m = '// CONFRONT (rg/sounds.py)\n'; i = s.find(m); j = s.find('\n// ', i+5) if i >= 0 else -1; s = (s[:i].rstrip('\n')+(s[j:].rstrip('\n') if j > 0 else '')) if i >= 0 else s.rstrip('\n'); s = s+'\n\n'+m+'\n'.join(L)+'\n$limit glean/rgpuff 3\n$limit glean/rgpop 3\n$limit glean/rgthud 2\n$limit glean/rgcannon 3\n$limit glean/rgboom 3\n$limit glean/rgbig 2\n'; open(p, 'w').write(s); print(len(N), 'sounds', tot)
