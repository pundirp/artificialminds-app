# The last picture of an opening: does each third of the page's part of the screen hold dark marks? PNG read with the
# standard library alone.
import struct, sys, zlib
def png(path):
    d = open(path, "rb").read(); i = 8; z = b""
    while i < len(d):
        n, k = struct.unpack(">I4s", d[i:i + 8]); b = d[i + 8:i + 8 + n]; i += 12 + n
        if k == b"IHDR": w, h, bits, col = struct.unpack(">IIBB", b[:10])
        if k == b"IDAT": z += b
    ch = {2: 3, 6: 4, 0: 1, 4: 2}[col]; by = bits // 8; bpp = ch * by; raw = zlib.decompress(z); st = w * bpp
    prev = bytearray(st); rows = []; p = 0
    for y in range(h):
        f = raw[p]; r = bytearray(raw[p + 1:p + 1 + st]); p += st + 1
        if f == 1:
            for x in range(bpp, st): r[x] = (r[x] + r[x - bpp]) & 255
        elif f == 2:
            for x in range(st): r[x] = (r[x] + prev[x]) & 255
        elif f == 3:
            for x in range(st): r[x] = (r[x] + ((r[x - bpp] if x >= bpp else 0) + prev[x] >> 1)) & 255
        elif f == 4:
            for x in range(st):
                a = r[x - bpp] if x >= bpp else 0; b = prev[x]; c = prev[x - bpp] if x >= bpp else 0
                q = a + b - c; pa, pb, pc = abs(q - a), abs(q - b), abs(q - c)
                r[x] = (r[x] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        rows.append(r); prev = r
    return w, h, bpp, by, rows
w, h, bpp, by, rows = png(sys.argv[1])
res = []
for a, b in ((.15, .4), (.4, .65), (.65, .9)):
    n = dark = 0
    for y in range(int(h * a), int(h * b), 4):
        for x in range(int(w * .03), int(w * .95), 4):
            n += 1; dark += rows[y][x * bpp + (by if bpp >= 3 * by else 0)] < 150
    res.append(100.0 * dark / n)
print("VS|%s|end picture dark marks, top middle bottom third: %.1f%% %.1f%% %.1f%%  %s" % (sys.argv[2], *res, "TEXT" if sum(r > .3 for r in res) >= 2 else "WHITE OR NEARLY"))
