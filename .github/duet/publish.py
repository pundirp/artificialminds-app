"""Takes a walk run's rounds as they finish, scales the pictures to at most 900 px and pushes them to duet/shots.

Runs on GitHub's Linux machine beside the walk, with the job's own token (no repository secret). It writes one folder
per run and round and pushes to duet/shots alone. Usage: publish.py RUN_ID [--once]. REPO and GH_TOKEN in the environment.
"""
import io, json, os, re, subprocess, sys, time, zipfile
import urllib.request
from PIL import Image
try: import imageio_ffmpeg; FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()
except ImportError: FFMPEG = "ffmpeg"

run, once = sys.argv[1], "--once" in sys.argv
APP = re.search(r"^app: (.+)$", open(os.path.dirname(os.path.abspath(__file__)) + "/run.txt").read(), re.M).group(1)
repo, token = os.environ["REPO"], os.environ["GH_TOKEN"]
assert re.fullmatch(r"\d+", run)


def api(path):
    r = urllib.request.Request("https://api.github.com/repos/" + repo + path,
                               headers={"Authorization": "Bearer " + token, "Accept": "application/vnd.github+json"})
    for n in range(20):   # GitHub answers 503 now and then
        try: return json.load(urllib.request.urlopen(r, timeout=60))
        except OSError:
            if n == 19: raise
            time.sleep(5 + 2 * n)


def git(*a, ok=True):
    r = subprocess.run(["git", "-C", "shots", *a], capture_output=True, text=True)
    if ok and r.returncode:
        raise SystemExit("git " + a[0] + " failed")
    return r


def setup():
    subprocess.run(["git", "init", "-q", "-b", "duet/shots", "shots"], check=True)
    git("remote", "add", "origin", f"https://github.com/{repo}.git")
    git("config", "user.name", "Claude")
    git("config", "user.email", "noreply@anthropic.com")
    git("config", "http.https://github.com/.extraheader", "AUTHORIZATION: basic " +
        __import__("base64").b64encode(("x-access-token:" + token).encode()).decode())
    git("config", "remote.origin.promisor", "true"); git("config", "remote.origin.partialclonefilter", "blob:none")   # the branch is large: only this run's own folder is brought
    git("sparse-checkout", "set", "--no-cone", f"/{run}/")
    if git("fetch", "-q", "--depth", "1", "--filter=blob:none", "origin", "duet/shots", ok=False).returncode == 0:
        git("reset", "-q", "--hard", "FETCH_HEAD")


def scaled(im, long=1200):
    k = min(1, long / max(im.size))
    return im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)


def take(name, art):
    for n in range(12):   # an artifact's file can take a moment to be ready
        r = subprocess.run(["gh", "api", f"repos/{repo}/actions/artifacts/{art}/zip"], capture_output=True)
        if r.returncode == 0: break
        time.sleep(5 + n)
    else:
        print("DUET could not read", name, flush=True); return
    out = r.stdout
    z = zipfile.ZipFile(io.BytesIO(out))
    made = 0
    rows = {}
    for n in sorted(z.namelist()):
        parts = n.split("/")
        if re.fullmatch(r"sealed-[a-z]+", n):   # brief 15: a round of pages that are not live yet, sealed on the Mac
            os.makedirs(f"shots/{run}/{name}", exist_ok=True); open(f"shots/{run}/{name}/{n}", "wb").write(z.read(n)); continue
        if len(parts) == 1 and n.endswith(".txt"):
            folder = f"shots/{run}/{name}"; os.makedirs(folder, exist_ok=True)
            open(f"{folder}/{os.path.basename(n)}", "wb").write(z.read(n)); continue
        if n.endswith(".jpg") and "sealedpic" in n and re.fullmatch(r"[a-z]+/[A-Za-z0-9._-]+", n):   # a page that holds a person's name: the picture goes out sealed, for the walker's own eyes
            folder = f"shots/{run}/{name}/{parts[0]}"; os.makedirs(folder, exist_ok=True)
            subprocess.run(["openssl", "smime", "-encrypt", "-aes256", "-binary", "-outform", "DER", "-out", f"{folder}/{parts[1][:-4]}.sealedjpg", os.path.dirname(os.path.abspath(__file__)) + "/lists.pem"], input=z.read(n), check=True)
            continue
        if re.search(r"about", n) and not re.search(r"viewer-about|still-point|about-back|-moves[.-]", n): continue   # the About page holds a person's name
        if len(parts) != 2 or not re.fullmatch(r"[a-z]+", parts[0]) or not re.fullmatch(r"[A-Za-z0-9._-]+", parts[1]): continue
        folder = f"shots/{run}/{name}/{parts[0]}"; os.makedirs(folder, exist_ok=True)
        if n.endswith(".txt") and parts[1] != "log.txt" and not parts[1].startswith(("crashes-", "kept-")):   # a person's name can stand in a list of screen elements: it goes out sealed, for the walker's own eyes
            pem = os.path.dirname(os.path.abspath(__file__)) + "/lists.pem"
            subprocess.run(["openssl", "smime", "-encrypt", "-aes256", "-binary", "-outform", "DER", "-out", f"{folder}/{parts[1][:-4]}.sealed", pem], input=z.read(n), check=True)
            continue
        if n.endswith((".txt", ".csv")):
            open(f"{folder}/{parts[1]}", "wb").write(re.sub(rb", by [A-Z][a-z]+(?=: 70 Books)", b"", z.read(n)))
        elif n.endswith(".jpg"):
            im = Image.open(io.BytesIO(z.read(n))).convert("RGB")
            (im if "-slit" in n else scaled(im)).save(f"{folder}/{parts[1]}", quality=50, optimize=True); made += 1
            rows.setdefault(parts[0], []).append(parts[1])
            if False:   # a closer look: the two halves
                w, h = im.size
                boxes = [(0, 0, w, h // 2 + 20), (0, h // 2 - 20, w, h)] if h > w else [(0, 0, w // 2 + 20, h), (w // 2 - 20, 0, w, h)]
                os.makedirs(folder + "/close", exist_ok=True)
                for tag, b in zip("ab", boxes):
                    scaled(im.crop(b)).save(f"{folder}/close/{parts[1][:-4]}-{tag}.jpg", quality=50, optimize=True)
        elif n.endswith(".mp4") and re.fullmatch(r"(home|grid|viewer|still|film)-[a-z0-9-]+\.mp4", parts[1]):   # films of the tabs, never of About
            open("film.mp4", "wb").write(z.read(n))
            r = subprocess.run([FFMPEG, "-v", "error", "-y", "-i", "film.mp4", "-fps_mode", "passthrough", "-enc_time_base", "1:600", "-video_track_timescale", "600", "-vf", "scale=500:-2", "-c:v", "libx264", "-bf", "0", "-crf", "20",
                                "-preset", "medium", "-an", "-movflags", "+faststart", f"{folder}/{parts[1]}"], capture_output=True)
            print("DUET film", name, n, "kept" if r.returncode == 0 else "could not be made smaller", flush=True)
    for key, files in rows.items():
        log = ""
        try: log = z.read(f"{key}/log.txt").decode()
        except KeyError: pass
        with open(f"shots/{run}/{name}/{key}/index.md", "w") as f:
            f.write(f"# Run {run}, {name}, {key}\n\nApp: {APP}. Each picture's name is its step's name in the list below.\n\n## Steps and what the walker did\n\n```\n{log}```\n\n## Pictures\n\n")
            for p in files: f.write(f"- {p}\n")
    git("add", "-A")
    if git("commit", "-q", "-m", f"[Duet] Pictures of run {run}, {name} (app: {APP})", ok=False).returncode:
        print("DUET nothing new in", name, flush=True); return
    for _ in range(6):
        if git("push", "-q", "origin", "HEAD:refs/heads/duet/shots", ok=False).returncode == 0:
            print("DUET published", name, made, "pictures", flush=True); return
        git("fetch", "-q", "--depth", "1", "--filter=blob:none", "origin", "duet/shots", ok=False)
        # Only this round's folder goes on top of what is there now, so nothing that was taken out comes back.
        here = git("rev-parse", "HEAD").stdout.strip()
        git("reset", "-q", "--hard", "FETCH_HEAD"); git("checkout", here, "--", f"{run}/{name}"); git("add", "-A")
        git("commit", "-q", "-m", f"[Duet] Pictures of run {run}, {name} (app: {APP})", ok=False)
        time.sleep(3)
    print("DUET could not push", name, flush=True)


setup()
seen, t0 = set(), time.time()
while time.time() - t0 < 19000:
    arts = [a for a in api(f"/actions/runs/{run}/artifacts?per_page=100")["artifacts"] if re.fullmatch(r"round-\d+", a["name"])]
    new = sorted((a for a in arts if a["name"] not in seen), key=lambda a: a["id"])
    for a in new:
        seen.add(a["name"]); take(a["name"], a["id"])
    if once: break
    if not new:
        jobs = [j for j in api(f"/actions/runs/{run}/jobs?per_page=50")["jobs"] if j["name"].startswith("Walk")]
        if jobs and all(j["status"] == "completed" for j in jobs): break
        time.sleep(4)
