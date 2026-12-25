/// The `Error Domain=<code> Code=<number>` prefix that the JavaScript wrapper turns into `error.code`.
/// Nitro delivers a rejected promise as text, so the original NSError is gone by then.
func nativeCode(_ error: Error) -> String? {
    String(describing: error).firstMatch(of: #/^Error Domain=([A-Z_]+) Code=(-?\d+)\s/#).map { "\($0.1) \($0.2)" }
}
