"""Doom Zoom: where her fire runs in every picture of the sword: along the blade itself, whichever way he holds it. Per picture: where the guard is on your screen (320 by 200, like
SwordAt), the way from there (as far as it would be if it did not go into the picture), and how quickly it goes into it (the depth at the point over the depth at the guard, less one).
swordfire.py points.json staticdir"""
import sys; AA = sys.argv; sys.argv = ['x']; from swing import *; sys.argv = AA
import json; PT = json.load(open(AA[1])); src = open('/home/claude/uz/sculpt/swordpack2.py').read(); exec(src[src.index('PICS ='):src.index('ch = lambda')]); rows = []; TW = math.tan(math.radians(39)); S = lambda q: np.array((.5+q[0]/q[1]/TW/2, .5-q[2]/q[1]/TW/2*16/9))
z = math.atan2(p_[0], -p_[1])-ROLL; Z_ = rz(z); th = np.array([math.cos(ROLL), math.sin(ROLL), 0]); FAT = np.eye(3)+.45*np.outer(th, th)
for k in PICS:
    t, T = place(k)[:2]
    if len(POSE.get(k, ())) > 4 or k in MIX: T = np.array(mathutils.Matrix.LocRotScale(*four(T@rz(TURN.get(k, 0))@Z_@FAT, t).decompose()))[:3, :3]          # (Blender can't shear: what it makes of it is what you see)
    a, b = (t+T@V(0, 0, z/40) for z in (62., 590.)); z0 = a[1]; off = ''
    if z0 < 1.5: f = (1.5-z0)/(b[1]-z0) if b[1] > 1.5 else 0; off = f'guard moved {f:.2f}'; a = a+(b-a)*max(f, 0); z0 = max(a[1], .5)
    d = (b-a)/z0; kz = d[1]; A = S(a); E = np.array((d[0]/TW/2, -d[2]/TW/2*16/9))+np.array((.5, .5))*kz; M = E-A*kz
    tip = A+M/(1+kz) if 1+kz > .05 else None; q = PT[k][-1]; print(k, A.round(3), M.round(3), round(float(kz), 2), 'tip off by', None if tip is None or not q[2] else (tip-q[:2]).round(3), off, 'fist', round(float(t[1]*40)))
    rows.append(f'{A[0]*427-53.5:.1f}, {A[1]*200:.1f}, {M[0]*427:.1f}, {M[1]*200:.1f}, {kz:.3f}, {z0*40:.0f}')
open(AA[2]+'/zscript/gyrolean_swordfire.zs', 'w').write('// made by sculpt/swordfire.py: where the fire runs in every picture of the sword. The guard (x, y), the way to the point, how fast it gets further off, and how far off the guard is\nextend class DoomPlayer\n{\n\tclearscope static double SwordRoot(int pic, int i)\n\t{\n\t\tstatic const double at[] = {\n'+',\n'.join('\t\t\t'+r for r in rows)+'\n\t\t};\n\t\treturn at[pic * 6 + i];\n\t}\n}\n')
