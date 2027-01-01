"""fourth: a flame as you would draw one. Wide and white low down, every tongue a point, and it tears where it is thin. x, h: dots from the middle of its foot, h upwards"""
import numpy as np
from firenoise import vn,h2,RAMP
def torch(x,h,t,H,W,rag=1.,fast=1.,fine=1.,seed=0.,tear=1.,warp=1.):
    u=h/H; up=np.clip(u,0,1.3); z=W*.62/fine
    x=x+(vn(h/z*.42-t*.17*fast,np.zeros_like(h)+seed,1.)-.5)*W*1.0*up**1.15*warp+(vn(x/z*.9+seed,h/z*.55-t*.30*fast,2.)-.5)*W*1.1*np.clip(up*1.25,0,1)*warp
    wid=W*np.where(u<.14,np.sqrt(np.clip((u+.055)/.195,0,1)),np.clip(1-((up-.14)/1.0),0,1)**.80); m=1-np.abs(x)/np.maximum(wid,.35)
    n=.64*vn(x/z*1.25+seed*3,h/z*.50-t*.36*fast,3.)+.36*vn(x/z*2.7+seed*5,h/z*.95-t*.56*fast,4.); n=(n-.5)*2
    f=m*(1.04-.55*up)+n*(.16+1.05*up**.9)*rag*tear-.30*up**1.3; return np.where((u<-.055)|(wid<.9),-1,np.maximum(f,-1))
def tongues(x,h,t,H,W,n=5,seed=0,whip=1.):
    out=np.full(x.shape,-1.)
    for i in range(n):
        life=14+6*h2(i,seed); q=t/life+i/n+h2(i,seed+1)*.2; k=np.floor(q); o=q-k; j=i+k*11; main=i%5==0; x0=(0 if main else ((-1)**i*(.35+.65*h2(j,seed+2))))*W*.92; tall=H*(1. if main else (.50+.34*h2(j,seed+3))*(1.12-.42*abs(x0)/W)); grow=min(1,o*3.2)**.8
        foot=-.02*H+(0 if o<.62 else (o-.62)/.38)**1.4*H*.62; top=tall*(grow*.86+.32*o)+foot*.55; L=max(top-foot,1e-3); s=(h-foot)/L; w0=W*(.66 if main else .40+.14*h2(j,seed+4))*(1 if o<.62 else (1-(o-.62)/.38)**.75)
        ax=x0*(1+.28*np.sin(np.clip(s,0,1)*np.pi)-.18*np.clip(s,0,1)**2)+np.sin(h*.13*(30/W)**.6-t*.52+j*1.9)*W*.30*whip*np.clip(s,0,1)**1.1+np.sin(h*.27-t*.9+j)*W*.07*np.clip(s,0,1); w=w0*np.clip(s/.16,0,1)**.5*np.clip(1-(s-.10)/.90,0,1)**.95*1.12
        f=np.where((s>0)&(w>.55),(1-np.abs(x-ax)/np.maximum(w,.3))*(1.05-.62*s),-1); out=np.maximum(out,f)
    return out
def onblade(x,h,t,L,W,rag=1.,fast=1.,fine=1.,seed=0.,tear=1.):
    """the same, tight round a blade: h along it, 0 at the guard, L at the point. Its licks lean out and on towards the point"""
    u=h/L; up=np.clip(u,0,1.5); z=W*.95/fine; g=h-np.abs(x)*1.15; sd=np.where(x>0,0.,40.)
    x=x+(vn(h/z*.34-t*.20*fast,np.zeros_like(h)+seed,1.)-.5)*W*.9*np.clip(u-.35,0,1)*rag
    wid=W*np.clip((u+.05)/.16,0,1)**.5*(1-.22*np.clip(u,0,1))*np.clip(1-np.clip((u-.80)/.52,0,1),0,1)**.8; m=1-np.abs(x)/np.maximum(wid,.35)
    n=.66*vn(np.abs(x)/z*.55+sd+seed*3,g/z*.62-t*.36*fast,3.)+.34*vn(np.abs(x)/z*1.5+sd+seed*5,g/z*1.25-t*.56*fast,4.); n=(n-.5)*2
    f=m*(1.10-.38*up)+n*(.62+.55*up)*rag*tear-.16*up; return np.where((u<-.05)|(wid<.4),-1,np.maximum(f,-1))
def bladetongues(x,h,t,L,W,n=13,seed=0):
    out=np.where((h>-.04*L)&(h<1.06*L),1-np.abs(x)/(W*.62*np.clip((h/L+.05)/.14,.05,1)**.5*(1-.35*np.clip(h/L,0,1))),-1)
    for i in range(n):
        life=13+6*h2(i,seed); q=t/life+h2(i,seed+1); k=np.floor(q); o=q-k; j=i+k*17; tip=i%5==0; sd=(-1)**i; z=(1.0 if tip else (i+.6*h2(j,seed+2))/n*.92)*L+o*L*.13; tall=(.50+.28*h2(j,3.+seed) if tip else .26+.24*h2(j,4.+seed))*L*min(1,o*3.)**.8; foot=z-.10*L; s=(h-foot)/max(tall,1e-3); g=np.clip(s,0,1)
        ax=sd*W*(.10 if tip else .42+.55*np.sin(g*2.3)-.25*g**2)*(1-.25*z/L)+np.sin(h*.33-t*.8+j*1.9)*W*.16*g; w=W*(.50 if tip else .42)*min(1,(1-o)*2.2)**.7*np.clip(s/.2,0,1)**.5*np.clip(1-(s-.12)/.88,0,1)**.9; out=np.maximum(out,np.where((s>0)&(s<1),(1-np.abs(x-ax)/np.maximum(w,.3))*(1.0-.55*s),-1))
    return out
CUT=(0.,.12,.30,.52,.74)
def col(f,h,t,per,shift=0,spin=.10,cut=CUT):
    st=np.full(f.shape,-1)
    for s,c in zip((4,3,2,1,0),cut): st[f>c]=s
    hue=(np.floor(h/per-t*spin+.35*np.clip(f,0,1)).astype(int)+(4-np.clip(st,0,4))*3//4+shift)%12; return st,RAMP[hue,np.clip(st,0,4)]
FREE=dict(A=lambda x,h,t:torch(x,h,t,84,19,fine=1.45,tear=1.1,warp=.75),B=lambda x,h,t:tongues(x,h,t,82,19,8),C=lambda x,h,t:torch(x,h,t,88,20,rag=1.25,fast=1.35,fine=2.3,seed=7.,tear=1.25,warp=.85),D=lambda x,h,t:np.maximum(tongues(x,h,t,72,18,8,seed=5,whip=.8),torch(x,h,t,90,18,fast=1.2,fine=1.9,seed=3.,tear=1.15,warp=.8)-.04))
BLADE=dict(A=lambda x,h,t,L,W:onblade(x,h,t,L,W),B=lambda x,h,t,L,W:bladetongues(x,h,t,L,W),C=lambda x,h,t,L,W:onblade(x,h,t,L,W,rag=1.3,fast=1.3,fine=1.5,seed=7.),D=lambda x,h,t,L,W:np.maximum(bladetongues(x,h,t,L,W*.92,11,seed=5),onblade(x,h,t,L,W,fast=1.2,fine=1.25,seed=3.)-.08))
if __name__=='__main__':
    import sys; from PIL import Image,ImageDraw,ImageFont; sys.argv=['x','1','2']
    FN=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',44); P=6; o=[]
    def free(t):
        im=np.full((120,214,3),(18,12,34.)); YY,XX=np.mgrid[:120,:214]+.5
        for i,k in enumerate('ABCD'): x,h=XX-(27+53*i),107-YY; f=np.where(np.abs(x)<26,FREE[k](x,h,t),-1); st,c=col(f,h,t,17.); im[st>=0]=c[st>=0]
        I=Image.fromarray(np.repeat(np.repeat(im.astype(np.uint8),P,0),P,1)[:,:1280]); d=ImageDraw.Draw(I); [d.text(((27+53*i)*6,685),k,(255,255,255),FN,anchor='mm') for i,k in enumerate('ABCD')]; return I
    o=[np.asarray(free(t)) for t in (100,104,108,112)]; Image.fromarray(np.vstack([np.hstack(o[:2]),np.hstack(o[2:])])).save('/tmp/mk/a.png')
