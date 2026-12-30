import sys; sys.argv=['x']; exec(open('/tmp/compose.py').read().split("a=pic(")[0])
from PIL import ImageDraw, ImageFont, ImageEnhance
LOOK=dict(C=0x7927,E=0x79A7,I=0x7497,N=0x6B6D,O=0x7B6F,T=0x7492,S=0x388E,R=0x6BAD)
def word(im,t,cx,y,s,col):
    x=round(cx-(len(t)*4-1)*s/2); px=im.load()
    for dark in (1,0):
        for i,ch in enumerate(t):
            b={'3':0x72CF}.get(ch,LOOK.get(ch,0))
            for k in range(15):
                if b>>(14-k)&1:
                    for a in range(s):
                        for c in range(s):
                            X=x+i*4*s+k%3*s+a; Y=y+k//3*s+c
                            if dark: 
                                for dx,dy in ((1,0),(0,1),(-1,0),(0,-1),(1,1)): px[X+dx,Y+dy]=(18,6,30,255)
                            else: px[X,Y]=(*(np.array(col)+(np.array((255,255,255))-col)*(.35 if k//3<2 else 0)).astype(int),255)
def shift(im,dx,dy): z=Image.new('RGBA',(N,N)); z.paste(im,(dx,dy)); return z
def tower(kid=True,text=True,beam=1.):
    im=Image.fromarray(sky(beam).astype('uint8')).convert('RGBA'); a=np.asarray(im).copy(); n=fb(4,3,31); top=109+3.2*fb(5,1,7)[0]+np.maximum(np.abs(xx[0]-80)-34,0)*1.15; rock=yy>top[None]; v=np.clip(30+10*n+26*np.exp(-(yy-top[None])/3.),8,90)*np.clip(1.25-(yy-top[None])/46,.25,1.2); fade=np.clip((yy-128)/14,0,1); L_=np.floor(v/7)*7; c_=np.stack([L_*.95,L_*.8,L_*1.12],-1); a[...,:3]=np.where((rock&(BAY[yy.astype(int)%4,xx.astype(int)%4]>=fade))[...,None],c_,a[...,:3]).astype('uint8'); im=Image.fromarray(a); X_=layer('/tmp/mk/tx.png',N,40,.8,.92 if kid else .72); q=np.asarray(X_).copy(); g=(q[...,1]>q[...,0]*1.35)&(q[...,1]>q[...,2]*1.35)&(yy>=41)&(yy<=44)&(np.abs(xx-79.5)<9)&(np.abs(xx-79.5)>4)&(q[...,1]>70); q[g,:3]=(120,255,40) if kid else (170,255,70); X_=Image.fromarray(q); im.alpha_composite(shift(X_,0,-2))
    if beam:
        a=np.asarray(im).astype(float); half=9+yy*.17; q=np.clip(1-np.abs(xx-80)/half,0,1)**.8; lv=np.floor((q*(.03+.14*yy/N)*beam+np.tile(BAY,(40,40))*.04)*22)/22; a[...,:3]+=lv[...,None]*np.array((255,214,140)); im=Image.fromarray(np.clip(a,0,255).astype('uint8'))
    if kid: im.alpha_composite(shift(layer('/tmp/mk/td.png',N,48,.7,.86),0,24))
    if text: word(im,'INSERT',45,67,2,(255,196,60)); word(im,'3',80,62,4,(255,246,214)); word(im,'COINS',112,67,2,(255,196,60))
    return im
A=pic('/tmp/mk/sx.png','/tmp/mk/sd.png'); h=layer('/tmp/mk/hup.png',58,30,.7,1.15); A.alpha_composite(h,(80-27,160-46))
B_=tower(); C_=tower(False,False,0.)
W=Image.new('RGB',(3*660+20,720),(16,14,18)); d=ImageDraw.Draw(W); F_=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',24)
for i,(im,t) in enumerate(((A,'1  You walk in'),(B_,'2  He lowers his sword'),(C_,'3  When you come back'))): W.paste(im.convert('RGB').resize((640,640),0),(10+i*670,60)); d.text((14+i*670,18),t,(235,228,210),F_)
W.save('/mnt/user-data/outputs/Where everyone stands.png')
