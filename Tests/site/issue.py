"""The one issue of the website's tests: opened when a commit of the website fails, brought up to date while it lasts, and
closed with a comment when a commit passes. site.yml runs it; `gh` carries the workflow's own token.

    python3 Tests/site/issue.py state.json issue.md --run ADDRESS

Both files come from `test.py join`. There is never more than one open issue of this workflow: it is known by its mark, and a second
one that is open is closed as a double. The text of the faults goes to GitHub as data. No name in it calls anybody.
"""
import argparse
import datetime
import json
import os
import re
import subprocess
import sys

MARK = "<!-- website-tests: the one issue -->"
TITLES = {"failed": "The website fails its tests", "untested": "The website could not be tested"}


def gh(*args, data=None):
    p = subprocess.run(["gh", "api", *args] + (["--input", "-"] if data is not None else []),
                       input=json.dumps(data) if data is not None else None, capture_output=True, text=True)
    if p.returncode:
        sys.exit(f"GitHub did not take it: gh api {args[-1]}: {p.stderr.strip()[:300]}")
    return p.stdout


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("state")
    ap.add_argument("faults")
    ap.add_argument("--run", required=True)
    ap.add_argument("--now", action="store_true", help="after a publish: no timer comes back for a lost machine")
    a = ap.parse_args(argv)
    with open(a.state, encoding="utf-8") as f:
        last = json.load(f)
    a.state, a.commit = {"lost": "untested"}.get(last["state"], last["state"]), last["tested"]
    if a.state == "untested" and last["lost"] < 2 and not a.now:
        print("a machine was lost: the next hour tries again, and the issue stays as it is")
        return 0
    here = f"repos/{os.environ['GITHUB_REPOSITORY']}/issues"
    day = datetime.datetime.now(datetime.timezone.utc).strftime("%d %B %Y, %H:%M UTC")
    commit = a.commit[:12]
    # The list holds pull requests as well, so they are taken out. The mark stands in the text and not in the title alone.
    lines = gh("--paginate", f"{here}?state=open&per_page=100", "--jq",
               ".[] | select(.pull_request == null) | {number, body} | tojson").splitlines()
    ours = sorted((i for i in map(json.loads, filter(str.strip, lines)) if MARK in (i["body"] or "")), key=lambda i: i["number"])

    if a.state == "passed":
        for i in ours:
            gh("-X", "POST", f"{here}/{i['number']}/comments", data={"body": f"Commit {commit} of the website passes every test ({day}): {a.run}"})
            gh("-X", "PATCH", f"{here}/{i['number']}", data={"state": "closed", "state_reason": "completed"})
            print(f"closed issue {i['number']}")
        print("the website passes, and no issue of its tests is open")
        return 0

    faults = ""
    if os.path.exists(a.faults):
        with open(a.faults, encoding="utf-8") as f:
            faults = f.read()[:50000]
    faults = re.sub(r"@(?=\w)", "@\u200b", faults) or "The run ended before the results were joined. Its page shows where."
    since = f"Red since {day}, website commit {commit}."
    if ours:
        old = re.search(r"^Red since .*$", ours[0]["body"], re.M)
        since = old.group(0) if old else since
    body = f"{MARK}\n{since}\nNow: website commit {commit}, {day}. The newest run: {a.run}\n\n{faults}\n\nThis issue is brought up to date by each run and closes itself when a commit of the website passes.\n"
    if not ours:
        number = json.loads(gh("-X", "POST", here, data={"title": TITLES[a.state], "body": body}))["number"]
        print(f"opened issue {number}")
        return 0
    gh("-X", "PATCH", f"{here}/{ours[0]['number']}", data={"title": TITLES[a.state], "body": body})
    print(f"brought issue {ours[0]['number']} up to date")
    for i in ours[1:]:
        gh("-X", "POST", f"{here}/{i['number']}/comments", data={"body": f"A double of #{ours[0]['number']}."})
        gh("-X", "PATCH", f"{here}/{i['number']}", data={"state": "closed", "state_reason": "not_planned"})
        print(f"closed issue {i['number']}, a double")
    return 0


if __name__ == "__main__":
    sys.exit(main())
