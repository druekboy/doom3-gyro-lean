# Draws a map as overlapping shapes, the later one on top, and writes it as UDMF.
import math, struct, random
from shapely.geometry import Polygon, Point, LineString, box, MultiPolygon
from shapely.ops import polygonize
from shapely import unary_union
from shapely.strtree import STRtree
from shapely import affinity

def circle(x,y,r,n=16,turn=None):
    t=math.pi/n if turn is None else turn
    return Polygon([(x+r*math.cos(t+2*math.pi*i/n),y+r*math.sin(t+2*math.pi*i/n)) for i in range(n)])
def rect(x1,y1,x2,y2): return box(min(x1,x2),min(y1,y2),max(x1,x2),max(y1,y2))

class Canvas:
    def __init__(s): s.shapes=[]; s.things=[]; s.lights=[]; s.lines=[]; s.base=0
    # spec: f c floor/ceiling height, ft ct flats, w wall, l light; riser, door (texture), secret, tag, snd
    def shape(s,poly,z,**k): s.shapes.append((z,len(s.shapes),poly,k))
    def void(s,poly,z,w=None): s.shapes.append((z,len(s.shapes),poly,dict(void=1,w=w)))
    def thing(s,t,x,y,a=0,z=0,**k): s.things.append((t,x,y,a,z,k))
    def light(s,x,y,r=160,add=32): s.lights.append((x,y,r,add))
    def screen(s,p,q,tex,**k): s.lines.append((LineString([p,q]),tex,k))      # a wall you can walk through
    def udmf(s,name='MAP'):
        S=sorted(s.shapes,key=lambda q:(q[0],q[1]))
        L=[]
        for z,i,p,k in S:
            for g in (p.geoms if hasattr(p,'geoms') else [p]):
                L.append(LineString(g.exterior.coords)); L+=[LineString(r.coords) for r in g.interiors]
        rings=[]
        for x,y,r,a in s.lights:
            for q in (1.,.6): rings.append((circle(x,y,r*q,12),a//2,x,y))
        L+=[LineString(c.exterior.coords) for c,_,_,_ in rings]; L+=[l for l,_,_ in s.lines]
        net=unary_union(L,grid_size=1)
        faces=[f for f in polygonize(net) if f.area>=1]
        polys=[p for _,_,p,_ in S]; tree=STRtree(polys); rt=STRtree([c for c,_,_,_ in rings]) if rings else None
        key=[]
        for f in faces:
            pt=f.representative_point(); hit=[int(i) for i in tree.query(pt) if polys[int(i)].covers(pt)]
            if not hit: key.append(None); continue
            i=max(hit); k=S[i][3]
            if k.get('void'): key.append(('v',i)); continue
            add=sum(rings[int(j)][1] for j in rt.query(pt) if rings[int(j)][0].covers(pt)) if rt else 0
            if k.get('door') or k.get('dark'): add=0
            key.append((i,min(add,64)))
        ft=STRtree(faces)
        def at(x,y):
            p=Point(x,y)
            for j in ft.query(p):
                if faces[int(j)].covers(p): return key[int(j)]
            return None
        sect={}; sides=[]; lines=[]; verts={}; out=['namespace="zdoom";']; secs=[]
        def V(p):
            p=(int(round(p[0])),int(round(p[1])))
            return verts.setdefault(p,len(verts))
        def sector(k):
            if k not in sect: sect[k]=len(secs); secs.append((S[k[0]][3],k[1]))
            return sect[k]
        segs=[]
        for g in (net.geoms if hasattr(net,'geoms') else [net]):
            c=list(g.coords); segs+=list(zip(c,c[1:]))
        seen=set(); keep=[]
        for a,b in segs:
            a=(int(round(a[0])),int(round(a[1]))); b=(int(round(b[0])),int(round(b[1])))
            if a==b or (a,b) in seen or (b,a) in seen: continue
            seen.add((a,b)); dx,dy=b[0]-a[0],b[1]-a[1]; n=math.hypot(dx,dy); mx,my=(a[0]+b[0])/2,(a[1]+b[1])/2; e=.3
            R=at(mx+dy/n*e,my-dx/n*e); Lf=at(mx-dy/n*e,my+dx/n*e)
            scr=[t for l,t,kk in s.lines if l.distance(Point(mx,my))<.6]
            if R==Lf and not scr: continue
            r0=R is not None and R[0]!='v'; l0=Lf is not None and Lf[0]!='v'
            if not r0 and not l0: continue
            if not r0: a,b,R,Lf,r0,l0=b,a,Lf,R,l0,r0
            keep.append((a,b,R,Lf if l0 else Lf,l0,scr[0] if scr else None))
        # join what lies in one line
        def merge(K):
            by={}
            for q in K: by.setdefault(q[0],[]).append(q)
            deg={}
            for q in K:
                for p in q[:2]: deg[p]=deg.get(p,0)+1
            used=set(); res=[]
            for q in K:
                if id(q) in used: continue
                a,b=q[0],q[1]; used.add(id(q))
                while deg[b]==2:
                    nx=[m for m in by.get(b,[]) if id(m) not in used and m[2:]==q[2:]]
                    if len(nx)!=1: break
                    c=nx[0][1]
                    if (b[0]-a[0])*(c[1]-b[1])-(b[1]-a[1])*(c[0]-b[0])!=0: break
                    used.add(id(nx[0])); b=c
                res.append((a,b)+q[2:])
            return res
        keep=merge(sorted(keep,key=lambda q:(q[0],q[1])))
        for a,b,R,Lf,two,scr in keep:
            v1,v2=V(a),V(b); n=math.hypot(b[0]-a[0],b[1]-a[1]); d=((b[0]-a[0])/n,(b[1]-a[1])/n)
            A=S[R[0]][3]; B=S[Lf[0]][3] if two else None
            off=int(round(a[0]*d[0]+a[1]*d[1]))%256; back=int(round(-(b[0]*d[0]+b[1]*d[1])))%256
            P=[f'v1={v1};v2={v2};']
            if not two:
                w=S[Lf[1]][3].get('w') if Lf and Lf[0]=='v' else None
                w=w or A.get('w','STONE2')
                if A.get('door') and not A.get('secret'): w='DOORTRAK'; P.append('dontpegbottom=true;')
                sides.append(f'sector={sector(R)};texturemiddle="{w}";offsetx={off};'); P.append(f'sidefront={len(sides)-1};blocking=true;')
            else:
                def side(me,ot,k,o):
                    t=ot.get('door') or ot.get('head') or ot.get('w','STONE2'); bt=ot.get('riser') or ot.get('w','STONE2')
                    if ot.get('door'): o=0
                    m=f'texturemiddle="{scr}";' if scr else ''
                    sides.append(f'sector={sector(k)};texturetop="{t}";texturebottom="{bt}";{m}offsetx={0 if scr else o};'); return len(sides)-1
                P.append(f'sidefront={side(A,B,R,off)};'); P.append(f'sideback={side(B,A,Lf,back)};twosided=true;')
                if scr: P.append('blockmonsters=true;blocksight=true;')
                if A.get('door') or B.get('door'):
                    if A.get('door') and not B.get('door'):      # use looks for the door at the back
                        P=[f'v1={v2};v2={v1};',f'sidefront={len(sides)-1};',f'sideback={len(sides)-2};twosided=true;']
                    q=A if A.get('door') else B
                    P.append(f'special={11 if q.get("secret") else 12};arg0=0;arg1=16;arg2={0 if q.get("secret") else 150};playeruse=true;repeatspecial=true;')
                    if not q.get('secret'): P.append('monsteruse=true;')
                if A.get('snd') is not None and A.get('snd')==B.get('snd') and A.get('half')!=B.get('half'): P.append('blocksound=true;')
                if A.get('bars') or B.get('bars'): pass
            lines.append(''.join(P))
        for (x,y),i in sorted(verts.items(),key=lambda q:q[1]): out.append(f'vertex{{x={x}.0;y={y}.0;}}')
        out+=['linedef{%s}'%l for l in lines]; out+=['sidedef{%s}'%x for x in sides]
        for k,add in secs:
            f=k.get('f',0); c=f if k.get('door') else k.get('c',128)
            sp=k.get('sp',0)+(1024 if k.get('found') else 0)
            out.append(f'sector{{heightfloor={int(f)};heightceiling={int(c)};texturefloor="{k.get("ft","FLOOR7_2")}";textureceiling="{k.get("ct","CEIL5_2")}";lightlevel={max(0,min(255,k.get("l",144)+add))};special={sp};id={k.get("tag",0)};'+(f'damageamount={k["hurt"]};damageinterval=32;leakiness=0;' if k.get('hurt') else '')+'}')
        for t,x,y,a,z,k in s.things:
            out.append(f'thing{{x={x:.0f}.0;y={y:.0f}.0;height={z}.0;type={t};angle={int(a)%360};skill1=true;skill2=true;skill3=true;skill4=true;skill5=true;single=true;coop=true;dm=true;'+''.join(f'{q}={w};' for q,w in k.items())+'}')
        s.info=(len(secs),len(lines),len(s.things)); s.at=at; s.S=S; s.keepl=keep
        return '\n'.join(out)

def wad(path,maps,lumps=()):
    ls=[]
    for n,t in maps: ls+=[(n,b''),('TEXTMAP',t.encode()),('ENDMAP',b'')]
    ls=list(lumps)+ls; d=b'';dr=b''
    for n,b in ls: dr+=struct.pack('<ii8s',12+len(d),len(b),n.encode()); d+=b
    open(path,'wb').write(b'PWAD'+struct.pack('<ii',len(ls),12+len(d))+d+dr)

def picture(c,path,scale=.12):
    from PIL import Image, ImageDraw
    K=c.keepl; xs=[p[0] for q in K for p in q[:2]]; ys=[p[1] for q in K for p in q[:2]]; x0,y1=min(xs)-60,max(ys)+60
    im=Image.new('RGB',(int((max(xs)-x0+60)*scale),int((y1-min(ys)+60)*scale)),(16,14,14)); d=ImageDraw.Draw(im)
    for a,b,R,L,two,scr in K:
        dor=any(two and q and q[0]!='v' and c.S[q[0]][3].get('door') for q in (R,L)); sec=any(two and q and q[0]!='v' and c.S[q[0]][3].get('secret') for q in (R,L))
        col=(255,0,255) if sec or scr else (255,220,0) if dor else (90,90,90) if two else (230,230,230)
        d.line([((a[0]-x0)*scale,(y1-a[1])*scale),((b[0]-x0)*scale,(y1-b[1])*scale)],fill=col)
    C={20001:(255,120,0),20002:(255,0,0),20003:(0,200,255),20004:(255,0,255),20005:(0,255,0),1:(255,255,255),20006:(0,120,255)}
    for t,x,y,*_ in c.things:
        X,Y=(x-x0)*scale,(y1-y)*scale; r=4 if t in (20004,20005,1) else 2; d.ellipse([X-r,Y-r,X+r,Y+r],fill=C.get(t,(110,130,60)))
    im.save(path)
