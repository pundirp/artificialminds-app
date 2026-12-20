#!/usr/bin/env python3
# tool/sim-remote: a small web server on 127.0.0.1 that shows one simulator's screen and passes taps, swipes, typing and
# device actions to the long test UITests/SimRemote/SimRemoteTests.swift, which performs them with XCUITest.
#
# Python 3 standard library only. Bound to 127.0.0.1 alone. Fixed routes, no file serving, no directory listing.
# No request text ever reaches a shell: every command is a fixed verb with checked numbers or text, and the few
# programs run here (xcrun simctl, sips) get their arguments as a list. Prints no path and no machine name.
#
# Routes: GET / (the page), GET /shot.jpg, GET /shot-full.png, POST /cmd, GET /log, GET /trace, GET /status,
# POST /quit; for the test: GET /hello, GET /next (long poll), POST /result.
import argparse
import json
import os
import shlex
import subprocess
import sys
import threading
import time
from collections import deque
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

TEST_VERBS = {"tap", "doubletap", "longpress", "swipe", "type", "key", "kbd", "rotate", "home", "background",
              "foreground", "terminate", "launch", "open", "alert", "dump", "wait", "state"}
LOCAL_VERBS = {"textsize", "appearance", "flip"}
SIZES = ["extra-small", "small", "medium", "large", "extra-large", "extra-extra-large", "extra-extra-extra-large",
         "accessibility-medium", "accessibility-large", "accessibility-extra-large",
         "accessibility-extra-extra-large", "accessibility-extra-extra-extra-large"]
KEYS = {"return", "delete", "escape", "tab"}
TURNS = {"portrait", "landscapeLeft", "landscapeRight", "portraitUpsideDown"}
BUNDLE = "org.artificial-minds.app"


def check_args(text):
    """Launch arguments from the page or the workflow: split like a shell would, never run by one."""
    if len(text) > 600:
        raise ValueError("launch arguments too long")
    toks = shlex.split(text)
    for t in toks:
        if len(t) > 300:
            raise ValueError("a launch argument is too long")
        # The build flags decide visit counting and the message form; they keep their test-build defaults here.
        if t.lower().startswith("-flag.") or t.startswith("AM_FLAG"):
            raise ValueError("build flags (-flag.*) are not allowed: visit counting and the message form stay off")
    return toks


def check_url(u):
    """Only the site's own addresses, which the app takes as a universal link (as F18AddressTests do)."""
    if len(u) > 500 or not (u.startswith("https://artificial-minds.org/") or u == "https://artificial-minds.org"):
        raise ValueError("only https://artificial-minds.org/... addresses, handed to the app")
    return u


def clamp01(v):
    v = float(v)
    if v != v:
        raise ValueError("not a number")
    return min(max(v, 0.0), 1.0)


def image_size(data):
    """Width and height of a JPEG or PNG, read from its header."""
    if data[:8] == b"\x89PNG\r\n\x1a\n":
        return int.from_bytes(data[16:20], "big"), int.from_bytes(data[20:24], "big")
    i = 2
    while i + 9 < len(data):
        if data[i] != 0xFF:
            i += 1
            continue
        m = data[i + 1]
        if m in (0xC0, 0xC1, 0xC2):
            return int.from_bytes(data[i + 7:i + 9], "big"), int.from_bytes(data[i + 5:i + 7], "big")
        if m in (0xD8, 0x01) or 0xD0 <= m <= 0xD7:
            i += 2
            continue
        i += 2 + int.from_bytes(data[i + 2:i + 4], "big")
    return 0, 0


class Session:
    def __init__(self, a):
        self.udid = a.udid
        self.dir = os.path.abspath(a.dir)
        self.device = a.device
        self.args = check_args(a.args or "")
        self.deadline = time.time() + (a.minutes + 10) * 60
        self.page = open(a.page, "rb").read()
        self.cv = threading.Condition()
        self.pending = deque()
        self.results = {}
        self.log = deque(maxlen=200)
        self.n = 0
        self.last_poll = 0.0
        self.hello = False
        self.state = {"orientation": "portrait"}
        self.flip = False
        self.quit = False
        self.shot_lock = threading.Lock()
        self.text_size = "large"

    # Screenshots of this session's simulator, by simctl, into this session's folder.
    def shot(self, kind):
        with self.shot_lock:
            ext = "png" if kind == "png" else "jpeg"
            raw = os.path.join(self.dir, "shot-raw." + ("png" if ext == "png" else "jpg"))
            out = os.path.join(self.dir, "shot-out." + ("png" if ext == "png" else "jpg"))
            r = subprocess.run(["xcrun", "simctl", "io", self.udid, "screenshot", "--type=" + ext, raw],
                               capture_output=True, timeout=30)
            if r.returncode != 0 or not os.path.exists(raw):
                return None
            data = open(raw, "rb").read()
            w, h = image_size(data)
            o = self.state.get("orientation", "portrait")
            deg = 0
            # simctl gives the display as it is built (portrait); a turned device is turned back for the page.
            if o in ("landscapeLeft", "landscapeRight") and h > w:
                deg = 90 if o == "landscapeLeft" else 270
            elif o == "portraitUpsideDown":
                deg = 180
            if deg and self.flip:
                deg = (deg + 180) % 360
            elif self.flip and o == "portrait":
                deg = 180
            if deg:
                r = subprocess.run(["sips", "-r", str(deg), raw, "--out", out], capture_output=True, timeout=30)
                if r.returncode == 0 and os.path.exists(out):
                    data = open(out, "rb").read()
            return data

    def note(self, entry):
        with self.cv:
            self.log.append(entry)

    def local(self, c):
        verb = c["verb"]
        if verb == "textsize":
            size = str(c.get("size", ""))
            if size in ("larger", "smaller"):
                i = SIZES.index(self.text_size) if self.text_size in SIZES else 3
                i = min(max(i + (1 if size == "larger" else -1), 0), len(SIZES) - 1)
                size = SIZES[i]
            if size not in SIZES:
                raise ValueError("unknown text size")
            r = subprocess.run(["xcrun", "simctl", "ui", self.udid, "content_size", size], capture_output=True, timeout=30)
            if r.returncode != 0:
                return False, "simctl could not set the text size"
            self.text_size = size
            return True, "text size " + size
        if verb == "appearance":
            mode = str(c.get("mode", ""))
            if mode not in ("light", "dark"):
                raise ValueError("light or dark")
            r = subprocess.run(["xcrun", "simctl", "ui", self.udid, "appearance", mode], capture_output=True, timeout=30)
            return r.returncode == 0, ("appearance " + mode) if r.returncode == 0 else "simctl could not set the appearance"
        if verb == "flip":
            self.flip = not self.flip
            return True, "picture turned a half turn: " + ("on" if self.flip else "off")
        raise ValueError("unknown")

    def clean(self, c):
        """A command from the page, checked: a fixed verb with numbers or text."""
        verb = str(c.get("verb", ""))
        if verb not in TEST_VERBS and verb not in LOCAL_VERBS:
            raise ValueError("unknown command " + verb[:40])
        out = {"verb": verb}
        if verb in ("tap", "doubletap", "longpress"):
            out["x"], out["y"] = clamp01(c["x"]), clamp01(c["y"])
            if verb == "longpress":
                out["seconds"] = min(max(float(c.get("seconds", 1.0)), 0.2), 10.0)
        elif verb == "swipe":
            for k in ("x1", "y1", "x2", "y2"):
                out[k] = clamp01(c[k])
            out["duration"] = min(max(float(c.get("duration", 0.3)), 0.05), 5.0)
            out["hold"] = min(max(float(c.get("hold", 0.0)), 0.0), 3.0)
        elif verb == "type":
            t = str(c.get("text", ""))
            if not t or len(t) > 2000:
                raise ValueError("text of 1 to 2000 characters")
            out["text"] = t
            if c.get("x") is not None and c.get("y") is not None:
                out["x"], out["y"] = clamp01(c["x"]), clamp01(c["y"])
        elif verb == "key":
            if c.get("key") not in KEYS:
                raise ValueError("key: return, delete, escape or tab")
            out["key"] = c["key"]
        elif verb == "rotate":
            if c.get("to") not in TURNS:
                raise ValueError("rotate to portrait, landscapeLeft or landscapeRight")
            out["to"] = c["to"]
        elif verb == "launch":
            out["args"] = check_args(str(c.get("args", "")))
        elif verb == "open":
            out["url"] = check_url(str(c.get("url", "")))
        elif verb == "alert":
            t = str(c.get("title", ""))
            if not t or len(t) > 100:
                raise ValueError("an alert button's title")
            out["title"] = t
        elif verb == "dump":
            out["target"] = "springboard" if c.get("target") == "springboard" else "app"
            out["all"] = bool(c.get("all", False))
        elif verb == "wait":
            out["seconds"] = min(max(float(c.get("seconds", 1)), 0.0), 120.0)
        elif verb == "textsize":
            out["size"] = str(c.get("size", ""))
        elif verb == "appearance":
            out["mode"] = str(c.get("mode", ""))
        return out

    def run(self, c):
        """Performs one checked command and returns the answer for the page."""
        t0 = time.time()
        with self.cv:
            self.n += 1
            cid = "c%d" % self.n
        c["id"] = cid
        if c["verb"] in LOCAL_VERBS:
            try:
                ok, text = self.local(c)
            except Exception as e:
                ok, text = False, "error: " + str(e)[:200]
            ans = {"id": cid, "ok": ok, "text": text, "ms": int((time.time() - t0) * 1000)}
        else:
            limit = 60.0
            if c["verb"] == "wait":
                limit = c["seconds"] + 30
            elif c["verb"] in ("launch", "open", "terminate", "dump"):
                limit = 150.0
            with self.cv:
                if self.quit:
                    ans = {"id": cid, "ok": False, "text": "the session has ended", "ms": 0}
                    self.log.append({"cmd": c, "answer": {k:v for k,v in ans.items() if k!="picture"}, "at": time.strftime("%H:%M:%S")})
                    return ans
                self.pending.append(c)
                self.cv.notify_all()
                end = time.time() + limit
                while cid not in self.results and time.time() < end:
                    self.cv.wait(timeout=max(0.05, end - time.time()))
                ans = self.results.pop(cid, None)
                if ans is None:
                    # Still queued: take it back so it never runs late.
                    try:
                        self.pending.remove(c)
                        why = "the test did not take the command within %d s (is the test running?)" % limit
                    except ValueError:
                        why = "no answer within %d s; the command may still be running" % limit
                    ans = {"id": cid, "ok": False, "text": why}
            ans["wall_ms"] = int((time.time() - t0) * 1000)
        self.note({"cmd": c, "answer": {k:v for k,v in ans.items() if k!="picture"}, "at": time.strftime("%H:%M:%S")})
        return ans

    def next_cmd(self):
        with self.cv:
            self.last_poll = time.time()
            end = time.time() + 20
            while not self.pending and not self.quit and time.time() < end:
                self.cv.wait(timeout=max(0.05, end - time.time()))
            self.last_poll = time.time()
            if self.pending:
                return self.pending.popleft()
            if self.quit:
                return {"verb": "quit", "id": "quit"}
            return {"verb": "none"}

    def result(self, r):
        with self.cv:
            for k in ("orientation", "frame", "app", "keyboard"):
                if k in r:
                    self.state[k] = r[k]
            cid = str(r.get("id", ""))
            if cid and not cid.startswith("launch-") and cid != "quit":
                self.results[cid] = r
            elif cid.startswith("launch-"):
                self.log.append({"cmd": {"verb": "first launch"}, "answer": r, "at": time.strftime("%H:%M:%S")})
            self.cv.notify_all()

    def trace(self):
        r = subprocess.run(["xcrun", "simctl", "get_app_container", self.udid, BUNDLE, "data"],
                           capture_output=True, text=True, timeout=30)
        if r.returncode != 0:
            return "no app folder yet"
        p = os.path.join(r.stdout.strip(), "Library", "Caches", "am-trace.txt")
        if not os.path.isfile(p):
            return "no trace file: launch with -uiTestingTrace to get one"
        with open(p, "rb") as fh:
            fh.seek(0, 2)
            size = fh.tell()
            fh.seek(max(0, size - 60000))
            lines = fh.read().decode("utf-8", "replace").splitlines()[-200:]
        return "\n".join(lines)

    def status(self):
        with self.cv:
            return {"device": self.device, "test_connected": self.hello and (time.time() - self.last_poll) < 45,
                    "busy": bool(self.pending), "state": dict(self.state), "flip": self.flip,
                    "text_size": self.text_size, "ended": self.quit,
                    "minutes_left": max(0, int((self.deadline - time.time()) / 60) - 10)}


def make_handler(s, port):
    hosts = {"127.0.0.1:%d" % port, "localhost:%d" % port}
    origins = {"http://127.0.0.1:%d" % port, "http://localhost:%d" % port}

    class H(BaseHTTPRequestHandler):
        server_version = "sim-remote"
        sys_version = ""
        protocol_version = "HTTP/1.0"

        def log_message(self, *a):
            pass

        def send(self, code, body, ctype="application/json"):
            if isinstance(body, (dict, list)):
                body = json.dumps(body).encode()
            elif isinstance(body, str):
                body = body.encode()
            self.send_response(code)
            self.send_header("Content-Type", ctype)
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Cache-Control", "no-store")
            self.send_header("X-Content-Type-Options", "nosniff")
            self.send_header("Connection", "close")
            self.end_headers()
            if self.command != "HEAD":
                self.wfile.write(body)

        def allowed(self, need_header):
            # Only this machine's own pages: the Host must be ours (no DNS rebinding), an Origin if sent must be ours,
            # and every request that acts carries a custom header, which another site's page cannot send unasked.
            if self.headers.get("Host", "") not in hosts:
                return False
            o = self.headers.get("Origin")
            if o is not None and o not in origins:
                return False
            if need_header and not (self.headers.get("X-AM") or self.headers.get("X-AM-Runner")):
                return False
            return True

        def body(self):
            n = int(self.headers.get("Content-Length", "0") or 0)
            if n < 0 or n > 2000000:
                raise ValueError("body too large")
            raw = self.rfile.read(n) if n else b"{}"
            return json.loads(raw.decode("utf-8") or "{}")

        def do_GET(self):
            path = self.path.split("?", 1)[0]
            if path in ("/", "/index.html"):
                if not self.allowed(False):
                    return self.send(403, "no")
                return self.send(200, s.page, "text/html; charset=utf-8")
            if path in ("/shot.jpg", "/shot-full.png"):
                if not self.allowed(False):
                    return self.send(403, "no")
                data = s.shot("png" if path.endswith(".png") else "jpg")
                if data is None:
                    return self.send(503, {"error": "no screenshot"})
                return self.send(200, data, "image/png" if path.endswith(".png") else "image/jpeg")
            if not self.allowed(True):
                return self.send(403, {"error": "not allowed"})
            if path == "/next":
                return self.send(200, s.next_cmd())
            if path == "/hello":
                with s.cv:
                    s.hello = True
                    s.last_poll = time.time()
                return self.send(200, {"args": s.args})
            if path == "/log":
                with s.cv:
                    return self.send(200, list(s.log))
            if path == "/trace":
                try:
                    return self.send(200, s.trace(), "text/plain; charset=utf-8")
                except Exception:
                    return self.send(200, "the trace could not be read", "text/plain; charset=utf-8")
            if path == "/status":
                return self.send(200, s.status())
            return self.send(404, {"error": "no such route"})

        def do_POST(self):
            path = self.path.split("?", 1)[0]
            if not self.allowed(True):
                return self.send(403, {"error": "not allowed"})
            try:
                data = self.body()
            except Exception:
                return self.send(400, {"error": "bad body"})
            if path == "/result":
                if isinstance(data, dict):
                    s.result(data)
                return self.send(200, {"ok": True})
            if path == "/cmd":
                try:
                    c = s.clean(data if isinstance(data, dict) else {})
                except Exception as e:
                    return self.send(400, {"ok": False, "text": "error: " + str(e)[:200]})
                return self.send(200, s.run(c))
            if path == "/quit":
                with s.cv:
                    s.quit = True
                    s.cv.notify_all()
                s.note({"cmd": {"verb": "quit"}, "answer": {"ok": True, "text": "quit asked"}, "at": time.strftime("%H:%M:%S")})
                return self.send(200, {"ok": True, "text": "the session ends"})
            return self.send(404, {"error": "no such route"})

    return H


class Server(ThreadingHTTPServer):
    daemon_threads = True
    allow_reuse_address = True

    def handle_error(self, request, client_address):
        pass  # never a traceback: it would print paths


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--udid", required=True)
    p.add_argument("--dir", required=True)
    p.add_argument("--page", required=True)
    p.add_argument("--device", default="")
    p.add_argument("--args", default="")
    p.add_argument("--minutes", type=float, default=180)
    p.add_argument("--ports", default="8765,8766")
    a = p.parse_args()
    s = Session(a)
    httpd = None
    port = 0
    for cand in [int(x) for x in a.ports.split(",")]:
        try:
            httpd = Server(("127.0.0.1", cand), make_handler(s, cand))
            port = cand
            break
        except OSError:
            continue
    if httpd is None:
        print("SIMREMOTE no free port")
        return 2
    with open(os.path.join(s.dir, "port"), "w") as fh:
        fh.write(str(port))
    print("SIMREMOTE listening on 127.0.0.1:%d" % port, flush=True)
    t = threading.Thread(target=httpd.serve_forever, daemon=True)
    t.start()
    while time.time() < s.deadline:
        time.sleep(2)
        with s.cv:
            # After a quit, stay a little while so the page can read the last answers, then end.
            if s.quit and time.time() - s.last_poll > 30:
                break
    httpd.shutdown()
    print("SIMREMOTE server ended", flush=True)
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except SystemExit:
        raise
    except BaseException as e:
        # No traceback: it would print this file's path.
        print("SIMREMOTE server stopped: " + type(e).__name__)
        os._exit(1)
