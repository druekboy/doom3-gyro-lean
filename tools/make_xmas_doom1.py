# Christmas sprites for classic Doom, in Doom's own palette; sounds are the Doom 3 ones at Doom's 11 kHz, 8 bit.
# usage: make_xmas_doom1.py DOOM.WAD <xmas/base/sound/gleanxmas> <out wadsrc/static> preview.png
import sys, struct, zlib, math, wave, os, numpy as np
from PIL import Image
wad,snd,out,prev=sys.argv[1:5]
b=open(wad,'rb').read(); n,o=struct.unpack('<ii',b[4:12])
for i in range(n):
    p,s=struct.unpack('<ii',b[o+i*16:o+i*16+8])
    if b[o+i*16+8:o+i*16+16].rstrip(b'\0')==b'PLAYPAL': pal=np.frombuffer(b[p:p+768],'uint8').reshape(256,3)
RED=[171,173,176,179,182,185,188,190]; GRN=[112,114,116,118,120,122,124,126]; GLD=[226,160,161,162,163,164,165,166]
BLU=[193,195,197,199,201,203,205,207]; WHT=[4,80,83,87,91,95,99,103]
pick=lambda ramp,t: ramp[int(np.clip(t,0,.999)*len(ramp))]
def blank(w,h): return np.full((h,w),-1,int)
def ornament(ramp,band):
    a=blank(13,16); cx,cy,r=6,9.5,6.2
    for y in range(16):
        for x in range(13):
            dx,dy=(x-cx)/r,(y-cy)/r; d=dx*dx+dy*dy
            if d<=1:
                z=math.sqrt(1-d); l=dx*-.5+dy*-.6+z*.62
                a[y,x]=pick(band if abs(dy-.12*(1-dx*dx))<.17 else ramp,.93-l*.93)
    a[6,3]=a[6,4]=a[7,3]=4
    a[3,5:8]=[160,162,164]; a[2,5:8]=[226,160,163]; a[1,5]=161; a[1,7]=164; a[0,6]=161
    return a
def gift(ramp,rib):
    a=blank(14,14)
    a[5:14,1:13]=0
    for y in range(4,14):
        for x in range(1,13):
            lid=y<7
            if lid or 1<x<12: a[y,x]=pick(ramp,(.08 if lid else .3)+(x/13)*.45+(y-4)/10*.2)
            else: a[y,x]=-1
    a[7,2:12]=ramp[6]
    for y in range(4,14): a[y,6]=rib[1 if y!=7 else 4]; a[y,7]=rib[3 if y!=7 else 5]
    for (x,y,k) in [(3,1,1),(4,1,0),(5,2,1),(3,2,3),(4,3,3),(5,3,2),(6,3,1),(7,3,3),(8,2,2),(9,1,1),(10,1,2),(8,3,3),(9,3,4),(10,2,4),(6,2,5),(7,2,5)]: a[y,x]=rib[k]
    return a
def cane():
    a=blank(11,17)
    for y in range(17):
        for x in range(11):
            best=9
            # stem, then the hook
            if y>=5: best,t,s=abs(x-2.5),y+x*.8,x-2.5
            ang=math.atan2(y-5,x-5.7)
            if y<5: best,t,s=abs(math.hypot(x-5.7,y-5)-3.4),7-(math.pi+ang)*3.4 if ang<0 else -3.7,(3.4-math.hypot(x-5.7,y-5))
            if x>5 and 5<=y<=7 and abs(x-9)<=1.4: best,t,s=abs(x-9),-3.7-(y-4),x-9
            if best<=1.4: a[y,x]=(RED if int(math.floor(t/2.6))%2 else WHT)[1 if s<-.5 else 2 if s<.6 else 4]
    return a
def star():
    a=blank(15,15); c=7
    pts=[(c+math.sin(i*math.pi/5)*(7.6 if i%2==0 else 3.3),c+.6-math.cos(i*math.pi/5)*(7.6 if i%2==0 else 3.3)) for i in range(10)]
    for y in range(15):
        for x in range(15):
            for i in range(10):
                (x1,y1),(x2,y2)=pts[i],pts[(i+1)%10]; d=(x1-c)*(y2-c-.6)-(x2-c)*(y1-c-.6)
                u=((x-c)*(y2-c-.6)-(x2-c)*(y-c-.6))/d; v=((x1-c)*(y-c-.6)-(x-c)*(y1-c-.6))/d
                if u>=-.02 and v>=-.02 and u+v<=1.02: a[y,x]=GLD[(0 if i in(9,) else 1 if i in(7,8) else 2 if i in(0,6) else 3 if i in(1,5) else 4)+(i%2)]; break
    return a
pics=dict(GXOR=ornament(RED,GLD),GXOG=ornament(GLD,RED),GXOE=ornament(GRN,WHT),GXCN=cane(),GXST=star(),GXGR=gift(RED,GLD),GXGG=gift(GRN,RED),GXGB=gift(BLU,WHT))
def png(path,a):
    h,w=a.shape; rgba=np.zeros((h,w,4),'uint8'); m=a>=0; rgba[m,:3]=pal[a[m]]; rgba[m,3]=255
    ch=lambda t,d: struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d))
    raw=b''.join(b'\0'+rgba[y].tobytes() for y in range(h))
    open(path,'wb').write(b'\x89PNG\r\n\x1a\n'+ch(b'IHDR',struct.pack('>IIBBBBB',w,h,8,6,0,0,0))+ch(b'grAb',struct.pack('>ii',w//2,h))+ch(b'IDAT',zlib.compress(raw,9))+ch(b'IEND',b''))
    return Image.fromarray(rgba)
os.makedirs(out+'/sprites/gleanxmas',exist_ok=True); os.makedirs(out+'/sounds/gleanxmas',exist_ok=True)
sheet=Image.new('RGB',(8*160,4*160),(70,62,52))
for i,(k,a) in enumerate(pics.items()):
    for f in range(4):
        im=png(f'{out}/sprites/gleanxmas/{k}{"ABCD"[f]}0.png',np.rot90(a,-f)); im=im.resize((im.width*8,im.height*8),0); sheet.paste(im,(i*160+12,f*160+12),im)
sheet.save(prev)
for f in sorted(os.listdir(snd)):
    w=wave.open(f'{snd}/{f}'); assert w.getsampwidth()==2
    x=np.frombuffer(w.readframes(w.getnframes()),'<i2').reshape(-1,w.getnchannels()).mean(1); r=w.getframerate()
    k=max(1,int(r/11025)); x=np.convolve(x,np.ones(k)/k,'same')
    y=np.interp(np.arange(0,len(x),r/11025),np.arange(len(x)),x); y=y/np.abs(y).max()*120
    v=wave.open(f'{out}/sounds/gleanxmas/{f}','wb'); v.setnchannels(1); v.setsampwidth(1); v.setframerate(11025); v.writeframes(np.clip(y+128,0,255).astype('uint8').tobytes()); v.close()
