import sys; sys.path.insert(0,'/tmp'); from hudpix import *
import colorsys
BG2=Image.open('/tmp/mk/bg2.png').convert('RGB'); yy,xx=np.indices((H,W0)); BAY=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16.
CL=np.array([(1,0,0),(0,1,0),(0,0,1),(1,1,0),(0,1,1),(0,0,0),(1,0,1),(1,1,1)],float); G,B,M,N,I,K0,F,T=range(8)
def ids(p): 
    im=np.asarray(Image.open(p).convert('RGBA'),float)/255; h,w=im.shape[:2]; fy,fx=h//H,w//W0; q=im[:H*fy,:W0*fx].reshape(H,fy,W0,fx,4).transpose(0,2,1,3,4).reshape(H,W0,-1,4); lab=((q[...,None,:3]-CL)**2).sum(-1).argmin(-1); cnt=np.stack([((lab==k)&(q[...,3]>.5)).sum(-1) for k in range(8)],-1).astype(float); cnt[...,I]*=2.2; cnt[...,K0]*=1.6; return cnt.argmax(-1),(q[...,3]>.5).mean(-1)>.5
def hue(t,l=1.,s=1.): return np.array([colorsys.hsv_to_rgb(x%1,s,1) for x in np.ravel(t)]).reshape(*np.shape(t),3)*255*l
def grow(m): o=m.copy(); o[1:]|=m[:-1]; o[:-1]|=m[1:]; o[:,1:]|=m[:,:-1]; o[:,:-1]|=m[:,1:]; return o
def toon(w):
    c,_=small(f'/tmp/mk/hud_{w}_toon.png',1.1); k,m=ids(f"/tmp/mk/hud_{w}_toon_id.png"); l=gaussian_filter(c.max(-1)*m,.55)/np.maximum(gaussian_filter(m.astype(float),.55),.1); o=np.zeros((H,W0,4),'uint8')
    R={G:[(120,44,10),(204,96,8),(255,166,16),(255,214,48),(255,246,150)],B:[(110,84,170),(184,166,226),(236,230,255),(255,255,255),(255,255,255)],N:[(120,90,150),(196,176,206),(255,244,224),(255,255,255),(255,255,255)],F:[(20,8,52),(38,16,92),(66,28,150),(104,52,214),(160,110,255)],T:[(110,8,50),(190,20,80),(255,60,120),(255,110,150),(255,170,190)],I:[(0,190,255)]*2+[(80,240,255)]*2+[(230,255,255)],K0:[(10,4,24)]*5}
    for q in R:
        z=m&(k==q); 
        if not z.any(): continue
        lo,hi=np.percentile(l[z],4),np.percentile(l[z],97); lev=np.clip(((l-lo)/max(hi-lo,.02)+0)*5,0,4.99).astype(int); o[z]=np.c_[np.array(R[q])[lev[z]],np.full(z.sum(),255)]
    z=m&(k==M); lo,hi=np.percentile(l[z],4),np.percentile(l[z],97); t=np.clip((l-lo)/(hi-lo),0,1); lev=np.floor(t*4)/3; h=hue(xx/46.+yy/40.); col=np.where((lev<1)[...,None],h*(.35+.65*lev[...,None]),h+(255-h)*.6); o[z]=np.c_[np.clip(col[z],0,255),np.full(z.sum(),255)]
    ink=grow(m)&~m; o[ink]=(12,5,26,255)
    # inside, too: where one thing ends on another
    e=np.zeros_like(m); d=(k[:,1:]!=k[:,:-1])&m[:,1:]&m[:,:-1]; dark=lambda a,b:l[a]<l[b]
    for (dy,dx) in ((0,1),(1,0)):
        a=k[:H-dy,:W0-dx]; b=k[dy:,dx:]; q=(a!=b)&m[:H-dy,:W0-dx]&m[dy:,dx:]&~np.isin(a,(I,K0))&~np.isin(b,(I,K0))&((a==F)|(b==F)|(a==T)|(b==T)); e[:H-dy,:W0-dx]|=q
    o[e]=(12,5,26,255); trim(o,k,m); return o
def trim(o,k,m):
    f=m&(k==F); up=np.zeros_like(m); up[1:]=~m[:-1]; up[0]=True; s=np.zeros_like(m); s[:,1:]|=~m[:,:-1]; s[:,:-1]|=~m[:,1:]; z=f&(s|up); o[z]=np.c_[np.clip(hue(xx/70.+yy/50.)[z]+40,0,255),np.full(z.sum(),255)]
def gold(w):
    c,m=small(f'/tmp/mk/hud_{w}_gold.png',.8); k,_=ids(f'/tmp/mk/hud_{w}_gold_id.png'); c=np.clip(c*1.12,0,1)
    from scipy.cluster.vq import kmeans2; x=c[m]; np.random.seed(2); cc,_=kmeans2(x,44,minit='++',iter=25); lab=((x[:,None]-cc[None])**2).sum(-1).argmin(1); o=np.zeros((H,W0,4),'uint8'); o[m]=np.c_[np.clip(cc[lab]*255,0,255),np.full(m.sum(),255)]; z=m&(k==I); o[z]=(255,226,60,255); trim(o,k,m); return o
if __name__=='__main__':
    c=clean(BG2); out=Image.new('RGB',(1280*2+10,3*310)); 
    for i,w in enumerate('abc'):
        for j,f in enumerate((gold,toon)): im=put(None,f(w),c); im.save(f'/tmp/mk/arc_{w}{j}.png'); out.paste(im.convert('RGB').crop((0,420,1280,720)),(j*1290,i*310))
    out.save('/tmp/mk/a.png')
