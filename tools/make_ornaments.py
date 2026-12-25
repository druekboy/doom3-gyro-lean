# Real 3D decorations for glean_xmas: models (.obj) and their textures.
# usage: make_ornaments.py <out base dir> preview.png [dir with nade0-5.png, the game's env/nade cube]
import sys,os,math,numpy as np,cv2
from PIL import Image
out,prev=sys.argv[1:3]; envd=sys.argv[3] if len(sys.argv)>3 else None
MD=out+'/models/gleanxmas/'; TD=out+'/textures/gleanxmas/'; os.makedirs(MD,exist_ok=True); os.makedirs(TD,exist_ok=True)
class Mesh:
    def __init__(s): s.T=[]
    def tri(s,a,b,c): s.T.append((a,b,c))              # each corner (pos, normal, uv), counter-clockwise from outside
    def quad(s,a,b,c,d): s.tri(a,b,c); s.tri(a,c,d)
    def flat(s,P,uv):
        P=[np.array(p,float) for p in P]; n=np.cross(P[1]-P[0],P[2]-P[0]); n/=np.linalg.norm(n); c=[(p,n,u) for p,u in zip(P,uv)]
        for i in range(1,len(P)-1): s.tri(c[0],c[i],c[i+1])
    def box(s,lo,hi,uv):                                # uv rectangle used on every side
        (x0,y0,z0),(x1,y1,z1)=lo,hi; u0,v0,u1,v1=uv; q=[(u0,v1),(u1,v1),(u1,v0),(u0,v0)]
        for P in ([(x0,y0,z0),(x1,y0,z0),(x1,y0,z1),(x0,y0,z1)],[(x1,y0,z0),(x1,y1,z0),(x1,y1,z1),(x1,y0,z1)],[(x1,y1,z0),(x0,y1,z0),(x0,y1,z1),(x1,y1,z1)],[(x0,y1,z0),(x0,y0,z0),(x0,y0,z1),(x0,y1,z1)],[(x0,y0,z1),(x1,y0,z1),(x1,y1,z1),(x0,y1,z1)],[(x0,y1,z0),(x1,y1,z0),(x1,y0,z0),(x0,y0,z0)]): s.flat(P,q)
    def lathe(s,prof,n,uv):                             # prof: (radius,z,v) from bottom to top
        u0,u1=uv; R=[]
        P=[np.array(p[:2],float) for p in prof]; N=[]
        for i in range(len(P)):
            d=P[min(i+1,len(P)-1)]-P[max(i-1,0)]; k=np.array([d[1],-d[0]]); N.append(k/np.linalg.norm(k))
        for i,(r,z,v) in enumerate(prof): R.append([(np.array([r*math.cos(a),r*math.sin(a),z]),np.array([N[i][0]*math.cos(a),N[i][0]*math.sin(a),N[i][1]]),(u0+(u1-u0)*j/n,v)) for j,a in enumerate(np.linspace(0,2*math.pi,n+1))])
        for i in range(len(R)-1):
            for j in range(n):
                a,b,c,d=R[i][j],R[i][j+1],R[i+1][j+1],R[i+1][j]
                if prof[i][0]>1e-6: s.tri(a,b,c)
                if prof[i+1][0]>1e-6: s.tri(a,c,d)
    def tube(s,path,rad,n,uv,flat=None,closed=False,twist=0):   # path in a plane whose normal is ax
        path=[np.array(p,float) for p in path]; m=len(path); u0,v0,u1,v1=uv; ax=np.array(flat or (0,1,0),float); R=[]
        for i in range(m):
            t=path[(i+1)%m if closed else min(i+1,m-1)]-path[(i-1)%m if closed else max(i-1,0)]; t/=np.linalg.norm(t); w=np.cross(t,ax); ring=[]
            for j,a in enumerate(np.linspace(0,2*math.pi,n+1)):
                k=w*math.cos(a)+ax*math.sin(a); rr=rad if np.isscalar(rad) else rad
                p=path[i]+(k*rad if np.isscalar(rad) else w*math.cos(a)*rad[0]+ax*math.sin(a)*rad[1]); nn=k if np.isscalar(rad) else w*math.cos(a)/rad[0]+ax*math.sin(a)/rad[1]
                ring.append((p,nn/np.linalg.norm(nn),(u0+(u1-u0)*j/n,v0+(v1-v0)*i/(m-1 if not closed else m))))
            R.append(ring)
        for i in range(m if closed else m-1):
            for j in range(n): a,b,c,d=R[i][j],R[i][j+1],R[(i+1)%m][j+1],R[(i+1)%m][j]; s.quad(a,b,c,d)
        if not closed:
            for ring,e in ((R[0],-1),(R[-1],1)):
                c=np.mean([q[0] for q in ring[:-1]],0); t=(path[1]-path[0]) if e<0 else (path[-1]-path[-2]); t=t/np.linalg.norm(t)*e
                for j in range(n):
                    a,b=ring[j],ring[j+1]; p=[(c,t,a[2]),(a[0],t,a[2]),(b[0],t,b[2])]; s.tri(*(p if e>0 else [p[0],p[2],p[1]]))
    def fix(s):                                         # every face looks the way its normals do
        T=[]
        for a,b,c in s.T:
            g=np.cross(b[0]-a[0],c[0]-a[0]); 
            if np.linalg.norm(g)<1e-9: continue
            T.append((a,b,c) if g@(a[1]+b[1]+c[1])>0 else (a,c,b))
        P=np.array([[q[0] for q in t] for t in T]); m=(P.min((0,1))+P.max((0,1)))/2
        s.T=[tuple((q[0]-m,q[1],q[2]) for q in t) for t in T]; return s
    def save(s,name,mat):
        V={};N={};U={};F=[]; key=lambda D,k:D.setdefault(k,len(D)+1); r=lambda x:tuple(round(float(q),4)+0. for q in x)
        for t in s.T: F.append(' '.join(f'{key(V,r(p))}/{key(U,(r((u,1-v))))}/{key(N,r(n))}' for p,n,(u,v) in t))
        with open(MD+name+'.obj','w') as f:
            f.write(f'o {name}\nusemtl {mat}\n')
            for tag,D in (('v',V),('vt',U),('vn',N)):
                for k in D: f.write(tag+' '+' '.join('%.4f'%q for q in k)+'\n')
            for l in F: f.write('f '+l+'\n')
def tex(name,a,spec):
    Image.fromarray(np.clip(a,0,255).astype('uint8'),'RGB').save(TD+name+'.tga'); Image.fromarray(np.clip(spec,0,255).astype('uint8'),'RGB').save(TD+name+'_s.tga')
M={}
# --- glass balls: picture is the ball (top 7/8) and the gold cap (bottom 1/8)
def ball():
    m=Mesh(); R=2.5; k=15; p=[(R*math.sin(a),-R*math.cos(a),.855-(.855-.005)*i/k) for i,a in enumerate(np.linspace(0,math.pi*.955,k+1))]; p[0]=(0,-R,.855)
    m.lathe(p,22,(0,1)); top=p[-1][1]
    m.lathe([(.62,top-.12,.99),(.62,top+.42,.93),(.5,top+.5,.92),(0,top+.5,.90)],12,(0,1))
    m.tube([(.36*math.cos(a),0,top+.78+.36*math.sin(a)) for a in np.linspace(0,2*math.pi,13)[:-1]],.085,6,(0,.9,1,.99),closed=True); return m.fix()
H,W=512,512; yy,xx=np.mgrid[0:H,0:W]; lat=1-yy/(H*.86); u=xx/W
def smooth(d,w): return np.clip(.5-(d-w)*H/2.2,0,1)
def ballpic(name,base,band,line,kind):
    a=np.ones((H,W,3))*np.array(base,float); gl=np.zeros((H,W))
    def put(mask,c,g=0):
        nonlocal a,gl; a=a*(1-mask[...,None])+np.array(c,float)*mask[...,None]; gl=np.maximum(gl*(1-mask),mask*g)
    if kind==0:      # wide band with a zigzag
        put(smooth(abs(lat-.5),.13),band); 
        for y in (.355,.645): put(smooth(abs(lat-y),.012),line)
        z=.5+.075*(2*abs((u*10)%1-.5)*2-1); put(smooth(abs(lat-z)/1.6,.014),line)
    elif kind==1:    # snowflake dots and thin rings
        for y in (.32,.68): put(smooth(abs(lat-y),.02),band)
        for k in range(8):
            du=((u-k/8+.5)%1-.5)*2.2; dv=lat-.5; r=np.hypot(du,dv); th=np.arctan2(dv,du); put(smooth(np.where(r<.12,abs(np.sin(3*th))*r,9),.011),line); put(smooth(r,.022),line)
    else:            # diagonal swirls
        s=(u*6+lat*1.6)%1; put(np.clip((.17-abs(s-.5))*40,0,1)*np.clip((.47-abs(lat-.5))*30,0,1),band); put(np.clip((.035-abs(s-.5))*60,0,1)*np.clip((.47-abs(lat-.5))*30,0,1),line)
    cap=yy>=H*.875; g=205+35*np.sin(u*2*math.pi*24); a[cap]=np.stack([g,g*.80,g*.38],-1)[cap]
    s=np.ones((H,W,3))*170; s[cap]=[230,190,90]; tex(name,a,s)
ballpic('m_orn_red',(150,8,16),(214,170,70),(250,240,225),0); ballpic('m_orn_gold',(205,142,34),(150,10,18),(250,236,200),2); ballpic('m_orn_green',(10,98,42),(210,215,222),(240,246,250),1)
for c in ('red','gold','green'): M['orn_'+c]=(ball(),'m_orn_'+c)
# --- presents: picture left half paper, right half ribbon
def gift(sx,sy,sz):
    m=Mesh(); P=(.02,.02,.48,.98); B=(.55,.05,.95,.95); l=.16; h=sz*.27
    m.box((-sx,-sy,0),(sx,sy,sz-h),P); m.box((-sx-l,-sy-l,sz-h),(sx+l,sy+l,sz),(.02,.02,.48,.35))
    w=.42; e=.07
    for ax in (0,1):
        q=(sx,sy)[ax]
        for g,z0,z1 in ((0,0,sz-h),(l,sz-h,sz+e)):
            lo=[-w,-w,z0-(e if z0==0 else 0)]; hi=[w,w,z1]; lo[ax]=-(q+g+e); hi[ax]=q+g+e; m.box(lo,hi,B)
    for d in (-1,1):                                   # bow: two loops, two tails
        a=math.radians(24); E=[(1.12*(1-math.cos(t)),.58*math.sin(t)*(.55+.45*(1-math.cos(t))/2)) for t in np.linspace(0,2*math.pi,17)[:-1]]
        m.tube([(d*(x*math.cos(a)-z*math.sin(a)),0,sz+.30+x*math.sin(a)+z*math.cos(a)) for x,z in E],(.055,.42),8,B,closed=True)
        a=math.radians(35*d); c,s=math.cos(a),math.sin(a); m.tube([(x*c*d,x*s*d+.0,sz+.12+z) for x,z in ((.1,.25),(.8,.42),(1.5,.12),(1.9,.02))],(.05,.30),6,B,flat=(-s,c,0))
    m.lathe([(0,sz-.02,.5),(.40,sz+.1,.5),(.46,sz+.32,.5),(.3,sz+.55,.5),(0,sz+.62,.5)],10,(.55,.95)); return m.fix()
def giftpic(name,paper,pat,rib,kind):
    a=np.zeros((256,256,3)); y,x=np.mgrid[0:256,0:256]; p=np.ones((256,256,3))*np.array(paper,float); X=(x/128.)%1; Y=y/256.
    if kind==0: k=np.clip((.10-np.hypot(((X*4+(np.floor(Y*8)%2)*.5)%1-.5),(Y*8)%1-.5)+.08)*12,0,1)
    elif kind==1: k=np.clip((.22-abs((X*4+Y*8)%1-.5))*14,0,1)
    else: k=np.maximum(np.clip((.07-abs((X*3)%1-.5))*22,0,1),np.clip((.07-abs((Y*6)%1-.5))*22,0,1))
    p=p*(1-k[...,None])+np.array(pat,float)*k[...,None]; r=np.ones((256,256,3))*np.array(rib,float)*(.86+.14*np.cos((x-192)/64*math.pi*3))[...,None]
    a=np.where((x<128)[...,None],p,r); s=np.where((x<128)[...,None],60,190)*np.ones(3); tex(name,a,s)
giftpic('m_gift_red',(158,14,24),(235,225,215),(222,178,78),0); giftpic('m_gift_blue',(24,66,140),(190,205,225),(225,228,235),1); giftpic('m_gift_green',(16,104,48),(226,200,110),(176,16,28),2)
M['gift_red']=(gift(2.3,2.3,3.9),'m_gift_red'); M['gift_blue']=(gift(2.9,1.9,2.9),'m_gift_blue'); M['gift_green']=(gift(2.0,2.0,3.2),'m_gift_green')
# --- candy cane
pth=[(-1.5,0,z) for z in np.linspace(-4.2,1.9,9)]+[(1.5*-math.cos(a),0,1.9+1.5*math.sin(a)) for a in np.linspace(0,math.pi,12)[1:]]+[(1.5,0,1.0)]
L=np.r_[0,np.cumsum([np.linalg.norm(np.subtract(b,a)) for a,b in zip(pth,pth[1:])])]
m=Mesh(); m.tube(pth,.62,12,(0,0,1,1))
def rev(t): return tuple((p,n,(uu,L[min(len(L)-1,int(round(vv*(len(pth)-1))))]/L[-1])) for p,n,(uu,vv) in t)
m.T=[rev(t) for t in m.T]; M['cane']=(m.fix(),'m_cane')
y,x=np.mgrid[0:512,0:128]; s=((y/512)*6.5+x/128.)%1; k=np.clip((.25-abs(s-.5))*30,0,1)[...,None]; k2=np.clip((.035-abs((s+.5)%1-.5))*50,0,1)[...,None]
a=np.array([236,232,226.])*(1-k)+np.array([176,12,22.])*k; a=a*(1-k2)+np.array([176,12,22.])*k2; tex('m_cane',a,np.ones((512,128,3))*150)
# --- star
m=Mesh(); P=[np.array([(3.5 if i%2==0 else 1.5)*math.sin(i*math.pi/5),0,(3.5 if i%2==0 else 1.5)*math.cos(i*math.pi/5)]) for i in range(10)]
for i in range(10):
    for d in (-1,1): t=[P[i],P[(i+1)%10],np.array([0,d*1.05,0])]; uv=[(.5+q[0]/8,.5-q[2]/8) for q in t]; m.flat(t if d<0 else [t[1],t[0],t[2]],uv)
for t in range(len(m.T)):                               # outward normals
    a_,b_,c_=m.T[t]; n=a_[1]; n=n if n@(a_[0]+b_[0]+c_[0])>0 else -n; m.T[t]=tuple((q[0],n,q[2]) for q in (a_,b_,c_))
M['star']=(m.fix(),'m_star'); y,x=np.mgrid[0:128,0:128]; g=(1.08-.25*np.hypot(x-64,y-64)/64)[...,None]; tex('m_star',np.array([226,168,48.])*g,np.ones((128,128,3))*np.array([255,215,120]))
for n,(m,mat) in M.items(): m.save(n,'textures/gleanxmas/'+mat); print(n,len(m.T),'triangles, size',np.round(np.ptp([q[0] for t in m.T for q in t],0),1))
# a glass splinter for the ones that break
im=np.zeros((64,64,4),'uint8'); pts=np.array([[10,50],[22,12],[34,8],[56,40],[36,54]]); big=np.zeros((512,512),'uint8'); cv2.fillPoly(big,[pts*8],255,cv2.LINE_AA); al=cv2.resize(big,(64,64),interpolation=cv2.INTER_AREA); yy,xx=np.mgrid[0:64,0:64]; v=150+90*((xx+yy)%40<14); im[...,:3]=v[...,None]; im[...,3]=al; Image.fromarray(im,'RGBA').save(TD+'shard.tga')
# --- preview, with back faces dropped like the game does
env=[np.asarray(Image.open(f'{envd}/nade{i}.png')).astype(float)/255 for i in range(6)] if envd else None
def cube(d):
    ax=np.abs(d).argmax(-1); s=np.take_along_axis(d,ax[...,None],-1)[...,0]; f=ax*2+(s<0); o=np.zeros(d.shape)
    for i in range(6):
        k=f==i; q=d[k]/np.abs(s[k])[:,None]; a_,b_=[(1,2),(0,2),(0,1)][i//2]; o[k]=env[i][((q[:,b_]*.5+.5)*63).astype(int).clip(0,63),((q[:,a_]*.5+.5)*63).astype(int).clip(0,63)]
    return o
def render(m,mat,Rm,S=360,scale=34):
    T=np.asarray(Image.open(TD+mat+'.tga')).astype(float)/255; Sp=np.asarray(Image.open(TD+mat+'_s.tga')).astype(float)/255; Z=np.full((S,S),-1e9); O=np.zeros((S,S,3)); A=np.zeros((S,S)); li=np.array([-.45,-.6,.66]); li/=np.linalg.norm(li); hv=li+np.array([0,-1,0]); hv/=np.linalg.norm(hv)
    for t in m.T:
        p=np.array([Rm@q[0] for q in t]); n=np.array([Rm@q[1] for q in t]); uv=np.array([q[2] for q in t]); sx=S/2+p[:,0]*scale; sy=S/2-p[:,2]*scale; z=-p[:,1]
        ar=(sx[1]-sx[0])*(sy[2]-sy[0])-(sx[2]-sx[0])*(sy[1]-sy[0])
        if ar>=0: continue
        x0,x1=int(max(0,sx.min())),int(min(S-1,sx.max()+1)); y0,y1=int(max(0,sy.min())),int(min(S-1,sy.max()+1))
        if x1<x0 or y1<y0: continue
        gy,gx=np.mgrid[y0:y1+1,x0:x1+1]; w0=((sx[1]-gx)*(sy[2]-gy)-(sx[2]-gx)*(sy[1]-gy))/ar; w1=((sx[2]-gx)*(sy[0]-gy)-(sx[0]-gx)*(sy[2]-gy))/ar; w2=1-w0-w1
        d=w0*z[0]+w1*z[1]+w2*z[2]; k=(w0>=-1e-6)&(w1>=-1e-6)&(w2>=-1e-6)&(d>Z[y0:y1+1,x0:x1+1])
        if not k.any(): continue
        b=np.stack([w0[k],w1[k],w2[k]],1); nn=b@n; nn/=np.linalg.norm(nn,axis=1,keepdims=True); q=b@uv; tx=(q[:,0]*(T.shape[1]-1)).astype(int).clip(0,T.shape[1]-1); ty=(q[:,1]*(T.shape[0]-1)).astype(int).clip(0,T.shape[0]-1)
        c=T[ty,tx]*(.22+.95*np.clip(nn@li,0,1))[:,None]+Sp[ty,tx]*(np.clip(nn@hv,0,1)**40)[:,None]*.8
        if env is not None: v=np.array([0,1.,0]); r=v-2*(nn@v)[:,None]*nn; c=c*(1+2.2*Sp[ty,tx]*cube(r))
        Z[y0:y1+1,x0:x1+1][k]=d[k]; O[y0:y1+1,x0:x1+1][k]=c; A[y0:y1+1,x0:x1+1][k]=1
    return O,A
def rot(a,b,c):
    ca,sa,cb,sb,cc,sc=[f(math.radians(q)) for q in (a,b,c) for f in (math.cos,math.sin)]; return np.array([[cc,0,sc],[0,1,0],[-sc,0,cc]])@np.array([[1,0,0],[0,cb,-sb],[0,sb,cb]])@np.array([[ca,-sa,0],[sa,ca,0],[0,0,1]])
SS=2; C=np.ones((760*SS//2,1480*SS//2,3))*np.array([.13,.115,.10])
sheet=np.ones((2*370*SS,4*370*SS,3))*np.array([.12,.105,.095])
for i,(n,(m,mat)) in enumerate(M.items()):
    O,A=render(m,mat,rot(30 if 'gift' in n else 15,26 if 'gift' in n else 14,{'cane':14,'star':-10}.get(n,-14 if 'orn' in n else 5)),370*SS,(56 if 'orn' in n else 38 if n in('cane','star') else 46)*SS)
    r,c=divmod(i,4); q=sheet[r*370*SS:(r+1)*370*SS,c*370*SS:(c+1)*370*SS]; q[:]=q*(1-A[...,None])+O*A[...,None]
im=(np.clip(sheet,0,1)*255).astype('uint8'); cv2.imwrite(prev,cv2.resize(im,None,fx=1/SS,fy=1/SS,interpolation=cv2.INTER_AREA)[...,::-1])
