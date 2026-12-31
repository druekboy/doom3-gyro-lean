import numpy as np, sys; from PIL import Image; from scipy.ndimage import gaussian_filter
N=32
def grid(p):
    im=Image.open(p).convert('RGBA'); a=np.asarray(im,float)/255; f=a.shape[0]//N; q=a.reshape(N,f,N,f,4).transpose(0,2,1,3,4).reshape(N,N,-1,4); al=q[...,3].mean(-1); c=(q[...,:3]*q[...,3:]).sum(2)/np.maximum(q[...,3].sum(-1),1e-6)[...,None]; return c,al,q
CL=np.array([(1,0,0),(0,1,0),(0,0,1),(1,1,0),(0,1,1),(0,0,0),(1,0,1),(1,1,1)],float)  # gold belly mane bone iris black frame mouth
def ids(p):
    _,_,q=grid(p); lab=((q[...,None,:3]-CL)**2).sum(-1).argmin(-1); cnt=np.stack([((lab==k)&(q[...,3]>.5)).sum(-1) for k in range(8)],-1).astype(float); cnt[...,4]*=3; return cnt.argmax(-1)
def pack(name,R,ink=(8,4,14),sharp=1.2,th=.42):
    c,al,_=grid(f'/tmp/mk/ic{name}.png'); q=ids(f'/tmp/mk/ic{name}_id.png'); m=al>th; l=c.mean(-1); bl=gaussian_filter(l*m,1.)/np.maximum(gaussian_filter(m.astype(float),1.),.05); l=l+(l-bl)*sharp; o=np.zeros((N,N,4),'uint8')
    for k,r in R.items():
        z=m&(q==k)
        if not z.any(): continue
        lo,hi=np.percentile(l[z],6),np.percentile(l[z],95); lev=np.clip((l[z]-lo)/max(hi-lo,.02)*len(r),0,len(r)-.01).astype(int); o[z]=np.c_[np.array(r)[lev],np.full(z.sum(),255)]
    g=m.copy(); g[1:]|=m[:-1]; g[:-1]|=m[1:]; g[:,1:]|=m[:,:-1]; g[:,:-1]|=m[:,1:]; o[g&~m]=(*ink,255); return o,q,m
black=[(18,12,28),(30,20,46),(44,28,70),(72,44,112),(122,82,178)]; vio=[(70,20,110),(112,34,170),(160,56,226),(206,110,255)]; green=[(12,60,20),(24,116,34),(54,190,60),(150,255,110)]; bone=[(86,84,74),(136,132,116),(188,184,164),(236,232,214)]
A,q,m=pack('D',{0:black,1:vio,2:green,3:bone,4:[(200,255,60)],5:[(6,4,8)],6:black,7:[(120,10,40),(200,30,60)]})
stone=[(38,44,28),(62,70,44),(92,102,66),(128,136,98),(170,174,148),(206,206,192)]
B,q,m=pack('H',{0:stone,1:stone,2:stone,3:stone,4:stone,5:stone,6:stone,7:stone})
# something looks out of it
yy,xx=np.mgrid[0:N,0:N]
hole=(B[...,3]==0)&(xx>12)&(xx<22)&(yy>7)&(yy<25)
B2=B.copy()
from scipy.ndimage import label
L,n=label(B[...,3]==0); k=L[16,16]
if k: z=L==k; d=np.hypot((xx-16)/1.0,(yy-15.5)/1.0); B2[z]=np.c_[np.clip(np.array((26,6,40))*(1.1-d[z][:,None]/14),0,255).astype(int),np.full(z.sum(),255)]
for (y,x,c) in ((14,14,(120,255,60)),(14,15,(200,255,120)),(15,15,(120,255,60)),(14,19,(120,255,60)),(14,18,(200,255,120)),(15,18,(120,255,60))): B2[y,x]=(*c,255)
# the tube
def neon():
    S=8; Y,X=np.mgrid[0:N*S,0:N*S]/S; P=[(7,5),(7,27),(17,27),(25,20),(25,12),(17,5),(7,5)]; d=np.full(X.shape,99.)
    for a,b in zip(P[:-1],P[1:]): v=np.subtract(b,a); t=np.clip(((X-a[0])*v[0]+(Y-a[1])*v[1])/(v@v),0,1); d=np.minimum(d,np.hypot(X-a[0]-v[0]*t,Y-a[1]-v[1]*t))
    d=d.reshape(N,S,N,S).mean((1,3)); o=np.zeros((N,N,4)); o[...,:3]=(16,12,22); o[...,3]=255; y,x=np.mgrid[0:N,0:N]; o[((x+y)%5==0)&((x-y)%7==0),:3]=(26,20,34)
    g=np.exp(-(d/3.6)**1.2)[...,None]; o[...,:3]+=g*np.array((170,40,230))*.7; z=d<2.1; o[z,:3]=(196,60,255); z=d<1.1; o[z,:3]=(246,206,255); o[29:30,4:28,:3]=(150,255,90); o[28,4:28,:3]=o[28,4:28,:3]*.5+np.array((40,110,20)); o[30,4:28,:3]=(40,120,24); o[0]=o[-1]=(8,6,10,255); o[:,0]=o[:,-1]=(8,6,10,255); o[1,1:-1,:3]=(66,58,74); o[1:-1,1,:3]=(54,46,62)
    for a,b in ((0,0),(0,-1),(-1,0),(-1,-1)): o[a,b]=0
    return np.clip(np.round(np.clip(o,0,255)/6)*6,0,255).astype('uint8')
C=neon(); V_=dict(dragon=A,horn=B2,neon=C)
for k,v in V_.items(): v[v[...,3]==0]=0; Image.fromarray(v).save(f'/tmp/mk/icon_{k}.png')
cv=Image.new('RGB',(3*300+20,470),(30,32,38)); 
for i,(k,v) in enumerate(V_.items()):
    a=Image.fromarray(v); b=a.resize((288,288),0); cv.paste(b,(10+i*300,10),b); x=10+i*300
    for n in (64,48,32): b=a.resize((n,n),0 if n%32==0 else Image.BOX); cv.paste(b,(x,330),b); x+=n+20
cv.save('/tmp/mk/a.png')
