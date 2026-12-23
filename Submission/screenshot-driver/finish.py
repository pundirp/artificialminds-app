#!/usr/bin/env python3
"""Turn the exported UI-test attachments into the App Store screenshot set, and check every file.

Usage: finish.py RAW_DIR OUT_DIR [--only ipad[,iphone,duo]] [--parts gallery[,store,library-1,library-2]]

With --parts, the run took only those parts: the library's new screens go in beside the ones already filed, which stay,
and without "store" among the parts plain/, sources/ and CHECK.md are not touched.

With --only, the run took those devices alone: only their folders in plain/ and sources/ are replaced, only they must be
complete, and CHECK.md keeps the other devices' lines from the earlier run, under their own `main` commit.

RAW_DIR holds, at any depth, one folder per device run (iphone, ipad, duo), each with xcresulttool's export (manifest.json and the
files) and a file MAIN_SHA with the main commit the app was built from. OUT_DIR is Submission/screenshots. Its folders
plain/ and sources/ are emptied and filled: plain/<slot>/0N-name.png is the uncaptioned fallback set, sources/<slot>/NN-name.png
(21 and up) the plain screens the captioned App Store set is composed from. CHECK.md goes to OUT_DIR. The composed set,
app-store/, and the contact sheet are not touched here.

Each picture is re-saved as an 8-bit RGB PNG (no alpha channel; anything transparent is laid on white, which the app's
light paper already is), then checked: exact pixel size for its slot, colour type without alpha, PNG signature, file
size, and the driver's count of hidden test labels (must be 0). Exits 1 if any check fails, so the store set is not
committed.

The library (testStoreScreenshotsLibrary, attachments named <device>__lib__<section>__NN-name) goes to
OUT_DIR/library/<slot>/<section>/NN-name.png, re-saved the same way, with OUT_DIR/library/INDEX.md listing every file with
its device, section, screen and pixel size. A screen the driver could not reach comes as a note, NN-name-skip, and is
listed as not taken with its reason. Nothing in the library changes the exit code. Only the devices that sent library
screens in this run are replaced; the others keep what an earlier run filed.
"""
import json
import os
import re
import shutil
import sys

from PIL import Image, ImageOps

SLOTS = {
    "iphone": ("iphone-dynamic-island-medium", (1206, 2622), "iPhone 17 Pro simulator"),
    "ipad": ("ipad-13-inch", (2064, 2752), "iPad Pro 13-inch (M5) simulator"),
    "duo": ("iphone-duo-outer", (1398, 2034), "iPhone Duo simulator, folded"),
    "duoin": ("iphone-duo-inner", (2007, 2853), "iPhone Duo simulator, open"),
}
NAME = re.compile(r"^(iphone|ipad|duoin|duo)__(\d\d-[a-z0-9-]+?)(-check)?(?:_\d+_[0-9A-F-]+)?(\.[a-z]+)?$", re.I)
# Apple's specification page states no file size limit. This is a safety margin, not Apple's number.
MAX_BYTES = 10 * 1024 * 1024
EXPECTED = ["01-home", "02-search", "03-reader", "04-gallery", "05-viewer", "06-settings-offline", "07-latest",
            "08-experiments"]
SOURCES = ["21-home", "22-finch-cover", "23-finch-chapter", "24-toddler-cover", "25-toddler-chapter", "26-law-cover",
           "27-law-sources", "28-lora-adapters", "29-lora-adapters-more", "30-light", "31-light-column", "32-quiz",
           "33-quiz-more", "34-collection", "35-work-lichen", "36-work-window"]
REQUIRED = ["iphone", "ipad"]   # the two slots App Store Connect requires for this app; the Duo is optional
LIB = re.compile(r"^(iphone|ipad|duoin|duo)__lib__([a-z0-9-]+)__(\d\d-[a-z0-9-]+?)(-skip)?(?:_\d+_[0-9A-F-]+)?(\.[a-z]+)?$", re.I)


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


def library_attachments(folder):
    """The library's pictures and notes in one exported folder: (device, section, name, is_skip_note, path)."""
    path = os.path.join(folder, "manifest.json")
    if not os.path.exists(path):
        return
    for test in json.load(open(path)):
        for a in test.get("attachments", []):
            human = a.get("suggestedHumanReadableName") or ""
            exported = a.get("exportedFileName") or ""
            m = LIB.match(human) or LIB.match(os.path.splitext(human)[0])
            if m:
                yield (m.group(1).lower(), m.group(2).lower(), m.group(3).lower(), bool(m.group(4)),
                       os.path.join(folder, exported))


def flatten_png(src, dest):
    """Re-saves a picture as 8-bit RGB PNG; anything transparent is laid on white. Returns the pixel size."""
    im = ImageOps.exif_transpose(Image.open(src))
    if im.mode in ("RGBA", "LA", "P"):
        im = im.convert("RGBA")
        flat = Image.new("RGB", im.size, (255, 255, 255))
        flat.paste(im, mask=im.split()[3])
        im = flat
    else:
        im = im.convert("RGB")
    im.save(dest, "PNG")
    return im.size


def outside_pictures(records):
    """The Duo's inner screen comes twice: the app's own picture, and one taken from outside the simulator (folder name
    ending in -outside), which has the screen's full size but lies as the panel does. The outside one is turned as the
    app's own says, and used when it is the right size; else the app's own stays."""
    app = {r[:3]: r[4] for r in records if not r[3] and "-outside" not in os.path.dirname(r[4])}
    out = []
    for r in records:
        if "-outside" not in os.path.dirname(r[4]):
            out.append(r)
            continue
        want = SLOTS[r[0]][1]
        try:
            im = Image.open(r[4])
            im.load()
            if im.size not in (want, want[::-1]) or r[:3] not in app:
                continue
            twin = Image.open(app[r[:3]])
            turn = twin.getexif().get(274, 1)
            up = ImageOps.exif_transpose(twin)
            if im.getexif().get(274, 1) != 1:
                im = ImageOps.exif_transpose(im)
            elif turn in (3, 6, 8):
                im = im.transpose({3: Image.Transpose.ROTATE_180, 6: Image.Transpose.ROTATE_270, 8: Image.Transpose.ROTATE_90}[turn])
            if (im.width > im.height) != (up.width > up.height):
                continue
            im.convert("RGB").save(r[4], "PNG")
            out.append(r)
        except Exception as e:
            print(f"{r[2]}: the outside picture could not be used ({e!r})", file=sys.stderr)
    return out


def library(records, shas, out, merge=False):
    """Files the library and writes library/INDEX.md. Never fails the run."""
    root = os.path.join(out, "library")
    taken, skipped = {}, {}
    for device, section, name, is_skip, path in records:
        key = (device, section, name)
        if is_skip:
            try:
                reason = " ".join(open(path, errors="replace").read().split())
            except OSError:
                reason = ""
            skipped[key] = reason or "no reason given"
        else:
            taken[key] = path
    devices = sorted({k[0] for k in list(taken) + list(skipped)})
    if not devices and not os.path.isdir(root):
        return
    os.makedirs(root, exist_ok=True)
    # Every screen any device took or tried this run: one a device has no record of is listed as not taken too.
    wanted = sorted({(k[1], k[2]) for k in list(taken) + list(skipped)})
    for device in devices:
        slot = SLOTS[device][0]
        folder = os.path.join(root, slot)
        old_missing, old_sha = {}, ""
        if merge and os.path.isdir(folder):
            for name, use in (("not-taken.tsv", "tsv"), ("main-commit.txt", "sha")):
                path = os.path.join(folder, name)
                text = open(path).read() if os.path.exists(path) else ""
                if use == "sha":
                    old_sha = text.strip()
                else:
                    old_missing = {tuple(l.split("\t")[:2]): l.split("\t")[2] for l in text.splitlines() if l.count("\t") == 2}
        else:
            shutil.rmtree(folder, ignore_errors=True)
        os.makedirs(folder, exist_ok=True)
        for (d, section, name), path in sorted(taken.items()):
            if d != device:
                continue
            os.makedirs(os.path.join(folder, section), exist_ok=True)
            try:
                flatten_png(path, os.path.join(folder, section, name + ".png"))
            except Exception as e:   # a damaged file is listed as not taken; it never stops the others
                skipped[(device, section, name)] = f"the picture could not be read ({e.__class__.__name__})"
        lines = []
        for section, name in sorted(set(wanted) | set(old_missing)):
            if os.path.exists(os.path.join(folder, section, name + ".png")):
                continue
            reason = skipped.get((device, section, name), old_missing.get((section, name), "not reached on this device (no picture and no note)"))
            lines.append(f"{section}\t{name}\t{reason}")
        open(os.path.join(folder, "not-taken.tsv"), "w").write("".join(l + "\n" for l in lines))
        sha = shas.get(f"{device}-library") or shas.get(f"{device}-library-2") or shas.get(f"{device}-gallery") or shas.get(f"{device}-tiles") or shas.get(f"{device}-inner") or shas.get(f"{device}-inner-tall", "")
        if old_sha and sha and not old_sha.startswith(sha):
            sha = f"{old_sha.split(' ')[0]} (some screens retaken from {sha})"
        sha = sha or old_sha
        open(os.path.join(folder, "main-commit.txt"), "w").write(sha + "\n")

    lines = [
        "# Screenshot library",
        "",
        "Written by `Submission/screenshot-driver/finish.py` in the workflow `store-screenshots.yml`. Do not edit by hand.",
        "",
        "Plain screens of the app (no caption, no frame) taken by `testStoreScreenshotsLibrary` from a Release build of "
        "`main`, light appearance, default text size, status bar at 9:41. Each is an 8-bit RGB PNG with no alpha channel. "
        "They are for previews and later work; the App Store set is in `plain/`, `sources/` and `app-store/`.",
        "",
        "Files: `library/<device>/<section>/NN-name.png`.",
        "",
    ]
    for slot in sorted(os.listdir(root)):
        folder = os.path.join(root, slot)
        if not os.path.isdir(folder):
            continue
        device = next((d for d, v in SLOTS.items() if v[0] == slot), None)
        want = SLOTS[device][1] if device else None
        sha_file = os.path.join(folder, "main-commit.txt")
        sha = open(sha_file).read().strip() if os.path.exists(sha_file) else ""
        rows = []
        for section in sorted(os.listdir(folder)):
            sdir = os.path.join(folder, section)
            if not os.path.isdir(sdir):
                continue
            for f in sorted(os.listdir(sdir)):
                if not f.endswith(".png"):
                    continue
                try:
                    w, h = Image.open(os.path.join(sdir, f)).size
                    px = f"{w} x {h}" + ("" if not want or (w, h) in (want, want[::-1]) else f" (expected {want[0]} x {want[1]})")
                except Exception:
                    px = "unreadable"
                rows.append(f"| {slot}/{section}/{f} | {slot} | {section} | {f[:-4]} | {px} |")
        missing = []
        tsv = os.path.join(folder, "not-taken.tsv")
        if os.path.exists(tsv):
            for line in open(tsv).read().splitlines():
                parts = line.split("\t")
                if len(parts) == 3:
                    missing.append(f"| {slot} | {parts[0]} | {parts[1]} | {parts[2].replace('|', '/')} |")
        lines += [f"## {slot}", "",
                  f"{len(rows)} pictures, {len(missing)} not taken. `main` commit: {sha or 'unknown'}.", ""]
        if rows:
            lines += ["| File | Device | Section | Screen | Pixels |", "|---|---|---|---|---|", *rows, ""]
        if missing:
            lines += ["Not taken:", "", "| Device | Section | Screen | Why |", "|---|---|---|---|", *missing, ""]
    open(os.path.join(root, "INDEX.md"), "w").write("\n".join(lines) + "\n")
    print("\n".join(lines))


def png_colour_type(path):
    with open(path, "rb") as f:
        head = f.read(26)
    if head[:8] != b"\x89PNG\r\n\x1a\n":
        return None, None
    return head[24], head[25]   # bit depth, colour type (2 = RGB, 6 = RGBA)


def earlier_check(out, only):
    """The lines of the last CHECK.md about devices this run did not take: (table rows, "device sha" entries)."""
    path = os.path.join(out, "CHECK.md")
    if not os.path.exists(path):
        return [], []
    text = open(path).read()
    kept = [d for d in SLOTS if d not in only]
    rows = [l for l in text.splitlines() if any(l.startswith((f"| plain/{SLOTS[d][0]}/", f"| sources/{SLOTS[d][0]}/")) for d in kept)]
    shas = {d: sha for d, sha in re.findall(r"\b(iphone|ipad|duo) ([0-9a-f]{40})", text)}
    return rows, [f"{d} {shas[d]}" for d in kept if d in shas and any(f"/{SLOTS[d][0]}/" in l for l in rows)]


def main(raw, out, only=(), parts=()):
    store = not parts or "store" in parts
    kept_rows, kept_shas = earlier_check(out, only) if only else ([], [])
    for sub in ("plain", "sources") if store else ():
        if only:
            for d in only:
                shutil.rmtree(os.path.join(out, sub, SLOTS[d][0]), ignore_errors=True)
        else:
            shutil.rmtree(os.path.join(out, sub), ignore_errors=True)
    os.makedirs(out, exist_ok=True)
    shas, pictures, notes, failed = {}, [], {}, False
    lib_records = []
    required = [d for d in REQUIRED if not only or d in only]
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
        lib_records.extend(library_attachments(folder))

    # The library first, on its own: nothing in it changes the store set's result below.
    try:
        lib_records = outside_pictures(lib_records)
        library(lib_records, shas, out, merge=bool(parts) and not {"library-1", "library-2"} <= set(parts))
    except Exception as e:
        print(f"The library could not be filed: {e!r}", file=sys.stderr)
    if not store:
        taken = sum(1 for r in lib_records if not r[3])
        print(f"No store set in this run; {taken} library pictures.")
        return 0 if taken else 1

    rows = []
    if only:
        pictures = [p for p in pictures if p[0] in only]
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
    for device in required:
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
    if only:
        lines += [f"This run took {', '.join(only)} alone. Kept from an earlier run: {', '.join(kept_shas) or 'nothing'}.", ""]
    lines += [
        "Each file was re-saved as 8-bit RGB PNG. Colour type 2 is RGB with no alpha channel. "
        "The last column but one counts elements whose identifier holds \"trace\" at the moment of the picture.",
        "",
        "| File | Pixels | Format | Colour | Bytes | Hidden labels | Result |",
        "|---|---|---|---|---|---|---|",
        *rows,
        *kept_rows,
        "",
        f"Pictures: {len(rows)}{' in this run' if only else ''}. Result: {'FAIL' if failed or not rows else 'all OK'}.",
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
    args = sys.argv[1:]
    chosen = []
    if "--only" in args:
        i = args.index("--only")
        chosen = [d for d in args[i + 1].split(",") if d]
        del args[i:i + 2]
        if any(d not in SLOTS for d in chosen):
            sys.exit("--only takes iphone, ipad and duo")
    parts = []
    if "--parts" in args:
        i = args.index("--parts")
        parts = [p for p in args[i + 1].split(",") if p]
        del args[i:i + 2]
    sys.exit(main(args[0], args[1], chosen, parts))
