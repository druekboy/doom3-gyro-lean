# Builds src/neo/renderer/GyroLeanPadIcon.h: the game's own controller button pictures
# recoloured in the crosshair's blue ("full tint").
# usage: make_pad_icon.py <dir with a,b,x,y,lb,rb,lt .png (RGBA)> out.h preview.png
import sys, numpy as np
from PIL import Image
d,out,prev=sys.argv[1:4]
F=np.array([126,179,179.]); S=4
def down(c,a,W,H):   # average with premultiplied colour, back to straight
    a=np.clip(a,0,1); p=np.dstack([c*a[...,None],a]).reshape(H,S,W,S,4).mean((1,3)); al=p[...,3:]
    return np.clip(np.dstack([np.where(al>0,p[...,:3]/np.maximum(al,1e-6),F),al*255]),0,255).round().astype('uint8')
def tint(L,a,W,H): return down(np.clip(F*(.22+.95*L[...,None]),0,255),a*.9,W,H)
lum=lambda T:(T[...,:3]@[.299,.587,.114])/255
res={}; ref=None
for n in 'abxy':
    N=64; W=N*S
    T=np.asarray(Image.open(f'{d}/{n}.png').crop((0,0,38,34)).transform((W,W),Image.EXTENT,(5.5,2.5,34.5,31.5),Image.BICUBIC)).astype(float)
    yy,xx=np.mgrid[0:W,0:W]; rr=np.hypot(xx+.5-W/2,yy+.5-W/2)*45/W
    white=np.clip((T[...,:3].min(-1)/255-.45)/.4,0,1); L=lum(T); body=(white<.05)&(rr<16)
    m=L[body].mean(); ref=ref or m
    L=L*white+np.minimum(L*ref/m,.75)*(1-white)      # every colour gets the A's body brightness
    res[n]=tint(L,np.clip(20.6-rr,0,1),N,N)
for n,w,h in (('lb',52,32),('rb',52,32),('lt',64,52)):
    im=Image.open(f'{d}/{n}.png').crop((0,0,w,h)); W,H=w*2,h*2
    T=np.asarray(im.resize((W*S,H*S),Image.BICUBIC)).astype(float)
    # light body with dark letters and outline: turned round so it reads like the others
    L=.27+.75*(1-np.clip(lum(T),0,1))
    res[n]=tint(L,np.clip((T[...,3]/255-.55)/.3,0,1),W,H)
with open(out,'w') as f:
    f.write("// Made by tools/make_pad_icon.py from the game's own controller button pictures\n")
    for n,a in res.items():
        v=a.reshape(-1); f.write('static const unsigned char gleanPad_%s[%d] =	// %dx%d\n{\n'%(n,v.size,a.shape[1],a.shape[0]))
        for i in range(0,v.size,32): f.write('\t'+','.join(map(str,v[i:i+32]))+',\n')
        f.write('};\n')
P=Image.new('RGB',(1600,400))
for k,bg in enumerate(((168,88,34),(25,27,30))):
    x=10; P.paste(bg,(0,k*200,1600,k*200+200))
    for n,a in res.items():
        w=180 if len(n)==1 else 250; h=180 if len(n)==1 else 154
        i=Image.fromarray(a).resize((w//4,h//4),Image.BILINEAR).resize((w,h),Image.BICUBIC); P.paste(i,(x,k*200+(200-h)//2),i); x+=w+20
P.save(prev)
