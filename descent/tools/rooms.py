# The rooms. Each is made by hand, in its own coordinates: the middle is 0,0 and it reaches at most 320 (big ones 720)
# in every direction. The ways in are in the middle of a side (big ones: at +-416 of each side).
from canvas import *

THEMES={
 1:dict(name='The Crypt',walls=[('STONE2','STONE3'),('ROCK3','ROCK1'),('GSTONE1','GSTONE2'),('MARBLE3','MARBLOD1'),('MARBLE1','MARBLOD1')],
   floors=['FLOOR7_2','FLAT5_7','RROCK13','DEM1_5','DEM1_6','GRNROCK'],ceils=['FLAT5_8','CEIL5_2','FLOOR7_2','RROCK03'],post='MARBGRAY',step='STONE4',edge='GSTONE1',
   door='BIGDOOR6',liquid='BLOOD1',hurt=0,lamp=[45,56],small=[34,34,35],decor=[43,47,27,29,30,32],mess=[79,80,24,62,59],faces=['MARBFACE','MARBFAC2','SP_DUDE1'],l=176,altar='MARBLE2',shelf='MARBLE2'),
 2:dict(name='The Furnace',walls=[('BSTONE2','BSTONE3'),('SP_HOT1','REDWALL'),('BRONZE1','BRONZE3'),('BIGBRIK1','BIGBRIK3'),('BRICK11','REDWALL')],
   floors=['FLAT1_1','RROCK03','FLAT10','RROCK15','FLAT5_5','RROCK18'],ceils=['RROCK03','FLAT10','CEIL5_2','FLOOR6_2'],post='SUPPORT3',step='METAL',edge='METAL',
   door='BIGDOOR5',liquid='LAVA1',hurt=5,lamp=[46,57],small=[57,35,34],decor=[37,33,28,47,36],mess=[79,80,61,24,28],faces=['WOODGARG','SP_ROCK1','FIREWALA'],l=184,altar='SP_HOT1',shelf='WOOD1'),
 3:dict(name='The Flesh',walls=[('SKINMET2','SKINSCAB'),('SKSNAKE1','SKSPINE1'),('SKIN2','SKINEDGE'),('SKSNAKE2','SP_FACE2'),('ASHWALL4','CRACKLE2')],
   floors=['SFLR6_1','FLAT5_6','SFLR7_1','RROCK05','FLOOR6_1','RROCK16'],ceils=['SFLR6_4','FLOOR6_1','RROCK05','FLAT10'],post='WOODMET1',step='SKSNAKE1',edge='SP_FACE1',
   door='BIGDOOR7',liquid='BLOOD1',hurt=0,lamp=[46,44],small=[34,41,42],decor=[42,41,36,28,27,54],mess=[79,24,80,63,53,59],faces=['SKINFACE','SKINSYMB','SP_FACE1'],l=184,altar='SKINFACE',shelf='SKINFACE'),
}

class Room:
    def __init__(s,cv,rng,theme,x,y,z,half,turn=0,flip=False,ports=()):
        s.cv,s.rng,s.t,s.x,s.y,s.z,s.half,s.turn,s.flip,s.ports=cv,rng,theme,x,y,z,half,turn,flip,ports
        s.w,s.hidden=rng.choice(theme['walls']); s.floor=rng.choice(theme['floors']); s.floor2=rng.choice([f for f in theme['floors'] if f!=s.floor])
        s.ceil=rng.choice(theme['ceils']); s.n=0; s.l=theme['l']+rng.choice([-16,0,0,16]); s.spots=[]; s.hull=None
    def world(s,x,y):
        if s.flip: x=-x
        for _ in range(s.turn): x,y=-y,x
        return x+s.x,y+s.y
    def poly(s,p):
        if s.flip: p=affinity.scale(p,-1,1,origin=(0,0))
        p=affinity.rotate(p,90*s.turn,origin=(0,0)); return affinity.translate(p,s.x,s.y)
    def add(s,p,f=0,c=128,**k):
        s.n+=1; q=s.poly(p); s.hull=q if s.hull is None else unary_union([s.hull,q])
        d=dict(f=s.z+f,c=s.z+c,ft=s.floor,ct=s.ceil,w=s.w,l=s.l); d.update(k); s.cv.shape(q,100+s.n,**d)
    def post(s,p,w=None): s.n+=1; s.cv.void(s.poly(p),100+s.n,w or s.t['post'])
    def thing(s,t,x,y,**k): X,Y=s.world(x,y); s.cv.things.append((t,X,Y,s.rng.randrange(0,360,45),0,k))
    def spot(s,x,y,big=False): s.thing(20002 if big else 20001,x,y)
    def item(s,x,y): s.thing(20003,x,y)
    def lamp(s,x,y,r=200,add=40): s.thing(s.rng.choice(s.t['lamp']),x,y); X,Y=s.world(x,y); s.cv.light(X,Y,r,add)
    def candle(s,x,y): s.thing(s.rng.choice(s.t['small']),x,y); X,Y=s.world(x,y); s.cv.light(X,Y,88,24)
    def decor(s,x,y): s.thing(s.rng.choice(s.t['decor']),x,y)
    def mess(s,x,y): s.thing(s.t['mess'][s.rng.randrange(3)],x,y)

# ---- one cell
def well(R):            # eight sides, a ring around a sunken pool
    R.add(circle(0,0,316,8),0,160); R.add(circle(0,0,176,8),-24,160,ft=R.t['liquid'],riser=R.t['edge'],hurt=R.t['hurt'],l=R.l+16)
    R.add(circle(0,0,72,8),8,160,riser=R.t['edge'],ft=R.floor2); R.lamp(0,0,240)
    for a in range(4): t=a*math.pi/2+math.pi/4; R.post(circle(236*math.cos(t),236*math.sin(t),20,4)); 
    for x,y in ((236,60),(-236,60),(60,-236),(-60,236)): R.spot(x,y)
    R.spot(-236,-60,True); R.item(150,215)
def cross(R):           # two halls that cross
    R.add(rect(-320,-112,320,112),0,136); R.add(rect(-112,-320,112,320),0,136); R.add(circle(0,0,160,8),0,184,ft=R.floor2)
    for x in (-1,1):
        for y in (-1,1): R.post(circle(92*x,92*y,18,8)); R.candle(286*x,88*y) if x==y else R.mess(88*x,286*y)
    R.lamp(0,0,220); R.spot(-250,0); R.spot(250,0); R.spot(0,250); R.spot(0,-250,True); R.item(60,-292)
def columns(R):         # a low hall full of them
    R.add(rect(-304,-304,304,304),0,120)
    for x in (-1,0,1):
        for y in (-1,0,1):
            if x or y:
                if abs(x)+abs(y)==2: R.post(rect(176*x-28,176*y-28,176*x+28,176*y+28))
    R.add(rect(-96,-96,96,96),0,152,ft=R.floor2); 
    for x,y in ((-96,-96),(96,96)): R.lamp(x,y,170)
    R.candle(-280,280); R.candle(280,-280); R.spot(-250,120); R.spot(250,-120); R.spot(90,250); R.spot(-90,-250); R.spot(0,0,True); R.item(278,278); R.mess(-270,-270)
def library(R):         # rows of shelves (crypt: tombs)
    R.add(rect(-312,-280,312,280),0,144); s=R.t['shelf']
    for y in (-168,168):
        for x in (-1,1): R.post(rect(96*x,y-28,264*x,y+28),s)
    R.add(rect(-312,-64,312,64),0,144,ft=R.floor2); R.lamp(-290,-100,170); R.lamp(290,100,170); R.candle(0,-250) if R.rng.random()<.5 else R.decor(-60,252)
    R.spot(-180,-240); R.spot(180,240); R.spot(-180,240); R.spot(180,-240); R.spot(180,0,True); R.item(-290,250)
def pyramid(R):         # steps up to a slab
    R.add(rect(-312,-312,312,312),0,192)
    for i,h in enumerate((224,184,144,104)): R.add(circle(0,0,h*1.18,8),8*(i+1)*2,192,ft=R.floor2 if i==3 else R.floor,riser=R.t['step'],l=R.l+8*i)
    for x in (-1,1):
        for y in (-1,1): R.lamp(280*x,280*y,150) if x==y else R.decor(276*x,276*y)
    R.spot(-60,0); R.spot(60,0); R.spot(0,0,True); R.spot(-280,140); R.spot(280,-140); R.item(0,60)
def cave(R):            # nothing straight in it
    r=R.rng; pts=[]
    for i in range(14):
        a=2*math.pi*i/14; q=300 if min(a%(math.pi/2),math.pi/2-a%(math.pi/2))<.3 else r.randint(230,316); pts.append((q*math.cos(a),q*math.sin(a)))
    R.add(Polygon(pts),0,128,w=R.w); R.add(circle(r.randint(-60,60),r.randint(-60,60),130,7,.3),-16,150,ft=R.floor2)
    R.decor(120,130); R.decor(-140,110); R.candle(-150,-150); R.lamp(150,-130,190); R.post(circle(-30,170,34,5,.4)); R.spot(-200,20); R.spot(200,40); R.spot(20,-200); R.spot(40,40,True); R.item(-120,180)
def cells(R):           # prison cells on both sides
    R.add(rect(-312,-104,312,104),0,128)
    for sy in (-1,1):
        for x in (-208,208):
            R.add(rect(x-80,sy*120,x+80,sy*296),0,112,l=R.l-40); R.add(rect(x-40,sy*104,x+40,sy*120),0,96,l=R.l-16,ft=R.t['ceils'][0]); R.spot(x,sy*220)
            if (x>0)==(sy>0): R.mess(x+50,sy*270)
        R.add(rect(-64,sy*104,64,sy*312),0,128)
    R.lamp(-90,76,170); R.lamp(90,-76,170); R.spot(0,0,True); R.item(208,270); R.item(-250,-270)
def ledge(R):           # an L with a high ledge that looks down
    R.add(rect(-312,-312,312,312),0,176); R.add(Polygon([(80,312),(312,312),(312,80),(200,80),(200,200),(80,200)]),56,176,ft=R.floor2,riser=R.t['edge'])
    for i in range(6): R.add(rect(80-20*(i+1),200,80-20*i,312),56-8*(i+1),176,riser=R.t['step'],ft=R.floor2)
    R.post(rect(-216,-216,-136,-136)); R.lamp(-110,-110,200); R.candle(290,290); R.spot(256,150); R.spot(150,256); R.spot(-240,150); R.spot(150,-240); R.spot(0,0,True); R.item(280,240); R.mess(-270,-270)
def chapel(R):          # pews, and something at the far end
    R.add(rect(-232,-312,232,312),0,176); R.add(circle(0,232,112,12),16,176,ft=R.floor2,riser=R.t['step'])
    for y in (-200,-120,120):
        for x in (-1,1): R.add(rect(56*x,y-12,200*x,y+12),20,176,ft=R.t['ceils'][1],riser=R.t['post'])
    for x in (-1,1): R.add(rect(232*x,-64,312*x,64),0,112); R.post(circle(150*x,48,18,8)); R.lamp(200*x,-280,160); R.candle(110*x,290)
    R.spot(-150,-160); R.spot(150,-80); R.spot(-150,80); R.spot(0,0,True); R.spot(150,180); R.item(-190,286)
def niches(R):          # a diamond with four chambers in its corners
    R.add(circle(0,0,318,4,0),0,152)
    for x in (-1,1):
        for y in (-1,1): R.add(rect(130*x,130*y,290*x,290*y),8,104,ft=R.floor2,riser=R.t['step'],l=R.l-24); R.spot(230*x,230*y); (R.candle if x==y else R.decor)(266*x,266*y)
    R.post(circle(0,0,40,8)); R.lamp(0,64,220); R.spot(-120,0,True); R.item(180,262)
def bridge(R):          # a bridge over a trench
    R.add(rect(-312,-312,312,312),0,144); R.add(rect(-312,-152,312,152),-24,144,ft=R.t['liquid'],hurt=R.t['hurt'],riser=R.t['edge'],l=R.l+16)
    R.add(rect(-56,-152,56,152),0,144,ft=R.floor2,riser=R.t['edge']); 
    for x in (-1,1): R.add(rect(312*x,-64,176*x,64),0,144,ft=R.floor2,riser=R.t['edge']); R.add(rect(176*x,-40,56*x,40),0,144,ft=R.floor2,riser=R.t['edge']); R.lamp(200*x,-260*x,190); R.post(rect(260*x,240*x-20,300*x,240*x+20))
    R.spot(-180,240); R.spot(180,-200); R.spot(100,230); R.spot(-240,-230); R.spot(0,0,True); R.item(-284,-284); R.item(284,284)
ONE=[well,cross,columns,library,pyramid,cave,cells,ledge,chapel,niches,bridge]

# ---- four cells
def colosseum(R):
    R.add(circle(0,0,724,16),0,232,ct='F_SKY1'); R.add(circle(0,0,560,16),-16,232,ct='F_SKY1',riser=R.t['step'],ft=R.floor2); R.add(circle(0,0,420,16),-32,232,ct='F_SKY1',riser=R.t['step'],ft='FLAT10')
    for i in range(8):
        a=2*math.pi*(i+.5)/8; x,y=math.cos(a),math.sin(a); R.post(circle(490*x,490*y,36,8))
        if i%2: R.lamp(440*x,440*y,230)
    for i in range(10): a=2*math.pi*i/10+.2; R.spot(330*math.cos(a),330*math.sin(a))
    R.spot(0,0,True); R.spot(-160,120,True); R.spot(160,-120,True); R.item(0,660); R.item(0,-660); R.item(-660,0); R.mess(100,60); R.mess(-200,-190)
def nave(R):
    R.add(rect(-560,-724,560,724),0,232); R.add(rect(-220,-724,220,724),-16,264,ft=R.floor2,riser=R.t['step'],w=R.w)
    for x in (-1,1):
        R.add(rect(560*x,-520,724*x,-312),0,144); R.add(rect(560*x,312,724*x,520),0,144); R.add(rect(560*x,-120,700*x,120),0,128,l=R.l-24); R.candle(680*x,0); R.spot(620*x,40)
        for y in (-600,-360,-120,120,360,600): R.post(rect(264*x-28,y-28,264*x+28,y+28))
        for y in (-480,0,480): R.lamp(320*x,y,210)
    R.add(rect(-120,-90,120,90),8,264,ft=R.t['ceils'][0],riser=R.t['altar']); R.candle(-100,70); R.candle(100,-70)
    for x,y in ((-440,-600),(440,-300),(-440,300),(440,600),(-120,-400),(120,400),(-120,250),(120,-250)): R.spot(x,y)
    R.spot(0,-560,True); R.spot(0,560,True); R.spot(0,170,True); R.item(-520,690); R.item(520,-690); R.item(0,0)
def lake(R):
    R.add(rect(-720,-720,720,720),0,208,ct='F_SKY1'); R.add(circle(0,0,600,12),-24,208,ct='F_SKY1',ft=R.t['liquid'],hurt=R.t['hurt'],riser=R.t['edge'],l=R.l+24)
    for a in range(4):
        x,y=[(1,0),(0,1),(-1,0),(0,-1)][a]; q=lambda u,v:(u*x-v*y,u*y+v*x)
        R.add(Polygon([q(150,-52),q(640,-52),q(640,52),q(150,52)]),0,208,ct='F_SKY1',ft=R.floor2,riser=R.t['edge']); X,Y=q(410,150); R.add(circle(X,Y,70,7),0,208,ct='F_SKY1',riser=R.t['edge']); (R.decor if a%2 else R.candle)(X,Y)
        X,Y=q(640,-560); R.lamp(X,Y,230); X,Y=q(400,0); R.spot(X,Y); X,Y=q(650,200); R.spot(X,Y); X,Y=q(650,-250); R.spot(X,Y)
    R.add(circle(0,0,210,12),8,208,ct='F_SKY1',riser=R.t['edge'],ft=R.floor); 
    for x,y in ((-1,-1),(1,1),(-1,1)): R.post(rect(110*x-20,110*y-20,110*x+20,110*y+20))
    R.spot(0,0,True); R.spot(650,650,True); R.spot(-650,-650,True); R.item(100,-100); R.item(-650,640); R.item(640,-650)
FOUR=[colosseum,nave,lake]
