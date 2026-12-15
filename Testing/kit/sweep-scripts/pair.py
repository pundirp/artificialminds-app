import sys
from PIL import Image, ImageDraw
# python3 pair.py out.png width a.png b.png ...  (side by side, each scaled to width)
out, W = sys.argv[1], int(sys.argv[2]); ims = []
for f in sys.argv[3:]:
    im = Image.open(f).convert('RGB'); ims.append(im.resize((W, int(im.height * W / im.width))))
H = max(i.height for i in ims); sheet = Image.new('RGB', (W * len(ims) + 10 * (len(ims) - 1), H), 'red')
x = 0
for i in ims: sheet.paste(i, (x, 0)); x += W + 10
sheet.save(out)
