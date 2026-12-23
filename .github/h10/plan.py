import json
v = dict(l.strip().split("=", 1) for l in open(".github/h10/run.txt") if "=" in l)
print("runner=" + ('["self-hosted","pundir-mac"]' if v["on"] == "mac" else '"xcode-27"'))
print("jobs=" + json.dumps(v["jobs"].split()))
