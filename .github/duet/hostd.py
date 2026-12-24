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
    elif len(ask) == 2 and ask[0] == "site" and ask[1] in ("site", "site2"):   # which state of the site's copy answers
        with open(d + "/which", "w") as f: f.write(ask[1])
        ok = True
    elif len(ask) == 2 and ask[0] == "install" and re.fullmatch(r"[a-z0-9]+", ask[1]):   # over what is there, as an update from the App Store
        ok = subprocess.run(["xcrun", "simctl", "install", udid, f"{d}/../apps/{ask[1]}.app"], capture_output=True, timeout=30).returncode == 0
    elif ask == ["uninstall", "app"]:
        ok = subprocess.run(["xcrun", "simctl", "uninstall", udid, "org.artificial-minds.app"], capture_output=True, timeout=30).returncode == 0
    elif len(ask) == 2 and ask[0] == "kept" and re.fullmatch(r"[a-z0-9-]+", ask[1]):   # what the app holds on the simulator: names and sizes, and its small files
        import glob, plistlib
        out = []
        def con(kind):
            r = subprocess.run(["xcrun", "simctl", "get_app_container", udid, "org.artificial-minds.app", kind], capture_output=True, text=True)
            return r.stdout.strip().splitlines()
        data = (con("data") or [""])[0]; group = ""
        for line in con("groups"):
            if "\t" in line and "artificial-minds" in line.split("\t")[0]: group = line.split("\t")[1]
        try:
            import hashlib
            here = (con("app") or [""])[0]; v = plistlib.load(open(here + "/Info.plist", "rb")); pages = sorted(glob.glob(here + "/**/manifest.json", recursive=True))
            out.append(f"installed: {v.get('CFBundleShortVersionString')} ({v.get('CFBundleVersion')}), pages {hashlib.sha256(open(pages[0], 'rb').read()).hexdigest()[:12] if pages else 'none'}")
        except Exception as e: out.append("installed: " + type(e).__name__)
        for tag, base in (("data", data), ("group", group)):
            if not base: out.append(tag + ": none"); continue
            for root, _, files in os.walk(base):
                rel = os.path.relpath(root, base)
                if len(files) > 25: out.append(f"{tag}/{rel}: {len(files)} files, {sum(os.path.getsize(os.path.join(root, x)) for x in files)} bytes"); continue
                for x in sorted(files):
                    q = os.path.join(root, x); out.append(f"{tag}/{rel}/{x}: {os.path.getsize(q)} bytes")
                    if x in ("places.json", "index-meta.json") or (x == "ledger.json" and os.path.getsize(q) < 9000): out.append("    " + open(q, errors="replace").read()[:6000])
                    if x == "org.artificial-minds.app.plist":
                        try: out.append("    " + repr(plistlib.load(open(q, "rb")))[:3000])
                        except Exception: pass
        with open(sorted(glob.glob(d + "/out/*"), key=lambda v: int(os.path.basename(v)))[-1] + f"/kept-{ask[1]}.txt", "w") as f: f.write("\n".join(out))
        ok = bool(data)
    elif len(ask) == 2 and ask[0] == "widgetlog" and re.fullmatch(r"[a-z0-9-]+", ask[1]):   # what WidgetKit says of this app's widget: known words and numbers alone, no paths
        import glob
        r = subprocess.run(["xcrun", "simctl", "spawn", udid, "log", "show", "--last", "8m", "--style", "compact", "--predicate",
                            'eventMessage CONTAINS[c] "archiv" OR eventMessage CONTAINS[c] "too large" OR eventMessage CONTAINS[c] "TodaysPicture"'], capture_output=True, text=True, timeout=100)
        seen = {}
        for line in r.stdout.splitlines():
            m = re.search(r"(image being too large.{0,120}|archiv\w* (?:has )?(?:failed|error).{0,120}|(?:failed|error|timed out|crash|terminated|jetsam)[^/]{0,100}TodaysPicture[^/]{0,60}|TodaysPicture[^/]{0,80}(?:failed|error|timed out|crash|terminated|jetsam)[^/]{0,80})", line, re.I)
            if m:
                t = re.sub(r"[0-9A-Fa-f]{8}-[0-9A-Fa-f-]{20,}", "#", re.sub(r"\S*/\S*", "~", m[1])); seen[t] = seen.get(t, 0) + 1
        with open(sorted(glob.glob(d + "/out/*"), key=lambda v: int(os.path.basename(v)))[-1] + f"/widgetlog-{ask[1]}.txt", "w") as f:
            f.write(f"{len(r.stdout.splitlines())} lines read\n" + "\n".join(f"{n} x {t}" for t, n in list(seen.items())[:60]))
        ok = r.returncode == 0
    elif ask[:1] == ["cut"]:
        ok = stop()
    with open(d + "/host.tmp", "w") as f: f.write("ok" if ok else "refused")
    os.replace(d + "/host.tmp", d + "/host.done")
stop()
