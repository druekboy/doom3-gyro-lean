import sys; sys.path.insert(0,'/home/claude/uz/sculpt')
import numpy as np; from PIL import Image
from scipy.ndimage import gaussian_filter
K=3.6; KX=3.; BG=Image.open('/tmp/mk/bg1.png').convert('RGB'); H=72; W0=280
def small(p,sharp=.8):
    im=np.asarray(Image.open(p).convert('RGBA'),float)/255; pm=im.copy(); pm[...,:3]*=im[...,3:]; q=np.stack([np.asarray(Image.fromarray(pm[...,k].astype('f4')).resize((W0,H),Image.BOX)) for k in range(4)],-1); al=q[...,3]; c=q[...,:3]/np.maximum(al,.02)[...,None]
    bl=np.stack([gaussian_filter(c[...,k]*al,1.)/np.maximum(gaussian_filter(al,1.),.02) for k in range(3)],-1); return np.clip(c+(c-bl)*sharp,0,1),al>.5
def ramp():     # the stone that is there now, from dark to light
    a=np.asarray(BG).reshape(720,1280,3); cols=[]
    for x0,y0,x1,y1 in ((185,575,380,612),(900,565,960,610),(1085,590,1275,605),(20,550,60,590)): cols.append(a[y0:y1,x0:x1].reshape(-1,3))
    c=np.vstack(cols).astype(float); c=c[(c[:,1]>=c[:,2]-2)&(np.abs(c[:,0]-c[:,1])<26)&(c.max(1)>14)]; c=np.unique(c,axis=0); l=c@(.3,.59,.11); o=np.argsort(l); return c[o],l[o]
R,L=ramp()
def stone(p,g=1.25,seed=1):
    c,m=small(p,1.); l=c.mean(-1); v=l[m]; lo,hi=np.percentile(v,2),np.percentile(v,98.5); t=np.clip((l-lo)/(hi-lo),0,1)**1.45; rng=np.random.default_rng(seed); n=gaussian_filter(rng.normal(size=t.shape),1.2); n/=n.std(); t=np.clip(t+.018*n,0,1); want=10+(L.max()-10)*t; i=np.searchsorted(L,want).clip(0,len(L)-1); i=np.clip(i+rng.integers(-1,2,i.shape),0,len(L)-1); o=np.zeros((H,W0,4),'uint8'); o[...,:3]=R[i]; o[...,3]=m*255; return o
def outline(o,ink=(0,0,0)): return o
def put(img,o,bgim,full=True):
    """o: 280 x 72, left part 0..128, right part 150..280"""
    out=bgim.copy().convert('RGBA'); s=Image.fromarray(o)
    L_=s.crop((0,0,129,H)).resize((round(129*KX),round(H*K)),0); R_=s.crop((150,0,280,H)).resize((round(130*KX),round(H*K)),0)
    out.alpha_composite(L_,(0,720-round(H*K))); out.alpha_composite(R_,(1280-round(130*KX)+6,720-round(H*K))); return out
def clean(bg):          # the picture without the old stone: only what is in its windows
    a=np.asarray(bg).copy(); b=a.copy()
    # floor from the free middle of the picture, mirrored to both sides
    f=a[540:720,390:560]; 
    for x in range(0,390): a[540:720,x]=f[:,(x%340) if (x%340)<170 else 339-(x%340)]
    g=a[540:720,710:890]
    for x in range(890,1280): a[540:720,x]=g[:,((1279-x)%360) if ((1279-x)%360)<180 else 359-((1279-x)%360)]
    r=lambda x0,y0,x1,y1:(round(x0*KX),round(720-(200-y0)*K),round(x1*KX),720)
    for x0,y0,x1 in ((3,170,15),(21,171,58),(65,170.5,84),(88,170.5,107)): X0,Y0,X1,Y1=r(x0,y0,x1,200); a[Y0:Y1,X0:X1]=(10,7,7); 
    for q in ((4,171,14),(27,173,52),(66,171,83),(89,171,106)): X0,Y0,X1,Y1=r(*q,200); a[Y0:Y1,X0:X1]=b[Y0:Y1,X0:X1]
    for x0,y0,x1 in ((66,171.5,107),(2,170,59)): X0,Y0,X1,Y1=1280-round(x1*KX),round(720-(200-y0)*K),1280-round(x0*KX),720; a[Y0:Y1,X0:X1]=b[Y0:Y1,X0:X1]
    return Image.fromarray(a)
if __name__=='__main__':
    c=clean(BG); out=Image.new('RGB',(1280,3*300)); 
    for i,w in enumerate('abc'): im=put(None,stone(f'/tmp/mk/hud_{w}_stone.png'),c); im.save(f'/tmp/mk/in_{w}.png'); out.paste(im.convert('RGB').crop((0,425,1280,720)),(0,i*300))
    out.save('/tmp/mk/a.png')
