import XCTest
@testable import NitroCookies
import NitroModules
#if canImport(WebKit)
import WebKit
#endif

@MainActor
final class CookieDomainTests: XCTestCase {
    private let cookies = try! HybridNitroCookies()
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

    /// (URL, domain argument, stored domain)
    private let accepted: [(String, String?, String)] = [
        ("https://nitro-a.com/", nil, "nitro-a.com"),
        ("https://nitro-a.com/", "nitro-a.com", "nitro-a.com"),
        ("https://nitro-a.com/", ".nitro-a.com", ".nitro-a.com"),
        ("https://api.nitro-a.com/", "nitro-a.com", "nitro-a.com"),
        ("https://api.nitro-a.com/", ".nitro-a.com", ".nitro-a.com"),
        ("https://nitro-a.co.uk/", "nitro-a.co.uk", "nitro-a.co.uk"),
        ("http://localhost:3000/", nil, "localhost"),
        ("http://localhost:3000/", "localhost", "localhost"),
        ("http://127.0.0.1/", nil, "127.0.0.1"),
        ("http://127.0.0.1/", "127.0.0.1", "127.0.0.1"),
        ("http://[::1]/", nil, "::1"),
        ("http://[::1]/", "::1", "::1"),
        ("http://intranet/", "intranet", "intranet"),
        ("http://app.intranet/", ".intranet", ".intranet"),
        ("https://co.uk/", "co.uk", "co.uk"),
        ("https://api.nitro-a.com/", "Nitro-A.com", "nitro-a.com"),
        ("https://api.nitro-a.com/", ".NITRO-A.com", ".nitro-a.com"),
        ("https://API.Nitro-A.com/", "nitro-a.com", "nitro-a.com"),
        ("https://API.Nitro-A.com/", nil, "api.nitro-a.com"),
        ("http://LOCALHOST/", "localhost", "localhost")
    ]

    private let rejected: [(String, String)] = [
        ("https://nitro-a.com/", "com"),
        ("https://nitro-a.com/", ".com"),
        ("https://nitro-a.com/", "COM"),
        ("https://nitro-a.co.uk/", "co.uk"),
        ("https://nitro-a.co.uk/", ".co.uk"),
        ("https://nitro-a.com/", "nitro-b.com"),
        ("https://nitro-a.com/", "api.nitro-a.com"),
        ("https://notnitro-a.com/", "nitro-a.com"),
        ("http://127.0.0.1/", "127.0.0.2"),
        ("http://127.0.0.1/", "0.0.1"),
        ("https://nitro-a.com/", "127.0.0.1"),
        ("https://nitro-a.com/", "::1"),
        ("http://[::1]/", "::2"),
        ("https://nitro-a.com/", "")
    ]

    func testWritesAcceptDomainsOfTheURLHost() async throws {
        for (url, domain, expected) in accepted {
            for write in writes() {
                let step = "\(write.name) \(url) \(domain ?? "nil")"
                try await clearStores()
                do {
                    try await write.run(url, [cookie("id", domain)])
                } catch {
                    XCTFail("\(step): \(error)")
                    continue
                }
                let stored = try await storedDomains(useWebKit: write.useWebKit)
                XCTAssertEqual(stored, ["id@" + expected], step)
                let read = try await cookies.get(url: url, useWebKit: write.useWebKit).await()
                XCTAssertEqual(read.map(\.value), ["1"], step)
            }
        }
    }

    func testMixedCaseStoresTheSameHttpOnlyCookieAsLowercase() async throws {
        for useWebKit in stores {
            var results: [[String]] = []
            for (url, domain) in [("https://api.nitro-a.com/", "nitro-a.com"), ("https://API.Nitro-A.com/", "NITRO-a.com"),
                                  ("https://api.nitro-a.com/", "Nitro-A.com")] {
                try await clearStores()
                _ = try await cookies.set(url: url, cookie: cookie("id", domain, httpOnly: true), useWebKit: useWebKit).await()
                results.append(try await storedDomains(useWebKit: useWebKit))
            }
            XCTAssertEqual(results, Array(repeating: ["id@.nitro-a.com"], count: 3), "useWebKit: \(useWebKit)")
        }
    }

    func testWritesRejectOtherDomainsBeforeStoringAnything() async throws {
        for (url, domain) in rejected {
            for httpOnly in [false, true] {
                for write in writes() {
                    let step = "\(write.name) \(url) \(domain) httpOnly: \(httpOnly)"
                    try await clearStores()
                    do {
                        try await write.run(url, write.acceptsMany
                            ? [cookie("ok", nil), cookie("id", domain, httpOnly: httpOnly)]
                            : [cookie("id", domain, httpOnly: httpOnly)])
                        XCTFail("Expected DOMAIN_MISMATCH: \(step)")
                    } catch {
                        XCTAssertTrue("\(error)".contains("DOMAIN_MISMATCH"), "\(step): \(error)")
                    }
                    let stored = try await storedDomains(useWebKit: write.useWebKit)
                    XCTAssertEqual(stored, [], step)
                }
            }
        }
    }

    func testReadsSkipStoredPublicSuffixCookies() async throws {
        let url = "https://nitro-b.co.uk/"
        for useWebKit in stores {
            try await storePublicSuffixCookies(useWebKit: useWebKit)
            _ = try await cookies.set(url: url, cookie: cookie("own", ".nitro-b.co.uk"), useWebKit: useWebKit).await()

            let header = try await cookies.getCookieHeader(url: url, useWebKit: useWebKit).await()
            XCTAssertEqual(header, "own=1", "useWebKit: \(useWebKit)")
            let read = try await cookies.get(url: url, useWebKit: useWebKit).await()
            XCTAssertEqual(read.map(\.name), ["own"], "useWebKit: \(useWebKit)")
            let list = try await cookies.getList(url: url, useWebKit: useWebKit).await()
            XCTAssertEqual(list.map(\.name), ["own"], "useWebKit: \(useWebKit)")
            let all = try await storedDomains(useWebKit: useWebKit)
            XCTAssertEqual(all, ["bare@co.uk", "dotted@.co.uk", "own@.nitro-b.co.uk"])
        }
        XCTAssertEqual(try cookies.getSync(url: url).map(\.name), ["own"])
        XCTAssertEqual(try cookies.getListSync(url: url).map(\.name), ["own"])
        XCTAssertEqual(try cookies.getCookieHeaderSync(url: url), "own=1")
    }

    func testReadsSkipCookiesStoredForOtherAddresses() async throws {
        let url = "http://127.0.0.1/"
        for useWebKit in stores {
            for (name, domain) in [("other", "127.0.0.2"), ("suffix", "0.0.1"), ("dotted", ".0.0.1"), ("own", "127.0.0.1")] {
                try await store(name, domain: domain, useWebKit: useWebKit)
            }
            let header = try await cookies.getCookieHeader(url: url, useWebKit: useWebKit).await()
            XCTAssertEqual(header, "own=1", "useWebKit: \(useWebKit)")
            let read = try await cookies.get(url: url, useWebKit: useWebKit).await()
            XCTAssertEqual(read.map(\.name), ["own"], "useWebKit: \(useWebKit)")
            let list = try await cookies.getList(url: url, useWebKit: useWebKit).await()
            XCTAssertEqual(list.map(\.name), ["own"], "useWebKit: \(useWebKit)")
        }
        XCTAssertEqual(try cookies.getSync(url: url).map(\.name), ["own"])
        XCTAssertEqual(try cookies.getListSync(url: url).map(\.name), ["own"])
        XCTAssertEqual(try cookies.getCookieHeaderSync(url: url), "own=1")
    }

    func testStoredPublicSuffixCookiesCanBeDeleted() async throws {
        let url = "https://nitro-b.co.uk/"
        for useWebKit in stores {
            try await storePublicSuffixCookies(useWebKit: useWebKit)
            try await cookies.clearCookie(url: url, identifier: CookieIdentifier(name: "dotted", path: "/", domain: ".co.uk"),
                                          useWebKit: useWebKit).await()
            let removed = try await cookies.clearByName(url: url, name: "bare", useWebKit: useWebKit).await()
            XCTAssertTrue(removed)
            let left = try await storedDomains(useWebKit: useWebKit)
            XCTAssertEqual(left, [], "useWebKit: \(useWebKit)")
        }
        try await storePublicSuffixCookies(useWebKit: false)
        try cookies.clearCookieSync(url: url, identifier: CookieIdentifier(name: "dotted", path: "/", domain: ".co.uk"))
        XCTAssertTrue(try cookies.clearByNameSync(url: url, name: "bare"))
        let left = try await storedDomains(useWebKit: false)
        XCTAssertEqual(left, [])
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

    private func cookie(_ name: String, _ domain: String?, httpOnly: Bool = false) -> Cookie {
        Cookie(name: name, value: "1", path: "/", domain: domain, version: nil, expires: nil, secure: false, httpOnly: httpOnly)
    }

    private func storedDomains(useWebKit: Bool) async throws -> [String] {
        try await cookies.getAllList(useWebKit: useWebKit).await().map { "\($0.name)@\($0.domain ?? "")" }.sorted()
    }

    private func clearStores() async throws {
        for useWebKit in stores { _ = try await cookies.clearAll(useWebKit: useWebKit).await() }
    }

    private func storePublicSuffixCookies(useWebKit: Bool) async throws {
        for (name, domain) in [("bare", "co.uk"), ("dotted", ".co.uk")] {
            try await store(name, domain: domain, useWebKit: useWebKit)
        }
    }

    /// Writes to the platform store directly.
    private func store(_ name: String, domain: String, useWebKit: Bool) async throws {
        let cookie = try XCTUnwrap(HTTPCookie(properties: [.name: name, .value: "1", .domain: domain, .path: "/"]))
        if useWebKit {
            #if canImport(WebKit)
            await withCheckedContinuation { continuation in
                WKWebsiteDataStore.default().httpCookieStore.setCookie(cookie) { continuation.resume() }
            }
            #endif
        } else {
            HTTPCookieStorage.shared.setCookie(cookie)
        }
    }
}
