import XCTest
import NitroCookies
import NitroModules

final class CookieExpiresTests: XCTestCase {
    private let cookies = HybridNitroCookies()
    private let url = "https://api.nitro-expires.example/"

    private typealias Write = (Cookie) async throws -> Void
    private var writes: [(String, Write)] {
        var writes: [(String, Write)] = [
            ("setSync", { _ = try self.cookies.setSync(url: self.url, cookie: $0) }),
            ("set", { _ = try await self.cookies.set(url: self.url, cookie: $0, useWebKit: false).await() }),
            ("setManySync", { _ = try self.cookies.setManySync(url: self.url, cookies: [$0]) }),
            ("setMany", { _ = try await self.cookies.setMany(url: self.url, cookies: [$0], useWebKit: false).await() })
        ]
        #if canImport(WebKit)
        writes.append(("set WebKit", { _ = try await self.cookies.set(url: self.url, cookie: $0, useWebKit: true).await() }))
        writes.append(("setMany WebKit", { _ = try await self.cookies.setMany(url: self.url, cookies: [$0], useWebKit: true).await() }))
        #endif
        return writes
    }

    private func cookie(_ expires: String?, httpOnly: Bool = false, name: String = "name") -> Cookie {
        Cookie(name: name, value: "1", path: "/", domain: ".nitro-expires.example",
               version: nil, expires: expires, secure: nil, httpOnly: httpOnly)
    }

    private func stored(_ method: String) async throws -> [Cookie] {
        try await cookies.getList(url: url, useWebKit: method.hasSuffix("WebKit")).await()
    }

    private func clear() async throws {
        for method in writes.map({ $0.0 }) {
            for cookie in try await stored(method) {
                let identifier = CookieIdentifier(name: cookie.name, path: cookie.path!, domain: cookie.domain)
                try await cookies.clearCookie(url: url, identifier: identifier, useWebKit: method.hasSuffix("WebKit")).await()
            }
        }
    }

    override func setUp() async throws { try await clear() }
    override func tearDown() async throws { try await clear() }

    // Apple shortens a lifetime of more than 400 days, so use a date 30 days from now.
    private let wholeSecond = Date(timeIntervalSince1970: Date().timeIntervalSince1970.rounded(.down) + 30 * 86_400)

    private func dateTime(hoursFromUTC hours: Int = 0) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: hours * 3_600)
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        return formatter.string(from: wholeSecond)
    }

    func testTimestampsMakePersistentCookies() async throws {
        let accepted = [
            dateTime() + ".000Z",
            dateTime() + "Z",
            dateTime(hoursFromUTC: 9) + "+09:00",
            dateTime(hoursFromUTC: 9) + "+0900",
            dateTime(hoursFromUTC: -5) + ".000-05:00",
            dateTime(hoursFromUTC: 14) + "+14:00",
            dateTime(hoursFromUTC: -12) + "-12:00"
        ]
        for (method, write) in writes {
            for expires in accepted {
                for httpOnly in [false, true] {
                    let name = UUID().uuidString
                    try await write(cookie(expires, httpOnly: httpOnly, name: name))
                    let result = try await stored(method).filter { $0.name == name }
                    XCTAssertEqual(result.map { $0.expires }, [dateTime() + ".000Z"], "\(method) \(expires) \(httpOnly)")
                }
            }
        }
    }

    func testFractionsLongerThanMillisecondsAreAccepted() async throws {
        for (method, write) in writes {
            try await write(cookie(dateTime() + ".123456Z"))
            let result = try await stored(method)
            // Cookie stores can drop the fraction, so compare whole seconds.
            XCTAssertEqual(result.first?.expires?.prefix(19), Substring(dateTime()), method)
        }
    }

    func testAPastTimestampRemovesTheCookie() async throws {
        for (method, write) in writes {
            for expires in ["1600-01-01T00:00:00.000Z", "2001-01-01T00:00:00Z", "2001-01-01T00:00:00.000Z"] {
                try await write(cookie(nil))
                try await write(cookie(expires))
                let result = try await stored(method)
                XCTAssertTrue(result.isEmpty, "\(method) \(expires)")
            }
        }
    }

    func testAnEmptyStringMakesASessionCookie() async throws {
        for (method, write) in writes {
            try await write(cookie(""))
            let result = try await stored(method)
            XCTAssertEqual(result.count, 1, method)
            XCTAssertNil(result.first?.expires, method)
        }
    }

    func testOtherTextFailsWithoutWriting() async throws {
        let rejected = [
            "not a date",
            "2099-01-01",
            "2099-01-01T00:00:00",
            "2099-13-01T00:00:00Z",
            "2099-02-30T00:00:00Z",
            "2099-01-01T25:00:00Z",
            "2099-01-01T00:00:00Z trailing",
            "2099-01-01T00:00:00Z\n",
            "2099-01-01T00:00:00+19:00",
            "2099-01-01T00:00:00-13:00",
            "Thu, 01 Jan 2099 00:00:00 GMT"
        ]
        for (method, write) in writes {
            for expires in rejected {
                do {
                    try await write(cookie(expires))
                    XCTFail("Expected PARSE_ERROR: \(method) \(expires)")
                } catch {
                    XCTAssertEqual((error as NSError).domain, "PARSE_ERROR", "\(method) \(expires)")
                }
                let result = try await stored(method)
                XCTAssertTrue(result.isEmpty, "\(method) \(expires)")
            }
        }
    }

    func testOneInvalidTimestampStopsTheWholeBatch() async throws {
        let batch = [cookie(nil, name: "first"), cookie("not a date", name: "second")]
        XCTAssertThrowsError(try cookies.setManySync(url: url, cookies: batch))
        do {
            _ = try await cookies.setMany(url: url, cookies: batch, useWebKit: false).await()
            XCTFail("Expected PARSE_ERROR")
        } catch {
            XCTAssertEqual((error as NSError).domain, "PARSE_ERROR")
        }
        XCTAssertTrue(try cookies.getListSync(url: url).isEmpty)
    }
}
