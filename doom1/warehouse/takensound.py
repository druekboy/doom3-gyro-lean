"""takensound.py static-dir: everything in your pockets is sucked out, brass and shells, and swallowed"""
import sys,subprocess,numpy as np
S=sys.argv[1]; R=44100; rng=np.random.default_rng(3); L=1.75; T=np.arange(int(L*R))/R; n=rng.normal(0,1,len(T))
def lp(x,f):
    y=np.zeros_like(x); a=0; k=1-np.exp(-2*np.pi*np.broadcast_to(np.asarray(f,float),x.shape)/R)
    for i in range(len(x)): a+=(x[i]-a)*k[i]; y[i]=a
    return y
u=np.clip(T/1.15,0,1); wind=(lp(n,300+5200*u**1.8)-lp(n,120+900*u))*(u**1.2)*(T<1.15)*2.0
drone=np.sin(2*np.pi*np.cumsum(46+70*u**2+4*np.sin(T*50))/R)*u*(T<1.15)*.35
x=wind+drone
t=.03
while t<1.12:          # brass on brass, and it comes faster and faster
    f=rng.choice([2350,2980,3420,4100,5200])*rng.uniform(.93,1.07); d=rng.uniform(28,60); i=int(t*R); m=min(len(x)-i,int(.16*R)); q=np.arange(m)/R; x[i:i+m]+=(np.sin(2*np.pi*f*q)+.6*np.sin(2*np.pi*f*1.53*q)+.35*np.sin(2*np.pi*f*2.71*q))*np.exp(-q*d)*rng.uniform(.10,.26); t+=rng.uniform(.5,1.4)*(.085-.055*t/1.12)
i=int(1.16*R); q=np.arange(len(x)-i)/R          # down it goes
x[i:]+=np.sin(2*np.pi*np.cumsum(190*np.exp(-q*13)+48)/R)*np.exp(-q*8.5)*1.5+lp(rng.normal(0,1,len(q)),500)*np.exp(-q*16)*3
g=np.clip((q-.16)/.02,0,1)*np.exp(-np.clip(q-.16,0,None)*15); x[i:]+=np.sin(2*np.pi*np.cumsum(70+90*np.exp(-np.clip(q-.16,0,None)*22))/R)*g*.9
x=np.tanh(x*1.15); x=x/abs(x).max()*.88; x[-2000:]*=np.linspace(1,0,2000)
subprocess.run(['ffmpeg','-v','error','-y','-f','s16le','-ar',str(R),'-ac','1','-i','-','-c:a','libvorbis','-q:a','3',f'{S}/sounds/glean/ammotaken.ogg'],input=(x*32767).astype('<i2').tobytes(),check=True)
