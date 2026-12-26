#!/usr/bin/env python3
"""Asks GitHub how each job of this run ended, step by step, before the summary of a gate or a full run is made: the summary names from it
what stopped the run. Reads alone, with the run's own token.

  python3 Tests/gate/ask_github.py FOLDER       writes FOLDER/jobs.json

A question that GitHub does not answer is written down as such, and the summary then fails: it never guesses.
"""
import json
import os
import subprocess
import sys
import time


def api(path):
    for wait in (0, 5, 15):
        time.sleep(wait)
        p = subprocess.run(["gh", "api", path], capture_output=True)
        if p.returncode == 0:
            return json.loads(p.stdout)
    raise OSError(f"GitHub did not answer {path.split('?')[0]}")


def jobs(repo, run, ask=api):
    return [{"name": j["name"], "conclusion": j["conclusion"], "runner": bool(j.get("runner_name")),
             "steps": [[s["name"], s["conclusion"]] for s in j.get("steps") or []]}
            for j in ask(f"repos/{repo}/actions/runs/{run}/jobs?per_page=100")["jobs"] if j["status"] == "completed"]


def main(folder):
    answer = {k: os.environ.get(k.upper(), "") for k in ("head", "main", "trouble")}
    try:
        answer["jobs"] = jobs(os.environ["GITHUB_REPOSITORY"], os.environ["GITHUB_RUN_ID"])
    except (OSError, ValueError, KeyError) as e:
        answer["error"] = str(e)
    os.makedirs(folder, exist_ok=True)
    with open(os.path.join(folder, "jobs.json"), "w", encoding="utf-8") as f:
        json.dump(answer, f, indent=1)
    print(answer.get("error", "read"))


if __name__ == "__main__":
    main(sys.argv[1])
