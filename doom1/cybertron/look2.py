import sys,os; sys.path.insert(0,'/tmp/rg'); from wad import sheet; from PIL import Image
d='/home/claude/uz/UZDoom/wadsrc/static/textures/glean/cy/'; L=sorted(os.listdir(d)); I=[(f[:-4],Image.open(d+f).convert('RGBA')) for f in L if not f.startswith(('CYH','CYBE','CYBN','CYBS','CYLOGO','CYYEAR','CYM','CYD','CYK'))]
I=[i for i in I if not (len(i[0])==5 and i[0][-1] in '23' and i[0][2] in 'GTE')]
sheet(I,'/tmp/c.png',12,3,(0,0,0)); b=Image.new('RGB',(680,240)); a=Image.open(d+'CYLOGO.png').convert('RGBA'); b.paste(a,(10,5),a); a=Image.open(d+'CYYEAR.png').convert('RGBA'); b.paste(a,(210,130),a); b.save('/tmp/c2.png')
