"""cornersound.py static-dir: a boot that catches the edge of a wall, and off it goes"""
import sys,subprocess,numpy as np
S=sys.argv[1]; R=44100; rng=np.random.default_rng(9); T=np.arange(int(.62*R))/R; n=rng.normal(0,1,len(T))
def lp(x,f):
    y=np.zeros_like(x); a=0; k=1-np.exp(-2*np.pi*np.broadcast_to(np.asarray(f,float),x.shape)/R)
    for i in range(len(x)): a+=(x[i]-a)*k[i]; y[i]=a
    return y
env=lambda a,d: np.minimum(1,T/a)*np.exp(-T*d)
kick=np.sin(2*np.pi*np.cumsum(150*np.exp(-T*38)+62)/R)*env(.001,17)*1.25+lp(n,2600)*env(.0008,55)*2.2          # the sole, and the stone under it
grit=(n-lp(n,2400))*(.4+.6*(rng.random(len(T)//260+1).repeat(260)[:len(T)]>.45))*env(.002,20)*.34          # a few crumbs
u=np.clip(T-.018,0,None); air=lp(lp(n,500+3600*np.sin(np.clip(u/.34,0,1)*np.pi)**1.4),4200)*np.sin(np.clip(u/.40,0,1)*np.pi)**1.5*1.9          # and the air you go through
x=kick+grit+air; x=np.tanh(x*1.1); x=x/abs(x).max()*.9; x[-1500:]*=np.linspace(1,0,1500)
subprocess.run(['ffmpeg','-v','error','-y','-f','s16le','-ar',str(R),'-ac','1','-i','-','-c:a','libvorbis','-q:a','3',f'{S}/sounds/glean/cornerhop.ogg'],input=(x*32767).astype('<i2').tobytes(),check=True)
