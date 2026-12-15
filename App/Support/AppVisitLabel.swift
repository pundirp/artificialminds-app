import UIKit
import WebKit
import AMCore

/// The app's name on a visit to the site's counter (the owner's task of 14 December 2026): what the system says about
/// the device, passed to AMCore's VisitLabel. Read once.
@MainActor
enum AppVisitLabel {
    static let label: String = {
        let info = ProcessInfo.processInfo
        let device = VisitLabel.device(onMac: info.isiOSAppOnMac || info.isMacCatalystApp,
                                       padIdiom: UIDevice.current.userInterfaceIdiom == .pad,
                                       model: modelIdentifier)
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        #if targetEnvironment(simulator)
        let simulator = true
        #else
        let simulator = false
        #endif
        return VisitLabel.label(device: device, version: version, simulator: simulator)
    }()

    /// The hardware model identifier, such as "iPhone19,4": on a simulator the simulated device's, from the environment
    /// the simulator sets; on a device utsname's machine field.
    static var modelIdentifier: String {
        #if targetEnvironment(simulator)
        return ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] ?? ""
        #else
        var u = utsname()
        uname(&u)
        return withUnsafeBytes(of: &u.machine) { raw in
            String(decoding: raw.prefix { $0 != 0 }, as: UTF8.self)
        }
        #endif
    }

    /// The script that sets the label as the page's referrer: at document start, main frame only, in the page's own
    /// content world, where the page's count.js runs (a variable set in the app's own world is out of its sight).
    /// With the test flag's countVisits off (simulator builds), the same script tells count.js to send no visit.
    static var userScript: WKUserScript {
        WKUserScript(source: VisitLabel.script(label: label, counting: AppBuildFlags.current.isOn(.countVisits)),
                     injectionTime: .atDocumentStart, forMainFrameOnly: true, in: .page)
    }
}
