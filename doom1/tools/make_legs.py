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
        ax=s.a-s.k; c=s.k+ax*.3; shaft,v=cone(p,c,s.a,7.3,5.5); shaft=shaft-.16*np.sin(v*17+.6*np.sin((p@V(.7,.3,0))*.5)); cuff,_=cone(p,s.k+ax*.28,s.k+ax*.34,7.9,7.8)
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
        seam=(np.abs(f-L*.66-.05*x*x)<.55)&(r[...,2]>-3); welt=(r[...,2]<-2.6)&(f>-8); return tr,boot-.25*(lace+lace2),cuff,so,np.where((lace+lace2)<-.25,.34,1.)*np.where((lace+lace2)>.55,1.35,1.)*np.where(seam,.5,1)*np.where(welt,.62,1)
def scene(legs,p):
    ds=[];
    for L in legs:
        a,b,c,e,l=L.parts(p); ds.append(np.stack([a,b,c,e])); 
    m=np.min(np.stack(ds),0); return m

G3=np.random.default_rng(7).random((32,32,32))
def vn(p):                  # value noise
    q=np.floor(p).astype(int); f=p-q; f=f*f*(3-2*f); r=0
    for a in(0,1):
        for b in(0,1):
            for c in(0,1): r=r+G3[(q[...,0]+a)%32,(q[...,1]+b)%32,(q[...,2]+c)%32]*(f[...,0] if a else 1-f[...,0])*(f[...,1] if b else 1-f[...,1])*(f[...,2] if c else 1-f[...,2])
    return r
def fbm(p,n=4): return sum(vn(p*2.03**k+k*7.1)*.5**k for k in range(n))/sum(.5**k for k in range(n))
def tint(legs,p):
    P=[L.parts(p) for L in legs]; b=np.stack([q[1] for q in P]); return np.take_along_axis(np.stack([q[4] for q in P]),b.argmin(0)[None],0)[0]
SS=3
def local(legs,p):          # coordinates that move with the leg: along it, around it
    best=None
    for L in legs:
        d1,t=cone(p,L.h,L.k,8.8,6.9); d2,u=cone(p,L.k,L.a,6.8,4)
        ax=nrm(L.k-L.h); bx=nrm(L.a-L.k); up=V(0,1,0)
        w1=np.stack([(p-L.k)@ax,(p-L.k)@nrm(np.cross(ax,up)),(p-L.k)@nrm(np.cross(np.cross(ax,up),ax))],-1)
        w2=np.stack([(p-L.k)@bx,(p-L.k)@nrm(np.cross(bx,up)),(p-L.k)@nrm(np.cross(np.cross(bx,up),bx))],-1)
        d=np.minimum(d1,d2); q=np.where((d1<d2)[...,None],w1,w2); kn=np.exp(-(q[...,0]/9)**2)
        if best is None: best=[d,q,kn]
        else:
            m=d<best[0]; best=[np.where(m,d,best[0]),np.where(m[...,None],q,best[1]),np.where(m,kn,best[2])]
    return best[1],best[2]
def bump(legs,p,mat):
    q,kn=local(legs,p)
    # creases: sharp valleys that run across the limb, thickest around the knee
    w=fbm(q*V(.09,.07,.07),3)
    c1=1-np.abs(np.sin(q[...,0]*.42+q[...,1]*.16+w*11)); c2=1-np.abs(np.sin(q[...,0]*.85-q[...,1]*.22+w*17+2))
    soft=np.clip((fbm(q*.11+31,2)-.38)*4,0,1); cloth=-(c1**2.2)*(.20+.55*kn)*soft-(c2**3)*(.10+.22*kn)*soft+.45*fbm(q*.33,2)+.07*vn(q*2.6)
    leather=.30*fbm(q*.35+5,3)+.12*fbm(q*1.6,2)-.10*(1-np.abs(np.sin(q[...,0]*.75+w*9)))**5
    return np.where(mat==0,cloth,np.where(mat==3,.12*vn(q*2.2),leather))
BASE=np.array([[52,76,38],[92,72,50],[66,52,37],[40,37,34]],float)
def render(legs,seed=3,light=V(-.5,.85,-.25)):
    w,h=W*SS,H*SS; ys,xs=np.mgrid[0:h,0:w]; D=np.stack([((xs+.5)/SS-160)/160,-((ys+.5)/SS-100)*1.2/160,np.ones_like(xs,float)],-1); D/=np.linalg.norm(D,axis=-1,keepdims=True)
    # only where something is
    lo=np.zeros((h,w),bool); lo[1::SS,1::SS]=True
    def march(sel,steps=64):
        t=np.full(len(sel[0]),8.); live=np.ones(len(t),bool); hit=np.zeros(len(t),bool); dd=D[sel]
        for _ in range(steps):
            i=np.where(live)[0]
            if not len(i): break
            m=scene(legs,dd[i]*t[i][:,None]).min(0); t[i]+=m*.75; g=m<.05; hit[i]|=g; live[i]=~g&(t[i]<170)
        return t,hit
    s1=np.where(lo); _,h1=march(s1); near=np.zeros((h,w),bool); near[s1[0][h1],s1[1][h1]]=True
    from scipy.ndimage import binary_dilation
    s=np.where(binary_dilation(near,iterations=SS+2)); t,hit=march(s); s=(s[0][hit],s[1][hit]); t=t[hit]; p=D[s]*t[:,None]
    mat=scene(legs,p).argmin(0); e=.16
    def f(q): return scene(legs,q).min(0)-bump(legs,q,mat)
    N=np.stack([f(p+V(*(e if j==k else 0 for k in range(3))))-f(p-V(*(e if j==k else 0 for k in range(3)))) for j in range(3)],-1); N/=np.linalg.norm(N,axis=-1,keepdims=True)+1e-9
    l=nrm(light); lam=np.clip(N@l,0,1); view=-D[s]; hv=(l+view); hv/=np.linalg.norm(hv,axis=-1,keepdims=True); spec=np.clip((N*hv).sum(-1),0,1)
    ao=np.clip(scene(legs,p+N*2.4).min(0)/2.4,0,1)*.6+np.clip(scene(legs,p+N*6).min(0)/6,0,1)*.4
    # light that comes past other parts of the leg
    sh=np.ones(len(t)); 
    for k in(2.5,5,9,14,20): sh=np.minimum(sh,np.clip(scene(legs,p+N*.8+l*k).min(0)/(k*.22),0,1))
    lum=.13+.80*lam*(.25+.75*sh)+.10*np.clip(N@nrm(V(.9,.2,-.3)),0,1)
    lum*=(.30+.70*ao)
    q,kn=local(legs,p); dirt=fbm(q*.16+3,4); grain=fbm(q*.9+9,3)
    c=BASE[mat]*(1.55*lum)[:,None]*(.78+.44*grain)[:,None]
    c*=(1-.46*np.clip((dirt-.46)*3.2,0,1))[:,None]                                  # grime
    brown=np.clip((fbm(q*.13+21,3)-.52)*3,0,1)[:,None]*.35; c=c*(1-brown)+c.mean(-1,keepdims=True)*V(1.05,1.0,.74)*brown
    lea=(mat==1)|(mat==2); c[lea]+=(np.array([120,112,92])*(spec[lea]**10*sh[lea]*.55)[:,None]); c[lea]*=np.where(mat[lea]==1,.35+.65*tint(legs,p)[lea],1)[:,None]
    so=mat==3; c[so]+=np.array([70,68,64])*(spec[so]**20*.4)[:,None]
    buf=np.zeros((h,w,4)); mb=np.zeros((h,w)); mb[s[0],s[1]]=np.where(mat==0,1,-1); buf[s[0],s[1],:3]=np.clip(c,0,255); buf[s[0],s[1],3]=1
    b=buf.reshape(H,SS,W,SS,4).sum((1,3)); cov=b[...,3]/(SS*SS); col=b[...,:3]/np.maximum(b[...,3:],1); ok=cov>=.5
    # what turns away from you gets dark by itself, no line around it. then onto Doom's own colors, with a little noise
    r2=np.random.default_rng(seed); col=col+r2.normal(0,3.4,(H,W,1))+r2.normal(0,.8,(H,W,3)); P=PAL.astype(float); out=np.zeros((H,W,4),np.uint8)
    mm=mb.reshape(H,SS,W,SS).sum((1,3))>0; out[ok,3]=255
    for cloth in(True,False):
        sel=ok&(mm==cloth); x=np.clip(col[sel],0,255)
        if cloth: x=np.clip(x+r2.normal(0,1,(len(x),1))*np.array([5,-3,4]),0,255)*(.72+.42*np.clip(x[:,1:2]/110,0,1))
        if cloth: pick=[k for k in range(248) if P[k,1]>=P[k,0] and P[k,1]>=P[k,2]]
        else: pick=[k for k in range(248) if P[k,0]>=P[k,2] and P[k,0]<=1.55*P[k,1]+4 and P[k,1]<=P[k,0]+2]
        PP=P[pick]; out[sel,:3]=PP[(((x[:,None]-PP[None])*np.array([.95,1.15,.9]))**2).sum(-1).argmin(1)].astype(np.uint8)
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
