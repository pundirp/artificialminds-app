#!/usr/bin/env python3
"""Read-only: the state of the app's builds in App Store Connect. Prints states and counts, no names or emails.
Usage: asc-status.py <key.p8> (ASC_KEY_ID, ASC_ISSUER_ID in the environment)."""
import base64, json, os, subprocess, sys, time, urllib.request, urllib.error
key, kid, iss = sys.argv[1], os.environ["ASC_KEY_ID"], os.environ["ASC_ISSUER_ID"]
def b64(b): return base64.urlsafe_b64encode(b).rstrip(b"=")
def token():
    m = b64(json.dumps({"alg": "ES256", "kid": kid, "typ": "JWT"}).encode()) + b"." + b64(json.dumps({"iss": iss, "iat": int(time.time()), "exp": int(time.time()) + 900, "aud": "appstoreconnect-v1"}).encode())
    d = subprocess.run(["openssl", "dgst", "-sha256", "-sign", key], input=m, capture_output=True, check=True).stdout
    i = 2 if d[1] < 0x80 else 2 + (d[1] & 0x7F); rs = []
    for _ in range(2): n = d[i + 1]; rs.append(d[i + 2:i + 2 + n].lstrip(b"\x00").rjust(32, b"\x00")); i += 2 + n
    return (m + b"." + b64(rs[0] + rs[1])).decode()
def get(p):
    try:
        with urllib.request.urlopen(urllib.request.Request("https://api.appstoreconnect.apple.com" + p, headers={"Authorization": "Bearer " + token()}), timeout=60) as r: return json.load(r)
    except urllib.error.HTTPError as e: return {"error": e.code}
apps = get("/v1/apps?filter[bundleId]=org.artificial-minds.app")["data"]; app = apps[0]["id"]
b = get("/v1/builds?filter[app]=%s&sort=-uploadedDate&limit=5&include=buildBetaDetail,preReleaseVersion,betaAppReviewSubmission" % app)
inc = {(x["type"], x["id"]): x["attributes"] for x in b.get("included", [])}
for x in b.get("data", []):
    a = x["attributes"]; r = x["relationships"]
    pv = inc.get(("preReleaseVersions", (r["preReleaseVersion"]["data"] or {}).get("id")), {})
    bd = inc.get(("buildBetaDetails", (r["buildBetaDetail"]["data"] or {}).get("id")), {})
    bs = (r.get("betaAppReviewSubmission", {}).get("data") or {}).get("id")
    print("build %s (version %s): processing %s, expired %s, usesNonExemptEncryption %s, internal %s, external %s, beta review submission %s"
          % (a.get("version"), pv.get("version"), a.get("processingState"), a.get("expired"), a.get("usesNonExemptEncryption"),
             bd.get("internalBuildState"), bd.get("externalBuildState"), "yes" if bs else "none"))
g = get("/v1/apps/%s/betaGroups?limit=20" % app)
for x in g.get("data", []):
    a = x["attributes"]; t = get("/v1/betaGroups/%s/betaTesters?limit=200" % x["id"])
    print("tester group: internal %s, testers %d, has builds: %s" % (a.get("isInternalGroup"), len(t.get("data", [])),
          len(get("/v1/betaGroups/%s/builds?limit=5" % x["id"]).get("data", []))))
if not g.get("data"): print("tester groups: none")
