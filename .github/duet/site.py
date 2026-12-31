# The site's copy on 127.0.0.1, for one simulator, at the speed a phone has or at once.
# Usage: site.py PORT SITE_FOLDER WALK_FOLDER. The speed is in WALK_FOLDER/net: "fast", or "phone" (0.15 s before each answer,
# then 1200 KB a second), or "slow" (0.4 s, 250 KB a second).
import hashlib, http.server, os, re, sys, time
port, site, walk = int(sys.argv[1]), sys.argv[2], sys.argv[3]
SPEED = {"phone": (0.15, 1200_000), "slow": (0.4, 250_000)}
class H(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *a, **k):   # WALK_FOLDER/which names the copy served now: site, or an earlier state of it
        try: w = open(walk + "/which").read().strip()
        except OSError: w = "site"
        self.state = w if re.fullmatch(r"[a-z0-9]+", w) else "site"
        d = os.path.join(os.path.dirname(site), self.state) if self.state in ("site", "site2") else os.path.join(os.path.dirname(site), "st", self.state)
        super().__init__(*a, directory=d if os.path.isdir(d) else site, **k)
    def do_POST(self):   # what the small script in the copy's four pages saw (spy.js): one line a fact, no name in it
        b = self.rfile.read(int(self.headers.get("Content-Length") or 0))
        if self.path == "/__spy":
            with open(walk + "/spy.log", "ab") as f: f.write(b + b"\n")
        self.send_response(204); self.send_header("Content-Length", "0"); self.end_headers()
    def net(self):
        try: return open(walk + "/net").read().strip()
        except OSError: return "fast"
    def handle_one_request(self):
        if self.net() == "none":   # no answer at all, as with a dead line
            self.close_connection = True
            return
        super().handle_one_request()
    def log_request(self, code="-", size="-"): self.log_message('"%s" %s %s', self.requestline, str(getattr(code, "value", code)), self.state)
    def pace(self):
        try: return SPEED.get(open(walk + "/net").read().strip())
        except OSError: return None
    def end_headers(self):
        # A browser that looks at the copy may ask this machine alone: no counter, no other host, never the live site.
        if "Safari/" in self.headers.get("User-Agent", "") if self.headers else False:
            self.send_header("Content-Security-Policy", "default-src 'self' 'unsafe-inline' 'unsafe-eval' data: blob:; form-action 'none'")
        if getattr(self, "tag", None): self.send_header("ETag", self.tag)
        super().end_headers()
    def send_head(self):
        p = self.pace()
        if p: time.sleep(p[0])
        self.tag = None
        f = self.translate_path(self.path)
        if os.path.isfile(f):   # as GitHub Pages: an ETag, and 304 when the app holds that copy
            with open(f, "rb") as h: self.tag = '"' + hashlib.sha256(h.read()).hexdigest()[:32] + '"'
            if self.headers.get("If-None-Match") == self.tag:
                self.send_response(304); self.send_header("Content-Length", "0"); self.end_headers()
                return None
        return super().send_head()
    def copyfile(self, src, out):
        cut = self.net()
        if cut == "cutall" or (cut == "cutindex" and self.path.split("?")[0] == "/app.json"):   # the line breaks in the middle of the answer
            b = src.read(); out.write(b[:len(b) // 2]); out.flush(); self.close_connection = True
            return
        p = self.pace()
        if not p: return super().copyfile(src, out)
        while True:
            b = src.read(p[1] // 20)
            if not b: return
            out.write(b); out.flush(); time.sleep(0.05)
class S(http.server.ThreadingHTTPServer):
    def handle_error(self, *a): pass
S(("127.0.0.1", port), H).serve_forever()
