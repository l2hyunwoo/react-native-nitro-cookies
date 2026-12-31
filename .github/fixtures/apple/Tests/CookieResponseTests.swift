import XCTest
@testable import NitroCookies
import NitroModules

final class CookieResponseTests: XCTestCase {
    private let cookies = try! HybridNitroCookies()
    private let sharedPolicy = HTTPCookieStorage.shared.cookieAcceptPolicy

    override func setUp() {
        super.setUp()
        removeSharedCookies()
    }

    override func tearDown() {
        removeSharedCookies()
        HTTPCookieStorage.shared.cookieAcceptPolicy = sharedPolicy
        super.tearDown()
    }

    /// (URL, Set-Cookie header, stored "name@domain" values)
    private let cases: [(String, String, [String])] = [
        ("https://nitro-a.com/", "id=1", ["id@nitro-a.com"]),
        ("https://nitro-a.com/", "id=1; Domain=nitro-a.com", ["id@.nitro-a.com"]),
        ("https://api.nitro-a.com/", "id=1; Domain=nitro-a.com", ["id@.nitro-a.com"]),
        ("https://API.Nitro-A.com/", "id=1; Domain=.NITRO-a.com", ["id@.nitro-a.com"]),
        ("http://localhost:3000/", "id=1; Domain=localhost", ["id@.localhost"]),
        ("http://127.0.0.1/", "id=1; Domain=127.0.0.1", ["id@127.0.0.1"]),
        ("https://API.Nitro-A.com/", "id=1", ["id@api.nitro-a.com"]),
        ("https://nitro-a.com./", "id=1", ["id@nitro-a.com"]),
        ("https://nitro-a.com./", "id=1; Domain=nitro-a.com", ["id@.nitro-a.com"]),
        ("http://127.0.0.1/", "id=1", ["id@127.0.0.1"]),
        ("http://127.0.0.1./", "id=1", ["id@127.0.0.1"]),
        ("http://[::1]/", "id=1", ["id@::1"]),
        ("http://[::1]/", "id=1; Domain=::1", ["id@::1"]),
        ("http://[0:0:0:0:0:0:0:1]/", "id=1", ["id@0:0:0:0:0:0:0:1"]),
        ("http://[2001:DB8::A]/", "id=1", ["id@2001:db8::a"]),
        ("http://[2001:DB8::A]/", "id=1; Domain=2001:db8::a", ["id@2001:db8::a"]),
        ("http://[fe80::1%25en0]/", "id=1", ["id@fe80::1%en0"]),
        ("https://nitro-a.com/", "id=1; Domain=nitro-b.com", []),
        ("https://nitro-a.com/", "id=1; Domain=api.nitro-a.com", []),
        ("https://notnitro-a.com/", "id=1; Domain=nitro-a.com", []),
        ("https://nitro-a.com/", "id=1; Domain=nitro-a.com; Domain=nitro-b.com", []),
        ("http://127.0.0.1/", "id=1; Domain=0.0.1", []),
        ("http://127.0.0.1/", "id=1; Domain=127.0.0.2", []),
        ("https://nitro-a.com/", "id=1; Domain=127.0.0.1", []),
        ("https://nitro-a.com/", "id=1; Domain=::1", []),
        ("http://[2001:db8::a]/", "id=1; Domain=2001:db8::b", []),
        ("https://nitro-a.com/", "id=1; Domain=com", []),
        ("https://nitro-a.co.uk/", "id=1; Domain=co.uk", []),
        ("https://nitro-a.com/", "a=1; Path=/, b=2; Domain=nitro-b.com, c=3; Domain=nitro-a.com",
         ["a@nitro-a.com", "c@.nitro-a.com"]),
        ("http://127.0.0.1/", "a=1; Path=/, b=2; Domain=127.0.0.2, c=3; Domain=127.0.0.1",
         ["a@127.0.0.1", "c@127.0.0.1"])
    ]

    func testSynchronousWritesKeepOnlyCookiesForTheResponseHost() throws {
        for (url, header, expected) in cases {
            removeSharedCookies()
            XCTAssertEqual(try cookies.setFromResponseSync(url: url, value: header), storesAll(header, expected), "\(url) \(header)")
            XCTAssertEqual(stored(), expected, "\(url) \(header)")
        }
    }

    func testAsynchronousWritesKeepOnlyCookiesForTheResponseHost() async throws {
        for (url, header, expected) in cases {
            removeSharedCookies()
            let result = try await cookies.setFromResponse(url: url, value: header).await()
            XCTAssertEqual(result, storesAll(header, expected), "\(url) \(header)")
            XCTAssertEqual(stored(), expected, "\(url) \(header)")
        }
    }

    func testCookiesForOtherHostsAreNotStored() throws {
        _ = try cookies.setFromResponseSync(url: "https://nitro-a.com/", value: "id=1; Domain=nitro-b.com")
        XCTAssertEqual(try cookies.getCookieHeaderSync(url: "https://nitro-b.com/"), "")
    }

    func testOtherHostsKeepTheirCookies() throws {
        _ = try cookies.setFromResponseSync(url: "https://nitro-b.com/", value: "id=kept; Domain=nitro-b.com")
        for header in ["id=2; Domain=nitro-b.com", "id=; Domain=nitro-b.com; Max-Age=0"] {
            _ = try cookies.setFromResponseSync(url: "https://nitro-a.com/", value: header)
            XCTAssertEqual(try cookies.getCookieHeaderSync(url: "https://nitro-b.com/"), "id=kept", header)
        }
    }

    func testExpiredCookieDeletesTheStoredOne() throws {
        for domain in ["", "; Domain=nitro-a.com"] {
            _ = try cookies.setFromResponseSync(url: "https://api.nitro-a.com/", value: "id=1" + domain)
            XCTAssertEqual(stored().count, 1)
            _ = try cookies.setFromResponseSync(url: "https://api.nitro-a.com/", value: "id=; Max-Age=0" + domain)
            XCTAssertEqual(stored(), [])
        }
    }

    func testExplicitWritesIgnoreTheSharedAcceptPolicy() throws {
        HTTPCookieStorage.shared.cookieAcceptPolicy = .never
        _ = try cookies.setFromResponseSync(url: "https://api.nitro-a.com/", value: "a=1, b=2; Domain=nitro-a.com")
        XCTAssertEqual(stored(), ["a@api.nitro-a.com", "b@.nitro-a.com"])
    }

    private func storesAll(_ header: String, _ expected: [String]) -> Bool {
        header.components(separatedBy: ", ").count == expected.count
    }

    private func stored() -> [String] {
        (HTTPCookieStorage.shared.cookies ?? []).map { "\($0.name)@\($0.domain)" }.sorted()
    }

    private func removeSharedCookies() {
        for cookie in HTTPCookieStorage.shared.cookies ?? [] { HTTPCookieStorage.shared.deleteCookie(cookie) }
    }
}
