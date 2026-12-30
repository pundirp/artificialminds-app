#!/usr/bin/env python3
"""The test server for the follow-the-site UI test: serves one version of a small site at a time, on 127.0.0.1 only.

  python3 Testing/follow-site/site-server.py SITES_FOLDER PORT_FILE LOG_FILE

SITES_FOLDER holds the versions make-sites.py wrote (a, b, bad-html, bad-half). The server starts on version a, binds
127.0.0.1 on a free port and writes the port to PORT_FILE. It answers GET like GitHub Pages: the file at the path (the
query is ignored, as for the app's ?h= retry), a quoted SHA-256 ETag, 304 for a matching If-None-Match, 404 when there
is no file. Two control addresses, for the test only:
  /__am/use?v=<version>          switches the version served (answers "ok <version>")
  /__am/count?path=<path>        how many times that path was asked for so far
  /__am/hold?s=<seconds>         app.json is answered only after so many seconds (0: at once)
  /__am/expect                   the expect.json make-sites.py wrote (what the test checks)
It logs one line per request to LOG_FILE (method, path, status, bytes, version). It is stopped by its starter.
"""
import hashlib
import http.server
import os
import sys
import threading
import time
from urllib.parse import urlsplit, parse_qs, unquote

TYPES = {".html": "text/html; charset=utf-8", ".json": "application/json", ".css": "text/css", ".js": "text/javascript",
         ".webp": "image/webp", ".jpg": "image/jpeg", ".jpeg": "image/jpeg", ".png": "image/png", ".svg": "image/svg+xml",
         ".ico": "image/x-icon", ".woff2": "font/woff2", ".woff": "font/woff", ".mp4": "video/mp4"}

root, port_file, log_file = sys.argv[1], sys.argv[2], sys.argv[3]
state = {"v": "a", "counts": {}}
lock = threading.Lock()


class Handler(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.0"

    def answer(self, status, body=b"", headers=None):
        self.send_response(status)
        for k, v in (headers or {}).items():
            self.send_header(k, v)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(body)
        with lock, open(log_file, "a") as f:
            f.write(f"{self.command} {urlsplit(self.path).path} {status} {len(body)} {state['v']}\n")

    def do_GET(self):
        u = urlsplit(self.path)
        q = parse_qs(u.query)
        if u.path == "/__am/use":
            v = (q.get("v") or [""])[0]
            if not os.path.isdir(os.path.join(root, v)) or "/" in v or v.startswith("."):
                return self.answer(400, b"no such version")
            with lock:
                state["v"] = v
            return self.answer(200, f"ok {v}".encode())
        if u.path == "/__am/hold":
            with lock:
                state["hold"] = float((q.get("s") or ["0"])[0])
            return self.answer(200, b"ok")
        if u.path == "/__am/expect":
            with open(os.path.join(root, "expect.json"), "rb") as f:
                return self.answer(200, f.read(), {"Content-Type": "application/json"})
        if u.path == "/__am/count":
            p = (q.get("path") or [""])[0]
            with lock:
                n = state["counts"].get(p, 0)
            return self.answer(200, str(n).encode())
        if u.path == "/__am/signin":
            with lock:
                state["signin"] = (q.get("s") or ["0"])[0] == "1"
            return self.answer(200, b"ok")
        path = unquote(u.path)
        with lock:
            state["counts"][path] = state["counts"].get(path, 0) + 1
            v = state["v"]
        if state.get("signin"):
            return self.answer(200, b"<!DOCTYPE html><title>Sign in</title>", {"Content-Type": "text/html; charset=utf-8"})
        if path == "/app.json":
            time.sleep(state.get("hold", 0))
        rel = path.lstrip("/") or "index.html"
        base = os.path.realpath(os.path.join(root, v))
        file = os.path.realpath(os.path.join(base, rel))
        if not file.startswith(base + os.sep) or not os.path.isfile(file):
            return self.answer(404, b"not found", {"Content-Type": "text/html; charset=utf-8"})
        with open(file, "rb") as f:
            body = f.read()
        etag = '"' + hashlib.sha256(body).hexdigest()[:32] + '"'
        if self.headers.get("If-None-Match") == etag:
            return self.answer(304, b"", {"ETag": etag})
        ext = os.path.splitext(file)[1].lower()
        self.answer(200, body, {"Content-Type": TYPES.get(ext, "application/octet-stream"), "ETag": etag})

    do_HEAD = do_GET

    def log_message(self, *args):
        pass


server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
with open(port_file, "w") as f:
    f.write(str(server.server_address[1]))
server.serve_forever()
