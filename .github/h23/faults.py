import sys
r = sys.argv[1] + "/"
def edit(f, a, b):
    s = open(r + f).read(); assert s.count(a) == 1, a; open(r + f, "w").write(s.replace(a, b))
V = "App/Viewer/PictureViewer.swift"
edit(V, "            // In the middle of its box, so every picture has its middle on one line, wide or tall.\n            .frame(maxWidth: .infinity, maxHeight: .infinity)",
     '            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: TestSwitch.force("H23TOP") ? .top : .center)')
edit(V, "title: title(p), note: note(p), lines:", 'title: title(p), note: TestSwitch.force("H23BIG") ? 0 : note(p), lines:')
edit(V, ".frame(height: min(tall, space))", '.frame(height: TestSwitch.force("H23OVER") ? tall : min(tall, space))')
edit(V, "pages(pictures, room).frame(height: CGFloat(stand.room))", 'pages(pictures, room).frame(height: CGFloat(stand.room)).offset(y: showNote && TestSwitch.force("H23MOVE") ? -20 : 0)')
edit("UITests/Finger/FingerCase.swift", "        switch start {\n        case .fresh:", '        arguments += ["-uiTestingForce", ProcessInfo.processInfo.environment["H23"] ?? "NONE"]\n        switch start {\n        case .fresh:')
print("VS faults planted")
