"""bladeball.py static-dir: the ball off the ignited blade: its flames as sprites (from GFLA, breathetoon.py), and its two sounds"""
import sys,struct,zlib,subprocess,numpy as np
S=sys.argv[1]
for k in range(3):
    for i in range(8):
        d=open(f'{S}/graphics/glean/GFLA{k}{i}.png','rb').read(); p=8+25
        c=b'grAb'+struct.pack('>ii',6,7)
        open(f'{S}/sprites/glean/GFB{"ABC"[k]}{"ABCDEFGH"[i]}0.png','wb').write(d[:p]+struct.pack('>I',8)+c+struct.pack('>I',zlib.crc32(c))+d[p:])
# the ball itself: white inside, and ragged tongues round it that go up
from PIL import Image
G=[231,183,147,107,59]; N=26; yy,xx=np.mgrid[:N,:N]-(N-1)/2.; rr=np.random.default_rng(11)
for f in range(4):
    a=np.arctan2(yy,xx); edge=9.3+1.3*np.sin(a*5+f*1.57)+1.1*np.sin(a*8-f*3.14+1)+np.clip(-yy,0,9)*.22*(np.sin(xx*1.5+f*1.57)>-.2)
    d=np.hypot(xx,yy+np.clip(-yy,0,1))/edge+rr.normal(0,.045,(N,N)); hot=np.hypot(xx,yy-1.5)/edge
    lv=np.clip((np.maximum(d,hot)*5.6-.9).astype(int),0,4)
    o=np.zeros((N,N,4),np.uint8); o[...,:3]=np.array(G)[lv][...,None]; o[...,3]=(d<1)*255; o[d>=1]=0
    Image.fromarray(o).save('/tmp/bb.png',optimize=True); b=open('/tmp/bb.png','rb').read(); c=b'grAb'+struct.pack('>ii',13,13)
    open(f'{S}/sprites/glean/GFBD{"ABCD"[f]}0.png','wb').write(b[:33]+struct.pack('>I',8)+c+struct.pack('>I',zlib.crc32(c))+b[33:])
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
