#!/usr/bin/env python3
"""Signing for TestFlight through the App Store Connect API (the way that works when xcodebuild's own login to Apple
is refused; NOTES.md, TestFlight attempts). Prints ids and names only, never a key, a certificate or a password.

  asc-signing.py check   <key.p8> <workdir>   the bundle IDs exist with the capabilities the app needs; room for one
                                              more distribution certificate. Creates nothing.
  asc-signing.py create  <key.p8> <workdir>   one Apple Distribution certificate (its private key made here, in the
                                              workdir) and one App Store profile per bundle ID. Every id is written to
                                              <workdir>/created.json at once, so cleanup always knows what this run made.
  asc-signing.py cleanup <key.p8> <workdir>   deletes the profiles and revokes the certificate listed in created.json,
                                              and nothing else.

ASC_KEY_ID and ASC_ISSUER_ID come from the environment. Writes, for the workflow: <workdir>/key.pem, cert.pem (the
new certificate and its private key; the workflow imports them into a temporary keychain and deletes them),
<workdir>/<bundle>.mobileprovision, and <workdir>/profiles.json ({bundle id: profile name}).
"""
import base64, json, os, subprocess, sys, time, urllib.error, urllib.request

TEAM = "R4UBQGZ5K9"
BUNDLES = {"org.artificial-minds.app": ["APP_GROUPS", "ASSOCIATED_DOMAINS"],
           "org.artificial-minds.app.widget": ["APP_GROUPS"]}
MAX_DISTRIBUTION = 3          # Apple's limit of distribution certificates per team; never revoke one to make room
API = "https://api.appstoreconnect.apple.com"

cmd, key_path, work = sys.argv[1], sys.argv[2], sys.argv[3]
kid, iss = os.environ["ASC_KEY_ID"], os.environ["ASC_ISSUER_ID"]
os.makedirs(work, exist_ok=True)
created_path = os.path.join(work, "created.json")


def b64(b): return base64.urlsafe_b64encode(b).rstrip(b"=")


def token():
    head = b64(json.dumps({"alg": "ES256", "kid": kid, "typ": "JWT"}).encode())
    now = int(time.time())
    body = b64(json.dumps({"iss": iss, "iat": now, "exp": now + 1100, "aud": "appstoreconnect-v1"}).encode())
    msg = head + b"." + body
    der = subprocess.run(["openssl", "dgst", "-sha256", "-sign", key_path], input=msg, capture_output=True, check=True).stdout
    i = 2 if der[1] < 0x80 else 2 + (der[1] & 0x7F)
    rs = []
    for _ in range(2):
        n = der[i + 1]; rs.append(der[i + 2:i + 2 + n].lstrip(b"\x00").rjust(32, b"\x00")); i += 2 + n
    return (msg + b"." + b64(rs[0] + rs[1])).decode()


def call(method, path, body=None):
    req = urllib.request.Request(API + path, method=method, data=json.dumps(body).encode() if body else None,
                                 headers={"Authorization": "Bearer " + token(), "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            raw = r.read()
            return r.status, (json.loads(raw) if raw else {})
    except urllib.error.HTTPError as e:
        try: detail = "; ".join(x.get("detail", x.get("title", "")) for x in json.load(e).get("errors", []))
        except Exception: detail = ""
        return e.code, {"error": detail}


def fail(text):
    print("::error::" + text)
    sys.exit(1)


def bundle_ids():
    """The portal ids of the app's bundle IDs, after checking their capabilities. Stops on anything missing."""
    out, problems = {}, []
    for ident, needs in BUNDLES.items():
        st, r = call("GET", "/v1/bundleIds?filter[identifier]=%s&limit=20" % ident)
        if st != 200: fail("Reading bundle ID %s: HTTP %d %s" % (ident, st, r.get("error", "")))
        match = [d for d in r.get("data", []) if d["attributes"]["identifier"] == ident]
        if not match:
            problems.append("The bundle ID %s is not registered. Register it once in the developer portal (Certificates, "
                 "Identifiers & Profiles, Identifiers, +), with App Groups%s." % (ident, " and Associated Domains" if len(needs) > 1 else ""))
            continue
        bid = match[0]["id"]
        st, c = call("GET", "/v1/bundleIds/%s/bundleIdCapabilities" % bid)
        if st != 200: fail("Reading the capabilities of %s: HTTP %d %s" % (ident, st, c.get("error", "")))
        have = {d["attributes"]["capabilityType"] for d in c.get("data", [])}
        missing = [n for n in needs if n not in have]
        print("bundle ID %s: id %s, capabilities now: %s" % (ident, bid, ", ".join(sorted(have)) or "none"))
        if missing:
            problems.append("The bundle ID %s lacks %s. Turn it on once in the developer portal (Identifiers, %s), and for "
                 "App Groups assign group.org.artificial-minds.shared." % (ident, ", ".join(missing), ident))
            continue
        out[ident] = bid
    if problems:
        for t in problems: print("::error::" + t)
        sys.exit(1)
    return out


def distribution_count():
    st, r = call("GET", "/v1/certificates?filter[certificateType]=DISTRIBUTION,IOS_DISTRIBUTION&limit=50")
    if st != 200: fail("Listing certificates: HTTP %d %s" % (st, r.get("error", "")))
    for d in r.get("data", []):
        a = d["attributes"]
        print("existing certificate: id %s, %s, %s, expires %s" % (d["id"], a.get("certificateType"), a.get("name"), a.get("expirationDate", "")[:10]))
    return len(r.get("data", []))


def save(created):
    with open(created_path, "w") as f: json.dump(created, f)


if cmd == "check":
    bundle_ids()
    n = distribution_count()
    if n >= MAX_DISTRIBUTION:
        fail("The team already has %d distribution certificates, the most Apple allows. This run will not revoke one. "
             "The owner can revoke an unused one (developer portal, Certificates), then run again." % n)
    print("room for a new distribution certificate: yes (%d of %d used)" % (n, MAX_DISTRIBUTION))

elif cmd == "create":
    bids = bundle_ids()
    if distribution_count() >= MAX_DISTRIBUTION:
        fail("No room for a distribution certificate; nothing was created.")
    created = {"certificate": None, "profiles": []}
    save(created)
    key = os.path.join(work, "key.pem"); csr = os.path.join(work, "csr.pem")
    subprocess.run(["openssl", "req", "-new", "-newkey", "rsa:2048", "-nodes", "-keyout", key, "-out", csr,
                    "-subj", "/CN=Artificial Minds CI/O=%s/C=US" % TEAM], check=True, capture_output=True)
    os.chmod(key, 0o600)
    st, r = call("POST", "/v1/certificates", {"data": {"type": "certificates", "attributes": {
        "certificateType": "DISTRIBUTION", "csrContent": open(csr).read()}}})
    if st != 201: fail("Creating the distribution certificate: HTTP %d %s" % (st, r.get("error", "")))
    cert_id = r["data"]["id"]
    created["certificate"] = cert_id; save(created)
    print("created certificate: id %s, %s" % (cert_id, r["data"]["attributes"].get("name")))
    der = base64.b64decode(r["data"]["attributes"]["certificateContent"])
    open(os.path.join(work, "cert.der"), "wb").write(der)
    subprocess.run(["openssl", "x509", "-inform", "der", "-in", os.path.join(work, "cert.der"),
                    "-out", os.path.join(work, "cert.pem")], check=True, capture_output=True)
    names = {}
    stamp = os.environ.get("GITHUB_RUN_ID", str(int(time.time())))
    for ident, bid in bids.items():
        name = "AM CI %s %s" % (stamp, ident)
        st, r = call("POST", "/v1/profiles", {"data": {"type": "profiles",
            "attributes": {"name": name, "profileType": "IOS_APP_STORE"},
            "relationships": {"bundleId": {"data": {"type": "bundleIds", "id": bid}},
                              "certificates": {"data": [{"type": "certificates", "id": cert_id}]}}}})
        if st != 201: fail("Creating the profile for %s: HTTP %d %s" % (ident, st, r.get("error", "")))
        pid = r["data"]["id"]
        created["profiles"].append(pid); save(created)
        open(os.path.join(work, ident + ".mobileprovision"), "wb").write(base64.b64decode(r["data"]["attributes"]["profileContent"]))
        names[ident] = name
        print("created profile: id %s, %s, uuid %s" % (pid, name, r["data"]["attributes"].get("uuid")))
    json.dump(names, open(os.path.join(work, "profiles.json"), "w"))

elif cmd == "cleanup":
    if not os.path.exists(created_path):
        print("nothing was created; nothing to remove")
        sys.exit(0)
    created = json.load(open(created_path))
    bad = False
    for pid in created.get("profiles", []):
        st, r = call("DELETE", "/v1/profiles/%s" % pid)
        print("deleted profile %s: HTTP %d %s" % (pid, st, r.get("error", "")))
        bad |= st not in (204, 404)
    if created.get("certificate"):
        st, r = call("DELETE", "/v1/certificates/%s" % created["certificate"])
        print("revoked certificate %s: HTTP %d %s" % (created["certificate"], st, r.get("error", "")))
        bad |= st not in (204, 404)
    if bad: fail("Cleanup did not finish: the ids above are what this run created; remove them in the developer portal.")
else:
    fail("unknown command " + cmd)
