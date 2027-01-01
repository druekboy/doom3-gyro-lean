"""Doom Zoom: what the knight's sword sounds like. make_sword.py outdir"""
import sys, os, numpy as np; from scipy.io import wavfile; from scipy.signal import butter, sosfilt, fftconvolve
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True); R = 32000; rng = np.random.default_rng(31); T = lambda s: np.arange(int(R*s))/R
def bp(x, lo, hi, n=2): return sosfilt(butter(n, [lo, hi], 'band', fs=R, output='sos'), x)
def lp(x, f, n=2): return sosfilt(butter(n, f, 'low', fs=R, output='sos'), x)
def save(n, x, peak=.85): x = x/np.abs(x).max()*peak; wavfile.write(f'{OUT}/{n}.wav', R, (x*32767).astype('int16'))
def room(s, dark, seed): g = np.random.default_rng(seed); t = T(s); n = lp(g.normal(0, 1, len(t))*np.exp(-t*5.2/s), dark); return n/np.sqrt((n**2).sum())
nz = lambda t: rng.normal(0, 1, len(t))
def sweep(t, f0, f1, w, q=2.4):          # air that something wide goes through: noise in a band that moves
    n = nz(t); o = np.zeros(len(t)); B = 256; k = np.clip(t/t[-1], 0, 1); out = np.zeros(len(t)+B); win = np.hanning(B)
    for i in range(0, len(t)-B, B//2): m = (i+B/2)/len(t); f = f0*(f1/f0)**m; S = np.fft.rfft(n[i:i+B]*win); fr = np.fft.rfftfreq(B, 1/R); out[i:i+B] += np.fft.irfft(S*np.exp(-(np.log(np.maximum(fr, 20)/f)*q)**2))*win
    return out[:len(t)]
STEEL = np.array([1, 2.756, 5.404, 8.93, 13.34, 1.504, 3.91]); AMP = np.array([1, .7, .5, .32, .2, .4, .35])
def steel(t, f, decay, hard=1., seed=0): g = np.random.default_rng(seed); return sum(a*np.sin(2*np.pi*f*r*(1+g.normal(0, .003))*t+g.uniform(0, 6))*np.exp(-t*decay*(1+.35*r)) for r, a in zip(STEEL, AMP**(1/hard)) if f*r < 15000)
def bell(t, f, d): return (np.sin(2*np.pi*f*t)+.4*np.sin(2*np.pi*2*f*t)*np.exp(-t*3)+.2*np.sin(2*np.pi*3.01*f*t)*np.exp(-t*6))*np.exp(-t*d)
# ---- three cuts: each a little heavier than the one before
for i, (s, a, b, low) in enumerate(((.42, 700, 3800, .0), (.44, 3600, 620, .0), (.62, 420, 4600, .9))):
    t = T(s); e = np.exp(-((t-s*.36)/(s*.15))**2); x = sweep(t, a, b, 1)*e*2.2+steel(t, 1480-160*i, 9, 1, i)*.10*np.clip((t-.02)/.03, 0, 1)+low*np.sin(2*np.pi*np.cumsum(150*np.exp(-t*6)+46)/R)*np.exp(-((t-.30)/.10)**2); save(f'cut{i+1}', np.tanh(x*1.4), .8)
# her light in it: a thin high note, that slides as the blade goes by
t = T(.7); f = 1174.7*(1+.10*np.exp(-((t-.15)/.09)**2)); p = 2*np.pi*np.cumsum(f)/R; x = (np.sin(p)+.5*np.sin(2*p+.4)+.25*np.sin(3.01*p))*np.clip(t/.05, 0, 1)*np.exp(-t*6)+.3*bp(nz(t), 5000, 11000)*np.exp(-((t-.14)/.08)**2); save('cutlight', x+.3*fftconvolve(x, room(1.2, 7000, 3))[:len(x)], .6)
# it goes through: wet and steel, and then quiet
t = T(.5); x = np.tanh(lp(nz(t), 900)*np.exp(-t*26)*3.2+np.sin(2*np.pi*np.cumsum(190*np.exp(-t*18)+55)/R)*np.exp(-t*15)*1.3)+bp(nz(t), 2200, 8000)*np.exp(-t*48)*.9+steel(t, 1860, 14, 1, 9)*.20; save('cuthit', x, .9)
# ---- whole again: five pieces come in, one after the other, and then it rings
s = 2.4; t = T(s); x = np.zeros(len(t))
for i, at in enumerate((.02, .09, .15, .20, .24)): u = np.maximum(t-at, 0); on = t >= at; x += on*(steel(u, 900+190*i, 16, 1.2, 20+i)*.5+bp(nz(t), 1500, 9000)*np.exp(-u*70)*.9)
u = np.maximum(t-.30, 0); on = t >= .30; x += on*(steel(u, 587.3, 2.0, 1.1, 40)*.75+bell(u, 1174.7, 2.4)*.45+bell(u, 1760, 3.)*.3+bell(u, 2349.3, 3.6)*.2+np.sin(2*np.pi*(58*u+10*(1-np.exp(-u*12))))*np.exp(-u*3.2)*1.2+bp(nz(t), 700, 9000)*np.exp(-u*18)*.9)
x = np.tanh(x*.9); save('reforged', (x+.35*fftconvolve(x, room(2., 5200, 5))[:len(x)])*np.minimum(1, (s-t)/.5), .92)
# ---- the last one: drawn back, all the air in the room with it ...
s = .42; t = T(s); k = t/s; x = sweep(t, 300, 5200, 1)*k**2.2*1.8+np.sin(2*np.pi*np.cumsum(90+760*k**3)/R)*k**2.4*.6+np.sin(2*np.pi*np.cumsum(1174.7*(1+.0*k))/R)*k**3*.25; save('finaldraw', x*np.minimum(1, (s-t)/.02), .8)
# ... and let go: it goes away from you, and gets wider on the way
s = 2.6; t = T(s); x = (np.sin(2*np.pi*(44*t+26*(1-np.exp(-t*10))))*np.exp(-t*3)*1.6+bp(nz(t), 200, 9000)*np.exp(-t*9)*1.5+steel(t, 740, 3.4, 1.1, 50)*.55+sweep(t, 4200, 500, 1)*np.exp(-t*2.2)*1.6*np.clip(t/.02, 0, 1))+bell(t, 880, 2.2)*.30+bell(t, 1174.7, 2.6)*.25
x = np.tanh(x*1.2); save('finalgoes', (x+.5*fftconvolve(x, room(2.6, 4200, 6))[:len(x)])*np.minimum(1, (s-t)/.6), .95)
# ---- and it breaks: pieces, no two alike, and they fall
s = 1.5; t = T(s); x = bp(nz(t), 1200, 11000)*np.exp(-t*34)*1.6+steel(t, 1120, 9, 1.3, 60)*.6
for i, at in enumerate(np.sort(rng.uniform(.04, .85, 17))): u = np.maximum(t-at, 0); x += (t >= at)*steel(u, rng.uniform(1500, 4600), rng.uniform(16, 34), 1.2, 70+i)*.34*np.exp(-at*1.6)
save('bladebreaks', (x+.25*fftconvolve(x, room(1.2, 6500, 7))[:len(x)])*np.minimum(1, (s-t)/.2), .8)
# ---- it lies down: a big piece of steel on concrete, three times, and it turns for a while
s = 2.2; t = T(s); x = np.zeros(len(t))
for i, (at, g) in enumerate(((.0, 1.), (.31, .62), (.50, .42), (.63, .3), (.73, .22), (.81, .16), (.88, .12), (.94, .09), (.99, .07))): u = np.maximum(t-at, 0); x += (t >= at)*g*(steel(u, 420+14*i, 5.5+i, 1.1, 90+i % 3)*.9+lp(nz(t), 1500)*np.exp(-u*60)*1.8+bp(nz(t), 2500, 9000)*np.exp(-u*90))
save('swordfalls', (np.tanh(x)+.4*fftconvolve(np.tanh(x), room(2.2, 3000, 8))[:len(x)])*np.minimum(1, (s-t)/.4), .9)
# ---- his gauntlet closes round your hand, plate by plate, up to the shoulder; and then you lift it
s = 1.9; t = T(s); x = np.zeros(len(t))
for i, at in enumerate((.02, .09, .15, .21, .26, .31, .40, .48, .55, .61)): u = np.maximum(t-at, 0); x += (t >= at)*(steel(u, 1900-110*i, 40, 1.2, 110+i)*.45+bp(nz(t), 900, 5200)*np.exp(-u*95)*1.5+np.sin(2*np.pi*150*u)*np.exp(-u*60)*.7)
u = np.maximum(t-.78, 0); x += (t >= .78)*(steel(u, 660, 3., 1., 130)*.5*np.clip(u/.05, 0, 1)+bell(u, 1174.7, 2.6)*.3*np.clip(u/.2, 0, 1)); save('swordup', (x+.3*fftconvolve(x, room(1.8, 4600, 9))[:len(x)])*np.minimum(1, (s-t)/.4), .85)
# ---- the pieces of her machine come down all over the floor
s = 2.3; t = T(s); x = np.zeros(len(t))
for i in range(44):
    at = rng.beta(1.3, 3.2)*1.7; u = np.maximum(t-at, 0); g = rng.uniform(.2, 1)**1.5; wood = rng.random() < .6; x += (t >= at)*g*(np.sin(2*np.pi*rng.uniform(140, 420)*u)*np.exp(-u*rng.uniform(28, 60))*1.2+lp(nz(t), 1800)*np.exp(-u*70)*1.3 if wood else steel(u, rng.uniform(1800, 4200), rng.uniform(20, 40), 1.2, 200+i)*.5+bp(nz(t), 3000, 11000)*np.exp(-u*60)*.6)
save('piecesfall', (np.tanh(x*.8)+.35*fftconvolve(x, room(2., 3200, 10))[:len(x)])*np.minimum(1, (s-t)/.4), .85)
