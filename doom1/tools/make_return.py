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

# neon. Glass that jumps: a spark, and the tube rings with it, high and thin; now and then it buzzes for a moment
for i, f in enumerate((3650, 4180, 4720, 5350)):
    t = T(.34); x = .55*filt(noise(t), 'high', 5200)*np.exp(-t/.0016)
    for r_, a, d in ((1, 1., .050), (1.59, .62, .034), (2.27, .34, .020), (.5, .10, .018)): x += a*np.sin(2*np.pi*f*r_*t+i)*np.exp(-t/d)*(1-np.exp(-t/.0004))
    x += .20*filt(square(2*np.pi*120*t, .12), 'band', (2400, 7500))*np.exp(-np.abs(t-.05-.01*i)/.035); save(f'neon{i+1}', x, .6)
# all of it catches: what the word sounds like when it opens (it takes 40 tics until it stands)
s = 4.4; t = T(s); C = 1.14; op = np.where(t < C, (t/C)**2.6, np.exp(-(t-C)/1.05)); x = np.zeros_like(t)
for f, g in ((55, .8), (110, .9), (164.8, .6), (220, .6), (277.2, .45), (329.6, .4), (440, .3), (659.3, .16)): x += g*sum(saw(2*np.pi*f*(1+d)*t) for d in (-.004, .0015, .005))/3
x = (.55*filt(x, 'low', 380)*op**.8+filt(x, 'band', (420, 4200))*op*(1+.2*np.sin(2*np.pi*6.1*t)))*.6; lay(x, C, .9*np.sin(glide(T(.8), 110, 41, .08))*np.exp(-T(.8)/.2))
for i, f in enumerate((1760, 2217.5, 2637, 3520)): lay(x, C+.03*i, bell(f, 1.6), .13)
x += .10*filt(square(2*np.pi*120*t, .2), 'band', (900, 6000))*np.minimum(t/C, 1)*np.exp(-np.maximum(t-C, 0)/1.6); save('signon', room(x*np.minimum((s-t)/.5, 1), 2., .4, 6500), .92, 1.1)
# her machine, with two coins in it and with three: a heart that beats through the whole room. A blow, the air that it pushes, gold in it
s = 1.5; t = T(s); x = 1.5*np.sin(glide(t, 128, 34, .055))*np.exp(-t/.20)+.6*np.sin(glide(t, 64, 27, .1))*np.exp(-t/.34)+.75*filt(noise(t), 'low', 900)*np.exp(-((t-.045)/.05)**2)+.45*filt(noise(t), 'band', (700, 4200))*np.exp(-((t-.10)/.10)**2)
lay(x, .02, choir(1.1, (146.8, 220, 293.7, 440))*np.exp(-T(1.1)/.20), .55); lay(x, .03, bell(880, .9), .16); lay(x, .06, bell(1318.5, .8), .10); save('pulse', room(x, 1.9, .42, 2600), .97, 1.5)
# on her back: the wind of all that time, and her body that beats in it
s = 4.; t = T(3*s); w_ = filt(noise(t), 'band', (160, 900))*(.6+.4*np.sin(2*np.pi*t/s*6))+.5*filt(noise(t), 'band', (900, 3800))*(.55+.45*np.sin(2*np.pi*t/s*6+.8))+.35*np.sin(2*np.pi*55*t)*(.5+.5*np.sin(2*np.pi*t/s*6)); n = int(s*R); f_ = int(.4*R); y = w_[n:2*n].copy(); y[-f_:] = y[-f_:]*np.linspace(1, 0, f_)+w_[n-f_:n]*np.linspace(0, 1, f_); save('ride', y, .75, .9, True)
# the paint goes home: splashes, backwards, more and more of them and higher and higher, until the hole has it all
s = 2.3; x = np.zeros(int(R*(s+.6)))
for i in range(120):
    q = (i/120)**.62; d = rng.uniform(.07, .20)*(1.15-.6*q); u = T(d); f = 260*2**(2.3*q)*rng.uniform(.7, 1.4)
    y = (np.sin(2*np.pi*np.cumsum(f*(1+.9*(u/d)**2))/R)*.7+.6*filt(noise(u), 'band', (min(f*1.5, 5000), min(f*5, 9000))))*(u/d)**2.4*np.minimum((d-u)/.004, 1)
    lay(x, q*s-.08*(q > .1), y, rng.uniform(.18, .5)*(.5+.7*q))
t = T(s); lay(x, 0, filt(noise(t), 'band', (240, 1700))*(t/s)**2.6*np.minimum((s-t)/.02, 1), .55); lay(x, s, .7*np.sin(glide(T(.3), 520, 1500, .05))*np.exp(-T(.3)/.05), .6)
save('paintback', room(x, .9, .22, 6000), .9, 1.3)
# her light: a line of it, drawn on the rim of a glass, higher and higher; and it lets go, and every bit of it has its own small voice
s = 1.35; t = T(s); f = 587.3*2**(2*(t/s)**1.3); x = np.zeros(int(R*(s+.7))); lay(x, 0, sum(a*np.sin(2*np.pi*np.cumsum(f*r*(1+.0025*np.sin(2*np.pi*(5+k)*t)))/R+k)*(.75+.25*np.sin(2*np.pi*(9+3*k)*t)) for k, (r, a) in enumerate(((1, .5), (1.5, .34), (2.0, .26), (3.0, .13), (4.02, .07))))*np.sin(np.pi*np.clip(t/s, 0, 1))**1.1, .8)
for i in range(22): q = (i/22)**.9; lay(x, .06+q*1.15, bell(2349.3*2**rng.choice([0, .25, .5833, 1, 1.25])*(.75+.5*q), .5), .035+.03*q)
save('lightdraws', room(x, 1.8, .5, 9000), .62, .6)
x = np.zeros(int(R*2.4)); u = T(.5); lay(x, 0, np.sin(2*np.pi*np.cumsum(1174.7*(1+.6*np.exp(-u/.05)))/R)*np.exp(-u/.12), .5)
for i in range(90): q = rng.uniform(0, 1)**2.2; lay(x, q*1.5, bell(rng.choice([1174.7, 1480, 1760, 2349.3, 2960, 3520, 4698.6])*rng.uniform(.997, 1.003), rng.uniform(.25, .7)), rng.uniform(.05, .22)*(1-q*.6))
save('lightlets', room(x, 2.0, .5, 9000), .78, .7)
