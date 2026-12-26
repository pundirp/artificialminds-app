import sys
r = sys.argv[1] + "/"
def edit(f, a, b):
    s = open(r + f).read(); assert s.count(a) == 1, a; open(r + f, "w").write(s.replace(a, b))
V = "App/Viewer/PictureViewer.swift"
edit("App/Viewer/PictureViewer.swift", "MakerMark(text: maker, size: PictureStand.markSize", 'MakerMark(text: maker, size: TestSwitch.force("H23MARK") ? 10.5 : PictureStand.markSize')
edit(V, "pages(pictures, room).frame(height: CGFloat(stand.room))", 'pages(pictures, room).frame(height: CGFloat(stand.room)).offset(y: jump ? -40 : 0)')
edit(V, "            showNote = false\n            place.zoomed = false\n", """            if TestSwitch.force("H23JUMP"), showNote { jump = true; DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { jump = false } }
            showNote = false\n            place.zoomed = false\n""")
edit(V, "    @State private var showNote = false\n", "    @State private var showNote = false\n    @State private var jump = false\n")
edit("UITests/Finger/FingerCase.swift", "        switch start {\n        case .fresh:", '        arguments += ["-uiTestingForce", ProcessInfo.processInfo.environment["H23"] ?? "NONE"]\n        switch start {\n        case .fresh:')
print("VS faults planted")
