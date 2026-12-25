import XCTest
@testable import NitroCookies

/// Validation and conversion rules that need only shared storage.
final class CookieRuleTests: XCTestCase {
    private let cookies = try! HybridNitroCookies()
    private let url = "https://api.nitro-rule.example/"

    override func tearDown() {
        for cookie in HTTPCookieStorage.shared.cookies ?? [] where cookie.domain.hasSuffix("nitro-rule.example") {
            HTTPCookieStorage.shared.deleteCookie(cookie)
        }
        super.tearDown()
    }

    private func cookie(_ name: String, value: String = "1", domain: String? = nil,
                        expires: String? = nil, httpOnly: Bool = false) -> Cookie {
        Cookie(name: name, value: value, path: "/", domain: domain,
               version: nil, expires: expires, secure: true, httpOnly: httpOnly)
    }

    private func assertThrows(_ code: String, _ operation: @autoclosure () throws -> Any, line: UInt = #line) {
        XCTAssertThrowsError(try operation(), line: line) { XCTAssertEqual(nativeCode($0), code, line: line) }
    }

    func testURLsNeedAnHTTPScheme() {
        for invalid in ["api.nitro-rule.example", "ftp://api.nitro-rule.example/", ""] {
            assertThrows("INVALID_URL 1", try cookies.getSync(url: invalid))
            assertThrows("INVALID_URL 1", try cookies.getListSync(url: invalid))
            assertThrows("INVALID_URL 1", try cookies.getCookieHeaderSync(url: invalid))
            assertThrows("INVALID_URL 1", try cookies.setSync(url: invalid, cookie: cookie("a")))
        }
    }

    func testForeignDomainsAreRejectedBeforeAnyWrite() throws {
        for foreign in ["elsewhere.example", "rule.example", "other.nitro-rule.example"] {
            assertThrows("DOMAIN_MISMATCH 2", try cookies.setSync(url: url, cookie: cookie("a", domain: foreign)))
            assertThrows("DOMAIN_MISMATCH 2",
                         try cookies.setManySync(url: url, cookies: [cookie("first"), cookie("a", domain: foreign)]))
        }
        XCTAssertTrue(try cookies.getListSync(url: url).isEmpty)
    }

    func testHttpOnlyCookiesCannotInjectHeaders() throws {
        for separator in ["\r", "\n", "\0", "\r\n"] {
            // Foundation may also reject the cookie or cut its value at the separator.
            _ = try? cookies.setSync(url: url, cookie: cookie("safe", value: "a\(separator)b=c", httpOnly: true))
            let stored = try cookies.getListSync(url: url)
            XCTAssertTrue(stored.allSatisfy { $0.name == "safe" && ["a", "ab=c"].contains($0.value) && $0.httpOnly == true }, "\(stored)")
        }
    }

    func testHttpOnlyAndSecureAreStored() throws {
        _ = try cookies.setSync(url: url, cookie: cookie("flags", httpOnly: true))
        let stored = try XCTUnwrap(cookies.getSync(url: url).first)
        XCTAssertEqual(stored.httpOnly, true)
        XCTAssertEqual(stored.secure, true)
    }

    func testExpiresKeepsItsDate() throws {
        // Foundation caps cookie lifetimes at 400 days, so the date must be near.
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let expires = formatter.string(from: Date(timeIntervalSince1970: Date().timeIntervalSince1970.rounded() + 86_400))
        for httpOnly in [false, true] {
            _ = try cookies.setSync(url: url, cookie: cookie("dated-\(httpOnly)", expires: expires, httpOnly: httpOnly))
            let stored = try cookies.getSync(url: url).first { $0.name == "dated-\(httpOnly)" }
            XCTAssertEqual(stored?.expires, expires, "httpOnly: \(httpOnly)")
        }
    }

    func testOnlyListsKeepTheDomainPrefix() throws {
        _ = try cookies.setSync(url: url, cookie: cookie("scoped", domain: ".nitro-rule.example"))
        XCTAssertEqual(try cookies.getListSync(url: url).first?.domain, ".nitro-rule.example")
        XCTAssertEqual(try cookies.getSync(url: url).first?.domain, "nitro-rule.example")
    }

    func testClearByNameLeavesOtherCookies() throws {
        _ = try cookies.setManySync(url: url, cookies: [cookie("gone"), cookie("kept")])
        XCTAssertTrue(try cookies.clearByNameSync(url: url, name: "gone"))
        XCTAssertFalse(try cookies.clearByNameSync(url: url, name: "gone"))
        XCTAssertEqual(try cookies.getSync(url: url).map(\.name), ["kept"])
    }

    func testRemoveSessionCookiesRemovesNothing() async throws {
        _ = try cookies.setSync(url: url, cookie: cookie("session"))
        let removed = try await cookies.removeSessionCookies().await()
        XCTAssertFalse(removed)
        XCTAssertEqual(try cookies.getSync(url: url).map(\.name), ["session"])
    }
}
