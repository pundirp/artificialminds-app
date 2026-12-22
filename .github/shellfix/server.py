"""Temporary test server on 127.0.0.1 for ShellFixTests' Keep test: the bundled index, and for every picture a drawing
of its own with the weight of a real one (about 445 kB), so the kept gallery weighs what Settings says. Nothing else."""
import glob, http.server, struct, sys, urllib.parse
from pathlib import Path
root = Path(sys.argv[1])
jpg = next(Path(p).read_bytes() for p in sorted(glob.glob(str(root / "Starter/files/*.jpg"))))
webp = next(Path(p).read_bytes() for p in sorted(glob.glob(str(root / "Starter/files/*.webp"))))

def heavy(path):
    size = 60_000 if path.endswith("w.jpg") else 445_000
    out, left, tag = [jpg[:2]], max(0, size - len(jpg)), path.encode()
    while left > 0:
        n = min(65_000, left); left -= n
        body = (tag * (n // len(tag) + 1))[:n]
        out.append(b"\xff\xfe" + struct.pack(">H", n + 2) + body)
    return b"".join(out) + jpg[2:]

class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        path = urllib.parse.urlsplit(self.path).path
        kind, body = "text/html", None
        if path in ("/app.json", "/search-index.json"):
            kind, body = "application/json", (root / "Starter" / path[1:]).read_bytes()
        elif path.endswith((".jpg", ".jpeg")): kind, body = "image/jpeg", heavy(path)
        elif path.endswith(".webp"): kind, body = "image/webp", webp
        self.send_response(200 if body else 404)
        body = body or b"no"
        self.send_header("Content-Type", kind); self.send_header("Content-Length", str(len(body))); self.end_headers()
        self.wfile.write(body)
    def log_message(self, *a): pass

s = http.server.ThreadingHTTPServer(("127.0.0.1", 0), H)
Path(sys.argv[2]).write_text(str(s.server_address[1]))
s.serve_forever()
