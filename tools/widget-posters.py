#!/usr/bin/env python3
"""Puts the widget's posters (WidgetPosters/) into an asset catalog, so that an iPhone does not download the iPad's.

  python3 tools/widget-posters.py      XcodeGen runs it before it makes the project (project.yml, preGenCommand)

Each poster is a data set, its file as it is, byte for byte. The extra-large ones (wide) are marked for the iPad alone, and
Apple leaves them out of what an iPhone gets. The catalog, Widget/Posters.xcassets, is made anew each time and is never
committed: WidgetPosters/ is what is kept, and Tests/link/check_bundle.py checks it.
"""
import json
import os
import shutil
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FROM = os.path.join(ROOT, "WidgetPosters")
TO = os.path.join(ROOT, "Widget", "Posters.xcassets")
INFO = {"author": "xcode", "version": 1}


def contents(folder, **more):
    os.makedirs(folder)
    with open(os.path.join(folder, "Contents.json"), "w") as f:
        json.dump({**more, "info": INFO}, f)


def main():
    with open(os.path.join(FROM, "posters.json"), encoding="utf-8") as f:
        pictures = json.load(f)["pictures"]
    shutil.rmtree(TO, ignore_errors=True)
    contents(TO)
    for entry in pictures.values():
        for size in ("small", "medium", "large", "wide"):
            name = entry[size]["file"]
            source = os.path.join(FROM, name)
            if not os.path.isfile(source):
                sys.exit(f"widget-posters: {name} is missing. FIX: Widget/README.md, When the gallery changes")
            folder = os.path.join(TO, name[:-len(".jpg")] + ".dataset")
            contents(folder, data=[{"filename": name, "idiom": "ipad" if size == "wide" else "universal",
                                    "universal-type-identifier": "public.jpeg"}])
            shutil.copyfile(source, os.path.join(folder, name))
    print(f"widget-posters: {4 * len(pictures)} posters of {len(pictures)} pictures")


if __name__ == "__main__":
    main()
