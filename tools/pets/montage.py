# py montage.py out.png Name ...  -> front + 3/4 of each pet, one row each
import sys, os
from PIL import Image
out, names = sys.argv[1], sys.argv[2:]
T = 300
im = Image.new('RGB', (T * 3, T * len(names)), (40, 40, 40))
for r, n in enumerate(names):
    for c, v in enumerate(('front', 'q34', 'back')):
        p = f'out/{n}/render/view_{v}_ol.png'
        if os.path.exists(p):
            im.paste(Image.open(p).convert('RGB').crop((120, 120, 780, 780)).resize((T, T)), (c * T, r * T))
im.save(out)
