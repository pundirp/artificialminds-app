"""What the lists of known faults and of waiting words let through now that they did not let through at BASE.

    python3 Tests/site/known_faults_diff.py BASE        for example origin/main

Every row of Tests/site/known-faults.json that was added, widened, changed or removed since BASE, and the same for
Tests/site/waiting.json, one line each, for a person to read and sign. An added or widened row hides a fault from every later
run. The end of the output says how many. Exit status 0 when nothing got looser, 3 when something did, 2 when BASE is no commit.
"""
import json
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def at(base, path):
    known = subprocess.run(["git", "-C", ROOT, "cat-file", "-e", f"{base}^{{commit}}"], capture_output=True)
    if known.returncode:
        print(f"there is no commit called {base}")
        sys.exit(2)
    p = subprocess.run(["git", "-C", ROOT, "show", f"{base}:{path}"], capture_output=True, text=True)
    return json.loads(p.stdout) if p.returncode == 0 else []


def now(path):
    with open(os.path.join(ROOT, path), encoding="utf-8") as f:
        return json.load(f)


def compare(old, new, key, wide, words):
    """Yields (looser, line). A row is told from another by `key`; `wide` holds the lists that make it reach further."""
    group = lambda rows: {k: [r for r in rows if key(r) == k] for k in dict.fromkeys(map(key, rows))}
    a, b = group(old), group(new)
    for k in {**a, **b}:
        was, are = a.get(k, []), b.get(k, [])
        for r in are[len(was):]:
            yield True, f"ADDED    {words(r)}"
        for r in was[len(are):]:
            yield False, f"removed  {words(r)}"
        for x, y in zip(was, are):
            more = [f"{w} {', '.join(str(v) for v in y.get(w, []) if v not in x.get(w, []))}" for w in wide
                    if set(map(str, y.get(w, []))) - set(map(str, x.get(w, [])))]
            other = [f"{f}: {x.get(f)} -> {y.get(f)}" for f in {**x, **y} if f not in wide and x.get(f) != y.get(f)]
            if more or any(o.startswith(("by:", "within:", "above:", "below:", "pair:")) for o in other):
                yield True, f"WIDENED  {words(y)}: {'; '.join(more + other)}"
            elif other or any(x.get(w) != y.get(w) for w in wide):
                yield False, f"changed  {words(y)}: {'; '.join(other) or 'it reaches less far'}"


def main(argv):
    if len(argv) != 1:
        print(__doc__)
        return 2
    n = 0
    for path, key, wide, words in (
            ("Tests/site/known-faults.json", lambda r: (r["id"], r["page"], r["key"], r.get("by")), ("widths", "engines"),
             lambda r: f"{r['page']}, {' '.join(str(w) for w in r['widths'] if w) or 'any width'}, {' '.join(r['engines'])}, since {r['date']}: {r['says']} [{r['id']}]"),
            ("Tests/site/waiting.json", lambda r: (r["page"], r["where"]), (),
             lambda r: f"{r['page']}: the words in {r['where']} may be out of sight until {r['until']}")):
        lines = list(compare(at(argv[0], path), now(path), key, wide, words))
        print(f"{path}: {len(now(path))} row(s), {len(at(argv[0], path))} at {argv[0]}")
        for looser, line in sorted(lines, key=lambda x: not x[0]):
            print("  " + line)
            n += looser
    print(f"{n} row(s) let more through than at {argv[0]}." + (" A person reads each of them before this is merged." if n else ""))
    return 3 if n else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
