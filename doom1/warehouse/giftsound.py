"""giftsound.py static-dir: the sword rises out of the dirt and turns in her light. A low breath, glass that sings higher and higher, steel in the air each time it comes round, and a chord when it is there"""
import sys,subprocess,numpy as np
S=sys.argv[1]; R=44100; rng=np.random.default_rng(11); L=4.1; T=np.arange(int(L*R))/R; x=np.zeros_like(T)
def lp(x,f):
    y=np.zeros_like(x); a=0; k=1-np.exp(-2*np.pi*np.broadcast_to(np.asarray(f,float),x.shape)/R)
    for i in range(len(x)): a+=(x[i]-a)*k[i]; y[i]=a
    return y
up=np.clip(T/1.3,0,1); n=rng.normal(0,1,len(T))
x+=np.sin(2*np.pi*np.cumsum(55+27*up)/R)*.34*np.minimum(1,T/.5)*np.clip((3.6-T)/.8,0,1)
for f,a,at in ((220,.20,.1),(330,.17,.35),(440,.16,.6),(554.4,.13,.85),(659.3,.13,1.1),(880,.10,1.35),(1318.5,.06,1.6)):
    e=np.clip((T-at)/.5,0,1)*np.clip((3.7-T)/.9,0,1); x+=a*e*(np.sin(2*np.pi*f*T+.8*np.sin(2*np.pi*5.1*T+f))+.3*np.sin(2*np.pi*f*2.003*T))
spin=np.cumsum(3+11*np.sin(np.pi*np.clip(T*35/92,0,1)))*35/R/360          # the same turning as in gyrolean_still.zs
w=(.5+.5*np.cos(4*np.pi*spin))**6; air=lp(n,2600)-lp(n,500); x+=air*w*1.5*np.clip(T/.4,0,1)*np.clip((3.3-T)/.3,0,1)
t=.15
while t<3.1:          # dust of light
    f=rng.choice([1760,2217,2637,3520,4435]); i=int(t*R); m=min(len(x)-i,int(.5*R)); q=np.arange(m)/R; x[i:i+m]+=np.sin(2*np.pi*f*q)*np.exp(-q*rng.uniform(9,18))*rng.uniform(.03,.09); t+=rng.uniform(.04,.17)
i=int(3.2*R); q=np.arange(len(x)-i)/R; x[i:]+=(lp(rng.normal(0,1,len(q)),900+6000*np.clip(q/.28,0,1))*np.clip(q/.28,0,1)**2*(q<.28))*2.2          # and it comes to your hand
x=np.tanh(x*1.1); x=x/abs(x).max()*.85; x[-3000:]*=np.linspace(1,0,3000)
subprocess.run(['ffmpeg','-v','error','-y','-f','s16le','-ar',str(R),'-ac','1','-i','-','-c:a','libvorbis','-q:a','3',f'{S}/sounds/glean/swordgift.ogg'],input=(x*32767).astype('<i2').tobytes(),check=True)
