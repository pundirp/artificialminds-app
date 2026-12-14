#!/usr/bin/env python3
"""Mutation testing for AMCore (no dependencies).

  mutate.py list  [--max-per-file N]   writes the mutant list (JSON lines) to stdout
  mutate.py apply ID                    applies one mutant to its source file in place
  mutate.py show  ID                    prints the original and mutated line
  mutate.py tests ID                    prints the phase-1 and phase-2 test filters for the mutant's file

A mutant ID is FILE:LINE:COL:OP:N. Paths are relative to AMCore/Sources/AMCore. Run from AMCore/.
Operators: ROR (< <= > >= == != boundary and negation flips), LCR (&& <-> ||), NEG (drop a leading !),
BOOL (true <-> false), MINMAX (min <-> max), CONST (an integer literal +1 / -1), IFF (an if condition made false,
which removes the branch: an early return, a continue, a guard-like skip), ARITH (+ <-> -).
"""
import json, re, sys, hashlib

SRC = "Sources/AMCore/"
FILES = {
    "Sync/Fetcher.swift":        "BundleTierTests|DeepFetcherTests|FetcherEdgeTests|OfflineAssetsTests|SeedTests|SyncTests|StarterTests",
    "Sync/IndexSync.swift":      "DeepIndexDiffTests|DeepIndexSyncTests|SyncTests",
    "Store/OfflinePolicy.swift": "DeepOfflinePolicyTests|KeepSizeTests|OfflineAssetsTests|OfflinePolicyTests|StarterTests|BundleTierTests",
    "Store/FileStore.swift":     "DeepFileStoreTests|DeepFetcherTests|SyncTests|SeedTests|OfflineAssetsTests|FetcherEdgeTests|DeepLedgerTests",
    "Store/Ledger.swift":        "DeepLedgerTests|DeepFileStoreTests|DeepFetcherTests|DeepOfflinePolicyTests|OfflineAssetsTests|OfflinePolicyTests|SeedTests",
    "Index/IndexDecoder.swift":  "IndexDecodingTests|HostileIndexTests|DeepIndexFieldTests|DeepIndexHostileNumberTests|DeepIndexRoundTripTests|DeepIndexAuditTests|IndexAuditTests|StarterTests|DeepIndexSyncTests|LinkRouterTests|DeepLinkRouteTests",
    "Links/LinkRouter.swift":    "LinkRouterTests|LinkRouterSearchFragmentTests|DeepLinkRouteTests|DeepLinkFuzzTests|DeepSearchLinkTests|LinkEdgeTests|PlaceTests|DeepPlaceTests",
    "Links/SiteURL.swift":       "LinkRouterTests|DeepLinkRouteTests|DeepLinkFuzzTests|LinkEdgeTests|DeepFetcherTests|DeepLedgerTests|DeepIndexFieldTests|OfflineAssetsTests|DeepPageAssetsTests|IndexDecodingTests",
    "Today/TodaysPicture.swift": "TodayTests|DeepTodayTests|DeepWidgetFitTests|DeepOfflinePolicyTests|OfflinePolicyTests",
    "Lists/Lists.swift":         "ListsTests|DeepListsTests|DeepGalleryGridTests|GalleryGridEdgeTests|IndexDecodingTests",
    "Place/ReadingPlace.swift":  "PlaceTests|DeepPlaceTests",
    "Search/SearchEngine.swift": "SearchParityTests|SearchFuzzParityTests|DeepSearchTextTests|SearchIndexNextTests",
}
# Phase 2 (only for mutants phase 1 leaves alive): every test but the long search ones, or for the search engine
# every search test but the timing one.
SEARCH_HEAVY = "SearchParityTests|SearchFuzzParityTests|DeepSearchParityTests|DeepSearchPropertyTests|DeepSearchTextTests|DeepSearchIndexTests|DeepSearchSpeedTests|DeepSearchLayoutTests"
PHASE2_SEARCH = "SearchParityTests|SearchFuzzParityTests|DeepSearchParityTests|DeepSearchPropertyTests|DeepSearchTextTests|DeepSearchIndexTests|DeepSearchLayoutTests|SearchLayoutTests|SearchIndexNextTests|DeepSearchLinkTests|StarterTests"

def mask(line):
    """The line with string literal contents and the comment blanked out (same length), so operators are code."""
    out, i, n, q = [], 0, len(line), False
    while i < n:
        c = line[i]
        if not q and line.startswith("//", i):
            out.append(" " * (n - i)); break
        if c == '"':
            q = not q; out.append(c); i += 1; continue
        if q:
            if c == "\\" and i + 1 < n:
                out.append("  "); i += 2; continue
            out.append(" ")
        else:
            out.append(c)
        i += 1
    return "".join(out)

ROR = {"<": ["<="], "<=": ["<"], ">": [">="], ">=": [">"], "==": ["!="], "!=": ["=="]}

def mutants_for(path):
    lines = open(SRC + path).read().split("\n")
    out = []
    in_doc = False
    for ln, raw in enumerate(lines, 1):
        s = raw.strip()
        if s.startswith("///") or s.startswith("//") or s.startswith("import ") or s.startswith("*"):
            continue
        m = mask(raw)
        def add(col, old, new, op):
            assert raw[col:col + len(old)] == old, (path, ln, raw, old)
            out.append({"file": path, "line": ln, "col": col, "old": old, "new": new, "op": op})
        for mt in re.finditer(r"(?<=\s)(<=|>=|==|!=|<|>)(?=\s)", m):
            for r in ROR[mt.group(1)]:
                add(mt.start(), mt.group(1), r, "ROR")
        for mt in re.finditer(r"(?<=\s)(&&|\|\|)(?=\s)", m):
            add(mt.start(), mt.group(1), "||" if mt.group(1) == "&&" else "&&", "LCR")
        for mt in re.finditer(r"(?<![\w)\]!=])!(?=[\w(.$])", m):
            add(mt.start(), "!", "", "NEG")
        for mt in re.finditer(r"\b(true|false)\b", m):
            add(mt.start(), mt.group(1), "false" if mt.group(1) == "true" else "true", "BOOL")
        for mt in re.finditer(r"\b(min|max)\(", m):
            add(mt.start(), mt.group(1), "max" if mt.group(1) == "min" else "min", "MINMAX")
        for mt in re.finditer(r"(?<=\s)(\+|-)(?=\s)", m):
            add(mt.start(), mt.group(1), "-" if mt.group(1) == "+" else "+", "ARITH")
        for mt in re.finditer(r"(?<![\w.#\"x])(\d+)(?![\w.])", m):
            v = mt.group(1)
            if "_" in v or len(v) > 4: continue
            n = int(v)
            if raw[max(0, mt.start() - 1)] in "\"": continue
            add(mt.start(), v, str(n + 1), "CONST")
            if n > 0: add(mt.start(), v, str(n - 1), "CONST")
        # if CONDITION { ... }: the branch never taken. Not for `if let` / `if case` (bindings), not `else if`.
        mt = re.match(r"^(\s*)(?:\}\s*else\s+)?if\s+(.*)\{", m)
        if mt and not re.match(r"\s*(let|var|case)\b", mt.group(2)) and " let " not in mt.group(2) and "case " not in mt.group(2):
            start = m.index("if ", len(mt.group(1))) + 3
            brace = m.find("{", start)
            # the condition must end at the first brace of the line
            cond = raw[start:brace]
            if cond.strip() and "{" not in m[start:brace]:
                add(start, cond, "false ", "IFF")
                add(start, cond, "!(" + cond.strip() + ") ", "IFN")
        # DEL: a plain statement removed (an assignment, a call, an insert), one per `;` segment.
        if not re.match(r"\s*(let|var|return|guard|if|for|while|switch|case|default|func|init|public|static|private|struct|enum|class|actor|throw|do|catch|else|@|\}|\{|\)|\])", m) and m.strip():
            pos = len(m) - len(m.lstrip())
            for seg in re.finditer(r"[^;]+", m[pos:]):
                a, b = pos + seg.start(), pos + seg.end()
                text = raw[a:b]
                st = text.strip()
                if not st or st.endswith("{") or st.endswith(",") or st.endswith("(") or "{" in mask(text) and "}" not in mask(text):
                    continue
                if re.match(r"self\.\w+ = \w+$", st) or st.startswith("_ = "):
                    continue
                if re.match(r"[\w.\[\]]+\s*(=|\+=|-=)\s*\S", st) or re.match(r"(try\??\s+)?[\w.]+\(.*\)$", st) or re.match(r"_ = ", st):
                    lead = len(text) - len(text.lstrip())
                    add(a + lead, st, "", "DEL")
    for i, mu in enumerate(out):
        mu["id"] = f'{mu["file"]}:{mu["line"]}:{mu["col"]}:{mu["op"]}:{hashlib.sha1((mu["old"]+"->"+mu["new"]).encode()).hexdigest()[:6]}'
    return out

def all_mutants():
    res = []
    for f in FILES: res += mutants_for(f)
    return res

# The set the workflow runs: every mutant of the chosen kinds in the logic files, at most a few integer-constant and
# arithmetic mutants a file (the calendar arithmetic and the shuffle are checked bit for bit by vectors), and a
# fixed sample of the search engine (a port checked against the website's own answers).
def selected():
    import random
    rnd = random.Random(20261214)
    out = []
    for f in FILES:
        ms = mutants_for(f)
        if f.startswith("Search/"):
            pool = [m for m in ms if m["op"] in ("ROR", "LCR", "IFF", "NEG", "BOOL", "MINMAX", "DEL")]
            rnd.shuffle(pool)
            out += sorted(pool[:70], key=lambda m: (m["line"], m["col"]))
            continue
        cheap = [m for m in ms if m["op"] in ("CONST", "ARITH")]
        rest = [m for m in ms if m["op"] not in ("CONST", "ARITH")]
        rnd.shuffle(cheap)
        cap = 4 if f.startswith("Today/") else 8
        out += sorted(rest + cheap[:cap], key=lambda m: (m["line"], m["col"]))
    return out

def find(mid):
    for mu in mutants_for(mid.split(":")[0]):
        if mu["id"] == mid: return mu
    sys.exit(f"no mutant {mid}")

def apply(mu):
    p = SRC + mu["file"]
    lines = open(p).read().split("\n")
    raw = lines[mu["line"] - 1]
    assert raw[mu["col"]:mu["col"] + len(mu["old"])] == mu["old"]
    lines[mu["line"] - 1] = raw[:mu["col"]] + mu["new"] + raw[mu["col"] + len(mu["old"]):]
    open(p, "w").write("\n".join(lines))
    return raw, lines[mu["line"] - 1]

if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "list":
        for mu in all_mutants(): print(json.dumps(mu))
    elif cmd == "selected":
        for mu in selected(): print(mu["id"])
    elif cmd == "apply":
        apply(find(sys.argv[2]))
    elif cmd == "show":
        mu = find(sys.argv[2]); p = SRC + mu["file"]
        raw = open(p).read().split("\n")[mu["line"] - 1]
        print("-", raw.strip()); print("+", (raw[:mu["col"]] + mu["new"] + raw[mu["col"] + len(mu["old"]):]).strip())
    elif cmd == "tests":
        f = sys.argv[2].split(":")[0]
        print(FILES[f]); print(PHASE2_SEARCH if f.startswith("Search/") else SEARCH_HEAVY)
