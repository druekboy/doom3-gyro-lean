"""Doom Zoom: three small clouds, the way they are carved into her bar, for the air she has flown through. wisp.py graphicsdir"""
import sys, math, numpy as np
from PIL import Image
W, H = 46, 20
def cloud(lobes, tail):
    Z = np.full((H, W), -1.); L = np.zeros((H, W)); yy, xx = np.mgrid[0:H, 0:W].astype(float)
    for x0, y0, x1, y1, r0, r1 in tail:
        t = np.clip(((xx-x0)*(x1-x0)+(yy-y0)*(y1-y0))/((x1-x0)**2+(y1-y0)**2), 0, 1); d = np.hypot(xx-x0-(x1-x0)*t, yy-y0-(y1-y0)*t)/(r0+(r1-r0)*t); Z = np.where((d < 1) & (Z < 0), .55-.3*(yy-H/2)/H-.2*d, Z)
    for i, (x, y, r, w) in enumerate(lobes[::-1]):
        d = np.hypot(xx-x, yy-y)/r; m = d < 1; Z = np.where(m, .95-.45*((yy-y)/r+1)/2-.10*d**4, Z); L = np.where(m, d > 1-1.15/r, L)
        if w:
            for a in np.linspace(0, 1, 90): q = r*(.72-.60*a); th = w*a*2*math.pi*1.15+math.pi*.5; px, py = int(round(x+math.cos(th)*q)), int(round(y-math.sin(th)*q)); L[py, px] = 1
    C = np.array([(150, 128, 92), (190, 168, 126), (222, 206, 166), (242, 232, 204), (255, 252, 238)], float); o = np.zeros((H, W, 4), 'uint8'); on = Z >= 0; o[on, :3] = C[np.clip((Z[on]*5).astype(int), 0, 4)]; o[on, 3] = 255; k = on & (L > 0); o[k, :3] = (128, 104, 70); return o
S = [([(20, 10, 7, 1), (29, 12, 5, -1), (12, 13, 4, 0)], [(4, 16, 30, 16, 1.2, 2.4), (28, 16, 43, 14, 2., .8)]), ([(16, 11, 5.5, 1), (24, 9, 6.5, 1), (32, 12.5, 4, 0)], [(3, 15, 22, 16, .8, 2.2), (24, 16, 42, 16, 2.2, .9)]), ([(24, 11, 5.5, -1), (16, 13, 3.6, 0)], [(6, 16, 24, 16, .8, 1.9), (24, 16, 38, 13.5, 1.8, .7)])]
for i, (a, b) in enumerate(S): Image.fromarray(cloud(a, b)).save(f'{sys.argv[1]}/GNWISP{i}.png', optimize=True)
