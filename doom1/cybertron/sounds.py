"""CYBERTRON: 2099: raw and loud, as an early sound chip with a grudge would do it. sounds.py static-dir"""
import sys; src = open('/home/claude/uz/rg/sounds.py').read().split('# guns\n')[0]; exec(src); rng = np.random.default_rng(1982)
def chip(f, L, bits=5): n = len(f); p = np.cumsum(f)/R; return np.round((np.where(p % 1 < .5, 1, -1)*1.)*2**bits)/2**bits
def grit(t, rate): k = max(1, int(R/rate)); x = np.repeat(rng.choice((-1., 1.), len(t)//k+2), k)[:len(t)]; return x          # noise from a shift register
def steps(f, hold): k = int(hold*R); return np.repeat(f[::k], k)[:len(f)]
t = T(.17); f = steps(760*np.exp(-t/.045)+105, .004); put('cyfire', chip(f, .1)*env(t, .0005, .075)+.15*grit(t, 9000)*env(t, .0003, .006))
for i, (a, b) in enumerate(((92, 46), (78, 39))): t = T(.10); put(f'cymarch{i+1}', crush(1.1*sq(sweep(t, a*2, b, .012))*env(t, .001, .040)+.5*grit(t, 1400)*env(t, .0005, .012), 4))
t = T(.16); put('cypop', crush(1.*grit(t, 5200)*env(t, .0005, .045)+.9*chip(steps(900*np.exp(-t/.03)+70, .004), 1)*env(t, .0005, .05), 4))
t = T(.05); put('cytick', crush(grit(t, 9000)*env(t, .0003, .012)+.6*chip(1800*np.exp(-t/.01)+300, 1)*env(t, .0003, .012), 4))
t = T(.55); put('cyboom', crush(1.1*grit(t, 2600)*env(t, .0005, .13)+.9*chip(steps(380*np.exp(-t/.08)+34, .006), 1)*env(t, .001, .17), 4), .9)
t = T(.16); put('cyclang', crush(sum(a*np.sin(2*np.pi*g*t) for g, a in ((311, 1), (523*1.07, .8), (1187, .6), (1810, .4)))*env(t, .0005, .045)+.5*grit(t, 5000)*env(t, .0003, .008), 5))
def note(n, L, w=.25, d=.10): t = T(L); return (.7*sq(2*np.pi*D(n)*t, w)+.3*sq(2*np.pi*D(n)*2.003*t, .5))*env(t, .001, d)
S5 = [(12, 16, 19, 24), (14, 19, 23, 26), (16, 21, 24, 28), (19, 24, 28, 31), (24, 28, 31, 36, 40, 43)]          # D, and every one begins higher than the last
for k, ns in enumerate(S5): put(f'cysave{k+1}', crush(at(.44+.1*(k == 4), *[(i*.042, note(n, .3, .25, .09)) for i, n in enumerate(ns)]), 6))
t = T(.75); put('cycrush', crush(chip(steps((620-560*t/.75)*(1+.25*np.sign(np.sin(2*np.pi*13*t))), .008), 1)*env(t, .002, .34)+.3*grit(t, 1500)*env(t, .001, .05), 4), .95)
t = T(.95); put('cyprog', crush(chip(steps((380+1500*(t/.95)**2)*(1+.35*np.sin(2*np.pi*29*t)), .003), 1)*np.minimum(1, t/.02)*np.clip((.95-t)/.15, 0, 1)+.45*grit(t, 7000)*(np.sin(2*np.pi*23*t) > 0), 4), .95)
t = T(1.1); put('cytether', crush(grit(t, 6000)*(np.sin(2*np.pi*37*t) > .2)*.7+chip(steps(170+90*np.sign(np.sin(2*np.pi*19*t))+700*(t/1.1)**2, .005), 1)*.6, 4)*np.clip((1.1-t)/.1, 0, 1), .7)
# a room goes: one run that climbs and climbs, every step a little higher than it should be. And they come: from the top down, again and again, in minor
def run(L, hz, pitch): t = T(L); k = np.floor(t*hz).astype(int); return t, steps(pitch(k, t*hz % 1), .002)
up = np.array((0, 7, 12, 16)); t, f = run(1.45, 22, lambda k, q: D(-10)*2**((up[k % 4]+k*.95)/12)); put('cyclear', crush((chip(f, 1)+.6*chip(f*2.01, 1)+.5*chip(f*.5, 1))*np.minimum(1, t/.01)*np.clip((1.45-t)/.05, 0, 1)*(.75+.25*np.exp(-(t*22 % 1)*2)), 4), .9)
dn = np.array((36, 31, 27, 24, 19, 15, 12, 7)); t, f = run(1.5, 20, lambda k, q: D(0)*2**((dn[k % 8]+(k//8)*2)/12)*(1-.05*q)); put('cywave', crush((chip(f, 1)+.7*chip(f*.5, 1)+.4*chip(f*1.003, 1))*np.minimum(1, t/.01)*np.clip((1.5-t)/.10, 0, 1)*(.7+.3*np.exp(-(t*20 % 1)*2))+.35*grit(t, 1200)*env(t, .002, .2), 4), .9)
t = T(2.3); k = lambda a: np.convolve(grit(t, a), np.ones(9)/9, 'same'); put('cydie', crush(1.2*grit(t, 3600)*env(t, .0005, .26)*(1+.6*np.sign(np.sin(2*np.pi*21*t)))+1.3*k(700)*env(t, .002, .62)+.9*chip(steps((900*np.exp(-t/.20)+34)*(1+.4*np.sign(np.sin(2*np.pi*33*t))), .004), 1)*env(t, .001, .36)+.9*np.sin(sweep(t, 160, 30, .1))*env(t, .001, .5), 4)*np.clip((2.3-t)/.3, 0, 1), .95)
t = T(.34); put('cyborn', crush(chip(steps(160*2**(4*t/.34)*(1+.2*np.sin(2*np.pi*41*t)), .003), 1)*np.minimum(1, t/.01)*np.clip((.34-t)/.08, 0, 1), 5))
t = T(.15); put('cyspark', crush(chip(steps(700+1500*np.abs(np.sin(2*np.pi*24*t)), .002), 1)*env(t, .001, .05)+.4*grit(t, 9000)*env(t, .0005, .03), 5))
t = T(.24); put('cyshell', crush(chip(steps(150+420*np.exp(-t/.03), .004), 1)*env(t, .001, .08)+1.*np.sin(sweep(t, 210, 50, .03))*env(t, .001, .08), 4))
t = T(.13); put('cybounce', crush(chip(steps(330+900*t/.13, .004), 1)*env(t, .001, .05), 5))
t = T(.5); v = chip(steps(118-50*t/.5+26*np.sin(2*np.pi*31*t), .002), 1); put('cyroar', crush(v*env(t, .02, .2)+.5*grit(t, 1100)*env(t, .02, .15), 4))
put('cylife', crush(at(1.0, *[(i*.07, note(n, .4, .25, .13)) for i, n in enumerate((24, 31, 28, 36, 31, 40, 36, 43))]), 6)); put('cystep', note(24, .08, .5, .03)); put('cystart', crush(at(.6, *[(i*.05, note(n, .3, .25, .1)) for i, n in enumerate((12, 19, 24, 31, 36))]), 5))
t = T(1.9); f = steps((520*np.exp(-t/.9)+40)*(1+.2*np.sign(np.sin(2*np.pi*9*t))), .012); put('cyover', crush(chip(f, 1)*np.clip((1.9-t)/.5, 0, 1)+.6*chip(f*.749, 1)*np.clip((1.9-t)/.5, 0, 1)+.5*grit(t, 700)*env(t, .01, .5), 4), .9)
d = S+'/sounds/glean'; L = []; tot = 0
for n, (x, v) in sorted(N.items()):
    f = f'{d}/{n}.ogg'; subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(R), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '1', f], input=x.astype('<f4').tobytes(), check=True); tot += os.path.getsize(f); L.append(f'glean/{n} "sounds/glean/{n}.ogg"'); v != 1 and L.append(f'$volume glean/{n} {v}')
p = S+'/sndinfo.txt'; s = open(p).read(); m = '// CYBERTRON (cy/sounds.py)\n'; i = s.find(m); j = s.find('\n// ', i+5) if i >= 0 else -1; s = (s[:i].rstrip('\n')+(s[j:] if j > 0 else '')) if i >= 0 else s.rstrip('\n'); s += '\n\n'+m+'\n'.join(L)+'\n$limit glean/cyfire 2\n$limit glean/cypop 4\n$limit glean/cytick 2\n$limit glean/cyboom 3\n$limit glean/cyclang 2\n'; open(p, 'w').write(s); print(len(N), 'sounds', tot)
