import struct, numpy as np; from PIL import Image
P="/mnt/user-data/uploads/Ultimate Doom/base/DOOM.WAD"; D=open(P,'rb').read(); n,o=struct.unpack('<ii',D[4:12]); L=[]
for i in range(n): a,s,nm=struct.unpack('<ii8s',D[o+16*i:o+16*i+16]); L.append((nm.rstrip(b'\0').decode('latin1'),a,s))
X={k:(a,s) for k,a,s in L}; pal=np.frombuffer(D[X['PLAYPAL'][0]:X['PLAYPAL'][0]+768],np.uint8).reshape(256,3)
def patch(k):
    a,s=X[k]; d=D[a:a+s]; w,h,l,t=struct.unpack('<hhhh',d[:8]); im=np.zeros((h,w,4),np.uint8)
    for x in range(w):
        p=struct.unpack('<i',d[8+4*x:12+4*x])[0]
        while d[p]!=255:
            y,c=d[p],d[p+1]; q=np.frombuffer(d[p+3:p+3+c],np.uint8); im[y:y+c,x,:3]=pal[q]; im[y:y+c,x,3]=255; p+=c+4
    return Image.fromarray(im),l,t
if __name__=='__main__':
    K=[k for k,_,_ in L if k[:4] in('PUNG','PISG','SHTG','CHGG','SAWG','MISG','PLSG','BFGG','SHT2')]; print(K)
    o=Image.new('RGB',(2200,1500),(70,70,80)); x=y=m=0
    for k in K:
        im,l,t=patch(k); s=3; im=im.resize((im.width*s,im.height*s),0)
        if x+im.width>2200: x=0;y+=m+8;m=0
        o.paste(im,(x,y),im); x+=im.width+8; m=max(m,im.height)
    o.crop((0,0,2200,y+m)).save('/tmp/mk/a.png')
