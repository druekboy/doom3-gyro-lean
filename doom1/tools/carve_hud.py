# Sculpts the demon wall of the classic Doom status bar as a height field, lights it from the top left and writes
# doom1/src/wadsrc/static/gleancarve.dat: 2 sides x 50 rows x 150 columns x (light, blood, eyes, solid).
# Usage: python3 carve_hud.py out.dat      (needs numpy and scipy)
import random, sys
import numpy as np
from scipy import ndimage as ND

store = []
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
        store.append((li, gl, al))
def crack(r,x,y,n,seed,d=1.1):
    g=random.Random(seed); pts=[(x,y)]
    for _ in range(n): x+=g.uniform(-2.2,2.2); y+=g.uniform(1.2,3); pts.append((x,y))
    r.cut(pts,[.75]*len(pts),d)
def maw(r,x0,y0,x1,y1,gl):
    """a demon's head built round an opening: the opening is its mouth"""
    cx=(x0+x1)/2; hw=(x1-x0)/2
    for s in(-1,1):       # jaw and cheeks run down beside the opening
        r.tube([(cx+s*(hw-1),y0-2),(cx+s*(hw+3.2),y0+7),(cx+s*(hw+3.4),y0+19),(cx+s*(hw+1.6),y1+3)],[3.4,3.6,3.4,3.6],3.,.4)
        for k in range(4): r.cut([(cx+s*(hw+.8),y0+6+k*6),(cx+s*(hw+5.6),y0+4+k*6)],[.6,.5],1.)
    r.dome(cx,y0-3,hw+3,9.5,3.6,base=.6); r.dome(cx,y0-10,hw*.72,8,3.2,base=.6)
    for s in(-1,1):
        r.pit(cx+s*7.6,y0-5.2,4.8,2.7,4.2,a=s*.32)
        r.tube([(cx+s*1.6,y0-5),(cx+s*7,y0-9.3),(cx+s*15,y0-10.6)],[1.7,2.1,1.2],2.4,3.)
        r.glow+=gl*np.exp(-(((r.X-cx-s*7.9)/3.8)**4+((r.Y-y0+5.+s*0-(np.abs(r.X-cx)-7.9)*-.3)/1.35)**4))
        r.pit(cx+s*2,y0-1.4,1.1,1.1,2.4)
        for j in(0,1,2): r.cut([(cx+s*(hw*.62+j*2),y0-1.5),(cx+s*(hw*.95+j*1.6),y0-4.5)],[.5,.5],.8)
    r.tube([(cx,y0-12),(cx,y0-5),(cx,y0-2.6)],[1.,1.5,2.6],1.6,3.2)
    for k in range(3): r.cut([(cx-6+k,y0-10.5-k*1.9),(cx,y0-11.7-k*1.9),(cx+6-k,y0-10.5-k*1.9)],[.6]*3,.9)
def teeth(r,x0,y0,x1,arch,edge=6.5):
    """fangs hang into the opening"""
    cx=(x0+x1)/2; hw=(x1-x0)/2; keep=r.hole.copy()
    for a,l,w in((-.86,edge,2.),(-.55,3.6,1.5),(-.27,2.6,1.4),(0,2.4,1.4),(.27,2.6,1.4),(.55,3.6,1.5),(.86,edge,2.)):
        x=cx+a*hw; top=y0+arch*abs(a)**2.4-1; d,R,T=r.dist([(x,top),(x,top+l)],[w,.45]); q=d<1; r.H[q]=np.maximum(r.H[q],(.8+2.2*np.sqrt(1-np.clip(d[q],0,1)**2))); r.hole[q]=False
def rib(r,x,y0,y1,lean=0,w=2.):
    r.tube([(x-lean,y0),(x+1.2,y0+6),(x+1.6,(y0+y1)/2),(x+.4,y1)],[w*1.15,w,w*.95,w*.8],2.8,.4)
def demon_wall(gl=1.):
    """the wall is the demon"""
    W=427; PW=150; y0=150
    Lc=dict(keys=(4,(171,181,191)),face=(22,172,57,200),hp=(66,171,83,200),ar=(89,171,106,200),drop=1)
    Rc=dict(num=(W-107,172,W-66,200),ny=174,lab=18,tab=(W-59,170,W-2,200),ty=173)
    for side in(0,1):
        r=Relief(PW,y0,seed=side+7)
        F=(lambda b:b) if not side else (lambda b:(W-b[2],b[1],W-b[0],b[3]))
        r.solid&=r.Y>163.2
        fr=F(Lc['face'] if not side else Rc['num']); cx=(fr[0]+fr[2])/2
        if not side:
            for y in Lc['keys'][1]: r.niche(4,y,14,y+8,0,1.2,1.)
            r.niche(*Lc['hp'],arch=4); r.niche(*Lc['ar'],arch=4)
            # spine along the top, ribs down between the bars
            xs=np.arange(63,PW,6.2)
            for x in(64.2,87.2,110): rib(r,x-1,167,201,2)
            for i,x in enumerate((117,124,131,138)): rib(r,x,168+i*1.1,199-i*3.5,3,1.75)
            for x in xs: r.dome(x,166.6+max(0,x-108)*.09,3.4,2.9,3.2,base=.6); r.tube([(x,165+max(0,x-108)*.09),(x-1.2,162.6+max(0,x-108)*.09)],[1.4,.6],2.2,1.2)
        else:
            r.niche(*F(Rc['tab']),arch=1)
            # a hand holds the table from above
            xs=np.arange(4,60,6.2)
            for x in xs: r.dome(x,166.6,3.4,2.9,3.2,base=.6); r.tube([(x,165),(x-1.2,162.6)],[1.4,.6],2.2,1.2)
            for i,x in enumerate((118,125,132,139)): rib(r,x,168+i*1.1,199-i*3.5,3,1.75)
            xs=np.arange(113,PW,6.2)
            for x in xs: y=166.6+(x-108)*.09; r.dome(x,y,3.4,2.9,3.2,base=.6); r.tube([(x,y-1.6),(x-1.2,y-4)],[1.4,.6],2.2,1.2)
        r.niche(*fr,arch=5,lip=1.,h=.8); maw(r,*fr,gl)
        head=(np.abs(r.X-cx)<13)&(r.Y>153)|(((r.X-cx)/22)**2+((r.Y-170)/16.5)**2<1); r.solid|=head
        for s in(-1,1):     # horns out over the wall
            ln=1.35 if (s>0)==(not side) or 1 else 1
            pts=[(cx+s*11,160),(cx+s*17,154.6),(cx+s*24,154.4),(cx+s*30,158.4),(cx+s*32,163.5)]
            r.tube(pts,[3.6,3.5,2.9,2.1,.7],3.,.8,rings=11); d,_,_=r.dist(pts,[3.7,3.6,3.,2.2,.8]); r.solid|=d<1
        teeth(r,fr[0],fr[1],fr[2],5)
        e=ND.zoom(np.random.default_rng(4+side).standard_normal((26,1)),(r.H.shape[0]/26,1),order=1); lim=np.interp(r.Y,[163,166,167,176,177,187,188,200],[146,147,144,145,141,142,137,138])+e*.6
        r.solid&=(r.X<lim); r.H-=1.6*np.clip(1-(lim-r.X)/2.2,0,1)**1.5
        crack(r,cx+(9 if side else -8),156,4,5+side,.9); crack(r,60 if side else 112,168,7,8,.9)
        r.render()


demon_wall()
def blood(al,seed):
    h,w=al.shape; g=random.Random(seed); T=np.zeros((h,w))
    def red(x,y,t):
        if al[y,x] and (T[y,x]==0 or t<T[y,x]): T[y,x]=t
    x=2
    while x<w-2:
        ln=h*g.uniform(.35,1.15); y0=next((y for y in range(h) if al[y,x]),h); x2=x; wd=g.choice((1,1,2,3)); st=g.uniform(0,.35)
        for k in range(int(ln)):
            y=y0+k
            if y>=h: break
            if g.random()<.12: x2=max(1,min(w-3,x2+g.choice((-1,1))))
            for d in range(wd):
                if x2+d<w: red(x2+d,y,st+(1-st)*min(1,(k+1)/ln/(.75 if d else 1)) if k<ln*(.75 if d else 1) else 9)
        for d in range(-2,4):
            for k in range(g.randint(1,3)):
                if 0<=x+d<w and y0+k<h: red(x+d,y0+k,.05+st*.6+k*.05)
        x+=g.choice((4,6,7,9,12))
    T[T>1]=0
    return T
out=b''
for side,(li,gl,al) in enumerate(store):
    T=blood(al,3+side); a=np.dstack([np.clip(li*100,0,255),np.ceil(T*250),np.clip(gl*150,0,255),al*255]).astype('uint8')
    if side: a=a[:,::-1]
    print(a.shape,li.max(),gl.max(),(T>0).mean()); out+=a.tobytes()
open(sys.argv[1],'wb').write(out)
