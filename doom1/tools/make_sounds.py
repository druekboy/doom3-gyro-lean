#!/usr/bin/env python3
"""Gyro Lean: makes the arrow sounds of classic Doom from nothing but sums. usage: make_sounds.py outdir"""
import sys, wave
import numpy as np
from scipy.signal import butter, sosfilt
R = 44100
rng = np.random.default_rng(666)
def T(s): return np.arange(int(R * s)) / R
def env(t, a, d): return np.minimum(t / a, 1) * np.exp(-np.maximum(t - a, 0) / d)
def filt(x, kind, f, n=2): return sosfilt(butter(n, f, kind, fs=R, output='sos'), x)
def noise(t): return rng.uniform(-1, 1, len(t))
def glide(t, f0, f1, d): return 2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-t / d)) / R
def square(ph, duty=0.5): return np.where((ph / (2 * np.pi)) % 1 < duty, 1., -1.)
def saw(ph): return 2 * ((ph / (2 * np.pi)) % 1) - 1
def click(t): return filt(noise(t), 'high', 2500) * np.exp(-t / 0.004)
def kick(t, top=220, low=52, d=0.09): return np.tanh(2.2 * np.sin(glide(t, top, low, 0.022)) * np.exp(-t / d))
def crush(x, hold, bits): return np.round(np.repeat(x[::hold], hold)[:len(x)] * 2 ** bits) / 2 ** bits
def mix(*parts):
    out = np.zeros(max(int(a * R) + len(x) for a, x in parts))
    for a, x in parts: out[int(a * R):int(a * R) + len(x)] += x
    return out
def save(name, x, peak=0.95, drive=1.0, loop=False):
    x = np.tanh(x * drive); x = x / np.abs(x).max() * peak
    n = min(len(x), 400)
    if not loop: x[-n:] *= np.linspace(1, 0, n)
    with wave.open(f'{sys.argv[1]}/{name}.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype('<i2').tobytes())
# D major, the five notes of it that never fight: D E F# A B, and D again. Whatever you EARN is in it. What you lose isn't (fall, shatter, ulttick, ultend)
SCALE = [0, 2, 4, 7, 9, 12]
D_ = 293.665
def note(root, i): return root * 2 ** (SCALE[i] / 12)

# 1 PUNCH: a boxing glove with a note in it
def punch(f, d=0.075, body=1.):
    t = T(0.26)
    stab = (saw(2*np.pi*f*t) + saw(2*np.pi*f*1.006*t) + 0.7*saw(2*np.pi*f*1.5*t)) / 2.7
    bright = filt(stab, 'low', 7000) * env(t, 0.001, d*0.5) + filt(stab, 'low', 1800) * env(t, 0.001, d)
    return 0.95*kick(t) + 0.75*click(t) + 0.8*body*bright
def lvl(x,p=.9,drive=1.3): x=np.tanh(x*drive); return x/np.abs(x).max()*p
# noise the way old consoles made it: random levels held for a while, the hold is its pitch
def chipnoise(s,f0,f1,d,bits=3):
    t=T(s); f=f1+(f0-f1)*np.exp(-t/d); step=np.floor(np.cumsum(f)/R).astype(int); return np.round(rng.uniform(-1,1,step[-1]+1)*2**bits)[step]/2**bits
def stairs(t,levels,s): return np.ceil(np.clip(np.exp(-t/s),0,1)*levels)/levels   # volume in steps, 4 bit like
f = lambda i: note(D_, i)
def flick(i):
    t=T(.24); g=f(i)*2; h=np.where(t<.03,g,g*2**(7/12)); ph=2*np.pi*np.cumsum(h)/R
    return lvl(punch(f(i),.05,.6)[:len(t)]+.5*crush(square(ph,.25),3,4)*np.where(t<.03,1,np.exp(-(t-.03)/.06)),.8)
# the trill, with the punch under it. tuned to the steps: it ends on their root
def trill(boom=1.,semis=(0,4,7,12,16,19,24),base=D_*2,fast=.042):
    parts=[]
    for k,s in enumerate(semis):
        last=k==len(semis)-1; t=T(.8 if last else .05); g=base*2**(s/12); vib=1+(.012*np.sin(2*np.pi*13*t) if last else 0)
        ph=2*np.pi*np.cumsum(g*vib*np.ones_like(t))/R
        x=square(ph,.25)+.6*square(ph*(1.4983 if last else .5),.5); parts.append((k*fast,.42*crush(x*(np.exp(-t/.27) if last else 1),3,4)))
    e=(len(semis)-1)*fast; t=T(.8)
    snap=filt(noise(t),'band',[900,7000])*np.exp(-t/.1)
    return mix(*parts,(0,.95*boom*kick(t,320,48,.12)),(0,.6*click(t)),(e,1.2*boom*np.tanh(3*np.sin(glide(t,320,42,.05))*np.exp(-t/.26))),(e,.7*boom*snap))
def hiss(kind):
    t=T(.6)
    if kind=='turbo': x=chipnoise(.6,15000,2600,.13)*stairs(t,12,.15)+.22*square(glide(t,1900,300,.12),.25)*stairs(t,8,.09)
    if kind=='coarse': x=chipnoise(.6,8000,900,.12,2)*stairs(t,8,.17)
    if kind=='wind': x=.75*crush(square(glide(t,880,55,.2),.25),5,4)*stairs(t,12,.3)+.45*chipnoise(.6,9000,1200,.14)*stairs(t,8,.09)
    return lvl(x+.4*kick(t,200,60,.05),.72)
def fall(i,k):          # the arrow's own sound backwards down the ladder
    t=T(.15); g=f(5-i)*2; h=np.where(t<.035,g,g*2**(-5/12)); return lvl(.8*crush(square(2*np.pi*np.cumsum(h)/R,.25),4,4)*np.exp(-t/.05)+.6*kick(t,170,50,.04)+.35*chipnoise(.15,6000,1500,.03)*np.exp(-t/.02),.62)

# GROWING: the steps start as a pure punch and every arrow adds more arcade, until the trill takes over
def step(i): return lvl((1-i/5)*lvl(punch(f(i)), .8)[:len(T(.24))] + (i/5+.1)*1.1*flick(i), .6+.05*i)
def kept():
    t = T(.13); return lvl(kick(t, 190, 60, .045) + .3*click(t) + .35*crush(square(2*np.pi*f(5)*2*t, .25), 4, 4)*np.exp(-t/.025), .6)
for i in range(5): save(f'step{i+1}', step(i), .6+.05*i, .3)
save('pop', trill(), .98, 1.5)
save('kept', kept(), .55, .3)
save('hiss', hiss('wind'), .72, .3)
# fall1 to 6 and shatter (one arrow breaks off, all of them) are Drue's pick, stone with the trill's notes inside. They are not made here
#for i in range(6): save(f'fall{i+1}', fall(i, 0), .62, .3)

# THE PLASMA BEAM: a charge that climbs and trembles faster and faster, a roar without a seam, and the power going out
t = T(.52); u = t / .52
ph = 2*np.pi*np.cumsum(70 * 2**(u*3.6))/R; trem = .55 + .45*square(2*np.pi*np.cumsum(14 + 40*u**2)/R)
save('charge', (.6*crush(square(ph, .25)*trem, 4, 4) + .35*saw(ph*.5)*trem + .5*chipnoise(.52, 900, 9000, .4)*u**2) * (.35+.65*u), .8, 1.2)
def seamless(make, s):          # the end runs into the beginning
    n = int(R*s); m = int(R*.06); x = make(T(s+.061)); y = x[:n].copy(); k = np.linspace(0, 1, m); y[:m] = x[:m]*k**.5 + x[n:n+m]*(1-k)**.5; return y
def roar(t):
    saws = sum(saw(2*np.pi*f0*t) for f0 in (55, 55*1.5, 110, 111, 220)) / 3
    return np.tanh(1.8*filt(saws, 'low', 2400)) + .55*chipnoise(len(t)/R, 7000, 7000, 1)[:len(t)] + .3*square(2*np.pi*880*t, .25)*(.5+.5*np.sin(2*np.pi*20*t))
save('beam', seamless(roar, 1.), .75, 1.1, True)
t = T(.9); ph = glide(t, 700, 35, .2)
save('beamend', .7*crush(square(ph, .3), 5, 4)*np.exp(-t/.3) + .5*chipnoise(.9, 9000, 700, .2)*np.exp(-t/.22), .7, 1.2)
# THE MINIGUN'S MOTOR
def motor(t): return filt(.6*saw(2*np.pi*90*t) + .35*square(2*np.pi*180*t, .3) + .3*np.sin(2*np.pi*1080*t)*(.6+.4*saw(2*np.pi*30*t)) + .25*chipnoise(len(t)/R, 5000, 5000, 1)[:len(t)], 'low', 3500)
save('spin', seamless(motor, .5), .6, 1.1, True)
# A TIMED ULT: the arrow that burns out, and the last of them
t = T(.09); save('ulttick', .7*crush(square(2*np.pi*660*t, .25), 4, 4)*np.exp(-t/.02) + .4*click(t) + .3*chipnoise(.09, 6000, 2000, .03)*np.exp(-t/.03), .5)
t = T(.55); ph = glide(t, 520, 60, .13)
save('ultend', .8*crush(square(ph, .3), 4, 4)*np.exp(-t/.18) + .5*kick(t, 200, 45, .12) + .5*chipnoise(.55, 8000, 600, .12)*np.exp(-t/.14), .7, 1.2)
# ALT FIRE IN AN ULT: the flash (a crack, then ringing ears)

# SPENDING THE ARROWS. They are pulled back, whip down into the gun and lock in, each a step higher: the whoosh is
# TAIL seconds long, then comes the blow
TICK = 1/35; TAIL = 4*TICK
def lock(i):
    t = T(.34); g = f(i)*2; e = np.exp(-t/(.05+.012*i))
    body = 1.1*kick(t, 240+35*i, 50, .07) + .6*click(t) + .5*filt(noise(t), 'band', [1200, 5200])*np.exp(-t/.018)
    ring = .5*crush(square(2*np.pi*g*t, .25), 3, 4)*e + .28*crush(square(2*np.pi*g*1.5*t, .5), 3, 4)*np.exp(-t/.03)
    return lvl(body + (.55+.1*i)*ring, 1.)
def whip(s, up):
    t = T(s); u = t/s; return .55*chipnoise(s, 900, 9000, s*2.2)*u**2.4 + .28*crush(square(2*np.pi*np.cumsum(up*.4*2**(u*1.6))/R, .25), 5, 4)*u**3
for i in range(6): save(f'lock{i+1}', mix((0, .5*whip(TAIL, f(i)*2)), (TAIL, lock(i))), .62+.05*i, .5)
# the last one hangs: it climbs and trembles, and stops dead. Then nothing, then the shot
def hang(s):
    t = T(s); u = t/s; ph = 2*np.pi*np.cumsum(f(3)*2**(u*1.6))/R; trem = .6+.4*square(2*np.pi*np.cumsum(12+30*u)/R)
    return (.5*crush(square(ph, .25)*trem, 4, 4) + .3*saw(ph*.5)*trem + .35*chipnoise(s, 1200, 9000, s)*u**2)*(.15+.85*u**1.5)
save('hang', hang(7*TICK), .5, .8)

# AN ULT GOES OFF, one for every number of arrows: a blow that gets deeper, and the trill of the sixth arrow on top,
# as far as the arrows reach. From three on it answers itself
def ult(n):
    t = T(.5+.2*n); deep = 64-5*n; d = .10+.045*n
    boom = np.tanh((2.4+.3*n)*np.sin(glide(t, 260+30*n, deep, .035+.006*n))*np.exp(-t/d))
    crack = click(t) + .8*filt(noise(t), 'band', [700, 6500])*np.exp(-t/(.03+.012*n)) + .5*chipnoise(len(t)/R, 9000, 500, .06+.03*n)[:len(t)]*stairs(t, 10, .05+.03*n)
    parts = [(0, 1.25*boom), (0, .8*crack)]
    semis = [5, 9, 12, 17, 21, 24, 29][:n+1]; fast = .036; start = .03          # (D, from A)
    for echo, loud in enumerate([1, .42, .2][:1+(n > 2)+(n > 4)]):
        for k, s in enumerate(semis):
            last = k == len(semis)-1; L = (.10+.09*n) if last else .045; q = T(L); g = 220*2**(s/12)
            vib = 1+(.014*np.sin(2*np.pi*12*q) if last else 0); ph = 2*np.pi*np.cumsum(g*vib*np.ones_like(q))/R
            x = square(ph, .25) + .5*square(ph*(1.4983 if last else .5), .5)
            parts.append((start+echo*(len(semis)*fast+.10)+k*fast, .40*loud*crush(x*(np.exp(-q/(L*.45)) if last else 1), 3, 4)))
    return mix(*parts)
for n in range(1, 7): save(f'ult{n}', ult(n), .7+.045*n, .9+.08*n)

# someone goes up in colours: one pop after the other, each a step higher
def popup(i):
    s = [0, 4, 7, 9, 12, 16, 19, 24][i]; t = T(.3); g = D_*2*2**(s/12)
    h = np.where(t < .035, g, g*2**(5/12)); ph = 2*np.pi*np.cumsum(h)/R
    return .9*kick(t, 300, 70, .05) + .5*click(t) + .45*crush(square(ph, .25), 3, 4)*np.exp(-np.maximum(t-.035, 0)/.07) + .4*chipnoise(.3, 9000, 1200, .05)*stairs(t, 8, .05)
for i in range(8): save(f'burst{i+1}', popup(i), .62+.03*i, .6)
# a hit
t = T(.08); save('zap', .6*crush(square(glide(t, 1500, 420, .02), .25), 4, 4)*np.exp(-t/.022) + .5*chipnoise(.08, 9000, 3000, .02)*np.exp(-t/.02), .45)

# THE ARCADE WORLD: its tune while a timed ult runs, four bars that run into themselves. D major like the arrows, so
# whatever they and the pops play fits
BPM = 172; STEP = 60/BPM/4
def tone(semi, s, duty=.25, a=.002, d=.12, slide=0.):
    t = T(s); g = 220*2**(semi/12)*2**(slide*np.exp(-t/.02)/12); return square(2*np.pi*np.cumsum(g)/R, duty)*env(t, a, d)
def theme():
    n = int(R*STEP*64); x = np.zeros(n + R)
    def at(k, y, v): i = int(R*STEP*k); x[i:i+len(y)] += y*v
    roots = [-7, -2, 0, -7]                 # D G A D
    arps = [[5,9,12,17], [-2,5,10,14], [0,7,12,16], [5,9,12,17]]
    lead = [(0,24,3),(3,21,1),(4,19,2),(6,21,2),(8,24,2),(10,26,2),(12,24,4), (16,26,3),(19,24,1),(20,21,2),(22,24,2),(24,19,6),(30,14,1),(31,17,1),
            (32,19,3),(35,21,1),(36,24,2),(38,21,2),(40,19,2),(42,24,2),(44,28,4), (48,29,3),(51,26,1),(52,24,2),(54,26,2),(56,29,2),(58,26,1),(59,24,1),(60,21,2),(62,19,2)]
    for k in range(64):
        b = k//16; at(k, crush(tone(arps[b][k%4] + (12 if k%8 > 3 else 0), STEP*.9, .125, d=.05), 3, 4), .20)
        if k%2 == 0:
            t = T(STEP*1.7); g = 110*2**((roots[b] + (12 if k%4 == 2 else 0))/12); at(k, np.round(2*np.abs(saw(2*np.pi*g*t))*7)/7*env(t, .002, .11) - .5*env(t, .002, .11), .75)
        if k%8 == 0 or k%16 == 6: at(k, kick(T(.16), 210, 55, .06), .7)
        if k%8 == 4: at(k, chipnoise(.14, 7000, 2500, .05)*stairs(T(.14), 8, .04) + .4*kick(T(.14), 330, 170, .03), .42)
        if k%2: at(k, chipnoise(.04, 15000, 13000, .02)*stairs(T(.04), 6, .012), .16)
    for k, s, l in lead:
        t = T(STEP*l*.95); g = 220*2**(s/12)*(1+.008*np.sin(2*np.pi*7*t)*np.minimum(t/.12, 1)); at(k, crush(square(2*np.pi*np.cumsum(g)/R, .5 if l > 2 else .25)*env(t, .003, .09*l+.05), 3, 5), .30)
    x[:R] += x[n:n+R]; return x[:n]
save('theme', theme(), .6, .75, True)
# into it and out again
def warp(s, a, b, up):
    t = T(s); u = t/s; g = a*(b/a)**u; q = np.floor(u*18)/18; ph = 2*np.pi*np.cumsum(a*(b/a)**q)/R
    v = (.3+.7*u) if up else np.exp(-t/(s*.45)); return (.55*crush(square(ph, .25), 3, 4) + .3*crush(square(ph*1.5, .5), 3, 4) + .4*chipnoise(s, 1500 if up else 9000, 9000 if up else 700, s*.6)*v)*v
save('warpin', mix((0, warp(.42, 110, 1760, True)), (.40, .9*kick(T(.3), 300, 45, .1))), .7, .9)
save('warpout', warp(.6, 1320, 55, False), .65, .9)


# --- what you earn, and what comes after
def tone(f, s, duty=.25, d=.12): t = T(s); return crush(square(2*np.pi*f*t, duty), 3, 4) * np.exp(-t/d)
def ping(f): t = T(.5); x = tone(f, .06, .5, .3); y = tone(f*1.335, .5, .5, .13); return mix((0, .5*x), (.055, .5*y), (0, .25*click(t)))
def coin(k): return ping(880 * 2 ** (k / 12))
save('coin1', coin(0), .55); save('coin2', coin(2), .55); save('coin3', coin(7), .55)
def bell(f, s=1.1): t = T(s); return sum(np.sin(2*np.pi*f*h*t) * np.exp(-t/(d*s)) * a for h, a, d in ((1, 1, .5), (2.01, .6, .32), (3.02, .4, .2), (5.4, .25, .1)))
# the jackpot: a run up, a held chord that trills, and coins pouring out
run = [(i*.045, .5*tone(587.33*2**(k/12), .12, .25, .09)) for i, k in enumerate((0, 4, 7, 12, 16, 19, 24, 28))]
hold = [(.38 + i*.05, .34*tone(587.33*2**(k/12), .12, .125, .1)) for i, k in enumerate((24, 28, 31, 36)*6)]
pour = [(.42 + i*.055 + rng.uniform(0, .03), .22*ping(rng.choice((880, 988, 1175, 1319, 1480, 1760)))) for i in range(26)]
save('jackpot', mix(*run, *hold, *pour, (.36, .9*kick(T(.6), 300, 45, .2)), (.36, 0.5*bell(1174.7))), .92, 1.3)
# a stage is won
mel = ((0, 0, .1), (.1, 0, .1), (.2, 0, .1), (.3, 0, .28), (.6, 5, .28), (.9, 7, .28), (1.2, 5, .2), (1.4, 7, .1), (1.5, 12, .9)); fan = []          # D, G A, G A D: all of it major
for at, k, l in mel:
    for h, a in ((0, .5), (-5, .34), (-8, .3)): fan.append((at, a*tone(587.33*2**((k+h)/12), l*1.25, .25, l*.9)))
    fan.append((at, .55*crush(square(glide(T(l), 73.42*2**(k/12)*2, 73.42*2**(k/12), .01), .5), 6, 4)*np.exp(-T(l)/.2)))
fan += [(1.5 + i*.06, .2*tone(1174.66*2**(k/12), .14, .125, .1)) for i, k in enumerate((0, 4, 7, 12, 7, 4, 0, 4, 7, 12, 16, 19))]
save('clear', mix(*fan), .85, 1.2)
save('tally', tone(1318, .05, .25, .02), .4); save('stamp', mix((0, kick(T(.5), 260, 40, .16)), (0, .7*click(T(.2))), (.0, .5*bell(784, .5))), .95, 1.6)
# a dragon calls
t = T(1.25); g = 92 * (1 + .9*np.exp(-((t - .28)/.2)**2) - .35*np.clip(t - .5, 0, 1)); ph = 2*np.pi*np.cumsum(g)/R; rough = 1 + .5*np.sin(2*np.pi*31*t) + .3*filt(noise(t), 'low', 60)*6
x = (saw(ph) + .7*saw(ph*1.505) + .5*square(ph*.5)) * rough; x = filt(np.tanh(x*1.5), 'band', [130, 2600]) + .5*filt(noise(t), 'band', [500, 3800])*(.4 + .6*np.exp(-((t - .35)/.25)**2)); save('roar', crush(x*np.minimum(t/.06, 1)*np.exp(-np.maximum(t - .45, 0)/.26), 2, 6), .95, 1.8)
# the plug is pulled: everything it was runs down
t = T(1.5); g = 620*np.exp(-t/.42) + 24; ph = 2*np.pi*np.cumsum(g*(1 + .03*np.sin(2*np.pi*(9 - 5*t)*t)))/R; hum = .4*np.sin(2*np.pi*np.cumsum(118*np.exp(-t/1.1))/R)
save('unplug', crush((.55*saw(ph) + .35*square(ph*1.5, .25) + hum)*np.minimum(1, (1.5 - t)/.5), 4, 5), .8, 1.3)
t = T(.5); save('tube', mix((0, .9*np.sin(glide(t, 15000, 9000, .05))*.12*np.exp(-t/.12)), (0, .8*kick(t, 160, 38, .12)), (0, .55*filt(noise(t), 'high', 3000)*np.exp(-t/.05)), (.03, .18*filt(noise(t), 'high', 5000)*np.exp(-t/.2))), .9, 1.4)
# after it: your own breath and your own heart
def air(s, lo, hi, up): t = T(s); e = np.sin(np.pi*np.clip(t/s, 0, 1)**up)**1.4; n = noise(t); return (filt(n, 'band', [lo, hi])*1.1 + .5*filt(n, 'band', [hi, hi*2.2])*.5) * e * (1 + .12*np.sin(2*np.pi*23*t)*e)
heart = lambda: mix((0, np.sin(glide(T(.2), 74, 42, .04))*np.exp(-T(.2)/.055)), (.17, .7*np.sin(glide(T(.2), 66, 40, .04))*np.exp(-T(.2)/.05)))
def breath(k): return mix((0, .5*air(.62, 420, 1500, .8)), (.74, .8*air(.86, 260, 950, .6)), *[(i*.62 + .05, 1.0*heart()) for i in range(k)])
save('breath1', breath(2), .6); save('breath2', mix((0, breath(3)), (1.72, .8*breath(1))), .6)
# old tubes on a ceiling: the switch, a glass tink for each, one for the one that everybody waits for, and all of them together
def ping(f, s, d): t = T(s); return sum(a*np.sin(2*np.pi*f*r*t)*np.exp(-t/(d/q)) for r, a, q in ((1, 1, 1), (2.76, .55, 1.8), (5.4, .3, 3.2), (8.93, .16, 5)))
def hum(s): t = T(s); return filt(.5*saw(2*np.pi*120*t) + .3*square(2*np.pi*240*t, .3), 'band', [100, 3000])
for i, f in enumerate((2350, 2790, 3130)): t = T(.3); save(f'tink{i+1}', mix((0, .8*ping(f, .3, .05)), (0, .5*click(t)), (.004, .22*hum(.26)*np.exp(-T(.26)/.06))), .7)
t = T(1.1); save('tinklast', mix((0, 1.0*ping(1975, 1.1, .20)), (0, .5*ping(2960, 1.1, .12)), (0, .8*click(T(.1))), (.004, .3*hum(.6)*np.exp(-T(.6)/.15))), .9)
# a blade that slides along another one, SHING, and springs off it, CHING, in a spray of light. Nothing heavy in it
def glass(f, s, d, up=0.): t = T(s); return sum(a*np.sin(glide(t, f*r*(1 - up), f*r, .03) + p)*np.exp(-t/(d/q)) for r, a, q, p in ((1, 1, 1, 0), (1.004, .7, 1.1, 2), (1.53, .55, 1.2, 1), (2.09, .6, 1.5, 3), (2.756, .45, 1.8, .5), (3.62, .35, 2.4, 1.7), (4.35, .25, 3, .9)))
def sweep(s, lo, hi, width=.35):      # noise with a bright band that runs upwards
    t = T(s); n = noise(t); out = np.zeros(len(t)); k = 14
    for i in range(k):
        f = lo*(hi/lo)**(i/(k - 1)); c = i/(k - 1); out += filt(n, 'band', [f*.86, min(f*1.16, 19000)])*np.exp(-((t/s - c*.8 - .08)/(width/2))**2)
    return out
# it bites first: an edge on an edge, all of it in the first few thousandths, then the slide
def edge():
    t = T(.12); x = filt(noise(t), 'high', 6000)*(1.6*np.exp(-t/.0016) + .55*np.exp(-t/.011))
    for f, a in ((5230, .75), (6890, .7), (8350, .6), (10420, .5), (12600, .35)): x += a*np.sin(glide(t, f*1.22, f, .006))*np.exp(-t/.016)
    x += .5*np.sign(np.sin(2*np.pi*3120*t))*np.exp(-t/.004); return x*np.minimum(t/.0002, 1)
t = T(.20); shing = 1.9*sweep(.20, 3400, 13000)*np.minimum(t/.002, 1)*np.exp(-t/.16) + .7*glass(3500, .20, .12, .30)*np.minimum(t/.003, 1)
def ching(f): return 1.05*glass(f, 1.5, .34) + .6*glass(f*1.498, 1.5, .24) + .22*np.sin(2*np.pi*f*2*T(1.5) + 3*np.sin(2*np.pi*11*T(1.5)))*np.exp(-T(1.5)/.25)
ts = T(1.1); splash = filt(noise(ts), 'high', 5200)*(np.exp(-ts/.035) + .16*np.exp(-ts/.20))*(1 + .35*np.sin(2*np.pi*31*ts)) + .35*filt(noise(ts), 'band', [2200, 5200])*np.exp(-ts/.07)
spray = [(.13 + .62*rng.random()**1.6, (.26*rng.random() + .07)*glass(rng.uniform(3500, 7600), .22, .05)) for _ in range(26)]
run = [(.095 + .035*i, .20*square(2*np.pi*f*T(.09), .25)*np.exp(-T(.09)/.03)) for i, f in enumerate((1760, 2217.5, 2637, 3520, 4435, 5274))]
dry = mix((0, 1.7*edge()), (0, shing), (.078, ching(2349)), (.078, .5*edge()), (.078, .8*splash), (.078, .16*kick(T(.12), 300, 110, .03)), *spray, *run)
wet = mix((0, dry), *[(d, g*filt(dry, 'high', 1500)) for d, g in ((.061, .26), (.113, .20), (.187, .14), (.271, .09))]); save('clash', wet, .96, .42)
save('clashup', mix(*[(.16 + .055*i, (.42*square(2*np.pi*f*T(.34), .25) + .5*glass(f*2, .34, .10))*np.exp(-T(.34)/(.05 + .05*(i == 3)))) for i, f in enumerate((1174.7, 1480, 1760, 2349.3))]), .6)
# the pistol's ball: the plunger is pulled, let go; a bumper kicks and rings; the glass; it comes home; it is gone
t = T(.16); save('pinload', mix(*[(.018*i, (.5 + .05*i)*(filt(noise(T(.02)), 'band', [900 + 260*i, 2600 + 420*i])*np.exp(-T(.02)/.004) + .4*np.sin(2*np.pi*(420 + 70*i)*T(.02))*np.exp(-T(.02)/.006))) for i in range(7)]), .7)
t = T(.5); save('pinshoot', mix((0, 1.0*kick(T(.2), 330, 70, .04)), (0, .8*click(T(.05))), (.004, .6*np.sin(glide(t, 260, 1500, .10) + 2.2*np.sin(2*np.pi*47*t)*np.exp(-t/.10))*np.exp(-t/.11)), (.01, .5*sweep(.3, 900, 8000)*np.exp(-T(.3)/.12)), (.02, .25*glass(2100, .45, .10))), .9, 1.2)
t = T(.9); save('pinhit', mix((0, 1.0*kick(T(.14), 380, 90, .028)), (0, .7*click(T(.04))), (.003, .75*glass(1318.5, .9, .24)), (.003, .30*square(2*np.pi*659.3*T(.2), .25)*np.exp(-T(.2)/.045)), (.055, .35*glass(1318.5, .8, .18))), .9, 1.2)
save('pinwall', mix((0, .9*filt(noise(T(.05)), 'band', [1500, 7000])*np.exp(-T(.05)/.004)), (0, .7*glass(1870, .22, .035)), (0, .5*kick(T(.08), 300, 140, .015))), .75)
save('pinback', mix((0, 1.1*kick(T(.2), 260, 60, .05)), (0, .9*click(T(.05))), *[(.07 + .062*i, (.42*square(2*np.pi*f*T(.42), .25) + .45*glass(f*2, .42, .13))*np.exp(-T(.42)/(.06 + .10*(i == 5)))) for i, f in enumerate((659.3, 830.6, 987.8, 1318.5, 1661.2, 1975.5))]), .85)
t = T(.55); save('pinout', mix(*[(.09*i, .5*square(2*np.pi*f*T(.16), .5)*np.exp(-T(.16)/.05)) for i, f in enumerate((415.3, 349.2, 277.2, 196))]), .5)
# the edge of the leak: a fire made of little squares, and a hum under it. It loops
n = int(R*2.4); t = np.arange(n)/R; x = np.zeros(n)
for k in range(230):
    a = rng.integers(0, n); L = int(R*rng.uniform(.004, .035)); f = 2.**rng.uniform(8.6, 12.4); u = np.arange(L)/R; q = np.sign(np.sin(2*np.pi*np.cumsum(f*np.exp(-u*rng.uniform(5, 40)))/R))*np.exp(-u/(L/R*.4))*rng.uniform(.15, 1)**2
    x[(a + np.arange(L)) % n] += q
w = np.round(np.interp(np.arange(n), np.linspace(0, n, 2400, endpoint=False), rng.uniform(-1, 1, 2400), period=n)*4)/4; hum_ = .20*np.sign(np.sin(2*np.pi*55*t))*(.6 + .4*np.sin(2*np.pi*2.5*t)) + .10*np.sign(np.sin(2*np.pi*82.5*t + 1))
y = np.concatenate([.8*x + .30*w*(.6 + .4*np.sin(2*np.pi*5*t/2.4*2)) + hum_]*3); y = filt(filt(y, 'low', 5200), 'high', 45)[n:2*n]; save('leakfire', y, .6, .8, loop=True)
t = T(.7); save('leakin', .9*np.tanh(2*np.sin(glide(t, 60, 340, .5)))*np.minimum(t/.25, 1)*np.exp(-np.maximum(t - .3, 0)/.12) + .5*sweep(.7, 500, 9000), .7)
t = T(.5); save('leakout', .9*np.sign(np.sin(glide(t, 900, 60, .11)))*np.exp(-t/.16) + .4*crush(filt(noise(t), 'band', [600, 5000]), 6, 3)*np.exp(-t/.10), .6)
t = T(.5); save('switch', mix((0, .8*kick(T(.12), 420, 120, .02)), (0, .9*click(T(.1))), (.035, .6*click(T(.1))), (.05, .5*hum(.45)*np.exp(-T(.45)/.12))), .8)
t = T(1.5); e = np.sin(np.pi*np.clip(t/1.5, 0, 1)**.55)**1.3; save('swell', e*(filt(sum(saw(2*np.pi*f*d*t) for f in (110, 220, 277.2, 329.6, 440, 554.4) for d in (.997, 1.004)), 'low', 2600)*.12 + .25*np.sin(2*np.pi*880*t)*e + .35*hum(1.5)), .7)
t = T(.16); save('glitch', crush(filt(noise(t), 'band', [600, 9000])*(chipnoise(.16, 60, 40, .1) > 0)[:len(t)] + .5*square(2*np.pi*97*t, .3), 5, 3)*np.exp(-t/.09), .5)

# --- THE TEAR
# reality rips: threads that give way one after the other, faster and faster, then all of it at once, with a very deep
# breath under it and current on its edges
def threads(s, f0, f1, k=1.6):
    n = int(R*s); x = np.zeros(n + 4000); at = 0.
    while at < s:
        u = at/s; L = int(R*rng.uniform(.0012, .006)); q = np.arange(L)/R
        i = int(at*R); x[i:i+L] += rng.uniform(-1, 1, L)*np.exp(-q/(.0009+.0018*rng.random()))*rng.uniform(.3, 1)*(.35+.65*u)
        at += rng.exponential(1/(f0*(f1/f0)**(u**k)))
    return x[:n]
def current(s, base=58.27, wild=1.):
    t = T(s); w = np.cumsum(filt(noise(t), 'low', 9)); w = w/np.abs(w).max(); ph = 2*np.pi*np.cumsum(base*(1+.02*wild*w))/R
    gate = (np.repeat(rng.random(int(s*46)+2), R//46)[:len(t)] > .52).astype(float); gate = filt(gate, 'low', 300)
    x = np.tanh(3*saw(ph) + 2*saw(ph*2.01)); return filt(x, 'high', 700)*gate*.6 + filt(x, 'low', 420)*.5
t = T(3.4)
a = filt(threads(.62, 60, 900), 'band', [700, 9000]); b = filt(threads(1.05, 2600, 5200, .5), 'band', [350, 7500])
fall = np.exp(-np.maximum(T(1.05)-.25, 0)/.28)
deep = np.tanh(2.6*np.sin(glide(t, 120, 27, .16))*np.exp(-t/.8))
groan = filt(np.tanh(2.5*saw(2*np.pi*np.cumsum(41*(1+.7*np.exp(-((t-.25)/.28)**2)))/R)*(1+.5*np.sin(2*np.pi*27*t))), 'band', [60, 900])*np.minimum(t/.05, 1)*np.exp(-np.maximum(t-.5, 0)/.5)
glass = sum(np.where(t > d, np.sin(2*np.pi*f0*(t-d))*np.exp(-np.maximum(t-d, 0)/.12), 0)*.10 for d, f0 in zip(rng.uniform(.1, 1.1, 16), rng.uniform(1900, 6800, 16)))
arc = current(3.4)*np.minimum(t/.1, 1)*np.exp(-np.maximum(t-.5, 0)/.75)
save('rip', mix((0, .9*a*np.linspace(.4, 1, len(a))), (.60, 1.5*b*fall), (.60, 1.35*deep), (.60, .75*groan), (.64, glass*1.2), (.60, .42*arc), (.60, .55*crush(chipnoise(1.4, 9000, 240, .35), 3, 3)*np.exp(-T(1.4)/.3))), .97, 1.5)
# it stays open: a throat, a transformer, and air going the wrong way
def throat(t):
    n = len(t)/R; b1 = 41.2; x = .5*np.sin(2*np.pi*b1*t) + .35*np.sin(2*np.pi*b1*1.5*t+np.sin(2*np.pi*.25*t)*2) + .22*filt(saw(2*np.pi*b1*2*t), 'low', 300)*(.6+.4*np.sin(2*np.pi*.5*t))
    air_ = filt(noise(t), 'band', [180, 900])*(.5+.35*np.sin(2*np.pi*.25*t+1)); c = current(n)*.22*(.5+.5*np.sin(2*np.pi*.75*t)); return x + .6*air_ + c
save('tearhum', seamless(throat, 4.), .7, 1.1, True)
for i in range(3):
    s = .28+.1*i; q = T(s); save(f'tearzap{i+1}', (crush(current(s, 90+40*i, 3), 3, 4) + .8*filt(threads(s, 300, 1800), 'high', 1500) + .4*crush(square(glide(q, 1900+500*i, 200, .06), .25), 4, 3)*np.exp(-q/.05))*np.exp(-q/(s*.35)), .6, 1.4)
# the light goes: relays, and the hum of the lamps running down
t = T(1.8); g = 100*np.exp(-t/2.2); lamp = filt(np.tanh(4*np.sin(2*np.pi*np.cumsum(g)/R)), 'band', [90, 2200])*(np.exp(-t/.5)); hits = [(d, .9*kick(T(.12), 900, 90, .02)+.8*click(T(.12))) for d in (0, .11, .17, .38, .71)]
save('brown', mix((0, .5*lamp), *hits), .8, 1.3)
# a switch with nothing behind it
q = T(.22); save('deadsw', .8*filt(noise(q), 'band', [900, 3200])*np.exp(-q/.006) + .7*np.sin(glide(q, 210, 95, .02))*np.exp(-q/.03) + .25*np.where(q > .06, np.sin(2*np.pi*140*q)*np.exp(-np.maximum(q-.06, 0)/.03), 0), .6, 1.2)
# you go through
t = T(1.9); u = np.clip(t/1.1, 0, 1); suck = filt(noise(t), 'band', [300, 5000])*u**3*(t < 1.1) + .8*crush(square(2*np.pi*np.cumsum(90*2**(5*u**2))/R, .25), 3, 4)*u**2*(t < 1.1)
save('tearin', mix((0, .7*suck), (1.1, 1.3*kick(T(.8), 420, 30, .25)), (1.1, .8*filt(noise(T(.7)), 'high', 1200)*np.exp(-T(.7)/.12))), .95, 1.4)

# --- THE SWARM AND "CONTINUE?"
# one of them comes through: a small hole opens
t = T(.42); save('door', .55*crush(square(2*np.pi*np.cumsum(130*2**(2.6*np.minimum(t/.2, 1)))/R, .25), 3, 4)*np.exp(-np.maximum(t-.16, 0)/.07) + .5*chipnoise(.42, 700, 7000, .12)*np.minimum(t/.1, 1)*np.exp(-np.maximum(t-.14, 0)/.07) + .7*kick(t, 260, 50, .07), .7, 1.3)
# the count: a clock that hates you
q = T(.5); save('count', .8*np.sin(glide(q, 180, 58, .03))*np.exp(-q/.10) + .45*crush(square(2*np.pi*466*q, .25), 4, 4)*np.exp(-q/.045) + .3*click(q) + .18*np.sin(2*np.pi*932*q)*np.exp(-q/.16), .8, 1.3)
save('countno', mix((0, .7*crush(square(2*np.pi*98*T(.22), .4), 4, 4)*np.exp(-T(.22)/.2)), (.26, .8*crush(square(2*np.pi*73*T(.5), .4), 4, 4)*np.exp(-T(.5)/.25)), (0, .5*kick(T(.3), 200, 50, .1))), .8, 1.3)
# a coin: it falls, hits the edge of the slot, rolls down inside, and something in there catches it
def ting(f, s=.5, d=.13): q = T(s); return sum(np.sin(2*np.pi*f*h*q)*a*np.exp(-q/(d/h**.6)) for h, a in ((1, .7), (2.42, .5), (3.9, .35), (5.6, .2))) + .3*click(q)
roll = [(.34+.035*i+.004*i*i*.3, .16*ting(rng.uniform(2300, 2900), .1, .03)) for i in range(9)]
save('coinin', mix((0, .9*ting(3150)), (.19, .45*ting(2850, .3, .08)), *roll, (.76, 1.0*kick(T(.2), 700, 90, .035)), (.76, .8*filt(noise(T(.08)), 'band', [800, 4000])*np.exp(-T(.08)/.01)), (.83, .5*kick(T(.12), 400, 120, .03))), .85, 1.2)
save('credit', mix((0, .5*tone(987.8, .09, .25, .2)), (.09, .5*tone(1318.5, .09, .25, .2)), (.18, .6*tone(1975.5, .6, .25, .2)), (.18, .3*tone(1318.5, .6, .125, .2)), (.18, .35*bell(1975.5, .8))), .8, 1.1)
# life comes back into him, from the chin up
t = T(1.5); u = np.clip(t/1.05, 0, 1); steps_ = np.floor(u*21)/21; g = 98*2**(3.2*steps_)
save('revive', (.5*crush(square(2*np.pi*np.cumsum(g)/R, .25), 3, 4) + .35*crush(square(2*np.pi*np.cumsum(g*1.4983)/R, .5), 3, 4) + .35*chipnoise(1.5, 500, 9000, 1.)*u**2)*(.25+.75*u)*np.where(t < 1.05, 1, np.exp(-(t-1.05)/.12)) + mix((1.05, 1.1*kick(T(.44), 380, 42, .15)), (0, np.zeros(len(t))))[:len(t)], .85, 1.3)

# the last door: a slab hits the ground, a bolt goes through it. And the bolt again, back out
q = T(.9); slab = np.tanh(2.4*np.sin(glide(q, 120, 34, .05))*np.exp(-q/.16)) + .5*filt(noise(q), 'low', 900)*np.exp(-q/.07); bolt = lambda f: mix((0, .8*filt(noise(T(.3)), 'band', [700, 2600])*np.exp(-T(.3)/.016)), (0, .6*np.sin(glide(T(.3), f, f*.55, .02))*np.exp(-T(.3)/.07)), (0, .2*np.sin(2*np.pi*f*5.4*T(.3))*np.exp(-T(.3)/.05)))
save('doorlock', mix((0, .8*slab), (.34, .7*bolt(300)), (.47, 1.*bolt(210))), .9, 1.3)
save('doorfree', mix((0, .8*bolt(230)), (.12, 1.*bolt(330))), .7, 1.2)

# --- BACK THROUGH TIME
# it surges through him: a heart that starts, and starts running, under a chord that opens
t = T(2.1); beats = [0, .5, .86, 1.12, 1.31, 1.45, 1.56]; hb = [(b, (.8+.1*i)*mix((0, np.tanh(2.2*np.sin(glide(T(.3), 110, 40, .03))*np.exp(-T(.3)/.09))), (.09, .5*np.tanh(2*np.sin(glide(T(.2), 90, 44, .03))*np.exp(-T(.2)/.06))))) for i, b in enumerate(beats)]
chord = sum(crush(square(2*np.pi*110*2**(s/12)*t*(1+.002*k), .25+.05*k), 4, 4) for k, s in enumerate((0, 7, 12, 15, 19, 24))) / 6; open_ = np.clip(t/1.6, 0, 1)**2.2
save('surge', mix(*hb, (0, .8*filt(chord, 'low', 3800)*open_*np.where(t < 1.62, 1, np.exp(-(t-1.62)/.16))), (0, .3*chipnoise(2.1, 800, 9000, 1.6)*open_*(t < 1.62)), (1.62, 1.1*kick(T(.48), 360, 34, .2)), (1.62, .5*filt(noise(T(.4)), 'high', 1500)*np.exp(-T(.4)/.07))), .9, 1.4)
# time runs backwards: everything that ever rang, the wrong way round. It swells, races, and stops dead
def backwards(s):
    n = int(R*s); x = np.zeros(n+R)
    k = 0.; i = 0
    while k < s-.05:
        u = k/s; fast = .30-.255*np.sin(np.pi*min(u*1.12, 1)); L = max(.09, fast*1.7); q = T(L)
        g = 220*2**([0, 12, 7, 15, 3, 19, 10, 24][i % 8]/12)*(1+.9*np.sin(np.pi*u)); hit = (.6*crush(square(2*np.pi*g*q, .25), 3, 4) + .5*np.sin(glide(q, 170, 50, .04)))*np.exp(-q/(L*.3)); hit = hit[::-1]
        a = int(R*k); x[a:a+len(hit)] += hit*(.35+.5*np.sin(np.pi*u)); k += fast; i += 1
    t = T(s); u = t/s; bow = np.sin(np.pi*np.clip(u*1.08, 0, 1)); wind = filt(noise(t), 'band', [250, 4500])*bow**1.5; g = 180*2**(3.4*bow); tape = crush(saw(2*np.pi*np.cumsum(g*(1+.02*np.sin(2*np.pi*9*t)))/R), 3, 4)*bow**2
    return x[:n]*.75 + .55*wind + .16*tape
bw = backwards(5.2); save('backwards', mix((0, bw), (5.05, .9*kick(T(.5), 200, 40, .14))), .85, 1.2)
# born again: one deep breath in, and something new in your hands
t = T(1.9); save('reborn', mix((0, .8*air(.8, 380, 1700, .7)[::1]), (.62, .9*np.tanh(2*np.sin(glide(T(1.2), 130, 36, .1))*np.exp(-T(1.2)/.35))), (.62, .5*np.concatenate([.35*crush(square(2*np.pi*440*2**(s/12)*T(.07), .25), 3, 4) for s in (0, 7, 12, 15, 19, 24)] + [.35*crush(square(2*np.pi*440*4*T(.7), .25), 3, 4)*np.exp(-T(.7)/.2)])), (.62, .35*current(.8, 70)*np.exp(-T(.8)/.25))), .8, 1.2)

# --- THE COINS OF "CONTINUE?": they fall, they bounce, they roll to rest; somebody gives them; you close your hand
# off the thumb: a nail on silver, and it hums while it turns
q = T(.62); save('coinflick', (.8*ting(3300, .62, .16)[:len(q)]*(.72+.28*np.sign(np.sin(2*np.pi*21*q))) + .35*filt(noise(q), 'high', 3000)*np.exp(-q/.006)), .6, 1.)
for i, f0 in enumerate((2650, 3050, 3480)): save(f'coinhit{i+1}', ting(f0, .34, .09) + .25*ting(f0*1.37, .34, .04), .6, .8)
q = T(.16); save('cointake', .6*ting(2300, .16, .03) + .5*filt(noise(q), 'band', [500, 2500])*np.exp(-q/.02), .5)
t = T(2.4); warm = sum(np.sin(2*np.pi*f*t*(1+.0012*k))*np.exp(-np.maximum(t-.05*k, 0)/(1.1-.12*k))*np.minimum(np.maximum(t-.05*k, 0)/.03, 1)*a for k, (f, a) in enumerate(((523.25, .6), (659.26, .5), (783.99, .45), (1046.5, .35), (1318.5, .25)))); save('gift', warm + .12*filt(noise(t), 'band', [2000, 6000])*np.exp(-t/.5), .5, .6)

# --- TWO JOLTS AND AN ENGINE. A shock that goes through him and dies; a harder one, a gasp, and it dies too; the third one
# catches: stroke after stroke, closer and closer, until it runs
def shock(k):
    q = T(.9); return .9*np.tanh((2+k)*np.sin(glide(q, 150+60*k, 38, .04))*np.exp(-q/(.12+.06*k))) + .5*current(.9, 80+30*k, 2)*np.exp(-q/(.10+.08*k)) + .35*crush(square(glide(q, 300*2**k, 90, .18), .25), 3, 4)*np.exp(-q/(.12+.1*k)) + .4*click(q)
save('jolt1', mix((0, shock(0)), (.34, .35*np.sin(glide(T(.3), 70, 40, .04))*np.exp(-T(.3)/.07))), .85, 1.2)
q = T(.9); gasp = filt(noise(q), 'band', [500, 3200])*np.sin(np.pi*np.clip(q/.75, 0, 1)**.7)**1.6; down = T(.8)
save('jolt2', mix((0, shock(1)), (.31, .8*shock(1)), (.36, .55*gasp), (1.0, .4*crush(square(2*np.pi*np.cumsum(330*2**(-2.2*down/.8))/R, .25), 3, 4)*np.exp(-down/.35))), .95, 1.3)
def chug(k):          # one stroke of an engine that wants to run
    q = T(.34); f0 = 46+5*k; thump = np.tanh(2.6*np.sin(glide(q, 190, f0, .03))*np.exp(-q/.085)); putt = filt(saw(2*np.pi*f0*2*q)*(1+.6*square(2*np.pi*(26+4*k)*q)), 'low', 700+260*k)*np.exp(-q/.10); air_ = filt(noise(q), 'band', [300, 2200+500*k])*np.exp(-np.abs(q-.05)/.05)
    return thump + .75*putt + .45*air_
st = [x/35 for x in (0, 17, 31, 42, 51, 58, 64, 69)]; t = T(2.75); o = np.clip((t-.6)/1.45, 0, 1)**2; ch = sum(crush(square(2*np.pi*110*2**(s/12)*t*(1+.002*k), .25+.05*k), 4, 4) for k, s in enumerate((0, 7, 12, 15, 19, 24)))/6; end = 72/35
save('surge', mix(*[(a, (.65+.07*k)*chug(k)) for k, a in enumerate(st)], *[(a, .18*crush(square(2*np.pi*note(220, min(k, 5))*2*T(.12), .25), 3, 4)*np.exp(-T(.12)/.05)) for k, a in enumerate(st)], (0, .75*filt(ch, 'low', 4200)*o*np.where(t < end, 1, np.exp(-(t-end)/.16))), (0, .3*chipnoise(2.75, 800, 9000, 1.6)*o*(t < end)), (end, 1.1*kick(T(.6), 360, 34, .22)), (end, .5*filt(noise(T(.4)), 'high', 1500)*np.exp(-T(.4)/.07))), .95, 1.4)

# the row pulls a new arrow round and in: a magnet's hum that climbs, and the clack when it holds
def turn(i):
    s = 5/35; t = T(s); u = t/s; base = note(146.83, i)
    hum = crush(square(2*np.pi*np.cumsum(base*(1+2.2*u**3))/R, .3), 3, 4)*u**1.6 + .35*filt(noise(t), 'band', (900, 4200))*u**3
    ring = lambda s: sum(np.sin(2*np.pi*note(293.665, i)*h*T(s))*np.exp(-T(s)/d)*a for h, d, a in ((4, .06, .5), (6.7, .035, .4), (10.9, .018, .3)))
    return mix((0, .4*hum), (s, ring(.22)), (s, .8*click(T(.05))), (s, .7*kick(T(.14), 340, 100, .03)))
for i in range(5): save(f'turn{i+1}', turn(i), .65, .9)

# the machine has no voice. Its words clatter onto the screen: digits, letters, a word that lands, and a laugh
def blip(i):
    t = T(.055); f0 = [150, 178, 134, 200][i]
    return .8*crush(square(glide(t, f0*1.5, f0, .008), .25), 4, 3)*env(t, .002, .016) + .25*crush(square(2*np.pi*f0*4.02*t, .5), 4, 3)*np.exp(-t/.008) + .2*click(t)
for i in range(4): save(f'talk{i+1}', blip(i), .55, .9)
t = T(.03); save('talkbit', .6*crush(square(2*np.pi*1480*t, .5), 4, 3)*np.exp(-t/.004) + .4*click(t), .3)
t = T(.34); save('talkhit', .9*kick(t, 260, 44, .09) + .55*crush(saw(glide(t, 190, 62, .05)), 6, 3)*np.exp(-t/.08) + .4*chipnoise(.34, 7000, 500, .05)*np.exp(-t/.05), .85, 1.4)
def ha(k):
    t = T(.17); f0 = 150*2**(-k/12); s = saw(2*np.pi*np.cumsum(f0*(1.25-.6*t/.17))/R) + .5*square(2*np.pi*f0*.5*t, .3)
    body = filt(s, 'band', (520, 980)) + .7*filt(s, 'band', (1500, 2300)) + .5*filt(s, 'low', 260)
    breath = filt(noise(t), 'band', (900, 3500))*np.exp(-t/.018)
    return crush(np.tanh(1.6*(body*np.clip((t-.012)/.012, 0, 1)*np.exp(-t/.07) + .8*breath)), 5, 4)
for i, k in enumerate((0, 2, 4, 7)): save(f'talkha{i+1}', ha(k), .75, 1.2)

# ---- how a computer laughs. A stuck sound stutters, stumbles, finds a rhythm; then a hall full of machines answers in it
def reverb(x, s=1.6, wet=.5, lp=3200):
    n = int(R*s); ir = rng.normal(0, 1, n)*np.exp(-np.arange(n)/(R*s/5.5)); ir = filt(ir, 'low', lp); ir /= np.sqrt((ir**2).sum()); m = len(x)+n; y = np.fft.irfft(np.fft.rfft(x, m)*np.fft.rfft(ir, m), m); return np.pad(x, (0, n))+wet*y
def hanglaugh():
    t = T(.036); grain = crush(np.sin(2*np.pi*196*t)*.5+saw(2*np.pi*98*t)*.6+.35*noise(t), 5, 4)*np.clip(np.minimum(t, .036-t)/.002, 0, 1)
    out = np.zeros(int(R*8.4)); at = 0.
    def put(x, a, g): i = int(a*R); out[i:i+len(x)] += x[:max(0, len(out)-i)]*g
    while at < 1.5: put(grain, at, .75); at += .0405                                      # it hangs
    for k, d in enumerate((.05, .05, .13, .05, .19, .05, .05, .24, .11, .28)): put(grain, at, .75); at += d         # it stumbles
    beats, g = [], []
    for bar in range(3):                                                                    # ha ha ha ha ha HAA
        for k, (d, v) in enumerate(((.17, .8), (.17, .9), (.17, 1.), (.17, .95), (.17, 1.), (.52, 1.3))): beats.append((at, v, k, bar)); at += d*(1-.05*bar)
    for a, v, k, bar in beats:
        rate = 1.10-.045*k; n = 3 if k < 5 else 7
        for j in range(n): put(np.interp(np.arange(0, len(grain)-1, rate), np.arange(len(grain)), grain), a+j*.034, v*(.9-.05*j)*(.85 if bar else .7))
    end = at; tune = (0, -1, -2, -3, -5, -8)
    for m in range(46):                                                                     # the hall
        root = 440*2**(rng.integers(-7, 8)/12)/rng.choice((4, 8, 8, 16)); late = rng.uniform(0, .05); g_ = rng.uniform(.25, 1)/7.; du = rng.choice((.5, .25, .125)); on = rng.choice((0, 1, 1))
        for a, v, k, bar in beats:
            if bar < on: continue
            q = T(.15 if k < 5 else .46); f_ = root*2**(tune[k]/12); put(crush(square(glide(q, f_*1.06, f_*.94, .05), du), 6, 3)*env(q, .004, .06 if k < 5 else .2), a+late, g_*v*(.5+.35*bar))
    for a, v, k, bar in beats:
        q = T(.4); put(np.tanh(2*np.sin(glide(q, 92-5*k, 34, .09)))*np.exp(-q/.13), a, (.25+.34*bar)*v)
    out = out[:int(end*R)-int(.16*R)]; y = reverb(out, 2.4, .55, 2600); y[len(out):] *= np.exp(-np.arange(len(y)-len(out))/(R*.10)); return y[:len(out)+int(.5*R)]          # cut off in the middle
save('hanglaugh', hanglaugh(), .97, 1.5)
def blast():
    t = T(5.); x = 1.3*np.tanh(3*np.sin(glide(t, 130, 23, .16))*np.exp(-t/.75))+.9*filt(noise(t), 'low', 420)*np.exp(-t/.55)+.5*filt(noise(t), 'band', (300, 2400))*np.exp(-t/.09)+.4*chipnoise(5., 6000, 300, .35)[:len(t)]*np.exp(-t/.4)
    for k in range(60): a = int(R*(.25+rng.exponential(.9))); q = T(.05); f_ = 220*2**(rng.choice(SCALE)/12)*rng.choice((1, 2, 4)); y = crush(square(2*np.pi*f_*q, .25), 4, 3)*np.exp(-q/.02)*rng.uniform(.05, .22); x[a:a+len(y)] += y[:max(0, len(x)-a)]
    return filt(reverb(x, 2.2, .5, 900), 'low', 2600)
save('blast', blast(), .98, 1.7)
t = T(4.); h = sum(np.sin(2*np.pi*60*k*t+rng.uniform(0, 6))*a for k, a in ((1, .5), (2, 1.), (3, .25), (4, .45), (6, .2), (10, .1)))*(1+.10*np.sin(2*np.pi*.5*t))+.16*filt(noise(t), 'low', 500); save('hallhum', h, .5, .6, True)
def creak(s=1.1):
    t = T(s); f_ = 210+170*(t/s)**2+30*np.sin(t*23); x = np.zeros_like(t); ph = np.cumsum(f_*(.10+.12*rng.random(len(t))))/R; hit = np.diff(np.floor(ph), prepend=0) > 0; x[hit] = rng.uniform(.4, 1, hit.sum()); return filt(np.convolve(x, np.exp(-np.arange(900)/140)*np.sin(np.arange(900)*2*np.pi*640/R))[:len(t)], 'band', (300, 4200))*np.sin(np.pi*t/s)**.6
save('press', creak(), .6, 1.2)
def crawl():
    t = T(.75); x = .7*np.sin(glide(t, 60, 210, .3)+3*np.sin(2*np.pi*31*t))*np.sin(np.pi*np.minimum(t/.75, 1))**.7+.5*filt(noise(t), 'band', (260, 1300))*np.sin(np.pi*t/.75)**2
    for k in range(14): a = int(R*(.18+.036*k)); q = T(.03); y = crush(square(2*np.pi*(180*2**(k/7))*q, .5), 4, 3)*np.exp(-q/.012)*.45; x[a:a+len(y)] += y
    return x
save('crawl', crawl(), .7, 1.1)
def shardy(s, n, lo, hi):
    x = np.zeros(int(R*s)); q = T(.05); x[:len(q)] += noise(q)*np.exp(-q/.012)*1.1
    for k in range(n): a = int(R*min(s-.1, rng.exponential(s*.2))); y = T(.12); f_ = rng.uniform(lo, hi); y = np.sin(2*np.pi*f_*y)*np.exp(-y/rng.uniform(.008, .04))*rng.uniform(.1, .5); x[a:a+len(y)] += y[:max(0, len(x)-a)]
    return x
save('glassbreak', shardy(.9, 46, 1900, 7200), .7, 1.1)
def crash(k):
    s = .9; t = T(s); x = kick(t, 150-20*k, 40, .12)*1.1+.9*filt(noise(t), 'band', (120, 1500))*np.exp(-t/.10); q = shardy(s, 18, 900, 5200); x += .35*q[:len(x)]
    for j in range(5): a = int(R*rng.uniform(.03, .4)); y = T(.09); y = filt(noise(y), 'band', (300, 900))*np.exp(-y/.02)*rng.uniform(.4, .9); x[a:a+len(y)] += y
    return x
for k in range(3): save(f'topple{k+1}', crash(k), .85, 1.3)
def foot(k): t = T(.20); return .9*np.sin(glide(t, 130+12*k, 58, .02))*np.exp(-t/.035)+.55*filt(noise(t), 'band', (700+90*k, 2600))*np.exp(-t/.018)+.18*filt(noise(t), 'band', (2500, 6000))*np.exp(-np.maximum(t-.03, 0)/.03)*(t > .03)
for k in range(4): save(f'foot{k+1}', reverb(foot(k), .8, .35, 2200), .45, .9)
t = T(1.3); save('sheet', filt(noise(t), 'band', (500, 3600))*np.sin(np.pi*np.clip(t/1.3, 0, 1))**.8*(1+.5*np.sin(2*np.pi*7*t)), .5, .8)
t = T(1.1); save('screensoff', .8*np.sin(glide(t, 900, 30, .16))*np.exp(-t/.35)+.6*kick(t, 200, 40, .2)+.3*filt(noise(t), 'high', 3000)*np.exp(-t/.05), .8, 1.1)
t = T(.16); save('monclick', .9*click(t)+.5*np.sin(glide(t, 2400, 180, .02))*np.exp(-t/.03), .7)
t = T(2.6); u = t/2.6; save('starlight', reverb(sum(np.sin(2*np.pi*f_*t+k)*a for k, (f_, a) in enumerate(((261.6, .5), (392, .5), (523.3, .4), (659.3, .32), (784, .25), (1046.5, .14))))*np.sin(np.pi*u)**.8*(1+.08*np.sin(2*np.pi*5*t)), 1.8, .5, 5000), .5, .6)

# --- A MACHINE THAT COMES BACK TO LIFE. A relay, a motor that spins up from nothing, something that charges with a whine, and
# then it hits. With every coin more of it, and it holds less and less still
def spinup(s, f0, f1, d, rough):          # the motor: its own blades, its bearing, the mains
    q = T(s); g = f1+(f0-f1)*np.exp(-q/d); ph = 2*np.pi*np.cumsum(g*(1+rough*.03*np.sin(2*np.pi*7.3*q)*np.sin(2*np.pi*1.9*q)))/R
    return filt(.5*saw(ph)+.35*square(ph*2, .3)+.25*np.sin(ph*7.02)*(.6+.4*np.sin(ph))+.35*np.sin(ph*.5), 'low', 700+g.max()*9)*np.minimum(q/.12, 1)*(.35+.65*g/g.max())
def whine(s, f0, f1): q = T(s); u = q/s; ph = 2*np.pi*np.cumsum(f0*(f1/f0)**(u**.7))/R; return (.6*np.sin(ph)+.25*np.sin(ph*1.503)+.15*square(ph*.5))*u**1.2*np.minimum(1, (s-q)/.012)
def relay(): q = T(.4); return mix((0, .9*filt(noise(q), 'band', [500, 2400])*np.exp(-q/.012)), (.02, .7*np.sin(glide(q, 170, 70, .02))*np.exp(-q/.05)), (.05, .3*filt(noise(q), 'band', [1800, 5200])*np.exp(-q/.008)))
fade = lambda x, s: x*np.minimum(1, (len(x)/R-T(len(x)/R)[:len(x)])/s)
save('power1', mix((0, .9*relay()), (.12, fade(.55*spinup(3.2, 5, 62, .7, .4), 1.2)), (.35, .26*whine(1.13, 260, 2600)), (52/35, .95*shock(0)), (64/35, .55*shock(0))), .92, 1.4)
save('power2', mix((0, 1.*relay()), (.05, fade(.6*spinup(4.3, 62, 128, .6, 1.), 1.)), (.1, .32*whine(1.04, 420, 5200)), (40/35, .9*shock(1)), (52/35, .8*shock(1)), (62/35, 1.*shock(1)), (1.9, .3*fade(current(2.2, 140, 3), .8))), .95, 1.5)
q = T(7.6); u = q/7.6; g = 90*2**(3.1*u**1.5); ph = 2*np.pi*np.cumsum(g*(1+.05*u*np.sin(2*np.pi*(5+9*u)*q)))/R
run_ = filt(.5*saw(ph)+.3*square(ph*2, .3)+.3*np.sin(ph*5.01), 'low', 5200)*(.18+.82*u**1.3); ch = sum(crush(square(2*np.pi*110*2**((s+5*u**2)/12)*q*(1+.002*k), .25+.05*k), 4, 4) for k, s in enumerate((0, 7, 12, 16, 19, 24)))/6
save('power3', mix((0, .7*run_), (0, .5*filt(ch, 'low', 4200)*u**2.2), (2., .42*whine(5.6, 300, 6800)), (0, .35*chipnoise(7.6, 700, 9000, 6.)*u**2.6)), .9, 1.5)
def humming(f0, rough):
    def make(q): ph = 2*np.pi*f0*q; w = 1+rough*(.35*np.sin(2*np.pi*1.5*q)*np.sin(2*np.pi*4*q)); return filt((.5*saw(ph)+.35*square(ph*2, .3)+.25*np.sin(ph*7)+.35*np.sin(ph*.5))*w, 'low', 700+f0*9)+rough*.10*filt(noise(q), 'high', 3000)*(np.sin(2*np.pi*13*q) > .7)
    return make
save('hum1', seamless(humming(62, .3), 2.), .5, .9, True); save('hum2', seamless(humming(128, 1.), 2.), .55, 1.1, True)
# a boot in it
q = T(.11); save('blip', (.7*crush(square(glide(q, 420, 980, .03), .25), 4, 4)+.3*np.sin(glide(q, 210, 490, .03)))*np.exp(-q/.028)*np.minimum(q/.002, 1), .5, .9)
# --- THREE OLD GAMES: a shot, a hit, a bump, the end, the start, and no
q = T(.16); save('gshot', crush(square(glide(q, 1500, 260, .05), .25), 4, 3)*np.exp(-q/.06), .5, .8)
save('gboom', (.8*chipnoise(.24, 5200, 500, .07)+.4*crush(square(glide(T(.24), 300, 70, .05), .5), 4, 3))*np.exp(-T(.24)/.07), .55, 1.)
q = T(.07); save('gbump', crush(square(2*np.pi*440*q, .5), 4, 3)*np.exp(-q/.03), .45, .8)
save('gover', mix(*[(i*.16, .6*tone(f_, .2, .25, .13)) for i, f_ in enumerate((392, 330, 262, 196))]), .55, .9)
save('gstart', mix(*[(i*.09, .6*tone(f_, .14, .25, .09)) for i, f_ in enumerate((262, 330, 392, 523))]), .5, .9)
q = T(.34); save('gnope', filt(crush(square(2*np.pi*92*q, .5), 4, 3)*(np.sin(2*np.pi*11*q) > -.2), 'low', 2600)*np.minimum(1, (.34-q)/.03), .6, 1.2)
# --- THE MACHINE UNDER THE CLOTH: a tube that tries, a tube that has it, two dragons in a small speaker, steps, a sword, a cord, and she
q = T(.30); save('tubetick', mix((0, .9*filt(noise(T(.05)), 'band', [1200, 5200])*np.exp(-T(.05)/.005)), (.004, .5*np.sin(glide(q, 340, 120, .02))*np.exp(-q/.03)), (.02, .30*filt(saw(2*np.pi*100*q)+.5*square(2*np.pi*200*q, .2), 'band', [180, 2600])*np.exp(-q/.07)*(np.sin(2*np.pi*21*q) > -.3))), .6, 1.)
q = T(2.2); save('tubeon', mix((0, 1.*relay()), (.01, .8*np.sin(glide(q, 210, 50, .06))*(1+.4*np.sin(2*np.pi*50*q))*np.exp(-q/.22)), (.03, .30*filt(saw(2*np.pi*100*q), 'low', 1500)*np.exp(-q/.5)), (.05, .10*np.sin(glide(q, 1200, 7400, .35))*np.exp(-q/.7)), (.1, .22*filt(noise(q), 'high', 3500)*np.exp(-q/.18))), .8, 1.2)
def clash(k):
    s = .55; t = T(s); roar = crush(filt(.6*saw(glide(t, (300, 210, 380)[k], 90, .16)*(1+.0*t))*(1+.6*np.sin(2*np.pi*(33+7*k)*t))+.6*chipnoise(s, 3400, 700, .2), 'band', [160, 2600]), 5, 3)*np.exp(-t/.16)*np.minimum(t/.01, 1)
    return mix((0, .9*roar), (.10, .55*crush(square(glide(T(.12), 1700, 500, .02), .25), 4, 3)*np.exp(-T(.12)/.03)), (.10, .5*kick(T(.2), 160, 60, .05)))
for k in range(3): save(f'clash{k+1}', clash(k), .6, 1.)
q = T(.12); save('herostep', .7*crush(square(glide(q, 190, 95, .015), .5), 5, 3)*np.exp(-q/.02)+.4*chipnoise(.12, 5200, 1800, .02)*np.exp(-q/.018)+.18*np.sin(2*np.pi*2300*q)*np.exp(-q/.02), .5, .9)
q = T(1.1); save('swordlow', crush(mix((0, .4*chipnoise(.22, 9000, 2400, .1)*np.sin(np.pi*T(.22)/.22)), (.17, sum(a*np.sin(2*np.pi*f_*q)*np.exp(-q/d) for f_, a, d in ((1320, .5, .30), (2093, .35, .2), (3301, .25, .12), (660, .3, .35)))), (.17, .5*kick(T(.2), 180, 70, .04))), 3, 5), .55, .9)
q = T(.36); save('cordlash', mix((0, .6*filt(noise(T(.13)), 'band', [700, 3200])*np.sin(np.pi*T(.13)/.13)**2), (.10, .95*np.sin(glide(q, 240, 90, .02))*np.exp(-q/.03)+.7*filt(noise(q), 'band', [300, 2100])*np.exp(-q/.014)), (.19, .45*np.sin(glide(q, 210, 100, .02))*np.exp(-q/.02)), (.25, .25*np.sin(glide(q, 230, 110, .02))*np.exp(-q/.02))), .6, 1.)
q = T(3.6); u = q/3.6; save('spirit', reverb(sum(a*(np.sin(2*np.pi*f_*q*(1+.004*k)+.6*np.sin(2*np.pi*(4.6+.2*k)*q))+.25*saw(2*np.pi*f_*.998*q)) for k, (f_, a) in enumerate(((220, .5), (277.2, .4), (329.6, .4), (440, .4), (554.4, .3), (659.3, .25), (880, .16))))*np.minimum(q/.5, 1)*(.4+.6*u)*np.minimum(1, (3.6-q)/.5)+.35*filt(noise(q), 'band', [500, 4200])*u**1.5*np.minimum(1, (3.6-q)/.5), 1.6, .4, 6000), .75, .8)
def beat(v): q = T(.5); return v*(filt(noise(q), 'low', 620)*np.sin(np.pi*np.clip(q/.34, 0, 1))**2*1.6+.7*np.sin(glide(q, 95, 42, .1))*np.exp(-q/.12))
save('wings', mix((0, beat(.6)), (.30, beat(1.)), (.30, .4*sum(crush(square(2*np.pi*f_*T(1.)*2, .25), 3, 4) for f_ in (220, 277.2, 329.6, 440))/4*np.exp(-T(1.)/.3))), .85, 1.2)
# --- CARVING: air that is cut by something long, and one bend after the other
q = T(.62); w = np.sin(np.pi*np.clip(q/.62, 0, 1))**1.6; f0 = 420+1500*np.sin(np.pi*np.clip(q/.62, 0, 1)); y = filt(noise(q), 'band', [300, 3800]); ph = 2*np.pi*np.cumsum(f0)/R; lo = filt(y*np.sin(ph), 'low', 900)*np.sin(ph)*2
save('carve', w*(lo+.35*filt(noise(q), 'band', [500, 1500])+.10*np.sin(2*np.pi*np.cumsum(f0*.25)/R)), .55, .9)
def snake():
    parts = [(0, .8*lvl((w*lo)[:int(.34*R)]*np.linspace(1, 0, int(.34*R)), .8)), (.05, .9*kick(T(.22), 210, 62, .06))]
    for k, (a, f_) in enumerate(((.03, 440), (.10, 660), (.17, 880))): t = T(.5); g = f_*(1+.035*np.exp(-t/.02)); ph = 2*np.pi*np.cumsum(g*(1+.006*np.sin(2*np.pi*9*t)))/R; parts.append((a, (.30-.03*k)*(np.sin(ph)+.35*crush(square(ph, .25), 4, 4)+.25*np.sin(3*ph))*np.minimum(t/.004, 1)*np.exp(-t/(.10+.05*k))))
    return mix(*parts)
save('snake', reverb(snake(), .7, .25, 5000), .85, 1.1)
# --- HE IS IN. The stuck sound is his first breath, and then he laughs like somebody who has waited forty years for it: faster, higher,
# out of breath, and once more with everything that has a loudspeaker. The blow cuts him off
def breakin():
    t = T(.036); grain = crush(np.sin(2*np.pi*196*t)*.5+saw(2*np.pi*98*t)*.6+.35*noise(t), 5, 4)*np.clip(np.minimum(t, .036-t)/.002, 0, 1); out = np.zeros(int(R*9)); at = 0.
    def put(x, a, g): i = int(a*R); out[i:i+len(x)] += x[:max(0, len(out)-i)]*g
    while at < .20: put(grain, at, .7); at += .0405
    def syl(f0, d, wide):                    # one "ha": air, then a throat, and the mouth closes
        q = T(d); g = f0*(1.18-.42*q/d)*(1+.02*np.sin(2*np.pi*31*q)); ph = 2*np.pi*np.cumsum(g)/R; s = saw(ph)+.5*square(ph*.5, .3)+.3*saw(ph*1.006)
        m = wide*np.sin(np.pi*np.clip(q/d, 0, 1))**.5; body = 1.*filt(s, 'band', (560, 1050))+.75*filt(s, 'band', (1250, 1750))*(.6+.4*m)+.35*filt(s, 'band', (2300, 3100))+.6*filt(s, 'low', 280)
        return crush(np.tanh(1.7*(body*np.clip((q-.014)/.012, 0, 1)*np.exp(-np.maximum(q-d*.35, 0)/(d*.28))+.8*filt(noise(q), 'band', (900, 3600))*np.exp(-q/.02))), 4, 5)
    beats = []
    #        how many, time between, root, rise per beat, loud
    for n, step_, root, rise, v in ((3, .235, 104, -.6, .8), (5, .175, 112, -.7, .9), (8, .128, 132, .55, 1.), (11, .102, 150, .75, 1.1)):
        for k in range(n): beats.append((at, root*2**(rise*k/12), step_*1.05, v*(1-.12*(k == 0)), n)); at += step_
        at += .16 if n < 11 else .03
        if n >= 5 and n < 11: put(.35*filt(noise(T(.16)), 'band', (700, 2600))*np.sin(np.pi*T(.16)/.16), at-.17, .8)      # he gasps
    beats.append((at, 236, 1.15, 1.35, 99)); end = at+1.10
    for a, f0, d, v, n in beats:
        put(syl(f0, d, 1.), a, .62*v); put(syl(f0*.5, d, .7), a+.004, .42*v); 
        if n >= 8: put(syl(f0*1.5, d, 1.), a+.011, .20*v)
        put(np.tanh(2*np.sin(glide(T(.2), 88, 36, .06)))*np.exp(-T(.2)/.07), a, .22*v)
    for m in range(40):
        root = 440*2**(rng.integers(-7, 8)/12)/rng.choice((4, 8, 8, 16)); late = rng.uniform(0, .05); g_ = rng.uniform(.25, 1)/8.; du = rng.choice((.5, .25, .125))
        for a, f0, d, v, n in beats:
            if n < 8: continue
            q = T(min(d, .5)); f_ = root*f0/140; put(crush(square(glide(q, f_*1.06, f_*.94, .05), du), 6, 3)*env(q, .004, d*.4), a+late, g_*v*(.55 if n == 8 else .9))
    out = out[:int(end*R)]; y = reverb(out, 2.2, .45, 2800); y[len(out):] *= np.exp(-np.arange(len(y)-len(out))/(R*.10)); return y[:len(out)+int(.5*R)]
_ = breakin(); print('breakin', len(_)/R); save('breakin', _, .97, 1.5)
# a door that jumps out of its rails, hangs, and fights
def ring(q, fs, d): return sum(a*np.sin(2*np.pi*f_*q+k)*np.exp(-q/(d*(1-.09*k))) for k, (f_, a) in enumerate(fs))
STEEL_ = ((143, .9), (231, .7), (389, .6), (617, .45), (947, .3), (1531, .2), (2411, .12))
q = T(1.6); save('doorbreak', reverb(mix((0, 1.1*kick(T(.5), 190, 34, .16)+.8*filt(noise(T(.5)), 'band', (200, 2600))*np.exp(-T(.5)/.05)), (0, .7*ring(q, STEEL_, .34)), (.13, .6*kick(T(.4), 130, 40, .10)+.5*ring(T(.4), STEEL_[2:], .12)), (.24, .35*filt(noise(T(.3)), 'band', (900, 5200))*np.exp(-T(.3)/.05))), 1., .3, 3200), .95, 1.4)
def groan(s, f0, f1, dens): t = T(s); f_ = np.interp(t, (0, s), (f0, f1))+18*np.sin(t*21); x = np.zeros_like(t); ph = np.cumsum(f_*(.10+.12*rng.random(len(t))))/R; hit = np.diff(np.floor(ph), prepend=0) > 0; x[hit] = rng.uniform(.4, 1, hit.sum()); return filt(np.convolve(x, np.exp(-np.arange(1200)/90)*np.sin(np.arange(1200)*2*np.pi*dens/R))[:len(t)], 'high', 90)
save('doorcreak', groan(.5, 120, 190, 480)*np.sin(np.pi*T(.5)/.5)**.6, .5, 1.1)
def fight():
    s = 4.4; x = np.zeros(int(R*s))
    def put(y, a, g=1.): i = int(a*R); x[i:i+len(y)] += y[:max(0, len(x)-i)]*g
    def motor(a, b, f0, f1): t = T(b-a); ph = 2*np.pi*np.cumsum(np.interp(t, (0, b-a), (f0, f1))*(1+.05*np.sin(2*np.pi*11*t)))/R; put((.45*filt(saw(ph)+.5*square(ph*2, .3), 'low', 1100)+.18*filt(noise(t), 'band', (300, 1500)))*np.minimum(t/.03, 1)*np.minimum((b-a-t)/.03, 1), a); put(groan(b-a, f0*2, f1*3, 520)*np.minimum(t/.05, 1), a, .55)
    motor(.05, .78, 46, 78); motor(1.2, 2.04, 50, 92); motor(2.45, 3.48, 54, 118)
    for a, v in ((.80, .8), (2.05, 1.), (3.50, 1.4)): put(.9*kick(T(.5), 170, 38, .12)+.45*ring(T(.5), STEEL_, .16)+.4*filt(noise(T(.5)), 'band', (400, 3000))*np.exp(-T(.5)/.04), a, v)
    for a in (.4, .62, 1.5, 1.75, 1.9, 2.7, 2.95, 3.1, 3.25, 3.4): put(.22*filt(noise(T(.08)), 'high', 3000)*np.exp(-T(.08)/.015), a)
    return reverb(x, .9, .25, 3400)[:int(R*s)]
save('doorfight', fight(), .95, 1.4)
# a box as tall as you, from one foot to the other: wood, on concrete, and everything loose in it
q = T(.7); save('boxfoot', reverb(mix((0, 1.1*kick(T(.4), 120, 40, .07)+.55*filt(noise(T(.4)), 'low', 900)*np.exp(-T(.4)/.03)), (0, .5*ring(q, ((96, 1), (171, .7), (263, .5), (412, .3)), .07)), (.012, .30*ring(T(.3), ((820, .7), (1370, .5), (2150, .3)), .03)), (.05, .16*ring(T(.3), ((3100, .7), (4300, .5)), .05)), (.09, .10*ring(T(.3), ((2700, .7), (5100, .4)), .06))), .5, .18, 3000)[:int(.7*R)], .9, 1.3)
# ---- she is of stone, and she moves
def scrape(s, f0, f1, grains, seed=5):
    r = np.random.default_rng(seed); t = T(s); n = int(R*s); x = np.zeros(n)
    for a in np.sort(r.uniform(0, s-.05, int(grains*s))): d = r.uniform(.008, .035); q = T(d); f_ = np.interp(a, (0, s), (f0, f1))*r.uniform(.6, 1.7); y = (np.sin(2*np.pi*f_*q)+.7*np.sin(2*np.pi*f_*2.31*q))*np.exp(-q/(d*.28))*r.uniform(.2, 1); i = int(a*R); x[i:i+len(y)] += y[:max(0, n-i)]
    return (.55*x+.65*filt(noise(t), 'band', (180, 1500))*(.55+.45*np.sin(2*np.pi*np.cumsum(np.interp(t, (0, s), (9, 15)))/R)))*np.sin(np.pi*np.clip(t/s, 0, 1))**.7
save('slither', reverb(scrape(.75, 240, 420, 90), .5, .14, 2600)[:int(.85*R)], .55, 1.1)
save('slitherback', reverb(mix((0, scrape(.6, 380, 170, 90, 7)), (.33, .8*kick(T(.25), 110, 42, .06))), .5, .14, 2400)[:int(.8*R)], .55, 1.1)
def rocks(s, many, seed=9, low=1.):
    r = np.random.default_rng(seed); n = int(R*s); x = np.zeros(n)
    for a in np.sort(r.beta(1.2, 2.2, many)*(s-.25)):
        d = r.uniform(.05, .22); q = T(d); f_ = r.uniform(70, 620)*low; y = (sum(np.sin(2*np.pi*f_*m_*q+m_)*np.exp(-q/(d*.22/m_)) for m_ in (1, 1.83, 2.9))+.8*filt(noise(q), 'band', (300, 2800))*np.exp(-q/(d*.12)))*r.uniform(.15, 1)**1.5; i = int(a*R); x[i:i+len(y)] += y[:max(0, n-i)]
    return x
save('stonecrack', reverb(mix((0, 1.*kick(T(.35), 150, 45, .07)), (0, rocks(.45, 12, 3)), (0, .9*filt(noise(T(.12)), 'high', 1500)*np.exp(-T(.12)/.012))), .6, .2, 3600)[:int(.7*R)], .8, 1.4)
save('stonefall', reverb(mix((0, 1.1*kick(T(.6), 120, 32, .14)), (0, rocks(1.7, 74, 4)), (.1, .35*filt(noise(T(1.3)), 'band', (200, 1400))*np.exp(-T(1.3)/.4))), 1., .26, 3200)[:int(2.1*R)], .9, 1.4)
def purr(s, f0, f1, rate, throat, seed=2):
    t = T(s); f_ = np.interp(t, (0, s*.3, s), (f0, f1, f0*.8)); ph = 2*np.pi*np.cumsum(f_*(1+.02*np.sin(2*np.pi*rate*t)))/R; x = saw(ph)*(.55+.45*np.sign(np.sin(2*np.pi*rate*t))*.6); return (.8*filt(x, 'band', (throat*.45, throat*1.5))+.5*filt(x, 'low', 260)+.3*filt(noise(t), 'band', (throat, throat*3)))*np.minimum(t/.08, 1)*np.minimum((s-t)/.35, 1)
save('ladywakes', reverb(mix((0, .55*scrape(.5, 200, 330, 70, 11)), (.12, .9*purr(1.1, 58, 82, 23, 520))), 1.1, .3, 2600)[:int(1.6*R)], .7, 1.2)
save('ladyrises', reverb(mix((0, .8*scrape(.6, 260, 620, 130, 12)), (.05, 1.1*purr(1.0, 74, 128, 31, 760)), (.05, .5*kick(T(.5), 90, 40, .12))), 1.2, .3, 3400)[:int(1.6*R)], .8, 1.4)
def freed():
    s = 2.1; bell = sum(.16*np.sin(2*np.pi*523.25*2**(k/12)*T(.9))*np.exp(-T(.9)/.3) for k in (0, 7, 12)); x = mix((0, 1.3*kick(T(.7), 210, 34, .16)), (0, rocks(1.1, 60, 6, 1.4)), (0, .9*filt(noise(T(.4)), 'high', 900)*np.exp(-T(.4)/.06)), (.04, 1.2*purr(1.3, 104, 208, 38, 1050)))
    for i, k in enumerate((0, 4, 7, 12, 16, 19, 24, 28, 31, 36)): x = mix((0, x), (.05+i*.042, .22*square(2*np.pi*523.25*2**(k/12)*T(.16), .25)*np.exp(-T(.16)/.07)))
    return reverb(mix((0, x), (.46, bell)), 1.2, .28, 6000)[:int(s*R)]
save('ladyfreed', freed(), .95, 1.6)
# ---- a coin finds its slot: it clicks against the metal; slides in; runs down inside, over a bend, and lands with the others
C_ = ((2310, 1.), (3470, .7), (5230, .5), (7100, .28))
save('slotclick', reverb(mix((0, .9*ring(T(.25), C_, .035)), (0, .5*ring(T(.2), ((640, 1), (1210, .6)), .02)), (.028, .35*ring(T(.15), C_, .02))), .3, .1, 7000)[:int(.35*R)], .6, 1.2)
save('slotpush', reverb(mix((0, .5*filt(noise(T(.16)), 'band', (1800, 6000))*np.sin(np.pi*T(.16)/.16)**1.5), (.14, .8*ring(T(.3), ((410, 1), (930, .7), (2310, .5)), .04)), (.14, .5*kick(T(.12), 160, 70, .03))), .3, .1, 6000)[:int(.5*R)], .6, 1.2)
def roll():
    x = np.zeros(int(1.75*R)); r = np.random.default_rng(3)
    def put(a, y, g): i = int(a*R); x[i:i+len(y)] += g*y[:max(0, len(x)-i)]
    a = 0.
    for k in range(17): put(a, ring(T(.09), tuple((f_*(1+.02*k), g_) for f_, g_ in C_[:3]), .012), .16+.012*k); a += .058*.955**k
    put(a, ring(T(.3), ((520, 1), (1180, .7), (2310, .5)), .05), .55); put(a+.10, ring(T(.2), C_, .02), .25); a += .22
    for k, g in enumerate((1., .5, .3, .16)): put(a, ring(T(.5), C_, .11), .8*g); put(a+.006, ring(T(.4), ((1890, 1), (2890, .7), (4410, .5)), .09), .5*g); put(a, kick(T(.2), 170, 70, .04), .35*g); a += (.13, .09, .06, .05)[k]
    return reverb(filt(x, 'low', 5200), .8, .30, 3200)[:len(x)]
save('slotroll', roll(), .75, 1.3)
