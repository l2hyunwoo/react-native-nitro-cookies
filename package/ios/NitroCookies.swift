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

    private static func bareDomain(_ domain: String) -> String {
        return (domain.hasPrefix(".") ? String(domain.dropFirst()) : domain).lowercased()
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

        // A NUL character is not valid in a cookie field.
        guard ![cookie.name, cookie.value, cookiePath].contains(where: { $0.unicodeScalars.contains("\0") }) else {
            throw NSError(domain: "PARSE_ERROR", code: 5,
                         userInfo: [NSLocalizedDescriptionKey:
                            "Cookie name, value, and path cannot contain a NUL character"])
        }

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
        // correctly handles the HttpOnly attribute.
        if cookie.httpOnly == true {
            // ";" is not valid inside a field of a Set-Cookie header.
            guard ![cookie.name, cookie.value, cookiePath].contains(where: { $0.unicodeScalars.contains(";") }) else {
                throw NSError(domain: "PARSE_ERROR", code: 5,
                             userInfo: [NSLocalizedDescriptionKey:
                                "HttpOnly cookie name, value, and path cannot contain ';'"])
            }

            let originalDomain = httpCookie.domain
            let safeName = Self.sanitizeCookieToken(httpCookie.name)
            let safeValue = Self.sanitizeCookieToken(httpCookie.value)
            var parts: [String] = ["\(safeName)=\(safeValue)"]
            // A Domain attribute always covers subdomains, so a cookie for the URL host only has none.
            if cookie.domain != nil {
                parts.append("Domain=\(originalDomain)")
            }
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
            // The parsed cookie must be the requested one.
            guard httpOnlyCookie.isHTTPOnly,
                  Self.bareDomain(httpOnlyCookie.domain) == Self.bareDomain(originalDomain) else {
                throw NSError(domain: "PARSE_ERROR", code: 5,
                             userInfo: [NSLocalizedDescriptionKey:
                                "Cookie cannot be stored as HttpOnly with this name, value, or path"])
            }
            return httpOnlyCookie
        }

        return httpCookie
    }

    /**
     * Earlier versions stored an HttpOnly cookie without a domain for subdomains too, under the dotted host.
     * Without this cleanup, that cookie stays next to the new one and both are sent.
     * It stays if the store did not take the new cookie, or if the same call also writes the dotted host.
     * The stores delete only a cookie that they returned, so this looks in the stored ones.
     */
    private func supersededCookies(in stored: [HTTPCookie], by written: [HTTPCookie], for cookies: [Cookie]) -> [HTTPCookie] {
        func isSame(_ a: HTTPCookie, _ b: HTTPCookie, domainPrefix: String = "") -> Bool {
            return a.name == b.name && a.path == b.path && a.domain.lowercased() == domainPrefix + b.domain.lowercased()
        }
        let replacing = zip(written, cookies).filter { new, cookie in
            guard isHostOnlyHttpOnly(cookie) else { return false }
            // A past expiry date is a deletion, so the new cookie is not in the store.
            if let expires = new.expiresDate, expires <= Date() { return true }
            return stored.contains { isSame($0, new) && $0.value == new.value }
        }.map { $0.0 }
        return stored.filter { old in
            replacing.contains { isSame(old, $0, domainPrefix: ".") } && !written.contains { isSame(old, $0) }
        }
    }

    private func isHostOnlyHttpOnly(_ cookie: Cookie) -> Bool {
        return cookie.httpOnly == true && cookie.domain == nil
    }

    private func storeShared(_ httpCookies: [HTTPCookie], for cookies: [Cookie]) {
        let storage = HTTPCookieStorage.shared
        for httpCookie in httpCookies {
            storage.setCookie(httpCookie)
        }
        guard cookies.contains(where: isHostOnlyHttpOnly) else { return }
        for superseded in supersededCookies(in: storage.cookies ?? [], by: httpCookies, for: cookies) {
            storage.deleteCookie(superseded)
        }
    }

    #if canImport(WebKit)
    @available(iOS 11.0, *)
    private func storeWebKit(_ httpCookies: [HTTPCookie], for cookies: [Cookie]) async throws {
        for httpCookie in httpCookies {
            try await withWebKitStoreVoid("setCookie") { store, done in
                store.setCookie(httpCookie) { done() }
            }
        }
        guard cookies.contains(where: isHostOnlyHttpOnly) else { return }
        let stored: [HTTPCookie] = try await withWebKitStore("getAllCookies") { store, done in
            store.getAllCookies { done($0) }
        }
        for superseded in supersededCookies(in: stored, by: httpCookies, for: cookies) {
            try await withWebKitStoreVoid("delete") { store, done in
                store.delete(superseded) { done() }
            }
        }
    }
    #endif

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
     * Check if cookie domain matches or is subdomain of URL host, ignoring case
     */
    private func isMatchingDomain(cookieDomain: String, urlHost: String) -> Bool {
        let cookieDomain = cookieDomain.lowercased()
        let urlHost = urlHost.lowercased()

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

    private func cookies(_ cookies: [HTTPCookie], named name: String, for url: URL) -> [HTTPCookie] {
        // Unlike the reads, this includes a cookie that an earlier version stored for a public suffix.
        return cookies.filter {
            $0.name == name && isMatchingDomain(cookieDomain: $0.domain, urlHost: url.host ?? "")
        }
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
                ? self.isAllowedDomain(domain, url: url)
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
     * Validate that the URL host may use the cookie domain
     */
    private func validateDomain(cookie: Cookie, url: URL) throws {
        guard let host = url.host else {
            throw NSError(domain: "INVALID_URL", code: 1,
                         userInfo: [NSLocalizedDescriptionKey: "URL has no host"])
        }

        let cookieDomain = cookie.domain ?? host

        if !isAllowedDomain(cookieDomain, url: url) {
            throw NSError(domain: "DOMAIN_MISMATCH", code: 2,
                         userInfo: [NSLocalizedDescriptionKey:
                            "Cookie domain '\(cookieDomain)' does not match URL host '\(host)'"])
        }
    }

    private static let attributeNames: Set<String> = [
        "domain", "expires", "httponly", "max-age", "partitioned", "path", "priority", "samesite", "secure"
    ]

    /**
     * Split a response header value into one string per cookie. Returns nil if a line has no cookie name,
     * or if a line after the first starts with a cookie attribute.
     */
    private func responseLines(_ value: String) -> [String]? {
        // Swift reads CRLF as one Character, so split the scalars.
        let lines = value.unicodeScalars.split(separator: "\n").map { scalars -> String in
            var line = scalars
            if line.endIndex != value.endIndex && line.last == "\r" { line.removeLast() }
            return String(Substring(line)).trimmingCharacters(in: CharacterSet(charactersIn: " \t"))
        }.filter { !$0.isEmpty }
        let names = lines.compactMap { line -> String? in
            if line.trimmingCharacters(in: CharacterSet(charactersIn: " \t\r")).isEmpty { return nil }
            let pair = line.unicodeScalars.prefix { $0 != ";" }
            guard let separator = pair.firstIndex(of: "=") else { return "" }
            return String(Substring(pair[..<separator]))
                .trimmingCharacters(in: CharacterSet(charactersIn: " \t")).lowercased()
        }
        // Such a line can be the rest of the cookie before it, which then lacks its attributes.
        if names.contains("") || names.dropFirst().contains(where: Self.attributeNames.contains) { return nil }
        return lines
    }

    /**
     * Parse the cookies of a response header value and keep the ones that the URL host may set.
     * `complete` tells whether every cookie of the value was kept.
     */
    private func responseCookies(from value: String, url: URL) -> (cookies: [HTTPCookie], complete: Bool) {
        // The domain that Foundation gives a cookie without a Domain attribute, such as "a.com" for "A.com.".
        guard let lines = responseLines(value),
              let host = HTTPCookie.cookies(withResponseHeaderFields: ["Set-Cookie": "probe=1"], for: url)
                .first?.domain.lowercased() else { return ([], false) }
        var cookies: [HTTPCookie] = []
        var complete = true
        for line in lines {
            if line.unicodeScalars.contains("\r") {
                complete = false
                continue
            }
            let parsed = HTTPCookie.cookies(withResponseHeaderFields: ["Set-Cookie": line], for: url)
            let allowed = parsed.filter { cookie in
                let domain = cookie.domain.lowercased()
                // A domain without a leading dot must be the host itself.
                guard domain.hasPrefix(".") else { return domain == host }
                return self.isMatchingDomain(cookieDomain: domain, urlHost: host) &&
                    self.isDomainAcceptedByPlatform(domain, url: url)
            }
            cookies += allowed
            if allowed.isEmpty || allowed.count < parsed.count { complete = false }
        }
        return (cookies, complete)
    }

    /**
     * Check that a cookie domain matches the URL host and is not a public suffix.
     */
    private func isAllowedDomain(_ cookieDomain: String, url: URL) -> Bool {
        guard let host = url.host?.lowercased() else { return false }
        let domain = cookieDomain.lowercased()
        let bareDomain = domain.hasPrefix(".") ? String(domain.dropFirst()) : domain
        // The platform rules reject an IP address with a leading dot, so accept the host itself first.
        if bareDomain == host { return true }
        return isMatchingDomain(cookieDomain: domain, urlHost: host) &&
            isDomainAcceptedByPlatform("." + bareDomain, url: url)
    }

    /**
     * Check a cookie domain against the platform rules, which also cover public suffixes such as co.uk.
     */
    private func isDomainAcceptedByPlatform(_ domain: String, url: URL) -> Bool {
        // Only setCookies(_:for:mainDocumentURL:) applies these rules, but on the shared storage it also
        // drops every cookie when the app's accept policy is .never. A private in-memory storage avoids that.
        guard let storage = URLSessionConfiguration.ephemeral.httpCookieStorage,
              let probe = HTTPCookie(properties: [.name: "probe", .value: "1", .domain: domain, .path: "/"])
        else { return false }
        storage.cookieAcceptPolicy = .always
        storage.setCookies([probe], for: url, mainDocumentURL: nil)
        return storage.cookies?.isEmpty == false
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
            isAllowedDomain($0.domain, url: url)
        }.map { createCookieData(from: $0, preserveDomain: true) }
    }

    public func getList(url urlString: String, useWebKit: Bool?) throws -> Promise<[Cookie]> {
        return Promise.async {
            let url = try self.validateListURL(urlString)
            return try await self.storedCookies(useWebKit: useWebKit).filter {
                self.isAllowedDomain($0.domain, url: url)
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
            self.isAllowedDomain(cookie.domain, url: url)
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

        storeShared([try makeHTTPCookie(from: cookie, url: url)], for: [cookie])
        return true
    }

    /**
     * Parse and set cookies from Set-Cookie header synchronously
     */
    public func setFromResponseSync(url urlString: String, value: String) throws -> Bool {
        let url = try validateURL(urlString)
        let storage = HTTPCookieStorage.shared
        let response = responseCookies(from: value, url: url)
        for cookie in response.cookies {
            storage.setCookie(cookie)
        }
        return response.complete
    }

    /**
     * Clear every cookie with the name that matches the URL domain synchronously
     */
    public func clearByNameSync(url urlString: String, name: String) throws -> Bool {
        let url = try validateURL(urlString)
        let storage = HTTPCookieStorage.shared
        let matches = cookies(storage.cookies ?? [], named: name, for: url)
        for cookie in matches {
            storage.deleteCookie(cookie)
        }
        return !matches.isEmpty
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

        storeShared(httpCookies, for: cookies)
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
                    try await self.storeWebKit([httpCookie], for: [cookie])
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
                self.storeShared([httpCookie], for: [cookie])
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
                    try await self.storeWebKit(httpCookies, for: cookies)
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
                self.storeShared(httpCookies, for: cookies)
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
                        self.isAllowedDomain(cookie.domain, url: url)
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
                    self.isAllowedDomain(cookie.domain, url: url)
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
            try self.setFromResponseSync(url: urlString, value: value)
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
     * Remove every cookie matching the name and URL domain from the selected Apple store.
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
                    let matches = self.cookies(cookies, named: name, for: url)
                    for cookie in matches {
                        try await self.withWebKitStoreVoid("delete") { store, done in
                            store.delete(cookie) { done() }
                        }
                    }
                    return !matches.isEmpty
                } else {
                    throw NSError(domain: "WEBKIT_UNAVAILABLE", code: 3,
                                 userInfo: [NSLocalizedDescriptionKey:
                                    "WebKit requires iOS 11 or higher"])
                }
                #else
                throw self.webKitUnavailableError()
                #endif
            } else {
                return try self.clearByNameSync(url: urlString, name: name)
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
