import XCTest
@testable import NitroCookies
import NitroModules

final class CookieClearByNameTests: XCTestCase {
    private let cookies = try! HybridNitroCookies()
    private let url = "https://api.nitro-clear.example/account"
    private let parentURL = "https://nitro-clear.example/"

    private typealias Clear = (String, String) async throws -> Bool
    private var clears: [(String, Bool, Clear)] {
        var clears: [(String, Bool, Clear)] = [
            ("clearByNameSync", false, { try self.cookies.clearByNameSync(url: $0, name: $1) }),
            ("clearByName", false, { try await self.cookies.clearByName(url: $0, name: $1, useWebKit: false).await() })
        ]
        #if canImport(WebKit)
        clears.append(("clearByName WebKit", true, { try await self.cookies.clearByName(url: $0, name: $1, useWebKit: true).await() }))
        #endif
        return clears
    }

    private func write(_ name: String, _ value: String, domain: String, path: String = "/", useWebKit: Bool) async throws {
        let cookie = Cookie(name: name, value: value, path: path, domain: domain,
                            version: nil, expires: nil, secure: nil, httpOnly: nil)
        let host = domain.hasPrefix(".") ? String(domain.dropFirst()) : domain
        _ = try await cookies.set(url: "https://\(host)/", cookie: cookie, useWebKit: useWebKit).await()
    }

    private func values(_ url: String, _ useWebKit: Bool) async throws -> Set<String> {
        Set(try await cookies.getList(url: url, useWebKit: useWebKit).await().map { "\($0.name)=\($0.value)" })
    }

    private func clearFixtures() async throws {
        for (_, useWebKit, _) in clears {
            for target in [url, parentURL, "https://other.nitro-clear.example/"] {
                for cookie in try await cookies.getList(url: target, useWebKit: useWebKit).await() {
                    let identifier = CookieIdentifier(name: cookie.name, path: cookie.path!, domain: cookie.domain)
                    try await cookies.clearCookie(url: target, identifier: identifier, useWebKit: useWebKit).await()
                }
            }
        }
    }

    override func setUp() async throws { try await clearFixtures() }
    override func tearDown() async throws { try await clearFixtures() }

    func testRemovesEveryMatchAndNothingElse() async throws {
        for (method, useWebKit, clear) in clears {
            try await write("session", "root", domain: "api.nitro-clear.example", useWebKit: useWebKit)
            try await write("session", "account", domain: "api.nitro-clear.example", path: "/account", useWebKit: useWebKit)
            try await write("session", "parent", domain: ".nitro-clear.example", useWebKit: useWebKit)
            try await write("session2", "keep", domain: "api.nitro-clear.example", useWebKit: useWebKit)
            try await write("session", "other", domain: "other.nitro-clear.example", useWebKit: useWebKit)

            let removed = try await clear(url, "session")
            XCTAssertTrue(removed, method)
            let remaining = try await values(url, useWebKit)
            XCTAssertEqual(remaining, ["session2=keep"], method)
            let header = try await cookies.getCookieHeader(url: url, useWebKit: useWebKit).await()
            XCTAssertEqual(header, "session2=keep", method)
            let other = try await values("https://other.nitro-clear.example/", useWebKit)
            XCTAssertEqual(other, ["session=other"], method)

            let removedAgain = try await clear(url, "session")
            XCTAssertFalse(removedAgain, method)
            try await clearFixtures()
        }
    }

    func testIgnoresTheCaseOfTheHost() async throws {
        for (method, useWebKit, clear) in clears {
            try await write("session", "1", domain: "api.nitro-clear.example", useWebKit: useWebKit)
            let removed = try await clear("https://API.Nitro-Clear.example/account", "session")
            XCTAssertTrue(removed, method)
            let remaining = try await values(url, useWebKit)
            XCTAssertEqual(remaining, [], method)
        }
    }
}
