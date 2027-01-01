import sys; from PIL import Image, ImageDraw; import subprocess
S=dict(L2='1.20',L3='1.50',L4='1.72',L5='1.92',L6='2.10',LX='2.30',T0='2.50',T1='2.50',T2='2.68',R2='3.07',R3='3.30',R4='3.50',R5='3.80',R6='3.80',RX='3.80',BX='1.20')
b=Image.open('/tmp/hr/room.png').convert('RGB'); h=Image.open('/tmp/hr/n2.png').convert('RGB'); M=Image.open('/tmp/sg/hudm.png'); C=5; W,H=480,270; ns=sys.argv[2:]; o=Image.new('RGB',(C*W,((len(ns)+C-1)//C)*(2*H+14))); d=ImageDraw.Draw(o)
for i,n in enumerate(ns):
    x,y=i%C*W,i//C*(2*H+14); o.paste(Image.open(f'/tmp/trace/{S[n]}.png').convert('RGB').resize((W,H)),(x,y)); a=Image.open(f'{sys.argv[1]}/{n}.png').convert('RGBA').resize((1280,720)); q=b.copy(); q.paste(a,(0,0),a); q.paste(h,(0,0),M); o.paste(q.resize((W,H)),(x,y+H)); d.text((x+8,y+8),n,(255,255,0))
o.save('/tmp/mk/a.png')
