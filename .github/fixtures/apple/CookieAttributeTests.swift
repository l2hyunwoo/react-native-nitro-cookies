import XCTest
import NitroCookies
import NitroModules

final class CookieAttributeTests: XCTestCase {
    private let cookies = HybridNitroCookies()
    private let url = "https://api.nitro-attribute.example/"
    #if canImport(WebKit)
    private let stores = [false, true]
    #else
    private let stores = [false]
    #endif

    override func setUp() async throws {
        for useWebKit in stores { _ = try await cookies.clearAll(useWebKit: useWebKit).await() }
    }

    private func cookie(name: String = "session", value: String = "secret", path: String? = "/",
                        domain: String? = nil, httpOnly: Bool = true) -> Cookie {
        Cookie(name: name, value: value, path: path, domain: domain,
               version: nil, expires: nil, secure: false, httpOnly: httpOnly)
    }

    private func assertRejected(_ invalid: Cookie, line: UInt = #line) async throws {
        let valid = cookie(name: "valid")
        XCTAssertThrowsError(try cookies.setSync(url: url, cookie: invalid), line: line) { assertParseError($0, line: line) }
        XCTAssertThrowsError(try cookies.setManySync(url: url, cookies: [valid, invalid]), line: line) {
            assertParseError($0, line: line)
        }
        for useWebKit in stores {
            do {
                _ = try await cookies.set(url: url, cookie: invalid, useWebKit: useWebKit).await()
                XCTFail("set accepted the cookie", line: line)
            } catch { assertParseError(error, line: line) }
            do {
                _ = try await cookies.setMany(url: url, cookies: [valid, invalid], useWebKit: useWebKit).await()
                XCTFail("setMany accepted the cookie", line: line)
            } catch { assertParseError(error, line: line) }
            let stored = try await cookies.getAllList(useWebKit: useWebKit).await()
            let summary = stored.map { "\($0.name)=\($0.value) domain=\($0.domain ?? "") path=\($0.path ?? "") secure=\($0.secure == true) httpOnly=\($0.httpOnly == true) expires=\($0.expires ?? "none")" }
            XCTAssertEqual(summary, [], "webKit: \(useWebKit)", line: line)
        }
    }

    private func assertParseError(_ error: Error, line: UInt) {
        XCTAssertEqual((error as NSError).domain, "PARSE_ERROR", line: line)
        XCTAssertEqual((error as NSError).code, 5, line: line)
    }

    func testPathWithDomainIsRejected() async throws {
        try await assertRejected(cookie(path: "/; Domain=elsewhere.example"))
    }

    func testPathWithSecureIsRejected() async throws {
        try await assertRejected(cookie(path: "/; Secure"))
    }

    func testPathWithExpiresIsRejected() async throws {
        try await assertRejected(cookie(path: "/; Expires=Thu, 01 Jan 2099 00:00:00 GMT"))
    }

    func testInvalidValueIsRejected() async throws {
        for attribute in ["Domain=elsewhere.example", "Secure", "Expires=Thu, 01 Jan 2099 00:00:00 GMT"] {
            try await assertRejected(cookie(value: "secret; \(attribute)"))
        }
    }

    func testInvalidNameIsRejected() async throws {
        try await assertRejected(cookie(name: "session=x; Secure; y"))
        try await assertRejected(cookie(name: "session; Domain=elsewhere.example"))
    }

    func testUnsupportedHttpOnlyFieldsAreRejected() async throws {
        try await assertRejected(cookie(value: "a, b=c"))
        try await assertRejected(cookie(path: "/, b=c"))
        try await assertRejected(cookie(value: "\"a", path: "/\"", domain: "nitro-attribute.example"))
    }

    func testFieldsCannotContainNull() async throws {
        for httpOnly in [false, true] {
            for text in ["a\0b", "a\0"] {
                try await assertRejected(cookie(name: text, httpOnly: httpOnly))
                try await assertRejected(cookie(value: text, httpOnly: httpOnly))
                try await assertRejected(cookie(path: "/" + text, httpOnly: httpOnly))
            }
        }
    }

    func testOtherControlCharactersKeepTheirFieldsOrAreRejected() async throws {
        let characters = ["\u{1}", "\n", "\r", "\u{1F}", "\u{7F}"]
        for useWebKit in stores {
            for httpOnly in [false, true] {
                for character in characters {
                    for text in ["a\(character)b", "a\(character)"] {
                        for invalid in [cookie(name: text, httpOnly: httpOnly), cookie(value: text, httpOnly: httpOnly)] {
                            let step = "webKit: \(useWebKit) httpOnly: \(httpOnly) \(Array(text.unicodeScalars))"
                            _ = try await cookies.clearAll(useWebKit: useWebKit).await()
                            _ = try? await cookies.set(url: url, cookie: invalid, useWebKit: useWebKit).await()
                            for stored in try await cookies.getAllList(useWebKit: useWebKit).await() {
                                XCTAssertEqual([stored.name, stored.value, stored.path], [invalid.name, invalid.value, "/"], step)
                                XCTAssertEqual(stored.httpOnly == true, httpOnly, step)
                            }
                        }
                    }
                }
            }
        }
    }

    func testResponseHeadersWithControlCharactersAreNotStored() async throws {
        let attributes = "; Path=/p; Domain=nitro-attribute.example; Secure"
        for character in ["\0", "\u{1}", "\n", "\r", "\r\n", "\u{1F}", "\u{7F}"] {
            for header in [
                "n=v\(character)\(attributes)", "n=v\(character)w\(attributes)", "n\(character)=v\(attributes)",
                "n=v; Path=/p\(character); Domain=nitro-attribute.example; Secure",
                "a=1, n=v\(character)\(attributes)", "n=v\(character)\(attributes), a=1"
            ] {
                XCTAssertFalse(try cookies.setFromResponseSync(url: url, value: header))
                let result = try await cookies.setFromResponse(url: url, value: header).await()
                XCTAssertFalse(result)
                XCTAssertEqual((HTTPCookieStorage.shared.cookies ?? []).map(\.description), [], header.debugDescription)
            }
        }
        for character in ["\0", "\u{1}", "\u{1F}", "\u{7F}"] {
            XCTAssertFalse(try cookies.setFromResponseSync(url: url, value: "n=v" + attributes + character))
            XCTAssertEqual((HTTPCookieStorage.shared.cookies ?? []).map(\.description), [], character.debugDescription)
        }
        for header in ["n=v\t" + attributes, "n=v" + attributes + "\n", "n=v" + attributes + "\r\n"] {
            _ = try await cookies.clearAll(useWebKit: false).await()
            XCTAssertTrue(try cookies.setFromResponseSync(url: url, value: header))
            let stored = try XCTUnwrap(HTTPCookieStorage.shared.cookies?.first)
            XCTAssertEqual([stored.name, stored.value, stored.path, stored.domain], ["n", "v", "/p", ".nitro-attribute.example"])
            XCTAssertTrue(stored.isSecure)
        }
    }

    func testTabsAreStoredExceptAtTheEndOfHttpOnlyFields() async throws {
        // Foundation trims the end of a name or value when it parses the header that carries HttpOnly.
        let cases: [(text: String, httpOnly: Bool, stored: String)] = [
            ("a\tb", false, "a\tb"), ("a\t", false, "a\t"), ("a\tb", true, "a\tb"), ("a\t", true, "a")
        ]
        for useWebKit in stores {
            for (text, httpOnly, expected) in cases {
                for (name, value) in [(text, "secret"), ("session", text)] {
                    let input = Cookie(name: name, value: value, path: "/p", domain: ".nitro-attribute.example",
                                       version: nil, expires: nil, secure: true, httpOnly: httpOnly)
                    _ = try await cookies.clearAll(useWebKit: useWebKit).await()
                    _ = try await cookies.set(url: url, cookie: input, useWebKit: useWebKit).await()
                    let stored = try await cookies.getAllList(useWebKit: useWebKit).await()
                    let step = "webKit: \(useWebKit) httpOnly: \(httpOnly) \(name.debugDescription)=\(value.debugDescription)"
                    XCTAssertEqual(stored.map(\.name), [name == text ? expected : name], step)
                    XCTAssertEqual(stored.map(\.value), [value == text ? expected : value], step)
                    XCTAssertEqual(stored.map(\.path), ["/p"], step)
                    XCTAssertEqual(stored.map(\.domain), [".nitro-attribute.example"], step)
                    XCTAssertEqual(stored.map { $0.secure == true }, [true], step)
                    XCTAssertEqual(stored.map { $0.httpOnly == true }, [httpOnly], step)
                }
            }
        }
    }

    func testValidHttpOnlyCookiesKeepTheirFields() throws {
        for value in ["", "a,b", "a=b==", "\"a b\"", #"{"a":1,"b":"x=y"}"#, "a%3Bb"] {
            XCTAssertTrue(try cookies.setSync(url: url, cookie: cookie(value: value)))
            let stored = try XCTUnwrap(cookies.getListSync(url: url).first)
            XCTAssertEqual(stored.value, value)
            XCTAssertEqual(stored.httpOnly, true)
        }
        for path in ["/", "/a=b", "/a,b", "/a%3Bb"] {
            XCTAssertTrue(try cookies.setSync(url: url, cookie: cookie(name: "path", path: path)))
            XCTAssertTrue(try cookies.getListSync(url: url).contains { $0.name == "path" && $0.path == path })
        }
    }

    func testValidHttpOnlyCookiesKeepTheirHost() throws {
        for url in ["http://localhost:8080/", "http://127.0.0.1/", "http://[::1]/", "https://API.nitro-attribute.example/"] {
            XCTAssertTrue(try cookies.setSync(url: url, cookie: cookie(name: "host")), url)
        }
    }

    func testOtherCookiesMayContainSemicolons() throws {
        XCTAssertTrue(try cookies.setSync(url: url, cookie: cookie(value: "a;b", httpOnly: false)))
        XCTAssertEqual(try cookies.getListSync(url: url).first?.value, "a;b")
    }
}
