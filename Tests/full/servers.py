#!/usr/bin/env python3
"""The made-up sites of a few screen tests, on 127.0.0.1 alone, for as long as the caller lives.

  python3 Tests/full/servers.py FOLDER          from the top of the repository. Tests/gate/run_tests.sh calls it

It writes FOLDER/ports.env, one NAME=port a line, when every one of them answers. Nothing here asks an outside host.
  AM_KEEP_PORT           the app's own bundle served as the website, for the tests that keep it all or lose the connection
  AM_SITE_PORT           a site that changes under the app (Testing/follow-site), for FollowTheSiteTests
  AM_BAD_GALLERY_PORT    the first picture of the Gallery is no picture but a web page, as a captive network sends, for ViewerTests
"""
import http.server
import json
import os
import signal
import subprocess
import sys
import threading
import time
from urllib.parse import unquote, urlparse

SITE = "https://artificial-minds.org"
TYPES = {".html": "text/html; charset=utf-8", ".css": "text/css", ".js": "text/javascript", ".json": "application/json", ".webp": "image/webp",
         ".jpg": "image/jpeg", ".png": "image/png", ".svg": "image/svg+xml", ".woff2": "font/woff2", ".mp4": "video/mp4", ".avif": "image/avif"}


def bundle(root):
    """({path on the website: file in the bundle}, the paths of the pictures in a size that the app does not carry, those of the
    Gallery's first picture). Such a picture is its small copy, with a few bytes at its end that make it a file of its own."""
    files, copies = {}, set()
    for manifest, key, folder in (("Starter/files/manifest.json", "files", "Starter/files"), ("Pages/manifest.json", "pages", "Pages")):
        with open(os.path.join(root, manifest), encoding="utf-8") as f:
            for address, entry in json.load(f)[key].items():
                files[unquote(address[len(SITE):])] = os.path.join(root, folder, entry if isinstance(entry, str) else entry["name"])
    files["/app.json"] = os.path.join(root, "Starter", "app.json")
    files["/search-index.json"] = os.path.join(root, "Starter", "search-index.json")
    with open(files["/app.json"], encoding="utf-8") as f:
        index = json.load(f)
    names = [[unquote(urlparse(u).path) for u in [p["file"], *p["sizes"].values()]] for p in index["pictures"]]
    for paths in names:
        small = next((files[p] for p in paths if p in files), None)
        for p in [p for p in paths if small and p not in files]:
            files[p] = small
            copies.add(p)
    return files, copies, names[0]


def serve(files, copies, bad=()):
    class Site(http.server.BaseHTTPRequestHandler):
        def do_GET(self):
            path = unquote(self.path.split("?")[0])
            file, body = files.get(path), b""
            if path in bad:
                file, body = "sign-in.html", b"<!DOCTYPE html><title>Sign in</title>"
            elif file:
                with open(file, "rb") as f:
                    body = f.read() + (path.encode() if path in copies else b"")
            self.send_response(200 if file else 404)
            self.send_header("Content-Type", TYPES.get(os.path.splitext(file or "")[1].lower(), "application/octet-stream"))
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def log_message(self, *a):
            pass
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Site)
    server.daemon_threads = True
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server.server_port


def main(folder):
    signal.signal(signal.SIGTERM, lambda *a: sys.exit(0))          # so that the servers it started end with it
    os.makedirs(folder, exist_ok=True)
    f = lambda name: os.path.join(folder, name)
    files, copies, first = bundle(os.getcwd())
    ports = {"AM_KEEP_PORT": serve(files, copies), "AM_BAD_GALLERY_PORT": serve(files, copies, first)}
    subprocess.run([sys.executable, "Testing/follow-site/make-sites.py", f("sites")], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    changing = subprocess.Popen([sys.executable, "Testing/follow-site/site-server.py", f("sites"), f("follow.port"), f("follow.log")],
                                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    while changing.poll() is None and not (os.path.exists(f("follow.port")) and os.path.getsize(f("follow.port"))):
        time.sleep(0.05)
    with open(f("follow.port"), encoding="utf-8") as port:
        ports["AM_SITE_PORT"] = int(port.read())
    with open(f("ports.tmp"), "w", encoding="utf-8") as out:
        out.write("".join(f"{k}={v}\n" for k, v in ports.items()))
    os.rename(f("ports.tmp"), f("ports.env"))
    try:
        began = os.getppid()
        while os.getppid() == began:           # the caller is gone: so is this
            time.sleep(1)
    finally:
        changing.kill()


if __name__ == "__main__":
    main(os.path.abspath(sys.argv[1]))
