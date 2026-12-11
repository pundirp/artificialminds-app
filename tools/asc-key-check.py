#!/usr/bin/env python3
"""Checks the App Store Connect API key without printing it: is the .p8 a readable EC key, do the ID and the
issuer look right, does Apple accept a token made with them, and does the app record exist.
Usage: asc-key-check.py <key.p8> (reads ASC_KEY_ID and ASC_ISSUER_ID from the environment). Prints facts only."""
import base64, json, os, re, subprocess, sys, time, urllib.request, urllib.error

path = sys.argv[1]
kid, iss = os.environ.get("ASC_KEY_ID", ""), os.environ.get("ASC_ISSUER_ID", "")
raw = open(path, "rb").read()
text = raw.decode("utf-8", "replace")
lines = [l for l in text.replace("\r", "").split("\n") if l.strip()]
print("key file: %d bytes, %d lines, CR characters: %s" % (len(raw), len(lines), "\r" in text))
print("first line is BEGIN PRIVATE KEY:", bool(lines) and lines[0].strip() == "-----BEGIN PRIVATE KEY-----")
print("last line is END PRIVATE KEY:", bool(lines) and lines[-1].strip() == "-----END PRIVATE KEY-----")
print("leading or trailing spaces on a line:", any(l != l.strip() for l in lines))
ok = subprocess.run(["openssl", "pkey", "-in", path, "-noout"], capture_output=True).returncode == 0
print("openssl reads it as a private key:", ok)
print("key ID: %d characters, letters and digits only: %s" % (len(kid), bool(re.fullmatch(r"[A-Z0-9]{10}", kid))))
UUID = r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}"
print("issuer ID: %d characters, %d hyphens, capital letters: %s, a UUID in small letters: %s, a UUID in any case: %s"
      % (len(iss), iss.count("-"), any(c.isupper() for c in iss), bool(re.fullmatch(UUID, iss)),
         bool(re.fullmatch(UUID, iss, re.I))))
print("issuer ID equals the key ID:", iss == kid)
if not ok:
    sys.exit(1)

def b64(b): return base64.urlsafe_b64encode(b).rstrip(b"=")

def attempt(iss):
    head = b64(json.dumps({"alg": "ES256", "kid": kid, "typ": "JWT"}).encode())
    now = int(time.time())
    body = b64(json.dumps({"iss": iss, "iat": now, "exp": now + 600, "aud": "appstoreconnect-v1"}).encode())
    msg = head + b"." + body
    der = subprocess.run(["openssl", "dgst", "-sha256", "-sign", path], input=msg, capture_output=True).stdout
    # DER ECDSA signature to raw r||s
    def ints(d):
        i = 2 if d[1] < 0x80 else 2 + (d[1] & 0x7F)
        out = []
        for _ in range(2):
            n = d[i + 1]; v = d[i + 2:i + 2 + n]; i += 2 + n
            out.append(v.lstrip(b"\x00").rjust(32, b"\x00"))
        return out[0] + out[1]
    token = (msg + b"." + b64(ints(der))).decode()
    req = urllib.request.Request("https://api.appstoreconnect.apple.com/v1/apps?filter[bundleId]=org.artificial-minds.app",
                                 headers={"Authorization": "Bearer " + token})
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            data = json.load(r)
            print("Apple accepts the key: HTTP %d" % r.status)
            print("app records with bundle ID org.artificial-minds.app:", len(data.get("data", [])))
            # What signing needs (sitting 12): the key must reach Certificates, Identifiers & Profiles.
            for api in ["/v1/bundleIds?filter[identifier]=org.artificial-minds.app&limit=5", "/v1/certificates?limit=1",
                         "/v1/profiles?limit=1", "/v1/users?limit=1"]:
                q = urllib.request.Request("https://api.appstoreconnect.apple.com" + api, headers={"Authorization": "Bearer " + token})
                try:
                    with urllib.request.urlopen(q, timeout=30) as r2:
                        n = len(json.load(r2).get("data", []))
                        print("signing access %s: HTTP %d, %d items" % (api.split("?")[0], r2.status, n))
                except urllib.error.HTTPError as e2:
                    d2 = ""
                    try: d2 = "; ".join(x.get("detail", x.get("title", "")) for x in json.load(e2).get("errors", []))
                    except Exception: pass
                    print("signing access %s: HTTP %d %s" % (api.split("?")[0], e2.code, d2[:200]))
            return True
    except urllib.error.HTTPError as e:
        detail = ""
        try: detail = "; ".join(x.get("detail", x.get("title", "")) for x in json.load(e).get("errors", []))
        except Exception: pass
        print("Apple refuses the key: HTTP %d %s" % (e.code, detail))
        return False

if attempt(iss):
    sys.exit(0)
if iss != iss.lower():
    print("trying the issuer ID in small letters:")
    if attempt(iss.lower()):
        print("FIX: the issuer ID works in small letters; the workflow will use it so.")
        sys.exit(3)
sys.exit(1)
