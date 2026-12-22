# Turns the "jobs:" line of mac.txt (se-a ipad-b release ...) into the job matrix. A class or test may follow a device
# tag as se:Class or se:Class/test+Class2 for a short rerun.
import json, pathlib, re, sys
cfg = json.load(open(".github/suite/jobs.json"))
found = set()
for f in pathlib.Path("UITests").rglob("*.swift"):
    found |= set(re.findall(r"^\s*(?:@MainActor\s+)?final class (\w+)\s*:\s*(?:XCTestCase|S7SBase)", f.read_text(), re.M))
named = {c for v in cfg["shards"].values() for c in v}
cfg["shards"]["g"] += sorted(found - named)
tags = []
for line in open(sys.argv[1]):
    if line.startswith("jobs:"): tags = line.split()[1:]
inc = []
for i, t in enumerate(tags):
    if t == "release":
        inc.append({"tag": t, "kind": "release", "type": "", "amdevice": "", "sel": "", "mini": False, "diag": ""}); continue
    m = re.match(r"(se|ipad|duo)(?:-([a-n])|:(\S+))$", t)
    dev, shard, names = m.groups()
    items = names.split("+") if names else [c for c in cfg["shards"][shard] if c.split("/")[0] in found]
    sel = ["-only-testing:ArtificialMindsUITests/" + x for x in items]
    if dev == "ipad": sel += ["-skip-testing:ArtificialMindsUITests/" + x for x in cfg["ipad_skip"]]
    typ, am = cfg["devices"][dev]
    inc.append({"tag": f"{dev}-{shard}" if shard else f"{dev}-r{i}", "kind": "ui", "type": typ, "amdevice": am,
                "sel": " ".join(sel), "mini": dev == "ipad" and shard == "c", "diag": "yes" if shard in ("l", "m") or (names and "Step7" in names) else ""})
print("matrix=" + json.dumps({"include": inc}))
