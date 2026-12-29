"""Scratch: today is Held Up to the Window, and the widget's midnight comes in so many minutes. Prints that moment."""
import datetime, json, sys, time
at = int(time.time()) + int(sys.argv[1]) * 60
off = -at % 86400
if off > 43200: off -= 86400
today = datetime.datetime.fromtimestamp(at - 60 + off, datetime.timezone.utc).date().isoformat()
p = "Starter/app.json"
d = json.load(open(p, encoding="utf-8"))
d["rotation"] = {"start": today, "ids": ["held-up-to-the-window", "nearer-now", "warm-room", "every-door-it-has-been"]}
json.dump(d, open(p, "w", encoding="utf-8"), ensure_ascii=False)
p = "Widget/TodayViews.swift"
s = open(p).read()
zone = "calendar: { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(secondsFromGMT: %d)!; return c }()" % off
a = "count: count ?? kind.days, posters: ids)"
assert s.count(a) == 1
s = s.replace(a, "count: count ?? kind.days, " + zone + ", posters: ids)")
open(p, "w").write(s)
p = "Widget/TodaysPictureWidget.swift"
s = open(p).read()
a = "WidgetFirstDay.begin()"
assert s.count(a) == 1
s = s.replace(a, "WidgetFirstDay.begin(" + zone + ")")
open(p, "w").write(s)
print(at)
