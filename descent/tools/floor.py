import random, math
from canvas import *; from rooms import *
C=832; DIR=[(1,0),(0,1),(-1,0),(0,-1)]
def build(layer,seed):
    r=random.Random(seed); t=THEMES[layer]
    for tries in range(200):
        m=attempt(layer,r,t)
        if m: return m
    raise Exception('no floor')
def attempt(layer,r,t):
    cv=Canvas(); N=r.randint(7,9); cell={}; rooms=[]      # each: cells, z, big
    def free(c): return c not in cell and 0<=c[0]<6 and 0<=c[1]<6
    def put(cs,z,big): i=len(rooms); rooms.append(dict(cs=cs,z=z,big=big,links=[])); [cell.__setitem__(c,i) for c in cs]; return i
    put([(r.randint(1,4),r.randint(1,4))],0,False); links=[]
    bigat=r.randint(2,4); guard=0
    while len(rooms)<N and guard<400:
        guard+=1; i=r.randrange(max(0,len(rooms)-4),len(rooms)); c=r.choice(rooms[i]['cs']); d=r.randrange(4); n=(c[0]+DIR[d][0],c[1]+DIR[d][1])
        if not free(n) or (rooms[i]['big'] and len(rooms[i]['links'])>=4): continue
        dz=r.choice([-72,-48,-24,0,0,24,48,72]); z=rooms[i]['z']+dz
        if len(rooms)==bigat:
            ox,oy=r.choice([0,-1]),r.choice([0,-1]); cs=[(n[0]+ox+a,n[1]+oy+b) for a in (0,1) for b in (0,1)]
            if not all(free(q) for q in cs): continue
            j=put(cs,z,True)
        else: j=put([n],z,False)
        links.append((c,d,i,j)); rooms[i]['links'].append((c,d)); rooms[j]['links'].append((n,(d+2)%4))
    if len(rooms)<N or not any(q['big'] for q in rooms): return None
    # a few more ways, so that you can walk in circles
    for c,i in list(cell.items()):
        for d in (0,1):
            n=(c[0]+DIR[d][0],c[1]+DIR[d][1]); j=cell.get(n)
            if j is None or j==i or abs(rooms[i]['z']-rooms[j]['z'])>72 or any({a,b}=={i,j} for _,_,a,b in links) or r.random()>.4: continue
            links.append((c,d,i,j)); rooms[i]['links'].append((c,d)); rooms[j]['links'].append((n,(d+2)%4))
    # how far from the start
    dist={0:0}; q=[0]
    for i in q:
        for _,_,a,b in links:
            for u,v in ((a,b),(b,a)):
                if u==i and v not in dist: dist[v]=dist[u]+1; q.append(v)
    small=[i for i in dist if i and not rooms[i]['big']]
    last=max(small,key=lambda i:(dist[i],-len(rooms[i]['links'])))
    if dist[last]<3: return None
    # where the altar can hide: an empty cell beside a room that is neither the first nor the last
    hide=[]
    for i in small:
        if i==last: continue
        c=rooms[i]['cs'][0]
        for d in range(4):
            n=(c[0]+DIR[d][0],c[1]+DIR[d][1])
            if n not in cell and -1<=n[0]<=6 and -1<=n[1]<=6: hide.append((i,c,d,n))
    if not hide: return None
    ai,ac,ad,an=r.choice(hide)
    kinds=ONE[:]; r.shuffle(kinds); big=r.choice(FOUR); made=[]
    for i,q in enumerate(rooms):
        x=sum(c[0] for c in q['cs'])/len(q['cs'])*C; y=sum(c[1] for c in q['cs'])/len(q['cs'])*C
        R=Room(cv,r,t,x,y,q['z'],720 if q['big'] else 320,r.randrange(4),r.random()<.5); made.append(R)
        if i==0: start(R)
        elif i==last: gate(R)
        elif q['big']: big(R)
        else: kinds.pop()(R)
    # passages, stairs and doors
    for k,(c,d,i,j) in enumerate(links):
        A,B=made[i],made[j]; za,zb=A.z,B.z; dx,dy=DIR[d]; mx,my=(c[0]+dx*.5)*C,(c[1]+dy*.5)*C
        q=lambda u1,v1,u2,v2:rect(mx+u1*dx-v1*dy,my+u1*dy+v1*dx,mx+u2*dx-v2*dy,my+u2*dy+v2*dx)
        W=64; n=abs(zb-za)//8; look=dict(ct=A.ceil,ft=A.floor2,w=A.w,l=min(A.l,B.l)-24,riser=t['step'],snd=k)
        cv.shape(q(-416,-W,0,W),10,f=za,c=za+112,half=0,**look); cv.shape(q(0,-W,416,W),10,f=zb,c=zb+112,half=1,**look)
        if n:
            s=1 if zb>za else -1; tr=16; u=-(n-1)*tr/2
            for a in range(1,n): cv.shape(q(u+(a-1)*tr,-W,u+a*tr,W),11,f=za+8*a*s,c=max(za,zb)+112 if n<5 else za+8*a*s+120,half=0 if u+a*tr<=0 else 1,**look)
        elif r.random()<.45 and 0 not in (i,j): cv.shape(q(-8,-W,8,W),12,f=za,door=t['door'],w=A.w,ft=A.floor2,ct='CEIL5_2',l=A.l,c=za)
    floor=[p for z,_,p,k in cv.shapes if not k.get('void')]
    def wall(R,c,d):            # how far from the edge of the cell the room begins there
        dx,dy=DIR[d]; ex,ey=(c[0]+dx*.5)*C,(c[1]+dy*.5)*C; hull=R.hull
        for a in range(8,416,2):
            if hull.covers(Point(ex-dx*a,ey-dy*a)): return a,ex,ey
        return None
    def hole(R,c,d,out,l):      # a hidden door, and behind it
        a,ex,ey=wall(R,c,d); dx,dy=DIR[d]; q=lambda u1,v1,u2,v2:rect(ex+u1*dx-v1*dy,ey+u1*dy+v1*dx,ex+u2*dx-v2*dy,ey+u2*dy+v2*dx)
        look=dict(f=R.z,w=R.w,ft=R.floor,ct=R.ceil,head=R.w)
        cv.shape(q(-a-40,-32,out,32),1,c=R.z+96,l=l,**look)
        cv.shape(q(-a-40,-32,-a+12,32),2,door=R.hidden,secret=1,c=R.z,l=R.l,**{**look})
        return a,ex,ey,q
    # the altar
    R=made[ai]; n=an; a,ex,ey,q=hole(R,ac,ad,300,136); cx,cy=n[0]*C,n[1]*C; al=t['altar']; f=r.choice(t['faces'])
    cv.shape(circle(cx,cy,208,8),20,f=R.z,c=R.z+160,w=R.w,ft='FLAT10',ct=R.ceil,l=144,found=1)
    cv.shape(circle(cx,cy,120,8),21,f=R.z+8,c=R.z+176,w=al,ft='DEM1_5' if layer==1 else 'FLOOR6_1',ct='FLAT10',l=164,riser=t['step'])
    cv.shape(circle(cx,cy,34,8),22,f=R.z+36,c=R.z+176,w=al,ft='FLAT5_3',ct='FLAT10',l=192,riser=al)
    cv.thing(20004,cx,cy)
    for k in range(4): b=math.pi/4+k*math.pi/2; cv.thing(t['small'][0] if k%2 else 35,cx+150*math.cos(b),cy+150*math.sin(b)); cv.light(cx+150*math.cos(b),cy+150*math.sin(b),90,32)
    hidden=[(ai,ad)]
    # small stashes behind other walls
    spots=[]
    for i in range(len(rooms)):
        if rooms[i]['big'] or i==0: continue
        c=rooms[i]['cs'][0]
        for d in range(4):
            if (c,d) in rooms[i]['links'] or (i,d)==(ai,ad): continue
            spots.append((i,c,d))
    r.shuffle(spots); used={ai}; cnt=0
    for i,c,d in spots:
        if cnt==3: break
        if i in used: continue
        w=wall(made[i],c,d)
        if not w or w[0]<92: continue
        used.add(i); cnt+=1; a,ex,ey,q=hole(made[i],c,d,-a0(w[0]),88); R=made[i]
        cv.shape(q(-w[0]+12,-48,-w[0]+84,48),3,f=R.z,c=R.z+88,w=R.w,ft=R.floor2,ct=R.ceil,l=144,found=1); dx,dy=DIR[d]; cv.thing(20006,ex-dx*(w[0]-50),ey-dy*(w[0]-50))
    text=cv.udmf(); cv.big=big.__name__; cv.rooms=len(rooms); cv.stash=cnt
    return cv,text
def a0(w): return w-20
def start(R):
    R.add(circle(0,0,248,8),0,144); R.add(circle(0,0,96,8),8,144,ft='GATE3',riser=R.t['step'],l=R.l+24); X,Y=R.world(0,0); R.cv.things.append((1,X,Y,R.rng.randrange(4)*90,0,{}))
    for x in (-1,1): R.lamp(150*x,150*x,170); R.add(rect(200*x,-64,320*x,64),0,112); R.add(rect(-64,200*x,64,320*x),0,112)
    R.item(150,-150)
def gate(R):
    R.add(circle(0,0,300,12),0,184); R.add(rect(-320,-64,320,64),0,112); R.add(rect(-64,-320,64,320),0,112); R.add(circle(0,0,300,12),0,184)
    R.add(circle(0,0,128,12),-16,200,ft=R.floor2,riser=R.t['edge']); R.add(rect(-32,-32,32,32),-8,200,ft='FLAT5_3',tag=900,riser=R.t['step'],l=R.l); X,Y=R.world(0,0); R.cv.thing(20005,X,Y)
    for a in range(4): b=math.pi/4+a*math.pi/2; R.lamp(216*math.cos(b),216*math.sin(b),150)
    for x,y in ((-180,60),(180,-60),(60,180)): R.spot(x,y)
    R.spot(-60,-190,True)
if __name__=='__main__':
    import sys; maps=[]
    for l in (1,2,3):
        cv,tx=build(l,int(sys.argv[1])+l); picture(cv,f'/tmp/m{l}.png'); maps.append((f'T{l}',tx)); print(l,cv.info,cv.big,cv.rooms,'stash',cv.stash)
    wad('/tmp/t.wad',maps)
