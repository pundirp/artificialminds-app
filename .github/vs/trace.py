import re, sys
t0 = float(sys.argv[2]); out = []
for l in open(sys.argv[1], errors="replace"):
    m = re.match(r"(\d+\.\d+) (.*)", l)
    if not m: continue
    s = re.sub(r"^\[\d+ ms\] ", "", m.group(2))
    if re.match(r"(open reader|commit|bridge ready|didFinish|painted|cover lifted|nudge: the page|not drawn|page process|text there|drawn after|STALL main thread \d{4})", s):
        out.append("%.2f %s" % (float(m.group(1)) - t0, s[:34]))
print("; ".join(out[:24]))
