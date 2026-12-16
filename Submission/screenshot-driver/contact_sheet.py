#!/usr/bin/env python3
"""Build the contact sheet of the composed App Store screenshots, for the owner's review.

Usage: contact_sheet.py KIT_SCREENSHOTS PAGES_DIR

Reads app-store/<shape>/NN.png and alternatives/<B|C>/<shape>/NN.png under KIT_SCREENSHOTS (written by compose.py) and
writes, beside them:
  contact-sheet.html   one self-contained light page: every picture inlined as a reduced JPEG, the site's own Charis SIL
                       inlined as woff2 (SIL Open Font License), no script, no link to anything outside the file
  contact-sheet.png    the same sheet as one picture
"""
import base64
import io
import os
import sys

from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from compose import HEADLINES, SHAPES  # noqa: E402

INK, SOFT, RED, PAPER, RULE = "#111111", "#666666", "#c3261c", "#ffffff", "#dddddd"
SHAPE_TITLES = {"iphone-6.3": "iPhone, 1206 x 2622", "ipad-13": "iPad 13 inch, 2064 x 2752"}
TREATMENTS = {
    "A": "A. Headline above, ranged left; the screen below runs off the foot of the page (the set above)",
    "B": "B. Title page: headline centred, the whole screen below with white all round",
    "C": "C. Plate and caption: the whole screen above, the headline below in italic",
}


def charis(pages):
    out = {}
    for name in sorted(os.listdir(pages)):
        if name.endswith(".woff2"):
            t = TTFont(os.path.join(pages, name))
            if t["name"].getDebugName(1) == "Charis SIL":
                style = t["name"].getDebugName(2)
                with open(os.path.join(pages, name), "rb") as f:
                    woff2 = f.read()
                t.flavor = None
                buf = io.BytesIO()
                t.save(buf)
                out[style] = (woff2, buf.getvalue())
    return out


def thumb(path, width):
    im = Image.open(path).convert("RGB")
    return im.resize((width, round(im.height * width / im.width)), Image.LANCZOS)


def b64jpeg(im):
    buf = io.BytesIO()
    im.save(buf, "JPEG", quality=86, optimize=True)
    return base64.b64encode(buf.getvalue()).decode()


def groups(kit):
    """Rows of the sheet in order: the sixteen in order, then the alternatives for 1 to 3."""
    rows = []
    for shape in SHAPES:
        rows.append((f"The set, {SHAPE_TITLES[shape]}", [
            (os.path.join(kit, "app-store", shape, f"{i + 1:02d}.png"), f"{i + 1}. {HEADLINES[i]}") for i in range(8)]))
    for t in "BC":
        for shape in SHAPES:
            rows.append((f"Alternative {TREATMENTS[t]}, {SHAPE_TITLES[shape]}", [
                (os.path.join(kit, "alternatives", t, shape, f"{i + 1:02d}.png"), f"{i + 1}. {HEADLINES[i]}")
                for i in range(3)]))
    return rows


def html(kit, fonts):
    css_fonts = "".join(
        f"@font-face{{font-family:'Charis SIL';font-style:{'italic' if s == 'Italic' else 'normal'};"
        f"font-weight:{700 if s == 'Bold' else 400};src:url(data:font/woff2;base64,{base64.b64encode(w).decode()}) format('woff2');}}"
        for s, (w, _) in fonts.items())
    parts = [
        "<!DOCTYPE html><html lang=\"en\"><head><meta charset=\"utf-8\">",
        "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">",
        "<meta name=\"color-scheme\" content=\"light\">",
        "<title>Artificial Minds 1.0: App Store screenshots, contact sheet</title><style>",
        css_fonts,
        f"html{{background:{PAPER};color:{INK}}}body{{margin:48px auto;max-width:1500px;padding:0 32px;"
        "font-family:'Charis SIL',Georgia,serif;font-size:17px;line-height:1.45}",
        f"h1{{font-weight:400;font-size:34px;margin:0 0 8px}}h2{{font-weight:400;font-size:21px;margin:48px 0 16px;"
        f"padding-top:14px;border-top:1px solid {RULE}}}.rule{{width:60px;height:4px;background:{RED};margin:0 0 18px}}",
        f"p{{max-width:760px;color:{SOFT};margin:6px 0}}.row{{display:flex;flex-wrap:wrap;gap:18px}}",
        "figure{margin:0;width:170px}figure.wide{width:200px}",
        f"img{{display:block;width:100%;height:auto;outline:1px solid {RULE}}}",
        f"figcaption{{font-size:13px;line-height:1.35;color:{SOFT};margin-top:6px}}",
        "</style></head><body>",
        "<div class=\"rule\"></div><h1>Artificial Minds 1.0: App Store screenshots</h1>",
        "<p>Contact sheet for the owner's review. Sixteen pictures in the order they would be uploaded: eight for iPhone, "
        "eight for iPad. Each one is a real screen of the app from a Release build of main, with one approved headline set in "
        "Charis SIL. Below the set are two other treatments of the first three, to choose from. Nothing has been uploaded.</p>",
    ]
    for title, items in groups(kit):
        parts.append(f"<h2>{title}</h2><div class=\"row\">")
        for path, cap in items:
            wide = "ipad" in path
            im = thumb(path, 400 if wide else 340)
            parts.append(f"<figure{' class=\"wide\"' if wide else ''}><img alt=\"{cap}\" src=\"data:image/jpeg;base64,"
                         f"{b64jpeg(im)}\"><figcaption>{cap}</figcaption></figure>")
        parts.append("</div>")
    parts.append("</body></html>")
    return "\n".join(parts)


def png(kit, fonts):
    regular = fonts["Regular"][1]
    f_title = ImageFont.truetype(io.BytesIO(regular), 44, layout_engine=ImageFont.Layout.RAQM)
    f_head = ImageFont.truetype(io.BytesIO(regular), 28, layout_engine=ImageFont.Layout.RAQM)
    f_cap = ImageFont.truetype(io.BytesIO(regular), 18, layout_engine=ImageFont.Layout.RAQM)
    W, M, G = 2400, 60, 24
    rows = groups(kit)
    layout, y = [], 170
    for title, items in rows:
        wide = "ipad" in items[0][0]
        tw = 262 if wide else 255
        thumbs = [(thumb(p, tw), cap) for p, cap in items]
        h = max(t.height for t, _ in thumbs)
        layout.append((title, thumbs, y))
        y += 60 + h + 80
    sheet = Image.new("RGB", (W, y + 20), PAPER)
    d = ImageDraw.Draw(sheet)
    d.rectangle([M, 60, M + 80, 65], fill=RED)
    d.text((M, 84), "Artificial Minds 1.0: App Store screenshots, contact sheet", font=f_title, fill=INK)
    for title, thumbs, y in layout:
        d.line([M, y, W - M, y], fill=RULE, width=2)
        d.text((M, y + 14), title, font=f_head, fill=INK)
        x = M
        for t, cap in thumbs:
            sheet.paste(t, (x, y + 60))
            d.rectangle([x - 1, y + 59, x + t.width, y + 60 + t.height], outline=RULE)
            d.text((x, y + 66 + t.height), cap.split(".")[0], font=f_cap, fill=INK)
            x += t.width + G
    return sheet


def main(kit, pages):
    fonts = charis(pages)
    with open(os.path.join(kit, "contact-sheet.html"), "w") as f:
        f.write(html(kit, fonts))
    png(kit, fonts).save(os.path.join(kit, "contact-sheet.png"), "PNG", optimize=True)
    for n in ("contact-sheet.html", "contact-sheet.png"):
        print(n, os.path.getsize(os.path.join(kit, n)))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
