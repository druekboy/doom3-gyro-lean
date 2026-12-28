# Paints what the altars make of the two guns, over the game's own pictures: three ways, four steps each.
import sys, os, zlib; sys.path.insert(0,'/home/claude/hell/tools')
from wad import *; from PIL import Image
from scipy import ndimage as nd
OUT='/home/claude/hell/mod/sprites'; PAD=16
P=pal.astype(float)
def snap(rgb,cold=False):
    f=rgb.reshape(-1,3).astype(float); u,inv=np.unique((f/4).round().astype(int),axis=0,return_inverse=True); u=u*4.
    w=np.array([.9,1.2,.8]); d=(((u[:,None]-P[None])*w)**2).sum(2); return P[d.argmin(1)][inv.ravel()].reshape(rgb.shape)
def noise(seed,h,w,scale,ox,oy,zoom=1.,oct=3):
    g=np.random.default_rng(seed); G=g.random((64,64)); y,x=np.mgrid[0:h,0:w].astype(float); out=0; amp=1; tot=0
    for o in range(oct):
        s=scale/2**o*zoom; out=out+amp*nd.map_coordinates(G,[((y-oy)/s+40+7*o)%64,((x-ox)/s+40+13*o)%64],order=1,mode='wrap'); tot+=amp; amp*=.55
    return out/tot
def ramp(l,stops):
    xs=[s[0] for s in stops]; return np.stack([np.interp(l,xs,[s[1][c] for s in stops]) for c in range(3)],-1)
def ridge(n,w=.035): return np.clip(1-abs(n-.5)/w,0,1)
# frame: where the muzzle is, where the back of the gun is, how big it is drawn, where an eye would sit
F={'PISGA0':((33,2),(34,22),1.,5),'PISGB0':((55,2),(55,23),1.02,5),'PISGC0':((41,2),(41,26),1.15,6),
   'SHTGA0':((42,2),(42,47),1.2,8),'SHTGB0':((60,2),(64,86),1.6,9),'SHTGC0':((21,2),(20,112),1.9,10),'SHTGD0':((12,2),(30,110),1.9,10),'SHOTA0':((60,5),(24,5),.8,3)}
RAMP={'F':[(0,(16,2,6)),(.25,(66,10,18)),(.5,(142,40,44)),(.75,(206,98,88)),(1,(250,190,166))],
      'I':[(0,(2,2,2)),(.35,(20,17,16)),(.6,(48,40,36)),(.85,(100,84,72)),(1,(190,160,130))],
      'S':[(0,(8,12,30)),(.3,(44,56,92)),(.55,(120,134,160)),(.8,(202,206,206)),(1,(250,250,240))]}
HAND={'F':[(0,(20,2,2)),(.3,(82,14,12)),(.6,(156,44,30)),(1,(226,130,92))],'I':[(0,(4,2,2)),(.4,(30,20,16)),(.8,(70,48,36)),(1,(120,86,60))],
      'S':[(0,(10,14,40)),(.35,(56,74,128)),(.7,(140,160,206)),(1,(224,232,250))]}
def disc(a,al,x,y,r,col,sq=1.):
    h,w=al.shape; Y,X=np.mgrid[0:h,0:w]; m=((X-x)**2+((Y-y)/sq)**2)<=r*r; a[m]=col; al[m]=True; return m
def spike(a,al,x,y,dx,dy,l,b,lo,hi):
    n=max(1e-6,(dx*dx+dy*dy)**.5); dx/=n; dy/=n
    for t in np.arange(0,l,.4):
        k=t/l; w=b*(1-k)**.8
        for s in np.arange(-w,w+.01,.4):
            X,Y=int(round(x+dx*t-dy*s)),int(round(y+dy*t+dx*s))
            if 0<=Y<al.shape[0] and 0<=X<al.shape[1]:
                q=.5-.5*s/max(w,.5); c=np.array(lo)*(1-q)*(1-.3*k)+np.array(hi)*q*(.55+.45*k); a[Y,X]=c; al[Y,X]=True
def paint(name,way,step):
    raw=patch(lump(name)); h,w,lx,ty=struct.unpack('<hhhh',lump(name)[:8])[1],struct.unpack('<hhhh',lump(name)[:8])[0],*struct.unpack('<hhhh',lump(name)[:8])[2:]
    A=np.pad(raw,((PAD,0),(PAD,PAD)),constant_values=-1); H,W=A.shape; al=A>=0; rgb=np.where(al[...,None],P[np.maximum(A,0)],0.)
    (mx,my),(ex,ey),zoom,er=F[name]; mx+=PAD; my+=PAD; ex+=PAD; ey+=PAD
    L=(rgb@[.3,.59,.11])/255; sat=(rgb[...,0]-rgb[...,2])
    skin=al&(sat>34)&(rgb[...,0]>rgb[...,1]+10); skin=nd.binary_closing(skin,iterations=2)&al; skin=nd.binary_opening(skin,iterations=1)
    if name=='SHOTA0': skin[:]=False
    gun=al&~skin; lab,n=nd.label(gun)
    if n>1:
        sz=nd.sum(gun,lab,range(1,n+1)); big=1+int(np.argmax(sz))
        for i in range(1,n+1):
            if i!=big and sz[i-1]<60: skin|=lab==i
        gun=al&~skin
    if step==0: return rgb,al,gun,lx+PAD,ty+PAD
    big=noise(11+ord(way),H,W,15,mx,my,zoom); mid=noise(23+ord(way),H,W,8,mx,my,zoom); fine=noise(5+ord(way),H,W,3.4,mx,my,zoom,2)
    # it starts at the hand and climbs to the muzzle
    dist=nd.distance_transform_edt(~skin) if skin.any() else np.hypot(np.mgrid[0:H,0:W][1]-ex,np.mgrid[0:H,0:W][0]-ey); dist=dist/max(1,dist[gun].max())
    want={1:.34,2:.62,3:.9,4:1.2}[step]; score=.55*dist+.75*(big-.2); q=np.quantile(score[gun],min(want,1)); cov=gun&((score<=q)|(step==4))
    lum=np.clip(L*1.55+.10,0,1); lo,hi=np.quantile(lum[gun],[.03,.97]); lum=np.clip((lum-lo)/max(hi-lo,.1),0,1)
    form=nd.gaussian_filter(lum,.7); out=rgb.copy()
    if way=='F':
        # rounded by its own shape: flesh has no edges
        inside=nd.distance_transform_edt(cov); round_=np.clip(inside/(3.2*zoom),0,1)
        v=.16+.36*form+.26*round_+.42*(mid-.5)+.22*(fine-.5); out[cov]=ramp(v,RAMP['F'])[cov]
        vein=ridge(big,.03)*(inside>1); out=np.where((cov&(vein>.45))[...,None],out*.35+np.array([60,8,40])*.65,out)
        vein2=ridge(mid,.022)*(inside>1.5); 
        if step>=2: out=np.where((cov&(vein2>.6))[...,None],np.array([232,120,104]),out)
        edge=cov&nd.binary_dilation(gun&~cov); out[edge]=out[edge]*.35+np.array([90,0,4])*.4
    elif way=='I':
        v=.12+.62*form+.30*(fine-.5); out[cov]=ramp(v,RAMP['I'])[cov]
        c=np.maximum(ridge(big,.034),ridge(mid,.022) if step>=2 else 0); w2=np.maximum(ridge(big,.10),ridge(mid,.07) if step>=2 else 0)
        out=np.where((cov&(w2>.2))[...,None],out*.45+np.array([150,24,0])*.6*w2[...,None],out); out=np.where((cov&(c>.35))[...,None],np.array([255,128,16]),out); out=np.where((cov&(c>.8))[...,None],np.array([255,232,112]),out)
    else:
        inside=nd.distance_transform_edt(cov); v=.22+.62*form+.34*(np.clip(inside/(3*zoom),0,1)-.5)+.12*(fine-.5); out[cov]=ramp(v,RAMP['S'])[cov]
        facet=((np.mgrid[0:H,0:W][1]-mx)*.8+(np.mgrid[0:H,0:W][0]-my)*.55+big*26)/zoom; f=(facet%9)/9; out=np.where((cov&(f<.13))[...,None],out*.55+np.array([20,40,110])*.45,out); out=np.where((cov&(f>.87))[...,None],out*.6+np.array([255,255,255])*.4,out)
        g=ridge(big,.045); out=np.where((cov&(g>.3))[...,None],np.array([70,150,255]),out); out=np.where((cov&(g>.75))[...,None],np.array([214,240,255]),out)
    # the hand goes last
    if step>=3 and skin.any():
        d2=nd.distance_transform_edt(~gun); d2=d2/max(1,d2[skin].max()); hc=skin&((step==4)|(d2+.5*(big-.5)<.38)); hl=np.clip(L*1.35,0,1)
        hv=np.clip(hl+(.24 if way=='F' else .1)*(mid-.5),0,1); out[hc]=ramp(hv,HAND[way])[hc]
        if way=='F': out=np.where((hc&(ridge(mid,.03)>.5))[...,None],out*.5+np.array([50,0,20])*.5,out)
        if way=='I': cc=ridge(big,.03); out=np.where((hc&(cc>.3))[...,None],np.array([240,90,8]),out); out=np.where((hc&(cc>.8))[...,None],np.array([255,220,90]),out)
        if way=='S': cc=ridge(big,.035); out=np.where((hc&(cc>.5))[...,None],np.array([90,170,255]),out)
        edge=hc&nd.binary_dilation(skin&~hc); out[edge]*=.6
    al2=al.copy()
    # what grows out of it, along the outline from the muzzle back
    sil=nd.binary_erosion(gun); G=nd.gaussian_filter(gun.astype(float),2.2); gy,gx=np.gradient(G); rows=[y for y in range(H) if gun[y].any()]; top,bot=rows[0],rows[-1]; span=bot-top
    def side(frac,left):
        y=int(top+span*frac); xs=np.where(gun[y])[0]
        if not len(xs): return None
        x=xs[0] if left else xs[-1]
        if skin[y,max(0,x-2) if left else min(W-1,x+2)]: return None
        nx,ny=-gx[y,x],-gy[y,x]; k=max(1e-6,np.hypot(nx,ny)); return x,y,nx/k,ny/k
    r=np.random.default_rng(ord(way)*7+3)
    z=zoom if name[0]=='S' and name!='SHOTA0' else (1. if name!='SHOTA0' else .55)
    grow=out.copy(); ga=al2.copy()
    if name!='SHOTA0' or step>=2:
        pts=[.07,.16,.25,.34,.44,.55,.66,.8]
        for i,fr in enumerate(pts):
            for left in (True,False):
                j=r.random(3)
                if step==1 or (step==2 and i%3) or (step==3 and i%2 and way!='F'): continue
                s=side(fr,left)
                if not s: continue
                x,y,nx,ny=s
                if way=='F' and fr<.3 and step>=3: spike(grow,ga,x-nx,y-ny,nx,ny-.9,(3.5+2.5*j[0]+(step==4)*2)*z,1.5*z,(150,120,84),(255,246,214))
                elif way=='F' and (step==4 or i%2==0):
                    c=r.random()*.8; px,py=float(x),float(y); a0=np.arctan2(ny,nx)
                    for t in range(int((5+6*j[1])*z)): px+=np.cos(a0); py+=np.sin(a0); a0+=.16*(1 if left else -1)*(1+c); disc(grow,ga,px,py,max(.6,(1.7-.13*t/z)*z*.8),(118+7*(t%4)*4,26,34))
                elif way=='I': spike(grow,ga,x-nx,y-ny,nx+(0),ny-.35,(3+4*j[0]+(step==4)*3)*z,1.7*z,(8,6,6),(120,98,84))
                elif way=='S' and step>=3:
                    dd=(2.5+2.5*j[1])*z; spike(grow,ga,x+nx*dd,y+ny*dd+1,nx*.3,-1,(4+4*j[0])*z,1.3*z,(40,70,170),(232,244,255)); spike(grow,ga,x+nx*dd,y+ny*dd+1,nx*.2,1,(2+2*j[0])*z,1.2*z,(30,50,140),(190,215,255))
                elif way=='S': spike(grow,ga,x-nx,y-ny,nx*.6,ny-.9,(3+2*j[0])*z,1.2*z,(60,80,140),(240,244,250))
        # growths stay behind the gun
        new=ga&~al2; out[new]=grow[new]; al2|=new
        if way=='F' and step>=3 or way!='F': m=cov&nd.binary_dilation(~al2)
    # an eye, a furnace, a light
    if step>=2:
        R=er*(.8 if step==2 else 1. if step==3 else 1.25); 
        if way=='F':
            disc(out,al2,ex,ey,R+1.4,(60,6,14),.8); disc(out,al2,ex,ey,R,(222,206,170),.72); m=disc(out,al2,ex,ey,R,(222,206,170),.72)
            for k in range(7): a=r.random()*6.28; [out.__setitem__((int(ey+np.sin(a)*q*.7),int(ex+np.cos(a)*q)),(190,60,44)) for q in np.arange(R*.62,R*.98,.5)]
            disc(out,al2,ex,ey,R*.58,(200,110,0)); disc(out,al2,ex,ey,R*.42,(255,196,24)); Y,X=np.mgrid[0:H,0:W]; out[(abs(X-ex)<=max(.6,R*.13))&(abs(Y-ey)<=R*.5)]=(6,2,2); disc(out,al2,ex-R*.3,ey-R*.3,max(.6,R*.15),(255,255,255))
        elif way=='I':
            disc(out,al2,ex,ey,R+1.2,(6,5,5)); disc(out,al2,ex,ey,R*.9,(150,20,0)); disc(out,al2,ex,ey,R*.66,(255,110,8)); disc(out,al2,ex,ey,R*.38,(255,236,130))
            for k in range(-1,2): out[int(ey-R):int(ey+R)+1,int(round(ex+k*R*.55))]=(10,8,8)
        else:
            Y,X=np.mgrid[0:H,0:W]; D=abs(X-ex)+abs(Y-ey)*.8; 
            for q,c in ((R*1.45,(20,30,90)),(R*1.15,(40,110,240)),(R*.8,(130,200,255)),(R*.42,(255,255,255))): m=D<=q; out[m]=c; al2|=m
    if way=='S' and step==4:
        # broken, and held together by nothing
        Y,X=np.mgrid[0:H,0:W]; cut=((Y-my)*.9+(X-mx)*.42*(1 if name!='SHOTA0' else 3)+(big-.5)*8)/zoom; k=(cut%(17 if name!='SHOTA0' else 12)); gap=gun&(k<1.5)&(np.hypot(X-ex,Y-ey)>er*1.6); near=gun&(k<2.6)&~gap&(np.hypot(X-ex,Y-ey)>er*1.6); al2&=~gap; out[near]=(120,196,255)
    if way=='F' and step==4:
        for k,(dx,dy) in enumerate(((-.55,.9),(.62,.75),(-.35,-.8),(.3,1.25))):       # smaller eyes
            x,y=ex+dx*er*2.1,ey+dy*er*1.6
            if 0<=int(y)<H and 0<=int(x)<W and al[int(y),int(x)]: q=er*(.3+.09*k); disc(out,al2,x,y,q+.9,(56,4,12)); disc(out,al2,x,y,q,(255,190,30)); disc(out,al2,x,y,max(.5,q*.4),(8,2,2))
    return out,al2,gun|(al2&~al),lx+PAD,ty+PAD
def save(fn,rgb,al,lx,ty):
    a=np.dstack([snap(np.clip(rgb,0,255)),al*255.]).astype('uint8'); ys,xs=np.where(al); x0,x1,y0=xs.min(),xs.max()+1,ys.min(); y1=ys.max()+1; a=a[y0:y1,x0:x1]; Image.fromarray(a).save(fn,optimize=False)
    b=open(fn,'rb').read(); c=struct.pack('>ii',int(lx-x0),int(ty-y0)); g=struct.pack('>I',8)+b'grAb'+c+struct.pack('>I',zlib.crc32(b'grAb'+c)&0xffffffff); open(fn,'wb').write(b[:33]+g+b[33:])
def flash(name,way):
    b=lump(name); w,h,lx,ty=struct.unpack('<hhhh',b[:8]); A=patch(b); al=A>=0; c=np.where(al[...,None],P[np.maximum(A,0)],0.); l=(c@[.4,.4,.2])/255
    R={'F':[(0,(40,0,10)),(.4,(170,20,60)),(.7,(255,120,120)),(1,(255,240,220))],'I':[(0,(60,10,0)),(.35,(220,70,0)),(.7,(255,190,40)),(1,(255,255,220))],'S':[(0,(0,10,70)),(.35,(20,80,230)),(.7,(120,200,255)),(1,(255,255,255))]}[way]; return ramp(l,R),al,lx,ty
if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True); [os.remove(f'{OUT}/{f}') for f in os.listdir(OUT)]; done=[]
    for g,fs in (('P',['PISGA0','PISGB0','PISGC0']),('S',['SHTGA0','SHTGB0','SHTGC0','SHTGD0'])):
        for way in 'FIS':
            for st in range(1,5):
                for f in fs:
                    o,al,gun,lx,ty=paint(f,way,st); save(f'{OUT}/{g}{way}{st}X{f[4]}0.png',o,al,lx,ty)
                f='PISGA0' if g=='P' else 'SHOTA0'; o,al,gun,lx,ty=paint(f,way,st)
                if g=='P': gun=gun.copy(); gun[PAD+36:]=False; al=al&gun
                ys,xs=np.where(al); save(f'{OUT}/{g}{way}{st}YA0.png',o,al,(xs.min()+xs.max())//2+1,ys.max()+1)
            for f in (['PISFA0'] if g=='P' else ['SHTFA0','SHTFB0']): c,al,lx,ty=flash(f,way); save(f'{OUT}/{g}{way}FL{f[4]}0.png',c,al,lx,ty)
    o,al,gun,lx,ty=paint('PISGA0','F',0); gun[PAD+34:]=False; al&=gun; ys,xs=np.where(al); save(f'{OUT}/PB0YA0.png',o,al,(xs.min()+xs.max())//2+1,ys.max()+1)
    # a sheet to look at
    im=Image.new('RGB',(1720,1500),(58,54,62)); y=4
    for g,fs in (('P',['A','B']),('S',['A','C'])):
        for way in 'FIS':
            x=4
            for f in fs:
                for st in range(1,5):
                    q=Image.open(f'{OUT}/{g}{way}{st}X{f}0.png'); k=2 if g=='P' or f=='A' else 1.4; q=q.resize((int(q.width*k),int(q.height*k)),0); im.paste(q,(x,y),q); x+=q.width+8
            q=[Image.open(f'{OUT}/{g}{way}{st}YA0.png') for st in range(1,5)]; 
            yy=y
            for i in q: i=i.resize((i.width*2,i.height*2),0); im.paste(i,(1560,yy),i); yy+=i.height//2+18
            y+=225 if g=='P' else 262
    im.save('/tmp/p.png')
