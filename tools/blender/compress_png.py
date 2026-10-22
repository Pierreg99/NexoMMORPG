"""Compress preview PNGs in place to stay below ~300 KB: pngquant if available, else Pillow quantize."""
import os
import shutil
import subprocess
import sys

LIMIT = 300_000
d = sys.argv[1]
for name in sorted(os.listdir(d)):
    p = os.path.join(d, name)
    if not name.endswith('.png') or os.path.getsize(p) <= LIMIT:
        continue
    if shutil.which('pngquant'):
        subprocess.run(['pngquant', '--quality', '65-95', '--speed', '1', '--strip', '--force', '--output', p, p], check=False)
    if os.path.getsize(p) > LIMIT:
        from PIL import Image
        im = Image.open(p).convert('RGB')
        im.quantize(colors=256, dither=Image.Dither.FLOYDSTEINBERG).save(p, optimize=True)
    print(f'[nexo] compressed {name}: {os.path.getsize(p) // 1024} KB')
