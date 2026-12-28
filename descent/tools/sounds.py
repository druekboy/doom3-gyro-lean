import numpy as np, wave, os
R=22050; out='/home/claude/hell/mod/sounds'; os.makedirs(out,exist_ok=True); g=np.random.default_rng(6)
def save(n,x,v=.8):
    x=np.asarray(x); x=x/max(1e-9,abs(x).max())*v; w=wave.open(f'{out}/{n}.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
def t(s): return np.arange(int(R*s))/R
def low(x,f):
    a=1-np.exp(-2*np.pi*f/R); y=np.empty_like(x); s=0.
    for i,v in enumerate(x): s+=a*(v-s); y[i]=s
    return y
def thump(f,l): q=t(l); return np.sin(2*np.pi*(f*q+f*.8*(1-np.exp(-q*30))/30))*np.exp(-q*14)*np.minimum(1,q*400)
b=np.zeros(int(R*1.25)); a=thump(48,.3); c=thump(40,.35)*.8; b[:len(a)]+=a; b[int(.27*R):int(.27*R)+len(c)]+=c; save('heart',b+low(b,400)*.6,.95)
q=t(8.); d=sum(np.sin(2*np.pi*f*q)*(.5+.5*np.sin(2*np.pi*k/8*q+p)) for f,k,p in ((55,1,0),(82.5,2,1),(58.25,1,2),(110,3,.5))); n=low(low(g.normal(size=len(q)+R),300),300); n=n[:len(q)]*np.linspace(0,1,len(q))+n[-len(q):]*np.linspace(1,0,len(q)) if 0 else n[:len(q)]
f=int(.5*R); n[:f]=n[:f]*np.linspace(0,1,f)+n[-f:]*0; n[-f:]*=np.linspace(1,0,f); save('drone',d/4+n/abs(n).max()*.5,.45)
q=t(2.6); save('bell',sum(np.sin(2*np.pi*98*m*q)*np.exp(-q*(1.2+m*.7))*a for m,a in ((1,1),(2.02,.7),(2.98,.5),(4.1,.35),(5.4,.2),(.5,.6))),.9)
q=t(1.6); w=low(g.normal(size=len(q)),900); save('offer',w*np.exp(-((q-.8)/.35)**2)*3+np.sin(2*np.pi*(60*q+40*q*q))*np.exp(-((q-.9)/.4)**2),.85)
q=t(1.1); save('gift',sum(np.sin(2*np.pi*f*q)*np.exp(-q*5)*(q>s)*1. for f,s in ((220,0),(261.6,.08),(311.1,.16),(440,.26))),.6)
q=t(.22); save('mark',np.sign(np.sin(2*np.pi*(180-300*q)*q))*np.exp(-q*18)+g.normal(size=len(q))*np.exp(-q*50),.6)
q=t(.5); save('cannon',low(g.normal(size=len(q)),1800)*np.exp(-q*12)*3+thump(70,.5)*1.5,.98)
q=t(.09); save('click',g.normal(size=len(q))*np.exp(-q*120)+np.sin(2*np.pi*1900*q)*np.exp(-q*90)*.4,.4)
q=t(1.3); n=g.normal(size=len(q)); save('hiss',(n-low(n,2500))*np.exp(-q*2.6)*np.minimum(1,q*60),.5)
