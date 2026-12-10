#!/usr/bin/env python3
"""Puts each app screenshot beside the mock's screenshot of the same screen and size: mock left, app right.

Usage: pairs.py <mock-dir> <app-dir> <out-dir>
Files are named <device>-<screen>.png in both folders (the UI tests and tools/mock-shots.mjs use the same names).
Each pair is scaled to one height, with a label over each half.
"""
import os, sys
from PIL import Image, ImageDraw

mock_dir, app_dir, out = sys.argv[1:4]
os.makedirs(out, exist_ok=True)
H = 1400
made = 0
for name in sorted(os.listdir(app_dir)):
    if not name.endswith(".png"):
        continue
    m = os.path.join(mock_dir, name)
    if not os.path.exists(m):
        continue
    a, b = Image.open(m).convert("RGB"), Image.open(os.path.join(app_dir, name)).convert("RGB")
    a = a.resize((round(a.width * H / a.height), H))
    b = b.resize((round(b.width * H / b.height), H))
    gap, top = 24, 56
    sheet = Image.new("RGB", (a.width + b.width + gap * 3, H + top + gap), "white")
    sheet.paste(a, (gap, top)); sheet.paste(b, (gap * 2 + a.width, top))
    d = ImageDraw.Draw(sheet)
    d.text((gap, 18), "mock  " + name, fill="black")
    d.text((gap * 2 + a.width, 18), "app  " + name, fill="black")
    d.rectangle([gap - 1, top - 1, gap + a.width, top + H], outline=(200, 200, 200))
    d.rectangle([gap * 2 + a.width - 1, top - 1, gap * 2 + a.width + b.width, top + H], outline=(200, 200, 200))
    sheet.save(os.path.join(out, name.replace(".png", "-pair.png")))
    made += 1
print(made, "pairs")
