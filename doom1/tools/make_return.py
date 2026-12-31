#!/usr/bin/env python3
"""Doom Zoom: the way back to the hole at the end of level one. make_return.py outdir"""
import sys; exec(open(__file__.replace('make_return', 'make_sounds')).read().split('SCALE = ')[0]); rng = np.random.default_rng(1312)
def lay(x, a, y, g=1.):
    i = int(a*R); n = min(len(y), len(x)-i)
    if n > 0: x[i:i+n] += g*y[:n]
def room(x, s=1.6, wet=.4, low=3500):
    n = int(R*s); ir = filt(rng.normal(0, 1, n), 'low', low)*np.exp(-np.arange(n)/(R*s/6)); ir /= np.sqrt((ir**2).sum()); m = 1 << int(np.ceil(np.log2(len(x)+n))); w = np.fft.irfft(np.fft.rfft(x, m)*np.fft.rfft(ir, m), m)[:len(x)+n//2]; o = np.zeros(len(w)); o[:len(x)] = x; return o+wet*w*np.abs(x).max()/max(np.abs(w).max(), 1e-9)
def wob(s, n=6): return np.interp(np.arange(int(R*s)), np.linspace(0, R*s, n), rng.uniform(-1, 1, n))
# a machine, 150 kilos, over concrete: it sticks and slips
def drag(s=1.15):
    t = T(s); rate = 34*np.exp(-t/.5)+9+4*wob(s, 9); ph = np.cumsum(rate)/R; hit = np.diff(np.floor(ph), prepend=0) > 0; x = np.zeros_like(t); x[hit] = rng.uniform(.5, 1, hit.sum()); k = np.arange(2600)
    body = sum(a*np.exp(-k/d)*np.sin(2*np.pi*f*k/R) for f, a, d in ((92, 1.2, 900), (173, .8, 700), (311, .5, 420), (820, .30, 200), (1660, .16, 120))); y = np.convolve(x, body)[:len(t)]
    y += .55*filt(noise(t), 'band', (180, 1500))*(.5+.5*np.sin(2*np.pi*ph))*np.exp(-t/.45); return y*np.minimum(t/.01, 1)*np.minimum((s-t)/.25, 1)
save('drag', room(drag(), .9, .3, 1800), .95, 1.5)
# her voice, if it were one: many breaths on open strings, no beginning. A thought comes in from behind (backwards), a thought goes
def choir(s, notes, vow=((620, 90), (1080, 120), (2500, 260))):
    t = T(s); x = np.zeros_like(t)
    for f in notes:
        for d in (-.006, -.0025, .003, .007): ph = 2*np.pi*np.cumsum(f*(1+d+.004*np.sin(2*np.pi*(4.6+rng.uniform(-.5, .5))*t+rng.uniform(0, 6))))/R; x += saw(ph)/len(notes)
    x = x+.5*filt(noise(t), 'high', 1500); return sum(filt(x, 'band', (f-b, f+b)) for f, b in vow)
def bell(f, s=1.6): t = T(s); return sum(np.sin(2*np.pi*f*r*t)*a*np.exp(-t/(s*d)) for r, a, d in ((1, 1, .30), (2.0, .5, .2), (3.01, .26, .12), (4.2, .12, .07)))
s = 1.7; t = T(s); a = choir(s, (146.8, 220, 293.7, 440))*np.exp(-t/.55); x = a[::-1].copy(); x = np.r_[x, np.zeros(int(R*1.0))]; lay(x, 1.55, bell(587.3, 1.1), .9); lay(x, 1.62, bell(880, 1.), .5); lay(x, .15, .5*np.sin(2*np.pi*55*T(.3))*np.sin(np.pi*T(.3)/.3)**2); lay(x, .42, .4*np.sin(2*np.pi*52*T(.3))*np.sin(np.pi*T(.3)/.3)**2); save('thought', room(x, 2., .5, 5000), .8, .8)
t = T(1.1); save('thoughtgone', room(choir(1.1, (293.7, 440, 587.3))*np.sin(np.pi*np.minimum(t/1.1, 1))**1.5*np.exp(-t/.5), 1.6, .6), .5, .7)
x = np.zeros(int(R*1.8)); [lay(x, .075*i, bell(f, 1.3), .7) for i, f in enumerate((440, 587.3, 739.99, 880, 1174.7))]; save('thoughtyes', room(x, 1.6, .4, 6000), .75, .7)
# a fist on a door that doesn't care
t = T(.34); save('doorthud', room(1.2*np.sin(glide(t, 130, 62, .03))*np.exp(-t/.07)+.4*filt(noise(t), 'band', (200, 900))*np.exp(-t/.03), .5, .25, 1500), .7, 1.4)
# him, with a body
def growl(s, f0, f1, rough=31):
    t = T(s); f = f1+(f0-f1)*np.exp(-t/(s*.4))+5*wob(s, 14); ph = 2*np.pi*np.cumsum(f)/R; x = saw(ph)+.8*saw(ph*.5+1)+.6*saw(ph*1.503); x *= .55+.45*np.sin(2*np.pi*np.cumsum(rough+9*wob(s, 9))/R); x += .7*filt(noise(t), 'low', 1500); e = np.sin(np.pi*np.clip(t/s, 0, 1)**.6)**.8
    return np.tanh(2.2*(filt(x, 'band', (90, 620))+.6*filt(x, 'band', (900, 1700))+.25*filt(x, 'band', (2200, 3600))))*e
save('serproar', room(growl(2.5, 150, 58), 2.2, .5, 2600), .98, 1.4); save('serphurt', room(growl(.8, 320, 120, 47), 1., .3, 3200), .9, 1.3)
x = growl(3.4, 190, 34, 23); t = T(3.4); x = x*(1+0*t)+.5*crush(square(2*np.pi*np.cumsum(420*np.exp(-t/1.1)+30)/R, .3), 6, 3)*np.exp(-t/1.6); save('serpdies', room(x, 2.6, .5, 2600), .98, 1.3)
# what a bullet does to a scale of his; and what it does when the scale has gone soft
for i in range(3): t = T(.22); f = (1900, 2300, 2700)[i]; save(f'scaleping{i+1}', .8*np.sin(2*np.pi*f*t)*np.exp(-t/.035)+.5*np.sin(2*np.pi*f*1.52*t)*np.exp(-t/.022)+.5*click(t), .55)
for i in range(2): t = T(.4); y = .9*filt(noise(t), 'band', (500, 4200))*np.exp(-t/.04)+.9*np.sin(glide(t, 240-30*i, 70, .04))*np.exp(-t/.08); [lay(y, rng.uniform(.02, .2), click(T(.03)), rng.uniform(.3, .7)) for _ in range(9)]; save(f'scalecrack{i+1}', y, .9, 1.4)
t = T(.6); save('spit', .8*filt(noise(t), 'band', (300, 1600))*np.exp(-t/.10)+.8*np.sin(glide(t, 420, 90, .09)+3*np.sin(2*np.pi*37*t))*np.exp(-t/.16), .85, 1.4)
# the wings go over you
t = T(.75); save('wingbeat', filt(noise(t), 'low', 520)*np.sin(np.pi*np.clip(t/.55, 0, 1))**2*1.4+.4*np.sin(glide(t, 60, 32, .2))*np.sin(np.pi*np.clip(t/.5, 0, 1))**2, .85, 1.2)
# the hole shuts: everything that ever came out of it goes back in, and the last bit clicks
s = 2.6; t = T(s); x = filt(noise(t), 'band', (200, 2600))*(t/s)**3+.8*crush(square(2*np.pi*np.cumsum(80*2**(4.2*(t/s)**2))/R, .3), 5, 3)*(t/s)**2*.7; x = np.r_[x*np.minimum((s-t)/.012, 1), np.zeros(int(R*1.4))]; lay(x, s+.02, 1.3*np.sin(glide(T(.6), 160, 30, .06))*np.exp(-T(.6)/.14)); lay(x, s+.05, bell(1174.7, 1.2), .35); save('tearshut', room(x, 1.8, .35, 3500), .95, 1.2)
# the sign of the place: a relay, a chord that opens up like a door, and the transformer behind it that stays
s = 4.2; t = T(s); up = 1-np.exp(-t/.16); op = np.minimum(t/.34, 1)**2*np.exp(-np.maximum(t-1.5, 0)/.9); x = np.zeros_like(t)
for f, g in ((55, 1.), (110, .9), (164.8, .6), (220, .6), (277.2, .45), (329.6, .4), (440, .28)): x += g*sum(saw(2*np.pi*np.cumsum(f*(1+d)*(.94+.06*up))/R) for d in (-.004, .0015, .005))/3
x = (filt(x, 'low', 420)*.9*np.minimum(t/.1, 1)*np.exp(-np.maximum(t-1.7, 0)/1.)+filt(x, 'band', (420, 3400))*op*(1+.25*np.sin(2*np.pi*6.1*t)))*.6
lay(x, 0, 1.6*np.sin(glide(T(.9), 105, 38, .08))*np.exp(-T(.9)/.22)); lay(x, 0, .5*click(T(.05)))
for i, f in enumerate((880, 1108.7, 1318.5, 1760)): lay(x, .12+.07*i, bell(f, 1.7), .16)
save('signswell', room(x*np.minimum((s-t)/.4, 1), 2.2, .45, 5000), .95, 1.2)
t = T(6.); save('signhum', (filt(saw(2*np.pi*100*t)*.6+square(2*np.pi*50*t, .5)*.35, 'band', (80, 1400))+.10*np.sin(2*np.pi*3000*t)*(.5+.5*np.sin(2*np.pi*100*t))+.18*np.sin(2*np.pi*200*t))[2*R:4*R], .35, .7, True)
