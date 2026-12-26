# The site from the app's own bundled copies, on 127.0.0.1 alone: server.py PORTFILE SECONDS. Every picture answers SECONDS late.
import http.server, json, os, sys, time
from urllib.parse import unquote
H = "https://artificial-minds.org"
files = {}
for k, v in json.load(open("Starter/files/manifest.json"))["files"].items(): files[unquote(k[len(H):])] = "Starter/files/" + v
for k, v in json.load(open("Pages/manifest.json"))["pages"].items(): files[unquote(k[len(H):])] = "Pages/" + v["name"]
files["/app.json"] = "Starter/app.json"; files["/search-index.json"] = "Starter/search-index.json"
types = {".html": "text/html; charset=utf-8", ".css": "text/css", ".js": "text/javascript", ".json": "application/json", ".webp": "image/webp", ".jpg": "image/jpeg",
         ".png": "image/png", ".svg": "image/svg+xml", ".woff2": "font/woff2", ".ico": "image/x-icon"}
late = float(sys.argv[2])
class S(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        p = unquote(self.path.split("?")[0]); e = os.path.splitext(p)[1].lower(); f = files.get(p)
        if not f and p.startswith("/stillpoint/") and e == ".jpg": f = files.get(p.replace("-1200w.", "-600w.") if "-1200w." in p else p[:-4] + "-600w.jpg")
        if e in (".webp", ".jpg", ".png"): time.sleep(late)
        if sys.argv[3:] == ["miss"] and e in (".webp", ".jpg", ".png") and sum(p.encode()) % 4 == 0: f = None      # an unfinished Keep
        b = open(f, "rb").read() if f else b""
        if p == "/favicon-brain.ico": f, b = p, b"\0\0\1\0"
        self.send_response(200 if f else 404); self.send_header("Content-Type", types.get(e, "application/octet-stream")); self.send_header("Content-Length", str(len(b))); self.end_headers()
        try: self.wfile.write(b)
        except Exception: pass
    def log_message(self, *a): pass
s = http.server.ThreadingHTTPServer(("127.0.0.1", 0), S); s.daemon_threads = True
open(sys.argv[1], "w").write(str(s.server_port)); s.serve_forever()
