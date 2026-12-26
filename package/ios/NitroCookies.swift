import Foundation
#if canImport(WebKit)
import WebKit
#endif
import NitroModules

/**
 * HybridNitroCookies - Apple implementation of cookie management
 *
 * Uses shared HTTPCookieStorage on iOS and tvOS, with optional iOS WKHTTPCookieStore access.
 */
public class HybridNitroCookies: HybridNitroCookiesSpec {

    // MARK: - Initialization

    public required override init() {
        super.init()
    }

    // MARK: - Date Formatters

    /// ISO 8601 date formatter for cookie expires (yyyy-MM-dd'T'HH:mm:ss.SSSZZZZZ)
    private static let iso8601Formatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    private static let iso8601Pattern = "^[0-9]{4}-[0-9]{2}-[0-9]{2}T([01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9]" +
        "([.][0-9]+)?(Z|[+]((0[0-9]|1[0-3]):?[0-5][0-9]|14:?00)|-(0[0-9]|1[0-2]):?[0-5][0-9])$"

    /// Unlike ISO8601DateFormatter, this formatter has one behavior on every OS version for a missing fraction.
    private static let strictIso8601Formatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZ"
        formatter.isLenient = false
        return formatter
    }()

    /// RFC 1123 date formatter for Set-Cookie Expires attribute
    private static let rfc1123Formatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(abbreviation: "GMT")
        formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss zzz"
        return formatter
    }()

    /// Remove CR, LF, and NUL characters that could enable header injection
    private static func sanitizeCookieToken(_ value: String) -> String {
        var result = ""
        result.reserveCapacity(value.count)
        for scalar in value.unicodeScalars {
            if scalar != "\r" && scalar != "\n" && scalar != "\0" {
                result.append(String(scalar))
            }
        }
        return result
    }

    // MARK: - Helper Functions

    private static func parseExpires(_ expires: String) throws -> Date {
        let dateTime = expires.prefix(19)
        let rest = expires.dropFirst(19)
        let fraction = rest.hasPrefix(".") ? String(rest.dropFirst().prefix { $0.isNumber }) : ""
        let offset = rest.drop { $0 == "." || $0.isNumber }.replacingOccurrences(of: ":", with: "")
        let milliseconds = String((fraction + "000").prefix(3))
        let zone = offset == "Z" ? "+0000" : offset
        guard expires.range(of: iso8601Pattern, options: .regularExpression) != nil,
              let date = strictIso8601Formatter.date(from: "\(dateTime).\(milliseconds)\(zone)") else {
            throw NSError(domain: "PARSE_ERROR", code: 5,
                         userInfo: [NSLocalizedDescriptionKey:
                            "Cookie expires '\(expires)' is not an ISO 8601 date and time with a timezone"])
        }
        return date
    }

    /**
     * Convert Cookie struct to NSHTTPCookie
     */
    private func makeHTTPCookie(from cookie: Cookie, url: URL) throws -> HTTPCookie {
        let host = url.host ?? ""
        let cookieDomain = cookie.domain ?? host
        let cookiePath = cookie.path ?? "/"

        var properties: [HTTPCookiePropertyKey: Any] = [
            .name: cookie.name,
            .value: cookie.value,
            .domain: cookieDomain,
            .path: cookiePath
        ]

        if let expires = cookie.expires, !expires.isEmpty {
            properties[.expires] = try Self.parseExpires(expires)
        }

        if cookie.secure == true {
            properties[.secure] = "TRUE"
        }

        guard let httpCookie = HTTPCookie(properties: properties) else {
            throw NSError(domain: "NitroCookies", code: 1,
                         userInfo: [NSLocalizedDescriptionKey: "Failed to create HTTPCookie"])
        }

        // HTTPCookie(properties:) ignores httpOnly — there is no property key for it.
        // When httpOnly is requested, rebuild via Set-Cookie header parsing which
        // correctly handles the HttpOnly attribute, while preserving the original domain.
        if cookie.httpOnly == true {
            let originalDomain = httpCookie.domain
            let safeName = Self.sanitizeCookieToken(httpCookie.name)
            let safeValue = Self.sanitizeCookieToken(httpCookie.value)
            var parts: [String] = ["\(safeName)=\(safeValue)"]
            parts.append("Domain=\(originalDomain)")
            parts.append("Path=\(httpCookie.path)")
            if let expires = httpCookie.expiresDate {
                parts.append("Expires=\(Self.rfc1123Formatter.string(from: expires))")
            }
            if httpCookie.isSecure {
                parts.append("Secure")
            }
            parts.append("HttpOnly")

            let setCookieHeader = parts.joined(separator: "; ")
            let headerFields = ["Set-Cookie": setCookieHeader]
            let parsed = HTTPCookie.cookies(withResponseHeaderFields: headerFields, for: url)

            guard let httpOnlyCookie = parsed.first else {
                throw NSError(domain: "NitroCookies", code: 1,
                             userInfo: [NSLocalizedDescriptionKey: "Failed to create HTTPCookie with HttpOnly"])
            }
            return httpOnlyCookie
        }

        return httpCookie
    }

    /**
     * Convert NSHTTPCookie to Cookie struct
     */
    private func createCookieData(from httpCookie: HTTPCookie, preserveDomain: Bool = false) -> Cookie {
        let expiresString = httpCookie.expiresDate.map {
            Self.iso8601Formatter.string(from: $0)
        }

        // Legacy results use bare domains; list results retain the prefix needed for exact scope.
        var domain = httpCookie.domain
        if !preserveDomain && domain.hasPrefix(".") {
            domain = String(domain.dropFirst())
        }

        return Cookie(
            name: httpCookie.name,
            value: httpCookie.value,
            path: httpCookie.path,
            domain: domain,
            version: String(httpCookie.version),
            expires: expiresString,
            secure: httpCookie.isSecure,
            httpOnly: httpCookie.isHTTPOnly
        )
    }

    /**
     * Check if cookie domain matches or is subdomain of URL host
     */
    private func isMatchingDomain(cookieDomain: String, urlHost: String) -> Bool {
        // Exact match
        if cookieDomain == urlHost {
            return true
        }

        // A leading dot denotes domain scope, not glob matching.
        if cookieDomain.hasPrefix(".") {
            let domain = String(cookieDomain.dropFirst())
            return urlHost.hasSuffix("." + domain) || urlHost == domain
        }

        // Subdomain match (example.com matches api.example.com)
        return urlHost.hasSuffix("." + cookieDomain)
    }

    /**
     * Select WebKit cookies that can be sent to the request URL.
     */
    private func cookiesForRequest(_ cookies: [HTTPCookie], url: URL) -> [HTTPCookie] {
        guard let host = url.host?.lowercased() else { return [] }
        let encodedPath = URLComponents(url: url, resolvingAgainstBaseURL: false)?.percentEncodedPath ?? ""
        let path = encodedPath.isEmpty ? "/" : encodedPath
        let now = Date()

        return cookies.filter { cookie in
            let domain = cookie.domain.lowercased()
            // Foundation uses a leading dot to distinguish domain cookies from host-only cookies.
            let domainMatches = domain.hasPrefix(".")
                ? self.isMatchingDomain(cookieDomain: domain, urlHost: host)
                : domain == host
            let cookiePath = cookie.path.isEmpty ? "/" : cookie.path
            let pathMatches = path == cookiePath ||
                path.hasPrefix(cookiePath.hasSuffix("/") ? cookiePath : cookiePath + "/")

            return domainMatches && pathMatches &&
                (!cookie.isSecure || url.scheme == "https") &&
                (cookie.expiresDate.map { $0 > now } ?? true)
        }
    }

    /**
     * Validate that cookie domain matches URL host
     */
    private func validateDomain(cookie: Cookie, url: URL) throws {
        guard let host = url.host else {
            throw NSError(domain: "INVALID_URL", code: 1,
                         userInfo: [NSLocalizedDescriptionKey: "URL has no host"])
        }

        let cookieDomain = cookie.domain ?? host

        if !isMatchingDomain(cookieDomain: cookieDomain, urlHost: host) {
            throw NSError(domain: "DOMAIN_MISMATCH", code: 2,
                         userInfo: [NSLocalizedDescriptionKey:
                            "Cookie domain '\(cookieDomain)' does not match URL host '\(host)'"])
        }
    }

    /**
     * Validate URL has protocol (http:// or https://)
     */
    private func validateURL(_ urlString: String) throws -> URL {
        guard let url = URL(string: urlString),
              let scheme = url.scheme,
              (scheme == "http" || scheme == "https") else {
            throw NSError(domain: "INVALID_URL", code: 1,
                         userInfo: [NSLocalizedDescriptionKey:
                            "Invalid URL: '\(urlString)'. URLs must include protocol (http:// or https://)"])
        }
        return url
    }

    #if canImport(WebKit)
    // MARK: - WebKit Main-Thread Helpers

    /**
     * Run a WKHTTPCookieStore operation on the main thread and return a result.
     *
     * All WKHTTPCookieStore interactions must happen on the main thread to avoid
     * EXC_BREAKPOINT crashes in WebKit's non-thread-safe internal data structures.
     * Throws WEBKIT_TIMEOUT when WebKit does not call back within `webKitStoreTimeout`.
     */
    @available(iOS 11.0, *)
    private func withWebKitStore<T>(
        _ name: String,
        _ operation: @escaping (WKHTTPCookieStore, @escaping (T) -> Void) -> Void
    ) async throws -> T {
        try await settleOnMain(name, timeout: webKitStoreTimeout) { done in
            keepDefaultWebKitStoreAlive()
            operation(WKWebsiteDataStore.default().httpCookieStore, done)
        }
    }

    /**
     * Run a void WKHTTPCookieStore operation on the main thread.
     */
    @available(iOS 11.0, *)
    private func withWebKitStoreVoid(
        _ name: String,
        _ operation: @escaping (WKHTTPCookieStore, @escaping () -> Void) -> Void
    ) async throws {
        try await settleOnMain(name, timeout: webKitStoreTimeout) { (done: @escaping (Void) -> Void) in
            keepDefaultWebKitStoreAlive()
            operation(WKWebsiteDataStore.default().httpCookieStore) { done(()) }
        }
    }
    #endif

    private func webKitUnavailableError() -> NSError {
        return NSError(domain: "WEBKIT_UNAVAILABLE", code: 3,
                       userInfo: [NSLocalizedDescriptionKey: "WebKit is not available on this platform"])
    }

    private func validateListURL(_ urlString: String) throws -> URL {
        let url = try validateURL(urlString)
        guard let host = url.host, !host.isEmpty else {
            throw NSError(domain: "INVALID_URL", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: "URL has no host"])
        }
        return url
    }

    private func validateIdentifier(_ identifier: CookieIdentifier, url: URL) throws -> String {
        let separators = CharacterSet(charactersIn: "()<>@,;:\"/[]?={} \\ ")
        let validName = !identifier.name.isEmpty && identifier.name.unicodeScalars.allSatisfy {
            $0.value > 32 && $0.value < 127 && !separators.contains($0)
        }
        let validPath = identifier.path.hasPrefix("/") && identifier.path.unicodeScalars.allSatisfy {
            $0.value >= 32 && $0.value < 127 && $0 != ";"
        }
        let domain = (identifier.domain ?? url.host!).lowercased()
        let bareDomain = domain.hasPrefix(".") ? String(domain.dropFirst()) : domain
        let validDomain = !bareDomain.isEmpty && !bareDomain.hasPrefix(".") &&
            !bareDomain.hasSuffix(".") && domain.unicodeScalars.allSatisfy {
                CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789.-").contains($0)
            }
        guard validName && validPath && (identifier.domain == nil || validDomain) else {
            throw NSError(domain: "PARSE_ERROR", code: 5,
                          userInfo: [NSLocalizedDescriptionKey: "Invalid cookie identifier"])
        }
        guard isMatchingDomain(cookieDomain: bareDomain, urlHost: url.host!.lowercased()) else {
            throw NSError(domain: "DOMAIN_MISMATCH", code: 2,
                          userInfo: [NSLocalizedDescriptionKey: "Cookie domain does not match URL host"])
        }
        return domain
    }

    private func storedCookies(useWebKit: Bool?) async throws -> [HTTPCookie] {
        if useWebKit != true { return HTTPCookieStorage.shared.cookies ?? [] }
        #if canImport(WebKit)
        if #available(iOS 11.0, *) {
            return try await withWebKitStore("getAllCookies") { store, done in
                store.getAllCookies { done($0) }
            }
        }
        #endif
        throw webKitUnavailableError()
    }

    public func getListSync(url urlString: String) throws -> [Cookie] {
        let url = try validateListURL(urlString)
        return (HTTPCookieStorage.shared.cookies ?? []).filter {
            isMatchingDomain(cookieDomain: $0.domain, urlHost: url.host!)
        }.map { createCookieData(from: $0, preserveDomain: true) }
    }

    public func getList(url urlString: String, useWebKit: Bool?) throws -> Promise<[Cookie]> {
        return Promise.async {
            let url = try self.validateListURL(urlString)
            return try await self.storedCookies(useWebKit: useWebKit).filter {
                self.isMatchingDomain(cookieDomain: $0.domain, urlHost: url.host!)
            }.map { self.createCookieData(from: $0, preserveDomain: true) }
        }
    }

    public func getAllList(useWebKit: Bool?) throws -> Promise<[Cookie]> {
        return Promise.async {
            return try await self.storedCookies(useWebKit: useWebKit).map {
                self.createCookieData(from: $0, preserveDomain: true)
            }
        }
    }

    public func clearCookieSync(url urlString: String, identifier: CookieIdentifier) throws {
        let url = try validateListURL(urlString)
        let domain = try validateIdentifier(identifier, url: url)
        let storage = HTTPCookieStorage.shared
        for cookie in storage.cookies ?? [] where cookie.name == identifier.name &&
            cookie.path == identifier.path && cookie.domain.lowercased() == domain {
            storage.deleteCookie(cookie)
        }
    }

    public func clearCookie(url urlString: String, identifier: CookieIdentifier, useWebKit: Bool?) throws -> Promise<Void> {
        return Promise.async {
            let url = try self.validateListURL(urlString)
            let domain = try self.validateIdentifier(identifier, url: url)
            let cookies = try await self.storedCookies(useWebKit: useWebKit).filter {
                $0.name == identifier.name && $0.path == identifier.path && $0.domain.lowercased() == domain
            }
            if useWebKit == true {
                #if canImport(WebKit)
                if #available(iOS 11.0, *) {
                    for cookie in cookies {
                        try await self.withWebKitStoreVoid("delete") { store, done in
                            store.delete(cookie) { done() }
                        }
                    }
                }
                #endif
            } else {
                for cookie in cookies { HTTPCookieStorage.shared.deleteCookie(cookie) }
            }
        }
    }

    // MARK: - Synchronous Cookie Operations

    /**
     * Get cookies synchronously for a URL
     * Uses NSHTTPCookieStorage only (WebKit not supported for sync operations)
     */
    public func getSync(url urlString: String) throws -> [Cookie] {
        let url = try validateURL(urlString)
        let allCookies = HTTPCookieStorage.shared.cookies ?? []
        let filteredCookies = allCookies.filter { cookie in
            self.isMatchingDomain(cookieDomain: cookie.domain,
                                 urlHost: url.host ?? "")
        }
        return filteredCookies.map { self.createCookieData(from: $0) }
    }

    /**
     * Set a cookie synchronously
     * Uses NSHTTPCookieStorage only (WebKit not supported for sync operations)
     */
    public func setSync(url urlString: String, cookie: Cookie) throws -> Bool {
        let url = try validateURL(urlString)
        try validateDomain(cookie: cookie, url: url)

        let httpCookie = try makeHTTPCookie(from: cookie, url: url)
        HTTPCookieStorage.shared.setCookie(httpCookie)
        return true
    }

    /**
     * Parse and set cookies from Set-Cookie header synchronously
     */
    public func setFromResponseSync(url urlString: String, value: String) throws -> Bool {
        let url = try validateURL(urlString)
        let headerFields = ["Set-Cookie": value]
        let cookies = HTTPCookie.cookies(withResponseHeaderFields: headerFields, for: url)

        let storage = HTTPCookieStorage.shared
        for cookie in cookies {
            storage.setCookie(cookie)
        }
        return true
    }

    /**
     * Clear a specific cookie by name synchronously
     */
    public func clearByNameSync(url urlString: String, name: String) throws -> Bool {
        let url = try validateURL(urlString)
        let storage = HTTPCookieStorage.shared
        let cookies = storage.cookies ?? []
        let matchingCookie = cookies.first { cookie in
            cookie.name == name &&
            self.isMatchingDomain(cookieDomain: cookie.domain,
                                 urlHost: url.host ?? "")
        }

        if let cookie = matchingCookie {
            storage.deleteCookie(cookie)
            return true
        } else {
            return false
        }
    }

    /**
     * Get the Cookie request-header string synchronously for a URL
     * Uses NSHTTPCookieStorage only (WebKit not supported for sync operations)
     */
    public func getCookieHeaderSync(url urlString: String) throws -> String {
        let url = try validateURL(urlString)
        let cookies = HTTPCookieStorage.shared.cookies(for: url) ?? []
        return HTTPCookie.requestHeaderFields(with: cookies)["Cookie"] ?? ""
    }

    /**
     * Set multiple cookies synchronously
     * Uses NSHTTPCookieStorage only (WebKit not supported for sync operations)
     */
    public func setManySync(url urlString: String, cookies: [Cookie]) throws -> Bool {
        let url = try validateURL(urlString)

        // Validate all domains before writing so a mismatch does not leave a partial write.
        for cookie in cookies {
            try validateDomain(cookie: cookie, url: url)
        }

        let httpCookies = try cookies.map { try makeHTTPCookie(from: $0, url: url) }

        let storage = HTTPCookieStorage.shared
        for httpCookie in httpCookies {
            storage.setCookie(httpCookie)
        }
        return true
    }

    // MARK: - Asynchronous Cookie Operations

    /**
     * Set a single cookie
     */
    public func set(url urlString: String, cookie: Cookie, useWebKit: Bool?) throws -> Promise<Bool> {
        return Promise.async {
            let url = try self.validateURL(urlString)
            try self.validateDomain(cookie: cookie, url: url)

            let httpCookie = try self.makeHTTPCookie(from: cookie, url: url)

            if useWebKit == true {
                #if canImport(WebKit)
                // Use WKHTTPCookieStore
                if #available(iOS 11.0, *) {
                    try await self.withWebKitStoreVoid("setCookie") { store, done in
                        store.setCookie(httpCookie) { done() }
                    }
                    return true
                } else {
                    throw NSError(domain: "WEBKIT_UNAVAILABLE", code: 3,
                                 userInfo: [NSLocalizedDescriptionKey:
                                    "WebKit requires iOS 11 or higher"])
                }
                #else
                throw self.webKitUnavailableError()
                #endif
            } else {
                // Use NSHTTPCookieStorage
                HTTPCookieStorage.shared.setCookie(httpCookie)
                return true
            }
        }
    }

    /**
     * Set multiple cookies for a URL
     */
    public func setMany(url urlString: String, cookies: [Cookie], useWebKit: Bool?) throws -> Promise<Bool> {
        return Promise.async {
            let url = try self.validateURL(urlString)

            // Validate all domains before writing so a mismatch does not leave a partial write.
            for cookie in cookies {
                try self.validateDomain(cookie: cookie, url: url)
            }

            let httpCookies = try cookies.map { try self.makeHTTPCookie(from: $0, url: url) }

            if useWebKit == true {
                #if canImport(WebKit)
                if #available(iOS 11.0, *) {
                    for httpCookie in httpCookies {
                        try await self.withWebKitStoreVoid("setCookie") { store, done in
                            store.setCookie(httpCookie) { done() }
                        }
                    }
                    return true
                } else {
                    throw NSError(domain: "WEBKIT_UNAVAILABLE", code: 3,
                                 userInfo: [NSLocalizedDescriptionKey:
                                    "WebKit requires iOS 11 or higher"])
                }
                #else
                throw self.webKitUnavailableError()
                #endif
            } else {
                let storage = HTTPCookieStorage.shared
                for httpCookie in httpCookies {
                    storage.setCookie(httpCookie)
                }
                return true
            }
        }
    }

    /**
     * Get the Cookie request-header string for a URL
     */
    public func getCookieHeader(url urlString: String, useWebKit: Bool?) throws -> Promise<String> {
        return Promise.async {
            let url = try self.validateURL(urlString)

            let httpCookies: [HTTPCookie]
            if useWebKit == true {
                #if canImport(WebKit)
                if #available(iOS 11.0, *) {
                    let storedCookies: [HTTPCookie] = try await self.withWebKitStore("getAllCookies") { store, done in
                        store.getAllCookies { cookies in done(cookies) }
                    }
                    httpCookies = self.cookiesForRequest(storedCookies, url: url)
                } else {
                    throw NSError(domain: "WEBKIT_UNAVAILABLE", code: 3,
                                 userInfo: [NSLocalizedDescriptionKey:
                                    "WebKit requires iOS 11 or higher"])
                }
                #else
                throw self.webKitUnavailableError()
                #endif
            } else {
                httpCookies = HTTPCookieStorage.shared.cookies(for: url) ?? []
            }

            return HTTPCookie.requestHeaderFields(with: httpCookies)["Cookie"] ?? ""
        }
    }

    /**
     * Get all cookies for a URL
     */
    public func get(url urlString: String, useWebKit: Bool?) throws -> Promise<[Cookie]> {
        return Promise.async {
            let url = try self.validateURL(urlString)

            if useWebKit == true {
                #if canImport(WebKit)
                if #available(iOS 11.0, *) {
                    let httpCookies: [HTTPCookie] = try await self.withWebKitStore("getAllCookies") { store, done in
                        store.getAllCookies { cookies in done(cookies) }
                    }
                    let filteredCookies = httpCookies.filter { cookie in
                        self.isMatchingDomain(cookieDomain: cookie.domain,
                                             urlHost: url.host ?? "")
                    }
                    return filteredCookies.map { self.createCookieData(from: $0) }
                } else {
                    throw NSError(domain: "WEBKIT_UNAVAILABLE", code: 3,
                                 userInfo: [NSLocalizedDescriptionKey:
                                    "WebKit requires iOS 11 or higher"])
                }
                #else
                throw self.webKitUnavailableError()
                #endif
            } else {
                let allCookies = HTTPCookieStorage.shared.cookies ?? []
                let filteredCookies = allCookies.filter { cookie in
                    self.isMatchingDomain(cookieDomain: cookie.domain,
                                         urlHost: url.host ?? "")
                }
                return filteredCookies.map { self.createCookieData(from: $0) }
            }
        }
    }

    /**
     * Clear all cookies
     */
    public func clearAll(useWebKit: Bool?) throws -> Promise<Bool> {
        return Promise.async {
            if useWebKit == true {
                #if canImport(WebKit)
                if #available(iOS 11.0, *) {
                    let cookies: [HTTPCookie] = try await self.withWebKitStore("getAllCookies") { store, done in
                        store.getAllCookies { cookies in done(cookies) }
                    }
                    try await self.withWebKitStoreVoid("delete") { store, done in
                        let group = DispatchGroup()
                        for cookie in cookies {
                            group.enter()
                            store.delete(cookie) { group.leave() }
                        }
                        group.notify(queue: .main) { done() }
                    }
                    return true
                } else {
                    throw NSError(domain: "WEBKIT_UNAVAILABLE", code: 3,
                                  userInfo: [NSLocalizedDescriptionKey:
                                    "WebKit requires iOS 11 or higher"])
                }
                #else
                throw self.webKitUnavailableError()
                #endif
            } else {
                let storage = HTTPCookieStorage.shared
                let cookies = storage.cookies ?? []
                for cookie in cookies {
                    storage.deleteCookie(cookie)
                }
                return true
            }
        }
    }

    /**
     * Parse and set cookies from Set-Cookie header
     */
    public func setFromResponse(url urlString: String, value: String) throws -> Promise<Bool> {
        return Promise.async {
            let url = try self.validateURL(urlString)
            let headerFields = ["Set-Cookie": value]
            let cookies = HTTPCookie.cookies(withResponseHeaderFields: headerFields, for: url)

            let storage = HTTPCookieStorage.shared
            for cookie in cookies {
                storage.setCookie(cookie)
            }
            return true
        }
    }

    /**
     * Make HTTP request and get cookies from response
     */
    public func getFromResponse(url urlString: String) throws -> Promise<[Cookie]> {
        return Promise.async {
            let url = try self.validateURL(urlString)

            let (_, response) = try await URLSession.shared.data(from: url)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw NSError(domain: "NETWORK_ERROR", code: 4,
                              userInfo: [NSLocalizedDescriptionKey: "Not HTTP response"])
            }

            let headerFields = httpResponse.allHeaderFields as? [String: String] ?? [:]
            let cookies = HTTPCookie.cookies(withResponseHeaderFields: headerFields, for: url)

            return cookies.map { self.createCookieData(from: $0) }
        }
    }

    /**
     * Get all cookies from the selected Apple store; tvOS supports the default store only.
     */
    public func getAll(useWebKit: Bool?) throws -> Promise<[Cookie]> {
        return Promise.async {
            if useWebKit == true {
                #if canImport(WebKit)
                if #available(iOS 11.0, *) {
                    let cookies: [HTTPCookie] = try await self.withWebKitStore("getAllCookies") { store, done in
                        store.getAllCookies { cookies in done(cookies) }
                    }
                    return cookies.map { self.createCookieData(from: $0) }
                } else {
                    throw NSError(domain: "WEBKIT_UNAVAILABLE", code: 3,
                                  userInfo: [NSLocalizedDescriptionKey:
                                    "WebKit requires iOS 11 or higher"])
                }
                #else
                throw self.webKitUnavailableError()
                #endif
            } else {
                let cookies = HTTPCookieStorage.shared.cookies ?? []
                return cookies.map { self.createCookieData(from: $0) }
            }
        }
    }

    /**
     * Remove the first cookie matching the name and URL domain from the selected Apple store.
     */
    public func clearByName(url urlString: String, name: String, useWebKit: Bool?) throws -> Promise<Bool> {
        return Promise.async {
            let url = try self.validateURL(urlString)

            if useWebKit == true {
                #if canImport(WebKit)
                if #available(iOS 11.0, *) {
                    let cookies: [HTTPCookie] = try await self.withWebKitStore("getAllCookies") { store, done in
                        store.getAllCookies { cookies in done(cookies) }
                    }
                    let matchingCookie = cookies.first { cookie in
                        cookie.name == name &&
                        self.isMatchingDomain(cookieDomain: cookie.domain,
                                             urlHost: url.host ?? "")
                    }

                    if let cookie = matchingCookie {
                        try await self.withWebKitStoreVoid("delete") { store, done in
                            store.delete(cookie) { done() }
                        }
                        return true
                    } else {
                        return false
                    }
                } else {
                    throw NSError(domain: "WEBKIT_UNAVAILABLE", code: 3,
                                 userInfo: [NSLocalizedDescriptionKey:
                                    "WebKit requires iOS 11 or higher"])
                }
                #else
                throw self.webKitUnavailableError()
                #endif
            } else {
                let storage = HTTPCookieStorage.shared
                let cookies = storage.cookies ?? []
                let matchingCookie = cookies.first { cookie in
                    cookie.name == name &&
                    self.isMatchingDomain(cookieDomain: cookie.domain,
                                         urlHost: url.host ?? "")
                }

                if let cookie = matchingCookie {
                    storage.deleteCookie(cookie)
                    return true
                } else {
                    return false
                }
            }
        }
    }

    /**
     * Resolve without work on iOS and tvOS; this does not flush WebKit storage.
     */
    public func flush() throws -> Promise<Void> {
        return Promise.async {
            // Apple compatibility no-op; this method does not control store persistence.
        }
    }

    /**
     * Perform no session-cookie removal on Apple platforms and resolve false.
     */
    public func removeSessionCookies() throws -> Promise<Bool> {
        return Promise.async {
            return false
        }
    }
}
