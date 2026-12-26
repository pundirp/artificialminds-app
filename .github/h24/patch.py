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
/// Temporary: milliseconds since the process began.
@MainActor enum LaunchClock {
    static var said: Set<String> = [], last = 0.0, worst = 0.0, at = 0.0
    static func since() -> Double {
        var info = kinfo_proc(), size = MemoryLayout<kinfo_proc>.stride
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
        sysctl(&mib, 4, &info, &size, nil, 0)
        let t = info.kp_proc.p_starttime, now = Date().timeIntervalSince1970
        return (now - Double(t.tv_sec) - Double(t.tv_usec) / 1e6) * 1000
    }
    static func say(_ s: String) { FileHandle.standardOutput.write(Data(("AMCLOCK " + s + "\\n").utf8)) }
    static func once(_ what: String) { if said.insert(what).inserted { say("\\(what) \\(Int(since()))") } }
    static func tick(_ ms: Double) {
        once("drop")
        let now = since()
        if last > 0, now - last > worst { worst = now - last; at = ms }
        last = now
        if ms > 2400, said.insert("gap").inserted { say("gap \\(Int(worst))"); say("gapat \\(Int(at))") }
    }
}
'''
with open(os.path.join(root, "App/Shell/ArtificialMindsApp.swift"), "a") as f: f.write(CLOCK)
sub("App/Shell/RootView.swift", "tabs.environment(\\.settingsDestination, $settingsReturn)\n",
    "tabs.environment(\\.settingsDestination, $settingsReturn).onAppear { LaunchClock.once(\"tabs\") }\n")
O = "App/Support/Opening.swift"
sub(O, "            guard let self, plays else { return }\n", "            guard let self, plays else { return }\n            LaunchClock.tick(ms)\n")
sub(O, "        if !options.urlContexts.isEmpty", '        LaunchClock.once("scene")\n        if !options.urlContexts.isEmpty')
if ".onAppear { Opening.shared.start() }" in open(os.path.join(root, O)).read(): sub(O, "                .onAppear { Opening.shared.start() }", '                .onAppear { Opening.shared.start(); CATransaction.setCompletionBlock { MainActor.assumeIsolated { LaunchClock.once("shown") } } }')
if kind == "time": sys.exit(0)
sub(O, "    /// Its first picture stands", '''    static let fault = ProcessInfo.processInfo.environment["AM_FAULT"] ?? "", still = Double(ProcessInfo.processInfo.environment["AM_AT"] ?? "")
    func again() { guard Self.fault == "warm", OpeningRecord.shared.began > 0 else { return }; plays = true; OpeningRecord.shared.began += 1 }
    /// Its first picture stands''')
sub(O, "        clock.run(3600) {", "        if let at = Self.still { ms = at; return }\n        clock.run(3600) {")
sub(O, "LogoOpening.portion(passed, $0, $0 + 240))", "Self.still != nil ? 1 : LogoOpening.portion(passed, $0, $0 + 240))")
sub(O, "        guard plays else { return }\n        plays = false", "        guard plays, Self.fault != \"release\", Self.still == nil else { return }\n        plays = false")
sub(O, "        if let home { self.home = home }\n", "        if let home { self.home = home; if Self.fault == \"turn\", came != nil { clock.stop(); clock.run(3600) { [weak self] t in self?.ms = t * 360_000 } } }\n")
sub(O, "assumeIsolated { self?.end(\"away\") }", "assumeIsolated { if Self.fault != \"leave\" { self?.end(\"away\") } }")
sub(O, "options.userActivities.isEmpty {", "options.userActivities.isEmpty, Opening.fault != \"address\" {")
sub(O, "event.type == .scroll ||", "Opening.fault != \"scroll\", event.type == .scroll ||")
sub(O, "            Opening.shared.input(\"a key\")", "            if Opening.fault != \"key\" { Opening.shared.input(\"a key\") }")
sub(O, ".allowsHitTesting(false).accessibilityHidden(true)", '.allowsHitTesting(Opening.fault == "swallow").accessibilityHidden(true)')
sub("App/Shell/ArtificialMindsApp.swift", "if phase == .active { ", "if phase == .active { Opening.shared.again(); ")
sub("UITests/Finger/FingerCase.swift", "app.launchEnvironment = environment\n",
    'app.launchEnvironment = environment.merging(["AM_FAULT": ProcessInfo.processInfo.environment["AM_FAULT"] ?? ""]) { a, _ in a }\n')
