#if canImport(WebKit)
import WebKit
import XCTest
@testable import NitroCookies

final class WebKitStoreKeeperTests: XCTestCase {
    // A fresh non-persistent store that no other test or web view has touched.
    func testSetCookieAnswersWithKeeper() async throws {
        let store = await MainActor.run { WKWebsiteDataStore.nonPersistent() }
        let keeper = await MainActor.run { makeWebKitStoreKeeper(store) }
        let cookie = HTTPCookie(properties: [.name: "keeper", .value: "1", .domain: "example.com", .path: "/"])!
        try await settleOnMain("setCookie", timeout: 10) { (done: @escaping (Void) -> Void) in
            store.httpCookieStore.setCookie(cookie) { done(()) }
        }
        _ = keeper
    }
}
#endif
