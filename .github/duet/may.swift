// Asks nothing and opens no question on the screen: only reads what this runner is already allowed to do
import AppKit
import ApplicationServices
let s = CGSessionCopyCurrentDictionary() as? [String: Any]
print("press keys and read other windows: \(AXIsProcessTrusted())")
print("take pictures of the screen: \(CGPreflightScreenCaptureAccess())")
print("somebody signed in at the screen: \(s != nil), locked: \((s?["CGSSessionScreenIsLocked"] as? Bool) ?? false)")
print("Safari already open: \(!NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.Safari").isEmpty)")
