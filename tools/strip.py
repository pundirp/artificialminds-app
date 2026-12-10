#!/usr/bin/env python3
"""Puts numbered frames side by side: strip.py <dir> <prefix> <out.png>, e.g. iphone-12-handover -> one strip."""
import os, sys
from PIL import Image
d, prefix, out = sys.argv[1:4]
names = sorted(n for n in os.listdir(d) if n.startswith(prefix) and n.endswith(".png"))
if not names: sys.exit("no frames for " + prefix)
H = 900
ims = [Image.open(os.path.join(d, n)).convert("RGB") for n in names]
ims = [i.resize((round(i.width * H / i.height), H)) for i in ims]
sheet = Image.new("RGB", (sum(i.width for i in ims) + 8 * (len(ims) - 1), H), "white")
x = 0
for i in ims: sheet.paste(i, (x, 0)); x += i.width + 8
sheet.save(out); print(len(ims), "frames")
