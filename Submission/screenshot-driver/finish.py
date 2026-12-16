#!/usr/bin/env python3
"""Turn the exported UI-test attachments into the App Store screenshot set, and check every file.

Usage: finish.py RAW_DIR OUT_DIR

RAW_DIR holds, at any depth, one folder per device run (iphone, ipad, duo), each with xcresulttool's export (manifest.json and the
files) and a file MAIN_SHA with the main commit the app was built from. OUT_DIR is Submission/screenshots. Its folders
plain/ and sources/ are emptied and filled: plain/<slot>/0N-name.png is the uncaptioned fallback set, sources/<slot>/NN-name.png
(21 and up) the plain screens the captioned App Store set is composed from. CHECK.md goes to OUT_DIR. The composed set,
app-store/, and the contact sheet are not touched here.

Each picture is re-saved as an 8-bit RGB PNG (no alpha channel; anything transparent is laid on white, which the app's
light paper already is), then checked: exact pixel size for its slot, colour type without alpha, PNG signature, file
size, and the driver's count of hidden test labels (must be 0). Exits 1 if any check fails, so nothing is committed.
"""
import json
import os
import re
import shutil
import sys

from PIL import Image

SLOTS = {
    "iphone": ("iphone-dynamic-island-medium", (1206, 2622), "iPhone 17 Pro simulator"),
    "ipad": ("ipad-13-inch", (2064, 2752), "iPad Pro 13-inch (M5) simulator"),
    "duo": ("iphone-duo-outer", (1398, 2034), "iPhone Duo simulator, folded"),
}
NAME = re.compile(r"^(iphone|ipad|duo)__(\d\d-[a-z0-9-]+?)(-check)?(?:_\d+_[0-9A-F-]+)?(\.[a-z]+)?$", re.I)
# Apple's specification page states no file size limit. This is a safety margin, not Apple's number.
MAX_BYTES = 10 * 1024 * 1024
EXPECTED = ["01-home", "02-search", "03-reader", "04-gallery", "05-viewer", "06-settings-offline", "07-latest",
            "08-experiments"]
SOURCES = ["21-home", "22-finch-cover", "23-finch-chapter", "24-toddler-cover", "25-toddler-chapter", "26-law-cover",
           "27-law-sources", "28-lora-adapters", "29-lora-adapters-more", "30-light", "31-light-column", "32-quiz",
           "33-quiz-more", "34-collection", "35-work-lichen", "36-work-window"]
REQUIRED = ["iphone", "ipad"]   # the two slots App Store Connect requires for this app; the Duo is optional


def attachments(folder):
    path = os.path.join(folder, "manifest.json")
    if not os.path.exists(path):
        return
    for test in json.load(open(path)):
        for a in test.get("attachments", []):
            human = a.get("suggestedHumanReadableName") or ""
            exported = a.get("exportedFileName") or ""
            m = NAME.match(human) or NAME.match(os.path.splitext(human)[0])
            if m:
                yield m.group(1).lower(), m.group(2), bool(m.group(3)), os.path.join(folder, exported)


def png_colour_type(path):
    with open(path, "rb") as f:
        head = f.read(26)
    if head[:8] != b"\x89PNG\r\n\x1a\n":
        return None, None
    return head[24], head[25]   # bit depth, colour type (2 = RGB, 6 = RGBA)


def main(raw, out):
    for sub in ("plain", "sources"):
        shutil.rmtree(os.path.join(out, sub), ignore_errors=True)
    os.makedirs(out, exist_ok=True)
    shas, pictures, notes, failed = {}, [], {}, False
    for folder, _, files in sorted(os.walk(raw)):
        if "manifest.json" not in files:
            continue
        run = os.path.basename(folder)
        sha_file = os.path.join(folder, "MAIN_SHA")
        if os.path.exists(sha_file):
            shas[run] = open(sha_file).read().strip()
        for device, name, is_note, path in attachments(folder):
            if is_note:
                notes[(device, name)] = open(path, errors="replace").read().strip()
            else:
                pictures.append((device, name, path))

    rows = []
    for device, name, path in sorted(pictures):
        slot, size, maker = SLOTS[device]
        part = "plain" if name in EXPECTED else "sources"
        os.makedirs(os.path.join(out, part, slot), exist_ok=True)
        dest = os.path.join(out, part, slot, name + ".png")
        im = Image.open(path)
        if im.mode in ("RGBA", "LA", "P"):
            im = im.convert("RGBA")
            flat = Image.new("RGB", im.size, (255, 255, 255))
            flat.paste(im, mask=im.split()[3])
            im = flat
        else:
            im = im.convert("RGB")
        im.save(dest, "PNG", optimize=True)

        check = Image.open(dest)
        depth, ctype = png_colour_type(dest)
        nbytes = os.path.getsize(dest)
        note = notes.get((device, name), "")
        traces = re.search(r"trace elements: (\d+)", note)
        problems = []
        if check.size != size:
            problems.append(f"size {check.size[0]} x {check.size[1]}, wanted {size[0]} x {size[1]}")
        if check.format != "PNG" or ctype is None:
            problems.append("not a PNG")
        if ctype not in (0, 2):
            problems.append(f"colour type {ctype} (has alpha)")
        if check.mode != "RGB":
            problems.append(f"mode {check.mode}")
        if nbytes > MAX_BYTES:
            problems.append(f"{nbytes} bytes")
        if not traces or traces.group(1) != "0":
            problems.append("hidden test labels: " + (traces.group(1) if traces else "not counted"))
        failed |= bool(problems)
        rows.append(f"| {part}/{slot}/{name}.png | {check.size[0]} x {check.size[1]} | {check.format} | "
                    f"{check.mode}, bit depth {depth}, colour type {ctype} | {nbytes:,} | "
                    f"{traces.group(1) if traces else '?'} | {'OK' if not problems else 'FAIL: ' + '; '.join(problems)} |")

    missing_lines = []
    for device in REQUIRED:
        missing = [n for n in EXPECTED if not any(d == device and m == n for d, m, _ in pictures)]
        if missing:
            failed = True
            missing_lines.append(f"**Missing for {SLOTS[device][0]}: {', '.join(missing)}.**")
        gaps = [n for n in SOURCES if not any(d == device and m == n for d, m, _ in pictures)]
        if gaps:   # a missing source screen does not stop the commit; the composer reports what it lacks
            missing_lines.append(f"Source screens not taken for {SLOTS[device][0]}: {', '.join(gaps)}.")

    distinct = sorted(set(shas.values()))
    lines = [
        "# Screenshot check",
        "",
        "Written by `Submission/screenshot-driver/finish.py` in the workflow `store-screenshots.yml`. Do not edit by hand.",
        "",
        "`main` commit the app was built from: " + (", ".join(f"{k} {v}" for k, v in sorted(shas.items())) or "unknown"),
        "",
    ]
    if len(distinct) > 1:
        lines += ["**The jobs built different `main` commits. Retake the set with one empty commit.**", ""]
        failed = True
    lines += [
        "Each file was re-saved as 8-bit RGB PNG. Colour type 2 is RGB with no alpha channel. "
        "The last column but one counts elements whose identifier holds \"trace\" at the moment of the picture.",
        "",
        "| File | Pixels | Format | Colour | Bytes | Hidden labels | Result |",
        "|---|---|---|---|---|---|---|",
        *rows,
        "",
        f"Pictures: {len(rows)}. Result: {'FAIL' if failed or not rows else 'all OK'}.",
        "",
        *missing_lines,
    ]
    for device, (slot, size, maker) in SLOTS.items():
        count = sum(1 for d, _, _ in pictures if d == device)
        lines.append(f"- {slot}: {count} pictures from the {maker}" if count else f"- {slot}: none taken in this run")
    open(os.path.join(out, "CHECK.md"), "w").write("\n".join(lines) + "\n")
    print("\n".join(lines))
    return 1 if failed or not rows else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1], sys.argv[2]))
