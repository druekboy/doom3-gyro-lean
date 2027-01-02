"""CONFRONT: the hole in the snow. Cut open from the side: lips of flesh, a throat in rings, teeth where there shouldn't be any, and light from far below. It swallows. pit.py static-dir"""
import sys, numpy as np; from PIL import Image
O = sys.argv[1]+'/textures/glean/rg'; hx = lambda c: np.array([int(c[i:i+2], 16) for i in (0, 2, 4)], float); BY = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]])/16.
W, H = 96, 76; y, x = np.mgrid[0:H, 0:W].astype(float); D = np.tile(BY, (H//4+1, W//4+1))[:H, :W]; FL = np.array([hx(c) for c in ('28000a', '5c0418', '980c24', 'd02838', 'f06058', 'ffb0a0')]); GL = np.array([hx(c) for c in ('100004', '3c0008', '8c1008', 'e04010', 'ff9020', 'ffe070')]); TOP = 12          # the snow is at this row
for f in range(4):
    p = f/4*2*np.pi; a = np.zeros((H, W, 4)); t = np.clip((y-TOP)/(H-TOP), 0, 1); c = W/2-.5
    half = 25-5*t+1.6*np.sin(y*.55-p)+1.0*np.sin(y*.21+1)          # how wide the throat is; rings run down it
    d = np.abs(x-c); wall = (d >= half) & (d < half+9+2*np.sin(y*.33+x*.1)) & (y >= TOP-1); ring = .5+.5*np.sin(y*.55-p+(d-half)*.35)
    v = .28+.52*ring*(1-np.clip((d-half)/11, 0, 1))+.10*np.sin(x*.9+y*.4); k = np.clip(np.floor(v*5+D), 0, 5).astype(int); a[wall, :3] = FL[k][wall]; a[wall, 3] = 255
    inn = (d < half) & (y >= TOP+1); g = np.clip(t*1.25-.25*(d/half)**2+.10*np.sin(y*.55-p)*(1-t), 0, 1); k = np.clip(np.floor(g*(4.1+.5*np.sin(p))+D*.9), 0, 5).astype(int); a[inn, :3] = GL[k][inn]; a[inn, 3] = 255
    # strands across it
    for q, (y0, s) in enumerate(((26, 1), (41, -1), (56, 1))): yy = y0+s*(x-c)*.12+((x-c)/half)**2*-5+1.5*np.sin(p+q); m = inn & (np.abs(y-yy) < 1.1); a[m, :3] = FL[2 if q % 2 else 3]
    # teeth, pointing in
    for s in (-1, 1):
        for q in range(6): ty = TOP+8+q*9+(4 if s > 0 else 0); hh = 25-5*(ty-TOP)/(H-TOP); u = (hh+1-s*(x-c)); w = 2.6-u*.34; m = (u > 0) & (u < 7.5) & (np.abs(y-ty-u*.45) < w); a[m, :3] = hx('f0dcb0'); a[m & (y-ty-u*.45 > w*.25), :3] = hx('a87850'); a[m, 3] = 255
    # the lips lie on the snow
    for s in (-1, 1):
        for r, (dx, dy, rx, ry) in enumerate(((27, 1, 9, 7.5), (36, 3, 8, 5.5), (43, 5, 5, 3.5))):
            q = np.hypot((s*(x-c)-dx)/rx, (y-TOP-dy+2+.8*np.sin(p+r))/ry); m = q < 1; n = .78-.5*q-.30*(y-TOP-dy+2)/ry+.12*np.sin(x*1.3+r); k = np.clip(np.floor(n*5+D), 0, 5).astype(int); a[m, :3] = FL[k][m]; a[m, 3] = 255; e = (q >= 1) & (q < 1.16); a[e, :3] = 0; a[e, 3] = 255
    for shut in (1, 0):
        b = a.copy()
        if shut:     # a skin has grown over it, and it holds him. Veins, and a place in the middle where it once closed
            sag = 1.6*(1-(d/27)**2)*(1+.3*np.sin(p)); m = (d < 27) & (y >= TOP) & (y < TOP+6+sag); u = (y-TOP)/(6+sag); vein = np.abs(np.sin(x*.42+y*.5+1.5*np.sin(x*.19))) < .2
            k = np.clip(np.floor((.86-.62*u-.35*np.exp(-(d/2.2)**2)+.07*np.sin(p+x*.3)-.22*vein)*5+D), 0, 5).astype(int); b[m, :3] = FL[k][m]; b[m, 3] = 255; e = (d < 27) & (y >= TOP+6+sag) & (y < TOP+7+sag); b[e, :3] = 0; b[e, 3] = 255
            for q in range(5): xx = c-20+q*10; ll = 5+4*((q*7) % 3)+1.5*np.sin(p+q*2); m = (np.abs(x-xx) < 1.2) & (y >= TOP+6) & (y < TOP+7+ll); b[m, :3] = FL[2+q % 2]; b[m, 3] = 255     # it drips
        else:        # torn: the rags of it hang from the edges
            for s in (-1, 1):
                u = 25-s*(x-c); m = (u > -2) & (u < 11) & (y >= TOP+u*.5) & (y < TOP+5+u*(.9+.3*np.sin(u*2+p))); k = np.clip(np.floor((.75-.05*u)*5+D), 0, 5).astype(int); b[m, :3] = FL[k][m]; b[m, 3] = 255
        Image.fromarray(b.astype('uint8')).quantize(28, method=Image.Quantize.FASTOCTREE).save(f'{O}/RGPIT{"AB"[1-shut]}{f}.png', optimize=True)
