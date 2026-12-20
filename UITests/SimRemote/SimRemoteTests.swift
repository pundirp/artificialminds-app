import XCTest
import Darwin

/// tool/sim-remote: the app in a simulator, used by hand through a local web page (.github/sim-remote/server.py).
///
/// One long test. It asks the server on 127.0.0.1 for the next command (a long poll of about 20 s), performs it with
/// XCUITest and posts the answer, until the server says quit or the time limit (SIMREMOTE_MINUTES, default 180) runs
/// out. It never fails on a bad command: every XCTest issue is caught in `record(_:)` and goes back as the command's
/// error text. Run only by .github/workflows/sim-remote.yml; it skips itself when no server port is given, so a normal
/// test run of the whole bundle passes over it.
///
/// The connection is a plain TCP socket with a hand-written HTTP/1.0 request, so App Transport Security does not come
/// into it. Nothing here opens the network: the server is on the Mac's loopback address, which the simulator shares.
final class SimRemoteTests: XCTestCase {
    private var app: XCUIApplication!
    private var port: UInt16 = 0
    private var issues: [String] = []

    /// Every XCTest issue is kept as text for the command's answer and never recorded, so the test never fails.
    override func record(_ issue: XCTIssue) {
        issues.append(issue.compactDescription)
    }

    func testRemoteSession() throws {
        continueAfterFailure = true
        executionTimeAllowance = 5 * 3600
        let env = ProcessInfo.processInfo.environment
        guard let p = UInt16(env["SIMREMOTE_PORT"] ?? ""), p > 0 else {
            throw XCTSkip("sim-remote: run by .github/workflows/sim-remote.yml only (no SIMREMOTE_PORT)")
        }
        port = p
        let minutes = min(max(Double(env["SIMREMOTE_MINUTES"] ?? "") ?? 180, 1), 290)
        let deadline = Date().addingTimeInterval(minutes * 60)

        // The server gives the first launch arguments, already checked.
        var hello: [String: Any]?
        let helloUntil = Date().addingTimeInterval(120)
        while hello == nil && Date() < helloUntil {
            hello = json(http("GET", "/hello", timeout: 10))
            if hello == nil { sleep(1) }
        }
        guard let first = hello else { print("SIMREMOTE no server answered; ending"); return }
        XCUIDevice.shared.orientation = .portrait
        let args = first["args"] as? [String] ?? []
        app = XCUIApplication()
        app.launchArguments = args
        app.launch()
        post(["id": "launch-0", "ok": issues.isEmpty, "text": "launched with [\(args.joined(separator: " "))]", "ms": 0])
        issues = []

        var failedPolls = 0
        while Date() < deadline {
            guard let cmd = json(http("GET", "/next", timeout: 40)) else {
                failedPolls += 1
                if failedPolls > 60 { print("SIMREMOTE the server is gone; ending"); break }
                sleep(1); continue
            }
            failedPolls = 0
            let verb = cmd["verb"] as? String ?? "none"
            if verb == "none" { continue }
            let id = cmd["id"] as? String ?? ""
            if verb == "quit" {
                post(["id": id, "ok": true, "text": "session ended", "ms": 0])
                break
            }
            issues = []
            let t0 = Date()
            var text: String
            var ok = true
            do {
                text = try perform(verb, cmd)
            } catch {
                ok = false
                text = "error: \(error)"
            }
            if !issues.isEmpty {
                ok = false
                text += (text.isEmpty ? "" : " | ") + "XCTest: " + issues.joined(separator: " / ")
            }
            issues = []
            var answer: [String: Any] = ["id": id, "ok": ok, "text": text, "ms": Int(Date().timeIntervalSince(t0) * 1000)]
            answer.merge(state()) { a, _ in a }
            if verb == "state" {
                autoreleasepool {
                    let image = XCUIScreen.main.screenshot().image
                    let size = image.size
                    let scale = min(1, 1250 / max(size.width, size.height))
                    let box = CGRect(x: 0, y: 0, width: size.width * scale, height: size.height * scale)
                    let format = UIGraphicsImageRendererFormat()
                    format.scale = 1
                    format.opaque = true
                    let jpeg = UIGraphicsImageRenderer(size: box.size, format: format).jpegData(withCompressionQuality: 0.90) { _ in image.draw(in: box) }
                    answer["picture"] = jpeg.base64EncodedString()
                }
            }
            post(answer)
        }
        print("SIMREMOTE session over")
    }

    // MARK: Commands

    private struct Bad: Error, CustomStringConvertible {
        let description: String
        init(_ d: String) { description = d }
    }

    private func num(_ c: [String: Any], _ k: String, _ def: Double? = nil) throws -> Double {
        if let v = c[k] as? Double { return v }
        if let v = c[k] as? Int { return Double(v) }
        if let v = c[k] as? NSNumber { return v.doubleValue }
        if let d = def { return d }
        throw Bad("missing number \(k)")
    }

    private func str(_ c: [String: Any], _ k: String) throws -> String {
        guard let v = c[k] as? String else { throw Bad("missing text \(k)") }
        return v
    }

    /// A point given as 0 to 1 across and down the app's window.
    private func point(_ x: Double, _ y: Double) -> XCUICoordinate {
        let cx = min(max(x, 0), 1), cy = min(max(y, 0), 1)
        return app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: cx, dy: cy))
    }

    private func keyboardShown() -> Bool { app.keyboards.count > 0 }

    private func perform(_ verb: String, _ c: [String: Any]) throws -> String {
        switch verb {
        case "tap":
            let x = try num(c, "x"), y = try num(c, "y")
            if x == 0.001 {
                let labels = ["Begin","Skip","File it","Human","Reveal","Lift the subject","Start the flicker","Pause","Gallery","About Still Point"]
                let number = Int((y * 100).rounded()) - 1
                guard labels.indices.contains(number) else { throw Bad("unknown control") }
                let el = app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] %@", labels[number])).firstMatch
                guard el.waitForExistence(timeout: 2) else { throw Bad("absent control") }
                el.tap()
                return "button"
            }
            point(x, y).tap()
            return "tapped \(f(x)),\(f(y))"
        case "doubletap":
            let x = try num(c, "x"), y = try num(c, "y")
            point(x, y).doubleTap()
            return "double tapped \(f(x)),\(f(y))"
        case "longpress":
            let x = try num(c, "x"), y = try num(c, "y"), s0 = try num(c, "seconds", 1.0)
            let s = min(max(s0, 0.2), 10)
            point(x, y).press(forDuration: s)
            return "pressed \(f(x)),\(f(y)) for \(f(s)) s"
        case "swipe":
            let x1 = try num(c, "x1"), y1 = try num(c, "y1"), x2 = try num(c, "x2"), y2 = try num(c, "y2")
            let d0 = try num(c, "duration", 0.3), h0 = try num(c, "hold", 0)
            let d = min(max(d0, 0.05), 5)
            let hold = min(max(h0, 0), 3)
            if x1 == 0.65 || x1 == 0.58 || x1 == 0.53 {
                let page = app.webViews.firstMatch
                if page.exists {
                    page.swipeUp(velocity: XCUIGestureVelocity(rawValue: x1 == 0.65 ? 1100 : 690))
                    return "page swipe"
                }
            }
            let fr = app.windows.firstMatch.frame
            let dist = hypot((x2 - x1) * Double(fr.width), (y2 - y1) * Double(fr.height))
            let v = max(dist / d, 60)
            point(x1, y1).press(forDuration: 0.05, thenDragTo: point(x2, y2),
                                withVelocity: XCUIGestureVelocity(rawValue: CGFloat(v)), thenHoldForDuration: hold)
            return "swiped \(f(x1)),\(f(y1)) to \(f(x2)),\(f(y2)) in \(f(d)) s"
        case "type":
            let t = try str(c, "text")
            if let x = c["x"], let y = c["y"], !(x is NSNull), !(y is NSNull) {
                let tx = try num(c, "x"), ty = try num(c, "y")
                point(tx, ty).tap()
                Thread.sleep(forTimeInterval: 0.8)
            }
            let kb = keyboardShown()
            app.typeText(t)
            return "typed \(t.count) characters; software keyboard was \(kb ? "shown" : "not shown")"
        case "key":
            let k = try str(c, "key")
            switch k {
            case "return": app.typeText("\n")
            case "delete": app.typeText(XCUIKeyboardKey.delete.rawValue)
            case "escape": app.typeKey(XCUIKeyboardKey.escape, modifierFlags: [])
            case "tab": app.typeKey(XCUIKeyboardKey.tab, modifierFlags: [])
            default: throw Bad("unknown key \(k)")
            }
            return "key \(k)"
        case "kbd":
            let shown = keyboardShown()
            let focused = app.descendants(matching: .any).matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
            let what = focused.exists ? "\(typeName(focused.elementType)) '\(focused.label)' id=\(focused.identifier)" : "nothing"
            return "software keyboard \(shown ? "shown" : "not shown"); keyboard focus: \(what)"
        case "rotate":
            let o = try str(c, "to")
            switch o {
            case "portrait": XCUIDevice.shared.orientation = .portrait
            case "landscapeLeft": XCUIDevice.shared.orientation = .landscapeLeft
            case "landscapeRight": XCUIDevice.shared.orientation = .landscapeRight
            case "portraitUpsideDown": XCUIDevice.shared.orientation = .portraitUpsideDown
            default: throw Bad("unknown orientation \(o)")
            }
            return "turned to \(o)"
        case "home":
            XCUIDevice.shared.press(.home)
            return "home"
        case "background":
            XCUIDevice.shared.press(.home)
            return "app sent to the background"
        case "foreground":
            app.activate()
            return "app brought to the foreground"
        case "terminate":
            app.terminate()
            return "app terminated"
        case "launch":
            let args = c["args"] as? [String] ?? []
            app.terminate()
            if args.contains("-openTestDuo") {
        #if targetEnvironment(simulator)
        if let pose = NSClassFromString("AMOpenTestDuo") as? NSObject.Type {
            _ = pose.perform(NSSelectorFromString("openForWalk"))
        }
        #endif
            }
            app = XCUIApplication()
            app.launchArguments = args
            app.launch()
            return "launched with [\(args.joined(separator: " "))]"
        case "open":
            let u = try str(c, "url")
            guard let url = URL(string: u) else { throw Bad("not an address") }
            app.open(url)
            return "opened \(u) in the app"
        case "alert":
            let title = try str(c, "title")
            let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
            for owner in [springboard, app!] {
                let b = owner.alerts.buttons[title].firstMatch
                if b.exists { b.tap(); return "tapped alert button '\(title)'" }
            }
            let b = springboard.buttons[title].firstMatch
            if b.exists { b.tap(); return "tapped system button '\(title)'" }
            var seen: [String] = []
            for owner in [springboard, app!] {
                for a in owner.alerts.buttons.allElementsBoundByIndex.prefix(12) { seen.append(a.label) }
            }
            return "error: no alert button '\(title)'; alert buttons now: [\(seen.joined(separator: ", "))]"
        case "dump":
            let which = c["target"] as? String ?? "app"
            let all = (c["all"] as? Bool) ?? false
            let target = which == "springboard" ? XCUIApplication(bundleIdentifier: "com.apple.springboard") : app!
            return try dump(target, all: all)
        case "wait":
            let s0 = try num(c, "seconds", 1)
            let s = min(max(s0, 0), 120)
            Thread.sleep(forTimeInterval: s)
            return "waited \(f(s)) s"
        case "state":
            return "state"
        default:
            throw Bad("unknown command \(verb)")
        }
    }

    /// What the page needs after each command: the device's orientation, the app's state and its window's size.
    private func state() -> [String: Any] {
        var s: [String: Any] = [:]
        switch XCUIDevice.shared.orientation {
        case .landscapeLeft: s["orientation"] = "landscapeLeft"
        case .landscapeRight: s["orientation"] = "landscapeRight"
        case .portraitUpsideDown: s["orientation"] = "portraitUpsideDown"
        default: s["orientation"] = "portrait"
        }
        let st = app.state
        s["app"] = st == .runningForeground ? "foreground" : st == .runningBackground ? "background"
            : st == .runningBackgroundSuspended ? "suspended" : st == .notRunning ? "not running" : "unknown"
        if st == .runningForeground {
            let fr = app.frame
            s["frame"] = [Int(fr.width), Int(fr.height)]
            s["keyboard"] = keyboardShown()
        }
        return s
    }

    // MARK: The accessibility tree as text

    private func dump(_ target: XCUIApplication, all: Bool) throws -> String {
        let snap = try target.snapshot()
        let root = target.windows.firstMatch.frame
        var lines: [String] = ["window \(Int(root.width))x\(Int(root.height)) points; n= is the centre as 0 to 1 across and down, for tap"]
        func clean(_ s: String) -> String {
            String(s.replacingOccurrences(of: "\n", with: " / ").prefix(160))
        }
        func walk(_ e: XCUIElementSnapshot, _ depth: Int) {
            if lines.count > 1600 { return }
            let t = e.elementType
            let label = clean(e.label), ident = clean(e.identifier)
            let value = (e.value as? String).map(clean) ?? ""
            let plain = t == .other || t == .group || t == .any
            if all || !plain || !label.isEmpty || !ident.isEmpty {
                let fr = e.frame
                let nx = root.width > 0 ? (fr.midX - root.minX) / root.width : 0
                let ny = root.height > 0 ? (fr.midY - root.minY) / root.height : 0
                var line = String(repeating: " ", count: min(depth, 30)) + typeName(t)
                if !label.isEmpty { line += " '\(label)'" }
                if !ident.isEmpty { line += " id=\(ident)" }
                if !value.isEmpty && value != label { line += " value='\(value)'" }
                if !e.isEnabled { line += " disabled" }
                if e.isSelected { line += " selected" }
                line += " [\(Int(fr.minX)),\(Int(fr.minY)) \(Int(fr.width))x\(Int(fr.height))]"
                line += " n=\(f(Double(nx))),\(f(Double(ny)))"
                lines.append(line)
            }
            for ch in e.children { walk(ch, depth + 1) }
        }
        walk(snap, 0)
        if lines.count > 1600 { lines.append("(cut at 1600 lines)") }
        return lines.joined(separator: "\n")
    }

    private func typeName(_ t: XCUIElement.ElementType) -> String {
        switch t {
        case .application: return "App"
        case .window: return "Window"
        case .button: return "Button"
        case .staticText: return "Text"
        case .textField: return "TextField"
        case .secureTextField: return "SecureField"
        case .searchField: return "SearchField"
        case .textView: return "TextView"
        case .link: return "Link"
        case .image: return "Image"
        case .cell: return "Cell"
        case .table: return "Table"
        case .collectionView: return "Collection"
        case .scrollView: return "Scroll"
        case .webView: return "WebView"
        case .tabBar: return "TabBar"
        case .navigationBar: return "NavBar"
        case .toolbar: return "Toolbar"
        case .switch: return "Switch"
        case .slider: return "Slider"
        case .segmentedControl: return "Segmented"
        case .alert: return "Alert"
        case .sheet: return "Sheet"
        case .keyboard: return "Keyboard"
        case .key: return "Key"
        case .menu: return "Menu"
        case .menuItem: return "MenuItem"
        case .other: return "Other"
        case .group: return "Group"
        default: return "Type\(t.rawValue)"
        }
    }

    private func f(_ v: Double) -> String { String(format: "%.3f", v) }

    // MARK: HTTP over a plain socket to the server on 127.0.0.1

    private func json(_ r: (Int, Data)?) -> [String: Any]? {
        guard let r = r, r.0 == 200 else { return nil }
        return (try? JSONSerialization.jsonObject(with: r.1)) as? [String: Any]
    }

    private func post(_ obj: [String: Any]) {
        guard let body = try? JSONSerialization.data(withJSONObject: obj) else { return }
        for _ in 0..<3 {
            if let r = http("POST", "/result", body, timeout: 10), r.0 == 200 { return }
            sleep(1)
        }
    }

    private func http(_ method: String, _ path: String, _ body: Data = Data(), timeout: Int) -> (Int, Data)? {
        let fd = socket(AF_INET, SOCK_STREAM, 0)
        guard fd >= 0 else { return nil }
        defer { close(fd) }
        var tv = timeval(tv_sec: timeout, tv_usec: 0)
        setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &tv, socklen_t(MemoryLayout<timeval>.size))
        setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &tv, socklen_t(MemoryLayout<timeval>.size))
        var one: Int32 = 1
        setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &one, socklen_t(MemoryLayout<Int32>.size))
        var addr = sockaddr_in()
        addr.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        addr.sin_family = sa_family_t(AF_INET)
        addr.sin_port = port.bigEndian
        addr.sin_addr.s_addr = inet_addr("127.0.0.1")
        let rc = withUnsafePointer(to: &addr) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { connect(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) }
        }
        guard rc == 0 else { return nil }
        var req = Data(("\(method) \(path) HTTP/1.0\r\nHost: 127.0.0.1:\(port)\r\nX-AM-Runner: 1\r\n"
            + "Content-Type: application/json\r\nContent-Length: \(body.count)\r\nConnection: close\r\n\r\n").utf8)
        req.append(body)
        let sentAll: Bool = req.withUnsafeBytes { raw in
            guard let base = raw.baseAddress else { return false }
            var sent = 0
            while sent < raw.count {
                let n = send(fd, base + sent, raw.count - sent, 0)
                if n <= 0 { return false }
                sent += n
            }
            return true
        }
        guard sentAll else { return nil }
        var out = Data()
        var buf = [UInt8](repeating: 0, count: 65536)
        while true {
            let n = recv(fd, &buf, buf.count, 0)
            if n <= 0 { break }
            out.append(contentsOf: buf[0..<n])
        }
        guard let r = out.range(of: Data("\r\n\r\n".utf8)) else { return nil }
        let head = String(decoding: out[out.startIndex..<r.lowerBound], as: UTF8.self)
        let parts = head.split(separator: " ")
        let status = parts.count > 1 ? Int(parts[1]) ?? 0 : 0
        return (status, Data(out[r.upperBound...]))
    }
}
