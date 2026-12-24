# The order of 24 December, 07:58 UTC: the grip is let go before the picture changes. For a test of the test alone.
p = "App/Viewer/PictureLine.swift"; s = open(p).read()
a = "            if n != index { go(n) }\n            hand = nil\n"; assert s.count(a) == 1
open(p, "w").write(s.replace(a, "            hand = nil\n            if n != index { go(n) }\n"))
