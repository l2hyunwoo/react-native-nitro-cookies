import XCTest

// test-apple.sh copies package/ios/WebKitStoreTimeout.swift into this bundle,
// because the helper is internal to the NitroCookies module.
final class WebKitStoreTimeoutTests: XCTestCase {
    func testNeverAnsweringOperationRejectsWithTimeout() async {
        do {
            let _: Int = try await settleOnMain("getAllCookies", timeout: 0.2) { _ in }
            XCTFail("expected WEBKIT_TIMEOUT")
        } catch let error as NSError {
            XCTAssertEqual(error.domain, "WEBKIT_TIMEOUT")
            XCTAssertEqual(error.localizedDescription, "WebKit did not answer getAllCookies within 0 s")
        }
    }

    func testLateCompletionAfterTimeoutIsIgnored() async throws {
        var late: ((Int) -> Void)?
        do {
            let _: Int = try await settleOnMain("setCookie", timeout: 0.2) { done in late = done }
            XCTFail("expected WEBKIT_TIMEOUT")
        } catch {}
        // A second resume of a checked continuation would trap here.
        await MainActor.run { late?(1) }
    }

    func testCompletionReturnsValueAndTimerDoesNotResumeAgain() async throws {
        let value: Int = try await settleOnMain("getAllCookies", timeout: 0.2) { done in done(42) }
        XCTAssertEqual(value, 42)
        try await Task.sleep(nanoseconds: 400_000_000)
    }
}
