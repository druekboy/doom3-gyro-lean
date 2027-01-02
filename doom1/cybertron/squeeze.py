"""every picture of ours, without losing a dot, in fewer bytes. squeeze.py static-dir"""
import sys, glob, oxipng, os
S = sys.argv[1]; a = b = 0
for d in ('textures/glean', 'models/wh', 'graphics/glean', 'sprites/glean'):
    for f in glob.glob(f'{S}/{d}/**/*.png', recursive=True):
        q = open(f, 'rb').read(); r = oxipng.optimize_from_memory(q, level=5, strip=oxipng.StripChunks.none(), deflate=oxipng.Deflaters.zopfli(6) if len(q) < 60000 else oxipng.Deflaters.libdeflater(12)); a += len(q); b += min(len(q), len(r)); len(r) < len(q) and open(f, 'wb').write(r)
print(a, '->', b)
