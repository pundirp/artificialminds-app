"""Read-only policy checks. No network, simulator, workflow or build invocation."""
import os, sys; sys.path[:] = [p for p in sys.path if __name__ != "__main__" or os.path.realpath(p) not in (os.path.dirname(os.path.realpath(__file__)), os.getcwd())]   # Python's own modules alone
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HERE = ROOT / "Testing/isolated"


def require(ok, reason):
    if not ok:
        raise SystemExit(reason)


def project(text, isolated):
    # Remove only the isolation conditionals. Preserve unrelated Swift conditions.
    keep, stack, result = True, [], []
    for line in text.splitlines(keepends=True):
        key = line.strip()
        if key.startswith("#if "):
            value = {
                "#if AM_ISOLATED_REGRESSION": isolated,
                "#if !AM_ISOLATED_REGRESSION": not isolated,
                "#if AM_ISOLATED_MIRROR && !AM_ISOLATED_REGRESSION": False,
            }.get(key)
            stack.append((keep, value))
            if value is not None:
                keep = keep and value
                continue
        if key in ("#else", "#endif"):
            prior, value = stack[-1] if key == "#else" else stack.pop()
            if value is not None:
                keep = prior and not value if key == "#else" else prior
                continue
        if keep:
            result.append(line)
    require(not stack, "unbalanced Swift directives")
    return "".join(result)


def check():
    for variant, extra in (("Bundled", ""), ("Mirror", " -D AM_ISOLATED_MIRROR")):
        spec = (HERE / (variant + ".xcconfig")).read_text()
        flags = [s for s in spec.splitlines() if s and not s.startswith("//")]
        require(flags == ["OTHER_SWIFT_FLAGS = $(inherited) -D AM_ISOLATED_REGRESSION" + extra], variant)
    skipped = []
    forbidden = (
        "UIApplication.shared.open(", "openURL(", "URLSessionHTTPClient()", "URLSession.shared", "URLSession(", "UIPasteboard.",
        "UIActivityViewController(", ".userActivity(", "PHPhotoLibrary.", "spotlight.update(",
        "app.open(", "XCUIApplication(bundleIdentifier: \"com.apple.Spotlight\")",
    )
    for directory in ("App", "UITests"):
        for path in (ROOT / directory).rglob("*.swift"):
            text = path.read_text()
            active = project(text, True) if "AM_ISOLATED_REGRESSION" in text else text
            source = "\n".join(l for l in active.splitlines() if not l.strip().startswith("//"))
            for token in forbidden:
                require(token not in source, path.name + " requires review for " + token)
            for method in re.findall(r'func (test\w+)\(\) throws \{\s+throw XCTSkip\("Isolated simulator', active):
                skipped.append("ArtificialMindsUITests/" + path.stem + "/" + method)
    require(sorted(skipped) == (HERE / "uncovered.txt").read_text().splitlines(), "skip inventory mismatch")
    web = project((ROOT / "App/Reader/SiteWebView.swift").read_text(), True)
    rules = json.loads(re.search(r'#"(.*url-filter.*)"#', web)[1])
    require([r["action"]["type"] for r in rules] == ["block"] + ["ignore-previous-rules"] * 4, "WebKit order")
    require([r["trigger"]["url-filter"] for r in rules] ==
            [".*", "^amsite:", "^about:", "^data:", "^blob:"], "WebKit scheme allowlist")
    require("connect-src amsite:" in project((ROOT / "App/Reader/SchemeHandler.swift").read_text(), True),
            "missing content security policy")
    require('NWConnection(host: "127.0.0.1"' in (ROOT / "App/Support/LocalSiteClient.swift").read_text(),
            "check loopback client")
    print("Static checks passed. Uncovered system tests:", len(skipped))


if __name__ == "__main__":
    check()
