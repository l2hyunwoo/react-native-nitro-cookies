import XCTest
@testable import NitroCookies
import NitroModules

final class CookieResponseLineTests: XCTestCase {
    private let cookies = try! HybridNitroCookies()
    private let url = "https://api.nitro-lines.example/"

    private func clear() throws {
        for cookie in try cookies.getListSync(url: url) {
            try cookies.clearCookieSync(
                url: url, identifier: CookieIdentifier(name: cookie.name, path: cookie.path!, domain: cookie.domain))
        }
    }

    private func check(_ value: String, _ expected: Bool, _ stored: Set<String>, line: UInt = #line) async throws {
        for sync in [true, false] {
            try clear()
            let result = sync
                ? try cookies.setFromResponseSync(url: url, value: value)
                : try await cookies.setFromResponse(url: url, value: value).await()
            XCTAssertEqual(result, expected, "sync \(sync) \(value.debugDescription)", line: line)
            let names = Set(try cookies.getListSync(url: url).map { "\($0.name)=\($0.value)" })
            XCTAssertEqual(names, stored, "sync \(sync) \(value.debugDescription)", line: line)
        }
        try clear()
    }

    func testEveryLineIsOneCookie() async throws {
        try await check("a=1; Path=/\nb=2; Path=/", true, ["a=1", "b=2"])
        try await check("a=1\r\n\r\n  b=2  \r\n", true, ["a=1", "b=2"])
        try await check(
            "a=1; Expires=Thu, 01 Jan 2099 00:00:00 GMT\nb=2; Expires=Fri, 02 Jan 2099 00:00:00 GMT",
            true, ["a=1", "b=2"])
        try await check("", true, [])
    }

    func testOnlyOneCarriageReturnBeforeLineFeedIsPartOfTheSeparator() async throws {
        try await check("a=1\r\nb=2\nc=3\r\n", true, ["a=1", "b=2", "c=3"])
        try await check("a=1\n\r", false, ["a=1"])
        try await check("a=1\n\r\r\nb=2", false, ["a=1", "b=2"])
        try await check("a=1\nSecure\r", false, [])
        try await check("a=1\nPath=/\r", false, [])
        try await check("a=1\r", false, [])
        try await check("a=1\r\r", false, [])
        try await check("a=1\r\nb=2\r", false, ["a=1"])
        try await check("a=1\nb=2\r\r\nc=3", false, ["a=1", "c=3"])
        try await check("a=1\nb=2\rc=3\nd=4", false, ["a=1", "d=4"])
        try await check("a=1\nb=2; Path=/; Secure\r", false, ["a=1"])
    }

    func testEveryLineKeepsItsAttributes() throws {
        try clear()
        XCTAssertTrue(try cookies.setFromResponseSync(url: url, value: "a=1; Path=/x; Secure\r\nb=2; Domain=nitro-lines.example"))
        let stored = try cookies.getListSync(url: url).sorted { $0.name < $1.name }
        XCTAssertEqual(stored.map(\.path), ["/x", "/"])
        XCTAssertEqual(stored.map(\.domain), ["api.nitro-lines.example", ".nitro-lines.example"])
        XCTAssertEqual(stored.map { $0.secure == true }, [true, false])
        try clear()
    }

    func testCommaJoinedCookiesAreStillAccepted() async throws {
        try await check("a=1; Path=/, b=2; Path=/", true, ["a=1", "b=2"])
    }

    func testALineWithoutANameStopsTheWholeValue() async throws {
        for value in ["a=1\ngarbage\nb=2", "a=1\n; Path=/; Secure", "garbage; Path=/a=b", "=value", " =value"] {
            try await check(value, false, [])
        }
    }

    func testACookieSplitOverSeveralLinesIsNotStored() async throws {
        for value in ["a=1;\n Max-Age=3600; Secure", "a=1\r\npath = /; Secure", "a=1\n\u{C}"] {
            try await check(value, false, [])
        }
        try await check("path=1; Path=/", true, ["path=1"])
    }

    func testALineWithAControlCharacterIsSkippedAndReported() async throws {
        try await check("a=1\nb=2\u{1}; Path=/\nc=3", false, ["a=1", "c=3"])
    }

    func testACookieForAnotherHostIsReported() async throws {
        try await check("a=1\nb=2; Domain=elsewhere.example", false, ["a=1"])
    }
}
