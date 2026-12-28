import struct, numpy as np
P="/mnt/user-data/uploads/DOOM 3 BFG Edition/base/wads/DOOM2.WAD"
d=open(P,'rb').read(); n,o=struct.unpack('<ii',d[4:12])
L=[struct.unpack('<ii8s',d[o+16*i:o+16*i+16]) for i in range(n)]
names=[x[2].rstrip(b'\0').decode('latin1').upper() for x in L]; idx={}
for i,x in enumerate(names): idx[x]=i
def lump(nm): i=idx[nm]; return d[L[i][0]:L[i][0]+L[i][1]]
pal=np.frombuffer(lump('PLAYPAL')[:768],np.uint8).reshape(256,3)
def patch(b):
    w,h,l,t=struct.unpack('<hhhh',b[:8]); a=np.full((h,w),-1,int)
    for x in range(w):
        p=struct.unpack('<I',b[8+4*x:12+4*x])[0]
        while b[p]!=255:
            y,c=b[p],b[p+1]; a[y:y+c,x]=np.frombuffer(b[p+3:p+3+c],np.uint8)[:max(0,h-y)]; p+=c+4
    return a
pn=lump('PNAMES'); PN=[pn[4+8*i:12+8*i].rstrip(b'\0').decode().upper() for i in range(struct.unpack('<i',pn[:4])[0])]
T={}
b=lump('TEXTURE1'); k=struct.unpack('<i',b[:4])[0]
for q in struct.unpack('<%di'%k,b[4:4+4*k]):
    nm=b[q:q+8].rstrip(b'\0').decode().upper(); w,h=struct.unpack('<hh',b[q+12:q+16]); c=struct.unpack('<h',b[q+20:q+22])[0]
    T[nm]=(w,h,[struct.unpack('<hhh',b[q+22+10*i:q+28+10*i]) for i in range(c)])
def tex(nm):
    w,h,ps=T[nm]; a=np.zeros((h,w),int)
    for x,y,pi in ps:
        p=patch(lump(PN[pi])); ph,pw=p.shape
        for yy in range(max(0,y),min(h,y+ph)):
            for xx in range(max(0,x),min(w,x+pw)):
                if p[yy-y,xx-x]>=0: a[yy,xx]=p[yy-y,xx-x]
    return pal[a]
def flat(nm): return pal[np.frombuffer(lump(nm)[:4096],np.uint8).reshape(64,64)]
