import Foundation
#if canImport(WebKit)
import WebKit
#endif

/// How long a WKHTTPCookieStore call may take before it rejects with WEBKIT_TIMEOUT.
let webKitStoreTimeout: TimeInterval = 15

func webKitTimeoutError(_ operation: String, seconds: TimeInterval) -> NSError {
    NSError(domain: "WEBKIT_TIMEOUT", code: 6,
            userInfo: [NSLocalizedDescriptionKey:
                "WebKit did not answer \(operation) within \(Int(seconds)) s"])
}

/// Starts a callback-based operation on the main queue and returns its first value.
/// WebKit can leave a cookie-store completion uncalled, so this throws WEBKIT_TIMEOUT
/// after `timeout`; a completion that arrives later is ignored.
func settleOnMain<T>(
    _ operation: String,
    timeout: TimeInterval,
    _ start: @escaping (@escaping (T) -> Void) -> Void
) async throws -> T {
    try await withCheckedThrowingContinuation { continuation in
        let once = ResumeOnce(continuation)
        DispatchQueue.main.async {
            start { once.resume(with: .success($0)) }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + timeout) {
            once.resume(with: .failure(webKitTimeoutError(operation, seconds: timeout)))
        }
    }
}

/// Resumes a continuation at most once; later calls do nothing.
private final class ResumeOnce<T>: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<T, Error>?

    init(_ continuation: CheckedContinuation<T, Error>) {
        self.continuation = continuation
    }

    func resume(with result: Result<T, Error>) {
        lock.lock()
        let pending = continuation
        continuation = nil
        lock.unlock()
        pending?.resume(with: result)
    }
}

#if canImport(WebKit)
private var defaultStoreKeeper: WKWebView?

/// Keeps one zero-size web view on `WKWebsiteDataStore.default()` alive for the process.
/// Call on the main thread before using the default cookie store.
func keepDefaultWebKitStoreAlive() {
    if defaultStoreKeeper == nil {
        defaultStoreKeeper = makeWebKitStoreKeeper(.default())
    }
}

/// WebKit can hold cookie-store completions until a web view uses the data store (WebKit bug 185483).
func makeWebKitStoreKeeper(_ store: WKWebsiteDataStore) -> WKWebView {
    let configuration = WKWebViewConfiguration()
    configuration.websiteDataStore = store
    return WKWebView(frame: .zero, configuration: configuration)
}
#endif
