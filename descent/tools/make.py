import sys, os, zipfile, shutil
sys.path.insert(0,'/home/claude/hell/tools')
from floor import *
M='/home/claude/hell/mod'; POOL=12
def hub(end=False):
    cv=Canvas(); r=random.Random(4); t=dict(THEMES[1]); R=Room(cv,r,t,0,0,0,400); R.w='MARBLE3'; R.floor='FLOOR7_2'; R.ceil='FLAT5_8'; R.l=168; R.floor2='DEM1_6'
    R.add(circle(0,0,420,12),0,208); R.add(circle(0,0,300,12),-16,224,ft='DEM1_6',riser='MARBLE2')
    for a in range(6): b=math.pi/6+a*math.pi/3; R.post(circle(356*math.cos(b),356*math.sin(b),24,8)); R.lamp(330*math.cos(b+.28),330*math.sin(b+.28),190)
    R.add(rect(400,-72,560,72),0,128); R.add(circle(700,0,170,8),0,176); R.add(rect(668,-32,732,32),8,176,ft='FLAT5_3',tag=900,riser='MARBLE2'); R.lamp(700,120,170); R.lamp(700,-120,170)
    if not end:
        for i,(x,y) in enumerate(((-60,215),(-215,0),(-60,-215))):
            R.add(circle(x,y,42,8),8,224,ft='FLAT5_7',riser='MARBGRAY',l=176); cv.things.append((20010,x,y,round(math.degrees(math.atan2(-y,-x))),0,dict(arg0=i+1)))
        for i,y in enumerate((120,-120)): R.add(circle(190,y,34,8),12,224,ft='FLAT5_7',riser='MARBGRAY',l=176); cv.things.append((20011,190,y,180,0,dict(arg0=1-i)))
    cv.things.append((1,-40,0,180 if not end else 0,0,{})); cv.thing(20005,700,0); return cv
def boss(layer):
    cv=Canvas(); r=random.Random(100+layer); t=dict(THEMES[layer]); t['l']+=40
    S=Room(cv,r,t,-1500,0,0,320); start(S); cv.shape(rect(-1300,-64,-1000,64),10,f=0,c=112,w=S.w,ft=S.floor2,ct=S.ceil,l=120); cv.shape(rect(-1080,-64,-1064,64),12,f=0,door=t['door'],w=S.w,ft=S.floor2,ct='CEIL5_2',l=140)
    cv.shape(rect(-1010,-64,-680,64),10,f=0,c=112,w=S.w,ft=S.floor2,ct=S.ceil,l=120)
    A=Room(cv,r,t,0,0,0,720); A.w,A.floor=S.w,t['floors'][layer]
    big=[colosseum,nave,lake][layer-1]; n=len(cv.things)
    A.turn=1 if layer==2 else 0
    big(A); keep=[]
    for q in cv.things[n:]:
        if q[0] in (20001,): continue
        if q[0]==20002: q=(q[0],q[1],q[2],180,0,dict(arg0=1 if abs(q[1]-A.x)<30 and abs(q[2]-A.y)<30 else 0))
        keep.append(q)
    if layer==2: keep=[(q[0],q[1],q[2],q[3],q[4],dict(arg0=0)) if q[0]==20002 else q for q in keep]; keep=[q for q in keep if q[0]!=20002]+[(20002,300,0,180,0,dict(arg0=1)),(20002,-200,430,180,0,dict(arg0=0)),(20002,-200,-430,180,0,dict(arg0=0))]
    cv.things[n:]=keep
    cv.shape(rect(600,-64,1300,64),10,f=0,c=112,w=S.w,ft=S.floor2,ct=S.ceil,l=120); G=Room(cv,r,t,1500,0,0,320); n=len(cv.things); gate(G); cv.things[n:]=[q for q in cv.things[n:] if q[0] not in (20001,20002)]
    cv.thing(20012,1290,0); return cv
def check(cv,name):
    # can you walk everywhere? up steps of 24, through openings of 56
    from collections import defaultdict
    S=cv.S; N=defaultdict(set)
    fl=lambda k:S[k[0]][3].get('f',0); ce=lambda k:9999 if S[k[0]][3].get('door') else S[k[0]][3].get('c',128)
    for a,b,R,L,two,scr in cv.keepl:
        if not two or math.hypot(a[0]-b[0],a[1]-b[1])<12: continue
        for p,q in ((R,L),(L,R)):
            if fl(q)-fl(p)<=24 and min(ce(p),ce(q))-max(fl(p),fl(q))>=56: N[p].add(q)
    st=[t for t in cv.things if t[0]==1][0]; k=cv.at(st[1],st[2]); seen={k}; q=[k]
    for u in q:
        for v in N[u]:
            if v not in seen: seen.add(v); q.append(v)
    bad=[]
    for t in cv.things:
        if t[0] in (20001,20002,20003,20004,20005,20006):
            k=cv.at(t[1],t[2])
            if k is None or k[0]=='v': bad.append((t[0],round(t[1]),round(t[2]),'in the wall'))
            elif k not in seen and t[0]!=20004: bad.append((t[0],round(t[1]),round(t[2]),'not reached'))
    if bad: print(name,bad)
    return not bad
def main():
    os.makedirs(M+'/maps',exist_ok=True); info=['''gameinfo { playerclasses = "HellPlayer"  addeventhandlers = "HellRules", "HellTest"  titlemusic = "D_DM2TTL"  statusbarclass = "HellBar" }
clearepisodes
episode HELL { name = "Descend" noskillmenu }
clearskills
skill descent { spawnfilter = normal name = "Descend" defaultskill }
DoomEdNums { 20001 = HellSpot  20002 = HellBigSpot  20003 = HellItemSpot  20004 = HellAltar  20005 = HellGate  20006 = HellStash  20010 = HellFigure  20011 = HellRack  20012 = HellAltarSpot }
''']
    names={1:'The Crypt',2:'The Furnace',3:'The Flesh'}; fade={0:'10 08 08',1:'0c 10 10',2:'24 08 02',3:'20 04 08'}; sky={0:'SKY3',1:'SKY3',2:'SKY3',3:'SKY3'}
    def entry(n,title,l): info.append(f'map {n} "{title}" {{ next = "HELL" sky1 = "{sky[l]}" fade = "{fade[l]}" noautosavehint nointermission allowrespawn cluster = {30+l} levelnum = {len(info)+100} }}\n'.replace('noautosavehint ',''))
    def save(n,cv): text=cv.udmf(); check(cv,n); wad(f'{M}/maps/{n}.wad',[(n,text)]); return cv
    save('HELL',hub()); entry('HELL','The Threshold',0); save('HEND',hub(True)); entry('HEND','The other side',0)
    for l in (1,2,3):
        save(f'HB{l}',boss(l)); entry(f'HB{l}',names[l],l)
        for i in range(1,POOL+1):
            cv,text=build(l,1000*l+i); check(cv,f'H{l}{i:02d}'); wad(f'{M}/maps/H{l}{i:02d}.wad',[(f'H{l}{i:02d}',text)]); entry(f'H{l}{i:02d}',names[l],l)
    open(M+'/mapinfo.txt','w').write(''.join(info))
    out='/home/claude/hell/hell.pk3'; os.path.exists(out) and os.remove(out); z=zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED)
    for d,_,fs in os.walk(M):
        for f in fs: p=os.path.join(d,f); z.write(p,os.path.relpath(p,M))
    z.close(); print(os.path.getsize(out)//1024,'KB')
if __name__=='__main__': main()
