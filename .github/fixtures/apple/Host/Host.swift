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
        // Without a visible web view, cookie store calls in the simulator can take seconds or
        // time out after a short idle period.
        let webView = WKWebView(frame: CGRect(x: 0, y: 0, width: 200, height: 200))
        webView.loadHTMLString("<p>NitroCookies tests</p>", baseURL: nil)
        root.view.addSubview(webView)
        #endif
        window?.rootViewController = root
        window?.makeKeyAndVisible()
    }
}
