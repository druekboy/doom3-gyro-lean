import sys; src=open('/tmp/pitch.py').read().split("A=pic(")[0]; exec(src)
Z=lambda k: Image.open(f'/tmp/dz/{k}.png').convert('RGBA')
def tile(k,w,h,s,dim=1.,ox=0,tint=(1,1,1)):
    t=Z(k); t=t.resize((max(1,round(t.width*s)),max(1,round(t.height*s))),Image.BOX); o=Image.new('RGBA',(w,h))
    for y in range(0,h,t.height):
        for x in range(-ox,w,t.width): o.paste(t,(x,y))
    a=np.asarray(o).astype(float); a[...,:3]*=np.array(tint)*dim; return Image.fromarray(np.clip(a,0,255).astype('uint8'))
def mul(im,f): a=np.asarray(im).astype(float); a[...,:3]*=f if np.ndim(f)==0 else np.asarray(f)[...,None] if np.ndim(f)==2 else f; return Image.fromarray(np.clip(a,0,255).astype('uint8'))
def add(im,light): a=np.asarray(im).astype(float); a[...,:3]+=light; return Image.fromarray(np.clip(a,0,255).astype('uint8'))
def heaven(stage):
    s1=Z('SKY1').resize((206,103),Image.BOX); s3=Z('SKY3').resize((206,103),Image.BOX); a=np.asarray(s1).astype(float)[...,:3]*np.array((.62,.55,.75)); b=np.asarray(s3).astype(float)[...,:3]; k=(0,.55,1.,.4)[stage]; c=a*(1-k)+b*k*(1.,1.,1.0,.5)[stage]; o=np.zeros((N,N,4)); o[:103,:,:3]=c[:,20:180]; o[103:,:,:3]=(20,14,24); o[...,3]=255; return Image.fromarray(np.clip(o,0,255).astype('uint8'))
def cab(im,x,w,top,base,flip,glow,dim):
    """a tower of his castle. Look twice"""
    d=ImageDraw.Draw(im); body=tile('MARBLE2',w,base-top,.42,.62*dim,x); im.paste(body,(x,top)); a=np.asarray(im).astype(float)
    # light on one side, shadow on the other
    g=np.linspace(1.25,.45,w) if flip else np.linspace(.45,1.25,w); a[top:base,x:x+w,:3]*=g[None,:,None]; im.paste(Image.fromarray(np.clip(a,0,255).astype('uint8')).crop((x,top,x+w,base)),(x,top)); d=ImageDraw.Draw(im); E=(14,10,16,255)
    d.rectangle((x-2,top-2,x+w+1,top+8),fill=(34,24,40,255)); d.rectangle((x,top,x+w-1,top+6),fill=tuple(int(c*.9*dim) for c in (232,120,30))+(255,)); 
    for i in range(5): d.rectangle((x+3+i*(w-6)//5,top+2,x+3+i*(w-6)//5+2,top+4),fill=(60,16,10,255))      # a sign that shines
    d.rectangle((x+1,top+9,x+w-2,top+12),fill=E); d.rectangle((x+2,top+13,x+w-3,top+13+int(w*.72)),fill=E); q=(x+4,top+15,x+w-5,top+11+int(w*.72)); d.rounded_rectangle(q,2,fill=glow)
    d.rectangle((x-3,q[3]+4,x+w+2,q[3]+7),fill=(70,66,58,255)); d.rectangle((x-3,q[3]+7,x+w+2,q[3]+8),fill=E); 
    for i,c in enumerate(((220,40,30),(230,190,40),(60,130,220))): im.putpixel((x+5+i*4,q[3]+5),c+(255,))
    return q
def beasty(k,s,flip=False,dim=1.):
    t=Z(k); a=np.asarray(t).copy(); h=a.shape[0]; yy_=np.indices(a.shape[:2])[0]; e=(a[...,0]>170)&(a[...,1]<90)&(a[...,2]<80)&(yy_<h*.30)&(a[...,3]>0) if k[:4] in('TROO','POSS') else (a[...,0]>200)&(a[...,1]>140)&(a[...,2]<90)&(yy_<h*.42)&(a[...,3]>0)
    t=t.resize((round(t.width*s),round(t.height*s)),Image.BOX); o=np.asarray(t).astype(float).copy(); o[...,:3]*=dim; m=o[...,3]>120; o[...,3]=m*255
    # his light on them, from above
    up=m.copy(); up[1:]&=~m[:-1]; o[up,:3]=o[up,:3]*.5+np.array((70,150,40))*.6*max(dim,.5); em=np.asarray(Image.fromarray((e*255).astype('uint8')).resize(t.size,Image.BOX))>70; o[em&m,:3]=(150,255,60); im=Image.fromarray(np.clip(o,0,255).astype('uint8')); return im.transpose(Image.FLIP_LEFT_RIGHT) if flip else im
def stand(im,k,s,x,y,flip=False,dim=1.): b=beasty(k,s,flip,dim); im.alpha_composite(b,(int(x-b.width/2),int(y-b.height))) if 0<=int(x-b.width/2) and int(y-b.height)>=0 and int(x-b.width/2)+b.width<=N else im.paste(b,(int(x-b.width/2),int(y-b.height)),b)
def castle(stage):
    im=heaven(stage); dim=(.9,1.,1.1,.5)[stage]; gl=((150,26,20,255),(214,40,26,255),(255,90,40,255),(90,10,10,255))[stage]
    if stage in(1,2):
        for x,y,s,k in ((22,26,.24,'HEADA1'),(140,20,.22,'HEADA1'))+(((40,16,.2,'SKULA1'),(122,38,.24,'SKULA1'),(8,52,.3,'HEADC1'),(152,50,.3,'HEADC1')) if stage==2 else ()): stand(im,k,s,x,y+14,x>80,.85)
    im.paste(tile('MARBLE2',N,60,.42,.42*dim),(0,96))
    for x in range(-2,N,11): im.paste(tile('MARBLE2',7,6,.42,.5*dim,x+20),(x,91))
    for x,f in ((8,False),(127,True)): cab(im,x,25,46,150,f,gl,dim)
    # the gatehouse he stands on
    im.paste(tile('MARBLE1',62,60,.42,.75*dim),(49,104)); d=ImageDraw.Draw(im); d.rectangle((46,102,113,107),fill=tuple(int(c*dim) for c in (92,96,78))+(255,)); d.rectangle((46,107,113,108),fill=(16,14,16,255))
    f=Z('MARBFAC3').resize((22,22),Image.BOX); 
    for x in(50,88): im.paste(mul(f,.8*dim),(x,112))
    g=Z('BIGDOOR7').resize((30,30),Image.BOX); im.paste(mul(g,.6*dim),(65,118)); a=np.asarray(im).astype(float); return im
def ground(im,stage):
    n=fb(5,2,9); a=np.asarray(im).copy(); t=146+1.5*fb(14,1,5)[0]; m=yy>t[None]; g=np.stack([34+11*n,27+9*n,30+10*n],-1)*np.clip(.6+(yy-146)/20,.4,1.3)[...,None]; a[...,:3]=np.where(m[...,None],np.clip(g,4,120),a[...,:3]).astype('uint8'); return Image.fromarray(a)
def scene(stage):
    im=castle(stage); 
    if stage<3:
        X_=layer(('/tmp/mk/tx.png','/tmp/mk/m1.png','/tmp/mk/m2.png')[stage],N,44,.8,(.92,1.02,1.08)[stage]); q=np.asarray(X_).copy(); g=(q[...,1]>q[...,0]*1.3)&(q[...,1]>q[...,2]*1.3)&(q[...,1]>(118,150,150)[stage])&(yy>36)&(yy<66)&(np.abs(xx-79.5)<14); q[g,:3]=((120,255,40),(150,255,60),(200,255,110))[stage]; X_=Image.fromarray(q)
        # breath of green behind him
        im=add(im,(np.exp(-((xx-80)/46)**2-((yy-58)/40)**2)*(14,26,40)[stage])[...,None]*np.array((.5,1.,.35))); im.alpha_composite(shift(X_,0,(4,-5,-11)[stage]))
        im=ground(im,stage)
        row={0:[('TROOA1',.36,12,150),('POSSA1',.36,30,151),('SARGA1',.36,48,150),('SARGA1',.36,113,150),('POSSA1',.36,131,151),('TROOA1',.36,149,150)],
             1:[('POSSA1',.36,40,148),('POSSA1',.36,121,148),('TROOB1',.44,10,154),('SARGA1',.46,30,157),('BOSSA1',.46,133,156),('TROOB1',.44,152,154)],
             2:[('POSSE1',.38,40,146),('POSSE1',.38,122,146),('BOSSE1',.50,24,151),('SARGE1',.50,139,151),('TROOG1',.58,10,162),('SARGE1',.60,34,166),('BOSSE1',.60,130,166),('TROOG1',.58,151,162)]}[stage]
        for k,s,x,y in row: stand(im,k,s,x,y,x<80 and k[:4]=='BOSS',(.62,.85,1.)[stage]); 
        for x in(46,113): stand(im,'TGRNA0',.36,x,150,False,1.); im=add(im,(np.exp(-((xx-x)/9)**2-((yy-116)/9)**2)*60)[...,None]*np.array((.3,1.,.2)))
        half=9+yy*.17; q=np.clip(1-np.abs(xx-80)/half,0,1)**.8*(yy>70); im=add(im,(q*(.05+.13*yy/N))[...,None]*np.array((255,214,140)))
        im.alpha_composite(shift(layer('/tmp/mk/td.png',132,48,.75,(.86,.92,1.02)[stage]),14,31))
    else:
        r=np.hypot(xx-80,(yy-158)*.9); an=np.arctan2(yy-158,xx-80); im=mul(im,.55); im=add(im,(np.exp(-r/46)*(1+.45*np.sign(np.sin(an*18))))[...,None]*np.array((255,186,70))*.95)
        X_=layer('/tmp/mk/m3.png',N,48,.9,1.02); q=np.asarray(X_).copy().astype(float); m=q[...,3]>0; gold=np.clip((yy-70)/90,0,1)**1.4; q[m,:3]+=(gold[...,None]*np.array((190,120,30)))[m]*.55; im.alpha_composite(Image.fromarray(np.clip(q,0,255).astype('uint8')))
        # it gives way where he pushes
        d=ImageDraw.Draw(im); rg=np.random.default_rng(3)
        for x,y in ((8,83),(20,58),(35,61),(125,61),(140,58),(152,83)):
            for _ in range(3):
                px,py,a_=x,y,rg.uniform(0,6.28)
                for _ in range(rg.integers(1,3)): nx,ny=px+math.cos(a_)*rg.uniform(3,7),py+math.sin(a_)*rg.uniform(3,7); d.line((px,py,nx,ny),fill=(168,176,205,255)); px,py=nx,ny; a_+=rg.uniform(-.7,.7)
        for _ in range(70): x,y=rg.integers(0,N),int(N-1-abs(rg.normal(0,34))); 
        for _ in range(60): x,y=int(rg.integers(2,N-3)),int(np.clip(N-2-abs(rg.normal(0,36)),0,N-3)); d.rectangle((x,y,x+rg.integers(0,2),y+1),fill=(255,240,170,255))
    a=np.asarray(im).astype(float); a[...,:3]*=np.clip(1.18-.42*np.hypot((xx-80)/80,(yy-80)/80),.4,1)[...,None]; im=Image.fromarray(np.clip(a,0,255).astype('uint8')).copy()
    if stage<3:
        t=(('INSERT','3','COINS'),('INSERT','2','COINS'),('INSERT','1','COIN'))[stage]; LOOK2={'3':0x72CF,'2':0x73E7,'1':0x2C97}; LOOK.update({k:v for k,v in LOOK2.items()}); y=142; word(im,t[0],47,y+3,2,(255,196,60)); digit(im,t[1],80,y,3); word(im,t[2],110,y+3,2,(255,196,60))
    return im
import math
def digit(im,ch,cx,y,s):
    b={'3':0x72CF,'2':0x73E7,'1':0x2C97}[ch]; x=round(cx-1.5*s); px=im.load()
    for dark in(1,0):
        for k in range(15):
            if b>>(14-k)&1:
                for a in range(s):
                    for c in range(s):
                        X=x+k%3*s+a; Y=y+k//3*s+c
                        if dark:
                            for dx,dy in((1,0),(0,1),(-1,0),(0,-1),(1,1)): px[X+dx,Y+dy]=(18,6,30,255)
                        else: px[X,Y]=(255,246,214,255)
S=4; P=N*S; TOP=190; W=Image.new('RGB',(4*P+50,P+150+TOP),(14,12,16)); d=ImageDraw.Draw(W); f=lambda z:ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',z); m=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf',26)
for i,(t,l) in enumerate((('No coin yet','You don’t have any coins, do you?'),('First coin','Ha.'),('Second coin','STOP. That is MY slot.'),('Third coin','No.'))):
    W.paste(scene(i).convert('RGB').resize((P,P),0),(10+i*(P+10),56+TOP)); d.text((14+i*(P+10),14+TOP),t,(235,228,210),f(26)); d.text((14+i*(P+10),P+72+TOP),l,(110,255,140),m)

# the sign on top of it
sw,sh=330,40; a=np.zeros((sh,sw,3)); Y,X=np.indices((sh,sw)); n=np.random.default_rng(4).normal(size=(sh,sw)); n=gaussian_filter(n,(1.2,3)); n/=n.std(); v=np.exp(-((X-sw/2)/120)**2-((Y-20)/16)**2); a[...]=np.stack([22+70*v+6*n,8+18*v+4*n,38+90*v+8*n],-1); a+=(np.exp(-((X-sw/2)/90)**2-((Y-36)/10)**2)*70)[...,None]*np.array((.3,1.,.2)); a=np.floor(np.clip(a,0,255)/14)*14; sg=Image.fromarray(a.astype('uint8')).convert('RGBA'); g=Image.new('L',(sw,sh)); ImageDraw.Draw(g).text((sw//2,19),'D R A C E A',255,ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf',30),anchor='mm'); g=np.asarray(g)>120
o=np.zeros_like(g); 
for dx in(-2,-1,0,1,2):
    for dy in(-2,-1,0,1,2): o|=np.roll(np.roll(g,dx,1),dy,0)
q=np.asarray(sg).copy(); q[o]=(8,4,14,255); up=g&~np.roll(g,1,0); dn=g&~np.roll(g,-1,0); ramp_=np.array([(214,255,150),(150,236,70),(96,190,40),(58,140,30),(36,96,30)]); q[g,:3]=ramp_[np.clip((Y[g]-8)//5,0,4)]; q[up]=(240,255,210,255); q[dn]=(20,60,18,255); q[:2]=q[-2:]=(196,150,60,255); q[:,:2]=q[:,-2:]=(196,150,60,255)
W.paste(Image.fromarray(q).convert('RGB').resize((sw*4,sh*4),0),((W.width-sw*4)//2,14)); W.save('/mnt/user-data/outputs/The game in the machine.png')
