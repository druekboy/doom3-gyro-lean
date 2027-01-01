"""Doom Zoom: the practice range, one room. Only Doom's own walls. range.py staticdir"""
import sys, struct; OUT = sys.argv[1]; V, Ld, Sd, Se = [], [], [], []
def vx(p):
    if p not in V: V.append(p)
    return V.index(p)
def sector(fl, ce, ft, ct, light, tag=0): Se.append(f'heightfloor = {fl}; heightceiling = {ce}; texturefloor = "{ft}"; textureceiling = "{ct}"; lightlevel = {light}; id = {tag};'); return len(Se)-1
def side(s, **k): Sd.append(f'sector = {s};'+''.join(f' {a} = "{b}";' for a, b in k.items())); return len(Sd)-1
def line(a, b, f, bk=None, extra=''): Ld.append(f'v1 = {vx(a)}; v2 = {vx(b)}; sidefront = {f};'+(f' sideback = {bk}; twosided = true;' if bk is not None else ' blocking = true;')+extra)
room = sector(0, 448, 'FLOOR4_8', 'CEIL5_1', 192)
def ring(x0, y0, x1, y1): return [((x0, y0), (x0, y1)), ((x0, y1), (x1, y1)), ((x1, y1), (x1, y0)), ((x1, y0), (x0, y0))]
X, Y = 1100, 880
W = 1900          # further to the west: walls to run along
for a, b in ring(-W, -Y, X, Y): line(a, b, side(room, texturemiddle='STARTAN3'), extra=' dontpegbottom = true;')
def island(x0, y0, x1, y1, h, top='FLAT20', wall='BROWN1', light=208, front=None, tag=0):
    s = sector(h, 448, top, 'CEIL5_1', light, tag)
    for i, (a, b) in enumerate(ring(x0, y0, x1, y1)): line(b, a, side(room, texturebottom=front if front and i == 1 else wall), side(s), (f' id = {tag};' if front and i == 1 else ''))
# to pull yourself up on, each higher than the last one
for i, (x0, x1, h) in enumerate(((-1000, -660, 88), (-580, -240, 160), (-160, 180, 240), (260, 600, 320))): island(x0, 560, x1, 860, h, 'FLAT20', 'STONE2')
# to go round, and to pull yourself to
for x, y in ((-420, -200), (300, -200), (-60, 240)): island(x-36, y-36, x+36, y+36, 440, 'FLAT23', 'COMPTALL' if 0 else 'METAL1' if 0 else 'STONE3')
# the one who throws stands up here, behind you when you look at the others
island(-1080, -160, -960, 160, 56, 'FLAT23', 'STONE3')
# two long walls, to run along and to bounce off, one and then the other; and at the end of them something that is too high for any jump
for x in (-1700, -1440): island(x-10, -640, x+10, 560, 440, 'FLAT23', 'STONE2')
island(-1690, 620, -1450, 820, 250, 'FLAT20', 'STONE2')
island(-1400, -700, -1180, -560, 120, 'FLAT20', 'STONE2')
# edges to throw yourself off, left and right in turn, in the lane behind the long walls
for x0, x1, y0, y1 in ((-1890, -1850, -600, -360), (-1752, -1712, -420, -60), (-1890, -1850, -120, 240), (-1752, -1712, 180, 540)): island(x0, y0, x1, y1, 440, 'FLAT23', 'STONE3')
# the switches
for i in range(8): x = -700+200*i; island(x-32, -872, x+32, -852, 96, 'FLAT23', 'STARTAN3', 224, 'SW1STRTN', 11+i)
t = 'namespace = "zdoom";\n'+''.join(f'vertex {{ x = {a:.1f}; y = {b:.1f}; }}\n' for a, b in V)+''.join(f'linedef {{ {l} }}\n' for l in Ld)+''.join(f'sidedef {{ {s} }}\n' for s in Sd)+''.join(f'sector {{ {s} }}\n' for s in Se)
t += 'thing { x = -500.0; y = -520.0; angle = 0; type = 1; skill1 = true; skill2 = true; skill3 = true; skill4 = true; skill5 = true; single = true; }\n'
L = [('GLRANGE', b''), ('TEXTMAP', t.encode()), ('ENDMAP', b'')]; data = b''; dire = b''; off = 12
for n, d in L: dire += struct.pack('<ii8s', off+len(data), len(d), n.encode()); data += d
open(f'{OUT}/maps/glrange.wad', 'wb').write(b'PWAD'+struct.pack('<ii', len(L), 12+len(data))+data+dire); print(len(Ld), 'lines', len(Se), 'sectors')
