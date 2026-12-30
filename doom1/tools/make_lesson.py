#!/usr/bin/env python3
"""Gyro Lean: what the lessons need: the screen's housing, a gamepad with a light behind every button, key caps, the ring
on the floor. All of it our own, drawn with sums. usage: make_lesson.py graphicsdir"""
import sys, struct, zlib
import numpy as np
from PIL import Image, ImageDraw
out = sys.argv[1]
HUES = [(255,36,56),(255,132,0),(255,232,28),(40,236,72),(28,150,255),(196,64,255)]
def lerp(a, b, t): return tuple(int(x+(y-x)*t) for x, y in zip(a, b))
def rgba(img): return img.convert('RGBA')

# the housing: a dark plastic box with a window, bolts, vents and a stripe of its colours. 192 x 184
W, H = 192, 184
im = Image.new('RGBA', (W, H), (0,0,0,0)); d = ImageDraw.Draw(im); rng = np.random.default_rng(5)
def box(x0, y0, x1, y1, base, r=6):
    d.rounded_rectangle((x0, y0, x1, y1), r, fill=(8,6,12,255))
    for i in range(1, 4): d.rounded_rectangle((x0+i, y0+i, x1-i, y1-i), max(r-i, 1), fill=lerp(base, (190,196,214), .42-.13*i)+(255,))
    d.rounded_rectangle((x0+4, y0+5, x1-3, y1-3), max(r-3, 1), fill=lerp(base, (0,0,0), .25)+(255,))
    d.rounded_rectangle((x0+4, y0+4, x1-4, y1-4), max(r-3, 1), fill=base+(255,))
box(0, 0, W-1, 117, (52,50,64)); box(6, 112, W-7, H-1, (44,42,56))
d.rectangle((9, 8, W-10, 109), fill=(6,4,10,255)); d.rectangle((10, 9, W-11, 108), fill=(26,24,34,255)); d.rectangle((12, 10, W-13, 107), fill=(0,0,0,0))
for x in range(12, W-12): d.line((x, 113, x, 115), fill=lerp(HUES[(x-12)*6//(W-24)], (255,255,255), .15)+(255,))
for x, y in ((5,5),(W-6,5),(5,112),(W-6,112),(12,H-8),(W-13,H-8)):
    d.ellipse((x-2,y-2,x+2,y+2), fill=(20,18,28,255)); d.ellipse((x-1,y-2,x+1,y), fill=(168,172,190,255))
a = np.array(im); n = rng.normal(0, 5, (H, W, 1)); m = a[..., 3:] > 0
a[..., :3] = np.where(m, np.clip(a[..., :3] + n*(a[..., :3].max(2, keepdims=True) > 20), 0, 255), 0); Image.fromarray(a).save(f'{out}/GNSCRF.png')

# the pad, 120 x 62, from the front and a little from above
PW, PH = 120, 62
def pad():
    im = Image.new('RGBA', (PW, PH), (0,0,0,0)); d = ImageDraw.Draw(im)
    for grow, c in ((2, (6,4,10)), (1, (112,116,134)), (0, (74,76,92))):
        d.ellipse((8-grow, 12-grow, 52+grow, 50+grow), fill=c+(255,)); d.ellipse((PW-53-grow, 12-grow, PW-9+grow, 50+grow), fill=c+(255,))
        d.rounded_rectangle((26-grow, 11-grow, PW-27+grow, 42+grow), 7, fill=c+(255,))
        d.polygon([(10-grow,32),(4-grow,54),(9,60+grow),(18,59+grow),(34+grow,44)], fill=c+(255,)); d.polygon([(PW-11+grow,32),(PW-5+grow,54),(PW-10,60+grow),(PW-19,59+grow),(PW-35-grow,44)], fill=c+(255,))
    d.ellipse((12,14,48,30), fill=(88,90,108,255)); d.ellipse((PW-49,14,PW-13,30), fill=(88,90,108,255))
    return im
PART = dict(LT=((16,1,34,8),2), RT=((PW-35,1,PW-17,8),2), LB=((14,9,38,13),2), RB=((PW-39,9,PW-15,13),2),
    LS=((18,19,34,33),8), RS=((68,34,84,48),8), Y=((92,15,100,22),4), B=((99,22,107,29),4), A=((92,29,100,36),4), X=((85,22,93,29),4),
    DU=((38,33,43,38),1), DD=((38,42,43,47),1), DL=((33,38,38,42),1), DR=((43,38,48,42),1))
base = pad(); d = ImageDraw.Draw(base)
for k, ((x0,y0,x1,y1), r) in PART.items():
    d.rounded_rectangle((x0-1,y0-1,x1+1,y1+1), r+1, fill=(8,6,12,255)); d.rounded_rectangle((x0,y0,x1,y1), r, fill=(38,38,50,255))
    d.rounded_rectangle((x0+1,y0,x1-1,y0+max(1,(y1-y0)//3)), max(r-1,1), fill=(70,72,88,255))
    if k in ('LS','RS'): d.ellipse((x0+3,y0+3,x1-3,y1-3), fill=(26,26,36,255)); d.arc((x0+3,y0+3,x1-3,y1-3), 180, 330, fill=(96,98,116,255))
d.ellipse((56,18,64,26), fill=(20,18,28,255)); d.ellipse((58,20,62,24), fill=(60,62,78,255))
base.save(f'{out}/GNPAD.png')
for k, ((x0,y0,x1,y1), r) in PART.items():
    im = Image.new('RGBA', (PW, PH), (0,0,0,0)); d = ImageDraw.Draw(im)
    for g, a in ((4,60),(3,100),(2,150)): d.rounded_rectangle((x0-g,y0-g,x1+g,y1+g), r+g, fill=(255,255,255,a))
    d.rounded_rectangle((x0-1,y0-1,x1+1,y1+1), r+1, fill=(255,255,255,255)); d.rounded_rectangle((x0,y0+1,x1,y1), r, fill=(214,214,214,255)); d.rounded_rectangle((x0+1,y0+1,x1-1,y0+max(1,(y1-y0)//2)), max(r-1,1), fill=(255,255,255,255))
    im.save(f'{out}/GNPAD{k}.png')
# a key cap, the light in it is put on in the game. 40 x 26
for name, top, side in (('GNKEY', (78,80,98), (40,40,54)), ('GNKEYL', (255,255,255), (190,190,190))):
    im = Image.new('RGBA', (40, 26), (0,0,0,0)); d = ImageDraw.Draw(im)
    d.rounded_rectangle((0,0,39,25), 4, fill=(8,6,12,255)); d.rounded_rectangle((1,1,38,24), 3, fill=side+(255,)); d.rounded_rectangle((4,1,35,19), 3, fill=top+(255,)); d.line((6,2,33,2), fill=lerp(top,(255,255,255),.4)+(255,))
    im.save(f'{out}/{name}.png')
# the ring on the floor, 128 across, in steps: white, the light comes from the game
y, x = np.mgrid[0:128, 0:128] - 63.5; r = np.hypot(x, y)
for name, w, soft in (('GNRING', 3.5, 5), ('GNRINGB', 1.6, 2)):
    k = np.clip(1 - (np.abs(r - 56) - w) / soft, 0, 1); k = np.floor(k*4)/4
    a = np.zeros((128,128,4), np.uint8); a[..., :3] = 255; a[..., 3] = (k*255).astype(np.uint8); Image.fromarray(a).save(f'{out}/{name}.png')
    b = open(f'{out}/{name}.png', 'rb').read(); c = b'grAb' + struct.pack('>ii', 64, 64)		# its middle
    open(f'{out}/{name}.png', 'wb').write(b[:33] + struct.pack('>I', 8) + c + struct.pack('>I', zlib.crc32(c)) + b[33:])
