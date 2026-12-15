import Foundation

/// The app's name on a visit to the site's counter (the owner's task of 14 December 2026): the page's count.js reads
/// `window.goatcounter.referrer` before `document.referrer`, and the dashboard shows it as the visit's source.
/// Form: "Artificial Minds <device> App <version>", with ", simulator" in a simulator build.
public enum VisitLabel {
    /// The device the app runs on, as the label names it.
    public enum Device: String, Sendable, CaseIterable {
        case iPhone = "iPhone"
        case iPad = "iPad"
        case mac = "Mac"
        case iPhoneDuo = "iPhone Duo"
    }

    /// The hardware model identifiers of the iPhone Duo, the folding iPhone (all four regional models share one:
    /// everymac.com "All iPhone Duo Models", theapplewiki.com "IPhone19,4"; read 15 December 2026). On a device the app
    /// reads it from utsname's machine field; on a simulator from SIMULATOR_MODEL_IDENTIFIER.
    public static let duoModels: Set<String> = ["iPhone19,4"]

    /// The device from what the system says about itself. The window's size plays no part (the owner ruled it out).
    /// - Parameters:
    ///   - onMac: ProcessInfo's isiOSAppOnMac or isMacCatalystApp.
    ///   - padIdiom: UIDevice's userInterfaceIdiom is .pad.
    ///   - model: the hardware model identifier, such as "iPhone19,4" ("" when unknown).
    public static func device(onMac: Bool, padIdiom: Bool, model: String) -> Device {
        if onMac { return .mac }
        if duoModels.contains(model) { return .iPhoneDuo }
        if padIdiom { return .iPad }
        return .iPhone
    }

    /// "Artificial Minds iPhone App 1.0", or "Artificial Minds iPad App 1.0, simulator".
    public static func label(device: Device, version: String, simulator: Bool) -> String {
        "Artificial Minds \(device.rawValue) App \(version)" + (simulator ? ", simulator" : "")
    }

    /// The script for the page's own content world, at document start: the label, JSON-encoded, as the referrer the
    /// page's count.js reads. count.js keeps an object that is already there (`window.goatcounter || {}`).
    /// With `counting` false (BuildFlags' countVisits, off in simulator builds) it also sets the counter's own
    /// `no_onload`: count.js then sends no visit when the page loads, and binds no click events. No bundled page calls
    /// `goatcounter.count` by hand.
    public static func script(label: String, counting: Bool) -> String {
        "window.goatcounter = window.goatcounter || {}; window.goatcounter.referrer = \(jsonString(label));"
            + (counting ? "" : " window.goatcounter.no_onload = true;")
    }

    /// A JSON string literal (quotes and escapes included), which JavaScript reads as the same string.
    static func jsonString(_ s: String) -> String {
        let data = try? JSONSerialization.data(withJSONObject: [s], options: [.withoutEscapingSlashes])
        let array = data.flatMap { String(data: $0, encoding: .utf8) } ?? "[\"\"]"
        return String(array.dropFirst().dropLast())
    }
}
