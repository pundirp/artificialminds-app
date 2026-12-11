#!/usr/bin/env python3
"""Copies Astra's ink icons into the asset catalog as template images: 1x = the 32 px file, 2x = 64 px, 3x = 128 px,
byte for byte (no resampling here; the app draws them in boxes of a set point size).
Usage: icons-import.py <batch-1 dir> <batch-2 dir> <Assets.xcassets>"""
import json, os, shutil, sys
b1, b2, cat = sys.argv[1:4]
want = {"home", "latest", "gallery", "experiments", "search", "settings", "share", "menu", "contents", "close",
        "about", "copy-link", "download", "back", "next", "back-short", "chevron-left", "chevron-right", "chevron-down",
        "position-marker", "open-external", "retry", "done", "sidebar-show", "sidebar-hide"}
folder = os.path.join(cat, "Icons"); os.makedirs(folder, exist_ok=True)
json.dump({"info": {"author": "xcode", "version": 1}, "properties": {"provides-namespace": False}}, open(os.path.join(folder, "Contents.json"), "w"), indent=1)
done = []
for kind in ("default", "current"):
    for base in (b2, b1):            # batch 2 first: it holds Home unchanged and the newer tabs
        d = os.path.join(base, "png", kind, "32")
        if not os.path.isdir(d): continue
        for f in sorted(os.listdir(d)):
            name = f[:-4]; short = name[3:].replace("-current", "")
            if short not in want or name in done: continue
            iset = os.path.join(folder, name + ".imageset"); os.makedirs(iset, exist_ok=True)
            images = []
            for scale, px in (("1x", 32), ("2x", 64), ("3x", 128)):
                fn = "%s-%d.png" % (name, px)
                shutil.copyfile(os.path.join(base, "png", kind, str(px), f), os.path.join(iset, fn))
                images.append({"filename": fn, "idiom": "universal", "scale": scale})
            json.dump({"images": images, "info": {"author": "xcode", "version": 1},
                       "properties": {"template-rendering-intent": "template"}}, open(os.path.join(iset, "Contents.json"), "w"), indent=1)
            done.append(name)
print(len(done), "icons:", " ".join(done))
