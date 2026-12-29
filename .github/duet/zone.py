# Usage: zone.py SPEC FOLDER. SPEC "mid+9": the time zone in which midnight comes 9 minutes from now, on a whole minute. "mid+9@+600": the zone
# that many minutes further east. "GMT+0530": that one. "same" or "same@-180": the zone
# of the last start, or one that many minutes further east. Prints its name, and writes the midnight and the offset into FOLDER.
import re, sys, time
spec, d = sys.argv[1:3]; now = time.time()
z = re.fullmatch(r"same(?:@([+-]\d+))?", spec); m = re.fullmatch(r"mid\+(\d+)(?:@([+-]\d+))?", spec)
if z: off = int(open(d + "/offset").read()) // 60 + int(z[1] or 0)
elif m: off = (-(int((now + int(m[1]) * 60) // 60 * 60) % 86400) // 60) % 1440; off = off - 1440 if off > 840 else off; off += int(m[2] or 0)
else: g = re.fullmatch(r"GMT([+-])(\d\d)(\d\d)", spec); off = (int(g[2]) * 60 + int(g[3])) * (1 if g[1] == "+" else -1)
local = now + off * 60; mid = (local // 86400 + 1) * 86400 - off * 60
open(d + "/midnight", "w").write(str(int(mid))); open(d + "/offset", "w").write(str(off * 60))
print("GMT%s%02d%02d" % ("+" if off >= 0 else "-", abs(off) // 60, abs(off) % 60))
