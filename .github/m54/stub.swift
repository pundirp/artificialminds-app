import UIKit
@main final class Stub: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds); window?.rootViewController = UIViewController(); window?.rootViewController?.view.backgroundColor = .white
        window?.makeKeyAndVisible(); return true
    }
}
