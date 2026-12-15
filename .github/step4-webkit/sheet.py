"""Contact sheet: for one device, every page's top (website | app [| app largest text]), scaled."""
import sys, os, glob
from PIL import Image, ImageDraw, ImageFont
D = os.environ.get('OUT', '/home/claude/step4/webkit/work/out/') + 'shots/top/'
dev, W, pages = sys.argv[1], int(sys.argv[2]), sys.argv[3].split(',')
out = sys.argv[4]
cells = []
for p in pages:
    row = []
    for k in ['d__web', 'd__app', 'xxxl__app']:
        f = f'{D}{p}__{dev}__{k}.png'
        if os.path.exists(f): row.append((k, Image.open(f).convert('RGB')))
    if row: cells.append((p, row))
ncol = max(len(r) for _, r in cells)
ims = [[(k, im.resize((W, int(im.height * W / im.width)))) for k, im in r] for _, r in cells]
H = max(im.height for r in ims for _, im in r)
sheet = Image.new('RGB', (ncol * (W + 8) + 60, len(ims) * (H + 8)), (200, 0, 0))
d = ImageDraw.Draw(sheet)
for i, ((p, _), r) in enumerate(zip(cells, ims)):
    d.text((4, i * (H + 8) + 4), p, fill='white')
    for j, (k, im) in enumerate(r):
        sheet.paste(im, (60 + j * (W + 8), i * (H + 8)))
sheet.save(out)
print(sheet.size)
