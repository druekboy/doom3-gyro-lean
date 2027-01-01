"""The sword as Draco hands it over: upright, seen from all sides. gift.py outdir [staticdir]  (QUICK=n: only the n-th)"""
import sys, os; A0=sys.argv[:]
sys.path.insert(0,'/home/claude/uz/sculpt'); sys.argv=[A0[0],A0[1]]
from swordlies import *; import swordlies, handrig
N=16
def up(a):
    U=V(math.cos(a),math.sin(a),0); D=V(0,0,1); S=np.cross(U,D); c,n=math.cos(handrig.ROLL),math.sin(handrig.ROLL)
    hand=np.stack([V(-n,c,0),V(-c,-n,0),V(0,0,1)],1); world=np.stack([S,U,D],1)
    if np.linalg.det(hand)*np.linalg.det(world)<0: world[:,0]*=-1
    return world@hand.T
def one(i):
    reset(); h=Hand(up(2*math.pi*i/N)); dead(h,False); h.grip(); h.blade(0); lights(1.2); m=h.W(V(0,0,55)); m=(0,0,float(m[2])); shoot(f"{A0[1]}/g{i:02d}.png",(0,-16,m[2]+1.2),m,14.5,640,960,24,ambient=.55,tint=(.55,.52,.5))
q=int(os.environ.get('QUICK',-1))
for i in ([q] if q>=0 else range(N)): one(i)
