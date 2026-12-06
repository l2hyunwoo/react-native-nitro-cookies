import UIKit
#if canImport(WebKit)
import WebKit
#endif

@main
class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     configurationForConnecting session: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: session.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
}

class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession,
               options: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        window = UIWindow(windowScene: scene)
        let root = UIViewController()
        #if canImport(WebKit)
        // WebKit queues WKHTTPCookieStore.setCookie completions until a web view creates the
        // default data store (WebKit bug 185483), so the WebKit tests need one alive.
        root.view.addSubview(WKWebView(frame: .zero))
        #endif
        window?.rootViewController = root
        window?.makeKeyAndVisible()
    }
}
