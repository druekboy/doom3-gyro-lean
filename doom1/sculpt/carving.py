"""Doom Zoom: what is carved into the stone she lies on: one line of waves, all along the top. In the posts the same line stands up like
water, and where a window begins it curls in. Relief: the line stands out, what is between lies deep"""
import numpy as np
H = 72
# one wave, thirteen dots long, seven high
WAVE = ["....####.....", "..##....##...", ".##..##..##..", ".#..#..#..#..", "##..#.....#..", "#....###.###.", "............."]
WAVE = [".....####....", "...##....#...", "..##..##..#..", ".##..#..#.#..", "##...#....#.#", "#.....####..#", "............."]
CURL = ["######", "##..##", "#.#..#", "#.##.#", "#....#", ".####."]
CURL = ["######.", "#...##.", "#.#..#.", "#.##.#.", "##...#.", ".####.."]
def plan(W, right):
    """how the stone lies at every dot: above 0 it stands out, below it is cut in"""
    t = np.zeros((H, W)); add = np.zeros((H, W), bool); n = len(WAVE[0]); off = 130+2 if right else 0
    for x in range(W):
        for j, row in enumerate(WAVE):
            if row[(x+off) % n] == '#': t[36+j, x] = 1
            elif j and WAVE[j-1][(x+off) % n] == '#': t[36+j, x] = -1
    posts = ((16, 21), (62, 69), (126, 130)) if right else ((14, 22), (57, 66), (83, 89), (106, 111))
    for a, b in posts:
        w = b-a; t[43:, a:b] = 0; m = (w-1)/2
        for y in range(43, H):
            i = int(round(a+m+np.sin((y-43)*2*np.pi/15.)*max(.9, m-1.4))); t[y, i] = .85
            if i+1 < b: t[y, i+1] = -.85
    return t, add
def soft(t):          # worn: no edge of it is sharp any more
    from scipy.ndimage import gaussian_filter; return .82*t+.18*gaussian_filter(t, .8)
def carve(o, frame, body, right, up, deep=.46):
    """o: the picture; frame, body: what of it is stone she lies on, what is she. The stone keeps its own spots; the carving only bends the light on it"""
    from scipy.ndimage import gaussian_filter
    W = o.shape[1]; t, add = plan(W, right); t = soft(t); yy, xx = np.indices((H, W)); l = o[..., :3].astype(float)@(.3, .59, .11); r = np.random.default_rng(11)
    n = gaussian_filter(r.normal(size=(H, W)), 1.3); n /= n.std(); own = 66+9*n+r.normal(size=(H, W))*3; calm = gaussian_filter(l*frame, 1.3)/np.maximum(gaussian_filter(frame.astype(float), 1.3), .05); l = np.where(frame, l*.42+calm*.58, l)          # spots like the rest of it has
    near = body | np.roll(body, 1, 0) | np.roll(body, 2, 0); shade = 1-.45*gaussian_filter(near.astype(float), 1.5); beam = yy < 43; base = np.where(beam, np.maximum(l, own*shade), np.maximum(l, own*.86))
    worn = np.clip(gaussian_filter(body.astype(float), 1.8)*1.1, 0, .6); v = base*(1+np.where(t > 0, deep*1.05, deep*1.35)*t*(1-worn)); e = frame & ~np.roll(frame, 1, 0) & (yy >= 34); v = np.where(e, v*1.16, v); e2 = frame & (yy == 42) ; v = np.where(e2, v*.86, v)
    z = frame & (yy >= 34); o[z, :3] = up(np.clip(v, 9, 160))[z]; return o, t, z
