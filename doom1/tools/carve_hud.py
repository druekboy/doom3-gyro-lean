# Sculpts the carved status bar of classic Doom as height fields, lights them from the top left and writes
# doom1/src/wadsrc/static/gleancarve.dat: the demon on the left, then its hand on the right, both in GRIPS poses. Each is
# 50 rows x 128 columns x (light, blood, eyes, solid). Usage: python3 carve_hud.py out.dat   (needs numpy and scipy)
import random, sys
import numpy as np
from scipy import ndimage as ND

GRIPS=6
S=6                                   # sub-samples per HUD pixel
class Relief:
    """height field in HUD pixels, x 0..w, y y0..200"""
    def __init__(s,w,y0,seed=1):
        s.w,s.y0,s.h=w,y0,200-y0; s.H=np.zeros((s.h*S,w*S)); s.solid=np.ones_like(s.H,bool); s.hole=np.zeros_like(s.H,bool); s.dark=np.zeros_like(s.H); s.glow=np.zeros_like(s.H); s.calm=np.zeros_like(s.H)
        s.Y,s.X=np.mgrid[0:s.h*S,0:w*S]; s.X=(s.X+.5)/S; s.Y=(s.Y+.5)/S+y0; s.rng=np.random.default_rng(seed)
    def dome(s,cx,cy,rx,ry,h,a=0,base=None,p=.5):
        c,q=np.cos(a),np.sin(a); dx,dy=s.X-cx,s.Y-cy; u=(dx*c+dy*q)/rx; v=(-dx*q+dy*c)/ry; r=1-u*u-v*v
        z=np.where(r>0,(base or 0)+h*np.clip(r,0,1)**p,-9); s.H=np.maximum(s.H,z)
    def dist(s,pts,rad):
        best=np.full(s.H.shape,9e9); R=np.zeros(s.H.shape); T=np.zeros(s.H.shape); n=len(pts)-1
        for i in range(n):
            (ax,ay),(bx,by)=pts[i],pts[i+1]; vx,vy=bx-ax,by-ay; t=np.clip(((s.X-ax)*vx+(s.Y-ay)*vy)/(vx*vx+vy*vy+1e-9),0,1)
            d=np.hypot(s.X-ax-t*vx,s.Y-ay-t*vy); r=rad[i]+(rad[i+1]-rad[i])*t; m=d/r<best; best=np.where(m,d/r,best); R=np.where(m,r,R); T=np.where(m,(i+t)/n,T)
        return best,R,T
    def tube(s,pts,rad,h,base=0,rings=0,p=.5):
        d,R,T=s.dist(pts,rad); z=base+h*np.sqrt(np.clip(1-d*d,0,1))*(R/max(rad))**p
        if rings: z=z-.35*h*(np.sin(T*rings*2*np.pi)>.55)
        s.H=np.maximum(s.H,np.where(d<1,z,-9))
    def cut(s,pts,rad,h): d,_,_=s.dist(pts,rad); s.H-=h*np.clip(1-d,0,1)**.6
    def pit(s,cx,cy,rx,ry,h,a=0):
        c,q=np.cos(a),np.sin(a); dx,dy=s.X-cx,s.Y-cy; r=((dx*c+dy*q)/rx)**2+((-dx*q+dy*c)/ry)**2; s.H-=h*np.clip(1-r,0,1)**.5
    def rect(s,x0,y0,x1,y1,h,b=1.):       # raised plate with bevel b
        d=np.minimum.reduce([s.X-x0,x1-s.X,s.Y-y0,y1-s.Y]); s.H=np.maximum(s.H,np.where(d>0,h*np.clip(d/b,0,1),-9))
    def niche(s,x0,y0,x1,y1,arch=0,lip=1.6,h=1.3):
        cx=(x0+x1)/2; hw=(x1-x0)/2; u=np.abs(s.X-cx)/hw; top=y0+arch*np.clip(u,0,1.3)**2.4
        d=np.minimum(hw-np.abs(s.X-cx),np.minimum(s.Y-top,y1-s.Y))
        s.H=np.where((d<=0)&(d>-lip),np.maximum(s.H,h*np.sin(np.clip((d+lip)/lip,0,1)*np.pi)**.6+.25),s.H); s.hole|=d>0
    def render(s,ox=0,bg=None,weather=1.):
        n=ND.gaussian_filter(s.rng.standard_normal(s.H.shape),S*.9); n/=n.std(); chips=ND.gaussian_filter(s.rng.standard_normal(s.H.shape),S*1.6); chips/=chips.std()
        H=s.H+(.055*weather*n-.45*weather*np.clip(chips-1.9,0,1))*(1-s.calm)
        H=ND.gaussian_filter(H,S*.16)*S
        gy,gx=np.gradient(H); nz=1/np.sqrt(1+gx**2+gy**2); L=np.array([-.48,-.72,.52]); L/=np.linalg.norm(L)
        dif=(-gx*L[0]-gy*L[1]+L[2])*nz; ao=np.clip((H-ND.gaussian_filter(H,S*1.5))/S,-1.2,1.2)
        # shadow thrown down-right
        sh=np.zeros_like(H)
        for k in range(1,9): sh=np.maximum(sh,ND.shift(H,(k*2.2,k*1.4),order=0,mode='nearest')-H-k*1.7)
        light=.30+1.02*np.clip(dif,0,1)+.34*ao; light*=1-.32*np.clip(sh/(S*.7),0,1); light=np.clip(light*(1-.72*s.dark),.08,1.75)
        ds=lambda a:a.reshape(s.h,S,s.w,S).mean((1,3))
        li=ds(light); al=ds((s.solid&~s.hole).astype(float))>.5; gl=ds(s.glow)
        return li, gl, al
def crack(r,x,y,n,seed,d=1.1):
    g=random.Random(seed); pts=[(x,y)]
    for _ in range(n): x+=g.uniform(-2.2,2.2); y+=g.uniform(1.2,3); pts.append((x,y))
    r.cut(pts,[.75]*len(pts),d)
def maw(r,x0,y0,x1,y1,gl,bite):
    """a demon's head built round an opening: the opening is its mouth"""
    cx=(x0+x1)/2; hw=(x1-x0)/2
    for s in(-1,1):       # jaw and cheeks run down beside the opening
        r.tube([(cx+s*(hw-1),y0-2),(cx+s*(hw+3.2),y0+7),(cx+s*(hw+3.4),y0+19),(cx+s*(hw+1.6),y1+3)],[3.4,3.6,3.4,3.6],3.,.4)
        for k in range(4): r.cut([(cx+s*(hw+.8),y0+6+k*6),(cx+s*(hw+5.6),y0+4+k*6)],[.6,.5],1.)
    r.dome(cx,y0-3,hw+3,9.5,3.6,base=.6); r.dome(cx,y0-10,hw*.72,8,3.2,base=.6)
    for s in(-1,1):
        r.pit(cx+s*7.6,y0-5.2,4.8,2.7,4.2,a=s*.32)
        r.tube([(cx+s*1.6,y0-5+1.6*bite),(cx+s*7,y0-9.3+1.2*bite),(cx+s*15,y0-10.6)],[1.7,2.1,1.2],2.4,3.)
        r.glow+=gl*np.exp(-(((r.X-cx-s*7.9)/3.8)**4+((r.Y-y0+5.+s*0-(np.abs(r.X-cx)-7.9)*-.3)/1.35)**4))
        r.pit(cx+s*2,y0-1.4,1.1,1.1,2.4)
        for j in(0,1,2): r.cut([(cx+s*(hw*.62+j*2),y0-1.5),(cx+s*(hw*.95+j*1.6),y0-4.5)],[.5,.5],.8)
    r.tube([(cx,y0-12),(cx,y0-5),(cx,y0-2.6)],[1.,1.5,2.6],1.6,3.2)
    for k in range(3): r.cut([(cx-6+k,y0-10.5-k*1.9),(cx,y0-11.7-k*1.9),(cx+6-k,y0-10.5-k*1.9)],[.6]*3,.9)
def teeth(r,x0,y0,x1,arch,bite=0.):
    """fangs hang into the opening"""
    cx=(x0+x1)/2; hw=(x1-x0)/2; keep=r.hole.copy()
    for a,l,w in((-.86,6.5,2.),(-.55,3.6,1.5),(-.27,2.6,1.4),(0,2.4,1.4),(.27,2.6,1.4),(.55,3.6,1.5),(.86,6.5,2.)):
        x=cx+a*hw; l*=1+.75*bite; w*=1+.15*bite; top=y0+arch*abs(a)**2.4-1; d,R,T=r.dist([(x,top),(x,top+l)],[w,.45]); q=d<1; r.H[q]=np.maximum(r.H[q],(.8+2.2*np.sqrt(1-np.clip(d[q],0,1)**2))); r.hole[q]=False
    # and the lower ones come up
    if bite>0:
        for a,l,w in((-.8,9,2.1),(-.5,5.5,1.7),(.5,5.5,1.7),(.8,9,2.1)):
            x=cx+a*hw; d,_,_=r.dist([(x,202),(x,201.5-l*bite)],[w,.45]); q=d<1; r.H[q]=np.maximum(r.H[q],.8+2.2*np.sqrt(1-np.clip(d[q],0,1)**2)); r.hole[q]=False
def rib(r,x,y0,y1,lean=0,w=2.):
    r.tube([(x-lean,y0),(x+1.2,y0+6),(x+1.6,(y0+y1)/2),(x+.4,y1)],[w*1.15,w,w*.95,w*.8],2.8,.4)
P2=128
def tubes(r,pts,rad,h,base,rings=0,solid=True,grow=.15):
    r.tube(pts,rad,h,base,rings=rings)
    if solid: d,_,_=r.dist(pts,[a+grow for a in rad]); r.solid|=d<1
def vert(r,x,y,k=1.):
    r.dome(x,y,3.4*k,2.9*k,3.2,base=.6); r.tube([(x,y-1.6),(x-1.2,y-4)],[1.4,.6],2.2,1.2)
def spine(r,x0,x1,step=6.2,y=166.6):
    for x in np.arange(x0,x1,step): vert(r,x,y)
def floating(r,xs):
    """the last ribs, hanging free from the spine. You see the game between them"""
    n=len(xs)
    if True:
        lim=xs[0]-4.6; r.solid&=r.X<lim; r.H-=1.2*np.clip(1-(lim-r.X)/1.6,0,1)**1.5
        for i,x in enumerate(list(np.arange(xs[0]-4,xs[-1]+4,5.2))):
            d=((r.X-x)/3.4)**2+((r.Y-167-(i*.35))/3.)**2; r.solid|=d<1; vert(r,x,166.8+i*.35)
            tubes(r,[(x,165.6+i*.35),(x-1.2,162.8+i*.35)],[1.4,.7],2.2,1.2)
    for i,x in enumerate(xs):
        y1=198-i*(9 if n>1 else 0); pts=[(x-3,168+i*.7),(x+1.6,173+i*.7),(x+3.2,(170+y1)/2+1),(x+1.8,y1-5),(x-1.2,y1)]
        tubes(r,pts,[2.2,2.1,1.9,1.5,.6],2.8,.4,solid=True)
def left(bite=0., gl=1.):
    r=Relief(P2,150,seed=7); r.solid&=r.Y>163.2; dy=4.*bite; f=(22,172+dy,57,200); cx=39.5      # bite: the head comes down on your face
    for y in (171,181,191): r.niche(4,y,14,y+8,0,1.2,1.)
    r.niche(66,171,83,200,arch=4); r.niche(89,171,106,200,arch=4)
    for x in(64.2,87.2,109.2): rib(r,x-1,167,201,2)
    spine(r,63,110)
    floating(r,(117.5,124.5))
    r.niche(*f,arch=5,lip=1.,h=.8); maw(r,*f,gl,bite)
    head=(np.abs(r.X-cx)<13)&(r.Y>153+dy)|(((r.X-cx)/22)**2+((r.Y-170-dy)/16.5)**2<1); r.solid|=head
    for s in(-1,1): tubes(r,[(cx+s*11,160+dy),(cx+s*17,154.6+dy),(cx+s*24,154.4+dy*.9),(cx+s*30,158.4+dy*.7),(cx+s*32,163.5+dy*.5)],[3.6,3.5,2.9,2.1,.7],3.,.8,rings=11)
    teeth(r,*f[:3],5,bite)
    crack(r,48,156,4,5,.9); crack(r,60,168,7,8,.9); return r
def right(grip=0.):
    """drawn as a left side and mirrored afterwards: the numbers at 2..59, the ammo at 66..107. grip: 0 rests, 1 digs in"""
    r=Relief(P2,150,seed=9); r.solid&=r.Y>163.2; a=(66,171.5,107,200); cx=86.5
    r.niche(2,170,59,200,arch=1); r.niche(*a,arch=5)
    rib(r,61.6,167,201,1,2.1); rib(r,109.6,167,201,2)
    spine(r,4,110)
    # the demon's hand: four fingers hooked over the top of the wall from behind
    for i,(x,l,k) in enumerate(((cx-15,10.5,-1.6),(cx-5,13.5,-.6),(cx+5,14,.6),(cx+15,11,1.6))):
        y=159.2+(1.3 if i in(0,3) else 0)-.8+5.2*grip*(1. if i in(1,2) else .8); l+=1.4*grip; k*=1-.8*grip
        for q in(-1,1): r.cut([(x+q*3.9,y+1),(x+q*3.9,170.5)],[1.7,1.5],1.6)       # shade beside each finger
        tubes(r,[(x-k*.6,y+1.2),(x,y),(x+k*.5,y+4.5),(x+k,y+8.6)],[3.,3.3,2.8,2.3],3.6,1.8)
        r.dome(x+k*.35,y+3.6-.7*grip,3.1+.3*grip,1.9,1.6+1.2*grip,base=4.6); r.dome(x+k*.9,y+8,2.5,1.5,1.2,base=4.2)
        for t in(1.4,5.9): r.cut([(x-2.6,y+t),(x+2.6,y+t)],[.5,.5],1.1)
        c=[(x+k,y+8.6),(x+k*1.1,y+11),(x+k*.5,y+l+2.4)]; d,_,_=r.dist(c,[2.1,1.6,.45]); q=d<1; r.H[q]=np.maximum(r.H[q],2.2+2.8*np.sqrt(1-d[q]**2)); r.hole[q]=False; r.solid|=q
    floating(r,(117.5,124.5)); crack(r,40,164,2,8,.9)
    # the stone gives way under the claws
    if grip>.3:
        for x,y,n,s in((62.5,168,5,3),(108,169,6,5),(54,164,3,12),(96.5,163,3,14)): crack(r,x,y,n,s,1.5*(grip-.3)/.7)
    return r
def blood(al, seed):
    """when each pixel turns red: 0 never, else the share of health lost at which the run gets there"""
    h,w=al.shape; T=np.zeros((h,w)); g=random.Random(seed); x=2; n=0
    def red(x,y,t):
        if 0<=x<w and 0<=y<h and al[y,x] and t<=1 and (T[y,x]==0 or t<T[y,x]): T[y,x]=t
    while x<w-2:
        n+=1; q=random.Random(seed*1000+n)         # every run its own dice, so that a moving hand changes nothing else
        ln=h*q.uniform(.35,1.15); wd=q.choice((1,1,2,3)); st=q.uniform(0,.35); x2=x
        y0=next((y for y in range(h) if al[y,x]),h)
        for k in range(int(ln)):
            if q.random()<.12: x2=max(1,min(w-3,x2+q.choice((-1,1))))
            for d in range(wd):
                e=ln*(.75 if d else 1)
                if k<e: red(x2+d,y0+k,st+(1-st)*min(1,(k+1)/e))
        for d in range(-2,4):
            for k in range(q.randint(1,3)): red(x+d,y0+k,.05+st*.6+k*.05)
        x+=g.choice((4,6,7,9,12))
    return T

def store(r, seed, mirror):
    li,gl,al=r.render(); T=blood(al,seed)
    a=np.dstack([np.clip(li*100,0,255),np.ceil(T*250),np.clip(gl*150,0,255),al*255]).astype('uint8')
    return (a[:,::-1] if mirror else a).tobytes()

if __name__=='__main__':
    data=b''.join(store(left(i/(GRIPS-1)),3,False) for i in range(GRIPS))
    for i in range(GRIPS): data+=store(right(i/(GRIPS-1)),4,True)
    open(sys.argv[1],'wb').write(data)
