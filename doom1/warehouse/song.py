"""song.py static-dir: the two of them have music of their own.
DRACO: everything she has is an overtone of one note nobody plays, 48 Hz: 432 is its ninth, 528 its eleventh. Those two take turns: one swells while the other sinks under it. Each of them is a
little different in your two ears (two Hertz down on the left, two up on the right), and with headphones that beats, slowly, four times a second. What the flute plays and what the chimes play are
the overtones between: 8 9 10 11 12 13 14 16, and no piano has those. One beat is a second, 35 tics: gyrolean_song.zs keeps time.
DRACEA: his name, as notes: D, Re, A, C, E, A. Minor, and out of an old transformer."""
import sys,subprocess,numpy as np
S=sys.argv[1]; R=44100; rng=np.random.default_rng(432); F0=48.
T=lambda s: np.arange(int(s*R))/R
def save(n,x,q=3,peak=.85,fade=.02):
    x=np.atleast_2d(x); x=x/np.abs(x).max()*peak; k=int(fade*R)
    if fade: x[:,-k:]*=np.linspace(1,0,k)
    subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(R),'-ac',str(x.shape[0]),'-i','-','-c:a','libvorbis','-q:a',str(q),f'{S}/sounds/glean/{n}.ogg'],input=x.T.astype('<f4').tobytes(),check=True); print(n,x.shape[0],round(x.shape[1]/R,2))
def band(x,lo,hi):
    X=np.fft.rfft(x); f=np.fft.rfftfreq(len(x),1/R); return np.fft.irfft(X*np.exp(-(np.log(np.maximum(f,1)/np.sqrt(lo*hi))/(.5*np.log(hi/lo)+1e-9))**2),len(x))
def room(x,s=3.2,wet=.45,lo=3800,ring=False):          # a cave with soft walls, another one for each ear
    n=int(s*R); out=[]
    for e in range(2):
        ir=rng.normal(0,1,n)*np.exp(-np.arange(n)/(R*s/5)); I=np.fft.rfft(ir); f=np.fft.rfftfreq(n,1/R); ir=np.fft.irfft(I/(1+(f/lo)**2),n); ir/=np.sqrt((ir**2).sum()); y=x if x.ndim==1 else x[e]; m=len(y) if ring else len(y)+n
        out.append((np.fft.irfft(np.fft.rfft(y,m)*np.fft.rfft(ir,m),m)*wet+np.pad(y,(0,m-len(y)))*(1-wet*.5)))
    return np.stack(out)
# ---- the two tones. Sixty-four seconds, and the end runs into the beginning: every frequency in it fits a whole number of times
def bed():
    L=64; t=T(L); w=lambda n,p=0: .5+.5*np.cos(2*np.pi*n*t/L+p)          # n swells in the whole of it
    a=w(2)**1.3; b=w(2,np.pi)**1.3; out=np.zeros((2,len(t))); far=np.zeros((2,len(t)))
    for e,d in ((0,-2),(1,2)):
        for g,who in ((432,a),(528,b)):
            p=(lambda f,ph=0: np.sin(2*np.pi*f*t+ph+.25*np.sin(2*np.pi*3*t/L)))
            brd=.30+.70*w(5,g)          # how much of the glass over it you hear: it comes and goes by itself
            out[e]+=(.14+.86*who)*(.50*p(g+d)+.20*p(g+d+.25)+.34*p(g/2+d/2)+.16*p(g/4+d/4)); far[e]+=(.14+.86*who)*brd*(.10*p(g*2+d*2)+.045*p(g*3+d)+.03*p(g*4-d))
        out[e]+=.16*np.sin(2*np.pi*48*t)*(.6+.4*w(3))+.15*np.sin(2*np.pi*(96+d/4)*t)*(.5+.5*w(4,1))+.10*(np.sin(2*np.pi*(480+d)*t)*w(1,2)+np.sin(2*np.pi*(624+d)*t)*w(1,2+np.pi))*w(8)          # (and far off two more of the family)
        air=np.fft.irfft(np.fft.rfft(rng.normal(0,1,len(t)))*np.exp(-(np.log(np.maximum(np.fft.rfftfreq(len(t),1/R),1)/900)/.8)**2),len(t)); far[e]+=air/air.std()*.020*(.3+.7*w(8,e*.9))
    save('dracobed',out+room(far,4.,.55,2600,True),1,.62,0)          # (the two of them stand still in the room: an echo would mix up what your ears get)
# ---- bamboo, and somebody breathing into it
def flute(notes,L):
    t=T(L); f=np.zeros_like(t); v=np.zeros_like(t); br=np.zeros_like(t); last=notes[0][2]
    for k,(at,dur,h,how) in enumerate(notes):
        i=int(at*R); j=min(len(t),int((at+dur)*R)); q=np.arange(j-i)/R; g=h*F0; frm=(last if how!='s' else h*.94)*F0; slide=.10 if how in('s','n') else .55 if how=='g' else .03          # s: from below, n: on, g: a long slide, t: a flick
        f[i:j]=g+(frm-g)*np.exp(-q/slide*2.2); vib=np.clip((q-.55)/1.1,0,1)*.0065; f[i:j]*=1+vib*np.sin(2*np.pi*(4.7+.5*np.sin(q*.9))*q)
        e=np.minimum(q/(.16 if how=='s' else .05),1)*np.clip((dur-q)/min(.35,dur*.4),0,1); swell=.72+.28*np.sin(np.pi*np.clip(q/dur,0,1))**.8; v[i:j]=np.maximum(v[i:j],e*swell*(.8 if how=='t' else 1)); br[i:j]+=np.exp(-q/.07)*(.9 if how!='t' else .4); last=h
    z=f==0; f[z]=np.interp(np.where(z)[0],np.where(~z)[0],f[~z]); k=int(.006*R); v=np.convolve(v,np.ones(k)/k,'same'); ph=2*np.pi*np.cumsum(f)/R; n=rng.normal(0,1,len(t))
    nz=band(n,1400,5200); nz/=nz.std(); lo=np.sin(ph+.9*band(n,20,160)/band(n,20,160).std()*.35)          # (the breath shakes the tone)
    x=v*(.78*lo+.17*np.sin(2*ph+.4)+.10*np.sin(3*ph+1)+.03*np.sin(4*ph))+nz*(.035*v+.055*br*np.minimum(1,v*3+.3))
    return room(np.pad(x,(0,int(.2*R))),3.4,.5,3200)
P={1:([(0,2.5,9,'s'),(2.5,.16,10,'t'),(2.66,2.9,11,'n'),(5.6,.14,12,'t'),(5.74,.3,11,'t'),(6.04,1.7,9,'g')],7.8),
   2:([(0,1.45,12,'s'),(1.45,.14,13,'t'),(1.6,.35,12,'t'),(2,2.4,13,'n'),(4.4,.5,12,'n'),(5,2.6,11,'g')],7.7),
   3:([(0,.62,8,'s'),(.62,.36,9,'n'),(1,.3,10,'n'),(1.3,.26,11,'n'),(1.56,.2,12,'n'),(1.76,.22,13,'t'),(2,2.9,14,'n'),(4.9,1,13,'g'),(5.9,1.8,11,'g')],7.8),
   4:([(0,1.1,11,'s'),(1.1,.12,11.5,'t'),(1.22,.2,11,'t'),(1.42,.12,11.5,'t'),(1.54,1.4,11,'n'),(3,1.9,10,'g'),(5,2.7,9,'g')],7.8),
   5:([(0,2.8,16,'s'),(2.8,1.1,14,'g'),(4,.9,13,'g'),(5,.9,11,'n'),(6,2,9,'g')],8.1),
   6:([(0,3,6,'s'),(3,.18,8,'t'),(3.2,4.4,7,'n')],7.8)}
def bell(h,s,d,bright=1.): t=T(s); g=h*F0; return sum(a*np.sin(2*np.pi*g*r*t+k)*np.exp(-t/(d/q)) for k,(r,a,q) in enumerate(((1,1,1),(1.003,.5,1.1),(2,.34*bright,1.7),(3.01,.16*bright,2.6),(4.2,.10*bright,4),(6.3,.05*bright,7))))*np.minimum(t/.0025,1)
def place(L,*p):
    x=np.zeros(int(L*R))
    for a,y in p: i=int(a*R); y=y[:len(x)-i]; x[i:i+len(y)]+=y
    return x
def gift():          # four seconds, a bar: it rises for two, and there it is; on the fourth beat it gets heavier, and at the end it is in your hand
    L=4.; t=T(L); u=np.clip(t/2,0,1); x=.30*np.sin(2*np.pi*np.cumsum(48+48*u)/R)*np.minimum(1,t/.4)*np.clip((3.9-t)/.5,0,1)
    for k,(h,at) in enumerate(((8,0),(9,.5),(10,1),(11,1.5),(12,1.75),(16,2))): x=x+place(L,(at,(.30+.05*k)*bell(h*(1 if h<16 else 1),2.6,.55+.08*k)))
    for h,a in ((9,.12),(11,.12),(18,.05),(22,.045)): x+=a*np.sin(2*np.pi*h*F0*t+.6*np.sin(2*np.pi*.5*t))*np.clip((t-1)/1,0,1)*np.clip((3.9-t)/.6,0,1)
    spin=np.cumsum(3+11*np.sin(np.pi*np.clip(t*35/112,0,1)))*35/R/360; n=rng.normal(0,1,len(t)); w=band(n,700,3200); x+=w/w.std()*(.5+.5*np.cos(4*np.pi*spin))**7*.10*np.clip(t/.5,0,1)*np.clip((3.6-t)/.3,0,1)          # steel in the air, each time it comes round
    q=np.clip((t-3.65)/.35,0,1); w=band(n,900,7000); x+=w/w.std()*q**2*.20; return room(x,2.6,.42,5000)
def ends():          # and time runs again: all of it at once, and it goes up and away
    return room(place(3.4,*[(.0+.028*k,(.5-.03*k)*bell(h,3.2,.9-.06*k)) for k,h in enumerate((9,11,12,14,16,18,22))],(0,.9*np.sin(2*np.pi*np.cumsum(96*np.exp(-T(1.2)*3)+48)/R)*np.exp(-T(1.2)/.35))),3.,.5,5200)
# ---- him
N={'D':36.708*2,'R':36.708*4,'A':55.,'C':65.406,'E':82.407,'a':110.}
def volt(g,s,hard=1.,det=.006):          # glass full of gas, on an old transformer
    t=T(s); saw=lambda f: 2*((f*t)%1)-1; x=sum(saw(g*(1+k*det)) for k in(-1,0,1))/3+.5*np.sign(np.sin(2*np.pi*g*2*t))*(.5+.5*np.sin(2*np.pi*60*t))+.22*saw(g*4.02)*(np.sin(2*np.pi*120*t)>.2)
    X=np.fft.rfft(x); f=np.fft.rfftfreq(len(x),1/R); return np.fft.irfft(X/(1+(f/(900+1700*hard))**2),len(x))
def name(at,each,tail,low=1.):
    L=at[-1]+tail; x=np.zeros(int(L*R))
    for k,(c,a) in enumerate(zip('DRACEa',at)):
        g=N[c]*low; s=L-a; t=T(s); y=volt(g,s,.5+.1*k); strike=np.exp(-t/each); hold=.34*np.clip((t)/.3,0,1); gate=np.where((t<.10)&(np.sin(2*np.pi*(31+5*k)*t)>.1),.25,1.); y=y*(strike+hold)*gate*np.minimum(t/.003,1); i=int(a*R); x[i:i+len(y)]+=y[:len(x)-i]*(.62+.05*k)
        c=T(.05); z=rng.normal(0,1,len(c))*np.exp(-c/.006); x[i:i+len(z)]+=.5*(z-band(z,20,900))
    t=T(L); x+=(.55*np.sin(2*np.pi*36.708*t)+.30*np.sin(2*np.pi*51.913*t+.5*np.sin(2*np.pi*.7*t)))*np.clip((t-at[0])/(at[-1]+.4),0,1)**1.5          # (under it a D and an A flat: they have never liked each other)
    return x*np.clip((L-t)/(tail*.62),0,1)
def sign():          # six tubes, one after the other, and then all of it opens up
    x=name((0,.17,.34,.51,.68,.86),.20,4.6); t=np.arange(len(x))/R; sw=band(rng.normal(0,1,len(x)),90,420); x+=sw/sw.std()*.22*np.exp(-((t-1.15)/.45)**2); return np.tanh(room(x,1.9,.30,2600)*.9)
def heave():         # the same, and he has the whole hall in his hands: two notes to every heave (hopHall: gyrolean_still.zs)
    return np.tanh(room(name((0,.20,.66,.86,1.29,1.50),.5,4.4,.5),2.6,.42,1500)*1.0)
if __name__=='__main__':
    bed()
    for k,(n,L) in P.items(): save(f'flute{k}',flute(n,L),2,.72,.3)
    save('chime',bell(9,2.2,.50),3,.7,.3); save('swordgift',gift(),3,.85,.2); save('songends',ends(),3,.85,.3); save('signon',sign(),3,.9,.1); save('dracea',heave(),3,.9,.1)
