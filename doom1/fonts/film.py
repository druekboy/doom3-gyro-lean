import sys, subprocess, wave, numpy as np
sys.argv = ['', '/tmp/mk/2.png']; sys.path.insert(0, '/home/claude/uz/fonts'); import mock
from PIL import Image, ImageDraw, ImageFont
R = 44100; rng = np.random.default_rng(1); N = (mock.FR+6); D = N/30
T = lambda s: np.arange(int(R*s))/R; nz = lambda t: rng.uniform(-1, 1, len(t))
def band(x, lo, hi): F = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1/R); F[(f < lo) | (f > hi)] = 0; return np.fft.irfft(F, len(x))
def at(o, x, s, g=1): i = int(s*R); x = x[:max(0, len(o)-i)]; o[i:i+len(x)] += x*g
sq = lambda f, t: np.sign(np.sin(2*np.pi*f*t))
def sound(w, lead, off):
    o = np.zeros(int(R*D)); let, _, _ = mock.layout(mock.TEXT[0])
    if w == 'c': t = T(.32); at(o, band(nz(t), 60, 700)*np.sin(np.pi*t/.32)*.5, 0); t = T(.25); at(o, np.sin(2*np.pi*70*t)*np.exp(-t/.05)*1.+band(nz(t), 300, 2500)*np.exp(-t/.02)*.6, .30)
    if w == 'e': t = T(D-.4); at(o, (sq(120, t)*.03+band(nz(t), 3000, 9000)*.012)*np.minimum(1, (len(t)/R-t)*3), .1)
    if w == 'a': t = T(.4); at(o, np.sin(2*np.pi*(1200*t+1500*t*t))*.08*np.exp(-t/.2), .1)
    for i, (c, x, y, b, j) in enumerate(let):
        s = (off+b)/30; big = c.isupper()
        if w == 'a': t = T(.03); at(o, sq(1500 if not big else 1900, t)*np.exp(-t/.008)*(.16 if big else .10), s)
        if w == 'b': t = T(.05); at(o, (np.sin(2*np.pi*180*t)*.6+band(nz(t), 800, 4000)*.6)*np.exp(-t/.010)*(.55 if big else .32), s+.3); t = T(.12); at(o, sq(300+600*t/.12*4, t)*.03, s)
        if w == 'c': t = T(.04); at(o, band(nz(t), 1500, 6000)*np.exp(-t/.004)*(.9 if big else .5)+0*t, s); at(o, np.sin(2*np.pi*420*t)*np.exp(-t/.012)*.12, s)
        if w == 'd': t = T(.22); at(o, band(nz(t), 1800, 8000)*np.exp(-t/.07)*(.36 if big else .2)*(rng.random(len(t)) > .3), s); at(o, np.sin(2*np.pi*(90-60*t)*t)*np.exp(-t/.05)*(.5 if big else .2), s)
        if w == 'e': t = T(.07); at(o, np.sin(2*np.pi*(2400*t-9000*t*t))*np.exp(-t/.025)*(.16 if big else .09), s)
    return np.tanh(o*1.3)
fnt = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf', 30); V = []; A = []
W = [('a', mock.visor, 10), ('b', mock.digits, 6), ('c', mock.board, 14), ('d', mock.poison, 8), ('e', mock.beam, 8)]
p = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', '1280x720', '-r', '30', '-i', '-', '-c:v', 'libx264', '-crf', '17', '-pix_fmt', 'yuv420p', '/tmp/fonts/v.mp4'], stdin=subprocess.PIPE)
for n, (w, fn, off) in enumerate(W):
    for f in range(N):
        im = Image.fromarray(np.clip(fn(f, mock.TEXT[0]) if f < mock.FR else mock.BG, 0, 255).astype(np.uint8)); d = ImageDraw.Draw(im); d.rectangle([1222, 14, 1264, 58], fill=(0, 0, 0)); d.text((1234, 18), str(n+1), font=fnt, fill=(255, 255, 255)); p.stdin.write(im.tobytes())
        if f == 104: im.save(f'/tmp/fonts/{n+1}.png')
    A.append(sound(w, 0, off))
p.stdin.close(); p.wait(); a = np.concatenate(A); w = wave.open('/tmp/fonts/a.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((np.clip(a, -1, 1)*.8*32767).astype(np.int16).tobytes()); w.close()
