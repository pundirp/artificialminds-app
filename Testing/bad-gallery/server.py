# The site for GalleryFailureTests, on 127.0.0.1 alone, from the app's own bundled files: server.py PORTFILE
# The gallery's first picture answers with a web page at every size, as a captive network does. Every other picture is
# its real small copy. Run it from the repository root and give the test its port: TEST_RUNNER_AM_BAD_GALLERY_PORT.
import http.server, json, os, sys
from urllib.parse import unquote, urlparse

ROOT = "https://artificial-minds.org"
index = json.load(open("Starter/app.json", encoding="utf-8"))
files = {}
for manifest, key, folder in (("Starter/files/manifest.json", "files", "Starter/files/"), ("Pages/manifest.json", "pages", "Pages/")):
    for address, entry in json.load(open(manifest, encoding="utf-8"))[key].items():
        files[unquote(address[len(ROOT):])] = folder + (entry if isinstance(entry, str) else entry["name"])
files["/app.json"] = "Starter/app.json"
files["/search-index.json"] = "Starter/search-index.json"


def paths(picture):
    return [unquote(urlparse(u).path) for u in [picture["file"], *picture["sizes"].values()]]


bad = set(paths(index["pictures"][0]))
for picture in index["pictures"][1:]:
    small = files[unquote(urlparse(picture["sizes"][min(picture["sizes"], key=int)]).path)]
    for path in paths(picture):
        files.setdefault(path, small)
TYPES = {".html": "text/html; charset=utf-8", ".css": "text/css", ".js": "text/javascript", ".json": "application/json",
         ".webp": "image/webp", ".jpg": "image/jpeg", ".png": "image/png", ".svg": "image/svg+xml", ".woff2": "font/woff2"}


class Site(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        path = unquote(self.path.split("?")[0])
        if path in bad:
            status, kind, body = 200, "text/html; charset=utf-8", b"<!DOCTYPE html><title>Sign in</title>"
        elif path in files:
            status, kind = 200, TYPES.get(os.path.splitext(path)[1].lower(), "application/octet-stream")
            body = open(files[path], "rb").read()
        else:
            status, kind, body = 404, "text/plain", b""
        self.send_response(status)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *a):
        pass


server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Site)
server.daemon_threads = True
open(sys.argv[1], "w").write(str(server.server_port))
server.serve_forever()
