import numpy as np, glob, os, sys; from PIL import Image; sys.path.insert(0,'/tmp/rg'); from wad import sheet, pic
I=[('marine',pic('PLAYA1'))]+[(os.path.basename(f)[:-4],Image.fromarray(np.clip(np.load(f),0,255).astype('uint8'))) for f in sorted(glob.glob('/tmp/cy/r/*.npy')) if f[-5] in '01']
sheet(I,'/tmp/c.png',10,3)
