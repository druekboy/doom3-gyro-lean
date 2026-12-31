#!/usr/bin/env python3
"""Doom Zoom: paint under pressure. One wet slap, then the drops land from near to far, then the walls drip. make_splatter.py outdir"""
import sys; exec(open(__file__.replace('make_splatter', 'make_sounds')).read().split('SCALE = ')[0]); rng = np.random.default_rng(77)
SCALE = [0, 3, 5, 7, 10, 12]; L = 3.6; x = np.zeros(int(R*L))
def lay(a, y, g=1.):
    i = int(a*R); n = min(len(y), len(x)-i)
    if n > 0: x[i:i+n] += g*y[:n]
def slap(s, lo, hi):         # noise through a mouth that shuts: that is what wet sounds like
    t = T(s); y = noise(t); o = np.zeros_like(t); k = 8
    for j in range(k): f = lo*(hi/lo)**(1-j/(k-1)); w = np.exp(-((t/s-(j+.3)/k)*k/1.1)**2); o += filt(y, 'band', (f*.75, f*1.35))*w
    return o*np.exp(-t/(s*.5))
def drop(f, s=.05): t = T(s); return np.sin(2*np.pi*np.cumsum(f*(1+1.6*(t/s)**2))/R)*np.exp(-t/(s*.35))*np.minimum(t/.002, 1)
lay(0, slap(.34, 170, 3200), 2.4); lay(.0, np.sin(glide(T(.25), 190, 55, .05))*np.exp(-T(.25)/.07), .9); lay(.05, slap(.28, 240, 2300), 1.3); lay(.13, slap(.3, 130, 1500), 1.1)
for k in range(70):          # near ones first and thick, far ones later and thin
    a = .06+rng.exponential(.20); far = min(a/.8, 1); lay(a, slap(rng.uniform(.025, .07), 500+700*far, 2600+2600*far), rng.uniform(.25, .9)*(1-.6*far))
    if rng.random() < .35: lay(a+.01, crush(drop(rng.uniform(300, 950), .045), 3, 4), .22*(1-.5*far))
a = .9
while a < 3.4: f = 420*2**(rng.choice(SCALE)/12)*rng.choice((1, 1, 2)); lay(a, crush(drop(f, .07), 3, 4), .13*(1-a/4)); lay(a, slap(.03, 700, 2400), .10); a += rng.uniform(.12, .42)
e = np.zeros_like(x); 
for d, g in ((.031, .28), (.047, .20), (.073, .13)): i = int(d*R); e[i:] += g*filt(x, 'low', 3000)[:-i]
save('splatter', filt(x+e, 'high', 60), .95, 1.2)
