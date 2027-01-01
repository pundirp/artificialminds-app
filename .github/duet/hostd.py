# Answers the walker's few requests to the simulator (text size, light or dark, a film, the site copy's speed), for this
# job's simulator only. Usage: hostd.py UDID FOLDER PORT. Ends when FOLDER/host.stop exists.
# A film whose name begins with "private-" goes to FOLDER/private, which is never copied out of the job: round.sh measures
# the movement in it on this machine and deletes it.
import json, os, re, signal, subprocess, sys, time
udid, d, port = sys.argv[1], sys.argv[2], sys.argv[3]
SIZES = {"extra-small", "small", "medium", "large", "extra-large", "extra-extra-large", "extra-extra-extra-large", "accessibility-medium",
         "accessibility-large", "accessibility-extra-large", "accessibility-extra-extra-large", "accessibility-extra-extra-extra-large"}
film, told, disk = None, 0, None
BUNDLE, T0 = "org.artificial-minds.app", time.time()
def asked(word):   # the switches of one start: always the copy of the site on this machine
    base = ["-uiTestingSiteAt", port]
    if word == "plain": return base
    if word == "offline": return base + ["-uiTestingOffline"]
    if word == "trace": return base + ["-uiTestingTrace"]
    if re.fullmatch(r"at:\d{1,5}", word): return base + ["-uiTestingOpeningAt", word[3:]]
    if word.startswith("adjust:"): return base + ["-uiTestingAdjust", word[7:]]
    return base + ["-uiTestingForce", word]
def pid():
    r = subprocess.run(["xcrun", "simctl", "spawn", udid, "launchctl", "list"], capture_output=True, text=True, timeout=20)
    m = re.search(r"^(\d+)\s+\S+\s+UIKitApplication:org\.artificial-minds\.app\[", r.stdout, re.M)
    return m[1] if m else "none"
def group_():
    r = subprocess.run(["xcrun", "simctl", "get_app_container", udid, BUNDLE, "groups"], capture_output=True, text=True, timeout=30)
    g = next((l.split("\t")[1] for l in r.stdout.splitlines() if "\t" in l and "artificial-minds" in l.split("\t")[0]), "")
    return g + "/Library/Application Support/ArtificialMinds" if g else ""
def stop():
    global film
    if not film: return False
    film.send_signal(signal.SIGINT)
    try: film.wait(25)
    except subprocess.TimeoutExpired: film.kill()
    film = None
    return True
def undisk():
    global disk
    if not disk: return False
    done = subprocess.run(["hdiutil", "detach", "-force", disk], capture_output=True).returncode == 0
    disk = None
    return done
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
    elif len(ask) == 2 and ask[0] == "contrast" and ask[1] in ("enabled", "disabled"):
        ok = subprocess.run(["xcrun", "simctl", "ui", udid, "increase_contrast", ask[1]], capture_output=True).returncode == 0
    elif len(ask) == 2 and ask[0] == "lang" and re.fullmatch(r"[a-z]{2}_[A-Z]{2}", ask[1]):   # the language and region of this simulator, for the next start of an app
        w = ["xcrun", "simctl", "spawn", udid, "defaults", "write", "-g"]
        ok = all(subprocess.run(w + x, capture_output=True).returncode == 0 for x in (["AppleLanguages", "-array", ask[1].replace("_", "-")], ["AppleLocale", ask[1]]))
    elif len(ask) == 2 and ask[0] == "clock" and ask[1] in ("24", "12"):
        ok = subprocess.run(["xcrun", "simctl", "spawn", udid, "defaults", "write", "-g", "AppleICUForce24HourTime", "-bool", "true" if ask[1] == "24" else "false"], capture_output=True).returncode == 0
    elif len(ask) == 2 and ask[0] == "disk" and ask[1] in ("full", "free"):   # a small disk of 24 MB where the app keeps its files, so that it fills up in earnest and nothing else does
        if ask[1] == "free":
            ok = undisk()
        else:
            r = subprocess.run(["xcrun", "simctl", "get_app_container", udid, BUNDLE, "groups"], capture_output=True, text=True)
            g = next((l.split("\t")[1] for l in r.stdout.splitlines() if "\t" in l and "artificial-minds" in l.split("\t")[0]), "")
            place = g + "/Library/Application Support/ArtificialMinds/store"
            if g and os.path.isdir(place):
                subprocess.run(["hdiutil", "create", "-size", "24m", "-fs", "HFS+", "-volname", "duet", "-ov", d + "/small.dmg"], capture_output=True)
                ok = subprocess.run(["hdiutil", "attach", "-nobrowse", "-mountpoint", place, d + "/small.dmg"], capture_output=True).returncode == 0
                if ok: disk = place
    elif len(ask) == 2 and ask[0] == "motion" and ask[1] in ("reduced", "full"):
        flag = "true" if ask[1] == "reduced" else "false"
        ok = all(subprocess.run(["xcrun", "simctl", "spawn", udid, "defaults", "write", "com.apple.Accessibility", k, "-bool", flag], capture_output=True).returncode == 0
                 for k in ("ReduceMotionEnabled", "ReduceMotionReduceSlideTransitionsPreference"))
        for n in ("com.apple.accessibility.cache.reduce.motion", "com.apple.accessibility.reduce.motion.status"):
            subprocess.run(["xcrun", "simctl", "spawn", udid, "notifyutil", "-p", n], capture_output=True)
    elif len(ask) == 2 and ask[0] == "browse" and re.fullmatch(r"[A-Za-z0-9_/-]+\.html(#[A-Za-z0-9_-]+)?", ask[1]):   # the site's copy on this machine, in the simulator's Safari
        ok = subprocess.run(["xcrun", "simctl", "openurl", udid, f"http://127.0.0.1:{port}/{ask[1]}"], capture_output=True).returncode == 0
    elif len(ask) == 2 and ask[0] == "live" and re.fullmatch(r"([A-Za-z0-9_/-]+\.html(#[A-Za-z0-9_-]+)?)?", ask[1]):   # a page of the live site
        ok = subprocess.run(["xcrun", "simctl", "openurl", udid, "https://artificial-minds.org/" + ask[1]], capture_output=True).returncode == 0
    elif ask == ["busy", "apps"]:   # other apps of this simulator start one after another, while the page is in use
        for b in ("com.apple.Maps", "com.apple.mobileslideshow", "com.apple.Preferences", "com.apple.mobilecal", "com.apple.Health"):
            subprocess.Popen(["xcrun", "simctl", "spawn", udid, "launchctl", "print", "system"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            subprocess.Popen(["xcrun", "simctl", "launch", udid, b], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        ok = True
    elif len(ask) == 2 and ask[0] == "load" and ask[1] in ("on", "off"):   # work for this simulator's processors: at most 25 seconds
        if ask[1] == "on":
            for _ in range(6): subprocess.Popen(["perl", "-e", "alarm 25; 1 while 1"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        ok = True
    elif len(ask) == 2 and ask[0] == "net" and ask[1] in ("fast", "phone", "slow", "cutindex", "cutall", "none"):
        with open(d + "/net", "w") as f: f.write(ask[1])
        ok = True
    elif len(ask) == 3 and ask[0] == "film" and re.fullmatch(r"\d+", ask[1]) and re.fullmatch(r"[a-z0-9-]+", ask[2]):
        stop()
        folder = d + ("/private" if ask[2].startswith("private-") else "/out/" + ask[1])
        os.makedirs(folder, exist_ok=True)
        log = d + "/film.log"
        film = subprocess.Popen(["xcrun", "simctl", "io", udid, "recordVideo", "--codec=h264", "--force"] + (["--display=" + open(d + "/display").read().strip()] if os.path.exists(d + "/display") else []) + [f"{folder}/{ask[2]}.mp4"],
                                stdout=open(log, "w"), stderr=subprocess.STDOUT)
        for _ in range(100):
            if "Recording started" in open(log).read(): ok = True; break
            if film.poll() is not None: break
            time.sleep(0.1)
        if not ok: more = " " + re.sub(r"/\S+|[0-9A-F]{8}-[0-9A-F-]{27}", "#", " / ".join(open(log).read().split("\n")))[:400]   # what the tool said, with no path and no name
    elif len(ask) == 2 and ask[0] == "site" and re.fullmatch(r"[a-z0-9]+", ask[1]):   # which state of the site's copy answers
        with open(d + "/which", "w") as f: f.write(ask[1])
        ok = True
    elif len(ask) == 2 and ask[0] == "asked" and re.fullmatch(r"[a-z0-9-]+", ask[1]):   # what the app asked the site for since the last time: path, answer, state
        import glob
        with open(d + "/mirror.log") as f: f.seek(told); new = f.read(); told = f.tell()
        rows = re.findall(r'"(GET|HEAD) (\S+) HTTP[^"]*" (\d+) (\w+)', new)
        with open(sorted(glob.glob(d + "/out/*"), key=lambda v: int(os.path.basename(v)))[-1] + f"/kept-asked-{ask[1]}.txt", "w") as f:
            f.write("\n".join(f"{c} {s} {p}" for _, p, c, s in rows) or "nothing was asked for")
        ok = True; more = f" {len(rows)} requests: " + " ".join(f"{p.split('/')[-1][:44]}={c}" for _, p, c, _ in rows[:14])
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
    elif len(ask) == 2 and ask[0] in ("start", "startnow") and re.fullmatch(r"[a-z:-]+|at:[0-9]{1,5}|[A-Z,]+", ask[1]):   # a cold launch by the system's own tool, which waits for nothing
        cmd = ["xcrun", "simctl", "launch", "--terminate-running-process", udid, BUNDLE] + asked(ask[1])
        if ask[0] == "startnow": subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL); ok = True
        else:
            r = subprocess.run(cmd, capture_output=True, text=True, timeout=30); ok = r.returncode == 0; more = " " + (r.stdout.split() or ["none"])[-1]
    elif ask == ["resume"]:
        r = subprocess.run(["xcrun", "simctl", "launch", udid, BUNDLE] + asked("plain"), capture_output=True, text=True, timeout=30)
        ok = r.returncode == 0; more = " " + (r.stdout.split() or ["none"])[-1]
    elif ask == ["pid"]: ok = True; more = " " + pid()
    elif len(ask) == 2 and ask[0] == "crashes" and re.fullmatch(r"[a-z0-9-]+", ask[1]):   # this simulator's own crash reports since the start: the kind and the names of the functions, no path
        import glob, json
        time.sleep(4); out = []
        for f in sorted(glob.glob(os.path.expanduser("~/Library/Logs/DiagnosticReports/ArtificialMinds*.ips"))):
            if os.path.getmtime(f) < T0: continue
            text = open(f, errors="replace").read()
            if udid not in text: continue
            try:
                body = json.loads(text.split("\n", 1)[1]); images = body.get("usedImages", [])
                out.append(f"report: {body.get('exception')} {({k: v for k, v in (body.get('termination') or {}).items() if k in ('code', 'namespace', 'indicator')})}")
                out.append("up for " + str(body.get("procLaunch", ""))[11:23] + " to " + str(body.get("captureTime", ""))[11:23])
                for k, v in (body.get("asi") or {}).items(): out.append(re.sub(r"\S*/\S*", "~", f"{k}: {v}"))
                for x in (body.get("lastExceptionBacktrace") or [])[:30]: out.append(f"  last exception: {images[x['imageIndex']].get('name')} {x.get('symbol')} {os.path.basename(x.get('sourceFile') or '')}:{x.get('sourceLine')}")
                for x in body["threads"][body.get("faultingThread", 0)]["frames"][:40]: out.append(f"  {images[x['imageIndex']].get('name')} {x.get('symbol')} {os.path.basename(x.get('sourceFile') or '')}:{x.get('sourceLine')}")
            except Exception as e: out.append("a report that could not be read: " + type(e).__name__)
        with open(sorted(glob.glob(d + "/out/*"), key=lambda v: int(os.path.basename(v)))[-1] + f"/crashes-{ask[1]}.txt", "w") as f: f.write("\n".join(out) or "no crash report of the app on this simulator")
        ok = True; more = f" {sum(x.startswith('report') for x in out)} reports"
    elif ask == ["group", "read"]:   # what the widget wrote down as its first day, and the order of days that is kept
        g = group_(); f = g + "/widget-first-day.txt"; i = g + "/index/index.json"
        ok = bool(g); more = " first day " + (open(f).read()[:12] if os.path.exists(f) else "none") + ", list " + ("none" if not os.path.exists(i) else "kept, order " + str((json.load(open(i)).get("rotation") or {}).get("ids", ["the app's own"])[:3]))
    elif len(ask) == 2 and ask[0] == "begun" and re.fullmatch(r"none|\d{4}-\d\d-\d\d", ask[1]):   # the first day, as it stands after days with the widget
        g = group_(); f = g + "/widget-first-day.txt"
        if g:
            os.makedirs(g, exist_ok=True)
            if ask[1] == "none": os.path.exists(f) and os.remove(f)
            else: open(f, "w").write(ask[1])
            ok = True
    elif len(ask) == 2 and ask[0] == "pick" and re.fullmatch(r"[a-z0-9,-]+", ask[1]):   # the day's picture, by an order in the list that the app keeps, and a first day long past
        g = group_(); i = g + "/index/index.json"
        if g:
            os.makedirs(g + "/index", exist_ok=True)
            src = i if os.path.exists(i) else subprocess.run(["xcrun", "simctl", "get_app_container", udid, BUNDLE, "app"], capture_output=True, text=True).stdout.strip() + "/Starter/app.json"
            v = json.load(open(src)); off = int(open(d + "/offset").read()) if os.path.exists(d + "/offset") else -time.timezone
            v["rotation"] = {"start": time.strftime("%Y-%m-%d", time.gmtime(time.time() + off)), "ids": ask[1].split(",")}
            open(i, "w").write(json.dumps(v, ensure_ascii=False)); open(g + "/widget-first-day.txt", "w").write("2026-12-01"); ok = True
    elif len(ask) == 2 and ask[0] == "media" and re.fullmatch(r"[a-z]+", ask[1]):   # a made picture for the wallpaper
        ok = subprocess.run(["xcrun", "simctl", "addmedia", udid, f"{d}/../../.github/duet/wall/{ask[1]}.jpg"], capture_output=True, timeout=60).returncode == 0
    elif ask == ["inject", "on"]:   # from now on the app gets its switches also when it is started by its icon (start.m); tried on Settings first
        base = os.path.dirname(d)
        subprocess.run(["xcrun", "simctl", "spawn", udid, "launchctl", "setenv", "DYLD_INSERT_LIBRARIES", base + "/start.dylib"], capture_output=True, timeout=20)
        seen = lambda: open(f"{base}/started-{udid}.txt").read() if os.path.exists(f"{base}/started-{udid}.txt") else ""
        was = len(seen())
        subprocess.run(["xcrun", "simctl", "launch", "--terminate-running-process", udid, "com.apple.Preferences"], capture_output=True, timeout=30)
        for _ in range(60):
            if len(seen()) > was: ok = True; break
            time.sleep(0.1)
        subprocess.run(["xcrun", "simctl", "terminate", udid, "com.apple.Preferences"], capture_output=True, timeout=20)
        if not ok: subprocess.run(["xcrun", "simctl", "spawn", udid, "launchctl", "unsetenv", "DYLD_INSERT_LIBRARIES"], capture_output=True, timeout=20)
        more = " " + seen()[was:].strip()[:80]
    elif ask[:1] == ["switches"] and all(re.fullmatch(r"[A-Za-z0-9,:-]+", x) for x in ask[1:]):   # what a start by the icon gets; "switches plain" for the site's copy alone; "probe" last puts probe.m beside the app
        base = os.path.dirname(d); words = [x for x in ask[1:] if x not in ("plain", "probe")]
        with open(f"{base}/args-{udid}.txt", "w") as f: f.write(" ".join(["-uiTestingSiteAt", port] + words) + "\n" + (d + "/probe.txt" if "probe" in ask else "") + "\n")
        ok = True
    elif ask == ["started"]:
        f = f"{os.path.dirname(d)}/started-{udid}.txt"; rows = open(f).read().splitlines() if os.path.exists(f) else []
        ok = True; more = f" {len(rows)} " + (rows[-1] if rows else "none")
    elif ask == ["displays"]:
        r = subprocess.run(["xcrun", "simctl", "io", udid, "enumerate"], capture_output=True, text=True, timeout=30)
        ok = r.returncode == 0; more = " " + " | ".join(l.strip() for l in r.stdout.splitlines() if re.search(r"Port|Class|Display class|Default width|Default height|Power state|Screen ID|UUID|Name", l))[:3000]
        more = re.sub(r"[0-9A-F]{8}-[0-9A-F-]{27}", "#", more)
    elif len(ask) == 2 and ask[0] == "display" and re.fullmatch(r"[a-z0-9]+", ask[1]):   # which of the Duo's two screens a film takes
        if ask[1] == "any": os.path.exists(d + "/display") and os.remove(d + "/display")
        else: open(d + "/display", "w").write(ask[1])
        ok = True
    elif ask == ["bar", "store"]:   # the status bar as the store shows it: 9:41, a full battery with no charging sign, full signal
        ok = subprocess.run(["xcrun", "simctl", "status_bar", udid, "override", "--time", "9:41", "--batteryState", "discharging", "--batteryLevel", "100", "--dataNetwork", "wifi", "--wifiMode", "active", "--wifiBars", "3", "--cellularMode", "active", "--cellularBars", "4"], capture_output=True, timeout=40).returncode == 0
    elif len(ask) == 2 and ask[0] == "png" and re.fullmatch(r"[a-z0-9-]+", ask[1]):   # the whole screen at its full size, with no mask for the corners
        import glob
        to = sorted(glob.glob(d + "/out/*"), key=lambda v: int(os.path.basename(v)))[-1] + "/" + ask[1] + ".png"
        r = subprocess.run(["xcrun", "simctl", "io", udid, "screenshot", "--type=png", "--mask=ignored", to], capture_output=True, text=True, timeout=40); ok = r.returncode == 0
        if ok: more = " " + " ".join(subprocess.run(["sips", "-g", "pixelWidth", "-g", "pixelHeight", "-g", "hasAlpha", to], capture_output=True, text=True).stdout.split()[-6:])
    elif ask == ["end", "app"]:
        ok = subprocess.run(["xcrun", "simctl", "terminate", udid, BUNDLE], capture_output=True, timeout=30).returncode == 0
    elif ask[:1] == ["cut"]:
        ok = stop()
    with open(d + "/host.tmp", "w") as f: f.write("ok" + more if ok else "refused" + more)
    os.replace(d + "/host.tmp", d + "/host.done")
stop()
undisk()
