#!/usr/bin/env python3
"""Gives the app's own list of pieces, Starter/app.json, its date: the moment of the website's commit that its pages come from.

An installed app keeps the list that the website publishes (artificial-minds.org/app.json, which does not exist yet) and, after an update of the app,
takes the later of the two (IndexSync.isNewer). The date had stood at 9 December 2026 while the list changed with each import, so an update would have
lost to an older list on the device.

  python3 tools/list-date.py SITE_CLONE COMMIT        the last step of an import, after sync-index-words.py and reading-minutes.py

It also writes the commit to Tests/site/pinned.txt, and to tools/list-date.json what the list was when it got its date. bundle-complete is red when the
list has changed since. Standard library only, and git.
"""
import datetime, hashlib, json, subprocess, sys

INDEX = "Starter/app.json"


def main(argv):
    if len(argv) != 2:
        print(__doc__)
        return 2
    said = subprocess.run(["git", "-C", argv[0], "show", "-s", "--format=%H %ct", argv[1] + "^{commit}"], capture_output=True, text=True)
    if said.returncode:
        print(f"STOPPED: {argv[1]} is no commit of {argv[0]}")
        return 1
    commit, seconds = said.stdout.split()
    moment = datetime.datetime.fromtimestamp(int(seconds), datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    index = json.load(open(INDEX, encoding="utf-8"))
    if moment < index["generated"]:
        print(f"STOPPED: the list is of {index['generated']}, and this commit is older: {moment}. An app would take it for an older list")
        return 1
    ahead = [f"{p['id']}: {p[k]}" for p in index["pieces"] for k in ("date", "modified") if (p.get(k) or "") > moment[:10]]
    if ahead:
        print(f"STOPPED: a page names a later day than the site's commit has, {moment[:10]}: " + ", ".join(ahead))
        return 1
    index["generated"] = moment
    rest = {k: v for k, v in index.items() if k != "generated"}
    with open(INDEX, "w", encoding="utf-8") as f:
        json.dump(index, f, ensure_ascii=False, indent=1)
    with open("tools/list-date.json", "w") as f:
        json.dump({"commit": commit, "generated": moment,
                   "list": hashlib.sha256(json.dumps(rest, ensure_ascii=False, sort_keys=True).encode()).hexdigest()}, f, indent=1)
        f.write("\n")
    with open("Tests/site/pinned.txt", "w") as f:
        f.write(commit + "\n")
    print(f"{INDEX} is of {moment}, site commit {commit[:7]}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
