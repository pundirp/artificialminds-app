# Answers the walker's few requests to the simulator (text size, light or dark, a film, the site copy's speed), for this
# job's simulator only. Usage: hostd.py UDID FOLDER PORT. Ends when FOLDER/host.stop exists.
# A film whose name begins with "private-" goes to FOLDER/private, which is never copied out of the job: round.sh measures
# the movement in it on this machine and deletes it.
import os, re, signal, subprocess, sys, time
udid, d, port = sys.argv[1], sys.argv[2], sys.argv[3]
SIZES = {"extra-small", "small", "medium", "large", "extra-large", "extra-extra-large", "extra-extra-extra-large", "accessibility-medium",
         "accessibility-large", "accessibility-extra-large", "accessibility-extra-extra-large", "accessibility-extra-extra-extra-large"}
film = None
def stop():
    global film
    if not film: return False
    film.send_signal(signal.SIGINT)
    try: film.wait(25)
    except subprocess.TimeoutExpired: film.kill()
    film = None
    return True
while not os.path.exists(d + "/host.stop"):
    try:
        ask = open(d + "/host.ask").read().split()
        os.remove(d + "/host.ask")
    except OSError:
        time.sleep(0.1); continue
    ok, more = False, ""
    if len(ask) == 2 and ask[0] == "textsize" and ask[1] in SIZES:
        ok = subprocess.run(["xcrun", "simctl", "ui", udid, "content_size", ask[1]], capture_output=True).returncode == 0
    elif len(ask) == 2 and ask[0] == "appearance" and ask[1] in ("light", "dark"):
        ok = subprocess.run(["xcrun", "simctl", "ui", udid, "appearance", ask[1]], capture_output=True).returncode == 0
    elif len(ask) == 2 and ask[0] == "motion" and ask[1] in ("reduced", "full"):
        flag = "true" if ask[1] == "reduced" else "false"
        ok = all(subprocess.run(["xcrun", "simctl", "spawn", udid, "defaults", "write", "com.apple.Accessibility", k, "-bool", flag], capture_output=True).returncode == 0
                 for k in ("ReduceMotionEnabled", "ReduceMotionReduceSlideTransitionsPreference"))
        for n in ("com.apple.accessibility.cache.reduce.motion", "com.apple.accessibility.reduce.motion.status"):
            subprocess.run(["xcrun", "simctl", "spawn", udid, "notifyutil", "-p", n], capture_output=True)
    elif len(ask) == 2 and ask[0] == "browse" and re.fullmatch(r"[A-Za-z0-9_/-]+\.html(#[A-Za-z0-9_-]+)?", ask[1]):   # the site's copy on this machine, in the simulator's Safari
        ok = subprocess.run(["xcrun", "simctl", "openurl", udid, f"http://127.0.0.1:{port}/{ask[1]}"], capture_output=True).returncode == 0
    elif len(ask) == 2 and ask[0] == "net" and ask[1] in ("fast", "phone", "slow"):
        with open(d + "/net", "w") as f: f.write(ask[1])
        ok = True
    elif len(ask) == 3 and ask[0] == "film" and re.fullmatch(r"\d+", ask[1]) and re.fullmatch(r"[a-z0-9-]+", ask[2]):
        stop()
        folder = d + ("/private" if ask[2].startswith("private-") else "/out/" + ask[1])
        os.makedirs(folder, exist_ok=True)
        log = d + "/film.log"
        film = subprocess.Popen(["xcrun", "simctl", "io", udid, "recordVideo", "--codec=h264", "--force", f"{folder}/{ask[2]}.mp4"],
                                stdout=open(log, "w"), stderr=subprocess.STDOUT)
        for _ in range(100):
            if "Recording started" in open(log).read(): ok = True; break
            if film.poll() is not None: break
            time.sleep(0.1)
    elif ask[:1] == ["cut"]:
        ok = stop()
    with open(d + "/host.tmp", "w") as f: f.write("ok" if ok else "refused")
    os.replace(d + "/host.tmp", d + "/host.done")
stop()
