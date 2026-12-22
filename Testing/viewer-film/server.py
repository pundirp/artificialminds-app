# The picture server of ViewerFilmTests, on 127.0.0.1 alone: the larger files are the app's own small copies, 1.5 s late,
# so the pixels are the same and any change on the screen comes from the app. Everything else is 404.
import http.server, json, sys, time
from urllib.parse import unquote
m = json.load(open("Starter/files/manifest.json"))["files"]
m = {unquote(k.split("artificial-minds.org", 1)[1]): v for k, v in m.items()}
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        p = unquote(self.path.split("?")[0]); f = m.get(p.replace("-1200w.", "-600w."))
        if not f: self.send_response(404); self.send_header("Content-Length", "0"); self.end_headers(); return
        if "-1200w." in p: time.sleep(1.5)
        b = open("Starter/files/" + f, "rb").read()
        self.send_response(200); self.send_header("Content-Type", "image/jpeg"); self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
    def log_message(self, *a): pass
s = http.server.ThreadingHTTPServer(("127.0.0.1", 0), H)
open(sys.argv[1], "w").write(str(s.server_port))
s.serve_forever()
