"""Doom Zoom: Draco on the bar breathes fire: she draws back, her head comes up to the right, and out it goes. A little higher than her other pictures (130 x 104, the
lower 72 are theirs). breathe.py outdir [graphicsdir]"""
import sys, os; OUT = sys.argv[1]; G_ = sys.argv[2] if len(sys.argv) > 2 else None; sys.argv = ['x']; sys.path.insert(0, '/home/claude/uz/sculpt'); import hudreel as R; from hud import *; import hud, draco as D
TOP = 32; T = 2*np.pi; os.makedirs(OUT, exist_ok=True)
def up_(i, lift, up, jaw, size, gaze=.3): R.lady(*((R.go(14)[0]-7, R.go(14)[1])), amp=.7, ph=T*i/6, shut=False, jaw=jaw, lift=lift, up=up, gaze=gaze, size=size)
F = dict(F0=lambda: up_(0, 1., -.10, 8, 1.85), F1=lambda: up_(1, 6.5, .30, 26, 1.95), F2=lambda: up_(2, 11., .62, 58, 2.1), F3=lambda: up_(3, 11.8, .58, 64, 2.12), F4=lambda: up_(4, 10.8, .64, 56, 2.1), F5=lambda: up_(5, 5., .25, 18, 1.92))
ONLY = os.environ.get('ONLY', '').split()
if not G_:
    for k, f in F.items():
        if ONLY and k not in ONLY: continue
        reset(); D.mats(); D.rng = np.random.default_rng(4); f(); w = 130*U*AX; c = V(65*U*AX, 0, (200-164+TOP/2)*U); cc = V((R0+130)*U*AX/2, 0, (200-164)*U); lamp(cc+V(-10, -16, 18), cc, 9000, 6, (1, .98, .93)); lamp(cc+V(12, -8, 14), cc, 2600, 5, (.85, .9, 1))
        shoot(f'{OUT}/{k}.png', c+V(0, -40, 3.), c, w, 650, round(432*(72+TOP)/72), 14, ambient=.22, tint=(.7, .75, .75)); classes(); s = bpy.context.scene; s.cycles.use_denoising = False; s.cycles.samples = 5; s.render.filepath = f'{OUT}/{k}_id.png'; bpy.ops.render.render(write_still=True); print('did', k, flush=True)
else:          # in the colours she has on the bar already, and her fire
    from PIL import Image; from scipy.ndimage import gaussian_filter as G2, label; import glob; H, W = 72+TOP, 130
    pal = np.unique(np.concatenate([(lambda a: a[a[..., 3] > 0][:, :3])(np.asarray(Image.open(f).convert('RGBA'))) for f in glob.glob(f'{G_}/GHLE[0-5].png')+glob.glob(f'{G_}/GHG5?.png')]), axis=0).astype(float); print(len(pal), 'colours'); mouth = np.array([(150, 20, 24), (196, 40, 36), (92, 10, 14), (226, 84, 60)], float); tot = 0
    for k in F:
        im = np.asarray(Image.open(f'{OUT}/{k}.png').convert('RGBA'), float)/255; im[..., :3] *= im[..., 3:]; q = np.stack([np.asarray(Image.fromarray(im[..., c].astype('f4')).resize((W, H), Image.BOX)) for c in range(4)], -1); al = q[..., 3]; c = q[..., :3]/np.maximum(al, .02)[..., None]; bl = np.stack([G2(c[..., n]*al, 1.)/np.maximum(G2(al, 1.), .02) for n in range(3)], -1); c = np.clip((c+(c-bl)*.9)*1.16, 0, 1)*255; m = al > .5
        ip = np.asarray(Image.open(f'{OUT}/{k}_id.png').convert('RGBA'), float)/255; fy, fx = ip.shape[0]//H, ip.shape[1]//W; z = ip[:H*fy, :W*fx].reshape(H, fy, W, fx, 4).transpose(0, 2, 1, 3, 4).reshape(H, W, -1, 4); CL = np.array([(1, 0, 0), (0, 1, 0), (0, 0, 1), (1, 1, 0), (0, 1, 1), (0, 0, 0), (1, 0, 1), (1, 1, 1)], float); lab = ((z[..., None, :3]-CL)**2).sum(-1).argmin(-1); cnt = np.stack([((lab == n) & (z[..., 3] > .5)).sum(-1) for n in range(8)], -1).astype(float); cnt[..., 4] *= 2.4; cnt[..., 5] *= 1.6; who = cnt.argmax(-1)
        P_ = np.vstack([pal, mouth]); o = np.zeros((H, W, 4), np.uint8); red = (c[..., 0] > 70) & (c[..., 1] < c[..., 0]*.45); d = ((c[..., None, :]-P_)**2).sum(-1); d[~red, len(pal):] = 1e9; d[red, :len(pal)] += 2500; o[..., :3] = P_[d.argmin(-1)]; o[..., 3] = m*255; L_, n_ = label(m & (who == 4), np.ones((3, 3))); big = max(range(1, n_+1), key=lambda n: (L_ == n).sum()) if n_ else 0
        if big: e = L_ == big; near = np.zeros_like(e); near[1:] |= e[:-1]; near[:-1] |= e[1:]; near[:, 1:] |= e[:, :-1]; near[:, :-1] |= e[:, 1:]; o[near & m & ~e & (who == 5), :3] = (24, 6, 4); o[e, :3] = (255, 246, 150)
        o[~m] = 0; Image.fromarray(o).save(f'{G_}/GHL{k}.png', optimize=True); tot += os.path.getsize(f'{G_}/GHL{k}.png')
    # a puff of it, eight pictures: white where it is young, then gold, then red, then only rags. Hard dots, no haze
    rs = np.random.default_rng(8); N = 24; yy, xx = np.mgrid[:N, :N]-(N-1)/2; COL = np.array([(255, 255, 240), (255, 244, 170), (255, 216, 84), (255, 168, 32), (236, 104, 14), (168, 48, 8), (86, 24, 10)], np.uint8)
    for v in range(3):
        no = np.stack([G2(rs.normal(size=(N, N)), s, mode='wrap') for s in (1.3, 2.4, 4)]); no = sum(a/a.std()*w for a, w in zip(no, (.35, .6, .3))); no -= no[6:18, 6:18].mean(); no /= no[4:20, 4:20].std()
        for i in range(8):
            t = i/7; r = np.hypot(xx, yy*1.0)/(4.5+6.*min(1, t*1.6)); f = 1-r+no*(.10+.20*t)-np.clip((np.hypot(xx, yy)-9.)/2.2, 0, 9); f -= .06+.75*max(0, t-.30); a = f > 0; heat = np.clip(.10+t*.86-f*.7, 0, .999); o = np.zeros((N, N, 4), np.uint8); o[..., :3] = COL[(heat*7).astype(int)]; o[..., 3] = a*255; o[~a] = 0; Image.fromarray(o).save(f'{G_}/GFLM{v}{i}.png', optimize=True); tot += os.path.getsize(f'{G_}/GFLM{v}{i}.png')
    print(tot, 'bytes')
