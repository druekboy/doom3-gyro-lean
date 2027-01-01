#!/usr/bin/env python3
"""Doom Zoom: what your feet sound like where the arcade is: no boots, notes. And what they sound like on a wall everywhere else. move_sounds.py outdir
Five of each, D E F# A B: gyrolean_feet.zs plays them higher and higher, an octave at a time, for as long as you go from wall to wall"""
import sys,os; A=sys.argv[:]; src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'make_sounds.py')).read(); exec(src[:src.index('# 1 PUNCH')]); exec(src[src.index('def punch'):src.index("# the trill, with")])
def soft(g,t,d): return (.62*np.sin(2*np.pi*g*t)+.30*(2*np.abs(saw(2*np.pi*g*t))-1)+.10*crush(square(2*np.pi*g*2*t,.5),3,4))*np.minimum(t/.004,1)*np.exp(-t/d)
def echo(x,s,n=2,by=.34): return mix((0,x),*[(s*(k+1),x*by**(k+1)) for k in range(n)])
def feet(i): g=f(i); t=T(.17); return echo(soft(g,t,.055)+.25*soft(g*2,t,.025),.085,2,.26)
def grab(i):          # your hand on glass: it rings
    g=f(i)*2; t=T(.75); return mix((0,sum(a*np.sin(2*np.pi*g*h*t+.35*np.sin(2*np.pi*6*t)*(h==1))*np.exp(-t/d) for h,a,d in ((1,.7,.26),(2,.34,.16),(3,.2,.08),(5.02,.10,.04)))),(0,.28*crush(square(2*np.pi*g*T(.12),.25),3,4)*np.exp(-T(.12)/.03)),(0,.35*kick(T(.12),190,70,.03)))
def leap(i):          # two notes up, and a tail that goes on upwards
    a,b,c=f(i)*2,f(i)*2*2**(7/12),f(i)*4; e=T(.24); up=2*np.pi*np.cumsum(c*(1+.06*np.clip(e/.12,0,1)))/R
    return mix((0,.5*crush(square(2*np.pi*a*T(.05),.25),3,4)),(.045,.5*crush(square(2*np.pi*b*T(.05),.25),3,4)),(.09,.5*crush(square(up,.25),3,4)*np.exp(-e/.07)),(.09,.35*np.sin(up)*np.exp(-e/.1)),(0,.30*chipnoise(.16,2500,9000,.1)*np.exp(-T(.16)/.06)))
def corner(i):        # higher: a run of five, and it sparkles
    q=[f(0)*2*2**((12*((i+k)//5)+[0,2,4,7,9][(i+k)%5])/12) for k in (0,2,4,5,7)]; parts=[(k*.042,.46*crush(square(2*np.pi*g*T(.05 if k<4 else .4),.25),3,4)*(np.exp(-T(.4)/.11) if k==4 else 1)) for k,g in enumerate(q)]
    return mix(*parts,*[(.20+.05*k,.16*np.sin(2*np.pi*q[-1]*(2 if k%2 else 1.5)*T(.2))*np.exp(-T(.2)/.04)) for k in range(5)],(0,.6*kick(T(.2),260,60,.05)))
def jump(): t=T(.19); return .55*crush(square(glide(t,f(0),f(3)*1.02,.05),.25),3,4)*np.exp(-t/.075)+.3*np.sin(glide(t,f(0)*2,f(3)*2,.05))*np.exp(-t/.06)
def land(): t=T(.2); return .8*np.sin(glide(t,f(0),f(0)/2,.018))*np.exp(-t/.05)+.25*crush(square(2*np.pi*f(0)*t,.5),3,4)*np.exp(-t/.03)+.25*kick(t,160,60,.04)
def slide():          # down the scale and under it a glide
    n=[f(5)*2,f(4)*2,f(3)*2,f(2)*2,f(1)*2,f(0)*2]; return mix(*[(k*.036,(.42-.04*k)*crush(square(2*np.pi*g*T(.045),.125),3,4)*np.exp(-T(.045)/.03)) for k,g in enumerate(n)],(0,.25*chipnoise(.34,6000,1400,.12)*np.exp(-T(.34)/.09)))
def bend():           # round a curve: it leans with you, D to A and back
    t=T(.5); u=t/.5; g=f(0)*2*2**(7/12*np.sin(np.pi*u)); return (.35*crush(square(2*np.pi*np.cumsum(g)/R,.25+.2*np.sin(np.pi*u)),3,4)+.3*np.sin(2*np.pi*np.cumsum(g)/R))*np.sin(np.pi*u)**.7
def snake(): return mix(*[(k*.05,(.3+.05*k)*crush(square(2*np.pi*f(i)*o*T(.06 if k<7 else .3),.25),3,4)*(np.exp(-T(.3)/.09) if k==7 else 1)) for k,(i,o) in enumerate(((0,2),(2,2),(1,2),(3,2),(2,2),(4,2),(3,2),(5,2)))])
def boot(i): t=T(.24); return .95*kick(t,215+9*(i%3),50+3*(i%2),.085)+.75*click(t)+.22*filt(noise(t),'band',(700+120*i,2600))*np.exp(-t/.018)
if __name__=='__main__':
    for i in range(5): save(f'afeet{i+1}',feet(i),.42,.6); save(f'agrab{i+1}',grab(i),.62,.7); save(f'aleap{i+1}',leap(i),.58,.8); save(f'acorner{i+1}',corner(i),.72,.9); save(f'boot{i+1}',boot(i),.62,.3)
    save('ajump',jump(),.5,.8); save('aland',land(),.5,.8); save('aslide',slide(),.48,.8); save('abend',bend(),.42,.8); save('asnake',snake(),.66,.9)
