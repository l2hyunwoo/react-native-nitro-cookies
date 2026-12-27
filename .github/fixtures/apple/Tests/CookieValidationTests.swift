import XCTest
@testable import NitroCookies
import NitroModules

/// Writes where the field rules and the domain rules both apply.
@MainActor
final class CookieValidationTests: XCTestCase {
    private let cookies = try! HybridNitroCookies()
    private let url = "https://api.nitro-a.co.uk/"
    #if canImport(WebKit)
    private let stores = [false, true]
    #else
    private let stores = [false]
    #endif

    override func setUp() async throws {
        try await super.setUp()
        try await clearStores()
    }

    override func tearDown() async throws {
        try await clearStores()
        try await super.tearDown()
    }

    func testInvalidFieldWithEachDomain() async throws {
        let cases: [(domain: String?, error: String)] = [
            (nil, "PARSE_ERROR"),
            ("NITRO-A.co.uk", "PARSE_ERROR"),
            (".nitro-a.co.uk", "PARSE_ERROR"),
            (".API.Nitro-A.co.uk", "PARSE_ERROR"),
            ("nitro-b.co.uk", "DOMAIN_MISMATCH"),
            (".NITRO-B.co.uk", "DOMAIN_MISMATCH"),
            ("co.uk", "DOMAIN_MISMATCH"),
            (".CO.UK", "DOMAIN_MISMATCH"),
            ("nitro-a.co.uk; Path=/x", "DOMAIN_MISMATCH")
        ]
        for (domain, error) in cases {
            for invalid in [
                cookie("id; Domain=co.uk", domain: domain),
                cookie("id", value: "1; Domain=co.uk", domain: domain),
                cookie("id", value: "1, b=2", domain: domain),
                cookie("id", path: "/; Domain=co.uk", domain: domain)
            ] {
                try await assertRejected([invalid], error: error)
            }
        }
    }

    func testSetManyStoresNothingWhenOneCookieIsInvalid() async throws {
        let valid = cookie("valid", domain: ".NITRO-A.co.uk")
        let field = cookie("field", value: "1; Domain=co.uk", domain: "Nitro-A.co.uk")
        let domain = cookie("domain", domain: ".co.uk")
        try await assertRejected([field, valid, valid], error: "PARSE_ERROR")
        try await assertRejected([valid, field, valid], error: "PARSE_ERROR")
        try await assertRejected([valid, valid, field], error: "PARSE_ERROR")
        try await assertRejected([domain, valid, valid], error: "DOMAIN_MISMATCH")
        try await assertRejected([valid, domain, valid], error: "DOMAIN_MISMATCH")
        try await assertRejected([valid, valid, domain], error: "DOMAIN_MISMATCH")
        // Every domain is checked before the fields.
        try await assertRejected([valid, field, domain], error: "DOMAIN_MISMATCH")
        try await assertRejected([valid, domain, field], error: "DOMAIN_MISMATCH")
    }

    func testHttpOnlyCookiesAcceptDomainsOfTheURLHost() async throws {
        let cases: [(url: String, domain: String?, stored: String)] = [
            ("https://api.nitro-a.com/", "nitro-a.com", "nitro-a.com"),
            ("https://api.nitro-a.com/", ".nitro-a.com", "nitro-a.com"),
            ("https://api.nitro-a.com/", "NITRO-A.com", "nitro-a.com"),
            ("https://api.nitro-a.com/", ".Nitro-A.COM", "nitro-a.com"),
            ("https://API.Nitro-A.com/", ".nitro-a.com", "nitro-a.com"),
            ("https://API.Nitro-A.com/", nil, "api.nitro-a.com"),
            ("https://nitro-a.co.uk/", ".NITRO-A.co.uk", "nitro-a.co.uk"),
            ("http://LOCALHOST:3000/", "localhost", "localhost"),
            ("http://127.0.0.1/", "127.0.0.1", "127.0.0.1"),
            ("http://intranet/", "INTRANET", "intranet"),
            ("https://co.uk/", "CO.UK", "co.uk")
        ]
        for (url, domain, expected) in cases {
            for write in writes() {
                let step = "\(write.name) \(url) \(domain ?? "nil")"
                try await clearStores()
                do {
                    try await write.run(url, [cookie("id", domain: domain)])
                } catch {
                    XCTFail("\(step): \(error)")
                    continue
                }
                let stored = try await cookies.getAllList(useWebKit: write.useWebKit).await()
                XCTAssertEqual(stored.map { bare($0.domain ?? "") }, [expected], step)
                XCTAssertEqual(stored.map { $0.httpOnly == true }, [true], step)
                let read = try await cookies.get(url: url, useWebKit: write.useWebKit).await()
                XCTAssertEqual(read.map(\.value), ["1"], step)
            }
        }
    }

    /// Expects every write to fail with `error` and to leave only the cookie that was already stored.
    private func assertRejected(_ list: [Cookie], error expected: String, line: UInt = #line) async throws {
        for write in writes() where list.count == 1 || write.acceptsMany {
            let step = "\(write.name) \(list.map { "\($0.name)=\($0.value) \($0.domain ?? "nil") \($0.path ?? "")" })"
            try await clearStores()
            _ = try await cookies.set(url: url, cookie: cookie("kept", domain: nil), useWebKit: write.useWebKit).await()
            do {
                try await write.run(url, list)
                XCTFail("Expected \(expected): \(step)", line: line)
            } catch {
                XCTAssertTrue("\(error)".contains(expected), "\(step): \(error)", line: line)
            }
            let stored = try await cookies.getAllList(useWebKit: write.useWebKit).await()
            XCTAssertEqual(stored.map(\.name), ["kept"], step, line: line)
        }
    }

    private struct Write {
        let name: String
        let useWebKit: Bool
        let acceptsMany: Bool
        let run: (String, [Cookie]) async throws -> Void
    }

    private func writes() -> [Write] {
        let cookies = self.cookies
        var result = [
            Write(name: "setSync", useWebKit: false, acceptsMany: false) { _ = try cookies.setSync(url: $0, cookie: $1[0]) },
            Write(name: "setManySync", useWebKit: false, acceptsMany: true) { _ = try cookies.setManySync(url: $0, cookies: $1) }
        ]
        for useWebKit in stores {
            result.append(Write(name: "set(\(useWebKit))", useWebKit: useWebKit, acceptsMany: false) {
                _ = try await cookies.set(url: $0, cookie: $1[0], useWebKit: useWebKit).await()
            })
            result.append(Write(name: "setMany(\(useWebKit))", useWebKit: useWebKit, acceptsMany: true) {
                _ = try await cookies.setMany(url: $0, cookies: $1, useWebKit: useWebKit).await()
            })
        }
        return result
    }

    private func cookie(_ name: String, value: String = "1", path: String = "/", domain: String?) -> Cookie {
        Cookie(name: name, value: value, path: path, domain: domain, version: nil, expires: nil, secure: false, httpOnly: true)
    }

    private func bare(_ domain: String) -> String {
        domain.hasPrefix(".") ? String(domain.dropFirst()) : domain
    }

    private func clearStores() async throws {
        for useWebKit in stores { _ = try await cookies.clearAll(useWebKit: useWebKit).await() }
    }
}
