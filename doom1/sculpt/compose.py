import sys; sys.path.insert(0,'/home/claude/uz/sculpt')
import numpy as np; from clay import pixels; from PIL import Image
from scipy.ndimage import gaussian_filter
N=160; BAY=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16.
yy,xx=np.indices((N,N)).astype(float); rng=np.random.default_rng(8)
def fb(sx,sy,seed):
    r=np.random.default_rng(seed); o=0
    for k,a in ((1,.5),(2,.27),(4,.15),(8,.08)): q=gaussian_filter(r.normal(size=(N,N)),(sy/k,sx/k)); o=o+a*(q-q.mean())/q.std()
    return o
def quant(a,n): 
    from scipy.cluster.vq import kmeans2; f=a.reshape(-1,3); np.random.seed(1); c,_=kmeans2(f[rng.permutation(len(f))[:9000]],n,minit='++',iter=20); d=f+(np.tile(BAY,(N//4,N//4)).ravel()[:,None]-.5)*7; return c[((d[:,None]-c[None])**2).sum(-1).argmin(1)].reshape(a.shape)
def sky(beam):
    c=fb(16,5,3); l=np.clip(.35+.22*c,0,1); base=np.stack([26+66*l,20+46*l,40+74*l],-1)*np.clip(1.15-yy/150,.25,1)[...,None]
    glow=np.exp(-((xx-80)/34)**2-((yy-30)/44)**2)[...,None]; base+=glow*np.array((60,40,52))*(.6+.5*l[...,None])
    hz=128+3*fb(20,1,5)[0]; ground=yy>hz[None]; n=fb(5,2,9); g=np.stack([30+13*n,24+11*n,30+12*n],-1)*np.clip(.55+(yy-128)/42,.4,1.4)[...,None]; 
    # far rocks
    r=108+14*fb(9,1,12)[0]-16*np.exp(-((xx[0]-10)/22)**2)-14*np.exp(-((xx[0]-150)/22)**2)+10*np.exp(-((xx[0]-80)/30)**2); rk=yy>r[None]; base=np.where(rk[...,None],np.stack([17+5*n,13+4*n,24+6*n],-1),base); a=np.where(ground[...,None],np.clip(g,4,255),base)
    if beam:
        half=9+yy*.17; q=np.clip(1-np.abs(xx-80)/half,0,1)**.8; a=a+(q*(.35+.35*yy/N)*beam)[...,None]*np.array((255,214,140))*.62; e=np.exp(-((xx-80)/30)**2-((yy-150)/7)**2)[...,None]*beam; a+=e*np.array((210,170,105))*.7
    return quant(np.clip(a,0,255),26)
def layer(p,w,pal,sh=.6,g=1.1): return Image.fromarray(pixels(p,w,pal,sh,g))
def pic(x,d,h=None,beam=0,hx=0):
    im=Image.fromarray(sky(beam).astype('uint8')).convert('RGBA')
    from PIL import ImageChops
    for q,o in ((layer(x,N,40,.75,.88),-7 if beam else 0),(layer(d,N,40),3 if beam else 0)):
        z=Image.new('RGBA',(N,N)); z.paste(q,(o,0)); im.alpha_composite(z)
    if beam:
        a=np.asarray(im).astype(float); half=9+yy*.17; q=np.clip(1-np.abs(xx-80)/half,0,1)**.8; lv=np.floor((q*(.10+.16*yy/N)*beam+np.tile(BAY,(40,40))*.05)*20)/20; a[...,:3]+=lv[...,None]*np.array((255,214,140)); im=Image.fromarray(np.clip(a,0,255).astype('uint8'))
    if h: q=layer(h,68,30,.7,1.15); im.alpha_composite(q,(80-31,160-66))
    return im
a=pic('/tmp/mk/sx.png','/tmp/mk/sd.png'); b=pic('/tmp/mk/sxbow.png','/tmp/mk/sdbow.png','/tmp/mk/hlow.png',1.)
a.save('/tmp/mk/p1.png'); b.save('/tmp/mk/p2.png')
W=Image.new('RGBA',(1640,810),(0,0,0,255)); W.paste(a.resize((800,800),0),(5,5)); W.paste(b.resize((800,800),0),(825,5)); W.save('/tmp/mk/a.png')

from PIL import ImageDraw
big=Image.new('RGBA',(1640,900),(16,15,20,255)); 
for p,x in (('/tmp/mk/sx.png',-60),('/tmp/mk/sd.png',760)): pass
q=Image.open('/tmp/mk/sx.png').convert('RGBA').crop((0,100,570,860)); r=Image.open('/tmp/mk/sd.png').convert('RGBA').crop((470,100,960,860))
