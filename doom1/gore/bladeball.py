"""bladeball.py static-dir: the ball off the ignited blade, and what it loses on its way: the fire of shaders/glean/fire.fp as sprites (firedraw.py); and its two sounds"""
import sys,struct,zlib,subprocess,numpy as np
S=sys.argv[1]
from PIL import Image
sys.path.insert(0,'/home/claude/uz/gore'); from firedraw import torch,tongues,col
def put(name,f,h,t,per,shift,ox,oy):
    st,c=col(f,h,t,per,shift); c=c.astype(np.uint8); m=st>=0; yy,xx=np.nonzero(m); y0,y1,x0,x1=yy.min(),yy.max()+1,xx.min(),xx.max()+1; m,c=m[y0:y1,x0:x1],c[y0:y1,x0:x1]; u,i=np.unique(c[m],axis=0,return_inverse=True); q=np.zeros(m.shape,np.uint8); q[m]=i.ravel()+1
    ch=lambda k,b: struct.pack('>I',len(b))+k+b+struct.pack('>I',zlib.crc32(k+b)); H,W=q.shape
    b=b'\x89PNG\r\n\x1a\n'+ch(b'IHDR',struct.pack('>IIBBBBB',W,H,8,3,0,0,0))+ch(b'grAb',struct.pack('>ii',int(ox-x0),int(oy-y0)))+ch(b'PLTE',bytes(3)+u.tobytes())+ch(b'tRNS',b'\0')+ch(b'IDAT',zlib.compress(b''.join(b'\0'+r.tobytes() for r in q),9))+ch(b'IEND',b'')
    open(f'{S}/sprites/glean/{name}0.png','wb').write(b); return len(b)
tot=0; Y,X=np.mgrid[:56,:44]+.5; x,h=X-22,46-Y
for i in range(8):          # the ball: round and white in front, and all of it blown up and back
    t=400+i*2; d=np.hypot(x,h-9)/9.6; f=np.maximum(np.maximum(1.12-d,tongues(x,h,t,33,11.5,8,seed=5,whip=.7)),torch(x,h,t,38,11,fast=1.2,fine=1.7,seed=3.,tear=1.1,warp=.7)-.04); tot+=put('GFBD'+'ABCDEFGH'[i],f,h,t*1.6,6.5,2,22,37)
Y,X=np.mgrid[:44,:36]+.5; x,h=X-18,36-Y
for k in range(3):          # a lick that has let go: it rises, gets thin and tears
    for i in range(8):
        o=i/7.; t=100+k*90+i*2; f=np.maximum(torch(x*(1+.5*o),h-o*6,t,24-5*o,7.5*(1-.30*o),fast=1.3,fine=1.5,seed=k*5.,tear=1.1+.5*o,warp=.9),tongues(x,h-o*6,t,20,6.5,4,seed=k*3+2)-.05)-.62*o**1.5; f=np.where(f>.0,f,-1)
        if not (f>0).any(): f[30,18]=.05
        tot+=put('GFB'+'ABC'[k]+'ABCDEFGH'[i],f,h,t*1.6+k*40,6.,k*4+i//2,18,30)
print(tot,'bytes')
R=44100; rng=np.random.default_rng(4)
def lp(x,f):
    y=np.zeros_like(x); a=0
    f=np.broadcast_to(1-np.exp(-2*np.pi*np.asarray(f)/R),x.shape)
    for i in range(len(x)): a+=(x[i]-a)*f[i]; y[i]=a
    return y
def sq(f,duty=.5): return np.where(np.cumsum(f)/R%1<duty,1.,-1.)
def hold(x,n): return np.repeat(x[::n],n)[:len(x)]
def out(n,x):
    x=np.tanh(x*1.3); x=x/abs(x).max()*.85; x[-800:]*=np.linspace(1,0,800)
    subprocess.run(['ffmpeg','-v','error','-y','-f','s16le','-ar',str(R),'-ac','1','-i','-','-c:a','libvorbis','-q:a','3',f'{S}/sounds/glean/{n}.ogg'],input=(x*32767).astype('<i2').tobytes(),check=True)
# off it goes: a breath of fire with an old machine's voice in it, falling
T=np.arange(int(.55*R))/R; u=T/.55
n=rng.normal(0,1,len(T)); fire=lp(n,900+3800*np.exp(-T*9))*np.minimum(1,T/.012)*np.exp(-T*6.5)*3
f=880*np.exp(-T*5.5)+110; step=np.array([1,1.25,1.5,2])[(T*42).astype(int)%4]
chip=hold(sq(f*step,.25),6)*np.exp(-T*8)*.33
low=np.sin(2*np.pi*np.cumsum(150*np.exp(-T*10)+52)/R)*np.exp(-T*9)*.8
out('bladeball',fire+chip+low)
# and there it is
T=np.arange(int(.7*R))/R
n=hold(rng.normal(0,1,len(T)),5); boom=lp(n,350+5200*np.exp(-T*14))*np.exp(-T*6)*2.6
low=np.sin(2*np.pi*np.cumsum(190*np.exp(-T*16)+44)/R)*np.exp(-T*7)*1.3
sp=hold(sq(660*2**(((T*30).astype(int)*5%12)/12),.5),8)*np.exp(-T*9)*.22
out('bladeburst',boom+low+sp)
