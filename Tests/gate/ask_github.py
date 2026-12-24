#!/usr/bin/env python3
"""Asks GitHub, before the gate's summary is made, what only GitHub knows. Reads alone, with the run's own token.

  python3 Tests/gate/ask_github.py FOLDER

It writes into FOLDER:
  jobs.json     how each job of this run ended, step by step: the summary names from it what stopped the run
  memory.json   which tests were flaky in the last two gates of main. The memory is the summary that each gate run keeps
                as its artifact for 90 days, so nothing is committed and no server is needed. A cache would not do: GitHub
                throws caches away, and a branch cannot be sure to see main's
A question that GitHub does not answer is written down as such, and the summary then fails: it never guesses.
"""
import os, sys; sys.path[:] = [p for p in sys.path if __name__ != "__main__" or os.path.realpath(p) not in (os.path.dirname(os.path.realpath(__file__)), os.getcwd())]   # Python's own modules alone
import io
import json
import subprocess
import time
import zipfile

LOOK_BACK = 2           # how many gates of main the memory holds


def api(path, raw=False):
    for wait in (0, 5, 15):
        time.sleep(wait)
        p = subprocess.run(["gh", "api", path], capture_output=True)
        if p.returncode == 0:
            return p.stdout if raw else json.loads(p.stdout)
    raise OSError(f"GitHub did not answer {path.split('?')[0]}")


def summary_of(repo, run, ask=api):
    """The gate.json that a run kept, or None when it kept none: it was cancelled, or it is older than 90 days."""
    found = [a for a in ask(f"repos/{repo}/actions/runs/{run}/artifacts?per_page=50")["artifacts"]
             if a["name"] == "summary" and not a["expired"]]
    if not found:
        return None
    newest = max(found, key=lambda a: a["created_at"])
    with zipfile.ZipFile(io.BytesIO(ask(f"repos/{repo}/actions/artifacts/{newest['id']}/zip", raw=True))) as z:
        return json.loads(z.read("gate.json")) if "gate.json" in z.namelist() else None


def memory(repo, this_run, ask=api):
    """[{number, head, flaky}] of the last gates of main in which screen tests ran, the newest first."""
    out = []
    runs = ask(f"repos/{repo}/actions/workflows/gate.yml/runs?branch=main&event=push&status=completed&per_page=15")["workflow_runs"]
    for run in runs:
        if str(run["id"]) == str(this_run):
            continue
        s = summary_of(repo, run["id"], ask)
        if s and any(r["kind"] == "screen" and r["status"] != "missing" for r in s["results"]):
            out.append({"number": run["run_number"], "head": run["head_sha"][:8],
                        "flaky": sorted({r["id"].split(" on ")[0] for r in s["results"] if r["status"] == "flaky"})})
        if len(out) == LOOK_BACK:
            break
    return out


def jobs(repo, run, ask=api):
    return [{"name": j["name"], "conclusion": j["conclusion"], "runner": bool(j.get("runner_name")),
             "steps": [[s["name"], s["conclusion"]] for s in j.get("steps") or []]}
            for j in ask(f"repos/{repo}/actions/runs/{run}/jobs?per_page=50")["jobs"] if j["status"] == "completed"]


def main(folder):
    repo, run = os.environ["GITHUB_REPOSITORY"], os.environ["GITHUB_RUN_ID"]
    os.makedirs(folder, exist_ok=True)
    tested = {k: os.environ.get(k.upper(), "") for k in ("head", "main", "trouble")}
    for name, what in (("jobs", lambda: {**tested, "jobs": jobs(repo, run)}), ("memory", lambda: {"runs": memory(repo, run)})):
        try:
            answer = what()
        except (OSError, ValueError, KeyError, zipfile.BadZipFile) as e:
            answer = {**(tested if name == "jobs" else {}), "error": str(e)}
        with open(os.path.join(folder, name + ".json"), "w", encoding="utf-8") as f:
            json.dump(answer, f, indent=1)
        print(f"{name}: {answer.get('error', 'read')}")


if __name__ == "__main__":
    main(sys.argv[1])
