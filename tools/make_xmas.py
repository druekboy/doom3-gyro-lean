# Christmas art and sounds for glean_xmas. Snow shapes come from the game's own splat pictures.
# usage: make_xmas.py <dir with dsplat*.png hurt02.png smokepuff.png> <out base dir> preview.png
import sys, math, wave, numpy as np, cairocffi as C, cv2
from PIL import Image, ImageFilter
src,out,prev=sys.argv[1:4]; T=out+'/textures/gleanxmas/'; pics={}
def save(n,rgb,a):           # colour carried past the edge so nothing fringes dark
    a=np.clip(a,0,255).astype('uint8')
    al=(a.astype(float)/255)[...,None]
    num=np.asarray(rgb,float)*al; den=al.copy()
    bl=lambda x:cv2.blur(x,(13,13)).reshape(x.shape)
    fill=bl(num)/np.maximum(bl(den),1e-3); c=np.where(al>.02,rgb,fill)
    im=Image.fromarray(np.dstack([np.clip(c,0,255),a]).astype('uint8'),'RGBA'); im.save(T+n+'.tga'); pics[n]=im
# --- snow
for n in ('dsplat2','dsplat5','dsplat7','dsplat11'):
    v=np.asarray(Image.open(f'{src}/{n}.png').convert('RGB')).astype(float).max(-1); v=np.clip(v*1.15,0,255)
    save('snow_'+n[6:],np.ones(v.shape+(3,))*[235,243,255],v)
v=255-np.asarray(Image.open(f'{src}/hurt02.png').convert('L')).astype(float); v=np.asarray(Image.fromarray(np.clip(v*1.3,0,255).astype('uint8')).filter(ImageFilter.GaussianBlur(1)))
save('frost',np.ones(v.shape+(3,))*[215,235,255],v)
v=np.asarray(Image.open(f'{src}/smokepuff.png').convert('L').resize((128,128),Image.BICUBIC)).astype(float); save('puff',np.ones(v.shape+(3,))*[240,246,255],np.clip(v*1.05,0,255))
# world marks: clean edges, plus a grey copy that brightens what's under it (so snow is lit like the wall it's on)
for n in ('snow_2','snow_5','snow_7','snow_11','frost'):
    a=np.array(pics[n]); a[:3]=0; a[-3:]=0; a[:,:3]=0; a[:,-3:]=0; a[...,:3]=np.array([235,243,255]) if n!='frost' else np.array([215,235,255]); m=a[...,3].copy(); m[m<10]=0; a[...,3]=m
    Image.fromarray(a,'RGBA').save(T+n+'.tga'); Image.fromarray(np.dstack([m,m,m,np.full_like(m,255)]),'RGBA').save(T+n+'_m.tga')
# --- drawings
S=512
def canvas():
    s=C.ImageSurface(C.FORMAT_ARGB32,S,S); c=C.Context(s); c.scale(S/100,S/100); return s,c
def done(n,s):
    a=np.frombuffer(bytes(s.get_data()),'uint8').reshape(S,S,4).astype(float)[...,[2,1,0,3]]
    im=np.stack([np.asarray(Image.fromarray(a[...,i].astype('float32')).resize((128,128),Image.BOX)) for i in range(4)],-1)
    al=im[...,3:]; save(n,np.where(al>0,im[...,:3]*255/np.maximum(al,1),0),im[...,3])
def rad(c,x,y,r,stops,fx=None,fy=None):
    g=C.RadialGradient(fx or x,fy or y,0,x,y,r)
    for o,k in stops: g.add_color_stop_rgba(o,*k)
    c.set_source(g)
def ornament(n,col,dark,band):
    s,c=canvas()
    c.set_line_width(3); c.set_source_rgb(.85,.7,.25); c.arc(50,10,5,0,7); c.stroke(); c.rectangle(41,14,18,10); c.set_source_rgb(.95,.8,.35); c.fill()
    c.arc(50,58,37,0,7); rad(c,50,58,40,[(0,(*[min(1,k+.45) for k in col],1)),(.35,(*col,1)),(1,(*dark,1))],36,42); c.fill_preserve(); c.clip()
    c.set_source_rgba(*band,.95); c.set_line_width(4)
    for y in (48,70): c.move_to(5,y); c.curve_to(30,y+9,70,y+9,95,y); c.stroke()
    c.move_to(8,64)
    for i in range(9): c.line_to(8+i*10.5,(57 if i%2 else 68)+4*math.sin(i/8*math.pi))
    c.stroke(); c.reset_clip()
    c.save(); c.translate(37,42); c.rotate(-.7); c.scale(9,5); c.arc(0,0,1,0,7); c.restore(); c.set_source_rgba(1,1,1,.8); c.fill(); done(n,s)
ornament('orn_red',(.85,.06,.08),(.3,0,.02),(1,.85,.4)); ornament('orn_gold',(.95,.7,.15),(.45,.25,.02),(.8,.08,.1)); ornament('orn_green',(.08,.6,.2),(0,.2,.06),(1,1,1))
# candy cane
s,c=canvas()
def cane(): c.new_path(); c.move_to(38,92); c.line_to(38,34); c.arc(54,34,16,math.pi,2*math.pi); c.line_to(70,46)
c.set_line_cap(C.LINE_CAP_ROUND); cane(); c.set_line_width(17); c.set_source_rgb(.45,.05,.07); c.stroke(); cane(); c.set_line_width(14); c.set_source_rgb(.97,.96,.94); c.stroke()
c.push_group(); cane(); c.set_line_width(14); c.set_source_rgb(.88,.07,.1); c.stroke(); red=c.pop_group()
c.set_line_width(7.5)
c.push_group(); c.set_source_rgb(1,1,1); c.set_line_cap(C.LINE_CAP_BUTT)
for i in range(-2,12): c.move_to(5,18+i*16); c.line_to(95,-20+i*16+0); c.stroke()
mask=c.pop_group(); c.set_source(red); c.mask(mask); done('cane',s)
# star
s,c=canvas(); P=[(50+(46 if i%2==0 else 19)*math.sin(i*math.pi/5),53-(46 if i%2==0 else 19)*math.cos(i*math.pi/5)) for i in range(10)]
for i in range(10):
    c.move_to(50,53); c.line_to(*P[i]); c.line_to(*P[(i+1)%10]); c.close_path(); k=(1,.86,.3) if i%2 else (.88,.62,.1); c.set_source_rgb(*k); c.fill_preserve(); c.set_line_width(.8); c.stroke()
done('star',s)
# presents
def present(n,col,dark,rib):
    s,c=canvas(); c.rectangle(14,40,72,52); g=C.LinearGradient(14,40,86,92); g.add_color_stop_rgb(0,*col); g.add_color_stop_rgb(1,*dark); c.set_source(g); c.fill()
    c.rectangle(10,30,80,16); g=C.LinearGradient(10,30,90,46); g.add_color_stop_rgb(0,*[min(1,k+.15) for k in col]); g.add_color_stop_rgb(1,*col); c.set_source(g); c.fill()
    c.set_source_rgba(0,0,0,.28); c.rectangle(14,46,72,3); c.fill()
    c.set_source_rgb(*rib); c.rectangle(43,30,14,62); c.fill(); c.set_source_rgba(1,1,1,.35); c.rectangle(45,30,3,62); c.fill()
    for d in (-1,1):
        c.move_to(50,30); c.curve_to(50+d*8,4,50+d*38,2,50+d*34,20); c.curve_to(50+d*32,30,50+d*14,31,50,30); c.set_source_rgb(*rib); c.fill()
        c.move_to(50+d*7,26); c.curve_to(50+d*12,12,50+d*28,10,50+d*27,19); c.curve_to(50+d*25,25,50+d*14,27,50+d*7,26); c.set_source_rgb(*[k*.6 for k in rib]); c.fill()
    c.arc(50,28,6,0,7); c.set_source_rgb(*[min(1,k+.1) for k in rib]); c.fill(); done(n,s)
present('gift_red',(.8,.08,.1),(.45,.02,.05),(1,.85,.35)); present('gift_blue',(.12,.4,.75),(.03,.15,.38),(.95,.95,1)); present('gift_green',(.1,.55,.2),(.02,.25,.08),(.9,.1,.12))
# snowflake
s,c=canvas(); c.set_source_rgb(.92,.97,1); c.set_line_cap(C.LINE_CAP_ROUND); c.translate(50,50)
for i in range(6):
    c.save(); c.rotate(i*math.pi/3); c.set_line_width(5); c.move_to(0,0); c.line_to(0,-45); c.stroke(); c.set_line_width(4)
    for y,l in ((-18,11),(-31,12)):
        for d in(-1,1): c.move_to(0,y); c.line_to(d*l,y-l*.8); c.stroke()
    c.restore()
done('flake',s)
# --- sounds (44.1k mono): sleigh bells, and the first bars of Jingle Bells (1857) on little bells
R=44100; rng=np.random.default_rng(5)
def write(n,x):
    x=x/np.abs(x).max()*.8
    with wave.open(f'{out}/sound/gleanxmas/{n}.wav','wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x*32767).astype('<i2').tobytes())
def sleigh(hits,L):
    x=np.zeros(int(L*R))
    for t0,g in hits:
        for _ in range(16):
            st=int((t0+rng.uniform(0,.025))*R); f=rng.uniform(4200,9000); n=min(int(.22*R),len(x)-st); t=np.arange(n)/R
            x[st:st+n]+=g*rng.uniform(.4,1)*(np.sin(2*np.pi*f*t)+.5*np.sin(2*np.pi*f*1.51*t))*np.exp(-t/rng.uniform(.03,.07))
    return x
write('sleigh1',sleigh([(0,1),(.17,.6),(.34,.9)],.65)); write('sleigh2',sleigh([(0,1),(.12,.7),(.24,.8),(.36,.5)],.65)); write('sleigh3',sleigh([(0,.9),(.2,1)],.5))
def bells(notes,L):
    x=np.zeros(int(L*R))
    for t0,m in notes:
        f=440*2**((m-69)/12); st=int(t0*R); n=min(int(.9*R),len(x)-st); t=np.arange(n)/R
        x[st:st+n]+=sum(a*np.sin(2*np.pi*f*k*t)*np.exp(-t/d) for k,a,d in ((1,1,.35),(2.76,.45,.16),(5.4,.22,.07)))
    return x
E,G,CC,D,F=88,91,84,86,89; q=.14
a=[(0,E),(q,E),(2*q,E),(4*q,E),(5*q,E),(6*q,E),(8*q,E),(9*q,G),(10*q,CC),(11.5*q,D),(12*q,E)]
def withs(n,L): x=bells(n,L); s=sleigh([(i*2*q,.5) for i in range(int((L-.4)/(2*q)))],L); return x/np.abs(x).max()+.3*s/np.abs(s).max()
write('jingle1',withs(a,2.6)); write('jingle2',withs([(t-8*q,m) for t,m in a if t>=8*q],1.5))
f=[(0,F),(q,F),(2*q,F),(3.5*q,F),(4*q,F),(5*q,E),(6*q,E),(8*q,D),(9*q,D),(10*q,E),(11*q,D),(13*q,G)]
write('jingle3',withs(f,2.7))
W=Image.new('RGB',(1290,390),(70,62,56))
for i,(n,im) in enumerate(pics.items()): W.paste(im,(i%8*160+16,i//8*190+20) if i<16 else (0,0),im)
W.save(prev)
