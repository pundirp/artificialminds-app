#!/usr/bin/env python3
"""Compose the captioned App Store screenshots from real screens of the app.

Usage: compose.py KIT_SCREENSHOTS PAGES_DIR

KIT_SCREENSHOTS is Submission/screenshots. The plain screens come from its folders plain/<slot> and sources/<slot>, which
the workflow store-screenshots.yml fills from a Release build of main. PAGES_DIR is the app's Pages/ folder, where the
site's fonts ship as woff2 under the SIL Open Font License; the headlines are set in Charis SIL from there.

Writes, under KIT_SCREENSHOTS:
  app-store/iphone-6.3/NN.png   1206 x 2622, eight files, the set for App Store Connect (treatment A)
  app-store/ipad-13/NN.png      2064 x 2752, eight files
  alternatives/<B|C>/<shape>/NN.png   two other treatments of screenshots 1 to 3, for the owner to choose
  app-store/CHECK.md            pixel size, PNG colour type, alpha, bytes, and which screen each one shows

Every picture is white paper, one approved headline in black with a short red rule, and one real screen of the app,
scaled and cropped but never redrawn. No device frame, no gradient, no tilt, no other words. Runs on Linux with
Pillow (with libraqm for kerning) and fontTools; no macOS runner is needed.
"""
import io
import os
import sys

from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw, ImageFont

PAPER = (255, 255, 255)
INK = (17, 17, 17)          # the site's --ink, #111111
RED = (195, 38, 28)         # the site's --accent, #c3261c
HAIR = (214, 214, 214)      # a hairline round the screen, close to the app's own rules

SHAPES = {
    "iphone-6.3": {"size": (1206, 2622), "slot": "iphone-dynamic-island-medium"},
    "ipad-13": {"size": (2064, 2752), "slot": "ipad-13-inch"},
}

# The approved sequence and headlines (brief, section 4). The words are the owner's: do not edit them here.
HEADLINES = [
    "Getting to know the new minds among us.",
    "A murder mystery. A lesson in AI.",
    "Can an artificial mind quiet a human one?",
    "Try the experiment yourself.",
    "A toddler walks into a machine learning class.",
    "Ninety-nine pictures. Seven artificial minds.",
    "What happens when AI gets it wrong?",
    "Follow the evidence.",
]

# Which real screen each one shows, per shape: (folder, file, crop top as a fraction of the screen height).
# The crop only decides where the screen starts; the screen keeps its full width and runs off the foot of the page.
SCREENS = {
    "iphone-6.3": [
        ("sources", "21-home", 0.0),
        ("sources", "22-finch-cover", 0.0),
        ("plain", "04-gallery", 0.0),
        ("sources", "31-light-column", 0.0),
        ("sources", "24-toddler-cover", 0.0),
        ("sources", "35-work-lichen", 0.0),
        ("sources", "26-law-cover", 0.0),
        ("sources", "28-lora-adapters", 0.0),
    ],
    "ipad-13": [
        ("sources", "21-home", 0.0),
        ("sources", "22-finch-cover", 0.0),
        ("sources", "34-collection", 0.0),
        ("sources", "31-light-column", 0.0),
        ("sources", "25-toddler-chapter", 0.0),
        ("sources", "35-work-lichen", 0.0),
        ("sources", "26-law-cover", 0.0),
        ("sources", "28-lora-adapters", 0.0),
    ],
}
# A screen chosen in SCREENS that the run did not take falls back to the first of these that exists.
FALLBACKS = {
    "22-finch-cover": ["23-finch-chapter"],
    "30-light": ["31-light-column", "32-quiz", "plain/08-experiments"],
    "24-toddler-cover": ["25-toddler-chapter"],
    "35-work-lichen": ["36-work-window", "plain/05-viewer"],
    "26-law-cover": ["plain/03-reader"],
    "28-lora-adapters": ["29-lora-adapters-more", "27-law-sources"],
}

MAX_BYTES = 10 * 1024 * 1024


def fonts(pages):
    """Charis SIL from the bundled pages, found by its own name table, as in-memory TrueType files."""
    found = {}
    for name in sorted(os.listdir(pages)):
        if not name.endswith(".woff2"):
            continue
        t = TTFont(os.path.join(pages, name))
        family, style = t["name"].getDebugName(1), t["name"].getDebugName(2)
        if family == "Charis SIL":
            t.flavor = None
            buf = io.BytesIO()
            t.save(buf)
            found[style] = buf.getvalue()
    missing = {"Regular", "Italic"} - set(found)
    if missing:
        sys.exit(f"Charis SIL {missing} not found in {pages}")
    return found


def face(data, px):
    return ImageFont.truetype(io.BytesIO(data), px, layout_engine=ImageFont.Layout.RAQM)


def wrap(draw, text, font, width):
    """Breaks the headline into lines no wider than width, as evenly as the words allow."""
    words = text.split()
    best = None
    n = len(words)
    for lines in range(1, 5):
        # try every split into `lines` lines, keep the one whose longest line is shortest
        def splits(start, k):
            if k == 1:
                yield [words[start:]]
                return
            for i in range(start + 1, n - k + 2):
                for rest in splits(i, k - 1):
                    yield [words[start:i]] + rest
        for cand in splits(0, lines):
            texts = [" ".join(c) for c in cand]
            widths = [draw.textlength(t, font=font) for t in texts]
            if max(widths) > width:
                continue
            score = max(widths) - min(widths)
            if best is None or score < best[0]:
                best = (score, texts)
        if best:
            return best[1]
    return [text]


def load_screen(kit, shape, folder, name):
    slot = SHAPES[shape]["slot"]
    for cand in [f"{folder}/{name}"] + [c if "/" in c else f"sources/{c}" for c in FALLBACKS.get(name, [])]:
        path = os.path.join(kit, cand.split("/")[0], slot, cand.split("/")[1] + ".png")
        if os.path.exists(path):
            return Image.open(path).convert("RGB"), cand
    sys.exit(f"{shape}: no screen for {folder}/{name} or its fallbacks")


def rounded_mask(size, radius, bottom=True):
    m = Image.new("L", size, 0)
    d = ImageDraw.Draw(m)
    w, h = size
    d.rounded_rectangle([0, 0, w - 1, h - 1 + (0 if bottom else radius * 2)], radius=radius, fill=255)
    return m


def place_screen(canvas, screen, box, radius, crop_top=0.0, bleed=True):
    """Scales the real screen to box width, crops from crop_top, and lays it on the paper with a hairline."""
    x, y, w, h_avail = box
    scale = w / screen.width
    shot = screen.resize((w, round(screen.height * scale)), Image.LANCZOS)
    top = round(shot.height * crop_top)
    h = min(shot.height - top, h_avail)
    shot = shot.crop((0, top, w, top + h))
    closed = not bleed  # a screen shown whole gets four round corners; one that runs off the page keeps square feet
    mask = rounded_mask((w, h), radius, bottom=closed)
    # the hairline: a slightly larger rounded shape under the screen
    hair = Image.new("RGB", (w + 4, h + 4), HAIR)
    canvas.paste(hair, (x - 2, y - 2), rounded_mask((w + 4, h + 4), radius + 2, bottom=closed))
    canvas.paste(shot, (x, y), mask)
    return y + h


def compose(shape, i, headline, screen, crop_top, treatment, F):
    W, H = SHAPES[shape]["size"]
    ipad = shape.startswith("ipad")
    c = Image.new("RGB", (W, H), PAPER)
    d = ImageDraw.Draw(c)
    if treatment == "A":
        # Headline at the head of the page, ranged left under a short red rule; the screen below, running off the foot.
        m = 170 if ipad else 104
        px = 124 if ipad else 92
        font = face(F["Regular"], px)
        lines = wrap(d, headline, font, W - 2 * m)
        y = 210 if ipad else 200
        d.rectangle([m, y, m + (150 if ipad else 110), y + (9 if ipad else 7)], fill=RED)
        y += 70 if ipad else 58
        lh = round(px * 1.16)
        for line in lines:
            d.text((m, y), line, font=font, fill=INK, anchor="la")
            y += lh
        top = y + (120 if ipad else 96)
        place_screen(c, screen, (m, top, W - 2 * m, H - top), 44 if ipad else 62, crop_top)
    elif treatment == "B":
        # A title page: the headline centred, the whole screen below it, smaller, with white all round.
        px = 112 if ipad else 84
        font = face(F["Regular"], px)
        lines = wrap(d, headline, font, W - (2 * 260 if ipad else 2 * 120))
        y = 230 if ipad else 210
        rw = 120 if ipad else 90
        d.rectangle([W // 2 - rw // 2, y, W // 2 + rw // 2, y + (8 if ipad else 6)], fill=RED)
        y += 64 if ipad else 52
        lh = round(px * 1.18)
        for line in lines:
            d.text((W // 2, y), line, font=font, fill=INK, anchor="ma")
            y += lh
        top = y + (110 if ipad else 90)
        bottom_margin = 170 if ipad else 150
        h = H - top - bottom_margin
        w = round(screen.width * h / screen.height)
        place_screen(c, screen, ((W - w) // 2, top, w, h), 40 if ipad else 52, 0.0, bleed=False)
    else:
        # A plate with its caption: the screen above with white all round, the headline set below in italic.
        px = 104 if ipad else 80
        font = face(F["Italic"], px)
        lines = wrap(d, headline, font, W - (2 * 220 if ipad else 2 * 110))
        lh = round(px * 1.18)
        caption_h = len(lines) * lh
        foot = 190 if ipad else 170
        top = 170 if ipad else 150
        gap = 150 if ipad else 120
        h = H - top - gap - caption_h - foot
        w = round(screen.width * h / screen.height)
        bottom = place_screen(c, screen, ((W - w) // 2, top, w, h), 40 if ipad else 52, 0.0, bleed=False)
        y = bottom + gap // 2 - 4
        rw = 120 if ipad else 90
        d.rectangle([W // 2 - rw // 2, y, W // 2 + rw // 2, y + (8 if ipad else 6)], fill=RED)
        y += gap // 2 + 4
        for line in lines:
            d.text((W // 2, y), line, font=font, fill=INK, anchor="ma")
            y += lh
    return c


def save(img, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.convert("RGB").save(path, "PNG", optimize=True)
    with open(path, "rb") as f:
        head = f.read(26)
    check = Image.open(path)
    ok = head[:8] == b"\x89PNG\r\n\x1a\n" and head[25] == 2 and check.mode == "RGB" and os.path.getsize(path) <= MAX_BYTES
    return check.size, head[24], head[25], os.path.getsize(path), ok


def main(kit, pages):
    F = fonts(pages)
    rows, failed = [], False
    for shape, spec in SHAPES.items():
        for i, headline in enumerate(HEADLINES):
            folder, name, crop_top = SCREENS[shape][i]
            screen, used = load_screen(kit, shape, folder, name)
            treatments = ["A", "B", "C"] if i < 3 else ["A"]
            for t in treatments:
                img = compose(shape, i, headline, screen, crop_top, t, F)
                rel = f"app-store/{shape}/{i + 1:02d}.png" if t == "A" else f"alternatives/{t}/{shape}/{i + 1:02d}.png"
                size, depth, ctype, nbytes, ok = save(img, os.path.join(kit, rel))
                ok = ok and size == spec["size"]
                failed |= not ok
                if t == "A":
                    rows.append(f"| {rel} | {size[0]} x {size[1]} | RGB, bit depth {depth}, colour type {ctype}, no alpha | "
                                f"{nbytes:,} | {headline} | {used}.png | {'OK' if ok else 'FAIL'} |")
    lines = [
        "# Composed App Store screenshots: check",
        "",
        "Written by `Submission/screenshot-driver/compose.py`. Do not edit by hand.",
        "",
        "Colour type 2 is RGB with no alpha channel. Apple's screenshot page states no file size limit; the check uses 10 MB as a safe ceiling.",
        "",
        "| File | Pixels | Colour | Bytes | Headline | Real screen shown | Result |",
        "|---|---|---|---|---|---|---|",
        *rows,
        "",
        f"Result: {'FAIL' if failed else 'all OK'}.",
    ]
    open(os.path.join(kit, "app-store", "CHECK.md"), "w").write("\n".join(lines) + "\n")
    print("\n".join(lines))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1], sys.argv[2]))
