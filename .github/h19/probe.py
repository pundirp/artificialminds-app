"""Temporary: spoils the widget in this copy, so that the system writes its limit for each size in its log."""
p = "Widget/TodayViews.swift"
s = open(p).read()
a = "        return CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary).map { UIImage(cgImage: $0) }\n"
assert s.count(a) == 1
s = s.replace(a, """        _ = opts
        let f = UIGraphicsImageRendererFormat(); f.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: 3000, height: 3000), format: f).image { c in UIColor.red.setFill(); c.fill(CGRect(x: 0, y: 0, width: 3000, height: 3000)) }
""")
open(p, "w").write(s)
p = "AMCore/Sources/AMCore/Today/WidgetPicture.swift"
s = open(p).read()
a = "return w > 0 && h > 0 && Double(w) * Double(h) < limit"
assert s.count(a) == 1
s = s.replace(a, "return limit > 0")
open(p, "w").write(s)
