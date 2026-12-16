import Foundation
import Darwin

/// Traced Debug runs only (`-uiTestingTrace` or `-uiTesting`): every trace line and every stall of the main thread go
/// to Library/Caches/am-trace.txt with the wall clock, so a test run can lay them beside the screen's video (step 7,
/// S7-firstrun-02: an experiment's bar stood still over a white body for 2 to 3 s). The workflow copies the file out of
/// the simulator's app folder. A Release build holds none of this.
enum TraceFile {
#if DEBUG
    private static let queue = DispatchQueue(label: "am.trace-file")
    nonisolated(unsafe) private static var handle: FileHandle?
    static let url: URL? = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?
        .appendingPathComponent("am-trace.txt")

    static func write(_ line: String) {
        let stamp = String(format: "%.3f", Date().timeIntervalSince1970)
        queue.async {
            guard let url else { return }
            if handle == nil {
                if !FileManager.default.fileExists(atPath: url.path) { FileManager.default.createFile(atPath: url.path, contents: nil) }
                handle = try? FileHandle(forWritingTo: url)
                handle?.seekToEndOfFile()
            }
            handle?.write((stamp + " " + line.replacingOccurrences(of: "\n", with: " / ") + "\n").data(using: .utf8)!)
        }
    }
#else
    static func write(_ line: String) {}
#endif
}

/// Traced Debug runs only: a watcher thread asks the main thread for a reply every 50 ms. When none comes for 250 ms
/// it notes a stall, takes the main thread's stack once at 300 ms and once at 1.5 s (a signal to the main thread,
/// whose handler only copies return addresses), and writes the stall's length when the main thread answers again.
enum StallWatch {
#if DEBUG
    nonisolated(unsafe) private static var mainThread: pthread_t?
    nonisolated(unsafe) private static var lastPong = CACurrentMediaTimeShim.now()
    nonisolated(unsafe) static var frames = UnsafeMutablePointer<UnsafeMutableRawPointer?>.allocate(capacity: 64)
    nonisolated(unsafe) static var frameCount: Int32 = 0
    nonisolated(unsafe) private static var started = false

    @MainActor static func start() {
        guard !started else { return }
        started = true
        mainThread = pthread_self()
        _ = frames; frameCount = 0; lastPong = CACurrentMediaTimeShim.now()   // set up here, never first in the signal handler
        signal(SIGUSR2, { _ in
            StallWatch.frameCount = backtrace(StallWatch.frames, 64)
        })
        let t = Thread {
            var stallFrom: Double = 0
            var sampled = 0
            while true {
                usleep(50_000)
                DispatchQueue.main.async { StallWatch.lastPong = CACurrentMediaTimeShim.now() }
                let now = CACurrentMediaTimeShim.now()
                let gap = now - StallWatch.lastPong
                if gap > 0.25 {
                    if stallFrom == 0 { stallFrom = StallWatch.lastPong; sampled = 0 }
                    if (sampled == 0 && gap > 0.3) || (sampled == 1 && gap > 1.5) {
                        sampled += 1
                        StallWatch.sample(String(format: "stall sample at %.0f ms", gap * 1000))
                    }
                } else if stallFrom != 0 {
                    let length = StallWatch.lastPong - stallFrom
                    TraceFile.write(String(format: "STALL main thread %.0f ms", length * 1000))
                    stallFrom = 0
                }
            }
        }
        t.name = "am.stall-watch"
        t.qualityOfService = .userInteractive
        t.start()
    }

    private static func sample(_ title: String) {
        guard let m = mainThread else { return }
        frameCount = 0
        pthread_kill(m, SIGUSR2)
        for _ in 0..<20 where frameCount == 0 { usleep(5_000) }
        let n = frameCount
        guard n > 0, let syms = backtrace_symbols(frames, n) else { TraceFile.write("STALL " + title + ": no stack"); return }
        var lines: [String] = []
        for i in 0..<Int(n) {
            if let s = syms[i] { lines.append(String(cString: s).split(separator: " ", omittingEmptySubsequences: true).dropFirst(3).joined(separator: " ")) }
        }
        free(syms)
        TraceFile.write("STALL " + title + ": " + lines.prefix(40).joined(separator: " | "))
    }
#else
    @MainActor static func start() {}
#endif
}

/// The monotonic clock in seconds (QuartzCore's CACurrentMediaTime without importing QuartzCore here).
enum CACurrentMediaTimeShim {
    static func now() -> Double {
        var t = timespec()
        clock_gettime(CLOCK_MONOTONIC, &t)
        return Double(t.tv_sec) + Double(t.tv_nsec) / 1e9
    }
}
