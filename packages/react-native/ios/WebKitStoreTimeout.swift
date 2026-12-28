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
/// WebKit answers on the main thread, so time in which that thread is blocked
/// or the app is suspended does not count.
func settleOnMain<T>(
    _ operation: String,
    timeout: TimeInterval,
    _ start: @escaping (@escaping (T) -> Void) -> Void
) async throws -> T {
    try await withCheckedThrowingContinuation { continuation in
        let once = ResumeOnce(continuation)
        DispatchQueue.main.async {
            start { once.resume(with: .success($0)) }
            countDownOnMain(timeout, while: { once.isPending }) {
                once.resume(with: .failure(webKitTimeoutError(operation, seconds: timeout)))
            }
        }
    }
}

/// Calls `expire` once the main queue has run on time for `remaining` seconds.
private func countDownOnMain(
    _ remaining: TimeInterval,
    while isPending: @escaping () -> Bool,
    expire: @escaping () -> Void
) {
    let step = min(remaining, 1)
    let due = DispatchTime.now() + step
    DispatchQueue.main.asyncAfter(deadline: due) {
        guard isPending() else { return }
        // Dispatch may delay a timer by a tenth of its interval; a longer delay is a stall.
        let stalled = DispatchTime.now() > due + 0.5
        let left = stalled ? remaining : remaining - step
        if left > 0 {
            countDownOnMain(left, while: isPending, expire: expire)
        } else {
            expire()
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

    var isPending: Bool {
        lock.lock()
        defer { lock.unlock() }
        return continuation != nil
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
