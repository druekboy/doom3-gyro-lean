src=open('/tmp/moods_pic.py').read().split("S=4; P=N*S;")[0]; exec(src)
def rook(im,x,w,top,base,flip,dim):
    a=tile('MARBLE2',w,base-top,.30,dim,x); q=np.asarray(a).astype(float); g=np.linspace(1.3,.35,w) if flip else np.linspace(.35,1.3,w); q[...,:3]*=g[None,:,None]; im.paste(Image.fromarray(np.clip(q,0,255).astype('uint8')),(x,top)); h=w+6; a=tile('MARBLE2',h,9,.30,dim*1.12,x+7); q=np.asarray(a).astype(float); g=np.linspace(1.3,.4,h) if flip else np.linspace(.4,1.3,h); q[...,:3]*=g[None,:,None]; hd=Image.fromarray(np.clip(q,0,255).astype('uint8')); im.paste(hd,(x-3,top-8)); d=ImageDraw.Draw(im); d.line((x-3,top+1,x+w+2,top+1),fill=(10,9,12,255))
    for i in range(4): m=hd.crop((0,0,4,5)); im.paste(m,(x-3+i*((h-4)//3),top-13))
    d.rectangle((x+w//2-1,top+8,x+w//2,top+13),fill=(8,6,10,255))
def back(k):
    im=heaven(0); a=np.asarray(im).astype(float); a[...,:3]*=.92; im=Image.fromarray(np.clip(a,0,255).astype('uint8')); d=.55
    im.paste(tile('MARBLE2',N,34,.30,.34),(0,86)); 
    for x in range(-2,N,8): im.paste(tile('MARBLE2',5,4,.30,.34,x+9),(x,82))
    rook(im,46,14,46,122,False,d); rook(im,100,14,46,122,True,d); im.paste(tile('MARBLE1',32,42,.30,.45),(64,80)); 
    for x in range(64,96,8): im.paste(tile('MARBLE1',5,4,.30,.45,x),(x,76))
    g=Z('BIGDOOR7').resize((18,20),Image.BOX); im.paste(mul(g,.42),(71,100)); dd=ImageDraw.Draw(im); dd.rectangle((70,99,89,100),fill=(12,11,14,255))
    im=ground_(im)
    for q,s,x,y in (('TROOA1',.24,57,122),('POSSA1',.24,66,121),('POSSA1',.24,94,121),('TROOA1',.24,103,122),('TROOA1',.16,53,33),('POSSA1',.16,107,33)): stand(im,q,s,x,y,False,.42)
    return im
def ground_(im):
    n=fb(5,2,9); a=np.asarray(im).copy(); t=119+1.2*fb(14,1,5)[0]; m=yy>t[None]; g=np.stack([36+11*n,30+9*n,33+10*n],-1)*np.clip(.45+(yy-119)/38,.35,1.15)[...,None]; a[...,:3]=np.where(m[...,None],np.clip(g,4,120),a[...,:3]).astype('uint8'); return Image.fromarray(a).copy()
def tri(k):
    if k==4:            # what is left
        im=back(0); im=mul(im,.55); im=add(im,(np.exp(-((xx-80)/60)**2-((yy-70)/60)**2)*36)[...,None]*np.array((1.,.18,.10))); G=layer('/tmp/mk/lv.png',N,48,.85,.98); q_=np.asarray(G).copy(); g=(q_[...,1]>q_[...,0]*1.25)&(q_[...,1]>q_[...,2]*1.5)&(yy>54)&(yy<64)&(np.abs(xx-79.5)<16)&(np.abs(xx-79.5)>7)&(q_[...,1]>120); q_[g,:3]=(170,255,60); im.alpha_composite(shift(Image.fromarray(q_),0,2)); im=add(im,((np.exp(-((xx-69)/4)**2-((yy-59)/3)**2)+np.exp(-((xx-91)/4)**2-((yy-59)/3)**2))*70)[...,None]*np.array((.4,1.,.1)))
        a=np.asarray(im).astype(float); a[...,:3]*=np.clip(1.2-.5*np.hypot((xx-80)/80,(yy-74)/80),.3,1)[...,None]; return Image.fromarray(np.clip(a,0,255).astype('uint8'))
    im=back(k); half=8+yy*.15; q=np.clip(1-np.abs(xx-80)/half,0,1)**.8; im=add(im,(q*(.05+.16*yy/N))[...,None]*np.array((255,214,140))+(np.exp(-((xx-80)/26)**2-((yy-150)/7)**2)*.55)[...,None]*np.array((210,170,105)))
    X_=layer('/tmp/mk/fx.png',N,42,.85,.78); q_=np.asarray(X_).copy(); g=(q_[...,1]>q_[...,0]*1.2)&(q_[...,1]>q_[...,2]*1.3)&(q_[...,1]>120)&(xx>52)&(xx<66)&(yy<82); q_[g,:3]=(170,255,60); im.alpha_composite(shift(Image.fromarray(q_),-9,-10))
    def glow(G,o,w=1):
        m=np.asarray(G)[...,3]>0; r_=m.copy()
        for _ in range(w): r_=grow_(r_)
        z=np.zeros((N,N,4),'uint8'); z[r_&~m]=(255,196,70,255); im.alpha_composite(shift(Image.fromarray(z),*o))
    if k==0: im.alpha_composite(shift(layer('/tmp/mk/fd0.png',N,48,.7,1.),9,-10))
    if k==1: im=add(im,(np.exp(-((xx-132)/44)**2-((yy-62)/52)**2)*30)[...,None]*np.array((1.,.72,.25))); im.alpha_composite(shift(layer('/tmp/mk/lc1.png',N,48,.75,1.06),9,-10))
    if k<2: im.alpha_composite(layer('/tmp/mk/hlow.png',56,30,.7,1.1),(80-26,160-55))
    if k==2: im=add(im,(np.exp(-((xx-116)/50)**2-((yy-96)/50)**2)*62)[...,None]*np.array((1.,.72,.25))); G=layer('/tmp/mk/lc2.png',N,56,.75,1.1); im.alpha_composite(shift(G,0,-11))
    if k==3:
        an=np.arctan2(yy-120,xx-80); r=np.hypot(xx-80,yy-120); im=mul(im,.8); im=add(im,((np.exp(-r/52)*(1+.35*np.sign(np.sin(an*14)))*.62+np.exp(-((xx-80)/20)**2)*np.clip((150-yy)/150,0,1)*.42)*255)[...,None]*np.array((1.,.74,.30))); G=layer('/tmp/mk/lc3.png',N,56,.75,1.15); im=im.copy(); glow(G,(0,-12)); im.alpha_composite(shift(G,0,-12)); a=np.asarray(im).copy(); rg=np.random.default_rng(6)
        # from his feet up they turn into light
        z=np.clip((yy-112)/40,0,1)**1.2; p_=(rg.random((N,N))<z*.8)&(np.asarray(shift(G,0,-12))[...,3]>0); c0=np.asarray(back(0)).copy(); a[p_,:3]=np.where(rg.random((N,N))[...,None]<.55,np.array((255,206,96)),np.array((255,248,220)))[p_]
        for _ in range(150):
            x=int(80+rg.normal(0,20)); y=int(rg.uniform(4,156)); h_=int(rg.integers(1,5)); 
            if 0<=x<N-1: a[max(0,y-h_):y+1,x,:3]=(255,226,140) if rg.random()<.7 else (255,252,232)
        im=Image.fromarray(a).copy()
    a=np.asarray(im).astype(float); a[...,:3]*=np.clip(1.2-.42*np.hypot((xx-80)/80,(yy-80)/80),.4,1)[...,None]; im=Image.fromarray(np.clip(a,0,255).astype('uint8')).copy()
    if k<3: t=(('3','COINS'),('2','COINS'),('1','COIN'))[k]; cx=80 if k<2 else 66; y=66 if k<2 else 48; word(im,'INSERT',cx,y,2,(255,196,60)); digit(im,t[0],cx,y+12,4); word(im,t[1],cx,y+34,2,(255,196,60))
    return im
def grow_(m): o=m.copy(); o[1:]|=m[:-1]; o[:-1]|=m[1:]; o[:,1:]|=m[:,:-1]; o[:,:-1]|=m[:,1:]; return o
S=4; P=N*S; TOP=196; Wd=5*P+152; W=Image.new('RGB',(Wd,P+130+TOP),(14,12,16)); d=ImageDraw.Draw(W); f=lambda z:ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',z)
# the sign
sw,sh=330,40; Y,X=np.indices((sh,sw)); n=np.random.default_rng(4).normal(size=(sh,sw)); n=gaussian_filter(n,(1.2,3)); n/=n.std(); v=np.exp(-((X-sw/2)/110)**2-((Y-20)/16)**2); a=np.stack([44+120*v+7*n,10+34*v+4*n,16+10*v+4*n],-1); a=np.floor(np.clip(a,0,255)/14)*14; sg=Image.fromarray(a.astype('uint8')).convert('RGBA'); g=Image.new('L',(sw,sh)); ImageDraw.Draw(g).text((sw//2,20),"DRACO'S REVENGE",255,ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSerif-BoldItalic.ttf',26),anchor='mm'); g=np.asarray(g)>120; o=np.zeros_like(g)
for dx in(-2,-1,0,1,2):
    for dy in(-2,-1,0,1,2): o|=np.roll(np.roll(g,dx,1),dy,0)
q=np.asarray(sg).copy(); q[o]=(20,4,8,255); up=g&~np.roll(g,1,0); dn=g&~np.roll(g,-1,0); R_=np.array([(255,250,226),(255,226,120),(255,186,48),(226,128,24),(160,74,20)]); q[g,:3]=R_[np.clip((Y[g]-8)//5,0,4)]; q[up]=(255,255,255,255); q[dn]=(110,40,14,255); q[:2]=q[-2:]=(196,150,60,255); q[:,:2]=q[:,-2:]=(196,150,60,255)
W.paste(Image.fromarray(q).convert('RGB').resize((sw*4,sh*4),0),((Wd-sw*4)//2,14))
for i,(t,rot) in enumerate((('',0),('',1.6),('',-3.2),('',0),('',0))):
    im=Image.new('RGB',(P+16,P+16),(46,42,52)); im.paste(tri(i).convert('RGB').resize((P,P),0),(8,8)); r=im.rotate(rot,resample=Image.BICUBIC,expand=True,fillcolor=(14,12,16)); cx=14+i*(P+28)+P//2; cy=TOP+66+P//2; W.paste(r,(cx-r.width//2,cy-r.height//2)); 
for i,t in enumerate(('No coin yet','First coin: she looks at you','Second coin: she goes to him','Third coin: she takes him away','When you come back')): d.text((18+i*(P+28),TOP+4),t,(235,228,210),f(26))
W.save("/mnt/user-data/outputs/Draco's Revenge.png".replace("'",""))
