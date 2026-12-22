# Replaces the workspace path, the home folder, the account name and the machine's names in each line.
import os, subprocess, sys
reps = []
for v, tag in ((os.environ.get("GITHUB_WORKSPACE", ""), "WS"), (os.environ.get("HOME", ""), "HOME")):
    if len(v) > 3: reps.append((v, tag))
home = os.environ.get("HOME", "").rstrip("/")
if home: reps.append((os.path.basename(home), "ACCOUNT"))
for k in ("ComputerName", "LocalHostName", "HostName"):
    try: v = subprocess.run(["scutil", "--get", k], capture_output=True, text=True).stdout.strip()
    except Exception: v = ""
    if len(v) > 2: reps.append((v, "MACHINE"))
n = os.uname().nodename
if len(n) > 2: reps.append((n, "MACHINE")); reps.append((n.split(".")[0], "MACHINE"))
reps = [r for r in reps if len(r[0]) > 2 and r[0] not in ("am-mac", "am-mac-2")]
reps.sort(key=lambda r: -len(r[0]))
src = open(sys.argv[1], errors="replace") if len(sys.argv) > 1 else sys.stdin
# A closed pipe or any error ends the filter silently: a traceback would print this file's path (run 50237286750).
try:
    for line in src:
        for a, b in reps: line = line.replace(a, b)
        sys.stdout.write(line); sys.stdout.flush()
except BaseException:
    os._exit(0)
