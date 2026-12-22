"""Brings f5's two Continue Reading tests to the owner's rule of 22 December: an essay counts after 20 seconds, a glance
does not take the strip, and a finished essay gives way to the unfinished one before it. Usage: f5-rule.py FingerTests.swift"""
import re, sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
def change(old, new, count):
    global s
    assert s.count(old) >= 1, old
    s = s.replace(old, new, count)
a = s.index("    func test06ContinueReadingFollowsTheReader()"); b = s.index("\n    }\n", a)
t = s[a:b]
one = '        sleep(2)\n        back()\n        tab("Home").tap()\n        sleep(1)\n        say("6 after A Likely Story'
assert one in t
t = t.replace(one, one.replace("sleep(2)", "sleep(24)"))
first = "        sleep(2)\n        let safe"
assert first in t
t = t.replace(first, first.replace("sleep(2)", "sleep(24)"))
last = '        XCTAssertTrue(strip.exists && strip.label.contains("Artificial Minds and the Law"), "opening an essay is enough")\n'
assert last in t
t = t.replace(last, """        XCTAssertTrue(strip.exists && strip.label.contains("A Likely Story"), "a glance does not take the strip")
        openFromLatest("Artificial Minds and the Law")
        sleep(24)
        back()
        tab("Home").tap()
        sleep(1)
        say("6 after 24 seconds in Law: '\\(strip.exists ? strip.label : "none")'")
        XCTAssertTrue(strip.exists && strip.label.contains("Artificial Minds and the Law"), "an essay open for 24 seconds takes the strip")
""")
s = s[:a] + t + s[b:]
a = s.index("    func test06AfterAnEssayIsFinished()"); b = s.index("\n    }\n", a)
t = s[a:b]
two = "        for _ in 0..<3 { drag(-0.5) }\n        sleep(2)\n"
assert two in t
t = t.replace(two, two.replace("sleep(2)", "sleep(24)"))
t += '\n        XCTAssertTrue(strip.exists && strip.label.contains("A Likely Story"), "a finished essay gives way to the unfinished one")'
s = s[:a] + t + s[b:]
open(p, "w", encoding="utf-8").write(s)
