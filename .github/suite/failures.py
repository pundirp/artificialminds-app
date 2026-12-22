# Prints, for each failing test case in an xcodebuild log, its last 60 step lines without the element trees.
import re, sys
cur, buf = None, []
for l in open(sys.argv[1], errors="replace"):
    l = l.rstrip()
    if re.match(r"Test Case .* started", l): cur, buf = l, [l]; continue
    if cur is None: continue
    if re.search(r" t = |error:|[|]", l) and not re.search(r"Requesting snapshot|to idle|Capturing element|Checking .Expect", l): buf.append(l[:600])
    if re.match(r"Test Case .* (passed|failed|skipped)", l):
        if " failed" in l: print("\n".join(buf[:1] + buf[-60:] + [l, ""]))
        cur = None
