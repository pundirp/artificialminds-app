# Makes one simulator of a kind on the newest iOS that has it: sim.py KIND NAME FILE
import json, re, subprocess, sys
def sim(*a): return subprocess.check_output(["xcrun", "simctl", *a], text=True, stderr=subprocess.DEVNULL)
all_ = json.loads(sim("list", "--json", "devicetypes"))["devicetypes"]
t = next(t for n in sys.argv[1].split("/") for t in all_ if t["name"] == n)
rts = sorted([x for x in json.loads(sim("list", "--json", "runtimes"))["runtimes"] if x.get("isAvailable") and x["name"].startswith("iOS")],
             key=lambda x: [int(v) for v in re.findall(r"\d+", x["version"])], reverse=True)
rt = next(x for x in rts if any(s.get("identifier") == t["identifier"] for s in x.get("supportedDeviceTypes", [])))
open(sys.argv[3], "w").write(sim("create", sys.argv[2], t["identifier"], rt["identifier"]).strip())
print("VS simulator", t["name"], rt["name"])
