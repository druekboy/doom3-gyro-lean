from PIL import Image, ImageDraw, ImageFont
W,H=900,506; F=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',28); T=('1  Center, like a Doom gun','2  Across, from the corner','3  Pointing into the room','4  Big and close, hand hidden','5  Low across')
for h,ref,rn,out in ((0,'n1','Doom\'s shotgun, to compare','Sword positions - broken'),(6,'n4','The view without it','Sword positions - whole')):
    o=Image.new('RGB',(3*W+24,2*H+12),(8,7,9)); d=ImageDraw.Draw(o)
    for i,(k,t) in enumerate([(ref,rn)]+[(f'G{c}{h}',t) for c,t in zip('ABCDE',T)]):
        x,y=i%3*(W+12),i//3*(H+12); o.paste(Image.open(f'/tmp/hr/{k}.png').convert('RGB').resize((W,H),Image.LANCZOS),(x,y)); d.text((x+18,y+(58 if h else 12)),t,(255,214,120),font=F,stroke_width=3,stroke_fill=(0,0,0))
    o.save(f'/mnt/user-data/outputs/{out}.png')
