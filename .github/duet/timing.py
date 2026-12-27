"""Five cold starts of a Release build on each of two simulators, one simulator at a time, each filmed from the Home Screen.
Usage: timing.py APP OUT RUNID. Makes its own simulators, named am-ci-<run id>-<key>, and deletes those alone. Prints no path."""
import json, os, re, signal, subprocess, sys, time
app, out, run = sys.argv[1:4]
BUNDLE = "org.artificial-minds.app"
WANT = (("se", "iPhone SE (3rd generation)"), ("pro", "iPhone 17 Pro"))       # the films that had company in runs 52096135385 and 52098478242, once more
def sim(*a, t=60):
    try: return subprocess.run(["xcrun", "simctl", *a], capture_output=True, text=True, timeout=t, stdin=subprocess.DEVNULL)
    except subprocess.TimeoutExpired: return subprocess.CompletedProcess(a, 124, "", "")
def booted():
    d = json.loads(sim("list", "--json", "devices", "booted").stdout or "{}")
    return [x["udid"] for v in d.get("devices", {}).values() for x in v if x.get("state") == "Booted"]
def busy(mine=""):
    others = len([u for u in booted() if u != mine])
    x = subprocess.run(["pgrep", "-x", "xcodebuild"], capture_output=True, text=True).stdout.split()
    return others, len(x), os.getloadavg()[0]
def film(udid, name):
    os.makedirs(f"{out}/{name.split('-')[1]}", exist_ok=True); name = name.split('-')[1] + "/" + name
    log = open(out + "/film.log", "w+")
    p = subprocess.Popen(["xcrun", "simctl", "io", udid, "recordVideo", "--codec=h264", "--force", f"{out}/{name}.mp4"], stdout=log, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL)
    for _ in range(150):
        if "Recording started" in open(out + "/film.log").read(): break
        time.sleep(0.05)
    return p, time.time()
rows = []
end = time.time() + 480
while time.time() < end:
    o, x, l = busy()
    if not o and not x: break
    time.sleep(10)
print("DUET before: %d other simulators, %d builds, load %.1f" % busy(), flush=True)
types = {t["name"]: t["identifier"] for t in json.loads(sim("list", "--json", "devicetypes").stdout)["devicetypes"]}
rts = [r for r in json.loads(sim("list", "--json", "runtimes").stdout)["runtimes"] if r.get("isAvailable") and r["name"].startswith("iOS")]
rt = max(rts, key=lambda r: [int(v) for v in re.findall(r"\d+", r["version"])])
for key, kind in WANT:
    u = sim("create", f"am-ci-{run}-{key}", types[kind], rt["identifier"]).stdout.strip()
    print("DUET simulator", key, kind, rt["name"], flush=True)
    try:
        sim("boot", u); sim("bootstatus", u, "-b", t=240); sim("status_bar", u, "override", "--time", "9:41")
        time.sleep(40)          # what a simulator does after its first start
        sim("install", u, app, t=120); time.sleep(8)
        for n in range(6 if key == "se" else 3):      # 0: the first start after the install, which is not counted
            sim("terminate", u, BUNDLE)
            for _ in range(15):      # a quiet Mac before each start, up to 150 s
                o, x, l = busy(u)
                if not o and not x: break
                time.sleep(10)
            time.sleep(5)
            before = busy(u); p, t0 = film(u, f"home-{key}-{n}"); time.sleep(1.0)
            a = time.time(); r = sim("launch", u, BUNDLE); b = time.time()
            time.sleep(7); p.send_signal(signal.SIGINT)
            try: p.wait(20)
            except subprocess.TimeoutExpired: p.kill()
            rows.append(dict(film=f"home-{key}-{n}", asked=round(a - t0, 3), answered=round(b - t0, 3), ok=r.returncode == 0, others=before[0], builds=before[1], load=round(before[2], 1), others_after=busy(u)[0]))
            print("DUET", rows[-1], flush=True)
            if n in (0, 5): sim("io", u, "screenshot", "--type=jpeg", f"{out}/{key}/end-{n}.jpg")
    finally:
        sim("shutdown", u); print("DUET deleted", key, sim("delete", u).returncode == 0, flush=True)
os.remove(out + "/film.log")
for key, _ in WANT:
    if os.path.isdir(f"{out}/{key}"): open(f"{out}/{key}/log.txt", "w").write("\n".join(json.dumps(r) for r in rows if f"-{key}-" in r["film"]) + "\n")
