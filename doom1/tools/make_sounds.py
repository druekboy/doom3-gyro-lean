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
def punch_pop():
    t = T(1.1); f = note(220, 5)
    chord = sum(saw(2*np.pi*f*r*k*t) for r in (1, 1.5, 2, 3) for k in (0.997, 1.004)) / 8
    sweep = filt(chord, 'low', 9000) * env(t, 0.002, 0.12) + filt(chord, 'low', 2600) * env(t, 0.002, 0.34)
    snap = sum(np.where(t >= a, filt(noise(t), 'band', [900, 7000]) * np.exp(-np.maximum(t - a, 0) / dd), 0) for a, dd in ((0, .012), (.013, .012), (.027, .13)))
    boom = np.tanh(3*np.sin(glide(t, 300, 38, 0.05)) * np.exp(-t/0.30))
    return 1.15*boom + 0.95*snap + 0.95*sweep + 0.35*filt(noise(t), 'high', 6000)*np.exp(-t/0.3)

# 2 ARCADE: coins and a level up
def arcade(f):
    t = T(0.24); step = np.where(t < 0.045, f, f * 2 ** (7/12))
    x = square(2*np.pi*np.cumsum(step)/R, 0.25) * np.where(t < 0.045, 1, np.exp(-(t-0.045)/0.07))
    return 0.6*crush(x, 3, 4) + 0.7*click(t) + 0.6*kick(t, 300, 80, 0.05)
def arcade_pop():
    parts = []
    for k, s in enumerate((0, 4, 7, 12, 16, 19, 24)):
        t = T(0.05 if k < 6 else 0.7); f = 523.25 * 2 ** (s/12)
        vib = 1 + (0.012*np.sin(2*np.pi*13*t) if k == 6 else 0)
        ph = 2*np.pi*np.cumsum(f*vib*np.ones_like(t))/R
        x = square(ph, 0.25) + 0.6*square(ph*1.4983 if k == 6 else ph*0.5, 0.5)
        parts.append((k*0.042, 0.4*crush(x * (np.exp(-t/0.25) if k == 6 else 1), 3, 4)))
    t = T(0.6)
    return mix(*parts, (0, 0.9*kick(t, 320, 45, 0.16)), (0.252, 1.0*kick(t, 400, 45, 0.2) + 0.8*crush(noise(t), 5, 3)*np.exp(-t/0.09)))

# 3 ANVIL: steel on steel
def bell(f, t, d, partials=((1,1), (1.83,.8), (2.76,.7), (4.07,.55), (5.4,.45), (7.9,.3))):
    return sum(a*np.sin(2*np.pi*f*r*t + r*9) * np.exp(-t*(0.6+0.4*r)/d) for r, a in partials) / 2.4
def anvil(f):
    t = T(0.42)
    return 0.85*bell(f*2, t, 0.13) + 1.0*click(t) + 0.8*kick(t, 260, 70, 0.06) + 0.5*filt(noise(t), 'band', [3000, 9000])*np.exp(-t/0.018)
def anvil_pop():
    t = T(1.5)
    x = bell(196, t, 0.8) + 0.8*bell(293.7*2, t, 0.5) + 0.5*bell(196*4.02, t, 0.3)
    return 0.95*x + 1.3*np.tanh(3*np.sin(glide(t, 240, 34, 0.06))*np.exp(-t/0.28)) + 1.2*click(t) + 0.7*filt(noise(t), 'band', [1500, 9000])*np.exp(-t/0.05)

# 4 RIFF: a palm muted guitar, the last one rings out over a crash
def string(f, s, damp):
    n = int(R / f); buf = rng.uniform(-1, 1, n); out = np.zeros(int(R*s))
    a = 0.
    for i in range(len(out)):
        j = i % n; v = buf[j]; out[i] = v; a = (1-damp)*v + damp*a; buf[j] = a * 0.997
    return out
def cab(x, gain): return filt(filt(np.tanh(gain*filt(x, 'high', 90)), 'low', 4600, 4), 'high', 70)
def riff(f):
    t = T(0.24); x = string(f, 0.24, .35) + string(f*1.4983, 0.24, .35)
    return 0.95*cab(x * np.exp(-t/0.06), 14) * np.exp(-t/0.075) + 0.7*click(t) + 0.8*kick(t, 200, 55, 0.07)
def riff_pop():
    t = T(1.6); f = note(82.41, 5)
    x = string(f, 1.6, .12) + string(f*1.4983, 1.6, .12) + string(f*2, 1.6, .12)
    bend = cab(x, 22) * np.minimum(np.exp(-(t-0.35)/0.42), 1)
    crash = filt(noise(t), 'high', 4200) * np.exp(-t/0.38)
    return 0.9*bend + 0.4*crash + 1.0*kick(t, 260, 42, 0.18) + 0.8*filt(noise(t), 'band', [700, 6000])*np.exp(-t/0.07)

for name, one, pop, root in (('punch', punch, punch_pop, 220), ('arcade', arcade, arcade_pop, 523.25), ('anvil', anvil, anvil_pop, 311), ('riff', riff, riff_pop, 82.41)):
    for i in range(5): save(f'{name}{i+1}', one(note(root, i)), 0.8, 1.3)
    save(f'{name}pop', pop(), 0.98, 1.5)

# losing them. TURBO: the valve blows off, then a flutter for every arrow that goes
t = T(0.75)
air = filt(noise(t), 'band', [1400, 9500]) * env(t, 0.006, 0.17) + 0.5*filt(noise(t), 'band', [350, 1400]) * env(t, 0.004, 0.09)
whistle = np.sin(glide(t, 3300, 700, 0.16)) * env(t, 0.01, 0.12)
save('turbo', air + 0.14*whistle + 0.35*kick(t, 160, 60, 0.05), 0.8, 1.4)
t = T(0.13)
save('turbotick', filt(noise(t), 'band', [900, 5200]) * (env(t, 0.002, 0.016) + 0.75*np.where(t > 0.045, np.exp(-(t-0.045)/0.018), 0)) + 0.3*np.sin(glide(t, 420, 160, 0.03))*np.exp(-t/0.03), 0.7, 1.3)
# WINDDOWN: a dying engine
t = T(1.2)
ph = glide(t, 880, 45, 0.42)
save('winddown', filt(0.7*saw(ph) + 0.4*square(ph*0.5), 'low', 2600)*env(t, 0.01, 0.42) + 0.25*filt(noise(t), 'band', [500, 3000])*env(t, 0.02, 0.25), 0.7, 1.3)
t = T(0.16); ph = glide(t, 330, 90, 0.05)
save('windtick', crush(square(ph, 0.3), 4, 4)*np.exp(-t/0.05) + 0.4*click(t), 0.55)
