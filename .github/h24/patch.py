# Temporary: a scratch copy of the app that can stand still at a moment, carry a planted fault, or say when it was ready.
#   patch.py time FOLDER | patch.py all FOLDER
import os, sys
kind, root = sys.argv[1:3]
def sub(f, a, b, n=1):
    p = os.path.join(root, f); s = open(p).read()
    if s.count(a) != n: sys.exit("VS patch does not fit " + f)
    open(p, "w").write(s.replace(a, b))
CLOCK = '''
import Darwin
import QuartzCore
/// Temporary: when the tabs stood on the screen and when the main thread answered evenly, in milliseconds since the process began.
@MainActor enum LaunchClock {
    static var last = 0.0, worst = 0.0, calm = 0, told = false, shown = false
    static func since() -> Double {
        var info = kinfo_proc(), size = MemoryLayout<kinfo_proc>.stride
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
        sysctl(&mib, 4, &info, &size, nil, 0)
        let t = info.kp_proc.p_starttime, now = Date().timeIntervalSince1970
        return (now - Double(t.tv_sec) - Double(t.tv_usec) / 1e6) * 1000
    }
    static func say(_ s: String) { FileHandle.standardOutput.write(Data(("AMCLOCK " + s + "\\n").utf8)) }
    static func tabs() {
        guard !shown else { return }
        shown = true
        say("tabs \\(Int(since()))")
        DispatchQueue.main.async { DispatchQueue.main.async { say("free \\(Int(since()))"); last = since(); ping() } }
    }
    static func ping() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.01) {
            let now = since(), gap = now - last
            last = now
            worst = max(worst, gap)
            calm = gap < 34 ? calm + 1 : 0
            if calm == 10, !told { told = true; say("calm \\(Int(now))") }
            if now < 6000 { ping() } else { say("worst \\(Int(worst))") }
        }
    }
}
'''
with open(os.path.join(root, "App/Shell/ArtificialMindsApp.swift"), "a") as f: f.write(CLOCK)
sub("App/Shell/RootView.swift", "tabs.environment(\\.settingsDestination, $settingsReturn)\n",
    "tabs.environment(\\.settingsDestination, $settingsReturn).onAppear { LaunchClock.tabs() }\n")
if kind == "time": sys.exit(0)
O = "App/Support/Opening.swift"
sub(O, "        clock.run(length / 1000) {", '''        if let at = Double(ProcessInfo.processInfo.environment["AM_AT"] ?? "") { ms = at; return }
        clock.run(length / 1000) {''')
sub(O, "    /// The tabs come now, on Home,", '''    static let fault = ProcessInfo.processInfo.environment["AM_FAULT"] ?? ""
    func again() { guard Self.fault == "warm", OpeningRecord.shared.began > 0 else { return }; plays = true; OpeningRecord.shared.began += 1 }
    /// The tabs come now, on Home,''')
sub(O, '''        guard plays else { return }
        plays = false''', '''        guard plays, Self.fault != "release", ProcessInfo.processInfo.environment["AM_AT"] == nil else { return }
        plays = false''')
sub(O, "        if let logo { self.logo = logo }\n", '''        if let logo { self.logo = logo }
        if Self.fault == "turn", started != 0, home != nil { clock.stop(); clock.run(length / 1000) { [weak self] t in self?.ms = t * 2560 } }
''')
sub(O, ".allowsHitTesting(false).accessibilityHidden(true)", '.allowsHitTesting(Opening.fault == "swallow").accessibilityHidden(true)')
sub("App/Shell/ArtificialMindsApp.swift", "if phase == .active { ", "if phase == .active { Opening.shared.again(); ")
sub("UITests/Finger/FingerCase.swift", "app.launchEnvironment = environment\n",
    'app.launchEnvironment = environment.merging(["AM_FAULT": ProcessInfo.processInfo.environment["AM_FAULT"] ?? ""]) { a, _ in a }\n')
