import numpy as np, struct
D0=dict(size=1.22,shaft=.8,wrinkle=1.,laces=1,lace=1.5,cap=1,steel=0,straps=0,canvas=0,leather=[84,76,68],top=[70,62,54],cloth=[74,78,46])
KIND=dict(A=dict(D0),B=dict(D0,canvas=1,cap=0,leather=[74,67,61],top=[60,64,40]),C=dict(D0,leather=[118,92,62],top=[74,56,38],lace=.5,wrinkle=1.4),D=dict(D0,laces=0,cap=0,steel=1,straps=(5.,9.,13.),leather=[88,72,56],top=[64,54,44]))
KIND['M']=dict(D0,laces=0,cap=0,shaft=.9,size=1.2,wrinkle=1.5,pad=1,torn=0,leather=[64,68,78],top=[38,43,58])
KIND['T']=dict(KIND['M'],torn=1)
OPT=KIND['A']
WIDE=(0,3,6.5,10.5,15,20.5,27)          # what the arrows add to the view, see GyroLean_WideView
FOC=160.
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
    def __init__(s,hip,knee,ankle,toe,roll=.8): s.r=roll*(-1 if toe[0]>ankle[0]+2 else 1); s.h,s.k,s.a,s.t=map(lambda v:V(*v),(hip,knee,ankle,toe))
    def parts(s,p):
        o=OPT
        q=p+0; dt,t=cone(q,s.h,s.k,8.8,6.9); c0=s.k+(s.a-s.k)*(1.06-o['shaft']); ds,u=cone(q,s.k,c0,6.8,7.0); ds=ds-.35*np.sin(np.pi*u)*0+.0
        side=nrm(np.cross(s.k-s.h,V(0,1,0))); w=(q-s.k)@side
        fold=.8*np.sin(u*13+w*.55+1.3*np.sin(w*.4+u*5))
        foldt=.95*np.sin(t*26+w*.6+1.5*np.sin(w*.45))*np.exp(-((t-.88)/.22)**2)
        tr=smin(dt+foldt,ds+fold,3.)
        ax=s.a-s.k; al=np.linalg.norm(ax); an=ax/al
        up=s.t-s.a; F=frame(up,-an+V(-s.r,.25,0)); fx,fy,fz=F
        Z=o['size']; r=(p-s.a)@F.T/Z; x,f,z=r[...,0],r[...,1],r[...,2]; m=-1. if s.r<0 else 1.; xi=x*m      # xi>0: inner side
        # the foot
        TIP=20.; k=np.clip((f+6.5)/(TIP+6.5),0,1)
        half=np.interp(k,[0,.05,.16,.38,.55,.72,.86,.95,1],[1.6,2.9,3.35,2.9,3.55,4.35,4.15,3.1,1.2])
        top=np.interp(k,[0,.06,.2,.36,.5,.66,.8,.93,1],[2.,3.6,4.4,3.0,1.2,-.6,-1.25,-1.9,-3.3])
        mid=np.interp(k,[0,.4,.75,1],[0,.1,.35,.75])*(-1)                    # the toes swing in
        bot=-5.6; zc=(top+bot)/2; hz=(top-bot)/2; xx=(xi-mid)/half; zz=(z-zc)/hz
        g=(np.abs(xx)**2.7+np.abs(zz)**2.5)**(1/2.6); foot=(g-1)*np.minimum(half,hz)*.72
        foot=np.maximum(foot,np.maximum(f-TIP-.3,-7.-f)); 
        # the shaft
        hgt=o['shaft']; c=s.a-an*al*hgt; sh,v=cone(p,c,s.a-an*1.5,6.0*Z*.93,4.7*Z*.97); sh=sh/Z; along=(p-s.a)@(-an)/Z; al=al/Z
        wr=o['wrinkle']*np.exp(-((along-4.)/4.5)**2)*np.sin(along*1.55+.35*x+1.2*np.sin(x*.7)); boot=smin(foot,sh+wr*.45,2.2)
        flex=np.exp(-((f-11.5)/2.2)**2)*np.sin((f+.22*xi)*2.6)*np.clip(z+4,0,1); boot=boot+.16*flex*o['wrinkle']
        # laces run up the instep and the shaft
        front=(p-s.a)/Z@nrm(fz-(fz@an)*an); onsh=along>2.2; path=np.where(onsh,-along-1.2,f-2.); xf=np.where(onsh,x,x)
        zone=(path<8.2)&(path>-al*hgt+1.)&np.where(onsh,front>1.5,z>top-2.4)
        lx=np.abs(xf); sp=2.3; ph=path/sp; cross=np.minimum(np.abs((ph+xf/3.4)%1-.5),np.abs((ph-xf/3.4)%1-.5)); la=zone&(lx<1.9)&(cross<.19)
        eye=zone&(np.hypot((ph%1-.5)*sp,lx-2.35)<.5); gap=zone&(lx<1.35)&~la; flap=zone&(np.abs(lx-3.0)<.2)
        cap=(np.abs(f-14.6-.09*xi*xi)<.2)&(z>-4.3); seam=(np.abs(z+2.1+.22*(f-4))<.16)&(f>-7)&(f<9)&(lx>2); heels=(np.abs(f+2.2+.25*z)<.16)&(z>-4.6)&(z<4)
        ti=np.ones(p.shape[:-1]); 
        if o['laces']: ti=np.where(gap,.42,ti); ti=np.where(flap|seam|heels,.55,ti); ti=np.where(la,o['lace'],ti); ti=np.where(eye,1.75,ti); boot=boot-.22*la+.16*gap-.10*eye
        if o['cap']: ti=np.where(cap,.5,ti)
        if o['steel']:
            st=(f>14.4+.08*xi*xi)&(z>-4.6); boot=boot-.28*st; ti=np.where(st,-1,ti)
        if o['straps']:
            for h0 in o['straps']:
                b=np.abs(along-h0-.12*x)<.95; boot=boot-.34*b; ti=np.where(b,.8,ti); e2=np.abs(np.abs(along-h0-.12*x)-.95)<.14; ti=np.where(e2,.4,ti)
                bk=b&(np.abs(xi-2.6)<1.05)&(front>.5); boot=boot-.22*bk; ti=np.where(bk,-1,ti)
        if o['canvas']: ti=np.where((along>3.4)|((f>-3.2)&(f<8.4)&(z>-2.0)&(lx<9)&(z>-1.2-.28*f)),np.where(la|eye|gap|flap,ti,-2),ti)
        cuff=np.full(p.shape[:-1],99.)
        if o.get('pad'):
            # a hard cap over the knee, with a raised rim and a groove across
            fr=nrm(nrm(s.k-s.h)+nrm(s.k-s.a)); fr=nrm(fr+V(0,.35,-.1)); ay=nrm((s.a-s.h)-((s.a-s.h)@fr)*fr); axx=np.cross(ay,fr); K=np.stack([axx,ay,fr]); pc=s.k+fr*5.0
            kp=(p-pc)@K.T; cuff=ell(p,pc,K,V(5.5,6.7,4.6)); ro=np.hypot(kp[...,0]/5.5,kp[...,1]/6.7); cuff=cuff-.40*np.exp(-((ro-.84)/.08)**2)+.38*np.exp(-(kp[...,1]/.5)**2)*(ro<.72)
            strap=np.abs((p-s.k)@nrm(s.k-s.h)+4.6)<.8; tr=tr-.45*strap
        # sole: a welt all round, then lugs and a heel
        hs=half+.55; ed=np.abs(xi-mid)-hs; zs=np.abs(z+6.05)-.65; so=np.maximum(np.maximum(ed,zs),np.maximum(f-TIP-.75,-7.4-f))
        lug=.38*(np.sin(f*2.35)>-.1)*(np.abs(xi-mid)>.7); low=np.abs(z+7.2)-.75; tread=np.maximum(np.maximum(ed+.15+.35-lug,low),np.maximum(f-TIP+.2,6.2-f)); heel=np.maximum(np.maximum(np.abs(xi-mid)-hs+.1-lug*.5,np.abs(z+7.75)-1.35),np.maximum(f-1.6,-7.2-f))
        so=np.minimum(so,np.minimum(tread,heel))*.8
        st2=(np.abs(z+5.75)<.16)&(np.sin(f*5.5)>.2); ti=np.where(st2,1.3,ti)
        return tr,boot*.85*Z,cuff,so*Z,ti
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
    for li,L in enumerate(legs):
        d1,t=cone(p,L.h,L.k,8.8,6.9); d2,u=cone(p,L.k,L.a,6.8,4)
        ax=nrm(L.k-L.h); bx=nrm(L.a-L.k); up=V(0,1,0)
        w1=np.stack([(p-L.k)@ax,(p-L.k)@nrm(np.cross(ax,up)),(p-L.k)@nrm(np.cross(np.cross(ax,up),ax))],-1)
        w2=np.stack([(p-L.k)@bx,(p-L.k)@nrm(np.cross(bx,up)),(p-L.k)@nrm(np.cross(np.cross(bx,up),bx))],-1)
        d=np.minimum(d1,d2); q=np.where((d1<d2)[...,None],w1,w2)+V(1.6*li,2.0*li,0); kn=np.exp(-(q[...,0]/9)**2)
        if best is None: best=[d,q,kn]
        else:
            m=d<best[0]; best=[np.where(m,d,best[0]),np.where(m[...,None],q,best[1]),np.where(m,kn,best[2])]
    return best[1],best[2]
def torn(q):               # where the cloth is gone: above the knee, ragged
    n=fbm(q*.42+40,3); hole=np.hypot((q[...,0]+12.5+.25*q[...,1])/4.3,(q[...,1]-.6)/3.7)+(n-.5)*1.5; th=np.abs(np.sin(q[...,1]*1.25+2.5*n+q[...,0]*.12))
    return hole,(hole<.92)&~((th<.10)&(hole>.35))
def scratch(q):
    v=np.zeros(q.shape[:-1])
    for k in(-1.9,-.2,1.7): v=np.maximum(v,np.exp(-((q[...,1]-k-.32*(q[...,0]+12.5)-.5*np.sin(q[...,0]*.9+k))/.24)**2)*np.exp(-((q[...,0]+12.3+k*.3)/3.1)**2))
    return v
def bump(legs,p,mat):
    q,kn=local(legs,p)
    # creases: sharp valleys that run across the limb, thickest around the knee
    w=fbm(q*V(.09,.07,.07),3)
    c1=1-np.abs(np.sin(q[...,0]*.42+q[...,1]*.16+w*11)); c2=1-np.abs(np.sin(q[...,0]*.85-q[...,1]*.22+w*17+2))
    soft=np.clip((fbm(q*.11+31,2)-.38)*4,0,1); cloth=-(c1**2.2)*(.20+.55*kn)*soft-(c2**3)*(.10+.22*kn)*soft+.45*fbm(q*.33,2)+.07*vn(q*2.6)
    leather=.30*fbm(q*.35+5,3)+.12*fbm(q*1.6,2)
    if OPT.get('torn'):
        h,m=torn(q); cloth=np.where(m,-.75+.12*vn(q*.8)-.35*scratch(q),cloth+.55*np.exp(-((h-1.02)/.10)**2))
    if OPT.get('pad'): leather=np.where(mat==2,.10*vn(q*2.)+.12*fbm(q*.9,2),leather)
    return np.where(mat==0,cloth,np.where(mat==3,.12*vn(q*2.2),leather))
BASE=np.array([[52,76,38],[92,72,50],[66,52,37],[62,57,52]],float)
def render(legs,seed=3,light=V(-.5,.85,-.25)):
    w,h=W*SS,H*SS; ys,xs=np.mgrid[0:h,0:w]; D=np.stack([((xs+.5)/SS-160)/FOC,-((ys+.5)/SS-100)*1.2/FOC,np.ones_like(xs,float)],-1); D/=np.linalg.norm(D,axis=-1,keepdims=True)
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
    c=np.array([BASE[0],OPT['leather'],OPT['top'],BASE[3]])[mat]*(1.55*lum)[:,None]*(.78+.44*grain)[:,None]
    c*=(1-.46*np.clip((dirt-.46)*3.2,0,1))[:,None]                                  # grime
    brown=np.clip((fbm(q*.13+21,3)-.52)*3,0,1)[:,None]*.35; c=c*(1-brown)+c.mean(-1,keepdims=True)*V(1.05,1.0,.74)*brown
    lea=(mat==1)|(mat==2); c[lea]+=(np.array([120,112,92])*(spec[lea]**9*sh[lea]*.8)[:,None]); tt=np.where(mat==1,tint(legs,p),1.); hi=lum[:,None]*(.8+.4*grain)[:,None]
    c=np.where((tt==-1)[:,None],np.array([112,110,104])*1.5*hi+np.array([150,148,140])*(spec**24*sh*.9)[:,None],np.where((tt==-2)[:,None],np.array(OPT['cloth'])*1.6*hi*(.86+.2*(np.sin(q[...,0]*6)*np.sin(q[...,1]*6)))[:,None],c*np.where(tt>0,tt,1)[:,None]))
    so=mat==3; c[so]+=np.array([70,68,64])*(spec[so]**20*.4)[:,None]
    skin=np.zeros(len(t),bool)
    if OPT.get('torn'):
        ho,m=torn(q); skin=m&(mat==0); sc=scratch(q)
        fl=np.array([128,82,56])*1.42*hi*(.74+.5*fbm(q*1.1,3))[:,None]+np.array([90,60,40])*(spec**16*sh*.28)[:,None]
        fl=fl*(1-np.clip(sc*.95,0,1))[:,None]+np.array([112,12,8])*1.35*hi*np.clip(sc*.95,0,1)[:,None]; fl*=(1-.6*np.exp(-((ho-.9)/.22)**2))[:,None]
        c=np.where(skin[:,None],fl,c); fray=(mat==0)&~skin&(ho<1.25); c=np.where(fray[:,None],c*.72+np.array([26,6,3])*np.clip(1.25-ho,0,1)[:,None],c)
    buf=np.zeros((h,w,4)); sb=np.zeros((h,w)); sb[s[0],s[1]]=skin; mb=np.zeros((h,w)); mb[s[0],s[1]]=np.where((mat==0)|(tint(legs,p)==-2)&(mat==1),1,-1); buf[s[0],s[1],:3]=np.clip(c,0,255); buf[s[0],s[1],3]=1
    b=buf.reshape(H,SS,W,SS,4).sum((1,3)); cov=b[...,3]/(SS*SS); col=b[...,:3]/np.maximum(b[...,3:],1); ok=cov>=.5
    # what turns away from you gets dark by itself, no line around it. then onto Doom's own colors, with a little noise
    r2=np.random.default_rng(seed); col=col+r2.normal(0,3.4,(H,W,1))+r2.normal(0,.8,(H,W,3)); P=PAL.astype(float); out=np.zeros((H,W,4),np.uint8)
    mm=mb.reshape(H,SS,W,SS).sum((1,3))>0; sk=sb.reshape(H,SS,W,SS).sum((1,3))*2>=np.maximum(buf[...,3].reshape(H,SS,W,SS).sum((1,3)),1); out[ok,3]=255
    for cloth in(True,False,None):
        sel=ok&sk if cloth is None else ok&(mm==cloth)&~sk
        if not sel.any(): continue
        x=np.clip(col[sel],0,255)
        if cloth: x=np.clip(x+r2.normal(0,1,(len(x),1))*np.array([2.5,-1.5,2]),0,255)*(.72+.42*np.clip(x[:,1:2]/110,0,1))
        if cloth: pick=[k for k in range(248) if P[k,1]>=P[k,0] and P[k,1]>=P[k,2]]
        elif cloth is None: pick=[k for k in range(248) if P[k,0]>=P[k,1]>=P[k,2]-8]
        elif OPT.get('pad'): pick=[k for k in range(248) if abs(P[k,0]-P[k,1])<=8 and P[k,2]>=P[k,1]-4 and P[k,2]<=P[k,1]*1.9+30]
        else: pick=[k for k in range(248) if P[k,0]>=P[k,2] and P[k,0]<=1.55*P[k,1]+4 and P[k,1]<=P[k,0]+2]
        PP=P[pick]; out[sel,:3]=PP[(((x[:,None]-PP[None])*np.array([.95,1.15,.9]))**2).sum(-1).argmin(1)].astype(np.uint8)
    return Image.fromarray(out)
OUT=lambda lift=0,sw=0: Leg((-9,-44,8),(-15+sw*.4,-29+lift*.5,45),(-14+sw,-26+lift,84),(-15+sw*1.3,-5+lift,91))
TUCK=lambda b=0: Leg((11,-46,8),(25,-21+b,42),(1,-37+b,62),(-10,-31+b,69))
BOTH=lambda lift=0: Leg((9,-44,8),(15,-30+lift*.5,45),(19,-30+lift,80),(23,-10+lift,87))

import zlib,os,sys
mix=lambda a,b,t:[x+(y-x)*t for x,y in zip(a,b)]
P0=((-10,-50,6),(-13,-52,26),(-13,-74,44),(-15,-62,54))           # out of sight
P1=((-10,-46,8),(-18,-38,44),(-18,-42,78),(-29,-30,86))           # slide: low, out of the way
P1b=((-10,-46,8),(-18,-37.6,44),(-18.4,-41.2,78),(-30,-29,85.6))
PC=((-9,-46,6),(-13,-22,38),(-12,-36,58),(-14,-20,70))              # knee up
PK=((-9,-44,6),(-10,-21,46),(-5,-15,80),(-12,4,85))                  # the kick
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
    # usage: make_legs.py kind outdir letters levels      M: as he is, T: torn trousers
    k,d,L2,lvs=sys.argv[1:5]; OPT=KIND[k]; os.makedirs(d,exist_ok=True); some=len(sys.argv)>5
    for lv in map(int,lvs):
        FOC=160/np.tan(np.radians((90+WIDE[lv])/2))
        for v,n in (('S','GL'+L2[0]),('K','GL'+L2[1])):
            for m,g in enumerate(frames(v)):
                if some and not(v=='S' and m in(2,6)): continue
                im=render(g,seed=3); png(im,f'{d}/{n}{lv}{"ABCDEFG"[m]}0.png')
                if some: b=Image.new('RGB',(320,240),(70,66,60)); b.paste(im,(0,0),im); b.save(f't_{k}{lv}{m}.png')
