import XCTest
@testable import NitroCookies
import NitroModules

/// The stored domain and the request hosts of a cookie that is written without a domain.
@MainActor
final class CookieStoredDomainTests: XCTestCase {
    private let cookies = try! HybridNitroCookies()
    private let url = "https://app.nitro-a.com/"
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

    func testMissingDomainStoresTheURLHost() async throws {
        let hosts = [(url, "app.nitro-a.com"), ("https://App.Nitro-A.com/", "app.nitro-a.com"), ("http://localhost:3000/", "localhost"),
                     ("http://127.0.0.1/", "127.0.0.1"), ("http://[::1]/", "::1")]
        for httpOnly in [false, true] {
            for (url, expected) in hosts {
                for write in writes() {
                    let step = "\(write.name) \(url) httpOnly: \(httpOnly)"
                    try await clearStores()
                    try await write.run(url, cookie("1", httpOnly: httpOnly))
                    let stored = try await storedCookies(useWebKit: write.useWebKit)
                    XCTAssertEqual(stored, ["1@" + expected], step)
                    let flags = try await cookies.getAllList(useWebKit: write.useWebKit).await().map { $0.httpOnly == true }
                    XCTAssertEqual(flags, [httpOnly], step)
                }
            }
        }
    }

    func testMissingDomainIsSentToTheURLHostOnly() async throws {
        for httpOnly in [false, true] {
            for write in writes() {
                let step = "\(write.name) httpOnly: \(httpOnly)"
                try await clearStores()
                try await write.run(url, cookie("1", httpOnly: httpOnly))
                let same = try await cookies.getCookieHeader(url: url, useWebKit: write.useWebKit).await()
                XCTAssertEqual(same, "session=1", step)
                let below = try await cookies.getCookieHeader(url: "https://x.app.nitro-a.com/", useWebKit: write.useWebKit).await()
                XCTAssertEqual(below, "", step)
            }
        }
    }

    func testDomainArgumentKeepsSubdomains() async throws {
        for domain in ["app.nitro-a.com", ".app.nitro-a.com", "nitro-a.com", ".nitro-a.com"] {
            for write in writes() {
                try await clearStores()
                try await write.run(url, cookie("1", domain: domain, httpOnly: true))
                let stored = try await storedCookies(useWebKit: write.useWebKit)
                XCTAssertEqual(stored, ["1@." + (domain.hasPrefix(".") ? String(domain.dropFirst()) : domain)], "\(write.name) \(domain)")
            }
        }
    }

    func testMissingDomainCanBeDeletedWithoutADomain() async throws {
        let identifier = CookieIdentifier(name: "session", path: "/", domain: nil)
        for useWebKit in stores {
            _ = try await cookies.set(url: url, cookie: cookie("1", httpOnly: true), useWebKit: useWebKit).await()
            try await cookies.clearCookie(url: url, identifier: identifier, useWebKit: useWebKit).await()
            let left = try await storedCookies(useWebKit: useWebKit)
            XCTAssertEqual(left, [], "useWebKit: \(useWebKit)")
        }
        _ = try cookies.setSync(url: url, cookie: cookie("1", httpOnly: true))
        try cookies.clearCookieSync(url: url, identifier: identifier)
        XCTAssertEqual(try cookies.getListSync(url: url).count, 0)
    }

    /// Versions before this rule stored the same call under the dotted host.
    func testMissingDomainReplacesTheDottedHostCookie() async throws {
        for write in writes() {
            try await clearStores()
            for (domain, value) in [(".app.nitro-a.com", "old"), (".nitro-a.com", "parent")] {
                try await write.run(url, cookie(value, domain: domain, httpOnly: true))
            }
            _ = try await cookies.set(url: url, cookie: cookie("path", path: "/p", domain: ".app.nitro-a.com", httpOnly: true),
                                      useWebKit: write.useWebKit).await()
            try await write.run(url, cookie("new", httpOnly: true))
            let stored = try await storedCookies(useWebKit: write.useWebKit)
            XCTAssertEqual(stored, ["new@app.nitro-a.com", "parent@.nitro-a.com", "path@.app.nitro-a.com"], write.name)
        }
    }

    func testDottedHostCookieIsReplacedForEachHostForm() async throws {
        for (url, host) in [("https://App.Nitro-A.com/", "app.nitro-a.com"), ("http://localhost:3000/", "localhost"), ("http://127.0.0.1/", "127.0.0.1")] {
            for write in writes() {
                try await clearStores()
                try await write.run(url, cookie("old", domain: host, httpOnly: true))
                try await write.run(url, cookie("new", httpOnly: true))
                let stored = try await storedCookies(useWebKit: write.useWebKit)
                XCTAssertEqual(stored, ["new@" + host], "\(write.name) \(url)")
            }
        }
    }

    func testOtherWritesKeepTheDottedHostCookie() async throws {
        let others = [cookie("new", httpOnly: false), cookie("new", domain: "app.nitro-a.com", httpOnly: false),
                      cookie("new", name: "other", httpOnly: true)]
        for write in writes() {
            for other in others {
                try await clearStores()
                try await write.run(url, cookie("old", domain: ".app.nitro-a.com", httpOnly: true))
                try await write.run(url, other)
                let stored = try await storedCookies(useWebKit: write.useWebKit)
                XCTAssertEqual(stored, ["new@app.nitro-a.com", "old@.app.nitro-a.com"], "\(write.name) \(other)")
            }
        }
    }

    func testSetManyAppliesTheDomainOfEachCookie() async throws {
        let list = [cookie("1", name: "a", httpOnly: true), cookie("2", name: "b", domain: ".app.nitro-a.com", httpOnly: true),
                    cookie("3", name: "c", httpOnly: false)]
        let old = ["a", "b", "c"].map { cookie("old", name: $0, domain: ".app.nitro-a.com", httpOnly: true) }
        let expected = ["1@app.nitro-a.com", "2@.app.nitro-a.com", "3@app.nitro-a.com", "old@.app.nitro-a.com"]
        for useWebKit in stores {
            try await clearStores()
            _ = try await cookies.setMany(url: url, cookies: old, useWebKit: useWebKit).await()
            _ = try await cookies.setMany(url: url, cookies: list, useWebKit: useWebKit).await()
            let stored = try await storedCookies(useWebKit: useWebKit)
            XCTAssertEqual(stored, expected, "useWebKit: \(useWebKit)")
        }
        try await clearStores()
        _ = try cookies.setManySync(url: url, cookies: old)
        _ = try cookies.setManySync(url: url, cookies: list)
        let stored = try await storedCookies(useWebKit: false)
        XCTAssertEqual(stored, expected)
    }

    func testSetManyKeepsBothDomainsInEitherOrder() async throws {
        for httpOnly in [true, false] {
            let dotted = cookie("dotted", domain: ".app.nitro-a.com", httpOnly: httpOnly)
            for list in [[dotted, cookie("host", httpOnly: true)], [cookie("host", httpOnly: true), dotted]] {
                let step = "\(list.map(\.value)) httpOnly: \(httpOnly)"
                for useWebKit in stores {
                    try await clearStores()
                    _ = try await cookies.setMany(url: url, cookies: list, useWebKit: useWebKit).await()
                    let stored = try await storedCookies(useWebKit: useWebKit)
                    XCTAssertEqual(stored, ["dotted@.app.nitro-a.com", "host@app.nitro-a.com"], "\(step) useWebKit: \(useWebKit)")
                }
                try await clearStores()
                _ = try cookies.setManySync(url: url, cookies: list)
                let stored = try await storedCookies(useWebKit: false)
                XCTAssertEqual(stored, ["dotted@.app.nitro-a.com", "host@app.nitro-a.com"], step)
            }
        }
    }

    func testPastExpiryAlsoDeletesTheDottedHostCookie() async throws {
        for write in writes() {
            try await clearStores()
            try await write.run(url, cookie("old", domain: ".app.nitro-a.com", httpOnly: true))
            try await write.run(url, cookie("gone", expires: "2020-01-01T00:00:00.000Z", httpOnly: true))
            let stored = try await storedCookies(useWebKit: write.useWebKit)
            XCTAssertEqual(stored, [], write.name)
        }
    }

    private struct Write {
        let name: String
        let useWebKit: Bool
        let run: (String, Cookie) async throws -> Void
    }

    private func writes() -> [Write] {
        let cookies = self.cookies
        var result = [
            Write(name: "setSync", useWebKit: false) { _ = try cookies.setSync(url: $0, cookie: $1) },
            Write(name: "setManySync", useWebKit: false) { _ = try cookies.setManySync(url: $0, cookies: [$1]) }
        ]
        for useWebKit in stores {
            result.append(Write(name: "set(\(useWebKit))", useWebKit: useWebKit) {
                _ = try await cookies.set(url: $0, cookie: $1, useWebKit: useWebKit).await()
            })
            result.append(Write(name: "setMany(\(useWebKit))", useWebKit: useWebKit) {
                _ = try await cookies.setMany(url: $0, cookies: [$1], useWebKit: useWebKit).await()
            })
        }
        return result
    }

    private func cookie(_ value: String, name: String = "session", path: String = "/", domain: String? = nil, expires: String? = nil,
                        httpOnly: Bool) -> Cookie {
        Cookie(name: name, value: value, path: path, domain: domain, version: nil, expires: expires, secure: false, httpOnly: httpOnly)
    }

    private func storedCookies(useWebKit: Bool) async throws -> [String] {
        try await cookies.getAllList(useWebKit: useWebKit).await().map { "\($0.value)@\($0.domain ?? "")" }.sorted()
    }

    private func clearStores() async throws {
        for useWebKit in stores { _ = try await cookies.clearAll(useWebKit: useWebKit).await() }
    }
}
