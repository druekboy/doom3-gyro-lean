"""giftpack.py renderdir static-dir palette.npy: the sixteen of them, one size, turning round one axis -> KSWGA0..P0"""
import sys,glob,struct,zlib,numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as G
D,ST,P=sys.argv[1:4]; pal=np.load(P).astype(float); LUM=np.array([.3,.59,.11]); al=[np.asarray(Image.open(f'{D}/g{i:02d}.png').convert('RGBA'),float)/255 for i in range(16)]
m=np.max([a[...,3] for a in al],0)>.1; ys=np.where(m.any(1))[0]; y0,y1=ys[0],ys[-1]+1; half=max(abs(np.where(m.any(0))[0]-320))+2; H=84; W=2*round(half*H*1.2/(y1-y0))
for i,a in enumerate(al):
    a=a[y0:y1,320-half:320+half].copy(); a[...,:3]*=a[...,3:]; q=np.stack([np.asarray(Image.fromarray(a[...,c].astype(np.float32)).resize((W,H),Image.BOX)) for c in range(4)],-1); al_=q[...,3]; c=q[...,:3]/np.maximum(al_,.02)[...,None]
    bl=np.stack([G(c[...,n]*al_,1.)/np.maximum(G(al_,1.),.02) for n in range(3)],-1); c=np.clip((c+(c-bl)*.9)*1.12,0,1); k=al_>.45; x=c[k]*255; d=(((x[:,None]-pal[None])*np.sqrt(LUM))**2).sum(-1)+1.2*((x*LUM).sum(1)[:,None]-(pal*LUM).sum(1)[None])**2; j=d.argmin(1); u=np.unique(j); lut=np.zeros(256,np.uint8); lut[u]=np.arange(1,len(u)+1); im=np.zeros((H,W),np.uint8); im[k]=lut[j]
    ch=lambda t,b: struct.pack('>I',len(b))+t+b+struct.pack('>I',zlib.crc32(t+b)&0xffffffff)
    open(f'{ST}/sprites/glean/KSWG{chr(65+i)}0.png','wb').write(b'\x89PNG\r\n\x1a\n'+ch(b'IHDR',struct.pack('>IIBBBBB',W,H,8,3,0,0,0))+ch(b'grAb',struct.pack('>ii',W//2,H//2))+ch(b'PLTE',bytes(3)+pal[u].astype(np.uint8).tobytes())+ch(b'tRNS',b'\0')+ch(b'IDAT',zlib.compress(b''.join(b'\0'+r.tobytes() for r in im),9))+ch(b'IEND',b''))
print(W,H)
