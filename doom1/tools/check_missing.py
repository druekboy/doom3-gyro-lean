import re,os,glob
S='/home/claude/uz/UZDoom/wadsrc/static/'; bad=[]
for f in glob.glob(S+'textures*.txt'):
    for m in re.finditer(r'Patch "([^"]+/[^"]+)"',open(f).read()):
        if not os.path.exists(S+m[1]): bad.append((os.path.basename(f),m[1]))
for l in open(S+'sndinfo.txt'):
    m=re.match(r'^\S+\s+"(sounds/[^"]+)"',l)
    if m and not os.path.exists(S+m[1]): bad.append(('sndinfo',m[1]))
names=set(re.findall(r'^(\S+)\s+"sounds',open(S+'sndinfo.txt').read(),re.M))|set(re.findall(r'^\$random (\S+)',open(S+'sndinfo.txt').read(),re.M))|set(re.findall(r'^\$alias (\S+)',open(S+'sndinfo.txt').read(),re.M))
for f in glob.glob(S+'zscript/**/*.zs',recursive=True):
    for m in re.finditer(r'"(glean/[a-z0-9]+)"',open(f).read()):
        if m[1] not in names: bad.append((os.path.basename(f),m[1]))
used=open(S+'sndinfo.txt').read()
for f in glob.glob(S+'sounds/glean/*'):
    if os.path.basename(f) not in used: bad.append(('unused',os.path.basename(f)))
for o in glob.glob(S+'models/wh/*.obj'):
    for m in re.finditer(r'^usemtl (\S+/\S+)',open(o).read(),re.M):
        if not os.path.exists(S+m[1]): bad.append((os.path.basename(o),m[1]))
print(sorted(set(bad)) or 'nothing missing')
