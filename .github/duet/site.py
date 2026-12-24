# The site's copy on 127.0.0.1, for one simulator, at the speed a phone has or at once.
# Usage: site.py PORT SITE_FOLDER WALK_FOLDER. The speed is in WALK_FOLDER/net: "fast", or "phone" (0.15 s before each answer,
# then 1200 KB a second), or "slow" (0.4 s, 250 KB a second).
import http.server, sys, time
port, site, walk = int(sys.argv[1]), sys.argv[2], sys.argv[3]
SPEED = {"phone": (0.15, 1200_000), "slow": (0.4, 250_000)}
class H(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *a, **k):   # WALK_FOLDER/which names the copy served now: site, or an earlier state of it
        try: w = open(walk + "/which").read().strip()
        except OSError: w = "site"
        super().__init__(*a, directory=site + "/../" + (w if w in ("site", "site2") else "site"), **k)
    def pace(self):
        try: return SPEED.get(open(walk + "/net").read().strip())
        except OSError: return None
    def end_headers(self):
        # A browser that looks at the copy may ask this machine alone: no counter, no other host, never the live site.
        if "Safari/" in self.headers.get("User-Agent", "") if self.headers else False:
            self.send_header("Content-Security-Policy", "default-src 'self' 'unsafe-inline' 'unsafe-eval' data: blob:; form-action 'none'")
        super().end_headers()
    def send_head(self):
        p = self.pace()
        if p: time.sleep(p[0])
        return super().send_head()
    def copyfile(self, src, out):
        p = self.pace()
        if not p: return super().copyfile(src, out)
        while True:
            b = src.read(p[1] // 20)
            if not b: return
            out.write(b); out.flush(); time.sleep(0.05)
class S(http.server.ThreadingHTTPServer):
    def handle_error(self, *a): pass
S(("127.0.0.1", port), H).serve_forever()
