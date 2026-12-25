#!/usr/bin/env python3
"""The made-up sites of the older screen tests, on 127.0.0.1 alone, for as long as the caller lives.

  python3 Tests/full/servers.py FOLDER          from the top of the repository

It writes FOLDER/ports.env, one NAME=port a line, when every one of them answers. Nothing here asks an outside host.
  AM_OLD_SITE_PORT       the app's own bundle served as the website. UITests/AMCutOff.m sends every older test there that would
                         otherwise ask the live site
  AM_SITE_PORT           a site that changes under the app (Testing/follow-site), for FollowTheSiteUITests and SeamFixTests
  AM_KEEP_PORT           the same as the first, for ShellFixTests/testNothingLeftToKeep, which keeps everything
  AM_BAD_GALLERY_PORT    the first picture of the Gallery is no picture (Testing/bad-gallery), for GalleryFailureTests
  AM_FILM_PORT           larger pictures come late (Testing/viewer-film), for ViewerFilmTests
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
    """{path on the website: file in the bundle}. A picture in a size that the app does not carry is its nearest small copy."""
    files = {}
    for manifest, key, folder in (("Starter/files/manifest.json", "files", "Starter/files"), ("Pages/manifest.json", "pages", "Pages")):
        with open(os.path.join(root, manifest), encoding="utf-8") as f:
            for address, entry in json.load(f)[key].items():
                files[unquote(address[len(SITE):])] = os.path.join(root, folder, entry if isinstance(entry, str) else entry["name"])
    files["/app.json"] = os.path.join(root, "Starter", "app.json")
    files["/search-index.json"] = os.path.join(root, "Starter", "search-index.json")
    with open(files["/app.json"], encoding="utf-8") as f:
        index = json.load(f)
    for picture in index["pictures"]:
        paths = [unquote(urlparse(u).path) for u in [picture["file"], *picture["sizes"].values()]]
        small = next((files[p] for p in paths if p in files), None)
        for p in paths:
            if small:
                files.setdefault(p, small)
    return files


def serve(files):
    class Site(http.server.BaseHTTPRequestHandler):
        def do_GET(self):
            file = files.get(unquote(self.path.split("?")[0]))
            body = b""
            if file:
                with open(file, "rb") as f:
                    body = f.read()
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


def child(words, port_file):
    """Starts one of the servers in Testing/ and waits for the port it writes."""
    p = subprocess.Popen([sys.executable, *words], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    for _ in range(200):
        if os.path.exists(port_file):
            with open(port_file, encoding="utf-8") as f:
                text = f.read().strip()
            if text:
                return p, int(text)
        if p.poll() is not None:
            break
        time.sleep(0.05)
    p.kill()
    raise SystemExit(1)


def main(folder, stay=True):
    signal.signal(signal.SIGTERM, lambda *a: sys.exit(0))          # so that the servers it started end with it
    os.makedirs(folder, exist_ok=True)
    f = lambda name: os.path.join(folder, name)
    files = bundle(os.getcwd())
    ports = {"AM_OLD_SITE_PORT": serve(files), "AM_KEEP_PORT": serve(files)}
    subprocess.run([sys.executable, "Testing/follow-site/make-sites.py", f("sites")], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    children = []
    for name, words in (("AM_SITE_PORT", ["Testing/follow-site/site-server.py", f("sites"), f("follow.port"), f("follow.log")]),
                        ("AM_BAD_GALLERY_PORT", ["Testing/bad-gallery/server.py", f("bad.port")]),
                        ("AM_FILM_PORT", ["Testing/viewer-film/server.py", f("film.port")])):
        p, ports[name] = child(words, words[-2] if name == "AM_SITE_PORT" else words[-1])
        children.append(p)
    with open(f("ports.tmp"), "w", encoding="utf-8") as out:
        out.write("".join(f"{k}={v}\n" for k, v in ports.items()))
    os.rename(f("ports.tmp"), f("ports.env"))
    try:
        began = os.getppid()
        while stay and os.getppid() == began:           # the caller is gone: so is this
            time.sleep(1)
    finally:
        for p in children:
            p.kill()
    return ports


if __name__ == "__main__":
    main(os.path.abspath(sys.argv[1]))
