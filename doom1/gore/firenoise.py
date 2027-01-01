"""third try: it rises. From every dot you look down: how far is it to what burns, and is the fire that high here, now? All of it can be done by a shader"""
import numpy as np, re
T=open('/home/claude/uz/UZDoom/wadsrc/static/trnslate.glean.txt').read()
RAMP=np.array([[[int(x) for x in m.split(',')] for m in re.findall(r'=\[([\d,]+)\]:',re.search(r'GleanSteel%d = (.*)'%i,T)[1])] for i in range(12)],float)
fr=lambda x:x-np.floor(x)
def h2(i,j,k=0.): return fr(np.sin(i*127.1+j*311.7+k*74.7)*43758.5453)
def vn(x,y,k=0.):
    i,j=np.floor(x),np.floor(y); f,g=x-i,y-j; f=f*f*(3-2*f); g=g*g*(3-2*g)
    return (h2(i,j,k)*(1-f)+h2(i+1,j,k)*f)*(1-g)+(h2(i,j+1,k)*(1-f)+h2(i+1,j+1,k)*f)*g
def below(E,X,Y,wx,smax,st=1.5):          # E(x,y): burns there? how far down it is, along a line that sways
    d=np.full(X.shape,1e3); s=0.
    while s<=smax:
        k=s/smax; hit=E(X+wx*k,Y+s)&(d>999); d[hit]=s; s+=st
    return d
def heat(style,X,Y,d,t,H,wd):
    """how hot, 0 to 1. H: how high it may go, wd: how wide one lick is. Y grows downwards, so +t is up"""
    u=d/H
    if style=='A':          # drawn: few, big, every one a hook with a point
        out=np.full(X.shape,-9.)
        for k,(w,sp,a) in enumerate(((1.5,.16,1.),(1.0,.23,.86),(.62,.31,.6))):
            x=(X+np.sin(Y*.085/wd*9+t*.50+k*2)*wd*.42*np.clip(u,0,1.2)**.9+k*3.1)/(wd*w); i=np.floor(x); f=x-i; q=t*sp+h2(i,k,3.); n=np.floor(q); o=q-n; hi=a*(.50+.5*h2(i,n,k))*np.minimum(1,o*3.2)*(1-.55*o**3)
            p=.5+.22*(h2(i,n,9.)-.5); g=np.where(f<p,f/p,(1-f)/(1-p)); out=np.maximum(out,hi*np.clip(g,0,1)**.72-u)
        n=vn(X/wd*1.2,(Y+t*5.2)/wd*.55,5.); return out*1.15-np.clip(.42-n,0,1)*np.clip(u*1.7-.35,0,1)*1.9
    if style=='B':          # a blaze: torn by its own wind
        wob=(vn(X/wd*.5,(Y+t*4.)/wd*.42,1.)-.5)*wd*1.9*np.clip(u+.15,0,1); x=(X+wob)/wd; n=.62*vn(x*1.05,(Y+t*5.4)/wd*.36,2.)+.38*vn(x*2.2,(Y+t*7.4)/wd*.66,3.); n=np.clip((n-.18)/.64,0,1); return n*1.30-u**.85*1.02-.10
    if style=='C':          # an old machine's torch: small, quick, in hard dots
        X,Y=np.floor(X/2)*2,np.floor(Y/2)*2; t=np.floor(t/2)*2; x=(X+np.sin(Y*.16+t*.7)*wd*.16)/wd; n=.5*vn(x*1.5,(Y+t*6.)/wd*.62,2.)+.5*vn(x*3.1,(Y+t*8.)/wd*1.2,7.); n=np.abs(n-.5)*2; n=1-n; bay=((X/2+Y/2)%2-.5)*.10; return n*1.12-u*1.05-.12+bay*(u>.12)
    if style=='D':          # streamers: long and thin, all of it goes up
        wob=(vn(X/wd*.45,(Y+t*6.5)/wd*.22,4.)-.5)*wd*1.5*np.clip(u,0,1); x=(X+wob)/wd; a=1-np.abs(vn(x*1.7,(Y+t*8.5)/wd*.15,5.)*2-1); b=vn(x*3.,(Y+t*11.)/wd*.24,6.); return a**1.25*(.72+.55*b)*1.28-u*.92-.12
def paint(img,f,hp,period,cut=(0,.045,.17,.42,.66),core=None):
    st=np.full(f.shape,-1)
    for s,c in zip((4,3,2,1,0),cut): st[f>c]=s
    h=np.floor(hp/period).astype(int); hh=np.where(st>=2,h,h+1)%12; m=st>=0; img[m]=RAMP[hh,np.clip(st,0,4)][m]; return img
def flame(img,cx,by,w,H,style,t,wd):          # one by itself
    YY,XX=np.mgrid[:img.shape[0],:img.shape[1]]+.5; X=XX-cx; E=lambda x,y:((x/w)**2+((y-by)/(w*.36))**2<1)
    sway=np.sin(YY*.045+t*.28)*w*.16; d=below(E,X,YY,sway,H*1.5); side=np.clip(np.abs(X+sway*np.clip(d/H,0,1))/w,0,1.3); hh=H*np.clip(1.06-side**1.8*.86,.05,1); f=heat(style,XX,YY,d,t,hh,wd); f=np.where(d<999,f,-1); f=np.where((d==0),np.maximum(f,.30+.45*(1-side)),f)
    return paint(img,f,(by-YY)*.9+np.abs(X)*.25-t*1.6,H/9.)
if __name__=='__main__':
    from PIL import Image
    o=[]
    for t in (40,43,46):
        im=np.full((240,426,3),(24,18,44.))
        for i,s in enumerate('ABCD'): flame(im,53+107*i,205,34,150,s,t+i*50,17 if s!='C' else 14)
        o.append(np.repeat(np.repeat(np.clip(im,0,255).astype(np.uint8),3,0),3,1))
    Image.fromarray(np.vstack(o)).save('/tmp/mk/a.png')
