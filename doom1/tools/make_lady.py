#!/usr/bin/env python3
"""Doom Zoom: golden Draco arrives; and the small steps of the knight in the glass. make_lady.py outdir"""
import sys, wave, subprocess, os
import numpy as np
from scipy.signal import butter, sosfilt
R = 44100; rng = np.random.default_rng(88); OUT = sys.argv[1]
T = lambda s: np.arange(int(R*s))/R
def filt(x, kind, f, n=2): return sosfilt(butter(n, f, kind, fs=R, output='sos'), x)
def crush(x, h, b): return np.round(np.repeat(x[::h], h)[:len(x)]*2**b)/2**b
def lay(s): return np.zeros((2, int(R*s)))
def put(o, x, t, g=1., side=.5):
    i = int(t*R); n = min(len(x), o.shape[1]-i)
    if n > 0: o[0, i:i+n] += x[:n]*g*min(1, 2*(1-side)); o[1, i:i+n] += x[:n]*g*min(1, 2*side)
def room(o, s, wet, lp=5000):
    m = o.shape[1]+int(R*s); y = np.zeros((2, m))
    for c in (0, 1): ir = filt(rng.normal(0, 1, int(R*s))*np.exp(-np.arange(int(R*s))/(R*s/5.5)), 'low', lp); ir /= np.sqrt((ir**2).sum()); y[c] = np.pad(o[c], (0, m-o.shape[1]))+wet*np.fft.irfft(np.fft.rfft(o[c], m)*np.fft.rfft(ir, m), m)
    return y
def save(name, x, peak, ogg=True):
    x = np.atleast_2d(x); x = np.tanh(x/np.abs(x).max()*1.2); x *= peak/np.abs(x).max(); last = np.nonzero(np.abs(x).max(0) > .003)[0][-1]; x = x[:, :last+1]; k = min(1500, x.shape[1]); x[:, -k:] *= np.linspace(1, 0, k); p = f'{OUT}/{name}.wav'
    w = wave.open(p, 'wb'); w.setnchannels(len(x)); w.setsampwidth(2); w.setframerate(R); w.writeframes((x.T*32767).astype('<i2').tobytes()); w.close(); print(name, round(x.shape[1]/R, 2))
    if ogg: subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', p, '-c:a', 'libvorbis', '-q:a', '5', p[:-4]+'.ogg'], check=True); os.remove(p)
def bell(f, d, soft=.004): q = T(d*3); return sum(a*np.sin(2*np.pi*f*k*q+k)*np.exp(-q/(d/k**.6)) for k, a in ((1, 1.), (2.01, .45), (3.02, .22), (4.9, .10)))*np.clip(q/soft, 0, 1)
# she comes: a gong far away, scales that rustle past from left to right, and a run of small bells where the arrows are
def comes():
    o = lay(6.4); q = T(4.5); put(o, (np.sin(2*np.pi*98*q)+.6*np.sin(2*np.pi*147.3*q)+.4*np.sin(2*np.pi*233*q+.3*np.sin(2*np.pi*5*q)))*np.clip(q/.05, 0, 1)*np.exp(-q/1.4), 0, .34)
    n = rng.normal(0, 1, o.shape[1]); t = np.arange(o.shape[1])/R; wave_ = .55+.45*np.sin(2*np.pi*3.1*t-1); near = .7*np.exp(-((t-1.35)/.55)**2)+.9*np.exp(-((t-2.0)/.45)**2)+.55*np.exp(-((t-3.05)/.35)**2); s = filt(n, 'band', (1800, 5200))*wave_+.7*filt(n, 'band', (300, 900))*(1.1-wave_); pan = np.interp(t, [.2, .9, 1.4, 2.2, 2.7, 6.4], [0, .45, .25, .6, .85, .85]); o[0] += s*near*.20*(1-pan)*1.4; o[1] += s*near*.20*pan*1.4
    x = T(1.5); g = np.sin(np.pi*np.clip(x/1.5, 0, 1))**1.5; ph = 2*np.pi*np.cumsum(82*(1+.35*np.sin(np.pi*x/1.5)))/R; roar = (filt(2*((ph/2/np.pi) % 1)-1+.8*rng.normal(0, 1, len(x)), 'band', (180, 900))*(1+.7*np.sin(2*np.pi*27*x)))*g; put(o, roar, 1.05, .30, .4)          # (she has a voice, far away)
    ticks = rng.uniform(.3, 3.3, 180)
    for a in ticks: x = T(.012); put(o, np.sin(2*np.pi*rng.uniform(2600, 5200)*x)*np.exp(-x/.002), a, .09*np.exp(-((a-1.7)/.9)**2), np.clip((a-.2)/2.6, 0, 1))
    for i, k in enumerate((0, 2, 4, 7, 9, 12)): put(o, bell(523.25*2**(k/12), .5), 3.40+.092*i, .20, .3+.08*i)          # (in step with GiftBurn)
    return room(o, 2., .30)
save('ladycomes', comes(), .8)
# what sat there comes off, piece by piece, from left to right
def breaks():
    o = lay(1.7)
    for i in range(34):
        a = i/34.*.72+rng.uniform(0, .05); d = rng.uniform(.05, .16); x = T(d*3); f = rng.uniform(150, 520); s = (filt(rng.normal(0, 1, len(x)), 'band', (f*.8, f*4))*np.exp(-x/(d*.5))+.5*np.sin(2*np.pi*f*.5*x)*np.exp(-x/d*1.6)); put(o, s, a, rng.uniform(.25, .75), .2+.6*i/34); put(o, s*.4, a+rng.uniform(.25, .5), rng.uniform(.2, .5), .2+.6*i/34)
    x = T(.9); put(o, np.sin(2*np.pi*np.cumsum(38+40*np.exp(-x/.12))/R)*np.exp(-x/.28), 0, 1.2); put(o, filt(rng.normal(0, 1, len(x)), 'low', 260)*np.sin(np.pi*np.clip(x/.85, 0, 1))**.7, 0, 1.0)
    return room(o, .8, .22, 2600)
save('ladybreaks', breaks(), .9)
# she lies down: a long breath out, her weight on the stone, and one low bell
def rests():
    o = lay(3.); x = T(1.5); put(o, filt(rng.normal(0, 1, len(x)), 'band', (260, 1100))*np.sin(np.pi*(x/1.5)**.6)**2, .30, .30); y = T(1.4); put(o, (np.sin(2*np.pi*57*y)*(1+.6*np.sin(2*np.pi*23*y)))*np.sin(np.pi*y/1.4)**2, .35, .55)
    for a, g in ((.0, .5), (.16, .8), (.30, .5)): z = T(.4); put(o, np.sin(2*np.pi*np.cumsum(46+60*np.exp(-z/.03))/R)*np.exp(-z/.07)+.4*filt(rng.normal(0, 1, len(z)), 'band', (200, 900))*np.exp(-z/.03), a, g)
    put(o, bell(130.8, 1.1, .02), .42, .26); put(o, bell(196., .9, .02), .46, .14); return room(o, 1.6, .28)
save('ladyrests', rests(), .75)
# stone creeps over her: a thousand small cracks that run together, and a lid that closes
def hardens():
    o = lay(2.6)
    for i in range(170): a = 1.35*rng.uniform(0, 1)**.8; x = T(.03); f = rng.uniform(900, 3600)*(1-.35*a); put(o, (np.sin(2*np.pi*f*x)*.5+rng.normal(0, 1, len(x)))*np.exp(-x/.004), a, .05+.13*a, .85-.6*a/1.35)
    x = T(1.6); put(o, filt(rng.normal(0, 1, len(x)), 'band', (90, 420))*(x/1.6)**1.5*np.clip((1.6-x)/.12, 0, 1), 0, .5); z = T(.7); put(o, np.sin(2*np.pi*np.cumsum(40+70*np.exp(-z/.03))/R)*np.exp(-z/.13)+.35*filt(rng.normal(0, 1, len(z)), 'band', (160, 800))*np.exp(-z/.04), 1.46, 1.); return room(o, 1.2, .25, 3000)
save('ladyhardens', hardens(), .8)
def step(f): q = T(.12); return crush(.8*np.sin(2*np.pi*np.cumsum(70+130*np.exp(-q/.012))/R)*np.exp(-q/.03)+.35*filt(rng.normal(0, 1, len(q)), 'band', (1400, 4200))*np.exp(-q/.012)+.18*np.sin(2*np.pi*f*q)*np.exp(-q/.03), 6, 4)
save('knightstep', step(1870), .5, False)
z = np.zeros(int(R*.42)); a, b = step(1870), step(1420); z[:len(a)] += a; z[int(.13*R):int(.13*R)+len(b)] += b*1.2; save('knightstop', z, .6, False)
# ---- what you hold at a machine: a leaf switch under a button, and the four little ones around a stick
def clack(f, body, thud, n): q = T(n); x = filt(rng.normal(0, 1, len(q)), 'band', (f*.6, min(f*1.7, 15000)))*np.exp(-q/.0022)+body*np.sin(2*np.pi*f*.31*q)*np.exp(-q/.007)+thud*np.sin(2*np.pi*np.cumsum(120+190*np.exp(-q/.006))/R)*np.exp(-q/.018); return x
save('cabbutton', clack(3300, .5, 1.0, .09), .7, False)
z = np.zeros(int(R*.09)); a, b = clack(5200, .35, .35, .05), clack(4300, .3, .25, .05); z[:len(a)] += a*.7; z[int(.011*R):int(.011*R)+len(b)] += b; save('cabstick', z, .6, False)
# ---- he has turned you down: a motor that is let go, and three notches on the way; and a foot that weighs twice as much
def _turned():
    q = T(1.9); f = 46+230*np.exp(-q/.62); ph = 2*np.pi*np.cumsum(f)/R; x = (np.tanh(2.2*np.sin(ph))*.5+.30*np.sign(np.sin(ph*2.003))*np.exp(-q/.5))*np.clip(q/.03, 0, 1)*np.exp(-np.maximum(q-.9, 0)/.32); o = lay(2.4); put(o, crush(filt(x, 'low', 2400), 5, 5)*.62, 0)
    for i, t in enumerate((.17, .86, 1.54)): put(o, clack(1500-260*i, .9, 1.3, .16), t, .8+.1*i, .5)
    return room(o, .7, .18, 2600)
save('turneddown', _turned(), .72, False)
q = T(.34); save('heavyfoot', np.sin(2*np.pi*np.cumsum(38+64*np.exp(-q/.03))/R)*np.exp(-q/.085)+.22*filt(rng.normal(0, 1, len(q)), 'low', 420)*np.exp(-q/.05), .8, False)
