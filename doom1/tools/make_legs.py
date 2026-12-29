import numpy as np, struct
from PIL import Image
d=open('/mnt/user-data/uploads/Ultimate Doom/base/DOOM.WAD','rb').read(); n,o=struct.unpack('<II',d[4:12])
for i in range(n):
    a,s,k=struct.unpack('<II8s',d[o+16*i:o+16*i+16])
    if k.rstrip(b'\0')==b'PLAYPAL': PAL=np.frombuffer(d[a:a+768],np.uint8).reshape(256,3); break
GREEN=list(range(117,128)); TAN=[131,132,152,153,154,155,156,157,158,159,9,10,11]; DARK=[96+i for i in range(4,16)]
W,H=320,240
V=lambda *a: np.array(a,float)
def cone(p,a,b,ra,rb):
    ba=b-a; t=np.clip(((p-a)@ba)/(ba@ba),0,1); return np.linalg.norm(p-a-t[...,None]*ba,axis=-1)-(ra+(rb-ra)*t), t
def ell(p,c,ax,r):          # ax: 3 rows of axes
    q=(p-c)@ax.T; k0=np.linalg.norm(q/r,axis=-1); k1=np.linalg.norm(q/(r*r),axis=-1); return k0*(k0-1)/np.maximum(k1,1e-6)
def box(p,c,ax,h,r):
    q=np.abs((p-c)@ax.T)-(h-r); return np.linalg.norm(np.maximum(q,0),axis=-1)+np.minimum(q.max(-1),0)-r
def smin(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1); return b+(a-b)*h-k*h*(1-h)
nrm=lambda v: v/np.linalg.norm(v)
def frame(up,back):         # boot: up = towards the toe, back = the way the instep looks
    u=nrm(up); b=nrm(back-(back@u)*u); s=np.cross(u,b); return np.stack([s,u,b])
class Leg:
    def __init__(s,hip,knee,ankle,toe,roll=.55): s.r=roll*(-1 if toe[0]>ankle[0]+2 else 1); s.h,s.k,s.a,s.t=map(lambda v:V(*v),(hip,knee,ankle,toe))
    def parts(s,p):
        # trousers with folds
        q=p+0; dt,t=cone(q,s.h,s.k,8.8,6.9); ds,u=cone(q,s.k,s.a,6.8,1.5)
        side=nrm(np.cross(s.k-s.h,V(0,1,0))); w=(q-s.k)@side
        fold=1.0*np.sin(u*34+w*.55+1.3*np.sin(w*.4+u*9))*np.exp(-((u-.06)/.16)**2)+.7*np.sin(u*46-w*.5)*np.exp(-((u-.5)/.12)**2)
        foldt=.95*np.sin(t*26+w*.6+1.5*np.sin(w*.45))*np.exp(-((t-.88)/.22)**2)+.35*np.sin((q@V(.5,.3,.2))*.9)
        tr=smin(dt+foldt,ds+fold,3.)
        # the trouser leg is tucked into the boot shaft
        ax=s.a-s.k; c=s.k+ax*.3; shaft,v=cone(p,c,s.a,7.3,5.5); shaft=shaft-.35*np.sin(v*17+.6*np.sin((p@V(.7,.3,0))*.5)); cuff,_=cone(p,s.k+ax*.28,s.k+ax*.34,7.9,7.8)
        up=s.t-s.a; F=frame(up,-nrm(s.a-s.k)+V(-s.r,.25,0)); L=np.linalg.norm(up)
        heel=s.a-F[1]*2.5-F[2]*1.
        toe=ell(p,s.a+F[1]*(L*.78)-F[2]*1.2,F,V(6.7,6.6,4.6)); mid=ell(p,s.a+F[1]*(L*.36)-F[2]*.2,F,V(4.5,9.0,5.4)); hl=ell(p,heel,F,V(4.8,5.2,5.6))
        boot=smin(smin(toe,mid,2.6),hl,2.6); boot=smin(boot,shaft,2.4)
        rr=(p-s.a)@F.T; hh=np.clip(rr[...,1],-3,L*.86); wd=4.9+2.5*np.clip(rr[...,1]/(L*.7),0,1)**1.5; so=np.maximum(np.hypot(rr[...,0],rr[...,1]-hh)-wd,np.abs(rr[...,2]+5.0)-1.7)
        so=np.minimum(so,np.maximum(np.hypot(rr[...,0],rr[...,1]+2.6)-5.3,np.abs(rr[...,2]+7.2)-1.6))
        # laces: ridges up the instep
        r=(p-s.a)@F.T; f=r[...,1]; x=r[...,0]
        lace=np.where((np.abs(x)<2.6)&(r[...,2]>1)&(f>-1)&(f<L*.62),np.sin(f*2.1+np.abs(x)*.5),0)
        sh=((p-c)@ax)/(ax@ax); y=(p-c)@side
        lace2=np.where((v>0.12)&(v<.96)&(np.abs(y)<2.4)&(p@V(0,1,0)>(c+v[...,None]*(s.a-c))@V(0,1,0)),np.sin(v*30+np.abs(y)*.5),0)
        seam=(np.abs(f-L*.66-.05*x*x)<.55)&(r[...,2]>-3); welt=(r[...,2]<-2.6)&(f>-8); return tr,boot-.25*(lace+lace2),cuff,so,np.where((lace+lace2)<-.25,.5,1.)*np.where(seam,.5,1)*np.where(welt,.62,1)
def scene(legs,p):
    ds=[];
    for L in legs:
        a,b,c,e,l=L.parts(p); ds.append(np.stack([a,b,c,e])); 
    m=np.min(np.stack(ds),0); return m
def tint(legs,p):
    P=[L.parts(p) for L in legs]; b=np.stack([q[1] for q in P]); return np.take_along_axis(np.stack([q[4] for q in P]),b.argmin(0)[None],0)[0]
def render(legs,seed=3,light=V(-.45,.8,-.35)):
    ys,xs=np.mgrid[0:H,0:W]; D=np.stack([(xs+.5-160)/160,-(ys+.5-100)*1.2/160,np.ones_like(xs,float)],-1); D/=np.linalg.norm(D,axis=-1,keepdims=True)
    t=np.full((H,W),8.); hit=np.zeros((H,W),bool); live=np.ones((H,W),bool)
    for _ in range(70):
        i=np.where(live); 
        if not len(i[0]): break
        p=D[i]*t[i][:,None]; m=scene(legs,p).min(0); t[i]+=m*.75; h=m<.06; hit[i]|=h; live[i]=~h&(t[i]<190)
    img=np.zeros((H,W),int)-1; i=np.where(hit); p=D[i]*t[i][:,None]; m=scene(legs,p); mat=m.argmin(0); e=.25
    N=np.stack([scene(legs,p+V(*(e if j==k else 0 for k in range(3)))).min(0)-scene(legs,p-V(*(e if j==k else 0 for k in range(3)))).min(0) for j in range(3)],-1); N/=np.linalg.norm(N,axis=-1,keepdims=True)+1e-9
    lam=np.clip(N@nrm(light),0,1); fill=np.clip(N@nrm(V(.8,.1,-.4)),0,1); rim=np.clip(-(N*D[i]).sum(-1),0,1)
    ao=np.clip(scene(legs,p+N*2.6).min(0)/2.6,0,1)
    lum=(.17+.66*lam+.12*fill)*(.45+.55*ao)*(.42+.58*rim**.6)
    rng=np.random.default_rng(seed); g=rng.normal(0,1,(H,W)); lum=lum+g[i]*.028
    lum=np.where(mat==1,lum*tint(legs,p)*1.1,lum)
    lum=np.clip((lum-.1)*1.12,0,.999)**1.12
    for k,ramp in enumerate((GREEN,TAN,TAN,DARK)):
        ramp=sorted(ramp,key=lambda c:-int(PAL[c].sum())); s=mat==k; v=lum[s]*(1 if k!=1 else .92)*(1 if k!=2 else .75)
        img[i[0][s],i[1][s]]=[ramp[min(int((1-x)*len(ramp)),len(ramp)-1)] for x in v]
    # dark seams where one part meets another, and a dark edge
    M=np.zeros((H,W),int)-1; M[i]=mat; Z=np.where(hit,t,999)
    out=np.zeros((H,W,4),np.uint8); ok=img>=0; out[ok,:3]=PAL[img[ok]]; out[ok,3]=255
    for ax,sg in((0,1),(0,-1),(1,1),(1,-1)):
        q=np.roll(Z,sg,ax); edge=ok&(q-Z>5); out[edge,:3]=(out[edge,:3]*.6).astype(np.uint8)
        mm=np.roll(M,sg,ax); seam=ok&(mm!=M)&(mm>=0)&(np.abs(q-Z)<4)&(M!=3); out[seam,:3]=(out[seam,:3]*.68).astype(np.uint8)
    # back onto the palette
    c=out[ok,:3].astype(int); P=PAL.astype(int); out[ok,:3]=PAL[((c[:,None]-P[None])**2).sum(-1).argmin(1)]
    return Image.fromarray(out)
OUT=lambda lift=0,sw=0: Leg((-9,-44,8),(-15+sw*.4,-29+lift*.5,45),(-14+sw,-26+lift,84),(-15+sw*1.3,-5+lift,91))
TUCK=lambda b=0: Leg((11,-46,8),(25,-21+b,42),(1,-37+b,62),(-10,-31+b,69))
BOTH=lambda lift=0: Leg((9,-44,8),(15,-30+lift*.5,45),(19,-30+lift,80),(23,-10+lift,87))

import zlib,os,sys
mix=lambda a,b,t:[x+(y-x)*t for x,y in zip(a,b)]
P0=((-10,-50,6),(-13,-52,26),(-13,-74,44),(-15,-62,54))           # out of sight
P1=((-10,-46,8),(-18,-38,44),(-18,-42,80),(-26,-31,90))           # slide: low, out of the way
P1b=((-10,-46,8),(-18,-37.6,44),(-18.4,-41.2,80),(-27,-30,89.6))
PC=((-9,-46,6),(-13,-22,38),(-12,-36,58),(-14,-20,70))              # knee up
PK=((-9,-44,6),(-10,-21,46),(-5,-15,80),(-9,6,84))                  # the kick
TU0=((11,-54,8),(23,-54,30),(4,-66,50),(-6,-60,58)); TU=((11,-50,8),(24,-31,42),(1,-45,62),(-10,-40,69))
L=lambda q: Leg(*q)
def png(im,path):
    box=im.getbbox(); 
    if not box: im=im.crop((0,0,1,1)); box=(0,0,1,1)
    else: im=im.crop(box)
    im.save(path); b=open(path,'rb').read(); d=struct.pack('>ii',-box[0],-box[1]); c=b'grAb'+d
    open(path,'wb').write(b[:33]+struct.pack('>I',8)+c+struct.pack('>I',zlib.crc32(c))+b[33:])
def frames(v):
    lerp=lambda a,b,t:[mix(x,y,t) for x,y in zip(a,b)]
    def f(lead,o): return [L(lead)]+([L(lerp(TU0,TU,o))] if v=='S' else [])
    a=[f(lerp(P0,P1,.4),.4),f(lerp(P0,P1,.78),.78),f(P1,1),f(P1b,.99)] if v=='S' else [f(lerp(P0,PC,.5),0),f(lerp(P0,PC,.85),0)]
    return a+[f(PC,1),f(lerp(PC,PK,.55),1),f(PK,1)]
if __name__=='__main__':
    os.makedirs('out',exist_ok=True); S=Image.new('RGB',(7*324,2*244),(70,66,60))
    for j,(v,n) in enumerate((('S','GLSL'),('K','GLKI'))):
        for k,g in enumerate(frames(v)):
            im=render(g,seed=3); S.paste(im,(k*324,j*244),im); png(im,f'out/{n}{"ABCDEFG"[k]}0.png')
    S.save('s.png')
