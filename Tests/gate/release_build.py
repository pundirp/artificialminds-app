#!/usr/bin/env python3
"""The build that Apple would get: does it compile, is every test switch out of it, and has it its icon?

  python3 Tests/gate/release_build.py             on a Mac: builds the app for a device, unsigned, and looks into it
  python3 Tests/gate/release_build.py --app APP   looks into an app that is built already

Every other test runs a Debug build. A switch that is missing in the other half of App/Support/TestSwitch.swift breaks
the Release build alone, and Apple refuses an app with no icon. Prints fixed words and the compiler's errors, filtered.
"""
import os, sys; sys.path[:] = [p for p in sys.path if __name__ != "__main__" or os.path.realpath(p) not in (os.path.dirname(os.path.realpath(__file__)), os.getcwd())]   # Python's own modules alone
import importlib.util
import plistlib
import re
import subprocess

if "scrub" not in sys.modules:                  # by its path: nothing else can stand in for it
    spec = importlib.util.spec_from_file_location("scrub", os.path.join(os.path.dirname(os.path.abspath(__file__)), "scrub.py"))
    sys.modules["scrub"] = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(sys.modules["scrub"])
scrub = sys.modules["scrub"]

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BUILT = "DerivedData-release"
# The compiler can put a name of up to 15 letters into the code itself, where no search finds it. The longer ones stay whole.
SWITCHES = re.compile(rb"-uiTesting\w*")
WIDGET = "PlugIns/TodaysPictureWidget.appex"


def build(root):
    log = os.path.join(root, ".gate", "release.log")
    os.makedirs(os.path.dirname(log), exist_ok=True)
    with open(log, "wb") as f:
        # The screen tests run at the same time: they go first.
        p = subprocess.run(["nice", "-n", "10", "xcodebuild", "build", "-project", "ArtificialMinds.xcodeproj", "-scheme", "ArtificialMinds",
                            "-configuration", "Release", "-destination", "generic/platform=iOS",
                            "-derivedDataPath", os.path.join(root, BUILT), "CODE_SIGNING_ALLOWED=NO"],
                           cwd=root, stdout=f, stderr=subprocess.STDOUT)
    if p.returncode == 0:
        return []
    with open(log, errors="replace") as f:
        errors = sorted({line.strip() for line in f if "error:" in line})
    for name, word in scrub.names():
        errors = [e.replace(name, word) for e in errors]
    return ["the Release build does not compile, so the archive for Apple would not either"] + errors[:8]


def info(folder):
    with open(os.path.join(folder, "Info.plist"), "rb") as f:
        return plistlib.load(f)


def look(app):
    """What is wrong with the built app: [(check, fault)]."""
    faults = []
    binaries = 0
    for base, _, files in os.walk(app):
        for name in files:
            path = os.path.join(base, name)
            with open(path, "rb") as f:
                data = f.read()
            if data[:4] not in (b"\xcf\xfa\xed\xfe", b"\xca\xfe\xba\xbe", b"\xbe\xba\xfe\xca"):      # no program
                continue
            binaries += 1
            for word in sorted({m.decode() for m in SWITCHES.findall(data)})[:3]:
                faults.append(("no-switch", f"{os.path.relpath(path, app)} holds the test switch {word}"))
    if binaries < 2:
        faults.append(("no-switch", f"{binaries} program(s) found in the app, the app and its widget were expected"))
    try:
        if not any(k.startswith("CFBundleIcon") for k in info(app)):
            faults.append(("icon", "the app's Info.plist names no icon: Apple refuses it"))
        if not os.path.isfile(os.path.join(app, "Assets.car")):
            faults.append(("icon", "the app has no Assets.car, so no icon"))
        if "NSExtensionPointIdentifier" not in info(os.path.join(app, WIDGET)).get("NSExtension", {}):
            faults.append(("icon", "the widget's Info.plist does not say what kind of extension it is"))
    except (OSError, plistlib.InvalidFileException) as e:
        faults.append(("icon", f"an Info.plist of the app or its widget cannot be read ({type(e).__name__})"))
    return faults


def main(argv):
    if argv[:1] == ["--app"] and len(argv) == 2:
        app = argv[1]
    else:
        faults = build(ROOT)
        if faults:
            print("\n".join("FAIL " + x for x in faults))
            return 1
        print("PASS the Release build for a device compiles")
        app = os.path.join(ROOT, BUILT, "Build", "Products", "Release-iphoneos", "ArtificialMinds.app")
        if not os.path.isdir(app):
            print("FAIL the build left no app where it is looked for")
            return 1
    faults = look(app)
    for check, good in (("no-switch", "no test switch is in it"), ("icon", "the app has its icon and its widget")):
        mine = [f for c, f in faults if c == check]
        print("\n".join("FAIL " + f for f in mine) if mine else "PASS " + good)
    return 1 if faults else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
