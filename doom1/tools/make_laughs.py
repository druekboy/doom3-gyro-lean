#!/usr/bin/env python3
"""Doom Zoom: how Dracea laughs. One throat, many moods. Nothing begins at full strength: he winds up. make_laughs.py outdir hall.wav"""
import sys, wave, subprocess, os
import numpy as np
from scipy.signal import butter, sosfilt
R = 44100; rng = np.random.default_rng(1977); OUT = sys.argv[1]
T = lambda s: np.arange(int(R*s))/R
def filt(x, kind, f, n=2): return sosfilt(butter(n, f, kind, fs=R, output='sos'), x)
def crush(x, hold, bits): return np.round(np.repeat(x[::hold], hold)[:len(x)]*2**bits)/2**bits
saw = lambda ph: 2*((ph/(2*np.pi)) % 1)-1
def syl(f0, d, e=1., wide=1., slip=.42):
    """one "ha". e: 0 = behind closed teeth, 1 = with everything. air first, then a throat, and the mouth closes"""
    q = T(d+.05); g = f0*(1.14-slip*np.clip(q/d, 0, 1))*(1+.018*np.sin(2*np.pi*29*q)); ph = 2*np.pi*np.cumsum(g)/R; s = saw(ph)+.5*np.where((ph/2/np.pi*.5) % 1 < .3, 1., -1.)+.3*saw(ph*1.006); n = rng.uniform(-1, 1, len(q))
    m = wide*np.sin(np.pi*np.clip(q/d, 0, 1))**.5; body = filt(s, 'band', (430+170*e, 820+260*e))+(.25+.5*e)*filt(s, 'band', (1200, 1750))*(.5+.5*m)+.40*e*filt(s, 'band', (2300, 3100))+(.9-.3*e)*filt(s, 'low', 260)
    shape = np.clip((q-.022)/(.030-.016*e), 0, 1)*np.exp(-np.maximum(q-d*.34, 0)/(d*.20)); air = filt(n, 'band', (700, 2600+1200*e))*np.exp(-q/(.045-.02*e))*np.clip(q/.008, 0, 1)
    x = np.tanh((1.0+.9*e)*(body*shape+(.75-.1*e)*air)); return crush(x, 4, 6)*np.clip((d+.05-q)/.02, 0, 1)
def gasp(d, e=1.): q = T(d); n = rng.uniform(-1, 1, len(q)); return filt(n, 'band', (900, 1500+1800*e))*np.sin(np.pi*(q/d)**1.6)*.30*(.5+.5*e)+.12*filt(n, 'band', (380, 620))*np.sin(np.pi*q/d)
def track(L, s):
    """L: (at, f0, length, effort, loud) or (at, 'gasp', length, effort, loud)"""
    a = np.zeros(int(R*s)); b = np.zeros_like(a)
    def put(o, x, t, g): i = int(t*R); n = min(len(x), len(o)-i); o[i:i+n] += x[:max(n, 0)]*g
    for t, f0, d, e, v in L:
        if f0 == 'gasp': x = gasp(d, e); put(a, x, t, v); put(b, x, t+.004, v); continue
        x = syl(f0, d, e); put(a, x, t, v); put(b, x, t, v)                       # him
        put(a, syl(f0*1.008, d, e), t+.013, .30*v); put(b, syl(f0*.992, d, e), t+.019, .30*v)           # him, from both sides
        y = syl(f0*.5, d*1.1, e*.6); put(a, y, t+.006, .50*v); put(b, y, t+.006, .50*v)                 # and what is under him
        if v > .45: q = T(.2); k = np.tanh(2*np.sin(2*np.pi*np.cumsum(36+52*np.exp(-q/.06))/R))*np.exp(-q/.07); put(a, k, t, .26*(v-.3)); put(b, k, t, .26*(v-.3))
    return np.stack([a, b])
def room(x, echo=(), s=1.6, wet=.3, lp=2600):
    """echo: (after, how loud, which side 0..1). Each one is duller, and it comes from somewhere else"""
    tail = s+max([e[0] for e in echo], default=0)+.6; n = int(tail*R); y = np.pad(x, ((0, 0), (0, n))); m = x.mean(0); w = y.copy()
    for i, (t, g, side) in enumerate(echo): k = int(t*R); d = filt(m, 'low', 2600/(1+.45*i))*g; w[0, k:k+len(d)] += d*(1-side)*1.3; w[1, k:k+len(d)] += d*side*1.3
    for c in (0, 1): ir = rng.normal(0, 1, int(R*s))*np.exp(-np.arange(int(R*s))/(R*s/5.5)); ir = filt(ir, 'low', lp); ir /= np.sqrt((ir**2).sum()); L = w.shape[1]+len(ir); w[c] += wet*np.fft.irfft(np.fft.rfft(w[c], L)*np.fft.rfft(ir, L), L)[:w.shape[1]]
    return w
def save(name, x, peak=.95, drive=1.):
    x = np.tanh(x/np.abs(x).max()*1.15*drive); x *= peak/np.abs(x).max(); e = np.abs(x).max(0); last = np.nonzero(e > .004)[0][-1]; x = x[:, :last+1]; k = min(2000, x.shape[1]); x[:, -k:] *= np.linspace(1, 0, k)
    p = f'{OUT}/{name}.wav'; w = wave.open(p, 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(R); w.writeframes((x.T*32767).astype('<i2').tobytes()); w.close(); subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', p, '-c:a', 'libvorbis', '-q:a', '5', p[:-4]+'.ogg'], check=True); os.remove(p)
    h = int(R*.1); m = np.sqrt((x**2).mean(0)); print(f'{name:10s} {x.shape[1]/R:5.2f}s', ' '.join(f'{100*np.sqrt((x[:, i:i+h]**2).mean()):.0f}' for i in range(0, x.shape[1]-h, h)))
def run(t, n, gap, f, e, v, hold=.95, last=None):
    """n of them. gap, f, e, v: from, to"""
    L = []
    for i in range(n):
        k = i/max(n-1, 1); g = gap[0]+(gap[1]-gap[0])*k; L.append((t, (f[0]+(f[1]-f[0])*k)*(1+rng.uniform(-.02, .02))*(1.03 if i % 2 else 1), g*hold, e[0]+(e[1]-e[0])*k, v[0]+(v[1]-v[0])*k)); t += g
    return L, t
BIG = [(.33, .46, .15), (.52, .40, .85), (.86, .28, .25), (1.19, .20, .75), (1.62, .13, .4)]
# HE IS IN. At first he can't believe it: he laughs to himself. Then he can
# (nobody laughs faster and faster: it is always about five to the second. What grows is the voice, and how much of him is in it)
def breakin():
    L = [(.0, 'gasp', .5, .1, .5)]; a, t = run(.62, 3, (.215, .22), (76, 74), (.05, .12), (.11, .16)); L += a; a, t = run(t+.46, 5, (.208, .215), (84, 88), (.2, .42), (.22, .36)); L += a
    L.append((t+.06, 'gasp', .40, .7, .8)); a, t = run(t+.50, 7, (.202, .208), (102, 124), (.5, .8), (.44, .72)); L += a; L.append((t+.03, 'gasp', .30, 1., 1.)); a, t = run(t+.36, 9, (.198, .202), (142, 184), (.85, 1.), (.78, 1.)); L += a
    L.append((t+.02, 212, 1.25, 1., 1.15)); print('breakin peak at', round(t, 2)); return room(track(L, t+1.5), BIG, 2.6, .34)
save('breakin', breakin(), .97, 1.25)
# you have no coins, do you
def snicker(): L, t = run(.0, 2, (.20, .17), (88, 90), (.05, .1), (.22, .34)); a, t = run(t+.05, 5, (.150, .165), (104, 78), (.25, .1), (.5, .3)); return room(track(L+a, t+.3), [(.27, .25, .2), (.46, .15, .8)], .8, .2)
save('snicker', snicker(), .62)
# in the dark, in no hurry
def dark(): L, t = run(.0, 3, (.52, .48), (58, 60), (.05, .15), (.16, .30)); a, t = run(t+.12, 4, (.44, .40), (64, 72), (.3, .6), (.45, .85)); L += a; L.append((t+.02, 66, .95, .6, .9)); return room(track(L, t+1.2), BIG[:4], 2.4, .42, 1900)
save('darklaugh', dark(), .9)
# here they come
def glee(): L, t = run(.0, 3, (.205, .21), (88, 90), (.1, .35), (.16, .34)); a, t = run(t+.24, 8, (.192, .198), (108, 160), (.5, 1.), (.5, .95)); L += a; L.append((t+.02, 178, .55, 1., 1.)); return room(track(L, t+.8), BIG[:3], 1.6, .3)
save('glee', glee(), .92)
# while you fight: over your shoulder
def taunt(k):
    if k == 0: L, t = run(0, 2, (.24, .26), (92, 84), (.3, .4), (.4, .7))
    if k == 1: L, t = run(0, 4, (.19, .22), (112, 80), (.35, .3), (.45, .6))
    if k == 2: L, t = run(0, 7, (.115, .13), (96, 128), (.05, .2), (.22, .5)); L.append((t, 'gasp', .22, .6, .7)); t += .2
    return room(track(L, t+.4), [(.31, .34, (.1, .9, .3)[k]), (.55, .2, (.9, .1, .8)[k])], 1.2, .32)
for k in range(3): save(f'taunt{k+1}', taunt(k), .8)
# it isn't funny any more, and he does it all the same
def panic(): L = [(a, f, d, e, v) for a, f, d, e, v in ((0, 118, .13, .4, .3), (.17, 126, .12, .5, .5), (.33, 171, .10, .9, .7), (.62, 104, .14, .5, .6), (.74, 188, .09, 1., .8), (.86, 192, .09, 1., .8), (1.13, 96, .2, .3, .45), (1.52, 82, .22, .1, .3))]; return room(track(L, 2.), [(.21, .3, .8)], .9, .25)
save('panic', panic(), .8)
# YOU ARE DEAD. All of it, until he has no air left. The hall laughs with him
def death():
    L, t = run(.25, 3, (.40, .33), (70, 76), (.05, .2), (.13, .24)); a, t = run(t, 4, (.28, .22), (80, 98), (.3, .6), (.32, .6)); L += a; L.append((t, 'gasp', .36, .8, .8)); t += .38; a, t = run(t, 9, (.185, .15), (104, 150), (.75, 1.), (.7, .95)); L += a; L.append((t+.02, 150, .7, 1., 1.)); t += .95; hall = t-1.9
    L.append((t-.1, 'gasp', .4, 1., .9)); t += .32; a, t = run(t, 11, (.145, .165), (158, 104), (1., .8), (1., .8)); L += a; L.append((t, 'gasp', .5, 1., .9)); t += .55; a, t = run(t, 6, (.20, .25), (112, 84), (.6, .35), (.6, .36)); L += a; L.append((t+.1, 'gasp', .7, .5, .7)); t += .95
    a, t = run(t, 3, (.30, .36), (82, 74), (.2, .05), (.26, .16)); L += a; L += [(t+.75, 72, .30, .1, .15), (t+1.15, 66, .5, .0, .13)]; x = track(L, t+2.)
    w = wave.open(sys.argv[2]); h = np.frombuffer(w.readframes(w.getnframes()), '<i2')/32768.; f = np.clip(np.arange(len(h))/(R*2.0), 0, 1)**1.5*np.clip((len(h)-np.arange(len(h)))/(R*1.2), 0, 1); i = int(hall*R); x[:, i:i+len(h)] += h*f*.55; print('death: words fit until', round(t, 2)); return room(x, BIG[:4], 2.2, .3)
save('deathlaugh', death(), .97, 1.2)
# somebody has broken every single one of them. One pair of hands, far away, in no hurry
def claps():
    o = np.zeros((2, int(R*7.4))); t = .1
    for i in range(9):
        q = T(.16); x = filt(rng.normal(0, 1, len(q)), 'band', (620*rng.uniform(.92, 1.1), 2300))*(np.exp(-q/.006)+.35*np.exp(-np.abs(q-.011)/.004)+.10*np.exp(-q/.045)); k = int(t*R); v = .8 if i < 8 else .55; o[0, k:k+len(x)] += x*v; o[1, k:k+len(x)] += x*v*.8; t += .70+rng.uniform(-.025, .025)+(.35 if i == 7 else 0)
    return room(o, BIG[:4], 2.4, .5, 3600)
save('slowclap', claps(), .7)
