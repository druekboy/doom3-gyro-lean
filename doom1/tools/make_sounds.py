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
def save(name, x, peak=0.95, drive=1.0):
    x = np.tanh(x * drive); x = x / np.abs(x).max() * peak
    n = min(len(x), 400); x[-n:] *= np.linspace(1, 0, n)
    with wave.open(f'{sys.argv[1]}/{name}.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype('<i2').tobytes())
SCALE = [0, 3, 5, 7, 10, 12]        # minor pentatonic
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
f = lambda i: note(220, i)
def flick(i):
    t=T(.24); g=f(i)*2; h=np.where(t<.03,g,g*2**(7/12)); ph=2*np.pi*np.cumsum(h)/R
    return lvl(punch(f(i),.05,.6)[:len(t)]+.5*crush(square(ph,.25),3,4)*np.where(t<.03,1,np.exp(-(t-.03)/.06)),.8)
# the trill, with the punch under it. tuned to the steps: it ends on their root
def trill(boom=1.,semis=(0,3,7,12,15,19,24),base=440.,fast=.042):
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
for i in range(6): save(f'fall{i+1}', fall(i, 0), .62, .3)
