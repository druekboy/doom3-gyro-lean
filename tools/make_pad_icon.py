# Builds src/neo/renderer/GyroLeanPadIcon.h from the game's own button picture (38x34 RGBA).
# usage: make_pad_icon.py a.png out.h preview.png
import sys, numpy as np
from PIL import Image
src,out,prev=sys.argv[1:4]
F=np.array([126,179,179.])                 # the crosshair's blue
N=64; S=4; W=N*S
t=Image.open(src).convert('RGBA').crop((0,0,38,34))
T=np.asarray(t.transform((W,W),Image.EXTENT,(5.5,2.5,34.5,31.5),Image.BICUBIC)).astype(float)
yy,xx=np.mgrid[0:W,0:W]; rr=np.hypot(xx+.5-W/2,yy+.5-W/2)*45/W   # in screen pixels at 1440p
rgb=T[...,:3]; edge=np.clip((20.6-rr),0,1)
white=np.clip((rgb.min(-1)/255-.45)/.4,0,1)*edge; inner=np.clip(18.6-rr,0,1)
L=(rgb@[.299,.587,.114])/255
def down(c,a):   # average with premultiplied colour, back to straight
    a=np.clip(a,0,1); p=np.dstack([c*a[...,None],a]).reshape(N,S,N,S,4).mean((1,3)); al=p[...,3:]
    return np.clip(np.dstack([np.where(al>0,p[...,:3]/np.maximum(al,1e-6),F),al*255]),0,255).round().astype('uint8')
glass=down(F*(.45+.6*white[...,None]).clip(0,1.05),np.maximum(white*.85,inner*.42))
tint=down(np.clip(F*(.22+.95*L[...,None]),0,255),edge*.9)
with open(out,'w') as f:
    f.write('// Made by tools/make_pad_icon.py from the game\'s own A button picture\n#define GLEAN_PADICON_SIZE %d\n'%N)
    for n,a in (('gleanPadGlassA',glass),('gleanPadTintA',tint)):
        v=a.reshape(-1); f.write('static const unsigned char %s[%d] =\n{\n'%(n,v.size))
        for i in range(0,v.size,32): f.write('\t'+','.join(map(str,v[i:i+32]))+',\n')
        f.write('};\n')
P=Image.new('RGB',(1000,330))
for k,bg in enumerate(((168,88,34),(25,27,30))):
    for j,a in enumerate((glass,tint)):
        i=Image.fromarray(a).resize((45,45),Image.BILINEAR).resize((240,240),Image.BICUBIC); b=Image.new('RGB',(250,330),bg); b.paste(i,(5,45),i); P.paste(b,((k*2+j)*250,0))
P.save(prev)
