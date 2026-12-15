"""Every PNG under the folder: JPEG quality 82, at most 1200 px wide (the artifacts stay small)."""
import sys, os
from PIL import Image
n = 0
for root, _, files in os.walk(sys.argv[1]):
    for f in files:
        if not f.endswith('.png'):
            continue
        p = os.path.join(root, f)
        try:
            im = Image.open(p).convert('RGB')
            if im.width > 1200:
                im = im.resize((1200, round(im.height * 1200 / im.width)), Image.LANCZOS)
            im.save(p[:-4] + '.jpg', quality=82)
            os.remove(p)
            n += 1
        except Exception as e:
            print('skip', p, e)
print('shrunk', n)
